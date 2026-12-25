"""Builds Medusa: blender -b --factory-startup -P medusa.py -- <out folder> [look]"""
import math, os, random, re, sys
sys.path.insert(0, os.path.dirname(__file__))
import bpy, mathutils
import head as heads, trunk
from sculpt import *
from rigging import *

SHOULDER, ELBOW, WRIST = (3.7, 10.1, 0.0), (6.7, 6.9, -0.6), (7.8, 3.2, 2.0)
FINGERS = (-0.62, -0.2, 0.24, 0.66)
LONG = (3.5, 3.9, 3.85, 3.4)
GREEN = BELLY
BONES = {
    'hips': ((0, 2.6, 0), (0, 5.0, 0.1), 2.6), 'spine': ((0, 5.0, 0.1), (0, 7.6, 0.2), 2.2), 'chest': ((0, 7.6, 0.2), (0, 10.6, 0.1), 3.0), 'neck': ((0, 11.0, 0.1), (0, 12.3, 0.5), 0.95),
    'upper': (SHOULDER, ELBOW, 1.05), 'fore': (ELBOW, WRIST, 0.85), 'hand': (WRIST, (7.8, 3.2, 3.4), 0.75), 'thumb': ((7.0, 3.1, 2.6), (6.3, 2.9, 3.9), 0.3),
}
PARENTS = {'spine': 'hips', 'chest': 'spine', 'neck': 'chest', 'upper': 'chest', 'fore': 'upper', 'hand': 'fore', 'thumb': 'hand'}
MIDDLE = ('hips', 'spine', 'chest', 'neck')
trunk.NECKS['Serpent'] = dict(tall=0.42, fin=0.0, lean=1.3)


def finger(i):
    x, long = FINGERS[i], LONG[i]
    at = lambda a, b, c: tuple(Vector(WRIST) + Vector((a, b, c)))
    return at(x * 0.9, 0.0, 1.35), at(x * 1.35, 0.32, 1.35 + (long - 1.35) * 0.5), at(x * 1.6, -0.1, long)


for i in range(4):
    root, joint, end = finger(i)
    BONES[f'digit{i}'] = (root, joint, 0.3)
    BONES[f'tip{i}'] = (joint, end, 0.27)
    PARENTS[f'digit{i}'], PARENTS[f'tip{i}'] = 'hand', f'digit{i}'


def kinded(bits, start, kind, glow=0.0):
    bits.rgb[start:] = [[(c[0], kind if c[1] == ARMOUR else c[1], glow) for c in face] for face in bits.rgb[start:]]


def figure(step):
    f = Field((-9.6, 1.2, -3.4), (9.6, 13.2, 6.6), step)
    f.add(f.ball((0, 3.6, 0.0), (2.45, 2.3, 2.25)))
    f.add(f.ball((0, 6.2, 0.1), (1.8, 2.0, 1.5)), 0.9)
    f.add(f.ball((0, 9.0, 0.0), (2.9, 2.1, 1.95)), 1.0)
    f.add(f.ball((0, 9.2, 1.05), (2.0, 1.35, 1.15)), 0.7)
    f.add(f.cone((0, 11.0, -0.3), (3.3, 10.2, -0.1), 0.95, 0.85), 0.6)
    f.add(f.cone((0, 10.4, 0.0), (0, 12.8, 0.4), 1.0, 0.85), 0.5)
    f.add(f.ball(SHOULDER, 1.25), 0.5)
    f.add(f.cone(SHOULDER, ELBOW, 1.05, 0.68), 0.4)
    f.add(f.ball(tuple(Vector(SHOULDER).lerp(Vector(ELBOW), 0.45) + Vector((0.1, 0.1, 0.3))), (0.85, 1.2, 0.8)), 0.4)
    f.add(f.ball(ELBOW, 0.72), 0.2)
    f.add(f.cone(ELBOW, WRIST, 0.78, 0.46), 0.25)
    f.add(f.ball(tuple(Vector(ELBOW).lerp(Vector(WRIST), 0.3)), (0.85, 1.0, 0.9)), 0.4)
    x, y, z = WRIST
    f.add(f.cone((x, y, z + 0.1), (x, y, z + 1.3), 0.5, 0.62, (1.35, 0.6, 1)), 0.25)
    for i in range(4):
        root, k, end = finger(i)
        f.add(f.cone(root, k, 0.25, 0.21), 0.12)
        f.add(f.ball(k, 0.27), 0.05)
        f.add(f.cone(k, end, 0.21, 0.15), 0.05)
    f.add(f.cone((x - 0.6, y - 0.05, z + 0.5), (x - 1.15, y + 0.05, z + 1.25), 0.27, 0.22), 0.15)
    f.add(f.cone((x - 1.15, y + 0.05, z + 1.25), (x - 1.5, y - 0.3, z + 2.0), 0.22, 0.15), 0.05)
    return f


