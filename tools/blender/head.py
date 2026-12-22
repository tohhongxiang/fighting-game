import math, os, sys
import bpy, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from sculpt import *

HINGE = V(0, -0.1, -0.3)
KINDS = {
    'Fang': dict(long=0.0, wide=1.0, brow=1.0, eyes=1, plates=1.0),
    'Marsh': dict(long=-0.25, wide=1.12, brow=0.75, eyes=2, plates=0.45),
    'Flame': dict(long=-0.05, wide=1.06, brow=1.1, eyes=1, plates=1.25),
    'Crown': dict(long=0.12, wide=1.1, brow=1.3, eyes=3, plates=1.4),
}
EYES = [((0.57, 0.49, 0.66), 0.135), ((0.77, 0.58, 0.04), 0.095), ((0.41, 0.75, 1.0), 0.07)]

RIBS = [[(0.95, 0.5 - i * 0.28, -0.75), (1.5 + 0.12 * math.sin(i * 2), 0.95 - i * 0.5, -1.0), (2.05 - 0.16 * i, 1.3 - i * 0.78, -0.85)] for i in range(4)]


def wave(z):
    return 0.1 * np.sin(z * 3.7 + 0.9) * smooth(0.2, 0.9, z)


def skull(k, step):
    L, W, B = 2.35 + k['long'], k['wide'], k['brow']
    f = Field((-1.75, -1.15, -2.05), (1.75, 1.75, 3.35 + k['long']), step)
    f.add(f.ball((0, 0.3, -0.45), (0.74 * W, 0.52, 0.85)))
    f.add(f.cone((0, 0.0, -1.75), (0, 0.18, -0.6), 0.66, 0.6), 0.25)
    f.add(f.ball((0.78 * W, 0.0, -0.5), (0.42, 0.46, 0.66)), 0.2)
    f.add(f.cone((0, 0.26, 0.2), (0, 0.06, L), 0.52, 0.25, (1.0, 0.95, 1)), 0.22)
    f.add(f.cone((0.4 * W, 0.0, 0.2), (0.2, -0.02, L - 0.05), 0.34, 0.2), 0.16)
    f.add(f.cone((0, 0.74, 0.0), (0, 0.4, L - 0.25), 0.17, 0.1), 0.2)
    f.add(f.ball((0, 0.08, L + 0.08), (0.3, 0.27, 0.32)), 0.12)
    f.add(f.cone((0, 0.05, L + 0.24), (0, -0.36, L + 0.4), 0.15, 0.03), 0.1)
    f.add(f.cone((0, 0.36, L - 0.1), (0, 0.5, L - 0.42), 0.09, 0.02), 0.08)
    f.add(f.ball((0.17, 0.3, L - 0.02), (0.13, 0.12, 0.2)), 0.08)
    f.cut(f.ball((0.23, 0.36, L + 0.1), (0.055, 0.06, 0.12)), 0.04)
    f.add(f.cone((0.5 * W, 0.12, 1.25), (0.94 * W, 0.12, -0.2), 0.1, 0.24), 0.16)
    f.cut(f.ball((0.74 * W, 0.44, 0.68), (0.24, 0.2, 0.36)), 0.1)
    if k['eyes'] > 1:
        f.cut(f.ball((0.86 * W, 0.6, 0.02), (0.16, 0.13, 0.2)), 0.07)
    if k['eyes'] > 2:
        f.cut(f.ball((0.46, 0.84, 1.0), (0.11, 0.09, 0.16)), 0.05)
    f.add(f.cone((0.2, 0.52, 1.42), (0.66 * W, 0.76, 0.55), 0.07, 0.16 * B, (1, 0.75, 1)), 0.1)
    f.add(f.cone((0.66 * W, 0.76, 0.55), (1.02 * W, 1.06 + 0.1 * B, -0.95), 0.17 * B, 0.03, (1, 0.7, 1)), 0.07)
    f.add(f.cone((0.52, 0.62, 0.92), (0.88 * W, 0.68, 0.3), 0.07, 0.09, (1, 0.55, 1)), 0.05)
    f.add(f.cone((0.72 * W, 0.7, 0.62), (0.98 * W, 0.8, 0.95), 0.1 * B, 0.015, (1, 0.7, 1)), 0.05)
    f.add(f.cone((0.86 * W, 0.2, 0.1), (1.2 * W, 0.34, -0.75), 0.14, 0.02), 0.08)
    f.cut(f.cone((0.62, 0.3, 1.2), (0.44, 0.2, L - 0.4), 0.13, 0.1), 0.16)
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


