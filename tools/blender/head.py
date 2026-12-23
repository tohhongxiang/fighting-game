import math, os, random, sys
import bpy, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from sculpt import *

HINGE = V(0, -0.1, -0.3)
KINDS = {
    'Fire': dict(long=0.0, wide=1.14, brow=1.3, beak=1.0, eyes=1, gaunt=0.0, scale=0.52),
    'Cold': dict(long=0.3, wide=0.9, brow=0.8, beak=1.7, eyes=1, gaunt=0.0, scale=0.46),
    'Lightning': dict(long=-0.2, wide=1.16, brow=1.1, beak=0.7, eyes=1, gaunt=0.0, scale=0.5),
    'Acid': dict(long=0.05, wide=1.02, brow=1.25, beak=0.6, eyes=1, gaunt=1.0, scale=0.42),
    'Poison': dict(long=0.42, wide=0.96, brow=0.95, beak=0.6, eyes=2, gaunt=0.0, scale=0.44),
    'Crown': dict(long=0.15, wide=1.2, brow=1.45, beak=1.3, eyes=2, gaunt=0.0, scale=0.56),
}
EYES = [((0.6, 0.5, 0.68), 0.17), ((0.79, 0.6, 0.06), 0.1)]
TRIS, JAW_TRIS = 820, 460


def wave(z):
    return 0.1 * np.sin(z * 3.7 + 0.9) * smooth(0.2, 0.9, z)


def skull(k, step):
    L, W, B = 2.35 + k['long'], k['wide'], k['brow']
    f = Field((-1.75, -1.15, -2.05), (1.75, 1.75, 3.35 + k['long']), step)
    f.add(f.ball((0, 0.3, -0.45), (0.74 * W, 0.52, 0.85)))
    f.add(f.ball((0, 0.08, -0.64), (0.78, 0.68, 0.74)), 0.25)
    f.add(f.ball((0.78 * W, 0.0, -0.5), (0.42, 0.46, 0.66)), 0.2)
    f.add(f.cone((0, 0.26, 0.2), (0, 0.06, L), 0.52, 0.25, (1.0, 0.95, 1)), 0.22)
    f.add(f.cone((0.4 * W, 0.0, 0.2), (0.2, -0.02, L - 0.05), 0.34, 0.2), 0.16)
    f.add(f.cone((0, 0.74, 0.0), (0, 0.4, L - 0.25), 0.17, 0.1), 0.2)
    f.add(f.ball((0, 0.08, L + 0.08), (0.3, 0.27, 0.32)), 0.12)
    f.add(f.cone((0, 0.08, L + 0.2), (0, -0.3 - 0.16 * k['beak'], L + 0.3 + 0.12 * k['beak']), 0.2, 0.03), 0.1)
    f.add(f.cone((0, 0.36, L - 0.1), (0, 0.5, L - 0.42), 0.09, 0.02), 0.08)
    f.add(f.ball((0.17, 0.3, L - 0.02), (0.13, 0.12, 0.2)), 0.08)
    f.cut(f.cone((0.12, 0.44, L + 0.16), (0.3, 0.3, L - 0.08), 0.08, 0.14), 0.04)
    f.add(f.cone((0.5 * W, 0.12, 1.25), (0.94 * W, 0.12, -0.2), 0.1, 0.24), 0.16)
    f.cut(f.ball((0.74 * W, 0.44, 0.68), (0.24, 0.2, 0.36)), 0.1)
    if k['eyes'] > 1:
        f.cut(f.ball((0.86 * W, 0.6, 0.02), (0.16, 0.13, 0.2)), 0.07)
    f.add(f.cone((0.2, 0.52, 1.42), (0.66 * W, 0.76, 0.55), 0.07, 0.16 * B, (1, 0.75, 1)), 0.1)
    f.add(f.cone((0.66 * W, 0.76, 0.55), (1.02 * W, 1.06 + 0.1 * B, -0.95), 0.17 * B, 0.03, (1, 0.7, 1)), 0.07)
    f.add(f.cone((0.52, 0.62, 0.92), (0.88 * W, 0.68, 0.3), 0.07, 0.09, (1, 0.55, 1)), 0.05)
    f.add(f.cone((0.72 * W, 0.7, 0.62), (0.98 * W, 0.8, 0.95), 0.1 * B, 0.015, (1, 0.7, 1)), 0.05)
    f.add(f.cone((0.86 * W, 0.2, 0.1), (1.2 * W, 0.34, -0.75), 0.14, 0.02), 0.08)
    f.cut(f.cone((0.62, 0.3, 1.2), (0.44, 0.2, L - 0.4), 0.13, 0.1), 0.16)
    if k['gaunt']:
        f.cut(f.ball((0.98, 0.02, 0.35), (0.3, 0.3, 0.75)), 0.12)
        f.cut(f.ball((0.26, 0.42, L - 0.1), (0.13, 0.12, 0.3)), 0.06)
    x, y, z = f.p(True)
    lip = -0.17 + wave(z) + 0.1 * smooth(0.0, -0.5, z)
    f.cut(np.maximum(y - lip, -(z + 0.32)) , 0.05)
    f.cut(f.cone((0, -0.18, -0.1), (0, -0.2, L - 0.15), 0.4 * W, 0.14, (1, 0.75, 1)), 0.07)
    return f