def body(step):
    ob = low_copy(figure(step).mesh('high'), 4200)
    seen, b = Surface(ob), Bits()
    limb = lambda c: abs(c.x) > 3.6 or c.y > 11.3

    def colour(c, n):
        shade = 0.6 + 0.24 * n.y + 0.12 * n.z + 0.06 * math.sin(c.x * 3.1 + c.y * 2.3 + c.z * 2.7)
        far = Vector((abs(c.x), c.y, c.z)) - Vector(WRIST)
        if far.z > 0.9 or abs(c.x) > 6.6 and c.y < 3.0:
            shade *= float(smooth(3.9, 1.2, far.z)) * 0.75 + 0.2
        return (shade, SKIN, 0.0) if limb(c) else (0.22 + 0.2 * n.y, ARMOUR, 0.0) if c.y > 4.9 else (0.4 + 0.2 * n.y, GREEN, 0.0)

    b.skin(ob, colour)
    trunk_ = lambda q: not limb(q)
    start = len(b.rgb)
    shingles(b, seen, (0, 5.6, 0.0), (0, 1.7, 0.0), 5, (-math.pi, math.pi, 13), 1.5, up=(0, 0, 1), keep=trunk_, lift=0.2, shade=0.55)
    kinded(b, start, GREEN)
    shingles(b, seen, (0, 10.6, 0.0), (0, 5.3, 0.1), 9, (-math.pi, math.pi, 15), 1.12, up=(0, 0, 1), keep=lambda q: trunk_(q) and abs(q.x) < 3.4, lift=0.2, ridge=0.16, shade=0.36)
    for i, (y, long, wide) in enumerate(((10.2, 2.1, 2.7), (8.9, 2.0, 2.3), (7.7, 1.8, 1.9), (6.6, 1.7, 1.7))):
        at, n = seen.hit((0, y, 0), (0, 0, 1))
        b.put(plate(at + n * 0.16, n, (0, -1, 0.1), long, wide, 0.1, 0.14, 0.82))
        for s in (1, -1):
            at, n = seen.hit((0, y - 0.15, 0), (0.75 * s, 0, 0.8))
            b.put(plate(at + n * 0.12, n, (-0.12 * s, -1, 0.05), long * 0.85, wide * 0.6, 0.12, 0.16, 0.5))
    for i in range(17):
        w = i / 17 * math.tau
        out = Vector((math.sin(w), 0, math.cos(w)))
        for y, r, long, sh in ((5.3, 2.05, 2.5, 0.72), (5.15, 1.95, 3.5, 0.45)):
            turn = w if y > 5.2 else w + math.pi / 17
            o = Vector((math.sin(turn), 0, math.cos(turn)))
            b.put(plate(Vector((0, y - 0.6, 0.05)) + o * r * 1.12, o, o * 0.42 + Vector((0, -1, 0)), long, 0.78, 0.05, 0.1, sh))
    for i in range(18):
        w = i / 18 * math.tau
        o = Vector((math.sin(w), 0, math.cos(w)))
        b.put(plate(Vector((0, 5.25, 0.05)) + o * 1.78, o, o.cross(Vector((0, 1, 0))), 0.95, 0.7, 0.1, 0.3, 0.95))
    for i in range(13):
        w = i / 13 * math.tau
        o = Vector((math.sin(w), 0, math.cos(w)))
        tall = 1.75 - 0.55 * math.cos(w)
        b.put(plate(Vector((0, 11.05 - 0.12 * math.cos(w), 0.12)) + o * Vector((1.35, 0, 1.2)).length * 0.78, o * 0.9 + Vector((0, 0.15, 0)), o * 0.42 + Vector((0, 1, 0)), tall, 0.85, 0.12, 0.16, 0.85 if i % 2 else 0.66))
    for s in (1, -1):
        side = lambda q: Vector((q[0] * s, q[1], q[2]))
        c = Vector((3.75, 10.15, 0.0))
        for ring_, (y, r, n, long, wide, sh) in enumerate(((0.85, 0.75, 5, 1.5, 1.15, 0.95), (0.35, 1.25, 7, 1.7, 1.25, 0.62), (-0.35, 1.5, 7, 1.6, 1.3, 0.42))):
            for j in range(n):
                w = (j / (n - 1) - 0.5) * math.pi * 1.25
                o = Vector((math.cos(w), 0, math.sin(w)))
                b.put(plate(side(c + Vector((0, y, 0)) + o * r), side(o + Vector((0, 0.8 - 0.3 * ring_, 0))), side(o * 0.75 + Vector((0, -0.8, 0))), long, wide, 0.2, 0.2, sh))
        start = len(b.rgb)
        shingles(b, seen, side((4.6, 9.1, -0.15)), side((6.4, 7.2, -0.5)), 4, (-2.3, 2.3, 5), 0.85, up=(0.7, 0.6, 0), lift=0.2, shade=0.5, grow=0.7)
        kinded(b, start, GREEN)
        shingles(b, seen, side(tuple(Vector(ELBOW).lerp(Vector(WRIST), 0.38))), side(tuple(Vector(ELBOW).lerp(Vector(WRIST), 0.92))), 4, (-math.pi, math.pi, 7), 1.05, up=(1, 0, 0), lift=0.12, ridge=0.2, shade=0.85, grow=0.8)
    return b


