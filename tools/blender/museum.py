"""Builds the museum pieces: blender -b --factory-startup -P museum.py -- <out folder>

Colour of a corner: (shade, kind / 15, occlusion). UV: metres on the face. UV2: size of the face, 0 on a round surface."""
import math, os, random, sys
import bmesh, bpy
from mathutils import Matrix
from mathutils.bvhtree import BVHTree
sys.path.insert(0, os.path.dirname(__file__))
import sculpt
from sculpt import *

STONE, DARK, METAL, POT, RAW, BONE, WALL, WOOD, PAINT, LAMP, VELVET, IRON, CLOTH = (k / 15 for k in range(13))
rnd = random.Random(5)


class Bits(sculpt.Bits):
    def __init__(self):
        super().__init__()
        self.uv = []

    def put(self, part, mirror=False):
        super().put(part[:3], mirror)
        flat = part[3] if len(part) > 3 else [[(0, 0, 0, 0)] * len(f) for f in part[1]]
        for side in ((1, -1) if mirror else (1,)):
            self.uv += [c if side > 0 else c[::-1] for c in flat]
        return self

    def skin(self, ob, colour):
        count = len(self.faces)
        super().skin(ob, colour)
        self.uv += [[(0, 0, 0, 0)] * len(f) for f in self.faces[count:]]
        return self

    def mesh(self, name, reach=1.6, ground=True, crease=36):
        ob = super().mesh(name)
        me = ob.data
        for title, a in (('UVMap', 0), ('Size', 2)):
            layer = me.uv_layers.new(name=title)
            layer.data.foreach_set('uv', [x for face in self.uv for c in face for x in (c[a], 1 - c[a + 1])])
        shadow(me, reach, ground)
        me.set_sharp_from_angle(angle=math.radians(crease))
        return ob


def shadow(me, reach, ground):
    """Bakes occlusion into the blue channel."""
    pts = [v.co.copy() for v in me.vertices]
    faces = [tuple(p.vertices) for p in me.polygons]
    if ground:
        n = len(pts)
        pts += [Vector(p) for p in ((-40, 0, -40), (-40, 0, 40), (40, 0, 40), (40, 0, -40))]
        faces.append((n, n + 1, n + 2, n + 3))
    tree = BVHTree.FromPolygons(pts, faces)
    rays = []
    for i in range(28):
        y = 1 - (i + 0.5) / 28
        r, w = math.sqrt(1 - y * y), i * 2.39996
        rays.append(Vector((math.cos(w) * r, math.sin(w) * r, y)))
    at = me.color_attributes['Color']
    seen = {}
    for p in me.polygons:
        n = p.normal
        turn = n.to_track_quat('Z', 'Y')
        for i in p.loop_indices:
            v = me.vertices[me.loops[i].vertex_index].co
            key = (round(v.x, 3), round(v.y, 3), round(v.z, 3), round(n.x, 1), round(n.y, 1), round(n.z, 1))
            if key not in seen:
                spot = v.lerp(p.center, 0.06) + n * 0.015
                dark = 0.0
                for ray in rays:
                    far = tree.ray_cast(spot, turn @ ray, reach)[3]
                    dark += 1 - far / reach if far is not None else 0
                seen[key] = max(1 - 1.35 * dark / len(rays), 0.0)
            c = at.data[i].color
            at.data[i].color = (c[0], c[1], seen[key], 1.0)
    flat = me.uv_layers['Size'].data
    soft = {}
    for i, loop in enumerate(me.loops):
        if flat[i].uv[0] == 0:
            soft.setdefault(loop.vertex_index, []).append(i)
    tone = {v: sum(at.data[i].color[2] for i in rows) / len(rows) for v, rows in soft.items()}
    for _ in range(2):
        sums = {v: [t * 2, 2] for v, t in tone.items()}
        for e in me.edges:
            a, b = e.vertices
            if a in tone and b in tone:
                sums[a][0] += tone[b]
                sums[a][1] += 1
                sums[b][0] += tone[a]
                sums[b][1] += 1
        tone = {v: s / n for v, (s, n) in sums.items()}
    for v, rows in soft.items():
        for i in rows:
            c = at.data[i].color
            at.data[i].color = (c[0], c[1], tone[v], 1.0)


def turned(rings, sides=20, kind=STONE, shade=0.8, flutes=0, deep=0.07, at=(0, 0, 0), squash=1.0, chips=0.0, caps=True):
    """Rings of (height, radius). flutes cuts that many round grooves."""
    at = Vector(at)
    n = flutes * 4 if flutes else sides
    tall = max(rings[-1][0] - rings[0][0], 0.01)
    pts, faces, rgb, uv = [], [], [], []
    for y, r in rings:
        for k in range(n):
            w = k / n * math.tau
            q = r
            if flutes:
                f = k % 4
                q = r * (1 - deep * (0, 0.72, 1, 0.72)[f])
                if f == 0 and rnd.random() < chips:
                    q *= 1 - deep * rnd.uniform(0.3, 0.9)
            pts.append(at + Vector((math.cos(w) * q, y, math.sin(w) * q * squash)))
    for i in range(1, len(rings)):
        for k in range(n):
            j, q = (k + 1) % n, (i - 1) * n
            faces.append((q + k, q + n + k, q + n + j, q + j))
            edge = [1.0 if not flutes else 1.08 if m % 4 == 0 else 0.94 for m in (k, k, k + 1, k + 1)]
            rgb.append([(shade * e, kind, 0.0) for e in edge])
            v0, v1 = (rings[i - 1][0] - rings[0][0]) / tall, (rings[i][0] - rings[0][0]) / tall
            uv.append([(k / n, v0, 0, 0), (k / n, v1, 0, 0), ((k + 1) / n, v1, 0, 0), ((k + 1) / n, v0, 0, 0)])
    if caps:
        for base, up in ((0, 0), ((len(rings) - 1) * n, 1)):
            ring = tuple(range(base, base + n))
            faces.append(ring if up == 0 else ring[::-1])
            rgb.append([(shade * (1.04 if up else 0.6), kind, 0.0)] * n)
            uv.append([(0, up, 0, 0)] * n)
    return pts, faces, rgb, uv


def swell(y0, y1, r, out, n=5):
    """A round moulding between two heights."""
    return [(y0 + (y1 - y0) * i / n, r + out * math.sin(i / n * math.pi)) for i in range(n + 1)]


