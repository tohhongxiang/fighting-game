import math, random
import bpy, numpy as np, openvdb
from mathutils import Vector, kdtree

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


def coords(ob):
    a = np.empty(len(ob.data.vertices) * 3, np.float32)
    ob.data.vertices.foreach_get('co', a)
    return a.reshape(-1, 3)


def normals(ob):
    a = np.empty(len(ob.data.vertices) * 3, np.float32)
    ob.data.vertex_normals.foreach_get('vector', a)
    return a.reshape(-1, 3)


def place(ob, pts):
    ob.data.vertices.foreach_set('co', np.asarray(pts, np.float32).ravel())
    ob.data.update()


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise(p, scale, seed=0):
    q = p * scale + seed * 17.31
    i = np.floor(q).astype(np.int64)
    f = (q - i).astype(np.float32)
    f = f * f * (3 - 2 * f)
    def h(o):
        n = (i[:, 0] + o[0]) * 374761393 + (i[:, 1] + o[1]) * 668265263 + (i[:, 2] + o[2]) * 2147483647
        n = (n ^ (n >> 13)) * 1274126177
        return ((n ^ (n >> 16)) & 0xffff).astype(np.float32) / 65535.0
    out = 0
    for o in ((0, 0, 0), (1, 0, 0), (0, 1, 0), (1, 1, 0), (0, 0, 1), (1, 0, 1), (0, 1, 1), (1, 1, 1)):
        w = 1
        for k in range(3):
            w = w * (f[:, k] if o[k] else 1 - f[:, k])
        out = out + w * h(o)
    return out