def spikes():
    b = Bits()
    for x, y, z, l in ((4.1, 11.3, -0.2, 1.7), (4.9, 10.9, 0.3, 1.35), (4.7, 11.0, -0.9, 1.35)):
        b.put(horn([(x, y - 0.3, z), (x + 0.4 * l, y + 0.5 * l, z - 0.15 * l), (x + 0.45 * l, y + 1.05 * l, z - 0.5 * l)], 0.3, 6, 5), True)
    b.put(horn([ELBOW, tuple(Vector(ELBOW) + Vector((0.5, 0.3, -0.8))), tuple(Vector(ELBOW) + Vector((0.6, 0.9, -1.5)))], 0.24, 5, 5), True)
    ends = [(finger(i)[1], finger(i)[2]) for i in range(4)] + [((6.65, 3.25, 3.25), (6.3, 2.9, 4.0))]
    for joint, end in ends:
        end, way = Vector(end), (Vector(end) - Vector(joint)).normalized()
        b.put(trunk.claw([end - way * 0.25, end + way * 0.55, end + way * 1.05 + Vector((0, -0.16, 0)), end + way * 1.5 + Vector((0, -0.55, 0))], 0.21), True)
    return b


EYE_AT = Vector((0.66, 1.98, 1.5))


def face(lower, step):
    f = Field((-2.6, -1.4, -2.0), (2.6, 4.4, 2.9), step)
    if lower:
        f.add(f.cone((1.0, 0.95, 0.05), (0.42, 0.1, 1.35), 0.36, 0.36))
        f.add(f.ball((0, 0.02, 1.45), (0.6, 0.42, 0.45)), 0.2)
        f.add(f.cone((0, -0.42, 1.5), (0, -0.85, 1.62), 0.26, 0.06), 0.15)
        f.add(f.cone((0, 0.0, 0.3), (0, -0.1, 1.2), 0.5, 0.42, (1.2, 0.5, 1)), 0.2)
        x, y, z = f.p(True)
        f.cut(np.maximum(0.3 + 0.4 * smooth(0.35, 0.95, x) - y, -(z - 0.45)), 0.06)
        return f
    f.add(f.ball((0, 2.7, -0.15), (1.5, 1.45, 1.5)))
    f.add(f.ball((0, 1.7, 0.55), (1.2, 1.35, 1.15)), 0.3)
    f.add(f.ball((0.95, 1.42, 1.0), (0.42, 0.26, 0.42)), 0.16)
    f.add(f.cone((0.98, 1.3, 1.0), (1.2, 0.9, 0.2), 0.2, 0.22), 0.16)
    f.add(f.cone((0.12, 2.1, 1.84), (1.4, 2.74, 1.05), 0.32, 0.22, (1, 0.8, 1)), 0.12)
    f.add(f.cone((0, 2.2, 1.68), (0, 1.38, 2.02), 0.17, 0.25), 0.14)
    f.add(f.ball((0.2, 1.3, 1.85), (0.17, 0.14, 0.2)), 0.07)
    f.add(f.ball((0, 0.92, 1.4), (0.72, 0.34, 0.45)), 0.18)
    f.cut(f.ball((0.68, 1.95, 1.72), (0.46, 0.25, 0.4)), 0.1)
    f.cut(f.ball((1.0, 0.98, 1.35), (0.28, 0.32, 0.34)), 0.16)
    f.cut(f.ball((0.13, 1.18, 2.05), (0.08, 0.07, 0.14)), 0.03)
    f.add(f.cone((1.3, 1.95, -0.1), (2.15, 2.45, -0.75), 0.3, 0.05, (0.7, 1, 1)), 0.12)
    x, y, z = f.p(True)
    f.cut(np.maximum(y - (0.66 + 0.16 * smooth(0.3, 0.95, x)), -(z - 0.3)), 0.06)
    return f


