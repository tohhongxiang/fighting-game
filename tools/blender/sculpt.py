import math, random
import bpy, numpy as np, openvdb
from mathutils import Vector, bvhtree

V = lambda *a: np.array(a, np.float32)


class Field:
    def __init__(self, low, high, step):
        self.low, self.step = V(*low), step
        n = [int((b - a) / step) + 1 for a, b in zip(low, high)]
        self.x, self.y, self.z = np.meshgrid(*[np.arange(k, dtype=np.float32) * step + a for k, a in zip(n, low)], indexing='ij')
        self.d = np.full(self.x.shape, 9.0, np.float32)

    def p(self, mirror):
        return (np.abs(self.x) if mirror else self.x), self.y, self.z

    def cone(self, a, b, ra, rb, flat=(1, 1, 1), mirror=True):
        x, y, z = self.p(mirror)
        f = V(*flat)
        a, b = V(*a) / f, V(*b) / f
        x, y, z = x / f[0], y / f[1], z / f[2]
        d = b - a
        t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1] + (z - a[2]) * d[2]) / max(float(d @ d), 1e-6), 0, 1)
        q = np.sqrt((x - a[0] - t * d[0]) ** 2 + (y - a[1] - t * d[1]) ** 2 + (z - a[2] - t * d[2]) ** 2)
        return (q - (ra + (rb - ra) * t)) * float(f.min())

    def ball(self, c, r, mirror=True):
        x, y, z = self.p(mirror)
        r = V(*(r if hasattr(r, '__len__') else (r, r, r)))
        q = np.sqrt(((x - c[0]) / r[0]) ** 2 + ((y - c[1]) / r[1]) ** 2 + ((z - c[2]) / r[2]) ** 2)
        return (q - 1.0) * float(r.min())

    def add(self, e, k=0.12):
        h = np.clip(0.5 + 0.5 * (self.d - e) / k, 0, 1)
        self.d = self.d + (e - self.d) * h - k * h * (1 - h)
        return self

    def cut(self, e, k=0.08):
        e = -e
        h = np.clip(0.5 - 0.5 * (self.d - e) / k, 0, 1)
        self.d = self.d + (e - self.d) * h + k * h * (1 - h)
        return self

    def mesh(self, name):
        grid = openvdb.FloatGrid(9.0)
        grid.copyFromArray(self.d)
        pts, quads = grid.convertToQuads(isovalue=0.0)
        pts = np.asarray(pts, np.float32) * self.step + self.low
        return make(name, pts, np.asarray(quads, np.int32))


def make(name, pts, faces):
    me = bpy.data.meshes.new(name)
    if isinstance(faces, np.ndarray):
        n, k = faces.shape
        me.vertices.add(len(pts))
        me.vertices.foreach_set('co', np.asarray(pts, np.float32).ravel())
        me.loops.add(n * k)
        me.loops.foreach_set('vertex_index', faces.ravel().astype(np.int32))
        me.polygons.add(n)
        me.polygons.foreach_set('loop_start', np.arange(0, n * k, k, dtype=np.int32))
        me.update(calc_edges=True)
        me.validate()
    else:
        me.from_pydata([tuple(p) for p in pts], [], faces)
        me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    me.shade_smooth()
    return ob


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def low_copy(ob, tris, mirror=True):
    bpy.ops.object.select_all(action='DESELECT')
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    m = ob.modifiers.new('d', 'DECIMATE')
    m.ratio = tris / max(sum(len(p.vertices) - 2 for p in ob.data.polygons), 1)
    m.use_symmetry = mirror
    m.symmetry_axis = 'X'
    bpy.ops.object.modifier_apply(modifier='d')
    return ob