def dress(ob, k, kind, lower):
    """Displaces scales, plates, wrinkles and cracks, and paints the mask: shade, plate, glow."""
    p, n = coords(ob), normals(ob)
    ax = np.abs(p[:, 0])
    eye = np.min([np.linalg.norm(np.stack([ax, p[:, 1], p[:, 2]], 1) - V(*c), axis=1) - r for c, r in EYES[:k['eyes']]], 0)
    def size(q):
        qx = np.abs(q[:, 0])
        s = 0.072 + 0.05 * smooth(1.6, -0.6, q[:, 2])
        if lower:
            return s * (1 + 0.7 * smooth(-0.35, -0.6, q[:, 1]))
        ridge = smooth(0.55, 0.85, q[:, 1]) * smooth(1.9, 0.8, q[:, 2])
        lips = smooth(0.12, -0.1, q[:, 1]) * smooth(-0.2, 0.3, q[:, 2])
        near = np.linalg.norm(np.stack([qx, q[:, 1], q[:, 2]], 1) - V(*EYES[0][0]), axis=1)
        return s * (1 + 1.1 * ridge * k['plates'] + 0.3 * lips) * (1 - 0.45 * smooth(0.45, 0.2, near))
    def flow(q):
        return np.stack([0.35 * np.sign(q[:, 0]), 0.1 * np.ones(len(q)), -np.ones(len(q))], 1).astype(np.float32)
    s = scales(p, n, size, flow, seed=len(kind) + (7 if lower else 0))
    inside = (n[:, 1] < -0.35) & (p[:, 1] > -0.75) & (p[:, 2] > -0.25) & (ax < 0.62) if not lower else (n[:, 1] > 0.3) & (p[:, 2] > -0.1) & (ax < 0.55)
    skin = 1.0 - inside.astype(np.float32)
    ridge = smooth(0.62, 0.95, p[:, 1]) * smooth(1.9, 0.9, p[:, 2]) if not lower else smooth(-0.4, -0.65, p[:, 1])
    plate = np.clip(ridge * k['plates'], 0, 1) * skin
    rough = noise(p, 3.1, 1) * 0.5 + noise(p, 7.7, 2) * 0.3 + noise(p, 19.0, 3) * 0.2
    pits = noise(p, 26.0, 5)
    tilt = np.clip(s['along'], -1, 1) * s['dome']
    height = s['r'] * ((0.2 * s['dome'] + 0.2 * s['keel']) * (1 - 0.85 * plate) + (0.17 + 0.05 * plate) * tilt) * skin * (0.75 + 0.5 * s['tone'])
    if not lower:
        snarl = smooth(1.1, 1.5, p[:, 2]) * smooth(2.25, 1.9, p[:, 2]) * smooth(0.5, 0.3, p[:, 1]) * smooth(0.12, 0.25, ax) * skin
        height += 0.045 * np.sin((p[:, 2] * 1.0 - p[:, 1] * 1.3) * 26.0) * snarl
    crease = np.abs(noise(p, 2.6, 8) - 0.5)
    height += 0.05 * (rough - 0.5) * skin - 0.03 * smooth(0.05, 0.0, crease) * skin - 0.012 * smooth(0.6, 0.85, pits) * plate
    ribs = 0.02 * np.sin(p[:, 2] * 22.0) * inside
    place(ob, p + n * (height + ribs)[:, None])
    crack = smooth(0.16, 0.02, s['edge'])
    shade = np.clip(0.34 + 0.5 * s['dome'] + 0.16 * s['tone'] + 0.25 * s['keel'] * skin + 0.25 * (rough - 0.5), 0, 1)
    throat = smooth(0.35, -0.55, p[:, 1]) * smooth(1.4, -0.4, p[:, 2])
    veins = smooth(0.035, 0.0, crease)
    glow = np.clip(crack * throat * smooth(0.35, 0.65, noise(p, 1.7, 4)) + 0.8 * veins * smooth(0.5, 0.75, noise(p, 1.3, 9)), 0, 1) * skin
    glow = np.maximum(glow, smooth(0.1, 0.0, eye) * 0.35)
    paint(ob, 'mask', np.stack([np.where(inside, 0.4 + 0.3 * rough, shade), plate, glow], 1))