def head_hide(lower, step):
    ob = low_copy(face(lower, step).mesh('high'), 520 if lower else 1500)
    seen, b = Surface(ob), Bits()

    def colour(c, n):
        q = Vector((abs(c.x), c.y, c.z))
        shade = 0.62 + 0.26 * n.y + 0.14 * n.z
        shade *= 0.12 + 0.88 * float(smooth(0.3, 0.62, (q - EYE_AT - Vector((0, 0, 0.1))).length))
        streak = q.z > 0.7 and 0.4 < q.x < 0.95 and 0.75 < q.y < 1.75 and abs(q.x - 0.62 - 0.12 * math.sin(q.y * 5)) < 0.1 + 0.08 * (q.y - 0.7)
        if streak or lower and q.y < -0.35:
            return (0.35, GREEN, 0.0)
        if (n.y < -0.5 if not lower else n.y > 0.5) and q.z > 0.4 and q.x < 0.8 and (0.4 < q.y < 0.95 if not lower else q.y > 0):
            return (0.1, SKIN, 0.05)
        if q.z < 0.35 and q.y > 1.2 or q.y > 3.0:
            return (0.35 + 0.2 * n.y, GREEN, 0.0)
        return (min(max(shade, 0.03), 1), SKIN, 0.0)

    b.skin(ob, colour)
    start = len(b.rgb)
    if lower:
        shingles(b, seen, (0, -0.1, 1.4), (0, 0.4, -0.4), 4, (2.2, 4.1, 5), 0.55, lift=0.25, shade=0.45)
    else:
        shingles(b, seen, (0, 2.5, 0.9), (0, 2.2, -1.5), 5, (-2.3, 2.3, 9), 0.95, keep=lambda q: q.y > 1.0 and not (q.z > 0.75 and q.y < 2.9), lift=0.26, shade=0.55)
        for s in (1, -1):
            for i, (x, y, z, l) in enumerate(((0.3, 2.26, 2.0, 0.62), (0.68, 2.42, 1.9, 0.75), (1.06, 2.62, 1.5, 0.85), (1.36, 2.8, 1.0, 0.95))):
                b.put(plate((x * s, y, z), (0.3 * s, 0.75, 0.65), (0.6 * s, 0.45, -0.55), l, 0.5, 0.25, 0.3, 0.7))
    kinded(b, start, GREEN)
    return b


def tusks(lower):
    b = Bits()
    t = lambda a, m, e, r: b.put(horn([a, m, e], r, 6, 5), True)
    if lower:
        t((0.5, 0.1, 1.45), (0.78, 0.65, 1.75), (0.74, 1.3, 1.72), 0.15)
        for i in range(4):
            b.put(heads.tooth((0.1 + 0.13 * i, 0.12, 1.72 - 0.07 * i), (0.05, 1, 0.1), 0.24, 0.06), True)
    else:
        t((0.36, 0.72, 1.68), (0.42, 0.3, 1.85), (0.38, -0.18, 1.72), 0.12)
        for i in range(5):
            b.put(heads.tooth((0.09 + 0.15 * i, 0.7 + 0.02 * i, 1.75 - 0.1 * i), (0.05, -1, 0.1), 0.24 if i != 2 else 0.1, 0.06), True)
    return b