def jaw(k, step):
    L, W = 2.12 + k['long'], k['wide']
    f = Field((-1.4, -1.2, -1.15), (1.4, 0.7, 2.95 + k['long']), step)
    f.add(f.cone((0.76 * W, -0.16, -0.3), (0.28, -0.24, L), 0.29, 0.17))
    f.add(f.ball((0, -0.28, L + 0.02), (0.33, 0.24, 0.32)), 0.14)
    f.add(f.cone((0, -0.42, 0.0), (0, -0.34, L - 0.2), 0.4, 0.2, (1.25, 0.6, 1)), 0.2)
    f.add(f.cone((0, -0.42, -0.8), (0, -0.44, 0.1), 0.42, 0.42, (1.3, 0.8, 1)), 0.2)
    f.add(f.cone((0.62 * W, -0.42, -0.35), (0.3, -0.52, 1.1), 0.2, 0.08), 0.14)
    f.cut(f.cone((0, 0.12, 0.0), (0, 0.02, L - 0.1), 0.42 * W, 0.16, (1.05, 0.95, 1)), 0.07)
    x, y, z = f.p(True)
    f.cut(np.maximum((-0.04 + 0.6 * wave(z)) - y, -(z - 0.12)), 0.05)
    return f



def nostril(bits, seen, side, L):
    """A dark slanted slit on the snout, with a raised plate behind it."""
    at, n = seen.hit((0, 0.1, L + 0.1), (0.85 * side, 1, 0.45))
    along = Vector((0.35 * side, 0.1, -1))
    along = (along - n * along.dot(n)).normalized()
    across = along.cross(n)
    at = at + n * 0.05
    pts = [at - along * 0.14, at + across * 0.09, at + along * 0.2, at - across * 0.09]
    bits.put((pts, [(0, 1, 2, 3), (3, 2, 1, 0)], [[(0.0, SKIN, 0.0)] * 4] * 2))
    bits.put(plate(at + along * 0.2, n, along, 0.4, 0.3, 0.2, 0.3, 0.7))