def block(at, size, kind=STONE, shade=0.8, turn=None, chip=0.0):
    a = Vector(at)
    m = turn or Matrix.Identity(3)
    pts = [a + m @ Vector((x * size[0] / 2 + rnd.uniform(-chip, chip), y * size[1] / 2 + rnd.uniform(-chip, chip), z * size[2] / 2 + rnd.uniform(-chip, chip))) for y in (-1, 1) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    faces = [(3, 2, 1, 0)[::-1], (4, 5, 6, 7)[::-1], (0, 1, 5, 4)[::-1], (1, 2, 6, 5)[::-1], (2, 3, 7, 6)[::-1], (3, 0, 4, 7)[::-1]]
    return pts, faces, [[(shade * rnd.uniform(0.97, 1.03), kind, 0.0)] * 4 for _ in faces], [squared(pts, f) for f in faces]


def squared(pts, f):
    """Metres along the two sides of a quad."""
    a, b, _, d = (pts[i] for i in f)
    w, h = (b - a).length, (d - a).length
    return [(0, 0, w, h), (w, 0, w, h), (w, h, w, h), (0, h, w, h)]


def quad(b, corners, kind, shade, wear=True):
    pts = [Vector(c) for c in corners]
    b.put((pts, [(0, 1, 2, 3)], [[(shade, kind, 0.0)] * 4], [squared(pts, (0, 1, 2, 3)) if wear else [(0, 0, 0, 0)] * 4]))


def pipe(points, radius, sides=6, kind=METAL, shade=0.7, n=0):
    t = tube(curve(points, n) if n else points, radius if callable(radius) else lambda u: radius, sides)
    return t[0], t[1], [[(shade, kind, 0.0)] * len(f) for f in t[1]]


def beads(b, y, r, n, size, kind=STONE, shade=0.86, z=0.0):
    for k in range(n):
        w = k / n * math.tau
        o = Vector((math.cos(w), 0, math.sin(w)))
        b.put(turned([(-size, 0.02), (-size * 0.5, size * 0.55), (size * 0.4, size * 0.62), (size, 0.05)], 6, kind, shade, at=o * r + Vector((0, y, z)), caps=False))


def pillar():
    b = Bits()
    b.put(block((0, 0.22, 0), (3.7, 0.44, 3.7), DARK, 0.75))
    b.put(block((0, 0.56, 0), (3.4, 0.24, 3.4), shade=0.86))
    b.put(turned([(0.68, 1.68)] + swell(0.7, 0.98, 1.62, 0.2) + [(1.04, 1.62), (1.1, 1.52), (1.2, 1.52)] + swell(1.24, 1.42, 1.54, 0.12) + [(1.5, 1.5)], 40, shade=0.86))
    b.put(turned([(1.5, 1.5), (1.62, 1.5), (2.3, 1.5), (3.0, 1.49), (3.7, 1.47), (4.4, 1.45), (5.0, 1.42), (5.3, 1.4)], flutes=20, deep=0.085, chips=0.09, shade=0.84))
    b.put(turned([(5.3, 1.46)] + swell(5.32, 5.46, 1.42, 0.08) + [(5.5, 1.36), (5.66, 1.4), (5.86, 1.56), (6.08, 1.74), (6.22, 1.8), (6.3, 1.76)], 40, shade=0.86))
    beads(b, 5.92, 1.62, 22, 0.17)
    for x, z in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
        volute = [(1.5 * x + math.cos(a) * (0.38 - 0.045 * a) * x * -0.7, 5.88 + math.sin(a) * (0.38 - 0.045 * a), 1.5 * z + math.cos(a) * (0.38 - 0.045 * a) * z * -0.7) for a in [q * 0.55 for q in range(14)]]
        b.put(pipe(volute, lambda u: 0.12 - 0.05 * u, 6, STONE, 0.9))
    b.put(block((0, 6.4, 0), (3.5, 0.2, 3.5), shade=0.9))
    b.put(block((0, 6.65, 0), (3.72, 0.3, 3.72), shade=0.92, chip=0.02))
    b.put(block((0, 6.81, 0), (3.1, 0.04, 3.1), DARK, 0.8))
    b.put(block((0, 6.84, 0), (2.6, 0.06, 2.6), shade=0.88, chip=0.01))
    b.put(turned([(6.86, 0.62), (6.9, 0.58), (6.9, 0.1)], 28, DARK, 0.9))
    return b


def colonnade():
    b = Bits()
    b.put(block((0, 0.5, 0), (5.0, 1.0, 5.0), DARK, 0.72))
    b.put(block((0, 1.12, 0), (4.6, 0.24, 4.6), shade=0.8))
    b.put(turned([(1.2, 2.2)] + swell(1.24, 1.66, 2.0, 0.24) + [(1.74, 1.92), (1.86, 1.86)] + swell(1.9, 2.14, 1.84, 0.14) + [(2.3, 1.78)], 40, shade=0.82))
    b.put(turned([(2.3, 1.75)] + [(2.6 + 17.0 * i / 9, 1.75 - 0.3 * (i / 9) ** 1.6) for i in range(10)] + [(20.0, 1.44)], flutes=20, deep=0.085, chips=0.07, shade=0.8))
    b.put(turned([(20.0, 1.5)] + swell(20.02, 20.24, 1.48, 0.12) + [(20.3, 1.44), (20.7, 1.6), (21.2, 2.0), (21.5, 2.3), (21.6, 2.3)], 40, shade=0.84))
    for ring, (y, r, n) in enumerate(((20.75, 1.62, 10), (21.15, 1.95, 10))):
        for k in range(n):
            w = (k + ring * 0.5) / n * math.tau
            o = Vector((math.cos(w), 0, math.sin(w)))
            side = Vector((-o.z, 0, o.x))
            foot, tip = o * r + Vector((0, y - 0.5, 0)), o * (r + 0.42) + Vector((0, y + 0.32, 0))
            leaf = [foot - side * 0.36, foot + side * 0.36, foot.lerp(tip, 0.65) + side * 0.34 + o * 0.12, tip, foot.lerp(tip, 0.65) - side * 0.34 + o * 0.12, foot.lerp(tip, 0.5) + o * 0.2]
            f = [(0, 1, 5), (1, 2, 5), (2, 3, 5), (3, 4, 5), (4, 0, 5)]
            b.put((leaf, f + [q[::-1] for q in f], [[(0.88, STONE, 0.0)] * 3] * 10))
    b.put(block((0, 22.0, 0), (5.2, 0.8, 5.2), shade=0.86))
    return b


def meander(b, x0, x1, y, z, size, kind, shade, out):
    n = max(int((x1 - x0) / (size * 1.1)), 1)
    step = (x1 - x0) / n
    t = size * 0.15
    for i in range(n):
        x = x0 + step * i
        for ax, ay, bx, by in ((0, 0, 0, 1), (0, 1, 0.78, 1), (0.78, 1, 0.78, 0.3), (0.78, 0.3, 0.36, 0.3), (0.36, 0.3, 0.36, 0.66), (0, 0, 1.0, 0)):
            cx, cy = x + step * (ax + bx) / 2, y + size * (ay + by) / 2
            b.put(block((cx, cy, z), (abs(bx - ax) * step + t, abs(by - ay) * size + t, out), kind, shade))


def painting(b, x, y, z, w, h, seed, face, lamp=True):
    for wide, out, tone in ((0.42, 0.14, 0.62), (0.3, 0.24, 0.8), (0.12, 0.17, 0.9)):
        g = wide - 0.1
        for ax, ay, sx, sy in ((0, h / 2 + g / 2, w + 2 * g, 0.12), (0, -h / 2 - g / 2, w + 2 * g, 0.12), (w / 2 + g / 2, 0, 0.12, h + 2 * g), (-w / 2 - g / 2, 0, 0.12, h + 2 * g)):
            b.put(block((x + ax, y + ay, z + face * out / 2), (sx + 0.06, sy + 0.06, out), METAL, tone))
    c = [(x - w / 2 * face, y - h / 2, z + 0.08 * face), (x + w / 2 * face, y - h / 2, z + 0.08 * face), (x + w / 2 * face, y + h / 2, z + 0.08 * face), (x - w / 2 * face, y + h / 2, z + 0.08 * face)]
    quad(b, c, PAINT, (seed % 16) / 16 + 0.03)
    if lamp:
        b.put(block((x, y + h / 2 + 0.36, z + face * 0.42), (min(w * 0.4, 2.4), 0.09, 0.2), METAL, 0.6))
        b.put(block((x, y + h / 2 + 0.3, z + face * 0.42), (min(w * 0.38, 2.3), 0.05, 0.14), LAMP, 0.7))
        b.put(block((x, y + h / 2 + 0.4, z + face * 0.22), (0.08, 0.06, 0.44), METAL, 0.6))


def partition(seed):
    b = Bits()
    b.put(block((0, 0.2, 0), (8.0, 0.4, 1.3), DARK, 0.72))
    b.put(block((0, 0.46, 0), (7.9, 0.12, 1.08), METAL, 0.6))
    b.put(block((0, 1.75, 0), (7.7, 2.8, 0.85), STONE, 0.86))
    b.put(block((0, 3.14, 0), (7.95, 0.12, 1.08), STONE, 0.8))
    b.put(block((0, 3.3, 0), (8.0, 0.2, 1.22), STONE, 0.94, chip=0.015))
    for x in (-3.75, 3.75):
        b.put(block((x, 1.75, 0), (0.6, 2.7, 1.08), STONE, 0.9))
        for face in (1, -1):
            b.put(block((x, 1.75, 0.55 * face), (0.36, 2.2, 0.06), DARK, 0.75))
    for face in (1, -1):
        if seed % 2:
            painting(b, 0, 1.76, 0.42 * face, 4.8, 1.75, seed + face, face)
        else:
            painting(b, -1.75, 1.76, 0.42 * face, 2.3, 1.75, seed + face, face)
            painting(b, 1.75, 1.76, 0.42 * face, 2.3, 1.75, seed + 5 + face, face)
        b.put(block((0 if seed % 2 == 0 else 3.05, 1.5, 0.45 * face), (0.42, 0.3, 0.05), METAL, 0.85))
    return b


def maze():
    b = Bits()
    b.put(block((0, 1.9, 0), (7.9, 3.7, 1.2), RAW, 0.5))
    for row in range(4):
        n = 5 if row % 2 else 4
        for i in range(n):
            w = 8.0 / n
            b.put(block((-4 + w * (i + 0.5), 0.48 + row * 0.93, 0), (w - 0.07, 0.86, 1.5 + rnd.uniform(-0.1, 0.1)), STONE if rnd.random() < 0.6 else DARK, 0.78, chip=0.045))
    b.put(block((0, 3.85, 0), (8.1, 0.32, 1.75), DARK, 0.85, chip=0.04))
    for face in (1, -1):
        meander(b, -3.7, 3.7, 1.75, 0.8 * face, 0.95, METAL, 0.7, 0.14)
    return b


def plinth(b, wide=1.7, tall=0.95, low=0.0, kind=STONE):
    b.put(block((0, low + 0.14, 0), (wide + 0.4, 0.28, wide + 0.4), DARK, 0.72))
    b.put(block((0, low + 0.32, 0), (wide + 0.2, 0.08, wide + 0.2), kind, 0.84))
    b.put(block((0, low + (0.36 + tall) / 2, 0), (wide, tall - 0.36, wide), kind, 0.8))
    b.put(block((0, low + tall + 0.02, 0), (wide + 0.12, 0.08, wide + 0.12), kind, 0.84))
    b.put(block((0, low + tall + 0.1, 0), (wide + 0.22, 0.08, wide + 0.22), kind, 0.9))
    b.put(block((0, low + tall * 0.62, wide / 2 + 0.02), (wide * 0.5, tall * 0.26, 0.05), METAL, 0.85))


def statue(kind):
    """A marble figure on a plinth, about as tall as the hero twice."""
    f = Field((-1.7, 0.95, -1.4), (1.7, 5.8, 1.4), 0.03)
    f.add(f.cone((0.26, 2.9, 0), (0.34, 1.9, 0.12), 0.25, 0.16))
    f.add(f.ball((0.33, 1.62, 0.02), (0.17, 0.3, 0.17)), 0.08)
    f.add(f.cone((0.34, 1.9, 0.12), (0.36, 1.18, -0.02), 0.15, 0.09), 0.05)
    f.add(f.cone((0.34, 1.12, 0.0), (0.4, 1.08, 0.3), 0.11, 0.08), 0.05)
    f.add(f.ball((0, 2.95, 0), (0.42, 0.32, 0.3)), 0.12)
    f.add(f.cone((0, 3.1, 0), (0, 3.9, 0.02), 0.3, 0.42, (1.05, 1, 0.72)), 0.12)
    f.add(f.ball((0.19, 3.86, 0.22 if kind == 'spear' else 0.24), (0.23, 0.17, 0.09 if kind == 'spear' else 0.13)), 0.08)
    for i in range(3):
        f.add(f.ball((0.1, 3.58 - 0.17 * i, 0.235 - 0.012 * i), (0.1, 0.075, 0.05)), 0.05)
    f.cut(f.cone((0, 3.2, 0.36), (0, 3.75, 0.4), 0.03, 0.03), 0.06)
    f.add(f.cone((0, 4.1, 0), (0, 4.5, 0.04), 0.15, 0.14), 0.08)
    f.add(f.ball((0, 4.78, 0.06), (0.22, 0.3, 0.26)), 0.05)
    f.add(f.ball((0, 4.86, -0.04), (0.27, 0.27, 0.28)), 0.04)
    f.add(f.cone((0, 4.82, 0.3), (0, 4.68, 0.37), 0.04, 0.05), 0.03)
    f.cut(f.ball((0.095, 4.81, 0.31), (0.06, 0.04, 0.06)), 0.03)
    f.add(f.cone((0.03, 4.88, 0.3), (0.16, 4.87, 0.25), 0.03, 0.025), 0.03)
    f.add(f.ball((0, 4.6, 0.3), (0.075, 0.03, 0.04)), 0.02)
    f.add(f.ball((0, 4.5, 0.24), (0.09, 0.07, 0.08)), 0.05)
    for i in range(22):
        w, r = i * 2.39996, math.sqrt((i + 0.5) / 22)
        f.add(f.ball((math.cos(w) * r * 0.27, 4.9 + 0.2 * math.sqrt(max(1 - r * r, 0)), math.sin(w) * r * 0.27 - 0.08), 0.075, mirror=False), 0.025)
    f.add(f.cone((0.12, 4.05, 0.05), (0.42, 4.08, 0.0), 0.14, 0.17), 0.1)
    f.add(f.cone((0.44, 4.08, 0), (0.72, 3.55, 0.05), 0.17, 0.13, mirror=False), 0.08)
    if kind == 'spear':
        f.add(f.cone((0.72, 3.55, 0.05), (0.95, 3.95, 0.35), 0.11, 0.08, mirror=False), 0.05)
        f.add(f.cone((-0.44, 4.08, 0), (-0.78, 3.6, 0.15), 0.15, 0.11, mirror=False), 0.08)
        f.add(f.cone((-0.78, 3.6, 0.15), (-0.62, 3.2, 0.55), 0.11, 0.08, mirror=False), 0.05)
        f.add(f.cone((0, 5.12, -0.34), (0, 5.2, 0.2), 0.1, 0.1), 0.05)
        f.add(f.cone((0, 3.1, 0), (0, 2.35, 0.02), 0.36, 0.64, (1, 1, 0.82)), 0.03)
        f.cut(f.ball((0, 1.72, 0.02), (0.9, 0.42, 0.8)), 0.03)
        f.add(f.cone((0.33, 2.15, 0.08), (0.35, 1.3, 0.0), 0.185, 0.13), 0.03)
        for i in range(13):
            w = i / 13 * math.tau
            f.cut(f.cone((math.sin(w) * 0.5, 2.95, math.cos(w) * 0.42), (math.sin(w) * 0.72, 2.1, math.cos(w) * 0.6), 0.02, 0.13, mirror=False), 0.015)
    else:
        f.add(f.cone((0.72, 3.55, 0.05), (0.88, 3.0, 0.22), 0.13, 0.08, mirror=False), 0.05)
        f.cut(f.ball((0.95, 2.86, 0.22), (0.24, 0.2, 0.24), mirror=False), 0.01)
        f.add(f.cone((-0.44, 4.08, 0), (-0.66, 4.6, 0.1), 0.17, 0.12, mirror=False), 0.08)
        f.add(f.cone((-0.66, 4.6, 0.1), (-0.42, 5.15, 0.22), 0.12, 0.08, mirror=False), 0.05)
        f.add(f.ball((-0.34, 5.3, 0.27), (0.13, 0.13, 0.07), mirror=False), 0.05)
        f.add(f.ball((0, 5.05, -0.28), (0.17, 0.16, 0.17)), 0.05)
        for i in range(12):
            w = i / 12 * math.tau
            f.add(f.ball((math.sin(w) * 0.36, 3.18, math.cos(w) * 0.27), 0.075, mirror=False), 0.05)
        f.add(f.cone((0, 2.9, 0), (0, 1.15, -0.05), 0.42, 0.68, (1, 1, 0.75)), 0.1)
        for i in range(17):
            w = i / 17 * math.tau + 0.1 * math.sin(i * 2.3)
            f.cut(f.cone((math.sin(w) * 0.52, 2.7 + 0.2 * math.sin(i * 1.7), math.cos(w) * 0.4), (math.sin(w + 0.1) * 0.75, 1.05, math.cos(w + 0.1) * 0.56 - 0.05), 0.02, 0.14, mirror=False), 0.015)
        for i in range(6):
            f.cut(f.cone((-0.45 + 0.03 * i, 4.0 - 0.15 * i, 0.3), (0.42, 3.55 - 0.14 * i, 0.34), 0.035, 0.05, mirror=False), 0.012)
    ob = low_copy(f.mesh('s'), 15000, False)
    b = Bits().skin(ob, lambda c, n: (0.86 + 0.08 * n.y, STONE, 0.0))
    plinth(b)
    if kind == 'spear':
        b.put(turned([(1.1, 0.04), (5.6, 0.04), (5.65, 0.13), (6.1, 0.0)], 8, METAL, 0.7, at=(1.0, 0, 0.38)))
        rings = [(0.78, 0.0), (0.74, 0.05), (0.66, 0.05), (0.6, 0.02), (0.3, 0.12), (0.0, 0.16)]
        disc = [Vector((math.cos(k / 24 * math.tau) * r - 0.62, math.sin(k / 24 * math.tau) * r + 3.2, 0.68 + up)) for r, up in rings for k in range(24)]
        faces = [(i * 24 + k, i * 24 + (k + 1) % 24, i * 24 + 24 + (k + 1) % 24, i * 24 + 24 + k) for i in range(5) for k in range(24)]
        b.put((disc, faces + [f_[::-1] for f_ in faces], [[(0.8, METAL, 0.0)] * 4 for _ in faces] * 2))
    return b


def bust(kind):
    f = Field((-1.0, 1.9, -0.8), (1.0, 4.4, 0.9), 0.035)
    f.add(f.ball((0, 2.55, 0), (0.72, 0.42, 0.36)))
    f.cut(f.ball((0, 1.85, 0.0), (1.2, 0.45, 1.0)), 0.05)
    f.add(f.cone((0, 2.75, 0), (0, 3.25, 0.05), 0.2, 0.18), 0.1)
    f.add(f.ball((0, 3.6, 0.1), (0.3, 0.42, 0.36)), 0.05)
    f.add(f.cone((0, 3.62, 0.45), (0, 3.48, 0.52), 0.04, 0.06), 0.04)
    f.cut(f.ball((0.12, 3.64, 0.43), (0.07, 0.045, 0.08)), 0.03)
    f.add(f.ball((0, 3.34, 0.3), (0.2, 0.2, 0.22)), 0.05)
    if kind:
        for i in range(26):
            w, r = i * 2.39996, math.sqrt((i + 0.5) / 26)
            f.add(f.ball((math.cos(w) * r * 0.36, 3.72 + 0.32 * math.sqrt(max(1 - r * r, 0)), math.sin(w) * r * 0.4 - 0.02), 0.095, mirror=False), 0.03)
        for i in range(12):
            f.add(f.ball((0.24 * math.sin(i * 0.55 - 3), 3.12 - 0.05 * (i % 3), 0.32 + 0.05 * math.cos(i)), 0.09), 0.03)
    else:
        f.add(f.ball((0, 3.74, 0.02), (0.36, 0.4, 0.42)), 0.03)
        f.add(f.cone((0, 4.05, 0.34), (0, 3.9, -0.4), 0.07, 0.1), 0.04)
        f.add(f.cone((0.33, 3.7, 0.12), (0.26, 3.25, 0.3), 0.07, 0.05), 0.03)
    b = Bits().skin(low_copy(f.mesh('b'), 3600, False), lambda c, n: (0.86 + 0.08 * n.y, STONE if kind else METAL, 0.0))
    b.put(turned([(1.9, 0.42), (1.98, 0.42), (2.05, 0.26), (2.2, 0.2)], 20, STONE, 0.8))
    plinth(b, 1.2, 1.8)
    return b


def bull():
    """A bronze bull, the pride of the collection."""
    f = Field((-1.1, 0.9, -2.7), (1.1, 4.3, 2.9), 0.055)
    f.add(f.cone((0, 2.7, -1.3), (0, 2.85, 0.6), 0.6, 0.72, (0.85, 1, 1)))
    f.add(f.ball((0, 3.15, 0.75), (0.5, 0.62, 0.7)), 0.2)
    f.add(f.cone((0, 3.05, 1.1), (0, 3.0, 1.75), 0.5, 0.36, (0.8, 1, 1)), 0.15)
    f.add(f.cone((0, 3.05, 1.8), (0, 2.45, 2.45), 0.3, 0.2, (0.9, 1, 1)), 0.1)
    for z, front in ((0.75, 1), (-1.35, 0)):
        f.add(f.cone((0.34, 2.5, z), (0.4, 1.75, z + (0.12 if front else -0.18)), 0.32, 0.16), 0.12)
        f.add(f.cone((0.4, 1.75, z + (0.12 if front else -0.18)), (0.4, 1.1, z), 0.13, 0.1), 0.06)
        f.add(f.cone((0.4, 1.1, z + 0.05), (0.4, 1.04, z + 0.1), 0.15, 0.15), 0.04)
    f.add(f.cone((0.25, 3.3, 1.7), (0.55, 3.35, 1.6), 0.09, 0.05), 0.05)
    b = Bits().skin(low_copy(f.mesh('b'), 5200, False), lambda c, n: (0.62 + 0.12 * n.y, METAL, 0.0))
    for s in (1, -1):
        t = horn([(0.2 * s, 3.4, 1.8), (0.75 * s, 3.55, 1.9), (0.95 * s, 4.1, 2.1)], 0.13, 8, 8)
        b.put((t[0], t[1], [[(0.85, METAL, 0.0)] * len(q) for q in t[1]]))
    b.put(pipe([(0, 3.0, -1.85), (0, 3.1, -2.3), (0.15, 2.3, -2.5), (0.2, 1.7, -2.4)], lambda u: 0.07 + 0.05 * (u > 0.8), 7, METAL, 0.6, 12))
    b.put(block((0, 0.3, 0), (2.6, 0.6, 5.4), DARK, 0.75))
    b.put(block((0, 0.82, 0), (2.2, 0.44, 5.0), STONE, 0.84))
    b.put(block((1.12, 0.82, 0), (0.05, 0.26, 1.6), METAL, 0.85))
    b.put(block((-1.12, 0.82, 0), (0.05, 0.26, 1.6), METAL, 0.85))
    return b


SHAPES = {
    'amphora': [(0.0, 0.55), (0.14, 0.6), (0.24, 0.5), (0.3, 0.34), (0.5, 0.52), (0.8, 0.85), (1.15, 1.12), (1.5, 1.28), (1.8, 1.345), (2.1, 1.33), (2.4, 1.22), (2.65, 1.0), (2.85, 0.72), (2.98, 0.54), (3.2, 0.47), (3.42, 0.48), (3.52, 0.6), (3.62, 0.72), (3.76, 0.75), (3.82, 0.68), (3.8, 0.52), (3.5, 0.4), (3.0, 0.42)],
    'krater': [(0.0, 0.5), (0.12, 0.54), (0.24, 0.3), (0.36, 0.26), (0.5, 0.5), (0.8, 0.82), (1.2, 0.95), (1.7, 0.92), (2.1, 1.0), (2.3, 1.18), (2.36, 1.16), (2.2, 0.95), (1.7, 0.84)],
    'slim': [(0.0, 0.34), (0.1, 0.36), (0.2, 0.2), (0.6, 0.42), (1.2, 0.62), (1.8, 0.66), (2.2, 0.5), (2.45, 0.26), (3.0, 0.2), (3.2, 0.36), (3.26, 0.3), (3.0, 0.14)],
}


def pot(shape, sides=32, low=0.0, size=1.0, kind=POT, shade=0.8):
    return turned([(low + y * size, r * size) for y, r in SHAPES[shape]], sides, kind, shade, caps=False)


def amphora():
    b = Bits()
    b.put(pot('amphora', 40))
    b.put(turned([(0.0, 0.54), (0.01, 0.0)], 20, POT, 0.6))
    b.put(turned([(3.36, 0.43), (3.37, 0.01)], 20, IRON, 0.3))
    for s in (1, -1):
        b.put(pipe([(0.46 * s, 3.35, 0), (0.95 * s, 3.62, 0), (1.32 * s, 3.3, 0), (1.32 * s, 2.8, 0), (1.12 * s, 2.45, 0)], lambda u: 0.13 + 0.04 * abs(u - 0.5), 9, DARK, 0.34, 14))
    return b


def vase(kind):
    b = Bits()
    plinth(b, 1.5, 1.5)
    b.put(pot(kind, 28, 1.66, 0.82 if kind == 'krater' else 0.8))
    if kind == 'krater':
        for s in (1, -1):
            b.put(pipe([(0.72 * s, 2.5, 0), (1.05 * s, 2.55, 0), (1.12 * s, 3.05, 0), (0.86 * s, 3.4, 0)], 0.07, 7, DARK, 0.34, 9))
    else:
        b.put(pipe([(0.2, 4.1, 0), (0.62, 4.1, 0), (0.62, 3.6, 0), (0.42, 3.3, 0)], 0.06, 7, DARK, 0.34, 9))
    return b


def armour():
    b = Bits()
    plinth(b, 1.7, 1.0)
    f = Field((-1.0, 2.0, -0.7), (1.0, 3.9, 0.8), 0.04)
    f.add(f.cone((0, 2.5, 0), (0, 3.4, 0.04), 0.44, 0.58, (1, 1, 0.68)))
    f.add(f.ball((0.25, 3.25, 0.3), (0.28, 0.22, 0.14)), 0.06)
    for i in range(3):
        f.add(f.ball((0.13, 2.95 - 0.19 * i, 0.32), (0.14, 0.1, 0.08)), 0.04)
    f.add(f.cone((0.55, 3.45, 0), (0.72, 3.3, 0), 0.2, 0.2), 0.08)
    f.cut(f.ball((0, 3.85, 0.03), (0.32, 0.4, 0.4)), 0.04)
    f.cut(f.ball((0.98, 3.2, 0), (0.24, 0.4, 0.4)), 0.04)
    b.skin(low_copy(f.mesh('c'), 2600, False), lambda c, n: (0.78 + 0.1 * n.y, METAL, 0.0))
    for i in range(13):
        w = i / 13 * math.tau
        o = Vector((math.sin(w), 0, math.cos(w) * 0.75))
        b.put(block(o * 0.5 + Vector((0, 2.18, 0)), (0.22, 0.7, 0.05), VELVET, 0.55, Matrix.Rotation(w, 3, 'Y') @ Matrix.Rotation(-0.12, 3, 'X')))
    b.put(turned([(1.1, 0.4), (1.16, 0.4), (1.2, 0.07), (4.1, 0.07)], 12, WOOD, 0.6))
    h = Field((-0.6, 3.9, -0.7), (0.6, 5.3, 0.8), 0.035)
    h.add(h.ball((0, 4.55, 0), (0.36, 0.46, 0.46)))
    h.add(h.cone((0.2, 4.4, 0.2), (0.16, 4.05, 0.34), 0.17, 0.1), 0.06)
    h.cut(h.cone((0, 4.0, 0.5), (0, 4.5, 0.5), 0.09, 0.07), 0.03)
    h.cut(h.ball((0.15, 4.52, 0.44), (0.12, 0.08, 0.16)), 0.02)
    b.skin(low_copy(h.mesh('h'), 2000, False), lambda c, n: (0.84 + 0.1 * n.y, METAL, 0.0))
    crest = curve([(0, 4.75, 0.55), (0, 5.2, 0.3), (0, 5.3, -0.25), (0, 4.9, -0.7), (0, 4.4, -0.78)], 16)
    for p, q in zip(crest, crest[1:]):
        o = ((p + q) / 2 - Vector((0, 4.55, 0))).normalized()
        b.put(block((p + q) / 2 - o * 0.1, (0.1, 0.36, (q - p).length * 1.2), VELVET, 0.75, Matrix.Rotation(math.atan2(o.z, o.y), 3, 'X')))
    return b


def ship():
    """A trireme for the long glass case."""
    b = Bits()
    n, m = 22, 7
    pts, faces, rgb = [], [], []
    for i in range(n + 1):
        u = i / n * 2 - 1
        z = u * 2.5
        wide = 0.42 * (1 - abs(u) ** 3.2) ** 0.7 + 0.015
        keel = 1.62 + 0.42 * abs(u) ** 5
        rail = 2.12 + 0.34 * abs(u) ** 4
        for j in range(m + 1):
            w = j / m * math.pi
            pts.append(Vector((math.cos(w) * wide, rail - (rail - keel) * math.sin(w) ** 0.8, z)))
    for i in range(n):
        for j in range(m):
            q = i * (m + 1) + j
            faces.append((q, q + 1, q + m + 2, q + m + 1))
            rgb.append([(0.5 if j in (0, m - 1) else 0.8, WOOD, 0.0)] * 4)
    b.put((pts, faces + [f[::-1] for f in faces], rgb * 2))
    b.put(block((0, 2.08, 0), (0.62, 0.05, 3.6), WOOD, 0.95))
    b.put(pipe([(0, 1.72, 2.2), (0, 1.68, 2.95)], lambda u: 0.12 * (1 - 0.7 * u), 7, METAL, 0.8))
    b.put(pipe([(0, 2.4, -2.4), (0, 2.9, -2.75), (0, 3.2, -2.45), (0, 3.05, -2.2)], lambda u: 0.07 * (1 - 0.5 * u), 6, METAL, 0.8, 9))
    b.put(pipe([(0, 2.1, 0.1), (0, 4.4, 0.1)], 0.04, 7, WOOD, 0.6))
    b.put(pipe([(-1.15, 4.1, 0.14), (1.15, 4.1, 0.14)], 0.03, 6, WOOD, 0.6))
    sail = [Vector((x / 6 * 2.1 - 1.05, 4.08 - y / 5 * 1.5, 0.16 + 0.34 * math.sin(y / 5 * math.pi * 0.85) * (1 - (x / 3 - 1) ** 2 * 0.5))) for y in range(6) for x in range(7)]
    f = [(y * 7 + x, y * 7 + x + 7, y * 7 + x + 8, y * 7 + x + 1) for y in range(5) for x in range(6)]
    b.put((sail, f + [q[::-1] for q in f], [[(0.95, CLOTH, 0.0)] * 4] * 60))
    for i in range(15):
        z = -1.75 + 3.5 * i / 14
        for s in (1, -1):
            b.put(pipe([(0.36 * s, 2.02, z), (1.05 * s, 1.56, z - 0.2)], lambda u: 0.014 + 0.03 * (u > 0.75), 4, WOOD, 0.85))
    for z in (-1.4, 1.4):
        b.put(block((0, 1.55, z), (0.5, 0.24, 0.12), WOOD, 0.4))
    return b


def case(wide, deep, low, tall):
    """A display case. The glass is a separate piece."""
    b, g = Bits(), Bits()
    b.put(block((0, 0.12, 0), (wide - 0.2, 0.24, deep - 0.2), IRON, 0.5))
    b.put(block((0, 0.24 + (low - 0.24) / 2, 0), (wide, low - 0.24, deep), WOOD, 0.62))
    for z in (1, -1):
        n = max(round(wide / 1.3), 1)
        for i in range(n):
            b.put(block((-wide / 2 + wide * (i + 0.5) / n, 0.24 + (low - 0.24) / 2, deep / 2 * z), (wide / n - 0.24, low - 0.52, 0.05), WOOD, 0.75))
    b.put(block((0, low + 0.04, 0), (wide + 0.08, 0.08, deep + 0.08), METAL, 0.72))
    b.put(block((0, low + 0.1, 0), (wide - 0.12, 0.05, deep - 0.12), VELVET, 0.4))
    for s in (1, -1):
        b.put(block((0, low + tall + 0.05, s * (deep / 2 - 0.05)), (wide + 0.08, 0.1, 0.16), METAL, 0.7))
        b.put(block((s * (wide / 2 - 0.05), low + tall + 0.05, 0), (0.16, 0.1, deep - 0.24), METAL, 0.7))
        b.put(block((0, low + tall - 0.03, s * (deep / 2 - 0.14)), (wide - 0.3, 0.05, 0.08), LAMP, 0.85))
    for x in (1, -1):
        for z in (1, -1):
            b.put(block((x * (wide / 2 - 0.03), low + tall / 2 + 0.04, z * (deep / 2 - 0.03)), (0.07, tall, 0.07), METAL, 0.75))
    g.put(block((0, low + tall / 2 + 0.04, 0), (wide - 0.04, tall - 0.12, deep - 0.04), STONE, 1.0))
    return b, g


def relics(b, low, wide, seed):
    r = random.Random(seed)
    n = round(wide / 0.85)
    for i in range(n):
        x = -wide / 2 + wide * (i + 0.5) / n
        kind = (i + seed) % 4
        b.put(block((x, low + 0.18, 0), (0.6, 0.14, 0.7), STONE, 0.7))
        if kind == 0:
            b.put(turned([(low + 0.25 + y * 0.3, q * 0.3) for y, q in SHAPES['slim']], 18, POT, 0.8, at=(x, 0, 0), caps=False))
        elif kind == 1:
            b.put(turned([(low + 0.25, 0.1), (low + 0.4, 0.05), (low + 0.6, 0.26), (low + 0.85, 0.3), (low + 0.86, 0.27), (low + 0.62, 0.1)], 18, METAL, 0.85, at=(x, 0, 0), caps=False))
        elif kind == 2:
            for k in range(20):
                w = k / 20 * math.tau
                o = Vector((math.cos(w), math.sin(w), 0))
                b.put(block(Vector((x, low + 0.68, 0.05)) + o * 0.27, (0.16, 0.07, 0.03), METAL, 0.95, Matrix.Rotation(w + 0.7, 3, 'Z')))
        else:
            f = Field((x - 0.4, low + 0.2, -0.35), (x + 0.4, low + 0.95, 0.35), 0.03)
            f.d = np.minimum(f.d, np.sqrt((f.x - x) ** 2 / 0.05 + (f.y - low - 0.6) ** 2 / 0.075 + f.z ** 2 / 0.06) * 0.22 - 0.22)
            for s in (1, -1):
                f.cut(f.ball((x + 0.09 * s, low + 0.6, 0.23), (0.06, 0.05, 0.09), mirror=False), 0.02)
            b.skin(low_copy(f.mesh('m'), 500, False), lambda c, q: (0.9, METAL if seed % 2 else BONE, 0.0))


def stele():
    b = Bits()
    plinth(b, 1.6, 0.6)
    b.put(block((0, 2.2, 0), (1.5, 3.2, 0.34), DARK, 0.9, chip=0.03))
    b.put(block((0, 3.86, 0), (1.3, 0.2, 0.32), RAW, 0.8, chip=0.09))
    r = random.Random(3)
    for row in range(9):
        x = -0.58
        while x < 0.52:
            w = r.uniform(0.05, 0.14)
            for k in range(r.randint(1, 3)):
                b.put(block((x + r.uniform(0, w), 3.4 - row * 0.29 + r.uniform(-0.06, 0.06), 0.17), (r.choice((0.03, w)), r.choice((0.03, 0.14)), 0.02), METAL, 0.6))
            x += w + 0.09
    return b


def sarcophagus():
    b = Bits()
    b.put(block((0, 0.16, 0), (2.5, 0.32, 5.0), DARK, 0.72))
    b.put(block((0, 1.0, 0), (2.0, 1.4, 4.5), STONE, 0.82))
    b.put(block((0, 1.78, 0), (2.3, 0.18, 4.8), STONE, 0.9))
    b.put(block((0, 2.0, 0), (1.9, 0.28, 4.4), STONE, 0.86, chip=0.02))
    for s in (1, -1):
        for i in range(9):
            b.put(turned([(0.34, 0.1), (0.42, 0.08), (1.5, 0.07), (1.6, 0.11)], 8, STONE, 0.9, at=(1.02 * s, 0, -1.9 + 3.8 * i / 8)))
        b.put(block((1.03 * s, 1.0, 0), (0.03, 1.1, 3.7), DARK, 0.7))
    return b


def beast():
    """The bones of a sea monster, hung on cables. It is 17 m long along z, and 0 is its middle."""
    b = Bits()
    line = curve([(0, 0.6, 8.0), (0, 0.9, 5.0), (0, 1.3, 1.0), (0, 0.9, -4.0), (0, -0.2, -8.5), (0, -0.6, -11.0)], 24)
    bone = lambda t, tone: (t[0], t[1], [[(tone, BONE, 0.0)] * len(f) for f in t[1]])
    for i, (p, q) in enumerate(zip(line, line[1:])):
        r = 0.42 - 0.3 * i / 24
        b.put(bone(tube([p, p.lerp(q, 0.1), p.lerp(q, 0.4), p.lerp(q, 0.7), p.lerp(q, 0.8)], lambda u, r=r: r * (1.0 - 0.3 * math.sin(u * math.pi)), 10), 0.84))
        b.put(bone(horn([p + Vector((0, r * 0.6, 0)), p + Vector((0, r + 0.55, -0.15)), p + Vector((0, r + 0.9, -0.4))], 0.16, 5, 6), 0.8))
        for s in (1, -1):
            b.put(bone(horn([p + Vector((r * 0.6 * s, 0, 0)), p + Vector(((r + 0.5) * s, 0.12, -0.15))], 0.12, 4, 5), 0.78))
        if 4 < i < 17:
            wide = 2.5 * math.sin((i - 3) / 14 * math.pi) ** 0.6
            for s in (1, -1):
                b.put(bone(horn([p, p + Vector((wide * s, -0.3, 0.1)), p + Vector((wide * 1.05 * s, -1.9, 0.2)), p + Vector((wide * 0.45 * s, -3.2, 0.5))], 0.2, 14, 7), 0.86))
    f = Field((-1.7, -1.4, 6.6), (1.7, 2.2, 13.4), 0.075)
    f.add(f.ball((0, 0.6, 8.6), (1.3, 1.0, 1.4)))
    f.add(f.cone((0, 0.6, 9.2), (0, 0.1, 12.8), 0.95, 0.3, (1, 0.7, 1)), 0.3)
    f.add(f.cone((0.7, 1.2, 8.6), (0.3, 0.75, 11.4), 0.2, 0.1), 0.12)
    f.cut(f.ball((0.95, 0.9, 9.1), (0.45, 0.45, 0.6)), 0.1)
    f.cut(f.ball((0.22, 0.55, 12.0), (0.12, 0.16, 0.4)), 0.06)
    f.cut(f.ball((1.15, 0.7, 7.7), (0.35, 0.4, 0.5)), 0.08)
    f.cut(f.cone((0, -0.5, 8.4), (0, -0.35, 12.6), 0.75, 0.24), 0.1)
    b.skin(low_copy(f.mesh('k'), 3200), lambda c, n: (0.84 + 0.06 * n.y, BONE, 0.0))
    for s in (1, -1):
        b.put(bone(tube(curve([(1.15 * s, -0.2, 8.2), (0.95 * s, -1.0, 9.6), (0.3 * s, -0.7, 12.7)], 12), lambda u: 0.24 - 0.12 * u, 8), 0.8))
        for i in range(11):
            u = i / 10
            b.put(bone(horn([(s * (0.72 - 0.5 * u), 0.05 - 0.12 * u, 9.2 + 3.4 * u), (s * (0.76 - 0.5 * u), -0.55 - 0.1 * u, 9.25 + 3.4 * u)], 0.12, 4, 6), 0.95))
            b.put(bone(horn([(s * (0.92 - 0.58 * u), -0.8 + 0.2 * u, 9.4 + 3.2 * u), (s * (0.9 - 0.58 * u), -0.35 + 0.1 * u, 9.45 + 3.2 * u)], 0.1, 4, 6), 0.95))
        fin = [(1.6 * s, -1.6, 5.0), (3.0 * s, -2.6, 4.4), (4.4 * s, -3.0, 3.2)]
        for k in range(4):
            path = curve([fin[0], Vector(fin[1]) + Vector((0, 0, 0.35 * (k - 1.5))), Vector(fin[2]) + Vector((0, 0, 0.8 * (k - 1.5)))], 14)
            b.put(bone(tube(path, lambda u: 0.2 * (1 - 0.6 * u) * (0.75 + 0.35 * abs(math.cos(u * 9))), 7), 0.82))
    for z, y in ((7.8, 1.4), (-3.5, 1.3)):
        for s in (1, -1):
            b.put(pipe([(0.2 * s, y, z), (1.6 * s, y + 30, z)], 0.05, 5, IRON, 0.5))
    return b


def loose(kind):
    b = Bits()
    if kind:
        t = horn([(0, 0, 0), (1.3, -0.2, 0.1), (1.4, -1.1, 0.1), (0.7, -1.9, 0.2)], 0.17, 12, 7)
    else:
        t = tube([(0, 0, -0.4), (0, 0, -0.3), (0, 0, 0), (0, 0, 0.3), (0, 0, 0.4)], lambda u: 0.36 * (1.0 - 0.3 * math.sin(u * math.pi)), 9)
        for way in ((0, 1, -0.2), (1, 0.2, -0.1), (-1, 0.2, -0.1)):
            h = horn([Vector(way) * 0.2, Vector(way) * 0.85], 0.14, 4, 5)
            b.put((h[0], h[1], [[(0.8, BONE, 0.0)] * len(f) for f in h[1]]))
    b.put((t[0], t[1], [[(0.84, BONE, 0.0)] * len(f) for f in t[1]]))
    return b


def arch(half, spring, n=16):
    return [(math.cos(i / n * math.pi) * half, spring + math.sin(i / n * math.pi) * half) for i in range(n + 1)]


def opening(b, half, low, spring, base, top, deep, z=0.0, n=16):
    """A wall 12 m wide from base to top with one arched hole. deep is how far the hole goes back."""
    arc = arch(half, spring, n)
    for s in (1, -1):
        c = [(half * s, max(low, base), z), (6.0 * s, max(low, base), z), (6.0 * s, top, z), (half * s, top, z)]
        quad(b, c if s > 0 else c[::-1], WALL, 0.8, False)
    if low > base:
        quad(b, [(-6, base, z), (6, base, z), (6, low, z), (-6, low, z)], WALL, 0.8, False)
    for (x0, y0), (x1, y1) in zip(arc, arc[1:]):
        quad(b, [(x1, y1, z), (x0, y0, z), (x0, top, z), (x1, top, z)], WALL, 0.8, False)
        quad(b, [(x0, y0, z), (x1, y1, z), (x1, y1, z - deep), (x0, y0, z - deep)], STONE, 0.86, False)
        ax, ay = (x0 + x1) / 2, (y0 + y1) / 2 - spring
        w = math.atan2(ay, ax)
        o = Vector((math.cos(w), math.sin(w), 0))
        step = math.hypot(x1 - x0, y1 - y0)
        b.put(block(Vector((0, spring, z + 0.14)) + o * (half + 0.46), (0.92, step * 1.17, 0.4), STONE, 0.86, Matrix.Rotation(w, 3, 'Z')))
        b.put(block(Vector((0, spring, z + 0.24)) + o * (half + 1.0), (0.18, step * 1.3, 0.5), STONE, 0.92, Matrix.Rotation(w, 3, 'Z')))
    for s in (1, -1):
        c = [(half * s, low, z), (half * s, spring, z), (half * s, spring, z - deep), (half * s, low, z - deep)]
        quad(b, c if s > 0 else c[::-1], STONE, 0.86, False)
        b.put(block(((half + 0.46) * s, (low + spring) / 2, z + 0.12), (0.92, spring - low, 0.34), STONE, 0.86))
        b.put(block(((half + 0.46) * s, spring - 0.12, z + 0.24), (1.24, 0.36, 0.62), STONE, 0.94))
        b.put(block(((half + 0.46) * s, low + 0.3, z + 0.2), (1.16, 0.6, 0.5), DARK, 0.75))
    b.put(block((0, spring + half + 0.62, z + 0.36), (0.8, 1.5, 0.8), STONE, 0.95))


def trims(b, top, z=0.0):
    """Mouldings of one wall bay, 12 m wide."""
    b.put(block((0, top - 0.4, z + 0.4), (12.0, 0.8, 0.9), STONE, 0.86))
    b.put(block((0, top - 0.98, z + 0.2), (12.0, 0.36, 0.5), STONE, 0.8))
    for i in range(16):
        b.put(block((-5.63 + 0.75 * i, top - 1.36, z + 0.22), (0.4, 0.4, 0.46), STONE, 0.9))


def glass(half, low, spring, z, n=16):
    g = Bits()
    outline = [(half, low)] + arch(half, spring, n) + [(-half, low)]
    g.put(([Vector((x, y, z)) for x, y in outline], [tuple(range(len(outline)))], [[(1.0, STONE, 0.0)] * len(outline)]))
    return g


def bars(b, half, low, spring, z):
    """The iron frame of an arched window."""
    for i in range(-2, 3):
        x = i * half / 2.5
        top = spring + math.sqrt(max(half * half - x * x, 0)) - 0.05
        b.put(block((x, (low + top) / 2, z), (0.2 if i in (-1, 1) else 0.11, top - low, 0.2), IRON, 0.5))
    rows = round((spring - low) / 1.7)
    for i in range(rows + 1):
        y = low + (spring - low) * i / rows
        b.put(block((0, y, z), (half * 2, 0.2 if i in (0, rows) else 0.1, 0.18), IRON, 0.5))
    ring = [Vector((x * 0.5, spring + (y - spring) * 0.5, z)) for x, y in arch(half, spring, 12)]
    b.put(pipe(ring, 0.07, 5, IRON, 0.5))
    edge = [Vector((x * 0.985, spring + (y - spring) * 0.985, z)) for x, y in arch(half, spring, 16)]
    b.put(pipe(edge, 0.12, 5, IRON, 0.5))


def window():
    """A tall arched window in a wall panel, 12 m wide and 30 m high. The glass is a separate piece."""
    b = Bits()
    half, low, spring = 3.6, 5.0, 15.0
    opening(b, half, low, spring, 0.0, 30.0, 1.6)
    b.put(block((0, 0.5, 0.35), (12.0, 1.0, 0.7), DARK, 0.7))
    b.put(block((0, 1.08, 0.3), (12.0, 0.16, 0.6), STONE, 0.86))
    for x in (-3.95, 0, 3.95):
        for ax, ay, sx, sy in ((0, 1.3, 3.3, 0.16), (0, -1.3, 3.3, 0.16), (1.57, 0, 0.16, 2.6), (-1.57, 0, 0.16, 2.6)):
            b.put(block((x + ax, 2.85 + ay, 0.05), (sx, sy, 0.16), STONE, 0.9))
    b.put(block((0, 5.0, 0.3), (9.4, 0.4, 1.3), STONE, 0.92))
    b.put(block((0, 4.68, 0.2), (9.0, 0.24, 0.7), STONE, 0.84))
    bars(b, half, low + 0.1, spring, -1.3)
    trims(b, 22.4)
    return b, glass(half, low, spring, -1.55)


def balustrade(b, x0, x1, y, z, n):
    prof = [(0.0, 0.16), (0.08, 0.16), (0.12, 0.08), (0.36, 0.17), (0.5, 0.13), (0.72, 0.07), (0.84, 0.13), (0.92, 0.13)]
    for i in range(n):
        b.put(turned([(y + 0.2 + h, r) for h, r in prof], 10, STONE, 0.88, at=(x0 + (x1 - x0) * (i + 0.5) / n, 0, z), caps=False))
    b.put(block(((x0 + x1) / 2, y + 0.1, z), (x1 - x0, 0.2, 0.5), STONE, 0.84))
    b.put(block(((x0 + x1) / 2, y + 1.22, z), (x1 - x0 + 0.1, 0.22, 0.56), STONE, 0.92))


def passage(seed):
    """A bay with an arch into a lit gallery, a balcony above it, and a small window behind the balcony."""
    b = Bits()
    half, spring, deep = 3.9, 6.6, 9.5
    opening(b, half, 0.0, spring, 0.0, 12.6, 1.0)
    opening(b, 2.9, 13.6, 17.2, 12.6, 30.0, 1.6)
    bars(b, 2.9, 13.7, 17.2, -1.3)
    room = 5.7
    back = -1.0 - deep
    quad(b, [(-room, 0, back), (room, 0, back), (room, 11.8, back), (-room, 11.8, back)], WALL, 0.55, False)
    quad(b, [(-room, 0, -1.0), (-room, 0, back), (-room, 11.8, back), (-room, 11.8, -1.0)], WALL, 0.55, False)
    quad(b, [(room, 0, back), (room, 0, -1.0), (room, 11.8, -1.0), (room, 11.8, back)], WALL, 0.55, False)
    quad(b, [(-room, 11.8, -1.0), (-room, 11.8, back), (room, 11.8, back), (room, 11.8, -1.0)], STONE, 0.7, False)
    for z in (-3.6, -7.6):
        b.put(block((0, 11.66, z), (7.0, 0.16, 0.7), IRON, 0.5))
        b.put(block((0, 11.58, z), (6.8, 0.06, 0.5), LAMP, 0.9))
    b.put(block((0, 0.3, back + 0.12), (room * 2, 0.6, 0.24), DARK, 0.7))
    painting(b, 0, 5.0, back + 0.04, 6.4, 4.4, seed, 1)
    for s in (1, -1):
        b.put(block(((room - 0.12) * s, 0.3, -5.5), (0.24, 0.6, deep), DARK, 0.7))
        turn = Matrix.Rotation(-s * math.pi / 2, 3, 'Y')
        side = Bits()
        painting(side, 0, 4.6, 0.04, 3.6, 3.2, seed + 3 + s, 1)
        b.put(([turn @ p + Vector((room * s, 0, -5.5)) for p in side.pts], side.faces, side.rgb, side.uv))
    b.put(block((0, 12.9, 0.9), (11.0, 0.5, 2.2), STONE, 0.88))
    b.put(block((0, 12.55, 0.7), (10.4, 0.24, 1.7), STONE, 0.8))
    for x in (-4.6, -1.7, 1.7, 4.6):
        b.put(block((x, 12.1, 0.62), (0.5, 0.9, 1.2), STONE, 0.86))
        b.put(pipe([(x, 11.75, 0.3), (x, 11.6, 0.8), (x, 12.0, 1.2)], 0.2, 8, STONE, 0.9, 7))
    balustrade(b, -5.3, 5.3, 13.15, 1.7, 17)
    for x in (-5.4, 5.4):
        b.put(block((x, 13.9, 1.7), (0.6, 1.7, 0.6), STONE, 0.9))
        b.put(turned([(14.75, 0.2), (14.85, 0.32), (15.05, 0.36), (15.3, 0.2), (15.36, 0.02)], 14, METAL, 0.8, at=(x, 0, 1.7)))
    for s in (1, -1):
        b.put(block((5.4 * s, 0.5, 0.35), (1.2, 1.0, 0.7), DARK, 0.7))
        b.put(block((5.4 * s, 1.08, 0.3), (1.2, 0.16, 0.6), STONE, 0.86))
    trims(b, 22.4)
    return b, glass(2.9, 13.6, 17.2, -1.55)


def cornice():
    """12 m of the beam that lies on the columns. The front is +z."""
    b = Bits()
    b.put(block((0, 0.45, 0), (12.0, 0.9, 4.6), STONE, 0.82))
    b.put(block((0, 1.35, 0), (12.0, 0.9, 4.3), DARK, 0.8))
    meander(b, -6.0, 6.0, 1.02, 2.17, 0.62, METAL, 0.75, 0.07)
    b.put(block((0, 1.98, 0), (12.0, 0.36, 4.8), STONE, 0.86))
    for i in range(16):
        b.put(block((-5.63 + 0.75 * i, 1.72, 2.4), (0.42, 0.26, 0.4), STONE, 0.9))
    b.put(block((0, 2.3, 0), (12.0, 0.28, 5.4), STONE, 0.92))
    return b


def corner():
    b = Bits()
    b.put(block((0, 15, 0), (2.6, 30, 2.6), WALL, 0.8))
    b.put(block((0, 0.5, 0), (3.0, 1.0, 3.0), DARK, 0.7))
    return b


def coffer():
    """One square of the ceiling, 12 m wide, with nine deep panels. y 0 is the lower face."""
    b = Bits()
    for i in range(3):
        for j in range(3):
            x, z = (i - 1) * 4.0, (j - 1) * 4.0
            for k, (w, y) in enumerate(((2.0, 0.0), (1.62, 0.34), (1.25, 0.62))):
                for s in (1, -1):
                    b.put(block((x + s * (w - 0.17), y + 0.16, z), (0.34, 0.32, w * 2), STONE, 0.8 - 0.06 * k))
                    b.put(block((x, y + 0.16, z + s * (w - 0.17)), (w * 2 - 0.68, 0.32, 0.34), STONE, 0.8 - 0.06 * k))
            quad(b, [(x - 1.3, 0.94, z - 1.3), (x + 1.3, 0.94, z - 1.3), (x + 1.3, 0.94, z + 1.3), (x - 1.3, 0.94, z + 1.3)], DARK, 0.75, False)
            b.put(turned([(0.7, 0.06), (0.74, 0.2), (0.84, 0.3), (0.94, 0.62)], 12, METAL, 0.85, at=(x, 0, z), caps=False))
    return b


def skylight():
    """The same square as a glass roof on an iron frame."""
    b = Bits()
    for i in range(2):
        for s in (1, -1):
            b.put(block((5.6 * s if i == 0 else 0, 0.5, 0 if i == 0 else 5.6 * s), (0.8, 1.0, 12.0) if i == 0 else (10.4, 1.0, 0.8), STONE, 0.84))
    for i in range(1, 6):
        x = -5.2 + 10.4 * i / 6
        big = i == 3
        b.put(block((x, 0.62, 0), (0.26 if big else 0.12, 0.6 if big else 0.24, 10.4), IRON, 0.55))
        b.put(block((0, 0.62, x), (10.4, 0.6 if big else 0.24, 0.26 if big else 0.12), IRON, 0.55))
    g = Bits()
    quad(g, [(-5.3, 0.8, -5.3), (5.3, 0.8, -5.3), (5.3, 0.8, 5.3), (-5.3, 0.8, 5.3)], STONE, 1.0, False)
    return b, g


def globe():
    """A pendant lamp. y 0 is the middle of the ball."""
    b = Bits()
    n = 16
    b.put(turned([(-0.52, 0.03), (-0.45, 0.28), (-0.3, 0.44), (0, 0.54), (0.3, 0.44), (0.42, 0.32)], n, LAMP, 1.0, caps=False))
    b.put(turned([(-0.04, 0.53), (-0.04, 0.6), (0.04, 0.6), (0.04, 0.53)], n, METAL, 0.8, caps=False))
    b.put(turned([(0.36, 0.42), (0.5, 0.34), (0.62, 0.12), (0.9, 0.1), (0.95, 0.03), (11.4, 0.03)], n, METAL, 0.75, caps=False))
    b.put(turned([(-0.62, 0.02), (-0.56, 0.08), (-0.5, 0.05)], 8, METAL, 0.8, caps=False))
    return b


def sconce():
    """A bronze wall lamp that throws its light up. The wall is at z 0."""
    b = Bits()
    b.put(block((0, 0, 0.05), (0.36, 1.1, 0.1), METAL, 0.7))
    b.put(pipe([(0, -0.3, 0.08), (0, -0.4, 0.4), (0, 0.0, 0.62)], 0.07, 7, METAL, 0.7, 8))
    b.put(turned([(0.0, 0.08), (0.08, 0.3), (0.26, 0.46), (0.42, 0.5), (0.42, 0.46), (0.3, 0.42)], 16, METAL, 0.8, at=(0, 0, 0.62), caps=False))
    b.put(turned([(0.3, 0.42), (0.44, 0.36), (0.56, 0.2), (0.6, 0.02)], 16, LAMP, 1.0, at=(0, 0, 0.62), caps=False))
    return b


def gate(tall, seed):
    """A museum shutter, barred from outside. His horns left marks on it from the other side."""
    r = random.Random(seed)
    b = Bits()
    b.put(block((0, 0.2, 0), (8.0, 0.4, 1.6), DARK, 0.72))
    b.put(block((0, tall / 2, 0), (7.2, tall - 0.3, 0.36), RAW, 0.25))
    n = max(int(tall / 0.5), 3)
    step = (tall - 0.9) / n
    for i in range(n):
        lean = r.uniform(-0.02, 0.02) + (0.05 if i in (n // 2, n // 2 + 1) else 0)
        b.put(block((0, 0.42 + step * (i + 0.5), 0.0), (7.2, step * 0.86, 0.62), METAL, r.uniform(0.3, 0.42), Matrix.Rotation(lean, 3, 'Z'), 0.02))
    for x in (-3.72, 3.72):
        b.put(block((x, tall / 2, 0), (0.62, tall, 1.35), STONE, 0.84, chip=0.02))
        for k in range(n + 1):
            b.put(turned([(0, 0.13), (0.08, 0.1), (0.1, 0.01)], 6, METAL, 0.85, at=(x, 0.4 + step * k, 0.68)))
    b.put(block((0, tall - 0.22, 0), (8.05, 0.5, 1.6), STONE, 0.92, chip=0.03))
    for face in (1, -1):
        for turn in (0.62, -0.62) if tall > 4 else (0.2,):
            b.put(block((0, tall * 0.5, 0.44 * face), (min(tall * 1.55, 7.4), 0.5, 0.2), DARK, 0.42, Matrix.Rotation(turn * face, 3, 'Z'), 0.03))
        for k in range(3 if tall > 4 else 2):
            x, y = r.uniform(-2.8, 1.4), tall * r.uniform(0.32, 0.62)
            for side in (0, 1.35):
                line = [(x + side, y + tall * 0.2, 0.37 * face), (x + side + 0.45, y, 0.4 * face), (x + side + 0.35, y - tall * 0.24, 0.36 * face)]
                b.put(pipe(line, lambda u: 0.02 + 0.13 * math.sin(min(u * 1.2, 1.0) * math.pi), 4, METAL, 1.25, 6))
    return b


def lid():
    b = Bits()
    b.put(block((0, 0, 0), (8.0, 0.36, 6.0), DARK, 0.62, chip=0.03))
    for x in (-2.7, 0, 2.7):
        b.put(block((x, 0.2, 0), (0.5, 0.4, 6.1), STONE, 0.72, chip=0.03))
    for z in (-2.8, 2.8):
        b.put(block((0, 0.22, z), (8.1, 0.46, 0.55), STONE, 0.78, chip=0.03))
    return b


def rope():
    b = Bits()
    for x in (-1.95, 1.95):
        b.put(turned([(0, 0.55), (0.06, 0.56), (0.12, 0.5), (0.18, 0.2), (0.26, 0.13), (1.72, 0.11), (1.76, 0.2), (1.86, 0.2), (1.9, 0.12), (1.98, 0.14), (2.08, 0.22), (2.18, 0.2), (2.26, 0.1), (2.28, 0.01)], 10, METAL, 0.85, at=(x, 0, 0)))
    path = curve([(-1.95, 1.8, 0), (-1.0, 1.2, 0.05), (0, 1.0, 0), (1.0, 1.2, -0.05), (1.95, 1.8, 0)], 13)
    b.put(pipe(path, lambda u: 0.13 + 0.03 * math.cos(u * 40), 6, VELVET, 0.7))
    return b


def bench():
    b = Bits()
    b.put(block((0, 0.98, 0), (4.6, 0.2, 1.5), WOOD, 0.75))
    for i in range(4):
        b.put(block((-1.72 + 1.15 * i, 1.16, 0), (1.1, 0.2, 1.4), VELVET, 0.5))
    b.put(block((0, 0.84, 0), (4.3, 0.1, 1.2), METAL, 0.7))
    for x in (-1.7, 1.7):
        b.put(block((x, 0.4, 0), (0.5, 0.8, 1.2), DARK, 0.8))
    return b


def crate(size):
    b = Bits()
    x, y, z = size
    b.put(block((0, y / 2, 0), (x - 0.12, y - 0.12, z - 0.12), WOOD, 0.85))
    for s in (1, -1):
        for t in (1, -1):
            b.put(block((s * x / 2, y / 2, t * (z / 2 - 0.1)), (0.1, y, 0.2), WOOD, 0.66))
            b.put(block((s * (x / 2 - 0.1), y / 2, t * z / 2), (0.2, y, 0.1), WOOD, 0.66))
            b.put(block((s * x / 2, y / 2 + t * (y / 2 - 0.1), 0), (0.1, 0.2, z), WOOD, 0.7))
            b.put(block((0, y / 2 + t * (y / 2 - 0.1), s * z / 2), (x, 0.2, 0.1), WOOD, 0.7))
        b.put(block((0, y / 2, s * z / 2), (math.hypot(x, y) * 0.86, 0.18, 0.08), WOOD, 0.7, Matrix.Rotation(math.atan2(y, x), 3, 'Z')))
    return b


def ruin():
    """A broken old column that lies on a low base."""
    b = Bits()
    b.put(block((0, 0.25, 0), (3.2, 0.5, 6.4), DARK, 0.74))
    turn = Matrix.Rotation(math.pi / 2, 3, 'X')
    for z, long, lift in ((-2.0, 2.4, 0.0), (1.0, 2.2, 0.04)):
        p = turned([(0, 1.05), (long * 0.5, 1.03), (long, 1.0)], flutes=20, deep=0.09, chips=0.25, shade=0.8)
        rgb = p[2][:-2] + [[(0.8, RAW, 0.0)] * len(p[1][-1])] * 2
        b.put(([turn @ (q - Vector((0, long / 2, 0))) + Vector((0, 1.5 + lift, z)) for q in p[0]], p[1], rgb, p[3]))
    b.put(block((0.4, 0.7, 2.75), (0.9, 0.5, 0.7), RAW, 0.85, Matrix.Rotation(0.5, 3, 'Y'), chip=0.12))
    return b


def rock(seed):
    r = random.Random(seed)
    f = [Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1))).normalized() * r.uniform(0.35, 0.6) for _ in range(13)]
    bm = bmesh.new()
    for p in f:
        bm.verts.new((p.x, p.y * 0.7, p.z))
    bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    bm.verts.index_update()
    pts, faces = [v.co.copy() for v in bm.verts], [tuple(v.index for v in q.verts) for q in bm.faces]
    bm.free()
    b = Bits()
    b.put((pts, faces, [[(r.uniform(0.75, 0.95), RAW if r.random() < 0.6 else STONE, 0.0)] * len(q) for q in faces]))
    return b


