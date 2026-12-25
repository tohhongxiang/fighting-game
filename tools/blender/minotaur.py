"""Builds the Minotaur: blender -b --factory-startup -P minotaur.py -- <out folder> [look [face|axe]]"""
import math, os, random, re, sys
import bpy, numpy as np
from mathutils import Matrix
sys.path.insert(0, os.path.dirname(__file__))
from sculpt import *
from rigging import *

SHOULDER, ELBOW, WRIST = (5.0, 12.0, 0.9), (7.9, 8.5, -0.2), (7.7, 4.6, 2.4)
HIP, KNEE, HOCK, HOOF = (2.5, 7.1, -1.5), (3.9, 5.1, 1.7), (3.6, 3.1, -2.4), (3.7, 0.9, -0.7)
NAPE, PITCH = Vector((0, 11.8, 4.0)), math.radians(26)
HEAD = Matrix.Translation(NAPE) @ Matrix.Rotation(PITCH, 4, 'X') @ Matrix.Scale(1.24, 4)
on_head = lambda p: tuple(HEAD @ Vector(p))
JAW = (0, -0.65, 0.5)
DOWN = (Vector(WRIST) - Vector(ELBOW)).normalized()
OUT = Vector((1, 0, 0))
HAFT = DOWN.cross(OUT).normalized()
GRIP = Vector(WRIST) + DOWN * 1.35
BONES = {
    'hips': ((0, 6.6, -2.2), (0, 8.2, -1.2), 3.0), 'spine': ((0, 8.2, -1.2), (0, 10.2, 0.0), 3.0), 'chest': ((0, 10.2, 0.0), (0, 13.0, 1.4), 4.4), 'neck': ((0, 12.6, 2.2), tuple(NAPE), 2.0),
    'head': (on_head((0, 0, 0.3)), on_head((0, -0.3, 4.2)), 1.5), 'jaw': (on_head(JAW), on_head((0, -1.3, 3.4)), 0.5),
    'horn': (on_head((1.5, 1.2, 0.0)), on_head((5.0, 3.0, 1.2)), 0.6), 'ear': (on_head((1.5, 0.7, -0.4)), on_head((3.2, 0.5, -0.9)), 0.4),
    'upper': (SHOULDER, ELBOW, 1.6), 'cap': (SHOULDER, (5.2, 13.0, 0.9), 0.001), 'fore': (ELBOW, WRIST, 1.4), 'hand': (WRIST, tuple(GRIP), 0.9),
    'thigh': (HIP, KNEE, 1.6), 'shin': (KNEE, HOCK, 1.0), 'shank': (HOCK, HOOF, 0.7), 'hoof': (HOOF, (3.7, 0.2, 0.7), 0.7),
    'front': ((0, 7.0, 0.6), (0, 3.6, 1.2), 0.6), 'rear': ((0, 6.6, -3.6), (0, 3.6, -4.4), 0.6),
    'taila': ((0, 7.2, -3.6), (0, 5.8, -5.4), 0.4), 'tailb': ((0, 5.8, -5.4), (0, 3.6, -6.0), 0.35), 'tailc': ((0, 3.6, -6.0), (0, 1.8, -5.8), 0.3),
}
FINGERS = [-0.98, -0.33, 0.33, 0.98]
CHAIN = [OUT * 0.72 + DOWN * 0.1, OUT * 0.6 + DOWN * 0.98, OUT * -0.42 + DOWN * 1.04, OUT * -0.82 + DOWN * 0.3]
THUMB = [OUT * 0.3 - DOWN * 0.5 + HAFT * 0.95, OUT * -0.6 - DOWN * 0.35 + HAFT * 0.95, OUT * -1.05 + DOWN * 0.35 + HAFT * 0.4]
DIGITS = {f'digit{f}{i}': (tuple(GRIP + HAFT * o + CHAIN[i]), tuple(GRIP + HAFT * o + CHAIN[i + 1]), 0.001) for f, o in enumerate(FINGERS) for i in range(3)}
DIGITS.update({f'digit4{i}': (tuple(GRIP + THUMB[i]), tuple(GRIP + THUMB[i + 1]), 0.001) for i in range(2)})
BONES.update(DIGITS)
PARENTS = {'spine': 'hips', 'chest': 'spine', 'neck': 'chest', 'head': 'neck', 'jaw': 'head', 'horn': 'head', 'ear': 'head', 'upper': 'chest', 'cap': 'chest', 'fore': 'upper', 'hand': 'fore', 'thigh': 'hips', 'shin': 'thigh', 'shank': 'shin', 'hoof': 'shank', 'front': 'hips', 'rear': 'hips', 'taila': 'hips', 'tailb': 'taila', 'tailc': 'tailb'}
PARENTS.update({title: 'hand' for title in DIGITS})
MIDDLE = ('hips', 'spine', 'chest', 'neck', 'head', 'jaw', 'front', 'rear', 'taila', 'tailb', 'tailc')
FUR, BRONZE = ARMOUR, BELLY
rnd = random.Random(4)


class Kit(Bits):
    """Loose geometry that also knows the one bone that holds it."""
    def __init__(self):
        super().__init__()
        self.held = []

    def fill(self, bone, side):
        self.held += [bone and (bone if bone in MIDDLE else f'{bone}_{"r" if side > 0 else "l"}')] * (len(self.pts) - len(self.held))

    def on(self, bone, part, mirror=False, sides=None):
        for side in sides or ((1, -1) if mirror else (1,)):
            pts, faces, rgb = part
            base = len(self.pts)
            self.pts += [Vector((p[0] * side, p[1], p[2])) for p in map(Vector, pts)]
            self.faces += [tuple(base + i for i in (f if side > 0 else f[::-1])) for f in faces]
            self.rgb += [c if side > 0 else c[::-1] for c in rgb]
            self.owner += [self.count] * len(pts)
            self.count += 1
            self.fill(bone, side)
        return self

    def take(self, bits, bone, move=None):
        base = len(self.pts)
        self.pts += [move @ p if move else p for p in bits.pts]
        self.faces += [tuple(base + i for i in f) for f in bits.faces]
        self.rgb += bits.rgb
        self.owner += [o + self.count if o >= 0 else -1 for o in bits.owner]
        self.count += bits.count
        self.fill(bone, 1)
        return self