def hide(kind, k, lower, step):
    """The sculpted head as facets, with rows of armour plates on top."""
    ob = low_copy((jaw if lower else skull)(k, step).mesh('high'), JAW_TRIS if lower else TRIS)
    seen, bits, W = Surface(ob), Bits(), k['wide']

    def colour(c, n):
        inside = c.y > -0.75 and c.z > -0.25 and abs(c.x) < 0.6 and (n.y > 0.35 if lower else n.y < -0.4)
        shade = 0.42 + 0.3 * n.y + 0.12 * math.sin(c.x * 9 + c.z * 7) + 0.1 * n.z
        if inside:
            return (0.12, SKIN, 0.06)
        if lower and n.y < -0.45:
            return (shade + 0.35, BELLY, 0.0)
        socket = min((c - Vector((math.copysign(e[0], c.x), e[1], e[2]))).length - r for e, r in EYES[:k['eyes']])
        return (min(max(shade * float(smooth(0.0, 0.3, socket)), 0.02), 1), SKIN, 0.0)

    bits.skin(ob, colour)
    clear = lambda q: all((q - Vector((math.copysign(e[0], q.x), e[1], e[2]))).length > r * 1.75 for e, r in EYES[:k['eyes']])
    L, s = 2.35 + k['long'], k['scale']
    if lower:
        shingles(bits, seen, (0, -0.3, L - 0.35), (0, -0.3, -0.75), 7, (1.35, 2.35, 2), s * 0.75, keep=lambda q: q.y < -0.2, grow=1.35, shade=0.5)
        shingles(bits, seen, (0, -0.3, L - 0.35), (0, -0.3, -0.75), 7, (-2.35, -1.35, 2), s * 0.75, keep=lambda q: q.y < -0.2, grow=1.35, shade=0.5)
        return bits
    shingles(bits, seen, (0, 0.12, L - 0.15), (0, 0.25, -1.35), 10, (-1.0, 1.0, 4), s * 0.62, keep=lambda q: clear(q) and q.y > 0.2, grow=2.0, shade=0.62, lift=0.3)
    for w in (1, -1):
        nostril(bits, seen, w, L)
        shingles(bits, seen, (0, 0.02, L + 0.05), (0, 0.06, 0.95), 5, tuple(sorted((1.3 * w, 1.62 * w))) + (1,), s * 0.6, grow=1.35, shade=0.7, lift=0.22)
        shingles(bits, seen, (0, 0.1, 0.75), (0, 0.05, -1.25), 6, tuple(sorted((1.05 * w, 1.85 * w))) + (3,), s * 0.72, keep=lambda q: clear(q) and q.y > -0.12, grow=1.5, shade=0.5, lift=0.34)
        for i, (z, y, x, l) in enumerate(((1.25, 0.6, 0.36, 0.62), (0.95, 0.72, 0.52, 0.72), (0.55, 0.84, 0.68, 0.86), (0.1, 0.95, 0.82, 0.98))):
            bits.put(plate((x * W * w, y, z), (0.55 * w, 0.75, 0.25), (0.35 * w, 0.28, -1), l * k['brow'] ** 0.5, 0.42 * k['brow'], 0.24, 0.34, 0.85))
    return bits


def tooth(at, way, long, thick, bend=0.18):
    a, w = Vector(at), Vector(way).normalized()
    back = Vector((0, 0, -1))
    return tube(curve([a - w * 0.18, a + w * long * 0.4, a + w * long + back * long * bend], 4), lambda u: thick * (1 - u) ** 0.7 + 0.004, 5)


def teeth_up(k):
    L, W, b, r = 2.35 + k['long'], k['wide'], Bits(), random.Random(3)
    for i in range(8):
        u = i / 7
        z = 0.3 + u * (L - 0.25)
        x = (0.66 * (1 - u) + 0.17 * u) * W ** (1 - u) * (1 - 0.12 * u)
        big = {6: 2.5, 5: 1.2, 3: 1.6, 1: 1.2}.get(i, 0.85 + 0.3 * r.random())
        b.put(tooth((x, -0.12 + 0.07 * math.sin(z * 4.1 + 0.6), z), (0.18 - 0.1 * u, -1, 0.1 * r.uniform(-1, 1.5)), 0.3 * big, 0.075 * big ** 0.5), True)
    return b


def teeth_low(k):
    L, W, b, r = 2.12 + k['long'], k['wide'], Bits(), random.Random(5)
    for i in range(7):
        u = i / 6
        z = 0.38 + u * (L - 0.35)
        x = (0.6 * (1 - u) + 0.16 * u) * W ** (1 - u)
        big = {5: 2.2, 3: 1.4}.get(i, 0.8 + 0.3 * r.random())
        b.put(tooth((x, -0.05 + 0.04 * math.sin(z * 4.1 + 0.6), z), (0.14, 1, 0.12 * r.uniform(-1, 1)), 0.28 * big, 0.07 * big ** 0.5), True)
    return b