def shatter(ob, count, seed):
    """Cuts a piece into cells. Each cut gets a rough face of the inner stone."""
    r = random.Random(seed)
    low = [min(v.co[i] for v in ob.data.vertices) for i in range(3)]
    high = [max(v.co[i] for v in ob.data.vertices) for i in range(3)]
    seeds = [Vector([low[i] + (high[i] - low[i]) * r.uniform(0.08, 0.92) for i in range(3)]) for _ in range(count)]
    for _ in range(12):
        sums = [[Vector(), 0] for _ in seeds]
        for _ in range(500):
            p = Vector([r.uniform(low[i], high[i]) for i in range(3)])
            k = min(range(count), key=lambda q: (seeds[q] - p).length)
            sums[k][0] += p
            sums[k][1] += 1
        seeds = [s / n if n else o for (s, n), o in zip(sums, seeds)]
    out = []
    for k, here in enumerate(seeds):
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        colour = bm.loops.layers.float_color['Color']
        for j, there in enumerate(seeds):
            if j == k:
                continue
            way = (there - here).normalized()
            cut = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(here + there) / 2, plane_no=way, clear_outer=True)
            edges = [e for e in cut['geom_cut'] if isinstance(e, bmesh.types.BMEdge)]
            if not edges:
                continue
            made = bmesh.ops.holes_fill(bm, edges=edges, sides=0)['faces']
            for face in made:
                for loop in face.loops:
                    loop[colour] = (r.uniform(0.75, 0.95), RAW, 0.85, 1.0)
        middle = Vector([sum(v.co[i] for v in bm.verts) / max(len(bm.verts), 1) for i in range(3)])
        bmesh.ops.translate(bm, vec=-middle, verts=bm.verts)
        me = bpy.data.meshes.new('bit')
        bm.to_mesh(me)
        bm.free()
        if not me.polygons:
            continue
        bit = bpy.data.objects.new(f'{ob.name}Bit{len(out)}', me)
        bpy.context.collection.objects.link(bit)
        bit.location = middle
        out.append(bit)
    return out


args = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
pieces = {'Pillar': pillar(), 'Column': colonnade(), 'WallA': partition(1), 'WallB': partition(2), 'WallC': partition(3), 'Maze': maze(), 'Gate': gate(6.0, 5), 'Low': gate(2.3, 8), 'Lid': lid(),
          'Spearman': statue('spear'), 'Dancer': statue('robe'), 'Sage': bust(1), 'Captain': bust(0), 'Bull': bull(),
          'Amphora': amphora(), 'Krater': vase('krater'), 'Lekythos': vase('slim'), 'Armour': armour(), 'Stele': stele(), 'Tomb': sarcophagus(), 'Ruin': ruin(),
          'Beast': beast(), 'Rope': rope(), 'Bench': bench(), 'Crate': crate((1.9, 1.5, 1.6)), 'Cornice': cornice(), 'Corner': corner(), 'Coffer': coffer(), 'Globe': globe(), 'Sconce': sconce()}
pieces['Window'], pieces['Glass'] = window()
pieces['PassageA'], pieces['Lunette'] = passage(2)
pieces['PassageB'], _ = passage(7)
pieces['Skylight'], pieces['Roofglass'] = skylight()
long, pieces['LongGlass'] = case(3.0, 6.4, 1.45, 3.3)
model = ship()
long.put((model.pts, model.faces, model.rgb, model.uv))
pieces['LongCase'] = long
for i in range(2):
    table, pieces['CaseGlass'] = case(3.4, 1.3, 1.25, 1.35)
    relics(table, 1.33, 3.1, i)
    pieces['Case' + 'AB'[i]] = table
