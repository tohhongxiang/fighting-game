"""Builds the museum pieces: blender -b --factory-startup -P museum.py -- <out folder> [look]"""
import math, os, random, sys
import bpy
from mathutils import Matrix
sys.path.insert(0, os.path.dirname(__file__))
from sculpt import *

STONE, DARK, METAL, CLAY = 0.0, 1 / 3, 2 / 3, 1.0
rnd = random.Random(5)


def turned(rings, sides=10, kind=STONE, shade=0.75, flute=0.0, at=(0, 0, 0), squash=1.0, spin=0.0):
    """Rings of (height, radius). flute above 0 cuts every second edge back."""
    at = Vector(at)
    pts, faces, rgb = [], [], []
    for i, (y, r) in enumerate(rings):
        for k in range(sides):
            w = k / sides * math.tau + spin
            q = r * (1 - flute * (k % 2))
            pts.append(at + Vector((math.cos(w) * q, y, math.sin(w) * q * squash)))
        if i:
            for k in range(sides):
                j, q = (k + 1) % sides, (i - 1) * sides
                faces.append((q + k, q + sides + k, q + sides + j, q + j))
                rgb.append([(shade * rnd.uniform(0.93, 1.05) * (0.86 if flute and k % 2 else 1.0), kind, 0.0)] * 4)
    for base, y in ((0, 0), ((len(rings) - 1) * sides, 1)):
        ring = tuple(range(base, base + sides))
        faces.append(ring if y == 0 else ring[::-1])
        rgb.append([(shade * (1.08 if y else 0.6), kind, 0.0)] * sides)
    return pts, faces, rgb


