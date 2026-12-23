"""Builds the hero: blender -b --factory-startup -P hero.py -- <out folder> [look]. With look it writes hero_look.png and no model."""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(__file__))
from sculpt import *
from mathutils import Matrix

rnd = random.Random(4)
tint = lambda h: tuple(((int(h[i:i + 2], 16) / 255 + 0.055) / 1.055) ** 2.4 if int(h[i:i + 2], 16) > 10 else int(h[i:i + 2], 16) / 3294 for i in (0, 2, 4))
CRIMSON, WINE, COAT, COAT2, LEATHER, GOLD, BRASS, SKIN_, HAIR, STEEL, EDGE, IRON = map(tint, ('d4122e', '6e0a1e', '3f3552', '64557c', '2b2338', 'e2a63c', 'a06a22', '9a5c3a', 'f6efe2', 'b9bccb', 'f4f6ff', '3a3648'))

SHOULDER = Vector((0.225, 1.93, -0.01))
REACH = Vector((1, -1, 0)).normalized()
ELBOW, WRIST, PALM = SHOULDER + REACH * 0.44, SHOULDER + REACH * 0.84, SHOULDER + REACH * 0.935
HIP, KNEE, ANKLE, BALL, TOE = Vector((0.11, 1.2, 0)), Vector((0.12, 0.66, 0.015)), Vector((0.125, 0.12, -0.02)), Vector((0.135, 0.03, 0.15)), Vector((0.135, 0.03, 0.27))
JOINTS = {
    'hips': ((0, 1.2, 0), (0, 1.4, 0)), 'spine': ((0, 1.4, 0), (0, 1.62, 0)), 'chest': ((0, 1.62, 0), (0, 1.98, 0)), 'head': ((0, 2.08, 0), (0, 2.4, 0)),
}
for side, sign in (('_l', 1), ('_r', -1)):
    m = lambda p: (p[0] * sign, p[1], p[2])
    for title, a, z in (('upper', SHOULDER, ELBOW), ('fore', ELBOW, WRIST), ('hand', PALM, PALM + REACH * 0.1), ('thigh', HIP, KNEE), ('shin', KNEE, ANKLE), ('foot', ANKLE, BALL), ('toe', BALL, TOE)):
        JOINTS[title + side] = (m(a), m(z))
COLS, ROWS, LONG = 6, 7, 1.6
BRAID, TAIL = 8, 4


def cloak_at(c, r):
    """A point of the cloak at rest. c runs from her right to her left, r from the shoulders to the hem."""
    u, v = c / (COLS - 1) * 2 - 1, r / (ROWS - 1)
    return Vector((u * (0.21 + 0.5 * v ** 0.8), 1.97 - 0.06 * u * u - LONG * v * (1 - 0.07 * u * u), -0.13 + 0.06 * u * u - 0.16 * v))


braid_at = lambda i: Vector((0.15 + 0.016 * i, 2.2 - 0.14 * i, 0.11 + 0.012 * i))
tail_at = lambda i: Vector((0, 2.5 - 0.09 * i - 0.012 * i * i, -0.2 - 0.075 * i))
for c in range(COLS):
    for r in range(ROWS):
        JOINTS[f'cloak{c}{r}'] = (cloak_at(c, r), cloak_at(c, r) + Vector((0, -0.1, 0)))
for i in range(BRAID):
    JOINTS[f'braid{i}'] = (braid_at(i), braid_at(i + 1))
for i in range(TAIL):
    JOINTS[f'tail{i}'] = (tail_at(i), tail_at(i + 1))


class Cloth(Bits):
    """Bits that know their bones: each part gives one weight table for each point."""
    def __init__(self):
        super().__init__()
        self.bones, self.ink = [], []

    def sew(self, part, mirror=False, ink=1.0):
        pts, faces, rgb, bones = part
        for side in ((1, -1) if mirror else (1,)):
            swap = lambda w: {(b[:-2] + '_r' if side < 0 and b.endswith('_l') else b): x for b, x in w.items()}
            super().put((([(p[0] * side, p[1], p[2]) for p in pts]), faces if side > 0 else [f[::-1] for f in faces], rgb))
            self.bones += [swap(w) for w in bones]
            self.ink += [ink] * sum(len(f) for f in faces)
        return self

    def mesh(self, name):
        """The alpha of the colour holds the width of the ink edge."""
        ob = super().mesh(name)
        for corner, ink in zip(ob.data.color_attributes['Color'].data, self.ink):
            corner.color[3] = ink
        return ob


def shade(c, k=1.0, spread=0.1):
    k *= rnd.uniform(1 - spread, 1 + spread)
    return tuple(min(x * k, 1.0) for x in c)