for i in range(3):
    pieces[f'Rock{i}'] = rock(i)
for i in range(2):
    pieces[f'Bone{i}'] = loose(i)
keep = []
for title, bits in pieces.items():
    big = title in ('Window', 'PassageA', 'PassageB', 'Coffer')
    ob = bits.mesh(title, 2.6 if big else 1.4, title not in ('Beast', 'Cornice', 'Coffer', 'Skylight', 'Roofglass', 'Globe', 'Sconce') and not title.startswith(('Rock', 'Bone')), 5 if title.startswith('Rock') else 36)
    keep.append(ob)
for title, count in (('Pillar', 6), ('WallA', 6), ('WallB', 6), ('WallC', 6), ('Maze', 7), ('Amphora', 7), ('Gate', 9), ('Low', 5), ('Lid', 6)):
    keep += shatter(bpy.data.objects[title], count, len(title) + count)
bpy.ops.object.select_all(action='DESELECT')
for ob in keep:
    ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=f'{args[0]}/hall.glb', use_selection=True, export_yup=False, export_materials='NONE', export_texcoords=True, export_vertex_color='ACTIVE', export_active_vertex_color_when_no_material=True, export_animations=False, export_apply=False)
print('BUILT Museum', [(o.name, len(o.data.polygons)) for o in keep])