class Bits:
    """Loose geometry with one colour for each face corner: (shade, kind, glow) on hide, or a tone from root to tip."""
    def __init__(self):
        self.pts, self.faces, self.rgb, self.owner = [], [], [], []
        self.count = 0

    def put(self, part, mirror=False):
        for side in ((1, -1) if mirror else (1,)):
            base = len(self.pts)
            pts, faces, rgb = part
            self.pts += [Vector((p[0] * side, p[1], p[2])) for p in pts]
            self.faces += [tuple(base + i for i in (f if side > 0 else f[::-1])) for f in faces]
            self.rgb += [c if side > 0 else c[::-1] for c in rgb]
            self.owner += [self.count] * len(pts)
            self.count += 1
        return self

    def skin(self, ob, colour):
        """Takes the facets of a sculpted mesh. colour(centre, normal) gives the colour of one facet."""
        faces = [tuple(p.vertices) for p in ob.data.polygons]
        base = len(self.pts)
        self.pts += [v.co.copy() for v in ob.data.vertices]
        self.owner += [-1] * len(ob.data.vertices)
        self.faces += [tuple(base + i for i in f) for f in faces]
        self.rgb += [[colour(p.center, p.normal)] * len(p.vertices) for p in ob.data.polygons]
        bpy.data.objects.remove(ob)
        return self

    def mesh(self, name):
        me = bpy.data.meshes.new(name)
        me.from_pydata([tuple(p) for p in self.pts], [], self.faces)
        me.update()
        at = me.color_attributes.new('Color', 'FLOAT_COLOR', 'CORNER')
        at.data.foreach_set('color', [x for face in self.rgb for c in face for x in (*c, 1.0)])
        me.shade_smooth()
        ob = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(ob)
        return ob


SKIN, BELLY, ARMOUR, HORN = 0.0, 1 / 3, 2 / 3, 1.0


def plate(at, normal, back, long, wide, lift=0.25, ridge=0.2, shade=0.6, kind=ARMOUR, glow=0.0):
    """One armour scale: a ridged kite that points along back and stands off the skin at its tip."""
    n = Vector(normal).normalized()
    u = Vector(back)
    u = (u - n * u.dot(n)).normalized()
    s = u.cross(n)
    at = Vector(at)
    pts = [at - u * long * 0.42, at + s * wide * 0.5 + u * long * 0.02, at + u * long * 0.62 + n * long * lift, at - s * wide * 0.5 + u * long * 0.02, at + u * long * 0.24 + n * long * (ridge + lift * 0.4), at - n * long * 0.12 + u * long * 0.1]
    faces, rgb = [], []
    for i in range(4):
        j = (i + 1) % 4
        faces.append((i, j, 4))
        lit = shade * (1.12 if i in (1, 2) else 0.82) + (0.05 if i in (0, 1) else -0.05)
        rgb.append([(lit, kind, 0.0)] * 3)
        faces.append((j, i, 5))
        rgb.append([(shade * 0.35, SKIN, glow)] * 3)
    return pts, faces, rgb


class Surface:
    def __init__(self, ob):
        self.tree = bvhtree.BVHTree.FromPolygons([v.co for v in ob.data.vertices], [tuple(p.vertices) for p in ob.data.polygons])

    def hit(self, axis, way, far=30.0):
        """The outermost surface point seen from the axis along way."""
        way = Vector(way).normalized()
        at, normal, _, _ = self.tree.ray_cast(Vector(axis) + way * far, -way, far)
        return (at, normal) if at else (None, None)