def loft(rings, sides, colour, caps=(True, True), start=0.0, spread=0.1):
    """rings: (centre, right vector, front vector, weights). The vectors hold the radius. colour: one tone, or a function of (row, side)."""
    pts, faces, rgb, bones = [], [], [], []
    tone = colour if callable(colour) else (lambda i, j: colour)
    for at, u, v, w in rings:
        for k in range(sides):
            a = start + k / sides * math.tau
            pts.append(Vector(at) + Vector(u) * math.sin(a) + Vector(v) * math.cos(a))
            bones.append(w)
    n = len(rings)
    for i in range(n - 1):
        for k in range(sides):
            j = (k + 1) % sides
            c = shade(tone(i, k), 1, spread)
            a, b, d, e = i * sides + k, i * sides + j, (i + 1) * sides + j, (i + 1) * sides + k
            faces += [(a, b, d), (a, d, e)] if (i + k) % 2 else [(a, b, e), (b, d, e)]
            rgb += [[c] * 3, [tuple(x * 0.93 for x in c)] * 3]
    for on, row in zip(caps, (0, n - 1)):
        if on:
            f = tuple(row * sides + k for k in range(sides))
            faces.append(f[::-1] if row == 0 else f)
            rgb.append([shade(tone(min(row, n - 2), 0), 0.9)] * sides)
    flip = Vector(rings[0][1]).cross(Vector(rings[0][2])).dot(Vector(rings[-1][0]) - Vector(rings[0][0])) > 0
    return pts, faces if flip else [f[::-1] for f in faces], rgb, bones


def limb(a, b, stops, sides, colour, near, joints=(), front=(0, 0, 1), **more):
    """A tube from a to b. stops: (place from 0 to 1, radius, depth). joints: (place, bone before, bone after, half width)."""
    a, b = Vector(a), Vector(b)
    way = (b - a).normalized()
    front = (Vector(front) - way * way.dot(Vector(front))).normalized()
    side = front.cross(way)
    rings = []
    for u, r, d in stops:
        w = {near: 1.0}
        for at, before, after, half in joints:
            k = min(max((u - at) / (2 * half) + 0.5, 0), 1)
            if k > 0:
                w = {before: 1 - k, after: k} if k < 1 else {after: 1.0}
        rings.append((a.lerp(b, u), side * r, front * d, w))
    return loft(rings, sides, colour, **more)


def slab(outline, thick, frame, colour, weights, rim=None, bevel=0.0):
    """A flat plate. outline: (x, y) points, frame: a matrix that places it, thick: half the depth. rim is the tone of the edge faces."""
    n = len(outline)
    mid = Vector((sum(p[0] for p in outline) / n, sum(p[1] for p in outline) / n))
    pts = [frame @ Vector((x, y, s * thick)) for s in (1, -1) for x, y in outline] + [frame @ Vector((mid.x, mid.y, s * (thick + bevel))) for s in (1, -1)]
    faces, rgb = [], []
    for k in range(n):
        j = (k + 1) % n
        faces += [(k, j, 2 * n), (n + j, n + k, 2 * n + 1), (j, k, n + k, n + j)]
        c = shade(colour)
        rgb += [[c] * 3, [c] * 3, [shade(rim or colour, 0.9)] * 4]
    if frame.determinant() * sum(outline[k][0] * outline[(k + 1) % n][1] - outline[(k + 1) % n][0] * outline[k][1] for k in range(n)) < 0:
        faces = [f[::-1] for f in faces]
    return pts, faces, rgb, [weights] * len(pts)


def spike(points, wide, flat, colour, weights, front=(0, 0, 1), sides=4):
    """A lock of hair: thick in the first third, then a point."""
    line = curve(points, 5)
    rings = []
    for i, p in enumerate(line):
        u = i / 4
        way = (line[min(i + 1, 4)] - line[max(i - 1, 0)]).normalized()
        f = (Vector(front) - way * way.dot(Vector(front))).normalized()
        r = wide * (0.7 + 1.2 * u if u < 0.26 else 1.05 * (1.02 - u) ** 0.75)
        rings.append((p, f.cross(way) * r, f * r * flat, weights if not callable(weights) else weights(u)))
    return loft(rings, sides, colour, spread=0.07)


def place(at, right, up):
    right, up = Vector(right).normalized(), Vector(up).normalized()
    out = right.cross(up)
    return Matrix.Translation(Vector(at)) @ Matrix((right, up, out)).transposed().to_4x4()


def rows(table, sides, colour, **more):
    """Level rings: (height, half width, half depth, z, weights)."""
    return loft([((0, y, z), (rx, 0, 0), (0, 0, rz), w) for y, rx, rz, z, w in table], sides, colour, **more)


def torso(b):
    H, S, C = {'hips': 1}, {'spine': 1}, {'chest': 1}
    mix = lambda p, q, k: {p: 1 - k, q: k}
    coat = lambda i, k: COAT2 if k in (0, 11) and i > 1 else COAT
    b.sew(rows([(1.08, 0.13, 0.11, 0, H), (1.2, 0.172, 0.13, -0.005, H), (1.32, 0.152, 0.115, 0, mix('hips', 'spine', 0.4)), (1.44, 0.122, 0.098, 0.004, S), (1.58, 0.14, 0.112, 0.008, mix('spine', 'chest', 0.4)), (1.72, 0.168, 0.135, 0.014, C), (1.85, 0.182, 0.128, 0.004, C), (1.95, 0.168, 0.1, -0.008, C), (2.0, 0.08, 0.075, -0.01, C)], 12, coat, start=math.pi / 12))
    b.sew(rows([(1.96, 0.06, 0.06, -0.005, C), (2.04, 0.052, 0.054, 0.0, mix('chest', 'head', 0.4)), (2.16, 0.052, 0.054, 0.012, {'head': 1})], 8, shade(SKIN_, 0.7)))
    b.sew(rows([(1.385, 0.142, 0.116, 0.002, S), (1.395, 0.152, 0.126, 0.002, S), (1.465, 0.146, 0.12, 0.003, S), (1.475, 0.134, 0.108, 0.003, S)], 12, GOLD, start=math.pi / 12))
    b.sew(slab([(-0.045, -0.04), (0.045, -0.04), (0.055, 0.0), (0.045, 0.04), (-0.045, 0.04), (-0.055, 0.0)], 0.014, place((0, 1.428, 0.128), (1, 0, 0), (0, 1, 0)), LEATHER, S, GOLD, 0.012))
    b.sew(slab([(-0.05, 0.16), (0.0, 0.1), (0.05, 0.16), (0.034, -0.12), (0.0, -0.16), (-0.034, -0.12)], 0.006, place((0, 1.66, 0.142), (1, 0, 0), (0, 1, 0.12)), COAT2, mix('spine', 'chest', 0.6), GOLD, 0.006))
    for x, long, kind in ((0.13, 0.1, LEATHER), (-0.12, 0.13, LEATHER)):
        b.sew(slab([(-0.045, 0), (0.045, 0), (0.05, -long), (-0.05, -long)], 0.03, place((x, 1.385, 0.1), (1, 0, -x * 3.4), (0, 1, 0)), kind, H, BRASS, 0.01))