def mouth_(lower):
    pts, faces, tone = [], [], []
    for i in range(5):
        u = i / 4
        for j in range(5):
            v = j / 4 * 2 - 1
            pts.append(Vector((v * (0.62 + 0.25 * u), (0.08 if lower else 0.72) + (0.1 * v * v if lower else 0.12 * (1 - v * v)), 1.6 - 1.7 * u - 0.12 * v * v)))
            tone.append(u)
    for i in range(4):
        for j in range(4):
            q = (i * 5 + j, i * 5 + j + 1, i * 5 + 6 + j, i * 5 + 5 + j)
            faces.append(q if lower else q[::-1])
    b = Bits().put(toned(pts, faces, tone))
    if lower:
        t = tube(curve([(0, 0.1, 0.3), (0, 0.22, 1.1), (0, 0.12, 1.75), (0, -0.3, 2.15)], 7), lambda u: 0.24 * (1 - u) ** 0.5 + 0.02, 5)
        b.put((t[0], t[1], [[tuple(0.4 * (1 - x) for x in c) for c in face_] for face_ in t[2]]))
    return b


def eyeball():
    pts, faces, tone = [], [], []
    out = Vector((0.3, 0.02, 1)).normalized()
    a = Vector((0, 1, 0)).cross(out).normalized()
    up = out.cross(a)
    for i in range(9):
        t = i / 8 * math.pi * 0.55
        for j in range(16):
            w = j / 16 * math.tau
            pts.append(EYE_AT + (out * math.cos(t) + ((a * math.cos(w) + up * 0.22 * math.cos(w)) * 1.3 + up * math.sin(w) * 0.62) * math.sin(t)) * 0.3)
            tone.append(abs(math.cos(w)) * math.sin(t))
        if i:
            for j in range(16):
                o = (i - 1) * 16
                faces.append((o + j, o + (j + 1) % 16, o + 16 + (j + 1) % 16, o + 16 + j)[::-1])
    return Bits().put(toned(pts, faces, tone), True)


SOCKET = Vector((0.67, 1.97, 0)), (0.47, 0.31)


def rim(seen, w, grow=1.0):
    (x, y, _), (wide, tall) = SOCKET
    px, py = x + math.cos(w) * wide * grow, y + math.sin(w) * tall * grow + 0.09 * math.cos(w) * grow
    at, n = seen.hit((px, py, 0), (0, 0, 1))
    return Vector(at), Vector(n)


def pits(seen):
    """The empty sockets: a deep bowl for each eye. The tone runs from 0 in the depth to 1 at the rim."""
    pts, faces, tone, rows, count = [], [], [], 5, 22
    for i in range(rows):
        u = i / (rows - 1)
        for j in range(count):
            at, n = rim(seen, j / count * math.tau, max(u, 0.02))
            edge, _ = rim(seen, j / count * math.tau)
            z = 1.34 + (edge.z + 0.03 - 1.34) * u ** 2.5
            pts.append(Vector((at.x, at.y, z)))
            tone.append(u)
        if i:
            for j in range(count):
                o = (i - 1) * count
                faces.append((o + j, o + (j + 1) % count, o + count + (j + 1) % count, o + count + j)[::-1])
    return Bits().put(toned(pts, faces, tone), True)


def dim(bits):
    """Raw flesh does not glow: the shader lights a high tone."""
    bits.rgb = [[(min(c[0], 0.42), *c[1:]) for c in face_] for face_ in bits.rgb]


def torn(seen):
    """Ragged flesh around the sockets and the furrows of her own claws."""
    b, rnd = Bits(), random.Random(5)
    for i in range(17):
        w = i / 17 * math.tau
        at, n = rim(seen, w, 1.06)
        out = Vector((math.cos(w), math.sin(w) * 0.8, 0.0))
        long = rnd.uniform(0.07, 0.2) * (1.5 if out.y < 0 else 1.0)
        dim(b.put(horn([at - out * 0.07, at + out * long * 0.4 + n * 0.06, at + out * long + Vector((0, -0.05, 0))], rnd.uniform(0.08, 0.13), 5, 5), True))
    for x, high, low in ((0.42, 1.62, 1.05), (0.72, 1.6, 0.98), (1.0, 1.66, 1.12), (0.5, 2.36, 2.72), (0.86, 2.4, 2.85)):
        path = []
        for k in range(6):
            at, n = seen.hit((x + 0.1 * k / 5, high + (low - high) * k / 5, 0), (0, 0, 1))
            path.append(Vector(at) + Vector(n) * 0.015)
        dim(b.put(tube(path, lambda u: 0.05 * (1 - u) ** 0.6 + 0.008, 4), True))
    return b