def spread(centre, tips):
    """Ribs of a frill: each one leaves the cheek, bends outward and ends in a free spike."""
    c = Vector(centre)
    return [[c + Vector((0, 0.12 * (len(tips) / 2 - i), 0)), c.lerp(Vector(t), 0.55) + Vector((0.1, 0, 0.18)), Vector(t)] for i, t in enumerate(tips)]


def crest(spots):
    return [[(0, y, z), (0, y + 0.55 * h, z - 0.18 * h), (0, y + h, z - lean * h)] for z, y, h, lean in spots]


FRILLS = {
    'Fire': [spread((0.8, 0.25, -0.75), [(1.5, 1.75, -1.7), (2.3, 1.2, -1.6), (2.65, 0.45, -1.5), (2.4, -0.4, -1.4), (1.75, -1.05, -1.2)])],
    'Cold': [spread((0.7, 0.2, -0.8), [(1.25, 1.2, -2.3), (1.7, 0.5, -2.5), (1.6, -0.3, -2.3)])],
    'Lightning': [spread((0.85, 0.35, -0.5), [(2.0, 1.9, -1.0), (2.75, 1.2, -1.0), (2.9, 0.35, -1.0), (2.45, -0.4, -0.9)])],
    'Acid': [],
    'Poison': [spread((0.75, 0.0, -0.8), [(1.7, 0.7, -1.9), (2.0, 0.0, -1.8), (1.7, -0.75, -1.6)])],
    'Crown': [spread((0.85, 0.25, -0.85), [(1.35, 2.0, -2.0), (2.2, 1.55, -1.9), (2.8, 0.8, -1.8), (2.85, 0.0, -1.7), (2.4, -0.8, -1.5), (1.65, -1.35, -1.3)])],
}
CRESTS = {
    'Acid': crest([(0.35, 0.8, 0.7, 0.5), (-0.15, 0.85, 1.5, 0.45), (-0.7, 0.75, 1.95, 0.5), (-1.25, 0.6, 1.8, 0.6), (-1.75, 0.45, 1.3, 0.8)]),
    'Poison': crest([(1.3, 0.55, 0.45, 0.6), (0.7, 0.75, 0.95, 0.6), (0.05, 0.85, 1.35, 0.65), (-0.6, 0.75, 1.5, 0.75), (-1.2, 0.6, 1.25, 0.9)]),
    'Cold': crest([(0.2, 0.82, 0.8, 1.0), (-0.45, 0.85, 1.35, 1.1), (-1.1, 0.65, 1.3, 1.3)]),
}


def web(kind):
    b = Bits()
    for ribs in FRILLS[kind]:
        b.put(fan(ribs, 0.4), True)
    if kind in CRESTS:
        b.put(fan(CRESTS[kind], 0.32))
    return b