def skirt(b):
    """Coat tails in six panels. The lower edge follows the thighs a little."""
    n = 6
    for k in range(n):
        a0, a1 = [math.tau * (k + e) / n + math.tau / n / 2 for e in (0.0, 1.0)]
        pts, bones, faces, rgb = [], [], [], []
        stops = [(1.42, 0.135, 0.11), (1.28, 0.186, 0.15), (1.12, 0.225, 0.19), (0.95, 0.25, 0.22)]
        for inner in (0, 1):
            for i, (y, rx, rz) in enumerate(stops):
                for e in range(3):
                    a = a0 + (a1 - a0) * (0.02 + 0.48 * e) + (0.05 if e == 2 else 0)
                    bump = 1.0 + (0.05 if e == 1 else 0) - inner * 0.07
                    drop = (0.07 if e == 1 else -0.03) * (i == 3) + (0.05 if k in (2, 3) else 0) * (i / 3)
                    x, z = math.sin(a) * rx * bump, math.cos(a) * rz * bump
                    pts.append((x, y - drop, z))
                    k_ = 0.5 * (i / 3) ** 1.2
                    left = min(max(x / 0.14 * 0.5 + 0.5, 0), 1)
                    bones.append({'hips': 1 - k_, 'thigh_l': k_ * left, 'thigh_r': k_ * (1 - left)})
            for i in range(3):
                for e in range(2):
                    q = inner * 12 + i * 3 + e
                    f = [(q, q + 3, q + 4), (q, q + 4, q + 1)]
                    faces += [t[::-1] for t in f] if inner else f
                    c = shade(LEATHER if inner else (COAT if i < 2 else COAT2), 0.7 if inner else 1.0 + 0.12 * (e == 0))
                    rgb += [[c] * 3] * 2
        for e in range(2):
            faces.append((9 + e, 21 + e, 22 + e, 10 + e))
            rgb.append([BRASS] * 4)
        for i in range(3):
            faces += [(i * 3 + 3, i * 3, i * 3 + 12, i * 3 + 15), (i * 3 + 2, i * 3 + 5, i * 3 + 17, i * 3 + 14)]
            rgb += [[shade(LEATHER)] * 4] * 2
        b.sew((pts, faces, rgb, bones))