def tears(seen):
    """Ichor that runs from the sockets. The tone is 1 in the middle of a stream and 0 at its edge."""
    b = Bits()
    for x, end, high, low, wide in ((0.36, 0.34, 1.78, 0.9, 0.06), (0.56, 0.5, 1.68, 0.84, 0.1), (0.8, 0.86, 1.68, 1.02, 0.075), (1.02, 1.08, 1.78, 1.2, 0.05)):
        pts, faces, tone, steps = [], [], [], 12
        for k in range(steps):
            u = k / (steps - 1)
            y = high + (low - high) * u
            px = x + (end - x) * u + 0.035 * math.sin(u * 7 + x * 9)
            w = wide * (0.75 + 0.35 * math.sin(u * 9 + x * 5) + 0.5 * float(smooth(0.8, 0.97, u))) * (1 - float(smooth(0.96, 1.0, u)) * 0.7)
            for off, lift in ((-1, 0.0), (0, 0.055), (1, 0.0)):
                at, n = seen.hit((px + off * w, y, 0), (0, 0, 1))
                pts.append(Vector(at) + Vector(n) * (lift + 0.012))
                tone.append(1.0 - abs(off))
            if k:
                o = (k - 1) * 3
                faces += [(o + j, o + j + 1, o + j + 4, o + j + 3) for j in (0, 1)]
        b.put(toned(pts, faces, tone), True)
    return b


def crown():
    b, h = Bits(), Bits()
    n = 11
    for i in range(n):
        w = (i / (n - 1) - 0.5) * 2.9
        o = Vector((math.sin(w) * 1.62, 0, math.cos(w) * 1.72 - 0.05))
        tall = 1.5 - 0.5 * abs(w)
        b.put(plate(Vector((0, 2.95 + 0.1 * abs(w), 0)) + o, o.normalized() + Vector((0, 0.2, 0)), Vector((0, 1, 0)) - o.normalized() * 0.15, tall, 0.72, 0.12, 0.22, 0.95 if i % 2 == 0 else 0.7))
    for i in range(9):
        w = (i / 8 - 0.5) * 2.6
        o = Vector((math.sin(w) * 1.62, 0, math.cos(w) * 1.75))
        b.put(plate(Vector((0, 2.72 + 0.12 * abs(w), 0)) + o, o.normalized(), o.cross(Vector((0, 1, 0))), 0.7, 0.34, 0.08, 0.3, 1.0))
    for x, z, l in ((0, 1.6, 2.2), (0.75, 1.35, 1.7), (1.35, 0.8, 1.35)):
        h.put(horn([(x, 3.3, z), (x * 1.2, 3.3 + 0.55 * l, z + 0.12), (x * 1.3, 3.3 + l, z - 0.35)], 0.2, 6, 5), x > 0)
    return b, h


def gem():
    pts = [Vector((0, 3.62, 1.72)), Vector((0.3, 3.2, 1.86)), Vector((0, 2.72, 1.82)), Vector((-0.3, 3.2, 1.86)), Vector((0, 3.2, 2.08))]
    faces = [(0, 4, 1), (1, 4, 2), (2, 4, 3), (3, 4, 0)]
    return Bits().put(toned(pts, faces, [1.0, 1.0, 1.0, 1.0, 0.6]))


def blade():
    b = Bits()
    outline = [(0, 0.6), (0.55, 0.2), (0.75, -1.2), (0.5, -2.6), (0.0, -4.4), (-0.35, -2.8), (-0.42, -1.2), (-0.3, 0.2)]
    pts = [Vector((0, y, z)) for z, y in outline] + [Vector((0.2, -1.2, 0.15)), Vector((-0.2, -1.2, 0.15))]
    faces = []
    for i in range(8):
        j = (i + 1) % 8
        faces += [(i, j, 8), (j, i, 9)]
    b.put(toned(pts, faces, [0.3, 0.6, 1.0, 1.0, 1.0, 1.0, 0.8, 0.4, 0.55, 0.55]))
    for i in range(4):
        r = 0.62 - 0.09 * i
        for w in range(6):
            a = w / 6 * math.tau
            o = Vector((math.cos(a), 0, math.sin(a)))
            b.put(horn([o * r * 0.5 + Vector((0, 1.6 - 0.5 * i, 0)), o * r + Vector((0, 1.3 - 0.5 * i, 0)), o * r * 1.1 + Vector((0, 0.8 - 0.5 * i, 0))], 0.2, 4, 4))
    return b