def tinted(part, kind, low=0.35, high=0.95, glow=0.0):
    pts, faces, tone = part
    return pts, faces, [[(low + (high - low) * c[0], kind, glow) for c in face] for face in tone]


def lathe(a, b, rings, sides=10, kind=BRONZE, shade=0.7, squash=1.0, face=None):
    """Rings (place 0 to 1, radius) around the axis from a to b."""
    a, b = Vector(a), Vector(b)
    way = (b - a).normalized()
    x = (Vector(face) - way * Vector(face).dot(way)).normalized() if face else way.orthogonal().normalized()
    y = way.cross(x)
    pts, faces, rgb = [], [], []
    for i, (u, r) in enumerate(rings):
        for k in range(sides):
            w = k / sides * math.tau
            pts.append(a.lerp(b, u) + x * math.cos(w) * r + y * math.sin(w) * r * squash)
        if i:
            for k in range(sides):
                j, q = (k + 1) % sides, (i - 1) * sides
                faces.append((q + k, q + j, q + sides + j, q + sides + k))
                rgb.append([(shade * rnd.uniform(0.82, 1.12) * (1.15 if i % 2 else 0.8), kind, 0.0)] * 4)
    return pts, faces, rgb


def lame(centre, radii, turn, u0, u1, w0, w1, kind=BRONZE, shade=0.75, thick=0.16, n=7):
    """A curved plate cut from an egg: u runs from the pole down, w around it."""
    c, m = Vector(centre), turn
    shell = lambda u, w, out: c + m @ Vector((math.sin(u) * math.cos(w) * (radii[0] + out), math.cos(u) * (radii[1] + out), math.sin(u) * math.sin(w) * (radii[2] + out)))
    pts, faces, rgb = [], [], []
    rows = ((u0, 0.0), ((u0 + u1) / 2, 0.1), (u1, 0.34), (u1 + 0.02, 0.34 - thick * 1.6), (u0, -thick))
    for u, out in rows:
        pts += [shell(u, w0 + (w1 - w0) * k / n, out) for k in range(n + 1)]
    for i in range(4):
        for k in range(n):
            q = i * (n + 1) + k
            faces.append((q, q + n + 1, q + n + 2, q + 1))
            rgb.append([(shade * (0.92, 1.12, 1.25, 0.4)[i] * rnd.uniform(0.88, 1.1), kind, 0.0)] * 4)
    return pts, faces, rgb


def right_way(part, core):
    """Turns each face away from the core."""
    pts, faces, rgb = part
    core = Vector(core)
    out = []
    for f in faces:
        p = [Vector(pts[i]) for i in f]
        n = (p[1] - p[0]).cross(p[2] - p[0])
        out.append(f if n.dot(sum(p, Vector()) / len(p) - core) > 0 else f[::-1])
    return pts, out, rgb


def torso(step):
    f = Field((-11.2, -0.4, -7.2), (11.2, 16.8, 7.6), step)
    f.add(f.ball((0, 7.0, -1.7), (3.1, 2.0, 2.2)))
    f.add(f.ball((0, 8.8, -0.7), (2.9, 2.6, 2.3)), 1.0)
    f.add(f.ball((0, 11.4, 0.9), (4.2, 3.0, 2.8)), 1.2)
    f.add(f.ball((1.75, 10.7, 2.9), (2.0, 1.5, 1.25)), 0.4)
    f.cut(f.cone((0, 11.9, 4.2), (0, 9.4, 4.0), 0.25, 0.2), 0.3)
    for y in (9.2, 8.3, 7.5):
        f.add(f.ball((0.8, y, 1.45 - 0.12 * (9.2 - y)), (0.85, 0.5, 0.55)), 0.15)
    f.add(f.ball((0, 13.7, -0.2), (3.3, 2.0, 2.7)), 1.0)
    f.add(f.cone((0, 13.4, 1.4), (4.2, 12.9, 0.6), 1.9, 1.5), 0.7)
    f.add(f.cone((3.4, 11.4, -1.0), (2.2, 8.4, -1.4), 1.5, 1.0), 0.6)
    f.add(f.cone((0, 12.6, 1.8), tuple(NAPE + Vector((0, 0.1, 0.3))), 2.5, 1.75), 0.8)
    f.add(f.ball((5.4, 12.1, 0.8), (2.1, 2.2, 2.1)), 0.45)
    f.add(f.cone(SHOULDER, ELBOW, 1.7, 1.15), 0.35)
    f.add(f.ball((7.0, 10.1, 1.0), (1.2, 1.6, 1.2)), 0.3)
    f.add(f.ball((6.9, 10.3, -1.0), (1.1, 1.7, 1.1)), 0.3)
    f.add(f.ball(ELBOW, 1.12), 0.25)
    f.add(f.cone((8.0, 7.9, 0.3), (7.75, 5.4, 1.9), 1.62, 1.0), 0.35)
    f.add(f.cone((7.75, 5.4, 1.9), WRIST, 1.0, 0.92), 0.2)
    g = GRIP
    f.add(f.ball(tuple(g + OUT * 0.55 - DOWN * 0.3), (0.72, 1.0, 1.05)), 0.25)
    f.add(f.cone(WRIST, tuple(g + OUT * 0.4 - DOWN * 0.4), 0.85, 0.8), 0.25)
    for o in FINGERS:
        f.add(f.ball(tuple(g + HAFT * o + CHAIN[0] - DOWN * 0.1), 0.4), 0.2)
    f.add(f.ball(tuple(g + THUMB[0]), 0.52), 0.25)
    f.add(f.cone(HIP, KNEE, 2.05, 1.3), 0.6)
    f.add(f.ball((3.1, 6.6, 0.2), (1.7, 1.9, 1.5)), 0.5)
    f.add(f.ball((3.2, 6.2, -1.7), (1.5, 1.7, 1.2)), 0.5)
    f.add(f.ball(tuple(Vector(KNEE) + Vector((0, 0, 0.1))), 1.2), 0.25)
    f.add(f.cone(KNEE, HOCK, 1.15, 0.66), 0.3)
    f.add(f.ball((3.8, 4.5, -0.3), (0.95, 1.1, 1.0)), 0.35)
    f.add(f.ball((3.6, 3.2, -2.6), 0.78), 0.2)
    f.add(f.cone(HOCK, HOOF, 0.66, 0.6), 0.2)
    return f