def legs(b):
    tone = lambda i, k: COAT if i < 5 else LEATHER
    total = (HIP - KNEE).length + (KNEE - ANKLE).length
    knee = (HIP - KNEE).length / total
    down = lambda u: HIP.lerp(KNEE, u / knee) if u < knee else KNEE.lerp(ANKLE, (u - knee) / (1 - knee))
    rings = []
    for u, r, d, dz in ((-0.06, 0.09, 0.1, 0), (0.08, 0.105, 0.115, 0.004), (0.24, 0.096, 0.106, 0.01), (0.4, 0.078, 0.085, 0.01), (0.47, 0.07, 0.075, 0.008), (0.53, 0.068, 0.074, 0.006), (0.6, 0.082, 0.088, -0.008), (0.7, 0.092, 0.102, -0.022), (0.84, 0.076, 0.084, -0.014), (1.0, 0.062, 0.068, 0), (1.04, 0.06, 0.066, 0.0)):
        k = min(max((u - knee) / 0.12 + 0.5, 0), 1)
        rings.append((down(u) + Vector((0, 0, dz)), (r, 0, 0), (0, 0, d), {'thigh_l': 1 - k, 'shin_l': k} if 0 < k < 1 else {('shin_l' if k else 'thigh_l'): 1.0}))
    b.sew(loft(rings, 8, tone, start=math.pi / 8), True)
    shin = {'shin_l': 1.0}
    b.sew(loft([(KNEE + Vector((0, y, z)), (r, 0, 0), (0, 0, d), shin) for y, r, d, z in ((-0.1, 0.086, 0.094, -0.008), (-0.055, 0.1, 0.106, -0.004), (-0.03, 0.094, 0.1, -0.004), (-0.05, 0.07, 0.07, 0.0))], 8, GOLD, (False, False), start=math.pi / 8), True)
    b.sew(slab([(0, 0.1), (0.05, 0.045), (0.056, -0.03), (0, -0.11), (-0.056, -0.03), (-0.05, 0.045)], 0.012, place(KNEE + Vector((0, 0.0, 0.092)), (1, 0, 0), (0, 1, 0.05)), GOLD, {'thigh_l': 0.4, 'shin_l': 0.6}, BRASS, 0.03), True)
    b.sew(slab([(0, 0.13), (0.045, 0.1), (0.036, -0.14), (0, -0.17), (-0.036, -0.14), (-0.045, 0.1)], 0.008, place(KNEE.lerp(ANKLE, 0.52) + Vector((0, 0, 0.074)), (1, 0, 0), (0, 1, 0.08)), COAT2, shin, BRASS, 0.02), True)
    foot, toe = {'foot_l': 1.0}, {'toe_l': 1.0}
    half = {'foot_l': 0.5, 'toe_l': 0.5}
    x = ANKLE.x
    shoe = [((x, 0.08, -0.135), 0.046, 0.055, foot), ((x, 0.085, -0.1), 0.064, 0.085, foot), ((x, 0.095, 0.0), 0.068, 0.096, foot), ((x + 0.004, 0.072, 0.08), 0.07, 0.072, foot), ((x + 0.008, 0.056, 0.15), 0.072, 0.056, half), ((x + 0.008, 0.044, 0.235), 0.064, 0.044, toe), ((x + 0.006, 0.03, 0.31), 0.036, 0.03, toe)]
    b.sew(loft([(at, (r, 0, 0), (0, h, 0), w) for at, r, h, w in shoe], 8, lambda i, k: LEATHER if k in (0, 1, 6, 7) else IRON, start=math.pi / 8), True)
    b.sew(loft([((x, y, -0.02), (r, 0, 0), (0, 0, r * 1.12), {'shin_l': 0.5, 'foot_l': 0.5}) for y, r in ((0.185, 0.072), (0.16, 0.082), (0.125, 0.078))], 8, BRASS, (False, False), start=math.pi / 8), True)


def arms(b):
    total = 0.84
    b.sew(limb(SHOULDER - REACH * 0.05, WRIST + REACH * 0.03, [(0.0, 0.05, 0.055), (0.07, 0.07, 0.076), (0.2, 0.066, 0.072), (0.36, 0.054, 0.06), (0.49, 0.05, 0.053), (0.55, 0.05, 0.053), (0.64, 0.056, 0.058), (0.8, 0.048, 0.05), (1.0, 0.036, 0.038)], 8, lambda i, k: COAT if i < 5 else LEATHER, 'upper_l', [((0.44 + 0.05) / (total + 0.08), 'upper_l', 'fore_l', 0.06)], start=math.pi / 8), True)
    fore = {'fore_l': 1.0}
    ring = lambda u, r: (ELBOW.lerp(WRIST, u), Vector((0, 0, 1)) * r, REACH.cross(Vector((0, 0, 1))) * r, fore)
    b.sew(loft([ring(0.62, 0.052), ring(0.66, 0.062), ring(0.92, 0.054), ring(0.96, 0.042)], 8, lambda i, k: GOLD if i != 1 else COAT2, (False, False), start=math.pi / 8), True)
    b.sew(limb(SHOULDER - REACH * 0.03, SHOULDER + REACH * 0.16, [(0, 0.055, 0.06), (0.25, 0.09, 0.094), (0.7, 0.09, 0.092), (1.0, 0.078, 0.082), (0.94, 0.06, 0.062)], 8, lambda i, k: COAT2 if i < 2 else GOLD, 'upper_l', start=math.pi / 8), True)
    b.sew(hand(), True, 0.6)


def hand():
    """Her left fist around a handle that runs along z through the palm. The back of the hand looks outward."""
    out = Vector((0, 0, 1)).cross(REACH)
    if out.x < 0:
        out = -out
    w = {'hand_l': 1.0}
    at = lambda along, off, z: PALM + REACH * along + out * off + Vector((0, 0, z))
    parts_ = []
    parts_.append(loft([(at(-0.105, 0.0, 0.0), Vector((0, 0, 0.03)), out * 0.026, w), (at(-0.06, 0.018, 0.0), Vector((0, 0, 0.044)), out * 0.024, w), (at(-0.005, 0.042, 0.0), Vector((0, 0, 0.05)), out * 0.02, w), (at(0.032, 0.036, 0.0), Vector((0, 0, 0.046)), out * 0.017, w)], 8, SKIN_, start=math.pi / 8))
    for i in range(4):
        z = 0.037 - i * 0.0245
        r = 0.0125 - 0.0012 * (i == 3)
        line = [at(0.026, 0.036, z), at(0.052, 0.012, z), at(0.045, -0.02, z), at(0.016, -0.036, z), at(-0.01, -0.026, z)]
        rings = []
        for j, p in enumerate(line):
            way = (line[min(j + 1, 4)] - line[max(j - 1, 0)]).normalized()
            rings.append((p, Vector((0, 0, r)), way.cross(Vector((0, 0, 1))) * r * 1.1, w))
        parts_.append(loft(rings, 5, shade(SKIN_, 1.06, 0.03)))
    line = [at(-0.05, -0.008, 0.036), at(-0.018, -0.036, 0.05), at(0.018, -0.042, 0.047), at(0.04, -0.03, 0.043)]
    rings = []
    for j, p in enumerate(line):
        way = (line[min(j + 1, 3)] - line[max(j - 1, 0)]).normalized()
        side = way.cross(Vector((0, 0, 1))).normalized()
        rings.append((p, side * 0.0135, side.cross(way) * 0.0135, w))
    parts_.append(loft(rings, 5, shade(SKIN_, 1.1, 0.03)))
    pts, faces, rgb, bones = [], [], [], []
    for p, f, c, v in parts_:
        faces += [tuple(len(pts) + i for i in q) for q in f]
        pts += p
        rgb += c
        bones += v
    pts = [PALM + (p - PALM) * 1.2 for p in pts]
    return pts, faces, rgb, bones