def tooth(at, way, long, thick, bend=0.18):
    a, w = Vector(at), Vector(way).normalized()
    back = Vector((0, 0, -1))
    path = curve([a - w * 0.08, a + w * long * 0.35, a + w * long * 0.75 + back * long * bend * 0.5, a + w * long + back * long * bend], 7)
    return tube(path, lambda u: thick * (1 - u) ** 0.7 * (0.85 + 0.3 * math.sin(math.pi * min(u * 2, 1))) + 0.004, 7)


def horn(points, thick, n=14, sides=9, rings=0.16, count=9):
    return tube(curve(points, n), lambda u: thick * (1 - u) ** 0.8 + 0.008, sides, rings, count)


def teeth_up(k):
    L, W, b, r = 2.35 + k['long'], k['wide'], Bits(), random.Random(3)
    for i in range(11):
        u = i / 10
        z = 0.3 + u * (L - 0.25)
        x = (0.66 * (1 - u) + 0.17 * u) * W ** (1 - u) * (1 - 0.12 * u)
        big = {9: 2.1, 8: 1.25, 5: 1.35, 2: 1.2}.get(i, 0.8 + 0.25 * r.random())
        b.put(tooth((x, -0.12 + 0.07 * math.sin(z * 4.1 + 0.6), z), (0.16 - 0.1 * u, -1, 0.1 * r.uniform(-1, 1.5)), 0.27 * big, 0.052 * big ** 0.55), True)
    b.put(tooth((0.06, -0.14, L + 0.22), (0.05, -1, 0.15), 0.21, 0.045), True)
    return b


def teeth_low(k):
    L, W, b, r = 2.12 + k['long'], k['wide'], Bits(), random.Random(5)
    for i in range(10):
        u = i / 9
        z = 0.38 + u * (L - 0.35)
        x = (0.6 * (1 - u) + 0.16 * u) * W ** (1 - u)
        big = {8: 1.9, 6: 1.15, 3: 1.25}.get(i, 0.75 + 0.25 * r.random())
        b.put(tooth((x, -0.05 + 0.04 * math.sin(z * 4.1 + 0.6), z), (0.12, 1, 0.12 * r.uniform(-1, 1)), 0.25 * big, 0.048 * big ** 0.55), True)
    return b


def ornaments(kind, k):
    W, b = k['wide'], Bits()
    if kind == 'Fang':
        b.put(tooth((0.4, -0.05, 1.72), (0.1, -1, 0.12), 1.35, 0.12, 0.3), True)
        b.put(horn([(0.58, 0.35, -0.35), (0.95, 1.15, -0.72), (1.32, 1.68, -0.45), (1.38, 1.9, 0.25), (1.22, 1.92, 0.95)], 0.23), True)
        b.put(horn([(0.75, 0.55, -0.6), (1.2, 0.8, -1.2), (1.55, 0.78, -2.0)], 0.15), True)
        b.put(horn([(0, 0.4, 1.5), (0, 0.85, 1.6), (0, 1.15, 1.95)], 0.12, 9), False)
    if kind == 'Marsh':
        b.put(horn([(0.5, 0.45, -0.1), (0.88, 1.12, -0.95), (1.0, 1.08, -1.9)], 0.15), True)
        for i in range(4):
            b.put(horn(RIBS[i], 0.075, 10, 6, 0.0), True)
        b.put(horn([(0.3, -0.05, 2.0), (0.7, -0.3, 2.3), (0.95, -0.9, 2.1), (1.0, -1.5, 1.7)], 0.05, 12, 6, 0.0), True)
    if kind == 'Flame':
        for x, y, z, l in ((0.0, 0.95, -0.2, 1.9), (0.42, 0.98, -0.35, 1.7), (0.78, 0.9, -0.5, 1.4), (1.02, 0.55, -0.7, 1.1)):
            b.put(horn([(x * 0.75, y - 0.6, z + 0.12), (x * 1.25, y + 0.42 * l, z - 0.45 * l), (x * 1.5, y + 0.6 * l, z - 1.15 * l)], 0.15), x > 0)
        for i in range(3):
            b.put(horn([(0, 0.78 - i * 0.12, 0.55 + i * 0.55), (0, 1.08 - i * 0.12, 0.45 + i * 0.55), (0, 1.25 - i * 0.14, 0.2 + i * 0.55)], 0.09, 7), False)
    if kind == 'Crown':
        for i, (x, y, z, l) in enumerate(((0.3, 1.0, -0.35, 1.0), (0.72, 1.05, -0.45, 1.25), (1.02, 0.85, -0.65, 1.15), (1.12, 0.45, -0.8, 0.95))):
            b.put(horn([(x * 0.7, y - 0.65, z + 0.15), (x * 1.35, y + 0.35 * l, z - 0.42 * l), (x * 1.75, y + 0.72 * l, z - 0.62 * l), (x * 1.9, y + 1.0 * l, z - 0.35 * l), (x * 1.8, y + 1.12 * l, z + 0.05 * l)], 0.2 - 0.02 * i, 18), True)
        b.put(horn([(0, 0.5, 0.95), (0, 1.15, 0.95), (0, 1.55, 1.3)], 0.15, 9), False)
        b.put(tooth((0.4, -0.05, 1.8), (0.14, -1, 0.1), 0.85, 0.1, 0.3), True)
    return b