def ornaments(kind, k):
    b = Bits()
    for ribs in FRILLS[kind]:
        for rib in ribs:
            b.put(horn(rib + [Vector(rib[2]) + (Vector(rib[2]) - Vector(rib[1])) * 0.22], 0.1, 6, 5), True)
    for rib in CRESTS.get(kind, []):
        b.put(horn(rib + [Vector(rib[2]) + (Vector(rib[2]) - Vector(rib[1])) * 0.2], 0.1, 6, 5))
    if kind == 'Fire':
        b.put(horn([(0.5, 0.6, -0.2), (0.78, 1.35, -0.75), (1.0, 1.95, -1.9), (0.8, 2.15, -3.1)], 0.36, 9, 6, 0.12), True)
        b.put(horn([(0.82, 0.45, -0.5), (1.4, 0.75, -1.3), (1.6, 1.15, -2.2)], 0.2, 7), True)
        b.put(horn([(0, 0.35, 1.95), (0, 0.8, 1.95), (0, 1.0, 1.6)], 0.17, 5))
        b.put(horn([(0, 0.6, 1.3), (0, 0.95, 1.2), (0, 1.12, 0.85)], 0.16, 5))
    if kind == 'Cold':
        for i, (x, y, z, l) in enumerate(((0.35, 0.7, 0.0, 1.5), (0.6, 0.72, -0.2, 1.8), (0.82, 0.5, -0.4, 1.7), (0.85, 0.15, -0.5, 1.3))):
            b.put(horn([(x, y, z), (x * 1.35, y + 0.34 * l, z - 0.55 * l), (x * 1.45, y + 0.42 * l, z - 1.25 * l)], 0.17, 6, 4), True)
        b.put(horn([(0, 0.4, 1.6), (0, 0.72, 1.35), (0, 0.8, 0.85)], 0.12, 5, 4))
    if kind == 'Lightning':
        b.put(horn([(0, 0.2, 1.5), (0, 0.95, 1.75), (0, 1.75, 2.15), (0, 2.45, 2.95)], 0.33, 9, 6, 0.1))
        b.put(horn([(0.52, 0.72, 0.15), (0.75, 1.3, -0.2), (0.75, 1.85, -0.9)], 0.2, 7), True)
        b.put(horn([(0.22, 0.75, -0.3), (0.3, 1.25, -0.7), (0.3, 1.5, -1.3)], 0.16, 6), True)
    if kind == 'Acid':
        b.put(horn([(0.55, 0.62, -0.45), (1.15, 1.15, -1.0), (1.8, 0.85, -1.05), (2.0, 0.0, -0.45), (1.75, -0.62, 0.4), (1.4, -0.6, 1.25)], 0.34, 13, 6, 0.24), True)
        b.put(horn([(0.72, 0.5, 0.35), (1.0, 0.85, 0.3), (1.12, 1.15, 0.0)], 0.13, 5), True)
    if kind == 'Poison':
        for i, (x, y, z, l) in enumerate(((0.5, 0.75, 0.5, 0.6), (0.66, 0.8, 0.05, 0.95), (0.7, 0.65, -0.45, 1.25), (0.85, 0.3, -0.6, 0.9))):
            b.put(horn([(x, y, z), (x * 1.3, y + 0.5 * l, z - 0.25 * l), (x * 1.4, y + 0.8 * l, z - 0.9 * l)], 0.15, 6), True)
        b.put(horn([(0.3, -0.05, 2.3), (0.75, -0.3, 2.6), (1.0, -0.95, 2.35), (0.95, -1.6, 1.9)], 0.07, 8, 4), True)
    if kind == 'Crown':
        beam = [(0.5, 0.65, -0.3), (1.0, 1.6, -0.8), (1.55, 2.5, -0.95), (1.75, 3.5, -0.4)]
        b.put(horn(beam, 0.32, 9, 6, 0.08), True)
        for at, mid, tip, r in (((0.95, 1.5, -0.75), (1.1, 1.85, 0.0), (1.05, 2.5, 0.5), 0.17), ((1.4, 2.25, -0.95), (2.1, 2.6, -1.0), (2.45, 3.25, -0.7), 0.17), ((1.55, 2.5, -0.95), (1.45, 2.95, -1.5), (1.25, 3.6, -1.9), 0.15)):
            b.put(horn([at, mid, tip], r, 6), True)
        b.put(horn([(0.85, 0.45, -0.5), (1.55, 0.85, -1.1), (2.0, 1.0, -2.2)], 0.22, 7, 6, 0.1), True)
        b.put(horn([(0, 0.3, 1.75), (0, 0.95, 1.85), (0, 1.45, 2.3)], 0.2, 6))
        b.put(horn([(0, 0.65, 0.9), (0, 1.35, 0.7), (0, 1.8, 0.9)], 0.17, 6))
    return b