def head(b):
    """The hood throws a shadow over the brow, so the face needs only two dark eyes and light brows."""
    H = {'head': 1.0}
    face = [(2.12, 0.022, 0.026, 0.085), (2.14, 0.05, 0.056, 0.06), (2.185, 0.086, 0.092, 0.036), (2.245, 0.108, 0.116, 0.022), (2.31, 0.117, 0.122, 0.014), (2.38, 0.12, 0.122, 0.006), (2.45, 0.1, 0.1, 0.0), (2.5, 0.04, 0.04, 0.0)]
    tone = lambda i, k: shade(SKIN_, (1.1, 1.08, 1.04, 0.92, 0.6, 0.5, 0.5)[i], 0.0)
    b.sew(loft([((0, y, z), (rx, 0, 0), (0, 0, rz), H) for y, rx, rz, z in face], 10, tone, spread=0.02), ink=0.4)
    b.sew(slab([(-0.009, -0.022), (0.009, -0.022), (0.004, 0.034), (-0.004, 0.034)], 0.002, place((0, 2.238, 0.139), (1, 0, 0), (0, 1, -0.2)), shade(SKIN_, 1.0, 0.0), H, SKIN_, 0.01), ink=0)
    for s in (1, -1):
        eye = place((0.05 * s, 2.292, 0.1335), (1, 0.2 * s, -0.4 * s), (0, 1, -0.02))
        b.sew(slab([(-0.029, -0.009), (0.0, -0.013), (0.027, -0.007), (0.031, 0.009), (0.0, 0.011), (-0.029, 0.006)], 0.004, eye, tint('140e1a'), H), ink=0)
        b.sew(slab([(0.002, -0.004), (0.011, -0.004), (0.011, 0.005), (0.002, 0.005)], 0.0055, eye, tint('ffd98a'), H), ink=0)
        b.sew(slab([(-0.031, -0.004), (0.031, -0.003), (0.027, 0.006), (-0.03, 0.006)], 0.008, place((0.052 * s, 2.324, 0.131), (1, 0.3 * s, -0.4 * s), (0, 1, 0)), shade(HAIR, 0.85), H), ink=0)