def shingles(bits, surface, a, b, rows, angles, size, up=(0, 1, 0), keep=None, lift=0.25, ridge=0.2, shade=0.6, grow=1.0, seed=1):
    """Rows of overlapping scales around the axis from a to b. They point toward b, and each second row is staggered."""
    rnd = random.Random(seed)
    a, b, up = Vector(a), Vector(b), Vector(up)
    way = (b - a).normalized()
    top = (up - way * up.dot(way)).normalized()
    side = top.cross(way)
    low, high, count = angles
    for i in range(rows):
        u = i / max(rows - 1, 1)
        centre = a.lerp(b, u)
        step = (high - low) / count
        for j in range(count + i % 2):
            w = low + step * (j + (0.0 if i % 2 else 0.5))
            at, normal = surface.hit(centre, top * math.cos(w) + side * math.sin(w))
            if at is None or keep and not keep(at):
                continue
            girth = max((at - centre).length * step, 0.05)
            long = size * (1.0 + (grow - 1.0) * u) * rnd.uniform(0.9, 1.12)
            bits.put(plate(at, normal, way, long, min(girth * 1.12, long * 1.15), lift, ridge, shade * rnd.uniform(0.82, 1.15)))
    return bits


def tube(path, radii, sides=6, twist=0.0):
    """A curved spike: horns, teeth and spines. The tone runs from 0 at the root to 1 at the tip."""
    path = [Vector(p) for p in path]
    n = len(path)
    pts, faces, tone = [], [], []
    a = None
    for i, c in enumerate(path):
        t = (path[min(i + 1, n - 1)] - path[max(i - 1, 0)]).normalized()
        a = (a - t * a.dot(t)).normalized() if a else t.orthogonal().normalized()
        b = t.cross(a)
        u = i / (n - 1)
        for k in range(sides):
            w = k / sides * math.tau + twist * i
            pts.append(c + (a * math.cos(w) + b * math.sin(w)) * radii(u))
            tone.append(u)
        if i:
            for k in range(sides):
                j = (k + 1) % sides
                q = (i - 1) * sides
                faces.append((q + k, q + j, q + sides + j, q + sides + k))
    pts.append(path[-1] + (path[-1] - path[-2]) * 0.5)
    tone.append(1.0)
    top = (n - 1) * sides
    faces += [(top + k, top + (k + 1) % sides, len(pts) - 1) for k in range(sides)]
    return toned(pts, faces, tone)


def toned(pts, faces, tone):
    return pts, faces, [[(tone[i],) * 3 for i in f] for f in faces]


def horn(points, thick, n=9, sides=6, rings=0.0, twist=0.0):
    """rings above 0 gives each segment a raised edge, as on the horn of a ram."""
    if rings:
        path, wide = [], []
        smooth_path = curve(points, n)
        for i, p in enumerate(smooth_path[:-1]):
            r = thick * (1 - i / (n - 1)) ** 0.7
            path += [p, p.lerp(smooth_path[i + 1], 0.8)]
            wide += [r, r * (1 + rings)]
        return tube(path, lambda u: wide[round(u * (len(path) - 1))] + 0.006, sides, twist)
    return tube(curve(points, n), lambda u: thick * (1 - u) ** 0.8 + 0.006, sides, twist)


def curve(points, n):
    p = [Vector(q) for q in points]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    spans = len(p) - 3
    for i in range(n):
        t = i / (n - 1) * spans
        k = min(int(t), spans - 1)
        t -= k
        a, b, c, d = p[k:k + 4]
        out.append(0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out


def fan(ribs, notch=0.35, steps=5):
    """Torn skin between ribs. Each edge is cut back between two ribs, so the spikes stand free."""
    ribs = [curve(r, steps + 1) for r in ribs]
    pts, faces, tone = [], [], []
    for a, b in zip(ribs, ribs[1:]):
        base = len(pts)
        for i in range(steps + 1):
            u = i / steps
            for j in range(3):
                v = j / 2
                reach = u * (1 - notch * (1.0 if j == 1 else 0.28))
                k = min(int(reach * steps), steps - 1)
                f = reach * steps - k
                pts.append(a[k].lerp(a[k + 1], f).lerp(b[k].lerp(b[k + 1], f), v))
                tone.append(u)
        for i in range(steps):
            for j in range(2):
                q = base + i * 3 + j
                faces += [(q, q + 1, q + 4), (q, q + 4, q + 3)]
    return toned(pts, faces, tone)