def scales(pts, nrm, size, flow, seed=1, count=26000):
    """Reptile scales: cells from seeds with a local size, domed, keeled and shingled along the flow."""
    rnd = np.random.default_rng(seed)
    pick = pts[rnd.integers(0, len(pts), count)]
    want = size(pick)
    cell = float(want.max())
    grid, seeds = {}, []
    for q, r in zip(pick, want):
        key = tuple((q // cell).astype(int))
        near = False
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for dz in (-1, 0, 1):
                    for s, sr in grid.get((key[0] + dx, key[1] + dy, key[2] + dz), ()):
                        if (q[0] - s[0]) ** 2 + (q[1] - s[1]) ** 2 + (q[2] - s[2]) ** 2 < (min(r, sr) * 0.92) ** 2:
                            near = True
                            break
        if not near:
            grid.setdefault(key, []).append((q, r))
            seeds.append((q, r))
    centre = np.array([s[0] for s in seeds], np.float32)
    big = np.array([s[1] for s in seeds], np.float32)
    tree = kdtree.KDTree(len(seeds))
    for i, c in enumerate(centre):
        tree.insert(c, i)
    tree.balance()
    a = np.empty(len(pts), np.int32)
    d1 = np.empty(len(pts), np.float32)
    d2 = np.empty(len(pts), np.float32)
    find = tree.find_n
    for i, p in enumerate(pts.tolist()):
        r = find(p, 2)
        a[i], d1[i], d2[i] = r[0][1], r[0][2], r[1][2]
    r = big[a]
    edge = np.clip((d2 - d1) / r, 0, 1)
    way = flow(pts)
    way = way - nrm * (way * nrm).sum(1, keepdims=True)
    way /= np.linalg.norm(way, axis=1, keepdims=True) + 1e-6
    side = np.cross(way, nrm)
    off = pts - centre[a]
    along = (off * way).sum(1) / r
    across = (off * side).sum(1) / r
    dome = smooth(0.0, 0.42, edge)
    keel = np.exp(-(across * 7.0) ** 2) * smooth(0.0, 0.5, edge)
    tone = rnd.random(len(seeds)).astype(np.float32)[a]
    return dict(edge=edge, dome=dome, keel=keel, along=along, r=r, tone=tone, cell=a)


def paint(ob, name, rgb):
    at = ob.data.color_attributes.new(name, 'FLOAT_COLOR', 'POINT')
    buf = np.ones((len(ob.data.vertices), 4), np.float32)
    buf[:, :3] = rgb
    at.data.foreach_set('color', buf.ravel())


def low_copy(ob, name, tris, mirror=True):
    lo = ob.copy()
    lo.data = ob.data.copy()
    lo.name = name
    bpy.context.collection.objects.link(lo)
    pick(lo)
    m = lo.modifiers.new('d', 'DECIMATE')
    m.ratio = tris / max(sum(len(p.vertices) - 2 for p in lo.data.polygons), 1)
    m.use_symmetry = mirror
    m.symmetry_axis = 'X'
    bpy.ops.object.modifier_apply(modifier='d')
    lo.data.shade_smooth()
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=0.004)
    bpy.ops.object.mode_set(mode='OBJECT')
    return lo


def pick(ob, *more):
    bpy.ops.object.select_all(action='DESELECT')
    for o in more:
        o.select_set(True)
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob


def bake(high, low, size, path, cage, attr='mask'):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    prefs = bpy.context.preferences.addons['cycles'].preferences
    prefs.compute_device_type = 'OPTIX'
    prefs.refresh_devices()
    for d in prefs.devices:
        d.use = d.type == 'OPTIX'
    sc.cycles.device = 'GPU'
    mat = bpy.data.materials.new('bake')
    mat.use_nodes = True
    nt = mat.node_tree
    tex = nt.nodes.new('ShaderNodeTexImage')
    low.data.materials.clear()
    low.data.materials.append(mat)
    glow = bpy.data.materials.new('mask')
    glow.use_nodes = True
    gt = glow.node_tree
    gt.nodes.clear()
    out, em, at = gt.nodes.new('ShaderNodeOutputMaterial'), gt.nodes.new('ShaderNodeEmission'), gt.nodes.new('ShaderNodeVertexColor')
    at.layer_name = attr
    gt.links.new(at.outputs['Color'], em.inputs['Color'])
    gt.links.new(em.outputs[0], out.inputs[0])
    high.data.materials.clear()
    high.data.materials.append(glow)
    sc.render.bake.use_selected_to_active = True
    sc.render.bake.cage_extrusion = cage
    sc.render.bake.max_ray_distance = cage * 2.5
    sc.render.bake.margin = 12
    got = {}
    for kind, samples in (('NORMAL', 4), ('EMIT', 4), ('AO', 64)):
        im = bpy.data.images.new(kind + low.name, size, size, float_buffer=True, is_data=True)
        tex.image = im
        nt.nodes.active = tex
        sc.cycles.samples = samples
        pick(low, high)
        bpy.ops.object.bake(type=kind)
        a = np.empty(size * size * 4, np.float32)
        im.pixels.foreach_get(a)
        got[kind] = a.reshape(size, size, 4)
        bpy.data.images.remove(im)
    mask = got['EMIT']
    mask[:, :, 0] *= 0.25 + 0.75 * got['AO'][:, :, 0]
    save(got['NORMAL'], path + '_n.png')
    save(mask, path + '_m.png')


def save(a, path):
    h, w = a.shape[:2]
    im = bpy.data.images.new('out', w, h, is_data=True)
    b = np.ones((h, w, 4), np.float32)
    b[:, :, :3] = np.clip(a[:, :, :3], 0, 1)
    im.pixels.foreach_set(b.ravel())
    im.filepath_raw = path
    im.file_format = 'PNG'
    im.save()
    bpy.data.images.remove(im)


def tube(path, radii, sides=8, rings=0.0, ring_count=9, twist=0.0):
    """A curved spike: horns, teeth and spines. Returns points, faces and a value from 0 at the root to 1 at the tip."""
    path = [Vector(p) for p in path]
    n = len(path)
    pts, faces, tone = [], [], []
    a = None
    for i, c in enumerate(path):
        t = (path[min(i + 1, n - 1)] - path[max(i - 1, 0)]).normalized()
        a = (a - t * a.dot(t)).normalized() if a else t.orthogonal().normalized()
        b = t.cross(a)
        u = i / (n - 1)
        r = radii(u) * (1 + rings * (0.5 + 0.5 * math.cos(u * ring_count * math.tau)) * (1 - u))
        for k in range(sides):
            w = k / sides * math.tau + twist * u
            pts.append(c + (a * math.cos(w) + b * math.sin(w)) * r)
            tone.append(u)
        if i:
            for k in range(sides):
                j = (k + 1) % sides
                q = (i - 1) * sides
                faces.append((q + k, q + j, q + sides + j, q + sides + k))
    pts.append(path[-1] + (path[-1] - path[-2]) * 0.4)
    tone.append(1.0)
    top = (n - 1) * sides
    for k in range(sides):
        faces.append((top + k, top + (k + 1) % sides, len(pts) - 1))
    return pts, faces, tone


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


class Bits:
    def __init__(self):
        self.pts, self.faces, self.tone = [], [], []

    def put(self, part, mirror=False):
        for side in ((1, -1) if mirror else (1,)):
            base = len(self.pts)
            pts, faces, tone = part
            self.pts += [Vector((p[0] * side, p[1], p[2])) for p in pts]
            self.faces += [tuple(base + i for i in (f if side > 0 else f[::-1])) for f in faces]
            self.tone += tone
        return self

    def mesh(self, name):
        ob = make(name, self.pts, self.faces)
        paint(ob, 'Color', np.repeat(np.array(self.tone, np.float32)[:, None], 3, 1))
        return ob