def hair(b):
    H = {'head': 1.0}
    for x, z, dx, long, wide in ((-0.1, 0.112, -0.004, 0.2, 0.036), (-0.066, 0.14, -0.032, 0.125, 0.044), (-0.014, 0.156, -0.026, 0.105, 0.046), (0.044, 0.148, 0.036, 0.13, 0.046), (0.094, 0.118, 0.004, 0.23, 0.038)):
        b.sew(spike([(x * 0.7, 2.48, z * 0.6), (x, 2.435, z + 0.006), (x + dx * 0.5, 2.435 - long * 0.5, z + 0.018), (x + dx, 2.435 - long, z + 0.008)], wide, 0.45, HAIR, H), ink=0.35)
    rings, n = [], BRAID * 2 + 1
    for i in range(n):
        u = i / 2
        k = min(int(u), BRAID - 1)
        p = braid_at(u)
        bulge = 0.056 if i % 2 else 0.036
        r = bulge * (1.0 - 0.42 * i / n)
        w = {f'braid{k}': 1.0} if u == k or k == BRAID - 1 else {f'braid{k}': 0.5, f'braid{k + 1}': 0.5}
        rings.append((p, (r, 0, 0), (0, 0, r * 0.85), w))
    b.sew(loft(rings, 6, lambda i, k: HAIR if (i // 2 + k) % 2 else shade(HAIR, 0.8, 0.0), spread=0.05), ink=0.6)
    end = f'braid{BRAID - 1}'
    q = braid_at(BRAID)
    b.sew(loft([(q + Vector((0, y, 0)), (r, 0, 0), (0, 0, r), {end: 1.0}) for y, r in ((0.05, 0.032), (0.035, 0.042), (-0.02, 0.042), (-0.035, 0.03))], 6, GOLD))
    b.sew(loft([(q + Vector((0, y, 0)), (r, 0, 0), (0, 0, r * 0.7), {end: 1.0}) for y, r in ((-0.02, 0.024), (-0.09, 0.044), (-0.25, 0.004))], 5, HAIR), ink=0.6)


def hood(b):
    """Arches from the rim over the face to the back of the head, then a point that hangs down."""
    H, n = {'head': 1.0}, 11
    slices = [(0.175, 0.165, 2.53, 2.2, 0.9), (0.09, 0.196, 2.575, 2.12, 1.0), (-0.02, 0.21, 2.6, 2.05, 1.0), (-0.12, 0.196, 2.58, 2.0, 1.0), (-0.19, 0.155, 2.53, 1.99, 0.95), (-0.235, 0.07, 2.44, 2.02, 0.9)]
    pts, bones, faces, rgb = [], [], [], []
    for inner in (0, 1):
        for z, wide, top, low, square in slices:
            mid = top - wide * 1.12
            for k in range(n):
                a = (k / (n - 1) * 2 - 1) * math.radians(128)
                s = 1 - inner * 0.09
                x, y = math.sin(a) * wide * s, mid + math.cos(a) * (top - mid) * s
                if abs(a) > math.pi / 2:
                    v = (abs(a) - math.pi / 2) / math.radians(38)
                    x, y = math.copysign(wide * s * (1 - 0.3 * v), a), mid + (low - mid) * v
                down = min(max((2.34 - y) / 0.3, 0), 1) ** 1.3
                deep = z + (-0.055 - z) * (0.62 if z < 0 else 0.4) * down
                pts.append((x, y, deep + 0.035 * math.cos(a) * (z > 0.1) - inner * 0.01 * (z > 0.1)))
                bones.append(H)
    m = len(slices)
    for inner in (0, 1):
        for i in range(m - 1):
            for k in range(n - 1):
                q = inner * m * n + i * n + k
                f = [(q, q + 1, q + n + 1), (q, q + n + 1, q + n)]
                faces += [t[::-1] for t in f] if inner else f
                c = shade(WINE, 0.55) if inner else shade(CRIMSON, 0.92 + 0.16 * (k in (4, 5)), 0.09)
                rgb += [[c] * 3, [tuple(x * 0.94 for x in c)] * 3]
    for k in range(n - 1):
        faces.append((k + 1, k, m * n + k, m * n + k + 1))
        rgb.append([shade(GOLD, 0.95)] * 4)
    b.sew((pts, faces, rgb, bones))
    b.sew(rows([(2.0, 0.1, 0.1, -0.03, {'chest': 0.5, 'head': 0.5}), (2.1, 0.125, 0.115, -0.05, H), (2.24, 0.14, 0.12, -0.085, H), (2.4, 0.11, 0.09, -0.12, H)], 10, shade(CRIMSON, 0.7)))
    rings = [((0, 2.36, -0.225), (0.075, 0, 0), (0, 0.13, 0), H)]
    for i in range(TAIL + 1):
        r = 0.095 * (1 - i / TAIL) ** 0.9 + 0.006
        way = (tail_at(i + 0.5) - tail_at(i - 0.5)).normalized()
        w = {'head': 0.5, 'tail0': 0.5} if i == 0 else {f'tail{i - 1}': 0.5, f'tail{min(i, TAIL - 1)}': 0.5} if i < TAIL else {f'tail{TAIL - 1}': 1.0}
        rings.append((tail_at(i) + Vector((0, -0.05 if i == 0 else 0, 0)), Vector((r, 0, 0)), way.cross(Vector((1, 0, 0))) * -r * 1.1, w))
    b.sew(loft(rings, 8, lambda i, k: CRIMSON, spread=0.1))


def mantle(b):
    """A short cape over the shoulders with a torn edge."""
    n = 16
    stops = [(2.16, 0.1, 0.105, 0.02), (2.09, 0.135, 0.125, 0.015), (2.03, 0.19, 0.15, 0.0), (1.965, 0.258, 0.178, -0.005), (1.875, 0.292, 0.196, -0.005)]
    pts, bones, faces, rgb = [], [], [], []
    for inner in (0, 1):
        for i, (y, rx, rz, z) in enumerate(stops):
            for k in range(n):
                a = k / n * math.tau
                s = 1 - inner * 0.08
                jag = (0.05 if k % 2 else -0.012) * (i == 4) + 0.05 * (i >= 3) * abs(math.cos(a)) ** 2
                x = math.sin(a) * rx * s
                pts.append((x, y - jag - inner * 0.006, z + math.cos(a) * rz * s))
                arm = 0.45 * max(abs(math.sin(a)) - 0.55, 0) / 0.45 * (i / 4) ** 1.5
                bones.append({'chest': 1 - arm, ('upper_l' if x > 0 else 'upper_r'): arm} if i else {'chest': 0.6, 'head': 0.4})
    for inner in (0, 1):
        for i in range(4):
            for k in range(n):
                j = (k + 1) % n
                q = inner * 5 * n + i * n
                f = [(q + k, q + n + k, q + n + j), (q + k, q + n + j, q + j)]
                faces += [t[::-1] for t in f] if inner else f
                c = shade(WINE, 0.6) if inner else shade(CRIMSON, 1.05 - 0.05 * i)
                rgb += [[c] * 3, [tuple(x * 0.92 for x in c)] * 3]
    for k in range(n):
        j = (k + 1) % n
        faces.append((4 * n + k, 9 * n + k, 9 * n + j, 4 * n + j))
        rgb.append([GOLD] * 4)
    b.sew((pts, faces, rgb, bones))
    at = place((0, 1.985, 0.178), (1, 0, 0), (0, 1, -0.45))
    b.sew(slab([(0, 0.075), (0.05, 0.0), (0, -0.1), (-0.05, 0.0)], 0.01, at, GOLD, {'chest': 1.0}, BRASS, 0.026))
    b.sew(slab([(0, 0.036), (0.022, 0.0), (0, -0.046), (-0.022, 0.0)], 0.03, at, tint('ff3a50'), {'chest': 1.0}, None, 0.012))


def cloak(b):
    """One layer with folds between the bones, and a hem in long torn points. The shader darkens the inside."""
    wide, tall = COLS * 2 - 1, ROWS * 2 - 1
    hem = [0.05, 0.3, -0.02, 0.2, 0.02, 0.34, 0.0, 0.16, 0.06, 0.38, 0.1]
    pts, bones, faces, rgb = [], [], [], []
    for i in range(tall):
        for k in range(wide):
            c, r = k / 2, i / 2
            p = cloak_at(c, r)
            v = i / (tall - 1)
            p.z += (-0.055 if k % 2 else 0.02) * v ** 0.7
            p.y -= (hem[k] - 0.1) * (i == tall - 1) + hem[k] * 0.25 * (i == tall - 2)
            w = {}
            for cc in {math.floor(c), math.ceil(c)}:
                for rr in {math.floor(r), math.ceil(r)}:
                    w[f'cloak{cc}{rr}'] = (1.0 if c == int(c) else 0.5) * (1.0 if r == int(r) else 0.5)
            pts.append(p)
            bones.append(w)
    for i in range(tall - 1):
        for k in range(wide - 1):
            q = i * wide + k
            f = [(q, q + 1, q + wide), (q + 1, q + wide + 1, q + wide)] if k % 2 else [(q, q + 1, q + wide + 1), (q, q + wide + 1, q + wide)]
            faces += [t[::-1] for t in f]
            v = i / (tall - 2)
            base = tuple(x + (y - x) * (0.05 + 0.5 * v) for x, y in zip(CRIMSON, WINE))
            c = shade(base, 1.25 if k % 2 else 0.85, 0.06)
            rgb += [[c] * 3, [tuple(x * 0.95 for x in c)] * 3]
    b.sew((pts, faces, rgb, bones))


def gunblade():
    """The handle runs along y with the palm at the origin. The edge looks to +z, the barrel lies on the back."""
    b = Cloth()
    W = {}
    flat = place((0, 0, 0), (0, 0, 1), (0, 1, 0))
    bar = lambda table, sides, colour, z=0.0, **m: b.sew(loft([((0, y, z + dz), (rx, 0, 0), (0, 0, rz), W) for y, rx, rz, dz in table], sides, colour, **m))
    bar([(-0.4, 0.03, 0.034, 0), (-0.385, 0.044, 0.05, 0), (-0.33, 0.04, 0.046, 0), (-0.31, 0.026, 0.03, 0)], 6, GOLD)
    bar([(-0.32, 0.023, 0.028, 0), (-0.1, 0.026, 0.032, 0), (0.1, 0.024, 0.03, 0), (0.16, 0.026, 0.034, 0)], 6, lambda i, k: LEATHER if (i + k) % 2 else WINE)
    for y in (-0.24, -0.13, 0.085):
        bar([(y - 0.012, 0.028, 0.034, 0), (y, 0.033, 0.039, 0), (y + 0.012, 0.028, 0.034, 0)], 6, BRASS)
    b.sew(slab([(0.24, 0.1), (0.27, 0.16), (0.2, 0.22), (-0.13, 0.23), (-0.2, 0.18), (-0.16, 0.12), (0.02, 0.13)], 0.045, flat, GOLD, W, BRASS, 0.012))
    b.sew(slab([(0.035, 0.07), (0.1, 0.02), (0.12, 0.08), (0.1, 0.12), (0.05, 0.12)], 0.008, flat, IRON, W))
    b.sew(slab([(-0.12, 0.2), (0.17, 0.2), (0.17, 0.52), (-0.12, 0.52)], 0.056, flat, IRON, W, COAT2, 0.008))
    bar([(0.25, 0.06, 0.06, 0), (0.265, 0.094, 0.094, 0), (0.43, 0.094, 0.094, 0), (0.45, 0.06, 0.06, 0)], 8, lambda i, k: STEEL if i == 1 and k % 2 else BRASS, z=-0.045)
    long = [(0.075, 0.5), (0.15, 0.42), (0.25, 0.56), (0.3, 0.9), (0.31, 1.35), (0.27, 1.72), (0.02, 2.06), (-0.03, 1.72), (-0.02, 1.3), (-0.02, 0.5)]
    n = len(long)
    inner = [(0.0, 0.52), (0.11, 0.55), (0.17, 0.62), (0.2, 0.9), (0.205, 1.35), (0.18, 1.62), (0.03, 1.88), (-0.02, 1.7), (-0.012, 1.3), (-0.012, 0.52)]
    pts = [flat @ Vector((x, y, 0)) for x, y in long] + [flat @ Vector((x, y, s * 0.03)) for s in (1, -1) for x, y in inner]
    faces, rgb = [], []
    for k in range(n):
        j = (k + 1) % n
        c = EDGE if k in (1, 2, 3, 4, 5) else STEEL
        faces += [(k, j, n + j, n + k), (j, k, 2 * n + k, 2 * n + j)]
        rgb += [[shade(c, 1.0, 0.03)] * 4] * 2
    for s, base in ((1, n), (-1, 2 * n)):
        for q, tone in (((0, 1, 2, 9), 0.95), ((2, 3, 8, 9), 0.86), ((3, 4, 7, 8), 1.0), ((4, 5, 6, 7), 0.9)):
            f = tuple(base + k for k in q)
            faces.append(f if s > 0 else f[::-1])
            rgb.append([shade(STEEL, tone, 0.02)] * 4)
    b.sew((pts, faces, rgb, [W] * len(pts)))
    for s in (1, -1):
        b.sew(slab([(0.04, 0.58), (0.1, 0.6), (0.115, 1.22), (0.075, 1.42), (0.04, 1.2)], 0.006, flat @ Matrix.Translation((0, 0, 0.032 * s)), CRIMSON, W, WINE))
    bar([(0.42, 0.055, 0.058, 0), (0.6, 0.05, 0.052, 0), (1.14, 0.046, 0.048, 0)], 8, IRON, z=-0.085)
    for y in (0.62, 0.86):
        bar([(y - 0.03, 0.054, 0.058, 0), (y - 0.02, 0.066, 0.07, 0), (y + 0.02, 0.066, 0.07, 0), (y + 0.03, 0.054, 0.058, 0)], 8, GOLD, z=-0.085)
    bar([(1.08, 0.05, 0.054, 0), (1.1, 0.078, 0.084, 0), (1.3, 0.078, 0.084, 0), (1.32, 0.05, 0.054, 0), (1.22, 0.044, 0.048, 0)], 8, lambda i, k: tint('120e18') if i > 2 else (GOLD if i == 0 else IRON), z=-0.085, caps=(True, True))
    for y in (1.15, 1.24):
        for s in (1, -1):
            b.sew(slab([(-0.05, -0.02), (0.05, -0.02), (0.05, 0.02), (-0.05, 0.02)], 0.004, place((0.076 * s, y, -0.085), (0, 0, 1), (0, 1, 0)), tint('120e18'), W))
    return b


def dress():
    body, cape = Cloth(), Cloth()
    for part in (torso, skirt, legs, arms, head, hair, hood, mantle):
        part(body)
    cloak(cape)
    return body, cape


def skeleton_():
    data = bpy.data.armatures.new('Rig')
    ob = bpy.data.objects.new('Rig', data)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode='EDIT')
    for name, (a, z) in JOINTS.items():
        bone = data.edit_bones.new(name)
        bone.head, bone.tail = Vector(a), Vector(z)
    bpy.ops.object.mode_set(mode='OBJECT')
    return ob


def dressed_(bits, name, rigged):
    ob = bits.mesh(name)
    groups = {n: ob.vertex_groups.new(name=n) for n in JOINTS}
    for v, row in enumerate(bits.bones):
        for bone, w in row.items():
            if w > 0:
                groups[bone].add([v], w, 'REPLACE')
    ob.parent = rigged
    ob.modifiers.new('rig', 'ARMATURE').object = rigged
    return ob


def look(path):
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sh = sc.display.shading
    sh.light, sh.color_type, sh.show_cavity, sh.show_shadows, sh.show_object_outline = 'STUDIO', 'VERTEX', True, True, True
    sh.background_type, sh.background_color = 'VIEWPORT', (0.62, 0.62, 0.66)
    sc.view_settings.view_transform = 'Standard'
    sc.render.resolution_x, sc.render.resolution_y = 560, 900
    cam = bpy.data.cameras.new('c')
    cam.type, cam.ortho_scale = 'ORTHO', 3.0
    co = bpy.data.objects.new('c', cam)
    bpy.context.collection.objects.link(co)
    sc.camera = co
    if 'face' in args:
        cam.ortho_scale = 0.75
    views = {'front': (0, 2.32, 9), 'quarter': (5, 3.0, 7), 'side': (9, 2.32, 0), 'back': (-3, 6, -8)} if 'face' in args else {'front': (0, 1.35, 9), 'quarter': (6, 3.0, 7), 'side': (9, 1.35, 0), 'back': (-3, 6, -8)}
    for name, at in views.items():
        z = (Vector(at) - Vector((0, 2.32 if 'face' in args else 1.3, 0))).normalized()
        x = Vector((0, 1, 0)).cross(z).normalized()
        y = z.cross(x)
        co.matrix_world = Matrix(((x[0], y[0], z[0], at[0]), (x[1], y[1], z[1], at[1]), (x[2], y[2], z[2], at[2]), (0, 0, 0, 1)))
        sc.render.filepath = f'{path}/look_{name}.png'
        bpy.ops.render.render(write_still=True)


args = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
body, cape = dress()
rigged = skeleton_()
keep = [rigged, dressed_(body, 'Body', rigged), dressed_(cape, 'Cloak', rigged), gunblade().mesh('Blade')]
if 'look' in args:
    for ob in keep[1:]:
        ob.data.shade_flat()
    keep[3].matrix_world = Matrix.Translation((-PALM.x, PALM.y, PALM.z)) @ Matrix.Rotation(math.radians(110), 4, 'X') if 'held' in args else Matrix.Translation((-1.0, 0.45, 0)) @ Matrix.Rotation(math.radians(90), 4, 'Y')
    look(args[0])
else:
    bpy.ops.object.select_all(action='DESELECT')
    for ob in keep:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f'{args[0]}/hero.glb', use_selection=True, export_yup=False, export_materials='NONE', export_texcoords=False, export_vertex_color='ACTIVE', export_active_vertex_color_when_no_material=True, export_animations=False, export_apply=False)
print('BUILT', [(o.name, len(o.data.polygons)) for o in keep if o.type == 'MESH'])