def beard(kind, k):
    b, L = Bits(), 2.12 + k['long']
    long = {'Fire': 0.9, 'Cold': 1.35, 'Lightning': 0.7, 'Acid': 0.6, 'Poison': 0.8, 'Crown': 1.2}[kind]
    for i in range(4):
        z = L - 0.25 - i * 0.5
        s = long * (1 - 0.14 * i)
        b.put(horn([(0.1 + 0.08 * i, -0.4, z), (0.2 + 0.1 * i, -0.4 - 0.5 * s, z - 0.08), (0.2 + 0.1 * i, -0.4 - 0.8 * s, z - 0.5 * s)], 0.13, 5, 5), True)
    for i in range(3):
        b.put(horn([(0.72 * k['wide'], -0.25, -0.35 + i * 0.45), (1.15, -0.5, -0.7 + i * 0.45), (1.3, -0.6, -1.25 + i * 0.4)], 0.13 - 0.015 * i, 5, 5), True)
    return b


def mouth(k, lower):
    """Gum, tongue and throat. Tone runs from 0 at the lips to 1 in the throat, where it glows."""
    L, W = 2.2 + k['long'], k['wide']
    pts, faces, tone = [], [], []
    n, m = 8, 5
    for i in range(n):
        u = i / (n - 1)
        z = L - 0.05 - u * (L + 0.55)
        half = (0.15 + 0.4 * u ** 0.8) * W
        for j in range(m):
            v = j / (m - 1) * 2 - 1
            y = (-0.24 - 0.13 * (1 - v * v)) if lower else (-0.13 + 0.2 * (1 - v * v) * (0.6 + 0.4 * u) + 0.012 * math.sin(i * 3.0))
            y += (-0.12 if lower else 0.16) * smooth(0.75, 1.0, u)
            pts.append(Vector((v * half, y, z)))
            tone.append(float(smooth(0.35, 1.0, u)))
    for i in range(n - 1):
        for j in range(m - 1):
            q = (i * m + j, i * m + j + 1, i * m + m + j + 1, i * m + m + j)
            faces.append(q if lower else q[::-1])
    b = Bits().put(toned(pts, faces, tone))
    if lower:
        for path, thick in (([(0, -0.2, -0.2), (0, -0.1, 0.6), (0, 0.02, 1.3), (0, -0.08, 1.9), (0, 0.04, 2.3)], 0.2), ([(0.02, 0.0, 2.2), (0.09, 0.06, 2.5), (0.22, 0.02, 2.8)], 0.06), ([(-0.02, 0.0, 2.2), (-0.09, 0.06, 2.5), (-0.22, 0.02, 2.8)], 0.06)):
            t = tube(curve(path, 7), lambda u: thick * (1 - u) ** 0.45 + 0.01, 5)
            b.put((t[0], t[1], [[tuple(0.45 * (1 - x) for x in c) for c in face] for face in t[2]]))
    return b


def eyes(k):
    b = Bits()
    for c, r in EYES[:k['eyes']]:
        c = Vector((c[0] * k['wide'] ** 0.5 - 0.035, c[1] - 0.01, c[2] - 0.02))
        pts, faces, tone = [], [], []
        out = Vector((0.86, 0.12, 0.5)).normalized()
        a = Vector((0, 1, 0)).cross(out).normalized()
        up = out.cross(a)
        for i in range(9):
            t = i / 8 * math.pi * 0.55
            for j in range(16):
                w = j / 16 * math.tau
                q = out * math.cos(t) + (a * math.cos(w) + up * math.sin(w)) * math.sin(t)
                pts.append(c + q * r)
                tone.append(abs(math.cos(w)) * math.sin(t))
            if i:
                for j in range(16):
                    o = (i - 1) * 16
                    faces.append((o + j, o + (j + 1) % 16, o + 16 + (j + 1) % 16, o + 16 + j)[::-1])
        b.put(toned(pts, faces, tone), True)
    return b


def parts(kind, k, step):
    """Each mesh of a head: geometry, material name, and whether it belongs to the lower jaw."""
    return [(hide(kind, k, False, step), 'Hide', False), (hide(kind, k, True, step), 'Hide', True), (teeth_up(k), 'Bone', False), (ornaments(kind, k), 'Horn', False), (teeth_low(k), 'Bone', True), (beard(kind, k), 'Horn', True), (mouth(k, False), 'Flesh', False), (mouth(k, True), 'Flesh', True), (eyes(k), 'Eyes', False), (web(kind), 'Web', False)]