def head_field(step):
    f = Field((-2.5, -2.4, -1.6), (2.5, 2.4, 5.4), step)
    f.add(f.ball((0, 0.15, 0.5), (1.55, 1.35, 1.7)))
    f.add(f.cone((0, 0.2, 1.2), (0, -0.4, 3.7), 1.25, 0.95, (1.08, 0.85, 1)), 0.4)
    f.add(f.ball((0, -0.45, 4.0), (1.38, 0.86, 0.8)), 0.3)
    f.add(f.ball((0.72, -0.2, 4.35), (0.52, 0.5, 0.5)), 0.15)
    f.add(f.cone((0, 0.95, 0.9), (0, 0.15, 3.7), 0.42, 0.3), 0.3)
    f.add(f.cone((0.3, 0.72, 2.45), (1.7, 1.3, 0.8), 0.3, 0.52, (1, 0.8, 1)), 0.12)
    f.add(f.cone((1.35, -0.1, 1.9), (1.45, 0.1, 0.2), 0.32, 0.45), 0.3)
    f.add(f.cone((1.2, -0.5, 0.2), (0.85, -0.75, 2.6), 0.6, 0.4), 0.35)
    f.add(f.ball((1.35, 1.15, 0.0), 0.72), 0.3)
    f.cut(f.ball((1.3, 0.52, 1.72), (0.42, 0.3, 0.52)), 0.12)
    f.cut(f.ball((0.74, -0.3, 4.85), (0.36, 0.27, 0.34)), 0.08)
    f.cut(f.cone((1.05, -0.25, 4.6), (1.4, -0.05, 4.15), 0.15, 0.08), 0.08)
    f.cut(f.cone((1.2, 0.05, 2.6), (0.75, -0.2, 3.7), 0.22, 0.14), 0.2)
    x, y, z = f.p(True)
    f.cut(np.maximum(y - (-0.95 + 0.12 * smooth(3.0, 4.5, z)), -(z - 0.7)), 0.06)
    return f


def jaw_field(step):
    f = Field((-1.8, -2.6, -0.4), (1.8, 0.2, 5.0), step)
    f.add(f.cone((1.05, -0.85, 0.4), (0.4, -1.35, 3.5), 0.42, 0.36))
    f.add(f.ball((0, -1.35, 3.75), (0.72, 0.42, 0.62)), 0.3)
    f.add(f.cone((0, -1.2, 0.9), (0, -1.45, 3.4), 0.62, 0.4, (1.1, 0.6, 1)), 0.3)
    f.cut(f.cone((0, -0.62, 0.8), (0, -0.98, 3.7), 0.6, 0.42, (1.05, 0.7, 1)), 0.1)
    return f


HORN_LINE = [(1.35, 1.2, 0.0), (3.0, 1.6, -0.35), (4.7, 1.8, 0.0), (5.9, 2.6, 1.1), (6.1, 3.9, 2.3), (5.6, 5.0, 3.1)]
EYE = ((1.16, 0.5, 1.78), 0.27)


def head_bits(step):
    ob = low_copy(head_field(step).mesh('head'), 900)
    seen, b = Surface(ob), Bits()

    def colour(c, n):
        socket = (c - Vector((math.copysign(EYE[0][0], c.x), *EYE[0][1:]))).length - EYE[1]
        nose = float(smooth(3.7, 4.2, c.z))
        shade = 0.5 + 0.28 * n.y + 0.12 * math.sin(c.x * 4 + c.z * 3)
        if n.y < -0.5 and c.z > 0.8 and c.y < -0.7:
            return (0.06, SKIN, 0.01)
        if (c - Vector((math.copysign(0.74, c.x), -0.3, 4.72))).length < 0.4:
            return (0.0, SKIN, 0.01)
        return (max(shade * float(smooth(0.0, 0.35, socket)) * (1 - 0.35 * nose), 0.03), SKIN, 0.0)

    b.skin(ob, colour)
    clear = lambda q: (q - Vector((math.copysign(EYE[0][0], q.x), *EYE[0][1:]))).length > 0.62
    shingles(b, seen, (0, 0.1, 1.9), (0, 0.4, -1.2), 6, (-1.0, 1.0, 3), 1.5, keep=lambda q: clear(q) and q.y > 0.1, lift=0.3, ridge=0.16, shade=0.55, grow=1.5)
    for w in (1, -1):
        shingles(b, seen, (0, -0.2, 1.2), (0, 0.0, -0.9), 3, tuple(sorted((1.3 * w, 2.1 * w))) + (2,), 1.5, keep=clear, lift=0.3, shade=0.42, grow=1.2)
        for x, y, z, l in ((0.45, 1.05, 2.35, 1.0), (0.85, 1.28, 1.95, 1.2), (1.3, 1.42, 1.45, 1.4), (1.7, 1.4, 0.9, 1.3)):
            b.put(plate((x * w, y, z), (0.35 * w, 0.8, 0.45), (0.5 * w, 0.25, -1), l, 0.75, 0.16, 0.3, 0.8))
    return b