def asp_neck():
    """A hair snake: 40 units long as each neck, with the head at 0."""
    b, rows, sides = Bits(), 20, 7
    r = lambda y: 0.62 + 0.45 * float(smooth(0, 34, y))
    for i in range(rows):
        y, z = i * 2.0, (i + 1) * 2.0
        pts = [trunk.ring(j / sides * math.tau, y, r(y) * 0.94) for j in range(sides)] + [trunk.ring(j / sides * math.tau, z, r(z) * 1.06) for j in range(sides)]
        faces = [(j, j + sides, (j + 1) % sides + sides, (j + 1) % sides) for j in range(sides)]
        b.put((pts, faces, [[(0.75, BELLY, 0.0)] * 4 if j in (0, sides - 1) else [(0.42 + 0.22 * ((i + j) % 2), SKIN if (i + j) % 2 else ARMOUR, 0.0)] * 4 for j in range(sides)]))
        b.put(plate((0, y + 1.0, r(y) * 0.95), (0, 0, 1), (0, 1, 0), 3.2, r(y) * 0.95, 0.12, 0.12, 0.8))
    return b


ASP = dict(long=-0.25, wide=1.08, brow=1.15, beak=0.7, eyes=1, gaunt=0.0, scale=0.7)


def build(step):
    heads.TRIS, heads.JAW_TRIS = 330, 170
    band, points = crown()
    skull = Surface(low_copy(face(False, step).mesh('high'), 1500))
    top = [(heads.hide('Asp', ASP, False, 0.035), 'Hide'), (heads.eyes(ASP), 'Eyes'), (heads.teeth_up(ASP), 'Bone')]
    crest = Bits()
    for x, y, z, l in ((0.5, 0.62, -0.2, 1.0), (0.72, 0.4, -0.5, 0.8)):
        crest.put(horn([(x, y, z), (x * 1.3, y + 0.35 * l, z - 0.7 * l), (x * 1.3, y + 0.7 * l, z - 1.4 * l)], 0.2, 5, 4), True)
    top.append((crest, 'Horn'))
    return {
        'Head': [(head_hide(False, step), 'Hide'), (tusks(False), 'Bone'), (mouth_(False), 'Flesh'), (eyeball(), 'Eyes')],
        'Jaw': [(head_hide(True, step), 'Hide'), (tusks(True), 'Bone'), (mouth_(True), 'Flesh')],
        'Crown': [(band, 'Hide'), (points, 'Horn'), (gem(), 'Flesh')],
        'Blade': [(blade(), 'Horn')],
        'Torn': [(torn(skull), 'Flesh')], 'Pits': [(pits(skull), 'Eyes')], 'Tears': [(tears(skull), 'Eyes')],
        'Tail': [(trunk.neck('Serpent', lambda y: 0.34 + 2.0 * float(smooth(0, 33, y))), 'Hide')],
        'Asp': [(asp_neck(), 'Hide')], 'AspSkull': top,
        'AspJaw': [(heads.hide('Asp', ASP, True, 0.035), 'Hide'), (heads.teeth_low(ASP), 'Bone')],
    }


out, *mode = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
step = 0.05
if not mode:
    keep = []
    for title, bits in build(step).items():
        hub = bpy.data.objects.new(title, None)
        bpy.context.collection.objects.link(hub)
        keep.append(hub)
        for part, kind in bits:
            ob = part.mesh(title + kind)
            ob.parent = hub
            keep.append(ob)
    skin, claws = body(0.07), spikes()
    names, ends, _ = rig(skin, BONES, MIDDLE)
    rigged = skeleton(ends, names, PARENTS, MIDDLE)
    figure_ = [rigged, dressed(skin, 'BodyHide', rigged, BONES, MIDDLE), dressed(claws, 'BodyHorn', rigged, BONES, MIDDLE)]
    for path, group in (('body', figure_), ('parts', keep)):
        bpy.ops.object.select_all(action='DESELECT')
        for ob in group:
            ob.select_set(True)
        bpy.ops.export_scene.gltf(filepath=f'{out}/{path}.glb', use_selection=True, export_yup=False, export_materials='NONE', export_texcoords=False, export_vertex_color='ACTIVE', export_active_vertex_color_when_no_material=True, export_animations=False, export_apply=False)
    print('BUILT', [(o.name, len(o.data.polygons)) for o in keep + figure_ if o.type == 'MESH'])
    sys.exit()

