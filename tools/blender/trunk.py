import math, os, sys
import bpy, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from sculpt import *

TILE = 6.0
LONG = 40.0
BELLY = 0.62


def hide_tile(size):
    """Neck hide as a height field over angle and length: keeled scales, a row of back plates and belly plates with glowing seams."""
    u = (np.arange(size, dtype=np.float32) + 0.5) / size
    a, y = np.meshgrid((u - 0.5) * math.tau, u * TILE)
    ab = np.abs(a)
    pts = np.stack([np.cos(a) * 1.0, np.sin(a) * 1.0, 0 * a], -1).reshape(-1, 3)
    def wrap_noise(k, seed):
        w = y / TILE * math.tau
        q = np.stack([np.cos(a) * 1.2, np.sin(a) * 1.2, np.cos(w) * 1.6 + np.sin(w) * 0.7 + 3], -1).reshape(-1, 3)
        q[:, 0] += (np.sin(w) * 1.6).ravel()
        return noise(q.astype(np.float32), k, seed).reshape(size, size)
    cols, pitch = 30, TILE / 16
    warp = 0.05 * (wrap_noise(2.0, 3) - 0.5)
    best = np.full((size, size), 9.0, np.float32)
    second = best.copy()
    lx, ly, tone = best * 0, best * 0, best * 0
    rnd = np.random.default_rng(4).random((64, 64)).astype(np.float32)
    cu, cv = (a / math.tau + 0.5) * cols + warp * 6, y / pitch + warp * 4
    for row in range(-1, 2):
        r = np.floor(cv) + row
        shift = 0.5 * np.mod(r, 2)
        for col in range(-1, 2):
            c = np.floor(cu - shift) + col
            dx, dy = cu - (c + 0.5 + shift), cv - (r + 0.5)
            d = np.sqrt((dx * 1.05) ** 2 + (dy * 0.82) ** 2) + 0.18 * np.abs(dx)
            new = d < best
            second = np.where(new, best, np.minimum(second, d))
            ix = np.mod(c, cols).astype(int) % 64
            iy = np.mod(r, 16).astype(int) % 64
            lx, ly, tone = np.where(new, dx, lx), np.where(new, dy, ly), np.where(new, rnd[iy, ix], tone)
            best = np.minimum(best, d)
    edge = np.clip(second - best, 0, 1)
    dome = smooth(0.0, 0.3, edge)
    keel = np.exp(-(lx * 8.0) ** 2) * smooth(0.02, 0.4, edge)
    big = 0.7 + 0.6 * smooth(1.2, 3.0, ab)
    height = 0.05 * big * (0.55 * dome + 0.7 * keel + 0.75 * ly * dome)
    glow = smooth(0.12, 0.02, edge) * smooth(0.6, 0.78, wrap_noise(1.5, 6)) * 0.6
    shade = 0.3 + 0.45 * dome + 0.25 * keel + 0.25 * (tone - 0.5)
    s = np.mod((y + 0.42 * ab) / (TILE / 10), 1.0)
    front = smooth(BELLY + 0.05, BELLY - 0.05, ab)
    lip = smooth(0.0, 0.1, s) * smooth(1.0, 0.93, s)
    scute = 0.09 * (0.3 + 0.7 * s) * lip - 0.03 * smooth(BELLY - 0.12, BELLY, ab)
    height = height * (1 - front) + scute * front
    shade = shade * (1 - front) + (0.35 + 0.45 * s * lip + 0.12 * wrap_noise(5.0, 2)) * front
    seam = smooth(0.13, 0.03, np.minimum(s, 1 - s)) * smooth(BELLY + 0.04, BELLY - 0.16, ab)
    glow = np.maximum(glow * (1 - front), seam * front)
    back = np.pi - ab
    p = np.mod(y / (TILE / 6), 1.0)
    wide = 0.32 * (1 - 0.75 * p) + 0.05
    plate = smooth(wide, wide - 0.05, back) * smooth(0.0, 0.06, p)
    height = np.maximum(height, plate * (0.1 + 0.16 * p + 0.1 * np.exp(-(back * 14) ** 2)))
    shade = np.where(plate > 0.5, 0.35 + 0.5 * p + 0.2 * wrap_noise(9, 7), shade)
    fine = wrap_noise(9.0, 1) * 0.5 + wrap_noise(23.0, 5) * 0.5
    height += 0.012 * (fine - 0.5)
    folds = np.abs(wrap_noise(1.7, 9) - 0.5)
    height -= 0.03 * smooth(0.04, 0, folds) * (1 - front)
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) / (2 * math.tau / size)
    gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) / (2 * TILE / size)
    n = np.stack([-gx, -gy, np.ones_like(gx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return height, n * 0.5 + 0.5, np.stack([np.clip(shade, 0, 1), plate, np.clip(glow, 0, 1)], -1)


def neck(height, name, radius, spines):
    rings, sides = 160, 36
    size = height.shape[0]
    pts, uvs, faces = [], [], []
    for i in range(rings + 1):
        y = i / rings * LONG
        for j in range(sides + 1):
            t = j / sides
            a = (t - 0.5) * math.tau
            h = float(height[int(y / TILE * size) % size, int(t * size) % size])
            r = radius(y) * (1.0 + 0.06 * math.cos(2 * a) + 0.03 * math.cos(6 * a)) + h * 1.1
            pts.append((math.sin(a) * r, y, -math.cos(a) * r * 1.04))
            uvs.append((t, y / TILE))
    k = sides + 1
    for i in range(rings):
        for j in range(sides):
            faces.append((i * k + j, i * k + k + j, i * k + k + j + 1, i * k + j + 1))
    bone = Bits()
    for i in range(int(LONG)):
        y = i + 0.75
        r = radius(y)
        if r < 0.12:
            continue
        long = r * (1.0 if i % 2 else 0.66) * spines
        bone.put(horn_at((0, y, r * 0.95), (0, 0.55, 1), long, 0.2 * r))
        for s in (0.75, 1.35):
            if (i + int(s > 1)) % 2 == 0:
                bone.put(horn_at((math.sin(s) * r * 0.95, y, math.cos(s) * r * 0.95), (math.sin(s), 0.75, math.cos(s)), long * 0.45, 0.11 * r), True)
    base = len(pts)
    pts += [tuple(p) for p in bone.pts]
    faces += [tuple(base + v for v in f) for f in bone.faces]
    ob = make(name, pts, faces)
    lay = ob.data.uv_layers.new(name='UVMap')
    idx = np.empty(len(ob.data.loops), np.int32)
    ob.data.loops.foreach_get('vertex_index', idx)
    uv = np.array(uvs + [(0.02, 0.02)] * len(bone.pts), np.float32)[idx]
    lay.data.foreach_set('uv', uv.ravel())
    col = np.zeros((len(pts), 3), np.float32)
    col[base:, 0] = 1
    col[base:, 1] = bone.tone
    paint(ob, 'Color', col)
    return ob


def horn_at(at, way, long, thick):
    a, w = Vector(at), Vector(way).normalized()
    path = curve([a - w * thick, a + w * long * 0.4, a + w * long * 0.8 + Vector((0, long * 0.14, 0)), a + w * long + Vector((0, long * 0.34, 0))], 6)
    return tube(path, lambda u: thick * (1 - u) ** 0.8 + 0.004, 6)


ROOTS = [(0, 3.2, 2.6, 2.35), (3.6, 2.6, 2.4, 1.8), (7.0, 1.6, 1.4, 1.75)]


def body(step):
    f = Field((-12.5, -2.6, -11.0), (12.5, 8.6, 8.2), step)
    f.add(f.ball((0, -1.2, -1.8), (8.6, 5.4, 6.4), False))
    f.add(f.cone((0, -3.0, 3.6), (0, 3.2, 2.0), 3.3, 2.7, (1.1, 1, 1)), 1.4)
    f.add(f.ball((6.9, -0.4, 1.8), (3.3, 2.9, 3.0)), 1.2)
    f.add(f.ball((3.0, 0.6, 3.6), (2.2, 2.6, 1.6)), 1.0)
    f.add(f.cone((2.0, 3.6, 2.4), (5.6, 1.4, 3.6), 0.9, 0.7), 0.8)
    f.add(f.cone((0, 3.8, -2.0), (0, 0.6, -9.4), 1.7, 1.2), 1.4)
    f.add(f.ball((4.8, -1.0, -5.6), (3.2, 3.0, 3.4)), 1.2)
    for x, y, z, r in ROOTS:
        f.add(f.cone((x * 0.8, y - 2.2, z - 1.4), (x * 1.06, y + 1.9, z + 0.5), r * 1.2, r * 0.86), 1.7)
    for x, y, z, r in ROOTS:
        for k in (-0.5, 0.5):
            f.add(f.cone((x + k * r, y + 1.5, z + 1.3), (x * 0.35 + k * 0.5, -0.6, 5.0), 0.42, 0.2), 0.5)
    return f


def dress_body(ob):
    p, n = coords(ob), normals(ob)
    ax = np.abs(p[:, 0])
    chest = smooth(3.4, 2.4, ax + 0.18 * p[:, 1]) * smooth(0.15, 0.45, n[:, 2]) * smooth(5.0, 3.6, p[:, 1])
    def size(q):
        return 0.27 + 0.5 * smooth(3.4, 5.2, q[:, 1]) * smooth(0.5, -1.5, q[:, 2]) + 0.12 * smooth(-1, -6, q[:, 2])
    s = scales(p, n, size, lambda q: np.stack([0.3 * np.sign(q[:, 0]), -np.ones(len(q)), -0.8 * np.ones(len(q))], 1).astype(np.float32), 11, 160000)
    rough = noise(p, 0.9, 1) * 0.4 + noise(p, 2.4, 2) * 0.3 + noise(p, 6.0, 3) * 0.3
    top = smooth(3.0, 5.2, p[:, 1]) * smooth(1.0, -1.5, p[:, 2])
    height = s['r'] * (0.12 * s['dome'] + 0.22 * s['keel'] + 0.26 * np.clip(s['along'], -1, 1) * s['dome'])
    v = np.mod((p[:, 1] + 0.55 * ax) / 1.05 + 0.12 * (rough - 0.5), 1.0)
    lip = smooth(0.0, 0.12, v) * smooth(1.0, 0.92, v)
    height = height * (1 - chest) + 0.34 * (0.25 + 0.75 * (1 - v)) * lip * chest
    crease = np.abs(noise(p, 0.45, 8) - 0.5)
    height += 0.1 * (rough - 0.5) - 0.12 * smooth(0.04, 0, crease) * (1 - chest)
    place(ob, p + n * height[:, None])
    seam = smooth(0.12, 0.02, np.minimum(v, 1 - v)) * chest * smooth(0.2, 0.9, ax + 0.4)
    crack = smooth(0.14, 0.02, s['edge']) * smooth(0.55, 0.75, noise(p, 0.5, 5)) * smooth(4.5, 0.5, p[:, 1]) * (1 - chest)
    shade = np.clip((0.3 + 0.5 * s['dome'] + 0.25 * s['keel'] + 0.2 * (s['tone'] - 0.5)) * (1 - chest) + (0.3 + 0.55 * (1 - v) * lip) * chest + 0.3 * (rough - 0.5), 0, 1)
    paint(ob, 'mask', np.stack([shade, np.clip(top, 0, 1), np.clip(seam + 0.14 * crack, 0, 1)], 1))


def body_bones():
    b = Bits()
    for i in range(7):
        z = -0.6 - i * 1.35
        y = 5.1 - 0.62 * i
        b.put(horn_at2((0, y - 0.8, z), (0, 1, -0.75), 2.9 - 0.22 * i, 0.5))
        b.put(horn_at2((1.9 + 0.12 * i, y - 1.2, z + 0.5), (0.5, 1, -0.7), 1.9 - 0.15 * i, 0.36), True)
        b.put(horn_at2((4.2 + 0.1 * i, y - 2.4, z + 0.8), (0.8, 1, -0.6), 1.3, 0.28), True)
    for i in range(4):
        b.put(horn_at2((8.4 + 0.45 * i, 1.4 - 0.5 * i, 1.6 - 0.8 * i), (1, 0.9, -0.3), 1.6, 0.34), True)
    return b


def horn_at2(at, way, long, thick):
    a, w = Vector(at), Vector(way).normalized()
    path = curve([a, a + w * long * 0.4, a + w * long * 0.8 + Vector((0, 0, -long * 0.1)), a + w * long + Vector((0, 0.04 * long, -long * 0.3))], 9)
    return tube(path, lambda u: thick * (1 - u) ** 0.8 + 0.01, 8, 0.12, 6)


FINGERS = [(-1.05, 7.7), (-0.35, 8.35), (0.4, 8.4), (1.1, 7.9)]


def arm(step):
    f = Field((5.0, -1.6, -0.5), (13.6, 6.4, 9.6), step)
    c = lambda *a, k=0.4: f.add(f.cone(*a, mirror=False), k)
    c((7.0, 0.4, 2.0), (10.9, 4.0, 4.0), 1.9, 1.25)
    c((8.2, 2.2, 2.6), (10.4, 3.2, 3.6), 1.5, 1.3)
    c((10.9, 4.0, 4.0), (10.7, 1.3, 6.6), 1.15, 0.75)
    c((11.1, 3.6, 4.4), (10.9, 2.2, 5.6), 1.15, 0.85)
    f.add(f.ball((11.1, 4.35, 3.75), (0.8, 0.8, 0.8), False), 0.4)
    c((10.7, 1.3, 6.6), (10.7, 0.85, 7.3), 0.85, 0.75)
    for x, z in FINGERS:
        k = (10.7 + x * 1.15, 1.35, 0.5 * (7.0 + z))
        c((10.7 + x * 0.7, 0.95, 7.0), k, 0.46, 0.4, k=0.25)
        c(k, (10.7 + x * 1.35, 0.5, z), 0.4, 0.27, k=0.12)
    c((10.0, 0.9, 6.9), (9.2, 0.6, 7.4), 0.4, 0.3, k=0.2)
    return f


def dress_arm(ob):
    p, n = coords(ob), normals(ob)
    s = scales(p, n, lambda q: 0.3 - 0.12 * smooth(4.5, 7.5, q[:, 2]), lambda q: np.stack([0 * q[:, 0], -0.7 * np.ones(len(q)), np.ones(len(q))], 1).astype(np.float32), 21, 40000)
    rough = noise(p, 1.6, 1) * 0.5 + noise(p, 5.0, 2) * 0.5
    crease = np.abs(noise(p, 0.8, 8) - 0.5)
    place(ob, p + n * (s['r'] * (0.2 * s['dome'] + 0.2 * s['keel'] + 0.18 * np.clip(s['along'], -1, 1) * s['dome']) + 0.07 * (rough - 0.5) - 0.07 * smooth(0.04, 0, crease))[:, None])
    glow = smooth(0.14, 0.02, s['edge']) * smooth(0.6, 0.8, noise(p, 0.7, 5))
    paint(ob, 'mask', np.stack([np.clip(0.3 + 0.5 * s['dome'] + 0.25 * s['keel'] + 0.25 * (s['tone'] - 0.5), 0, 1), smooth(0.9, 1.0, noise(p, 1, 3)), glow * 0.2], 1))


def arm_bones():
    b = Bits()
    for x, z in FINGERS + [(-1.6, 7.45)]:
        at = Vector((10.7 + x * 1.35 if z != 7.45 else 9.15, 0.55, z - 0.12))
        b.put(tube(curve([at, at + Vector((0, 0.28, 0.5)), at + Vector((0, 0.05, 1.0)), at + Vector((0, -0.55, 1.3))], 8), lambda u: 0.3 * (1 - u) ** 0.75 + 0.01, 8))
    for i in range(4):
        b.put(horn_at2((10.9 + 0.1 * i, 4.4 - 0.55 * i, 3.5 + 0.7 * i), (0.35, 0.9, -0.5 + 0.1 * i), 1.5 - 0.22 * i, 0.3 - 0.03 * i))
    return b


def stump():
    flesh, bone = Bits(), Bits()
    pts, faces, tone = [Vector((0, 0.16, 0))], [], [1.0]
    n = 20
    for ring, (r, h, t) in enumerate(((0.3, 0.05, 0.9), (0.62, 0.12, 0.5), (0.92, -0.05, 0.1), (1.0, -0.4, 0.0))):
        for j in range(n):
            w = j / n * math.tau
            q = r * (1 + 0.08 * math.sin(j * 5.0 + ring))
            pts.append(Vector((math.cos(w) * q, h + 0.09 * math.sin(j * 3.7 + ring * 2), math.sin(w) * q)))
            tone.append(t)
        for j in range(n):
            k = (j + 1) % n
            o = 1 + ring * n
            faces.append((0, o + k, o + j) if ring == 0 else (o - n + j, o - n + k, o + k, o + j))
    flesh.put((pts, faces, tone))
    bone.put(tube([Vector((0, -0.2, 0.12)), Vector((0, 0.2, 0.12)), Vector((0.03, 0.42, 0.14))], lambda u: 0.24 - 0.08 * u, 8))
    for j in range(11):
        w = j / 11 * math.tau
        o = Vector((math.cos(w), 0, math.sin(w)))
        flesh.put(tube(curve([o * 0.95 + Vector((0, -0.25, 0)), o * 0.98 + Vector((0, 0.15, 0)), o * (0.8 + 0.3 * math.sin(j * 2.3)) + Vector((0, 0.35 + 0.3 * abs(math.sin(j * 1.7)), 0))], 5), lambda u: 0.17 * (1 - u) + 0.01, 5))
    return flesh, bone