def block(at, size, kind=STONE, shade=0.75, turn=None, chip=0.0):
    a = Vector(at)
    m = turn or Matrix.Identity(3)
    pts = [a + m @ Vector((x * size[0] / 2 + rnd.uniform(-chip, chip), y * size[1] / 2 + rnd.uniform(-chip, chip), z * size[2] / 2 + rnd.uniform(-chip, chip))) for y in (-1, 1) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    faces = [(3, 2, 1, 0)[::-1], (4, 5, 6, 7)[::-1], (0, 1, 5, 4)[::-1], (1, 2, 6, 5)[::-1], (2, 3, 7, 6)[::-1], (3, 0, 4, 7)[::-1]]
    tone = (0.55, 1.1, 0.95, 0.9, 1.0, 0.9)
    return pts, faces, [[(shade * t * rnd.uniform(0.96, 1.04), kind, 0.0)] * 4 for t in tone]


def pillar():
    b = Bits()
    b.put(block((0, 0.3, 0), (3.7, 0.6, 3.7), shade=0.8))
    b.put(turned([(0.6, 1.82), (0.85, 1.9), (1.1, 1.72), (1.25, 1.8), (1.5, 1.6)], 14, shade=0.82))
    b.put(turned([(1.5, 1.55), (3.0, 1.5), (4.2, 1.46), (5.4, 1.4)], 20, flute=0.1, shade=0.78))
    b.put(turned([(5.4, 1.45), (5.55, 1.6), (5.75, 1.45), (6.2, 1.8), (6.3, 1.8)], 14, shade=0.82))
    b.put(block((0, 6.55, 0), (3.7, 0.5, 3.7), shade=0.86))
    for x, z in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
        b.put(turned([(0, 0.34), (0.55, 0.34)], 8, at=(x * 1.5, 5.8, z * 1.5), shade=0.74))
    return b


def colonnade():
    b = Bits()
    b.put(block((0, 0.5, 0), (5.0, 1.0, 5.0), shade=0.7))
    b.put(turned([(1.0, 2.1), (1.4, 2.2), (1.8, 1.8)], 14, shade=0.74))
    b.put(turned([(1.8, 1.75), (10, 1.65), (20.0, 1.45)], 20, flute=0.1, shade=0.7))
    b.put(turned([(20.0, 1.6), (20.4, 1.7), (21.6, 2.4)], 14, shade=0.76))
    b.put(block((0, 22.0, 0), (5.2, 0.8, 5.2), shade=0.8))
    return b


def meander(b, x0, x1, y, z, size, kind, shade, out):
    n = max(int((x1 - x0) / (size * 2.0)), 1)
    step = (x1 - x0) / n
    t = size * 0.26
    for i in range(n):
        x = x0 + step * i
        for ax, ay, bx, by in ((0, 0, 0, 1), (0, 1, 0.8, 1), (0.8, 1, 0.8, 0.3), (0.8, 0.3, 0.4, 0.3), (0.4, 0.3, 0.4, 0.62), (0, 0, 1.0, 0)):
            cx, cy = x + step * (ax + bx) / 2, y + size * (ay + by) / 2
            b.put(block((cx, cy, z), (abs(bx - ax) * step + t, abs(by - ay) * size + t, out), kind, shade))


def painting(b, x, y, z, w, h, seed, face):
    r = random.Random(seed)
    for s, (ax, ay, sx, sy) in enumerate(((0, h / 2, w + 0.36, 0.2), (0, -h / 2, w + 0.36, 0.2), (w / 2, 0, 0.2, h), (-w / 2, 0, 0.2, h))):
        b.put(block((x + ax, y + ay, z), (sx, sy, 0.24), METAL, 0.7))
    n, m = 6, 4
    pts, faces, rgb = [], [], []
    for j in range(m + 1):
        for i in range(n + 1):
            pts.append(Vector((x - w / 2 + w * (i + (r.uniform(-0.3, 0.3) if 0 < i < n else 0)) / n, y - h / 2 + h * (j + (r.uniform(-0.3, 0.3) if 0 < j < m else 0)) / m, z + 0.06 * face)))
    for j in range(m):
        for i in range(n):
            q = j * (n + 1) + i
            tone = 0.85 - 0.5 * j / m if r.random() < 0.7 else r.uniform(0.15, 0.9)
            for f in ((q, q + 1, q + n + 2), (q, q + n + 2, q + n + 1)):
                faces.append(f if face > 0 else f[::-1])
                rgb.append([(tone * r.uniform(0.8, 1.15), CLAY if (i + j + seed) % 3 else DARK, 0.0)] * 3)
    b.put((pts, faces, rgb))


def partition(seed):
    b = Bits()
    b.put(block((0, 0.2, 0), (8.0, 0.4, 1.3), DARK, 0.7))
    b.put(block((0, 1.75, 0), (7.7, 2.8, 0.85), STONE, 0.84))
    b.put(block((0, 3.25, 0), (8.0, 0.3, 1.2), STONE, 0.94))
    for x in (-3.75, 3.75):
        b.put(block((x, 1.75, 0), (0.6, 2.8, 1.1), STONE, 0.9))
    for face in (1, -1):
        if seed % 2:
            painting(b, 0, 1.8, 0.44 * face, 4.8, 1.8, seed + face, face)
        else:
            painting(b, -1.7, 1.8, 0.44 * face, 2.2, 1.8, seed + face, face)
            painting(b, 1.7, 1.8, 0.44 * face, 2.2, 1.5, seed + 5 + face, face)
    return b


def maze():
    b = Bits()
    for row in range(4):
        n = 5 if row % 2 else 4
        for i in range(n):
            w = 8.0 / n
            b.put(block((-4 + w * (i + 0.5), 0.48 + row * 0.93, 0), (w - 0.06, 0.9, 1.5 + rnd.uniform(-0.1, 0.1)), STONE if rnd.random() < 0.6 else DARK, 0.72, chip=0.05))
    b.put(block((0, 3.85, 0), (8.1, 0.32, 1.75), DARK, 0.8, chip=0.04))
    for face in (1, -1):
        meander(b, -3.7, 3.7, 1.75, 0.8 * face, 0.95, METAL, 0.62, 0.12)
    return b


def statue(kind):
    """A marble figure on a plinth, about as tall as the hero twice."""
    f = Field((-1.7, 0.9, -1.4), (1.7, 5.8, 1.4), 0.055)
    f.add(f.cone((0.26, 2.9, 0), (0.34, 1.9, 0.12), 0.24, 0.17))
    f.add(f.cone((0.34, 1.9, 0.12), (0.36, 1.1, -0.02), 0.17, 0.11), 0.05)
    f.add(f.cone((0.34, 1.12, 0.0), (0.4, 1.08, 0.3), 0.11, 0.08), 0.05)
    f.add(f.ball((0, 2.95, 0), (0.42, 0.32, 0.3)), 0.12)
    f.add(f.cone((0, 3.1, 0), (0, 3.9, 0.02), 0.32, 0.42, (1.05, 1, 0.72)), 0.12)
    f.add(f.cone((0, 4.1, 0), (0, 4.5, 0.04), 0.15, 0.14), 0.08)
    f.add(f.ball((0, 4.78, 0.06), (0.23, 0.3, 0.26)), 0.05)
    f.add(f.cone((0.44, 4.08, 0), (0.72, 3.55, 0.05), 0.15, 0.11, mirror=False), 0.08)
    if kind == 'spear':
        f.add(f.cone((0.72, 3.55, 0.05), (0.95, 3.95, 0.35), 0.11, 0.08, mirror=False), 0.05)
        f.add(f.cone((-0.44, 4.08, 0), (-0.78, 3.6, 0.15), 0.15, 0.11, mirror=False), 0.08)
        f.add(f.cone((-0.78, 3.6, 0.15), (-0.62, 3.2, 0.55), 0.11, 0.08, mirror=False), 0.05)
        f.add(f.cone((0, 5.0, -0.25), (0, 5.05, 0.25), 0.1, 0.1), 0.05)
    else:
        f.add(f.cone((0.72, 3.55, 0.05), (0.85, 3.0, 0.2), 0.11, 0.08, mirror=False), 0.05)
        f.add(f.cone((-0.44, 4.08, 0), (-0.62, 4.6, 0.1), 0.15, 0.11, mirror=False), 0.08)
        f.add(f.cone((-0.62, 4.6, 0.1), (-0.4, 5.15, 0.2), 0.11, 0.08, mirror=False), 0.05)
        f.add(f.cone((0, 2.9, 0), (0, 1.15, -0.05), 0.42, 0.68, (1, 1, 0.75)), 0.1)
    ob = low_copy(f.mesh('s'), 620, False)
    b = Bits().skin(ob, lambda c, n: (0.82 + 0.16 * n.y + 0.06 * n.z, STONE, 0.0))
    b.put(block((0, 0.14, 0), (2.1, 0.28, 2.1), DARK, 0.7))
    b.put(block((0, 0.6, 0), (1.7, 0.7, 1.7), STONE, 0.7))
    b.put(block((0, 1.0, 0), (1.9, 0.14, 1.9), STONE, 0.86))
    if kind == 'spear':
        b.put(turned([(1.1, 0.04), (5.6, 0.04), (5.65, 0.13), (6.1, 0.0)], 5, METAL, 0.7, at=(1.0, 0, 0.38)))
        disc = [(p[0] * 0.98 - 0.62, p[2] * 0.98 + 3.2, 0.72 - (0 if i < 12 else -0.1)) for i, p in enumerate([(math.cos(k / 12 * math.tau) * r, 0, math.sin(k / 12 * math.tau) * r) for r in (0.78, 0.5) for k in range(12)])]
        faces = [(k, (k + 1) % 12, 12 + (k + 1) % 12, 12 + k) for k in range(12)] + [tuple(range(12, 24))]
        b.put((disc, faces + [f[::-1] for f in faces], [[(0.7 * rnd.uniform(0.85, 1.1), METAL, 0.0)] * len(f) for f in faces] * 2))
    return b


def amphora():
    b = Bits()
    prof = [(0.0, 0.55), (0.18, 0.6), (0.3, 0.34), (0.8, 0.85), (1.5, 1.28), (2.1, 1.35), (2.6, 1.1), (2.95, 0.55), (3.5, 0.48), (3.62, 0.72), (3.8, 0.74), (3.82, 0.4)]
    kinds = [CLAY, CLAY, CLAY, DARK, CLAY, DARK, CLAY, CLAY, DARK, DARK, DARK]
    for i in range(len(prof) - 1):
        pts, faces, rgb = turned(prof[i:i + 2], 12, kinds[i], 0.72)
        b.put((pts, faces[:12], rgb[:12]))
    for s in (1, -1):
        path = curve([(0.5 * s, 3.35, 0), (1.15 * s, 3.45, 0), (1.35 * s, 2.9, 0), (1.12 * s, 2.45, 0)], 7)
        t = tube(path, lambda u: 0.13, 5)
        b.put((t[0], t[1], [[(0.5, DARK, 0.0)] * len(f) for f in t[1]]))
    for k in range(12):
        w = k / 12 * math.tau
        o = Vector((math.cos(w), 0, math.sin(w)))
        b.put(plate(o * 1.36 + Vector((0, 1.8, 0)), o, (0, 1, 0), 0.55, 0.3, 0.02, 0.05, 0.85, METAL))
    return b


def beast():
    """The bones of a sea monster, hung on cables. It is 17 m long along z, and 0 is its middle."""
    b = Bits()
    line = curve([(0, 0.6, 8.0), (0, 0.9, 5.0), (0, 1.3, 1.0), (0, 0.9, -4.0), (0, -0.2, -8.5), (0, -0.6, -11.0)], 24)
    for i, (p, q) in enumerate(zip(line, line[1:])):
        r = 0.42 - 0.3 * i / 24
        way = (q - p).normalized()
        t = tube([p, p.lerp(q, 0.8)], lambda u, r=r: r, 6)
        b.put((t[0], t[1], [[(0.8, STONE, 0.0)] * len(f) for f in t[1]]))
        b.put(horn([p + Vector((0, r * 0.6, 0)), p + Vector((0, r + 0.55, -0.15)), p + Vector((0, r + 0.9, -0.4))], 0.16, 3, 4))
        if 4 < i < 17:
            wide = 2.5 * math.sin((i - 3) / 14 * math.pi) ** 0.6
            for s in (1, -1):
                rib = horn([p, p + Vector((wide * s, -0.3, 0.1)), p + Vector((wide * 1.05 * s, -1.9, 0.2)), p + Vector((wide * 0.45 * s, -3.2, 0.5))], 0.2, 7, 5)
                b.put((rib[0], rib[1], [[(0.62 + 0.25 * (1 - c[0]), STONE, 0.0) for c in f] for f in rib[2]]))
    f = Field((-1.7, -1.4, 6.6), (1.7, 2.2, 13.4), 0.09)
    f.add(f.ball((0, 0.6, 8.6), (1.3, 1.0, 1.4)))
    f.add(f.cone((0, 0.6, 9.2), (0, 0.1, 12.8), 0.95, 0.3, (1, 0.7, 1)), 0.3)
    f.cut(f.ball((0.95, 0.9, 9.1), (0.45, 0.45, 0.6)), 0.1)
    f.cut(f.cone((0, -0.5, 8.4), (0, -0.35, 12.6), 0.75, 0.24), 0.1)
    b.skin(low_copy(f.mesh('k'), 420), lambda c, n: (0.62 + 0.25 * n.y + 0.08 * n.z, STONE, 0.0))
    for s in (1, -1):
        jawbone = tube(curve([(1.15 * s, -0.2, 8.2), (0.95 * s, -1.0, 9.6), (0.3 * s, -0.7, 12.7)], 7), lambda u: 0.24 - 0.12 * u, 5)
        b.put((jawbone[0], jawbone[1], [[(0.7, STONE, 0.0)] * len(f_) for f_ in jawbone[1]]))
        for i in range(8):
            u = i / 7
            b.put(horn([(s * (0.72 - 0.5 * u), 0.05 - 0.12 * u, 9.4 + 3.1 * u), (s * (0.76 - 0.5 * u), -0.55 - 0.1 * u, 9.45 + 3.1 * u)], 0.12, 3, 4))
        fin = [(1.6 * s, -1.6, 5.0), (3.0 * s, -2.6, 4.4), (4.4 * s, -3.0, 3.2)]
        for k in range(4):
            path = curve([fin[0], Vector(fin[1]) + Vector((0, 0, 0.35 * (k - 1.5))), Vector(fin[2]) + Vector((0, 0, 0.8 * (k - 1.5)))], 6)
            t = tube(path, lambda u: 0.2 * (1 - 0.6 * u), 5)
            b.put((t[0], t[1], [[(0.7, STONE, 0.0)] * len(f_) for f_ in t[1]]))
    for z, y in ((7.8, 1.4), (-3.5, 1.3)):
        for s in (1, -1):
            t = tube([(0.2 * s, y, z), (1.6 * s, y + 30, z)], lambda u: 0.05, 4)
            b.put((t[0], t[1], [[(0.3, DARK, 0.0)] * len(f_) for f_ in t[1]]))
    return b


def window():
    """A tall arched window in a wall panel, 12 m wide and 30 m high. The glass is a separate piece."""
    b, g = Bits(), Bits()
    half, spring, top = 3.6, 15.0, 30.0
    arc = [(math.cos(w) * half, spring + math.sin(w) * half) for w in [i / 10 * math.pi for i in range(11)]]
    outline = [(half, 5.0)] + arc + [(-half, 5.0)]
    outer = [(6.0, 5.0), (6.0, spring), (6.0, 20.0), (6.0, 24.0), (6.0, top), (3.0, top), (0, top), (-3.0, top), (-6.0, top), (-6.0, 24.0), (-6.0, 20.0), (-6.0, spring), (-6.0, 5.0)]
    pts = [Vector((x, y, 0)) for x, y in outline] + [Vector((x, y, 0)) for x, y in outer]
    n = len(outline)
    faces = [(k, n + k, n + k + 1, k + 1) for k in range(n - 1)]
    b.put((pts, faces, [[(0.6 + 0.04 * (k % 3), STONE, 0.0)] * 4 for k in range(n - 1)]))
    deep = [Vector((x, y, -1.6)) for x, y in outline]
    b.put((pts[:n] + deep, [(k + 1, n + k + 1, n + k, k)[::-1] for k in range(n - 1)], [[(0.85, STONE, 0.0)] * 4] * (n - 1)))
    b.put(block((0, 2.5, 0), (12.0, 5.0, 0.7), STONE, 0.6))
    b.put(block((0, 5.1, 0.3), (8.4, 0.5, 1.4), STONE, 0.86))
    b.put(block((0, 1.0, 0.4), (12.0, 0.5, 0.5), DARK, 0.6))
    for x, y in outline[1:-1]:
        o = Vector((x, y - spring, 0)).normalized()
        b.put(block((x + o.x * 0.45, y + o.y * 0.45, 0.2), (0.95, 0.95, 0.6), STONE, 0.84, Matrix.Rotation(math.atan2(o.y, o.x), 3, 'Z')))
    for x in (-1.2, 1.2):
        b.put(block((x, 11.5, -1.3), (0.22, 13.6, 0.25), DARK, 0.45))
    for y in (8.0, 11.5, 15.0):
        b.put(block((0, y, -1.3), (7.2, 0.2, 0.25), DARK, 0.45))
    g.put(([Vector((x, y, -1.55)) for x, y in outline], [tuple(range(n))], [[(1.0, STONE, 0.0)] * n]))
    return b, g


def rope():
    b = Bits()
    for x in (-1.95, 1.95):
        b.put(turned([(0, 0.55), (0.12, 0.55), (0.2, 0.14), (1.75, 0.12), (1.85, 0.24), (2.05, 0.2), (2.15, 0.02)], 8, METAL, 0.8, at=(x, 0, 0)))
    path = curve([(-1.95, 1.75, 0), (-1.0, 1.15, 0.05), (0, 0.95, 0), (1.0, 1.15, -0.05), (1.95, 1.75, 0)], 11)
    t = tube(path, lambda u: 0.13, 6)
    b.put((t[0], t[1], [[(0.4, CLAY, 0.0)] * len(f) for f in t[1]]))
    return b


def bench():
    b = Bits()
    b.put(block((0, 0.95, 0), (4.6, 0.35, 1.5), DARK, 0.75))
    for x in (-1.7, 1.7):
        b.put(block((x, 0.4, 0), (0.5, 0.8, 1.2), STONE, 0.8))
    return b


args = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
pieces = {'Pillar': pillar(), 'Column': colonnade(), 'WallA': partition(1), 'WallB': partition(2), 'WallC': partition(3), 'Maze': maze(), 'Spearman': statue('spear'), 'Dancer': statue('robe'), 'Amphora': amphora(), 'Beast': beast(), 'Rope': rope(), 'Bench': bench()}
pieces['Window'], pieces['Glass'] = window()
keep = []
for title, bits in pieces.items():
    ob = bits.mesh(title)
    ob.data.shade_flat()
    keep.append(ob)
if 'look' in args:
    x = 0
    for ob, w in zip(keep, (6, 6, 10, 10, 10, 10, 5, 5, 5, 12, 6, 6, 14, 0)):
        ob.location.x = x + w / 2
        x += w
        at = ob.data.color_attributes['Color']
        for c in at.data:
            s, k, _ = c.color[:3]
            t = ((0.8, 0.79, 0.76), (0.35, 0.35, 0.38), (0.6, 0.5, 0.32), (0.5, 0.36, 0.3))[round(k * 3)]
            c.color = (*[q * s for q in t], 1)
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sh = sc.display.shading
    sh.light, sh.color_type, sh.show_cavity, sh.show_shadows = 'STUDIO', 'VERTEX', True, True
    sc.view_settings.view_transform = 'Standard'
    sc.render.resolution_x, sc.render.resolution_y = 1900, 640
    cam = bpy.data.cameras.new('c')
    cam.type, cam.ortho_scale, cam.clip_end = 'ORTHO', x, 500
    co = bpy.data.objects.new('c', cam)
    bpy.context.collection.objects.link(co)
    sc.camera = co
    z = Vector((0.25, 0.3, 1)).normalized()
    s = Vector((0, 1, 0)).cross(z).normalized()
    u = z.cross(s)
    at = Vector((x / 2, 10, 0)) + z * 150
    co.matrix_world = Matrix(((s[0], u[0], z[0], at[0]), (s[1], u[1], z[1], at[1]), (s[2], u[2], z[2], at[2]), (0, 0, 0, 1)))
    sc.render.filepath = f'{args[0]}/hall.png'
    bpy.ops.render.render(write_still=True)
else:
    bpy.ops.object.select_all(action='DESELECT')
    for ob in keep:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f'{args[0]}/hall.glb', use_selection=True, export_yup=False, export_materials='NONE', export_texcoords=False, export_vertex_color='ACTIVE', export_active_vertex_color_when_no_material=True, export_animations=False, export_apply=False)
print('BUILT Museum', [(o.name, len(o.data.polygons)) for o in keep])