def jaw_bits(step):
    ob = low_copy(jaw_field(step).mesh('jaw'), 380)
    b = Bits().skin(ob, lambda c, n: (0.1, SKIN, 0.01) if n.y > 0.4 and abs(c.x) < 0.62 else (0.42 + 0.25 * n.y + 0.1 * math.sin(c.z * 5), SKIN, 0.0))
    for i in range(5):
        z = 3.5 - 0.55 * i
        l = 1.5 - 0.16 * i
        b.put(plate((0.24 * (i % 2 * 2 - 1), -1.62, z), (0, -1, 0.15), (0, -0.75, -0.6), l, 0.6, 0.2, 0.2, 0.4))
        b.put(plate((0.62 + 0.1 * i, -1.35, z - 0.3), (0.8, -0.6, 0), (0.2, -0.7, -0.7), l * 0.8, 0.5, 0.2, 0.2, 0.42), True)
    return b


def fingers(kit, bone):
    """Loose phalanges, one for each finger bone, so that a hand opens and wraps around a thing."""
    for title, (a, b, _) in DIGITS.items():
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized()
        last = title[-1] == ('1' if title[5] == '4' else '2')
        thick = (0.47, 0.42)[int(title[-1])] if title[5] == '4' else (0.41, 0.38, 0.33)[int(title[-1])]
        wide = (0.7, 1.08, 0.96, 0.72)
        kit.on(title, tinted(tube([a - d * 0.16, a + d * 0.08, b - d * 0.14, b + d * 0.06], lambda u: thick * wide[round(u * 3)], 7), SKIN, 0.42, 0.66), True)
        if last:
            bone.on(title, horn([b - d * 0.15, b + d * 0.3, b + d * 0.62 + (Vector(GRIP) - b) * 0.12], 0.24, 4, 5), True)


def mane(kit, seen):
    """A torn ridge of dark locks from the brow over the hump, and a ruff around the neck."""
    line = curve([(0, 13.9, 4.0), (0, 14.9, 2.2), (0, 15.7, 0.2), (0, 15.2, -1.9), (0, 13.2, -3.0), (0, 10.8, -2.9), (0, 8.8, -3.0)], 17)
    for i, p in enumerate(line[:-1]):
        way = (line[i + 1] - p).normalized()
        n = Vector((0, 1, 0)).lerp(Vector((0, 0.2, -1)), i / 16)
        big = 1.0 - 0.45 * i / 16
        for row, (x, l, up) in enumerate(((0.0, 3.2, 0.62), (0.75, 2.7, 0.45), (1.55, 2.4, 0.3), (2.3, 2.0, 0.2))):
            for side in ((1,) if row == 0 else (1, -1)):
                at, normal = seen.hit((0, 11.6, -0.2 if p.z < 1 else p.z), Vector((x * side * big * 0.55, p.y - 11.6, p.z - (-0.2 if p.z < 1 else p.z))))
                if at is None:
                    continue
                along = (way + Vector((0.28 * x * side + rnd.uniform(-0.16, 0.16), 0, 0))).normalized()
                kit.on(None, plate(at - normal * 0.12, normal, along, l * big * rnd.uniform(0.8, 1.25), 0.95 * big, up * rnd.uniform(0.7, 1.2), 0.2, rnd.uniform(0.38, 0.72), FUR, 0.8))
    axis = (NAPE - Vector((0, 12.6, 1.8))).normalized()
    top = Vector((0, 1, -0.3))
    top = (top - axis * top.dot(axis)).normalized()
    side_ = top.cross(axis)
    for ring in range(3):
        c = Vector((0, 12.6, 1.8)) + axis * (0.7 + 0.9 * ring)
        for k in range(13):
            w = (k + 0.5 * (ring % 2)) / 13 * math.tau
            out = top * math.cos(w) + side_ * math.sin(w)
            at, normal = seen.hit(c, out)
            if at is None:
                continue
            l = (2.0 + 1.3 * max(-math.cos(w), 0)) * rnd.uniform(0.85, 1.2)
            back = -axis + Vector((0, -0.8 * max(-math.cos(w), 0) - 0.2, 0)) + out * 0.1
            kit.on(None, plate(at - normal * 0.1, normal, back, l, 1.0, 0.28, 0.2, rnd.uniform(0.4, 0.7), FUR, 0.5))


