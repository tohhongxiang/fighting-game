"""Builds the things on Medusa's terrace: blender -b --factory-startup -P terrace.py -- <out folder>"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(__file__))
import bpy
from mathutils import Matrix
from sculpt import *

tint = lambda h: tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
ROCK, PAINT, STEEL, WOOD, GLOW, HAZARD, DARK = range(7)
LOOK = {ROCK: tint('a9adb0'), PAINT: tint('c9ced2'), STEEL: tint('8d9aa6'), WOOD: tint('9a7450'), GLOW: tint('ffe0b0'), HAZARD: tint('e8b030'), DARK: tint('3c444c')}


class Kit(Bits):
    """Bits with a kind and an edge mark for each face. They go to the shader as UV."""
    def __init__(self):
        super().__init__()
        self.marks = []

    def lay(self, pts, faces, kind, edge=lambda i: 0.0, colour=None):
        self.put((pts, faces, [[colour or LOOK[kind]] * len(f) for f in faces]))
        self.marks += [(edge(i), kind / 8) for i in range(len(faces))]
        return self

    def mesh(self, name):
        ob = super().mesh(name)
        uv = ob.data.uv_layers.new(name='UVMap')
        uv.data.foreach_set('uv', [x for (edge, kind), f in zip(self.marks, self.faces) for _ in f for x in (edge, 1.0 - kind)])
        ob.data.shade_flat()
        return ob


def block(b, size, at, kind, turn=(0, 0, 0), top=(1, 1), cut=0.03, colour=None):
    """A box with cut edges. The cut faces carry the edge mark."""
    x, y, z = (s / 2 for s in size)
    cut = min(cut, x * 0.6, y * 0.6, z * 0.6)
    move = Matrix.Translation(at) @ Matrix.Rotation(turn[1], 4, 'Y') @ Matrix.Rotation(turn[0], 4, 'X') @ Matrix.Rotation(turn[2], 4, 'Z')
    pts, index = [], {}
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                for axis in range(3):
                    p = [sx * (x - cut * (axis != 0)), sy * (y - cut * (axis != 1)), sz * (z - cut * (axis != 2))]
                    if sy > 0:
                        p[0] *= top[0]
                        p[2] *= top[1]
                    index[sx, sy, sz, axis] = len(pts)
                    pts.append(move @ Vector(p))
    faces = []
    for axis in range(3):
        u, v = [a for a in range(3) if a != axis]
        for s in (-1, 1):
            ring = []
            for su, sv in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                k = [0, 0, 0]
                k[axis], k[u], k[v] = s, su, sv
                ring.append(index[(*k, axis)])
            faces.append(ring)
    flat = len(faces)
    for axis in range(3):
        u, v = [a for a in range(3) if a != axis]
        for su in (-1, 1):
            for sv in (-1, 1):
                k = [0, 0, 0]
                k[u], k[v] = su, sv
                low, high = list(k), list(k)
                low[axis], high[axis] = -1, 1
                faces.append([index[(*low, u)], index[(*high, u)], index[(*high, v)], index[(*low, v)]])
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                faces.append([index[sx, sy, sz, a] for a in range(3)])
    centre = move @ Vector((0, 0, 0))
    for i, f in enumerate(faces):
        mid = sum((pts[k] for k in f), Vector()) / len(f)
        way = (pts[f[1]] - pts[f[0]]).cross(pts[f[2]] - pts[f[0]])
        if way.dot(mid - centre) < 0:
            faces[i] = f[::-1]
    b.lay(pts, [tuple(f) for f in faces], kind, lambda i: 0.0 if i < flat else 1.0, colour)


def drum(b, rings, at, kind, sides=16, colour=None, turn=(0, 0, 0)):
    """A turned shape from (radius, height) rings. A short ring step carries the edge mark."""
    move = Matrix.Translation(at) @ Matrix.Rotation(turn[1], 4, 'Y') @ Matrix.Rotation(turn[0], 4, 'X')
    pts = [move @ Vector((math.cos(i / sides * math.tau) * r, y, math.sin(i / sides * math.tau) * r)) for r, y in rings for i in range(sides)]
    faces, edge = [], []
    for k in range(len(rings) - 1):
        near = math.dist(rings[k], rings[k + 1]) < 0.12
        for i in range(sides):
            j = (i + 1) % sides
            faces.append((k * sides + i, (k + 1) * sides + i, (k + 1) * sides + j, k * sides + j))
            edge.append(1.0 if near else 0.0)
    faces.append(tuple(range((len(rings) - 1) * sides, len(rings) * sides))[::-1])
    faces.append(tuple(range(sides)))
    edge += [0.0, 0.0]
    b.lay(pts, faces, kind, lambda i: edge[i], colour)


def rod(b, a, c, thick, kind, sides=8):
    a, c = Vector(a), Vector(c)
    way = (c - a).normalized()
    u = way.orthogonal().normalized()
    v = way.cross(u)
    pts = [p + (u * math.cos(i / sides * math.tau) + v * math.sin(i / sides * math.tau)) * thick for p in (a, c) for i in range(sides)]
    b.lay(pts, [(i, (i + 1) % sides, sides + (i + 1) % sides, sides + i) for i in range(sides)] + [tuple(range(sides))[::-1], tuple(range(sides, 2 * sides))], kind)


def warrior(head):
    """A hoplite with his shield up. The head is its own part, because Medusa crushes it."""
    f = Field((-0.9, -0.05, -0.9), (0.9, 2.3, 1.1), 0.02)
    top = (0.02, 1.76, 0.06)
    if head:
        f.add(f.ball(top, (0.12, 0.155, 0.14), False), 0.02)
        f.add(f.cone((top[0], top[1] - 0.1, top[2] + 0.07), (top[0], top[1] - 0.03, top[2] + 0.14), 0.05, 0.035, (1, 1, 1), False), 0.03)
        f.add(f.ball((top[0], top[1] + 0.05, top[2] - 0.03), (0.15, 0.16, 0.17), False), 0.015)
        f.add(f.ball((top[0], top[1] + 0.17, top[2] - 0.09), (0.035, 0.17, 0.26), False), 0.03)
        for s in (1, -1):
            f.add(f.cone((top[0] + 0.1 * s, top[1], top[2] + 0.08), (top[0] + 0.085 * s, top[1] - 0.17, top[2] + 0.1), 0.045, 0.03, (0.6, 1, 1), False), 0.02)
            f.cut(f.ball((top[0] + 0.05 * s, top[1] + 0.005, top[2] + 0.16), (0.03, 0.02, 0.05), False), 0.01)
    else:
        hip, neck = (0, 0.98, 0), (0.01, 1.54, 0.02)
        chest = (0.01, 1.36, 0.03)
        f.add(f.cone(hip, chest, 0.17, 0.22, (1.15, 1, 0.8), False))
        f.add(f.cone(chest, neck, 0.23, 0.13, (1.3, 1, 0.8), False), 0.1)
        f.add(f.cone(neck, (0.015, 1.66, 0.04), 0.085, 0.075, (1, 1, 1), False), 0.04)
        f.add(f.cone(hip, (0, 0.62, 0), 0.2, 0.29, (1.1, 1, 0.95), False), 0.08)
        for foot, knee, side in (((-0.2, 0.05, 0.42), (-0.17, 0.55, 0.36), -1), ((0.24, 0.05, -0.36), (0.18, 0.52, -0.08), 1)):
            f.add(f.cone((0.1 * side, 0.98, 0), knee, 0.125, 0.085, (1, 1, 1), False), 0.06)
            f.add(f.cone(knee, foot, 0.085, 0.055, (1, 1, 1), False), 0.04)
            f.add(f.cone(foot, (foot[0], 0.05, foot[2] + 0.17), 0.06, 0.05, (1.1, 1, 1), False), 0.03)
        for elbow, hand, side in (((-0.42, 1.3, 0.28), (-0.2, 1.5, 0.52), -1), ((0.46, 1.32, -0.22), (0.52, 1.62, -0.02), 1)):
            shoulder = (0.25 * side, 1.46, 0.02)
            f.add(f.ball(shoulder, 0.115, False), 0.05)
            f.add(f.cone(shoulder, elbow, 0.095, 0.07, (1, 1, 1), False), 0.04)
            f.add(f.cone(elbow, hand, 0.068, 0.05, (1, 1, 1), False), 0.03)
            f.add(f.ball(hand, 0.065, False), 0.02)
        f.add(f.cone((-0.24, 1.3, 0.56), (-0.24, 1.3, 0.62), 0.46, 0.4, (1, 1, 1), False), 0.02)
        f.add(f.cone((0.5, 1.5, -0.05), (0.62, 2.2, 0.32), 0.035, 0.012, (1, 1, 1), False), 0.01)
    b = Kit()
    ob = low_copy(f.mesh('w'), 1100 if head else 3400, False)
    b.lay([v.co.copy() for v in ob.data.vertices], [tuple(p.vertices) for p in ob.data.polygons], ROCK)
    bpy.data.objects.remove(ob)
    if not head:
        drum(b, [(0.62, 0), (0.62, 0.42), (0.54, 0.48)], (0, -0.44, 0), ROCK, 8)
    return b


def person(pose):
    f = Field((-1.1, -0.05, -1.1), (1.1, 2.3, 1.1), 0.022)
    hip, neck, head, legs, arms = {
        0: ((0, 0.95, 0), (0.02, 1.5, -0.08), (0.04, 1.72, -0.12), [((-0.3, 0.05, 0.35), (-0.2, 0.55, 0.25)), ((0.2, 0.05, -0.35), (0.18, 0.5, -0.05))], [((-0.42, 1.45, 0.25), (-0.12, 1.85, 0.42)), ((0.42, 1.5, 0.2), (0.16, 1.95, 0.36))]),
        1: ((0, 0.5, -0.1), (0, 1.05, 0.1), (0, 1.28, 0.18), [((-0.2, 0.05, -0.5), (-0.2, 0.08, 0.15)), ((0.24, 0.05, 0.4), (0.24, 0.52, 0.35))], [((-0.4, 0.85, 0.3), (-0.18, 1.25, 0.45)), ((0.42, 0.95, 0.35), (0.3, 1.35, 0.6))]),
        2: ((0, 0.95, 0), (0.04, 1.48, 0.2), (0.06, 1.7, 0.3), [((-0.16, 0.05, -0.62), (-0.14, 0.5, -0.2)), ((0.16, 0.12, 0.6), (0.16, 0.62, 0.42))], [((-0.38, 1.25, 0.45), (-0.36, 1.3, 0.8)), ((0.36, 1.15, -0.1), (0.42, 0.95, -0.4))]),
    }[pose]
    chest = [h + (n - h) * 0.68 for h, n in zip(hip, neck)]
    f.add(f.cone(hip, chest, 0.17, 0.2, (1.15, 1, 0.8), False))
    f.add(f.cone(chest, neck, 0.21, 0.13, (1.25, 1, 0.8), False), 0.1)
    f.add(f.cone(neck, head, 0.07, 0.065, (1, 1, 1), False), 0.05)
    f.add(f.ball(head, (0.115, 0.15, 0.135), False), 0.02)
    f.add(f.cone((head[0], head[1] - 0.09, head[2] + 0.07), (head[0], head[1] - 0.02, head[2] + 0.12), 0.05, 0.03, (1, 1, 1), False), 0.03)
    f.add(f.ball((head[0], head[1] + 0.04, head[2] - 0.05), (0.135, 0.15, 0.14), False), 0.015)
    if pose != 2:
        f.add(f.cone((head[0], head[1], head[2] - 0.1), (head[0], head[1] - 0.34, head[2] - 0.14), 0.1, 0.05, (1.1, 1, 0.7), False), 0.04)
    hem = (hip[0], max(hip[1] - 0.5, 0.12), hip[2] - 0.05)
    f.add(f.cone(hip, hem, 0.2, 0.31, (1.1, 1, 0.95), False), 0.08)
    for (foot, knee), side in zip(legs, (-1, 1)):
        top = (hip[0] + 0.1 * side, hip[1], hip[2])
        f.add(f.cone(top, knee, 0.12, 0.08, (1, 1, 1), False), 0.06)
        f.add(f.cone(knee, foot, 0.075, 0.05, (1, 1, 1), False), 0.04)
        f.add(f.cone(foot, (foot[0], 0.05, foot[2] + 0.17), 0.055, 0.045, (1.1, 1, 1), False), 0.03)
    for (elbow, hand), side in zip(arms, (-1, 1)):
        top = (neck[0] + 0.23 * side, neck[1] - 0.08, neck[2])
        f.add(f.ball(top, 0.1, False), 0.06)
        f.add(f.cone(top, elbow, 0.085, 0.062, (1, 1, 1), False), 0.04)
        f.add(f.cone(elbow, hand, 0.062, 0.042, (1, 1, 1), False), 0.03)
        way = (Vector(hand) - Vector(elbow)).normalized()
        palm = Vector(hand) + way * 0.05
        f.add(f.ball(palm, (0.052, 0.06, 0.05), False), 0.02)
        for k in range(4):
            start = palm + Vector((0.022 * (k - 1.5), 0, 0))
            f.add(f.cone(start, start + way * 0.12 + Vector((0.012 * (k - 1.5), 0.02, 0)), 0.014, 0.011, (1, 1, 1), False), 0.012)
    low = np.clip((hip[1] + 0.12 - f.y) / 0.6, 0, 1)
    f.d = f.d + 0.02 * low * np.sin(np.arctan2(f.z - hip[2], f.x - hip[0]) * 11.0 + f.y * 3.0)
    b = Kit()
    ob = low_copy(f.mesh('p'), 3000, False)
    b.lay([v.co.copy() for v in ob.data.vertices], [tuple(p.vertices) for p in ob.data.polygons], ROCK)
    bpy.data.objects.remove(ob)
    drum(b, [(0.8, 0), (0.8, 0.1), (0.74, 0.16)], (0, -0.08, 0), ROCK, 24)
    return b


def fountain():
    b = Kit()
    n = 20
    for i in range(n):
        a = i / n * math.tau
        block(b, (2.24, 1.0, 0.7), (math.cos(a) * 7.0, 0.5, math.sin(a) * 7.0), ROCK, (0, -a + math.pi / 2, 0), (1, 1), 0.04)
        block(b, (2.36, 0.28, 1.05), (math.cos(a) * 7.0, 1.14, math.sin(a) * 7.0), ROCK, (0, -a + math.pi / 2, 0), (1, 1), 0.07)
    drum(b, [(1.7, 0), (1.7, 0.5), (1.5, 0.6), (1.1, 1.1), (0.75, 1.5), (0.6, 2.2), (0.7, 3.0), (1.2, 3.3), (2.7, 3.75), (2.9, 3.95), (2.8, 4.05), (2.4, 3.9), (0.6, 3.7)], (0, 0, 0), ROCK, 28)
    drum(b, [(0.5, 0), (0.42, 0.8), (0.5, 1.3), (0.9, 1.5), (1.5, 1.72), (1.56, 1.84), (1.2, 1.78), (0.3, 1.7)], (0, 3.7, 0), ROCK, 24)
    drum(b, [(0.3, 0), (0.42, 0.3), (0.34, 0.6), (0.06, 1.0)], (0, 5.4, 0), ROCK, 14)
    return b


def tram():
    b = Kit()
    for x in (-5.2, 5.2):
        block(b, (9.6, 0.5, 2.9), (x, 0.75, 0), DARK)
        block(b, (9.8, 1.35, 3.3), (x, 1.7, 0), ROCK, cut=0.12)
        block(b, (9.4, 1.6, 2.9), (x, 3.1, 0), DARK)
        block(b, (9.8, 0.3, 3.3), (x, 3.98, 0), ROCK, cut=0.08)
        block(b, (9.4, 0.35, 2.9), (x, 4.28, 0), ROCK, (0, 0, 0), (0.96, 0.78), 0.1)
        for i in range(7):
            for s in (1, -1):
                block(b, (0.24, 1.6, 0.16), (x - 4.6 + i * 1.53, 3.1, 1.53 * s), ROCK)
        for i in range(3):
            block(b, (1.6, 0.4, 1.4), (x - 3 + i * 3, 4.6, 0), ROCK, cut=0.08)
        for k in (-3.0, 3.0):
            for s in (1, -1):
                drum(b, [(0.5, 0), (0.55, 0.08), (0.55, 0.2), (0.42, 0.26)], (x + k - 0.7, 0.5, 1.3 * s), DARK, 16, turn=(math.pi / 2, 0, 0))
                drum(b, [(0.5, 0), (0.55, 0.08), (0.55, 0.2), (0.42, 0.26)], (x + k + 0.7, 0.5, 1.3 * s), DARK, 16, turn=(math.pi / 2, 0, 0))
    for i in range(6):
        block(b, (0.14, 2.9 - 0.12 * (i % 2), 2.7 - 0.12 * (i % 2)), (-0.4 + 0.16 * i, 2.4, 0), DARK)
    rod(b, (-4.6, 4.7, 0.5), (-3.2, 6.0, 0.5), 0.06, STEEL)
    rod(b, (-4.6, 4.7, -0.5), (-3.2, 6.0, -0.5), 0.06, STEEL)
    rod(b, (-3.2, 6.0, -0.9), (-3.2, 6.0, 0.9), 0.06, STEEL)
    return b


def panel():
    b = Kit()
    for x in (-3.0, 3.0):
        block(b, (0.2, 5.1, 0.3), (x, 2.6, 0), STEEL, cut=0.05)
        block(b, (0.44, 0.16, 2.0), (x, 0.09, 0), DARK, (0, 0, 0), (0.9, 0.94), 0.04)
        for s in (1, -1):
            block(b, (0.12, 1.75, 0.16), (x, 0.92, 0.48 * s), DARK, (-0.5 * s, 0, 0), cut=0.03)
            drum(b, [(0.09, 0), (0.09, 0.04), (0.05, 0.07)], (x, 0.17, 0.8 * s), STEEL, 6)
        for y in (0.9, 2.7, 4.5):
            block(b, (0.34, 0.24, 0.24), (x * 0.965, y, 0), STEEL, cut=0.04)
            for s in (1, -1):
                drum(b, [(0.05, 0), (0.05, 0.02), (0.03, 0.035)], (x * 0.935, y, 0.12 * s), DARK, 6, turn=(math.pi / 2 * s, 0, 0))
        block(b, (0.24, 0.1, 0.34), (x, 5.19, 0), HAZARD, cut=0.03)
    block(b, (6.0, 0.34, 0.4), (0, 0.36, 0), STEEL, cut=0.06)
    block(b, (5.6, 0.1, 0.2), (0, 0.56, 0), DARK, cut=0.02)
    return b


def gondola():
    b = Kit()
    block(b, (6.2, 0.1, 2.2), (0, 0.06, 0), STEEL)
    for i in range(4):
        block(b, (1.46, 0.07, 2.0), (-2.28 + i * 1.52, 0.14, 0), WOOD, cut=0.02)
    block(b, (6.3, 0.26, 0.1), (0, 0.16, 1.1), HAZARD)
    block(b, (6.3, 0.26, 0.1), (0, 0.16, -1.1), HAZARD)
    for z in (-1.06, 1.06):
        for y in (0.65, 1.15, 1.7):
            rod(b, (-3.05, y, z), (3.05, y, z), 0.055 if y > 1.5 else 0.035, STEEL)
        for i in range(5):
            block(b, (0.09, 1.7, 0.09), (-3.0 + i * 1.5, 0.88, z), STEEL, cut=0.015)
        block(b, (1.9, 0.62, 0.06), (0, 0.9, z * 1.05), PAINT)
    for x in (-3.05, 3.05):
        block(b, (0.14, 2.5, 0.14), (x, 1.25, 0.9), DARK, (-0.3, 0, 0))
        block(b, (0.14, 2.5, 0.14), (x, 1.25, -0.9), DARK, (0.3, 0, 0))
        block(b, (0.62, 0.62, 0.9), (x * 0.92, 2.5, 0), HAZARD, cut=0.08)
        drum(b, [(0.3, 0), (0.34, 0.04), (0.34, 0.3), (0.3, 0.34)], (x * 0.92 - 0.17, 2.95, 0), DARK, 14, turn=(0, 0, 0))
        block(b, (0.2, 0.12, 0.2), (x * 0.92, 2.2, 0.36), GLOW)
    for i in range(3):
        block(b, (1.1, 1.5, 0.05), (-1.7 + i * 0.5, 0.95, 0.25 - 0.16 * i), PAINT, (0.16, 0, 0), cut=0.01, colour=tint('a9c8d0'))
    drum(b, [(0.2, 0), (0.24, 0.42), (0.25, 0.46)], (1.7, 0.18, 0.4), PAINT, 12, tint('3f6f8c'))
    drum(b, [(0.2, 0), (0.24, 0.42), (0.25, 0.46)], (2.2, 0.18, -0.3), PAINT, 12, tint('8c5a3f'))
    return b


def cable():
    b = Kit()
    for x in (-2.75, 2.75):
        rod(b, (x, 0, 0), (x, 1.0, 0), 0.045, DARK, 6)
    return b


def shard(seed):
    """A flat piece of thick glass with a chipped outline."""
    rnd = random.Random(seed)
    n = 5 + seed % 2
    ring = [(math.cos(i / n * math.tau + rnd.uniform(-0.3, 0.3)) * rnd.uniform(0.35, 0.75), math.sin(i / n * math.tau) * rnd.uniform(0.8, 1.45)) for i in range(n)]
    pts = [Vector((x, y, z)) for z in (-0.05, 0.05) for x, y in ring]
    faces = [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return Kit().lay(pts, faces, ROCK, lambda i: float(i > 1), tint('cfe6f2'))


def bench():
    b = Kit()
    for x in (-1.5, 1.5):
        block(b, (0.5, 0.62, 0.9), (x, 0.31, 0), ROCK, (0, 0, 0), (0.92, 0.94), 0.05)
    for i in range(4):
        block(b, (4.2, 0.1, 0.2), (0, 0.68, -0.36 + i * 0.24), WOOD, cut=0.025)
    for i in range(3):
        block(b, (4.2, 0.18, 0.08), (0, 1.0 + i * 0.24, -0.52 - i * 0.05), WOOD, (-0.16, 0, 0), cut=0.025)
    for x in (-1.5, 1.5):
        block(b, (0.08, 1.0, 0.1), (x, 1.12, -0.6), STEEL, (-0.16, 0, 0))
    return b


def lamp():
    b = Kit()
    drum(b, [(0.36, 0), (0.36, 0.14), (0.3, 0.22), (0.13, 0.5)], (0, 0, 0), DARK, 14)
    rod(b, (0, 0.4, 0), (0, 5.6, 0), 0.085, DARK, 10)
    drum(b, [(0.13, 0), (0.16, 0.05), (0.16, 0.16), (0.1, 0.22)], (0, 3.2, 0), STEEL, 10)
    drum(b, [(0.09, 0), (0.5, 0.1), (0.62, 0.16), (0.62, 0.22), (0.1, 0.34)], (0, 6.45, 0), DARK, 18)
    for i in range(4):
        a = i * math.pi / 2 + 0.4
        rod(b, (0, 5.55, 0), (math.cos(a) * 0.42, 5.75, math.sin(a) * 0.42), 0.025, DARK, 5)
        rod(b, (math.cos(a) * 0.42, 5.75, math.sin(a) * 0.42), (math.cos(a) * 0.46, 6.55, math.sin(a) * 0.46), 0.025, DARK, 5)
    return b


def shade():
    b = Kit()
    drum(b, [(0.3, 0), (0.38, 0.06), (0.41, 0.72), (0.34, 0.78)], (0, 5.72, 0), GLOW, 18)
    return b


def trough():
    b = Kit()
    for z in (-0.44, 0.44):
        block(b, (3.86, 1.1, 0.16), (0, 0.55, z), ROCK, cut=0.05)
        block(b, (3.96, 0.16, 0.28), (0, 1.12, z), ROCK, cut=0.05)
    for x in (-1.88, 1.88):
        block(b, (0.16, 1.1, 0.8), (x, 0.55, 0), ROCK, cut=0.05)
        block(b, (0.26, 0.16, 1.0), (x, 1.12, 0), ROCK, cut=0.05)
    block(b, (3.7, 0.12, 0.8), (0, 0.98, 0), DARK, cut=0.02, colour=tint('4a3b2e'))
    return b


def rubble():
    b = Kit()
    rnd = random.Random(4)
    for i in range(6):
        s = rnd.uniform(0.28, 0.75)
        block(b, (s * rnd.uniform(1.0, 1.8), s * 0.75, s), (-1.5 + i * 0.6, s * 0.3, rnd.uniform(-0.25, 0.25)), ROCK, (rnd.uniform(-0.5, 0.5), rnd.uniform(0, 3), rnd.uniform(-0.5, 0.5)), (0.8, 0.85), 0.08)
    return b


def post():
    b = Kit()
    block(b, (0.12, 1.3, 0.16), (0, 0.65, 0), STEEL, cut=0.03)
    block(b, (0.24, 0.05, 0.36), (0, 0.03, 0), DARK, cut=0.015)
    block(b, (2.52, 0.09, 0.2), (1.25, 1.33, 0), STEEL, cut=0.03)
    block(b, (2.4, 0.09, 0.1), (1.25, 0.14, 0), DARK, cut=0.02)
    return b


def rib():
    """One rib of the glass canopy in front of a lobby. The wall is at x 0."""
    b = Kit()
    block(b, (2.7, 0.2, 0.12), (-1.35, 0.12, 0), STEEL, (0, 0, -0.1), cut=0.03)
    rod(b, (0, 1.9, 0), (-2.2, 0.36, 0), 0.035, STEEL, 6)
    block(b, (0.12, 0.5, 0.4), (-0.06, 0.1, 0), DARK, cut=0.03)
    block(b, (0.12, 0.3, 0.3), (-0.06, 1.9, 0), DARK, cut=0.03)
    return b


def machine():
    b = Kit()
    block(b, (4.4, 0.25, 2.6), (0, 0.13, 0), DARK)
    block(b, (4.0, 1.7, 2.3), (0, 1.1, 0), PAINT, cut=0.06)
    for i in range(7):
        block(b, (3.6, 0.07, 0.08), (0, 0.55 + i * 0.18, 1.17), DARK, (0.5, 0, 0), cut=0.01)
    for x in (-1.0, 1.0):
        drum(b, [(0.8, 0), (0.84, 0.05), (0.84, 0.3), (0.76, 0.34), (0.76, 0.1)], (x, 1.95, 0), STEEL, 18)
        for i in range(4):
            block(b, (0.68, 0.03, 0.2), (x + math.cos(i * math.pi / 2) * 0.36, 2.1, math.sin(i * math.pi / 2) * 0.36), DARK, (0.4, -i * math.pi / 2, 0), cut=0.005)
    rod(b, (2.0, 0.6, 0.5), (3.6, 0.6, 0.5), 0.2, STEEL, 10)
    rod(b, (3.6, 0.6, 0.5), (3.6, 0, 0.5), 0.2, STEEL, 10)
    return b


def mast():
    b = Kit()
    rod(b, (0, 0, 0), (0, 9.0, 0), 0.12, STEEL, 6)
    for y in (3.0, 6.0):
        for i in range(3):
            a = i / 3 * math.tau
            rod(b, (0, y, 0), (math.cos(a) * 2.2, 0, math.sin(a) * 2.2), 0.03, DARK, 4)
    for y in (4.5, 5.4, 7.2):
        block(b, (1.6, 0.08, 0.08), (0, y, 0), STEEL)
    drum(b, [(0.1, 0), (0.7, 0.25), (0.74, 0.3), (0.1, 0.12)], (0.3, 3.6, 0), PAINT, 16, turn=(1.2, 0.6, 0))
    drum(b, [(0.12, 0), (0.12, 0.26), (0.06, 0.32)], (0, 9.0, 0), GLOW, 8, tint('ff3018'))
    return b


out = sys.argv[sys.argv.index('--') + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
keep = []
for title, bits in {'Person0': person(0), 'Person1': person(1), 'Person2': person(2), 'Warrior': warrior(False), 'WarriorHead': warrior(True), 'Fountain': fountain(), 'Tram': tram(), 'Panel': panel(), 'Gondola': gondola(), 'Cable': cable(), 'Shard': shard(2), 'Shard1': shard(5), 'Shard2': shard(9), 'Bench': bench(), 'Lamp': lamp(), 'Shade': shade(), 'Trough': trough(), 'Rubble': rubble(), 'Post': post(), 'Rib': rib(), 'Machine': machine(), 'Mast': mast()}.items():
    hub = bpy.data.objects.new(title, None)
    bpy.context.collection.objects.link(hub)
    ob = bits.mesh(title + 'Skin')
    if title.startswith(('Person', 'Warrior')):
        ob.data.shade_smooth()
    ob.parent = hub
    keep += [hub, ob]
bpy.ops.object.select_all(action='DESELECT')
for ob in keep:
    ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=f'{out}/terrace.glb', use_selection=True, export_yup=False, export_materials='NONE', export_texcoords=True, export_vertex_color='ACTIVE', export_active_vertex_color_when_no_material=True, export_animations=False, export_apply=False)
print('BUILT', [(o.name, len(o.data.polygons)) for o in keep if o.type == 'MESH'])