def beard(kind, k):
    b = Bits()
    n = {'Fang': 2, 'Marsh': 1, 'Flame': 3, 'Crown': 5}[kind]
    for i in range(n):
        z = 1.9 - i * 0.42
        b.put(horn([(0.12 + 0.05 * i, -0.35, z), (0.22 + 0.05 * i, -0.75, z - 0.1), (0.2 + 0.05 * i, -1.0 - 0.04 * i, z - 0.4)], 0.075, 7, 6, 0.0), True)
    for i in range(3):
        b.put(horn([(0.72 * k['wide'], -0.2, -0.3 + i * 0.35), (1.15, -0.42, -0.6 + i * 0.35), (1.3, -0.5, -1.05 + i * 0.35)], 0.085 - 0.012 * i, 8, 6, 0.0), True)
    return b


def web(kind):
    """The hood of the marsh head: skin between the four ribs."""
    ribs = []
    for i in range(4):
        ribs.append(curve(RIBS[i], 9))
    pts, faces, tone = [], [], []
    for a, c in zip(ribs, ribs[1:]):
        base = len(pts)
        for i in range(9):
            for j in range(7):
                u = j / 6
                sag = math.sin(math.pi * u)
                q = a[i].lerp(c[i], u)
                q = q.lerp(ribs[0][0].lerp(ribs[-1][0], 0.5), 0.28 * sag * (i / 8) ** 2) + Vector((0, 0, -0.16 * sag * i / 8))
                pts.append(q)
                tone.append(i / 8)
        for i in range(8):
            for j in range(6):
                faces.append((base + i * 7 + j, base + i * 7 + j + 1, base + i * 7 + j + 8, base + i * 7 + j + 7))
    return Bits().put((pts, faces, tone), True)


def mouth(k, lower):
    """Gum, tongue and throat. Tone runs from 0 at the lips to 1 in the throat, where it glows."""
    L, W = 2.2 + k['long'], k['wide']
    pts, faces, tone = [], [], []
    n, m = 14, 9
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
    b = Bits().put((pts, faces, tone))
    if lower:
        t = tube(curve([(0, -0.2, -0.2), (0, -0.12, 0.6), (0, -0.02, 1.3), (0, -0.1, 1.9), (0, 0.02, 2.35)], 16), lambda u: 0.17 * (1 - u) ** 0.45 + 0.02, 8)
        b.put((t[0], t[1], [0.55 * (1 - x) for x in t[2]]))
        for s in (1, -1):
            t = tube(curve([(0, 0.0, 2.25), (0.07 * s, 0.05, 2.5), (0.2 * s, 0.0, 2.75)], 6), lambda u: 0.04 * (1 - u) + 0.006, 6)
            b.put((t[0], t[1], [0.0] * len(t[2])))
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
        b.put((pts, faces, tone), True)
    return b


def trimmings(kind, k):
    """Everything on a head except the hide: mesh, material name, and whether it belongs to the lower jaw."""
    parts = [(teeth_up(k), 'Bone', False), (ornaments(kind, k), 'Horn', False), (teeth_low(k), 'Bone', True), (beard(kind, k), 'Horn', True), (mouth(k, False), 'Flesh', False), (mouth(k, True), 'Flesh', True), (eyes(k), 'Eyes', False)]
    return parts + ([(web(kind), 'Web', False)] if kind == 'Marsh' else [])