def bronze(kit, seen):
    way = Vector(WRIST) - Vector(ELBOW)
    a, b = Vector(ELBOW) + way * 0.28, Vector(ELBOW) + way * 0.98
    kit.on('fore', right_way(lathe(a, b, [(0, 1.3), (0.0, 1.88), (0.1, 1.95), (0.13, 1.74), (0.5, 1.5), (0.53, 1.62), (0.6, 1.6), (0.63, 1.42), (0.88, 1.2), (0.91, 1.38), (1.0, 1.34), (1.0, 0.8)], 10, shade=0.66), (a + b) / 2), True)
    for i in range(3):
        spot = a.lerp(b, 0.25 + 0.27 * i)
        kit.on('fore', tinted(horn([spot + OUT * 1.2, spot + OUT * 2.2 + Vector((0, 0.25, -0.3)), spot + OUT * 2.7 + Vector((0, 0.8, -0.7))], 0.34, 5, 5), HORN, 0.35, 1.0), True)
    arm = Vector(ELBOW) - Vector(SHOULDER)
    a, b = Vector(SHOULDER) + arm * 0.62, Vector(SHOULDER) + arm * 0.78
    kit.on('upper', right_way(lathe(a, b, [(0, 1.1), (0, 1.78), (0.3, 1.86), (0.7, 1.82), (1, 1.7), (1, 1.0)], 10, shade=0.7), (a + b) / 2), True)
    c = (5.4, 12.2, 0.8)
    tilt = Matrix.Rotation(-0.75, 3, 'Z')
    for i, (u0, u1, grow) in enumerate(((0.0, 0.85, 0.75), (0.75, 1.35, 0.6), (1.25, 1.8, 0.45))):
        r = (2.15 + grow, 2.2 + grow, 2.15 + grow)
        kit.on('cap', right_way(lame(c, r, tilt, max(u0, 0.02), u1, -2.3, 2.3, shade=0.72 - 0.05 * i, n=11), c), sides=(-1,))
    for w in (-1.5, -0.75, 0.0, 0.75, 1.5):
        d = tilt @ Vector((math.sin(0.62) * math.cos(w), math.cos(0.62), math.sin(0.62) * math.sin(w)))
        p = Vector(c) + d * 2.85
        kit.on('cap', tinted(horn([p, p + d * 0.9, p + d * 1.7 + Vector((0, 0.5, 0))], 0.42, 5, 5), HORN, 0.3, 1.0), sides=(-1,))
    strap = [seen.hit((0, 11.2, 0.6), v)[0] for v in ((-1.0, 0.75, 0.55), (-0.55, 0.45, 1), (0.0, 0.1, 1), (0.55, -0.35, 1), (1.0, -0.8, 0.5))]
    path = curve([p + (p - Vector((0, 11.2, 0.6))).normalized() * 0.12 for p in strap if p], 11)
    for p, q in zip(path, path[1:]):
        n = (p - Vector((0, 11.2, 0.6))).normalized()
        s = (q - p).cross(n).normalized() * 0.5
        o = n * 0.16
        pts = [p - s, p + s, q + s, q - s, p - s + o, p + s + o, q + s + o, q - s + o]
        kit.on(None, (pts, [(4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (1, 2, 6, 5), (3, 0, 4, 7)], [[(0.34, HORN, 0.0)] * 4] + [[(0.15, HORN, 0.0)] * 4] * 4))
    kit.on('hips', right_way(lathe((0, 6.55, -1.5), (0, 7.75, -1.3), [(0, 2.6), (0, 3.36), (0.15, 3.46), (0.25, 3.3), (0.75, 3.24), (0.85, 3.4), (1, 3.3), (1, 2.5)], 14, shade=0.62, squash=0.82, face=(1, 0, 0)), (0, 7.1, -1.4)))
    kit.on('hips', right_way(lathe((0, 7.05, 0.9), (0, 6.95, 1.75), [(0, 1.25), (0.7, 1.3), (0.8, 1.05), (1.0, 1.0), (1.0, 0.72), (0.86, 0.68), (0.86, 0.02)], 8, shade=0.8), (0, 7.0, 0.6)))
    for i, (r, gap) in enumerate(((0.55, 0.7), (0.32, 2.6))):
        for k in range(8):
            w = k / 8 * math.tau
            if abs((w - gap + math.pi) % math.tau - math.pi) < 0.5:
                continue
            p = Vector((math.cos(w) * r, 7.0 + math.sin(w) * r, 1.66))
            kit.on('hips', plate(p, (0, 0, 1), (-math.sin(w), math.cos(w), 0), 0.42, 0.16, 0.05, 0.1, 0.9, BRONZE, 0.9))
    for w in (0.9, 1.5, 2.2, -0.9, -1.5, -2.2, math.pi):
        at = Vector((math.sin(w) * 3.35, 6.5, -1.5 + math.cos(w) * 2.75))
        kit.on('hips', plate(at, (math.sin(w), 0.1, math.cos(w)), (0, -1, 0), 2.1, 1.5, 0.06, 0.12, 0.55, BRONZE))


def fur(kit, seen):
    left = lambda q, s: Vector((q[0] * s, *q[1:]))
    for s in (1, -1):
        b = Bits()
        shingles(b, seen, left((3.6, 13.2, 0.4), s), left(ELBOW, s), 4, (-1.2, 1.2, 3), 2.3, up=(0.3 * s, 1, -0.3), lift=0.22, shade=0.5, seed=3)
        shingles(b, seen, left(HIP, s), left(KNEE, s), 4, (-1.7, 1.7, 3), 2.5, up=(s, 0.3, 0), lift=0.22, shade=0.5, grow=0.75, seed=5)
        shingles(b, seen, left(KNEE, s), left(HOCK, s), 4, (-2.0, 2.0, 4), 1.7, up=(s, 0.4, 0.4), lift=0.24, shade=0.48, grow=0.7, seed=6)
        shingles(b, seen, left(HOCK, s), left(HOOF, s), 3, (-3.1, 3.1, 5), 1.2, up=(0, 0, -1), lift=0.26, shade=0.46, grow=1.35, seed=7)
        kit.take(b, None)
    b = Bits()
    shingles(b, seen, (0, 12.6, -0.6), (0, 7.6, -1.6), 6, (-1.35, 1.35, 5), 2.5, up=(0, 0.1, -1), lift=0.18, ridge=0.16, shade=0.5, seed=8)
    kit.take(b, None)
    for i in range(9):
        w = i / 9 * math.tau
        o = Vector((math.cos(w), 0, math.sin(w)))
        kit.on('shank', plate(Vector(HOOF) + o * 0.62 + Vector((0, 0.35, 0)), o, (0.1 * o.x, -1, 0.1 * o.z), 1.5, 0.7, 0.3, 0.2, rnd.uniform(0.4, 0.62)), True)


def hooves(kit):
    x, y, z = HOOF
    for inner in (1, -1):
        c = Vector((x + 0.5 * inner, 0, z + 0.55))
        pts, faces, tone = [], [], []
        for i, (h, wide, back, front) in enumerate(((1.3, 0.52, -0.55, 0.45), (0.5, 0.62, -0.72, 0.95), (0.0, 0.68, -0.8, 1.25))):
            for px, pz in ((-1, -0.7), (-1, 0.35), (-0.55, 1), (0.55, 1), (1, 0.35), (1, -0.7), (0, -1)):
                pts.append(c + Vector((px * wide * (0.82 if px * inner < 0 else 1.0), h, (front if pz > 0 else -back) * pz)))
                tone.append(0.25 + 0.3 * i)
            if i:
                q = (i - 1) * 7
                faces += [(q + k, q + 7 + k, q + 7 + (k + 1) % 7, q + (k + 1) % 7) for k in range(7)]
        faces.append(tuple(range(14, 21)))
        part = right_way((pts, faces, [[(tone[f[0]],) * 3] * len(f) for f in faces]), c + Vector((0, 0.6, 0)))
        kit.on('hoof', part, True)


def horns(kit, loose):
    path = HORN_LINE
    part = horn([HEAD @ Vector(p) for p in path], 1.12, 14, 8, 0.07)
    kit.on('horn', part, True)
    loose.put(horn([Vector(p) - Vector(path[2]) for p in path], 1.12, 14, 8, 0.07))
    kit.on('head', horn([HEAD @ Vector(p) for p in ((1.3, 1.15, 0.05), (2.1, 1.4, -0.15), (2.45, 1.62, -0.2))], 1.0, 5, 7), True)


def bands(kit, loose):
    path = curve(HORN_LINE, 14)
    for i, r in ((2, 0.94), (5, 0.78)):
        a, b = path[i], path[i].lerp(path[i + 1], 0.85)
        rings = [(0, r * 0.8), (0, r * 1.12), (0.25, r * 1.22), (0.75, r * 1.2), (1, r * 1.05), (1, r * 0.7)]
        kit.on('horn', right_way(lathe(HEAD @ a, HEAD @ b, rings, 9, shade=0.78), HEAD @ ((a + b) / 2)), True)
        loose.put(right_way(lathe(a - Vector(HORN_LINE[2]), b - Vector(HORN_LINE[2]), rings, 9, shade=0.78), (a + b) / 2 - Vector(HORN_LINE[2])))
    ear = [(1.5, 0.75, -0.35), (2.5, 0.85, -0.75), (3.5, 0.35, -1.0)]
    a, m, t = [HEAD @ Vector(p) for p in ear]
    n = (HEAD.to_3x3() @ Vector((0.1, 0.35, 1))).normalized()
    w = (t - a).cross(n).normalized()
    pts = [a - w * 0.25, a + w * 0.25, m + w * 0.62, t, m - w * 0.55, m - n * 0.35]
    kit.on('ear', (pts, [(0, 1, 2, 4), (4, 2, 3), (1, 0, 5), (2, 1, 5), (3, 2, 5), (4, 3, 5), (0, 4, 5)], [[(0.16, SKIN, 0.25)] * 4, [(0.2, SKIN, 0.1)] * 3] + [[(0.55, FUR, 0.0)] * 3] * 5), True)
    for k in range(3):
        kit.on('ear', plate(a.lerp(t, 0.35 + 0.25 * k) - w * 0.3, -w + n * 0.3, t - a, 1.0, 0.4, 0.2, 0.1, 0.5), True)


def tail(kit):
    path = curve([(0, 7.4, -3.2), (0, 6.6, -4.6), (0, 5.6, -5.5), (0, 3.6, -6.0), (0, 1.9, -5.8)], 11)
    kit.on(None, tinted(tube(path, lambda u: 0.42 - 0.18 * u, 6), SKIN, 0.4, 0.5))
    for k in range(12):
        w = k * 2.4
        o = Vector((math.cos(w), 0.2, math.sin(w)))
        kit.on('tailc', plate(path[-1] + Vector((0, 0.9 - 0.12 * k, 0)) + o * 0.15, o, (o.x * 0.3, -1, o.z * 0.3), 1.9, 0.6, 0.25, 0.2, rnd.uniform(0.4, 0.7)))


def cloth():
    b = Kit()
    for bone, z, away, top, drop, wide in (('front', 0.85, 1, 6.9, 4.4, 1.35), ('rear', -3.95, -1, 6.6, 3.9, 1.7)):
        n, m = 7, 6
        for layer in (1, -1):
            pts, tone = [], []
            for i in range(m + 1):
                u = i / m
                for k in range(n + 1):
                    v = k / n * 2 - 1
                    tear = (0.55 * abs(math.sin(k * 2.3 + z)) + 0.5 * (k % 2)) * u ** 3
                    y = top - (drop - tear) * u
                    fold = 0.16 * math.sin(k * 2.0 + u * 2.5) * (0.3 + u)
                    pts.append(Vector((v * wide * (1 + 0.12 * u), y, z + away * (0.5 * u + fold) + layer * 0.03 * away)))
                    tone.append(0.42 - 0.3 * u + 0.07 * (k % 2))
            faces = [(i * (n + 1) + k, i * (n + 1) + k + 1, (i + 1) * (n + 1) + k + 1, (i + 1) * (n + 1) + k) for i in range(m) for k in range(n)]
            if layer * away > 0:
                faces = [f[::-1] for f in faces]
            b.on(bone, (pts, faces, [[(tone[i],) * 3 for i in f] for f in faces]))
    return b


def teeth():
    b = Kit()
    for i in range(5):
        x = 0.14 + 0.2 * i
        b.on('jaw', horn([HEAD @ Vector((x, -1.05, 4.05 - 0.12 * i)), HEAD @ Vector((x * 1.02, -0.78, 4.1 - 0.12 * i))], 0.11, 3, 4), True)
    b.on('jaw', horn([HEAD @ Vector((0.78, -1.05, 3.2)), HEAD @ Vector((1.0, -0.5, 3.45)), HEAD @ Vector((1.02, 0.0, 3.45))], 0.2, 5, 5), True)
    return b


def eyes():
    b = Kit()
    c, r = Vector(EYE[0]), EYE[1]
    out = Vector((0.62, 0.05, 0.78)).normalized()
    a = Vector((0, 1, 0)).cross(out).normalized()
    up = out.cross(a)
    pts, faces, tone = [], [], []
    for i in range(8):
        t = i / 7 * math.pi * 0.55
        for j in range(14):
            w = j / 14 * math.tau
            q = out * math.cos(t) + (a * math.cos(w) + up * math.sin(w)) * math.sin(t)
            pts.append(HEAD @ (c + q * r))
            tone.append(abs(math.cos(w)) * math.sin(t))
        if i:
            o = (i - 1) * 14
            faces += [(o + j, o + (j + 1) % 14, o + 14 + (j + 1) % 14, o + 14 + j)[::-1] for j in range(14)]
    return b.on('head', toned(pts, faces, tone), True)


def mouth():
    b = Kit()
    for bone, y0, y1, flip in (('head', -0.86, -0.6, False), ('jaw', -0.98, -1.2, True)):
        pts, faces, tone = [], [], []
        for i in range(6):
            u = i / 5
            z = 4.1 - 3.6 * u
            for j in range(5):
                v = j / 4 * 2 - 1
                pts.append(HEAD @ Vector((v * (0.55 + 0.4 * u), y0 + (y1 - y0) * (1 - v * v), z)))
                tone.append(float(smooth(0.3, 1.0, u)))
        for i in range(5):
            for j in range(4):
                q = (i * 5 + j, i * 5 + j + 1, i * 5 + j + 6, i * 5 + j + 5)
                faces.append(q if flip else q[::-1])
        b.on(bone, toned(pts, faces, tone))
    return b


def body(step):
    ob = low_copy(torso(step).mesh('high'), 5200)
    seen, kit = Surface(ob), Kit()
    shade = lambda c, n: (0.46 + 0.26 * n.y + 0.12 * n.z + 0.07 * math.sin(c.x * 2.3 + c.y * 1.9 + c.z * 2.7), SKIN, 0.0)
    kit.skin(ob, shade)
    kit.fill(None, 1)
    kit.take(head_bits(step * 0.6), 'head', HEAD)
    kit.take(jaw_bits(step * 0.6), 'jaw', HEAD)
    mane(kit, seen)
    fur(kit, seen)
    bronze(kit, seen)
    tail(kit)
    bone, loose, loose_hide = Kit(), Bits(), Bits()
    fingers(kit, bone)
    hooves(bone)
    horns(bone, loose)
    bands(kit, loose_hide)
    return kit, bone, loose, loose_hide


def ring_part():
    b = Bits()
    pts, faces, rgb = [], [], []
    n, m = 14, 6
    for i in range(n):
        w = i / n * math.tau
        c = Vector((math.sin(w) * 0.52, math.cos(w) * 0.52 - 0.48, 0))
        o = Vector((math.sin(w), math.cos(w), 0))
        for j in range(m):
            t = j / m * math.tau
            pts.append(c + (o * math.cos(t) + Vector((0, 0, 1)) * math.sin(t)) * (0.14 + 0.05 * (1 - math.cos(w)) / 2))
        for j in range(m):
            q = lambda i_, j_: (i_ % n) * m + j_ % m
            faces.append((q(i, j), q(i + 1, j), q(i + 1, j + 1), q(i, j + 1)))
            rgb.append([(0.8 * rnd.uniform(0.85, 1.15), BRONZE, 0.0)] * 4)
    return b.put(right_ring((pts, faces, rgb), 0.52))


def right_ring(part, r):
    pts, faces, rgb = part
    out = []
    for f in faces:
        p = [Vector(pts[i]) for i in f]
        c = sum(p, Vector()) / len(p)
        flat = Vector((c.x, c.y + 0.48, 0))
        core = flat.normalized() * r + Vector((0, -0.48, 0))
        n = (p[1] - p[0]).cross(p[2] - p[0])
        out.append(f if n.dot(c - core) > 0 else f[::-1])
    return pts, out, rgb


LONG = 11.0


def axe():
    """The labrys along +y: grip end at 0, middle of the head at LONG. The blades point along x."""
    b, t = Bits(), 0.34
    b.put(lathe((0, -1.0, 0), (0, LONG + 1.6, 0), [(0, 0.02), (0, 0.3), (0.05, 0.42), (0.08, 0.3), (0.85, 0.33), (0.99, 0.28), (1, 0.05)], 7, SKIN, 0.55))
    for y in [0.6 + 0.42 * i for i in range(9)]:
        b.put(right_way(lathe((0, y, 0), (0, y + 0.3, 0), [(0, 0.2), (0, 0.42), (1, 0.44), (1, 0.2)], 7, HORN, 0.32), (0, y + 0.15, 0)))
    for y, r, h in ((-1.0, 0.62, 0.8), (LONG - 2.0, 0.6, 0.5), (LONG - 1.1, 0.78, 2.2), (LONG + 1.5, 0.5, 0.5)):
        b.put(right_way(lathe((0, y, 0), (0, y + h, 0), [(0, 0.2), (0, r * 0.8), (0.2, r), (0.8, r), (1, r * 0.8), (1, 0.2)], 8, BRONZE, 0.75), (0, y + h / 2, 0)))
    b.put(tinted(horn([(0, LONG + 1.8, 0), (0, LONG + 2.8, 0), (0, LONG + 3.6, 0)], 0.42, 4, 5), ARMOUR, 0.6, 1.1))
    edge = [(3.0, 3.5), (3.75, 2.6), (4.15, 1.4), (4.0, 1.02), (4.3, 0.55), (4.34, -0.3), (4.1, -0.62), (4.22, -1.1), (3.85, -2.2), (3.55, -2.35), (3.4, -2.9), (2.75, -3.75)]
    chips = random.Random(7)
    for side in (1, -1):
        pts, faces, rgb = [], [], []
        n = len(edge)
        rim = [Vector((x * side, LONG + y * (1 if side > 0 else 0.96) + chips.uniform(-0.05, 0.05), 0)) for x, y in edge]
        inner = [Vector((p.x * 0.80, LONG + (p.y - LONG) * 0.84, 0)) for p in rim]
        root = [Vector((0.55 * side, LONG + 0.95 * (1 - 2 * k / (n - 1)), 0)) for k in range(n)]
        mid = [r.lerp(i, 0.45) + Vector((0, (i.y - LONG) * -0.24, 0)) for r, i in zip(root, inner)]
        z = Vector((0, 0, 1))
        for s in (1, -1):
            base = len(pts)
            pts += [p for p in rim] + [p + z * s * t * 0.55 for p in inner] + [p + z * s * t * 0.8 for p in mid] + [p + z * s * t * 1.15 for p in root]
            for i, tone in ((0, 1.15), (1, 0.55), (2, 0.42)):
                for k in range(n - 1):
                    q = base + i * n + k
                    f = (q, q + 1, q + n + 1, q + n)
                    faces.append(f if s * side < 0 else f[::-1])
                    wear = tone * chips.uniform(0.82, 1.12)
                    rgb.append([(wear, HORN if i == 0 else ARMOUR, 0.0)] * 4)
        b.put((pts, faces, rgb))
        for k in range(5):
            p = Vector((1.35 * side, LONG + 0.62 * (k - 2), 0.0))
            for s in (1, -1):
                b.put(plate(p + z * s * t, (0, 0, s), (side, 0.12 * (k - 2), 0), 1.0, 0.5, 0.02, 0.12, 0.85, BRONZE, 1.0 if k == 2 else 0.0))
    return b


def look(path, target, size, objects):
    table = open(os.path.join(os.path.dirname(__file__), '../../game/hide.gd')).read()
    rows = {k: dict(re.findall(r'(\w+) = Color\("(\w+)"\)', re.search(r'\t' + k + r' = \{(.*?)\}', table)[1])) for k in ('minotaur', 'labrys')}
    tint = lambda h: tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
    mix = lambda a, b, u: tuple(x + (y - x) * u for x, y in zip(a, b))
    for ob in objects:
        p = {k: tint(v) for k, v in rows['labrys' if ob.name.startswith('Axe') else 'minotaur'].items()}
        at = ob.data.color_attributes['Color']
        flat = np.zeros(len(at.data) * 4, np.float32)
        at.data.foreach_get('color', flat)
        for i in range(0, len(flat), 4):
            s, k = flat[i:i + 2]
            if ob.name.endswith('Hide'):
                c = mix(mix(p['deep'], [p['skin'], p['belly'], p['armour'], p['horn']][round(float(k) * 3)], min(max(s * 1.25, 0), 1)), p['glow'], 0.0)
            elif ob.name.endswith('Eyes'):
                c = p['glow']
            elif ob.name.endswith('Flesh'):
                c = mix((0.05, 0.02, 0.05), p['glow'], s)
            else:
                c = mix(p['deep'], p['horn'], min(max(s + 0.12, 0) * 1.5, 1))
            flat[i:i + 3] = c
        at.data.foreach_set('color', flat)
        ob.data.shade_flat()
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sh = sc.display.shading
    sh.light, sh.color_type, sh.show_cavity, sh.show_shadows, sh.show_object_outline = 'STUDIO', 'VERTEX', True, True, True
    sh.background_type, sh.background_color = 'VIEWPORT', (0.42, 0.42, 0.45)
    sc.view_settings.view_transform = 'Standard'
    sc.render.resolution_x = sc.render.resolution_y = 900
    cam = bpy.data.cameras.new('c')
    cam.type, cam.ortho_scale = 'ORTHO', size
    co = bpy.data.objects.new('c', cam)
    bpy.context.collection.objects.link(co)
    sc.camera = co
    cam.clip_end = 300
    for name, way in {'front': (0, 0.25, 1), 'play': (0.35, 0.75, 1), 'side': (1, 0.1, 0.0), 'back': (-0.5, 0.5, -1)}.items():
        z = Vector(way).normalized()
        at = Vector(target) + z * 60
        x = Vector((0, 1, 0)).cross(z).normalized()
        y = z.cross(x)
        co.matrix_world = Matrix(((x[0], y[0], z[0], at[0]), (x[1], y[1], z[1], at[1]), (x[2], y[2], z[2], at[2]), (0, 0, 0, 1)))
        sc.render.filepath = f'{path}/look_{name}.png'
        bpy.ops.render.render(write_still=True)


args = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
STEP = 0.14 if 'look' in args else 0.1
hide_, bone_, loose, loose_hide = body(STEP)
names, ends, _ = rig(hide_, BONES, MIDDLE)
rigged = skeleton(ends, names, PARENTS, MIDDLE)
keep = [rigged]
for bits, name in ((hide_, 'BodyHide'), (bone_, 'BodyHorn'), (cloth(), 'ClothBone'), (teeth(), 'TeethBone'), (eyes(), 'BodyEyes'), (mouth(), 'BodyFlesh')):
    keep.append(dressed(bits, name, rigged, BONES, MIDDLE, bits.held))


def loose_part(name, meshes):
    ob = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(ob)
    row = [ob]
    for bits, kind in meshes:
        m = bits.mesh(name + kind)
        m.parent = ob
        row.append(m)
    return row


extra = loose_part('Axe', [(axe(), 'Hide')]) + loose_part('Ring', [(ring_part(), 'Hide')]) + loose_part('Horn', [(loose, 'Horn'), (loose_hide, 'Hide')])


def save(objects, path):
    bpy.ops.object.select_all(action='DESELECT')
    for ob in objects:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_yup=False, export_materials='NONE', export_texcoords=False, export_vertex_color='ACTIVE', export_active_vertex_color_when_no_material=True, export_animations=False, export_apply=False)


if 'look' in args:
    turn = Matrix.Translation(HEAD @ Vector((0, -0.72, 4.72)))
    extra[2].matrix_world = extra[3].matrix_world = turn
    extra[3].matrix_world = turn
    for ob in extra[4:]:
        ob.hide_render = True
    wrist = Matrix.Translation(GRIP) @ Vector((0, 1, 0)).rotation_difference(HAFT).to_matrix().to_4x4() @ Matrix.Translation((0, -4.5, 0))
    extra[1].parent = None
    extra[1].matrix_world = wrist if 'axe' not in args else Matrix.Translation((0, 5, 5))
    shown = [ob for ob in keep[1:] + extra[1:4] if ob.type == 'MESH']
    if 'axe' in args:
        for ob in keep[1:]:
            ob.hide_render = True
    look(args[0], (0, 11, 6) if 'face' in args else (0, 16, 5) if 'axe' in args else (0, 8.2, 0), 13 if 'face' in args else 16 if 'axe' in args else 21, shown)
else:
    save(keep, f'{args[0]}/body.glb')
    save(extra, f'{args[0]}/kit.glb')
print('BUILT Minotaur', [(o.name, len(o.data.polygons)) for o in keep + extra if o.type == 'MESH'])