table = open(os.path.join(os.path.dirname(__file__), '../../game/hide.gd')).read()
tint = lambda h: tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
LOOK = {k: {n: tint(c) for n, c in re.findall(r'(\w+) = Color\("(\w+)"\)', re.search(k + r' = \{(.*?)\}', table)[1])} for k in ('gorgon', 'serpent', 'asp')}
mix = lambda a, b, u: tuple(x + (y - x) * u for x, y in zip(a, b))


def shown(look, name, c):
    if name == 'Hide':
        base = (look['skin'], look['belly'], look['armour'], look['horn'])[round(c[1] * 3)]
        return mix(mix(look['deep'], base, min(max(c[0] * 1.25, 0), 1)), look['glow'], c[2])
    return {'Bone': mix((0.25, 0.18, 0.1), (0.85, 0.8, 0.68), c[0]), 'Horn': mix(look['deep'], look['horn'], c[0] ** 0.6), 'Flesh': mix((0.12, 0.02, 0.04), look['glow'], c[0]), 'Eyes': look['glow']}[name]


def mat(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Roughness'].default_value = 0.5
    at = nt.nodes.new('ShaderNodeVertexColor')
    at.layer_name = 'Color'
    nt.links.new(at.outputs[0], b.inputs['Base Color'])
    nt.links.new(at.outputs[0], b.inputs['Emission Color'])
    b.inputs['Emission Strength'].default_value = {'Eyes': 3.0, 'Flesh': 0.5}.get(name, 0.0)
    return m


def show(bits, name, look, move=None):
    copy = Bits()
    copy.pts, copy.faces, copy.rgb = bits.pts, bits.faces, [[shown(LOOK[look], name, c) for c in face_] for face_ in bits.rgb]
    ob = copy.mesh('b')
    ob.data.shade_flat()
    ob.data.materials.append(mat(name))
    if move:
        ob.matrix_world = move
    return ob


made = build(step)
at = mathutils.Matrix.Translation
up = at((0, 12.1, 0.45))
for title in ('Head', 'Jaw', 'Crown'):
    turn = up @ at((0, 0.8, 0)) @ mathutils.Matrix.Rotation(0.22, 4, 'X') @ at((0, -0.8, 0)) if title == 'Jaw' else up
    for part, kind in made[title]:
        show(part, kind, 'gorgon', turn)
show(body(0.07), 'Hide', 'gorgon')
show(spikes(), 'Horn', 'gorgon')
for title in ('AspSkull', 'AspJaw'):
    for part, kind in made[title]:
        show(part, kind, 'asp', at((-3.4, 14.5, 1.0)) @ mathutils.Matrix.Scale(0.5, 4))
show(made['Blade'][0][0], 'Horn', 'serpent', at((-7, 12, 0)))
sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.samples = 40; sc.cycles.use_denoising = True
pr = bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type = 'OPTIX'; pr.refresh_devices()
sc.cycles.device = 'GPU'
sc.render.resolution_x, sc.render.resolution_y = 900, 900
sc.view_settings.view_transform = 'AgX'
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.5, 0.55, 0.62, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 0.7
for spot, power, col in (((9, 22, 14), 9000, (1, 0.95, 0.85)), ((-14, 16, -10), 9000, (0.7, 0.85, 1))):
    l = bpy.data.lights.new('l', 'AREA'); l.energy = power; l.color = col; l.size = 5
    o = bpy.data.objects.new('l', l); o.location = spot; bpy.context.collection.objects.link(o)
    o.rotation_euler = (Vector((0, 9, 0)) - Vector(spot)).to_track_quat('-Z', 'Y').to_euler()
cam = bpy.data.cameras.new('c'); cam.lens = 50; co = bpy.data.objects.new('c', cam); bpy.context.collection.objects.link(co); sc.camera = co
for i, (spot, to) in enumerate((((0, 13, 24), (0, 8, 0)), ((3.2, 14.6, 11), (0, 14, 0.8)), ((15, 12, 15), (0, 8, 0)), ((-8, 20, -16), (0, 9, 0)))):
    z = (Vector(spot) - Vector(to)).normalized(); x = Vector((0, 1, 0)).cross(z).normalized(); y = z.cross(x)
    co.matrix_world = mathutils.Matrix(((x[0], y[0], z[0], spot[0]), (x[1], y[1], z[1], spot[1]), (x[2], y[2], z[2], spot[2]), (0, 0, 0, 1)))
    sc.render.filepath = f'{out}/look_{i}.png'
    bpy.ops.render.render(write_still=True)
print('BUILT look')
