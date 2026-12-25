"""Paints the marks on the ground and the smoke: blender -b --factory-startup -P scars.py -- <out folder>"""
import os, struct, sys, zlib
import numpy as np

OUT = sys.argv[sys.argv.index("--") + 1]
SIZE = 1024
rnd = np.random.default_rng(4)


def save(name, *planes):
    rows, wide = planes[0].shape
    data = (np.clip(np.stack(planes, -1), 0, 1) * 255 + 0.5).astype(np.uint8)
    raw = np.concatenate([np.zeros((rows, 1), np.uint8), data.reshape(rows, -1)], 1).tobytes()
    chunk = lambda tag, body: struct.pack(">I", len(body)) + tag + body + struct.pack(">I", zlib.crc32(tag + body))
    head = struct.pack(">IIBBBBB", wide, rows, 8, {1: 0, 3: 2, 4: 6}[len(planes)], 0, 0, 0)
    with open(os.path.join(OUT, name + ".png"), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", head) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def ramp(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def grid(rows=SIZE, wide=SIZE):
    y, x = np.mgrid[0:rows, 0:wide]
    return (x + 0.5) / wide * 2 - 1, ((y + 0.5) / rows * 2 - 1) * (rows / wide)


def noise(x, y, scale, seed):
    table = np.random.default_rng(seed).random((256, 256))
    u, v = x * scale + 1000.37, y * scale + 1000.71
    i, j = np.floor(u).astype(int), np.floor(v).astype(int)
    f, g = u - i, v - j
    f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
    at = lambda a, b: table[(j + b) & 255, (i + a) & 255]
    return (at(0, 0) * (1 - f) + at(1, 0) * f) * (1 - g) + (at(0, 1) * (1 - f) + at(1, 1) * f) * g


def cloud(x, y, scale, seed, layers=5):
    total, power, most = 0, 1.0, 0
    for i in range(layers):
        total = total + noise(x, y, scale * 2 ** i, seed + i) * power
        most += power
        power *= 0.55
    return total / most


def blur(image, radius):
    span = np.arange(-radius * 3, radius * 3 + 1)
    kernel = np.exp(-(span / radius) ** 2 / 2)
    kernel /= kernel.sum()
    for axis in (0, 1):
        image = np.apply_along_axis(lambda row: np.convolve(np.pad(row, radius * 3, mode="edge"), kernel, "valid"), axis, image)
    return image


def lines(x, y, runs):
    """Distance to jagged lines minus their width. Each run: points (n, 2) and widths (n)."""
    best = np.full(x.shape, 9.0)
    for points, widths in runs:
        for (ax, ay), (bx, by), wa, wb in zip(points[:-1], points[1:], widths[:-1], widths[1:]):
            dx, dy = bx - ax, by - ay
            t = np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy + 1e-9), 0, 1)
            best = np.minimum(best, np.hypot(x - ax - t * dx, y - ay - t * dy) - (wa + (wb - wa) * t))
    return best


def walk(at, turn, long, wide, steps, wild=0.35):
    points, widths, ahead = [np.array(at, float)], [wide], turn
    for i in range(steps):
        turn = turn * 0.35 + (ahead + rnd.normal(0, wild)) * 0.65
        points.append(points[-1] + np.array([np.cos(turn), np.sin(turn)]) * long / steps * rnd.uniform(0.6, 1.4))
        widths.append(wide * (1 - (i + 1) / steps) ** 0.8)
    return np.array(points), np.array(widths)


def plates(x, y, points):
    """The nearest point of each pixel and the distance to the border of its cell."""
    near, own = np.full(x.shape, 9.0), np.zeros(x.shape, int)
    for i, (px, py) in enumerate(points):
        d = np.hypot(x - px, y - py)
        own = np.where(d < near, i, own)
        near = np.minimum(d, near)
    home = points[own]
    edge = np.full(x.shape, 9.0)
    for i, (px, py) in enumerate(points):
        gx, gy = px - home[..., 0], py - home[..., 1]
        far = np.hypot(gx, gy)
        d = ((home[..., 0] + px) / 2 - x) * gx + ((home[..., 1] + py) / 2 - y) * gy
        edge = np.where(own == i, edge, np.minimum(edge, d / np.maximum(far, 1e-6)))
    return own, edge


def mark(name, height, shade, alpha, hot, relief):
    """height in parts of the half width, shade 0 to 1, hot is the glow."""
    step = 2.0 / height.shape[1]
    dy, dx = np.gradient(height, step)
    nx, ny = -dx * relief, -dy * relief
    long = np.sqrt(nx * nx + ny * ny + 1)
    save(name, shade, shade, shade, alpha)
    save(name + "_n", nx / long * 0.5 + 0.5, -ny / long * 0.5 + 0.5, 0.5 / long + 0.5)
    save(name + "_e", hot, hot, hot)


def crack(name, seed, rays, branches):
    global rnd
    rnd = np.random.default_rng(seed)
    x, y = grid()
    x, y = x + 0.022 * (cloud(x, y, 13, seed, 3) - 0.5), y + 0.022 * (cloud(x, y, 13, seed + 9, 3) - 0.5)
    far = np.hypot(x, y)
    seeds = []
    for ring, count in ((0.05, 4), (0.15, 8), (0.28, 12), (0.45, 16), (0.68, 20), (0.95, 24)):
        for i in range(count):
            a = (i + rnd.uniform(-0.35, 0.35)) / count * 2 * np.pi + ring * 3
            r = ring * rnd.uniform(0.82, 1.18)
            seeds.append((np.cos(a) * r, np.sin(a) * r))
    own, edge = plates(x, y, np.array(seeds))
    luck = rnd.random(len(seeds))[own]
    runs = []
    for i in range(rays):
        a = (i + rnd.uniform(-0.3, 0.3)) / rays * 2 * np.pi
        long = rnd.uniform(0.6, 0.96)
        main = walk((0, 0), a, long, 0.0125, 14, 0.62)
        runs.append(main)
        for k in rnd.choice(np.arange(3, 12), branches, replace=False):
            runs.append(walk(main[0][k], a + rnd.choice([-1, 1]) * rnd.uniform(0.5, 1.0), long * rnd.uniform(0.18, 0.38), main[1][k] * 0.8, 6, 0.4))
    ray = lines(x, y, runs)
    reach = 0.36 + 0.3 * (cloud(x, y, 3.0, seed + 20) - 0.5)
    web = edge - 0.009 * luck * (1 - ramp(0.0, 1.0, far / (reach * 1.5))) - 0.001 + 0.05 * ramp(reach, reach * 1.6, far)
    gap = np.minimum(ray, web)
    broken = 1 - ramp(reach * 0.8, reach * 1.5, far)
    cut = 1 - ramp(0.0, 0.006, gap)
    tilt = rnd.normal(0, 1, (len(seeds), 2))[own]
    home = np.array(seeds)[own]
    lift = ((x - home[..., 0]) * tilt[..., 0] + (y - home[..., 1]) * tilt[..., 1]) * 0.55 + luck * 0.05
    grain = cloud(x, y, 14, seed + 30)
    height = lift * broken - 0.05 * (1 - ramp(-0.012, 0.012, gap)) + 0.012 * grain
    lip = ramp(0.03, 0.0, gap) * (1 - cut)
    shade = (0.5 + 0.22 * luck + 0.3 * (grain - 0.5) + 0.3 * lip) * (1 - cut) + 0.02 * cut
    dust = (1 - ramp(0.1, 0.95, far)) ** 1.5 * (0.35 + 0.5 * cloud(x, y, 4, seed + 40))
    alpha = np.maximum(cut * 0.94, np.maximum(broken * (0.55 + 0.35 * luck), np.maximum(dust * 0.7, lip * 0.6)))
    alpha *= 1 - ramp(0.9, 1.0, far)
    glow = (1 - ramp(-0.004, 0.02, gap)) * (1 - ramp(0.25, 0.75, far))
    mark(name, height, shade, alpha, np.clip(glow + 0.6 * blur(glow, 10), 0, 1), 1.6)


def groove(x, middle, wide, depth):
    """A trough with two raised edges. Returns the height and how deep it is."""
    off = np.abs(x - middle) / np.maximum(wide, 1e-4)
    deep = np.clip(1 - off ** 2, 0, 1) * (wide > 0.002)
    lip = np.exp(-((off - 1.25) / 0.25) ** 2) * (wide > 0.002)
    return depth * wide * (0.55 * lip - deep), deep, lip


def furrows(name, seed, tracks, relief=2.2, ends=True, hot_far=1.0):
    x, y = grid(SIZE, SIZE // 2)
    v = (y / 2 + 1) / 2
    grain, coarse = cloud(x, y, 12, seed), cloud(x, y, 3, seed + 8)
    height, deep, lip = 0, 0, 0
    for middle, wide, start, stop, bend, k in tracks:
        life = ramp(start, start + 0.05, v) * (1 - ramp(stop - 0.45, stop, v)) if ends else np.ones_like(v)
        jag = 1 + 0.4 * (cloud(x * 0.6 + k, y, 3, seed + k, 2) - 0.5) + 0.5 * (cloud(x, y * 0.7, 9, seed + k + 3, 4) - 0.5)
        h, d, l = groove(x, middle + bend * (v - 0.5) ** 2 + 0.03 * (noise(x * 0 + k, y, 4, seed + k + 6) - 0.5), wide * life * jag, 0.9)
        height, deep, lip = np.minimum(height, h) + np.maximum(h, 0), np.maximum(deep, d), np.maximum(lip, l * life)
    streak = cloud(x, y * 0.05, 14, seed + 50, 4)
    crumbs = ramp(0.57, 0.68, cloud(x + 0.5 * y, y - 0.4 * x, 17, seed + 60, 3)) * ramp(0.05, 0.4, blur(lip, 14))
    height = height * 0.55 + 0.012 * grain + 0.02 * blur(crumbs, 2) + 0.05 * (streak - 0.5) * ramp(0.0, 0.3, deep)
    pit = ramp(0.12, 0.65, deep)
    shade = (0.55 + 0.5 * (grain - 0.5) + 0.25 * lip + 0.2 * crumbs) * (1 - pit) + (0.06 + 0.42 * np.clip(streak - 0.38, 0, 1) + 0.1 * (1 - deep)) * pit
    alpha = np.maximum(pit * 0.88, np.maximum(ramp(0.1, 0.8, lip) * 0.72, np.maximum(crumbs * 0.8, 0.45 * ramp(0.0, 0.5, blur(lip, 12)) * coarse)))
    alpha *= 1 - ramp(0.9, 1.0, np.abs(x))
    alpha *= ramp(0.0, 0.03, v) * (1 - ramp(0.97, 1.0, v)) if ends else ramp(0.0, 0.14, v) * (1 - ramp(0.86, 1.0, v))
    glow = ramp(0.45, 0.95, deep) * (0.5 + 0.9 * coarse) * (alpha > 0.1)
    mark(name, height, shade, alpha, np.clip(glow + 0.5 * blur(glow, 8), 0, 1), relief)


def split(name, seed):
    global rnd
    rnd = np.random.default_rng(seed)
    x, y = grid(SIZE, SIZE // 2)
    v = (y / 2 + 1) / 2
    spine = walk((0, -1.9), np.pi / 2, 3.8, 0.0, 16, 0.0)
    spine[0][1:-1, 0] += rnd.normal(0, 0.11, 15)
    widths = 0.05 * np.sin(np.linspace(0.25, np.pi, 17)) ** 0.7 * rnd.uniform(0.6, 1.3, 17)
    runs = [(spine[0], widths)]
    for k in range(1, 15):
        for side in (-1, 1):
            if rnd.random() < 0.62:
                runs.append(walk(spine[0][k], np.pi / 2 + side * rnd.uniform(0.5, 1.1), rnd.uniform(0.3, 0.85), widths[k] * 0.42, 6, 0.4))
    warp = 0.09 * (cloud(x, y, 8, seed, 4) - 0.5)
    gap = lines(x + warp, y + warp, runs)
    cut = 1 - ramp(0.0, 0.012, gap)
    grain = cloud(x, y, 12, seed + 30)
    slab = noise(x, y, 3.2, seed + 40)
    height = 0.09 * ramp(0.3, 0.0, gap) * slab - 0.12 * (1 - ramp(-0.05, 0.015, gap)) + 0.014 * grain
    lip = ramp(0.07, 0.0, gap) * (1 - cut)
    shade = (0.5 + 0.5 * (grain - 0.5) + 0.3 * lip) * (1 - cut) + 0.018 * cut
    fade = (1 - ramp(0.8, 1.0, np.abs(x))) * ramp(0.0, 0.05, v) * (1 - ramp(0.95, 1.0, v))
    alpha = np.maximum(cut * 0.97, np.maximum(lip * 0.6, 0.6 * ramp(0.34, 0.0, gap) * (0.3 + slab * 0.9))) * fade
    glow = (1 - ramp(-0.02, 0.025, gap)) * fade
    mark(name, height, shade, alpha, np.clip(glow + 0.6 * blur(glow, 9), 0, 1), 2.0)


def scorch(name, seed):
    x, y = grid()
    far, turn = np.hypot(x, y), np.arctan2(y, x)
    cx, cy = np.cos(turn), np.sin(turn)
    streak = cloud(cx * 2.2 + far * 0.5, cy * 2.2, 2.6, seed, 5)
    fine = cloud(cx * 9 + far * 0.4, cy * 9, 2.0, seed + 9, 3)
    grain = cloud(x, y, 9, seed + 20)
    reach = 0.6 + 0.9 * (streak - 0.36) + 0.22 * (fine - 0.5)
    soot = 1 - ramp(reach * 0.45, np.maximum(reach, 0.2) * 1.25, far)
    halo = (1 - ramp(0.2, 0.98, far)) * (0.5 + 0.8 * grain) * 0.8
    ash = ramp(0.56, 0.72, grain) * (1 - ramp(0.0, 0.3, far))
    shade = 0.012 + 0.05 * grain + 0.16 * ash
    alpha = np.clip(np.maximum(soot * (0.82 + 0.3 * grain), halo), 0, 0.97) * (1 - ramp(0.88, 1.0, far))
    vein = 1 - ramp(0.0, 0.07, np.abs(cloud(x, y, 5.5, seed + 40, 4) - 0.5))
    glow = np.clip(vein + 0.35 * ramp(0.5, 0.8, grain), 0, 1) * (1 - ramp(0.1, 0.48 + 0.3 * (streak - 0.4), far))
    mark(name, 0.02 * grain - 0.03 * (1 - ramp(0, 0.5, far)), shade, alpha, np.clip(glow + 0.5 * blur(glow, 12), 0, 1), 1.0)


def pit(name, seed, rings):
    """R: depth, 1 is the bottom. G: shade. B: seams. A: where the ground is broken away."""
    global rnd
    rnd = np.random.default_rng(seed)
    x, y = grid(SIZE // 2, SIZE // 2)
    x, y = x + 0.06 * (noise(x, y, 4, seed) - 0.5), y + 0.06 * (noise(x, y, 4, seed + 1) - 0.5)
    far = np.hypot(x, y)
    seeds = []
    for ring in range(rings + 1):
        ring = ring * 1.08 / rings
        count = max(int(ring * rings * 4.2), 1)
        for i in range(count):
            a = (i + rnd.uniform(-0.38, 0.38)) / count * 2 * np.pi + ring * 5
            r = ring + rnd.uniform(-0.35, 0.35) / rings
            seeds.append((np.cos(a) * r, np.sin(a) * r))
    seeds = np.array(seeds)
    own, edge = plates(x, y, seeds)
    home, luck = seeds[own], rnd.random(len(seeds))[own]
    ring = np.hypot(home[..., 0], home[..., 1])
    gone = ring + 0.26 * (luck - 0.5) < 0.78
    out = home / np.maximum(ring, 0.05)[..., None]
    slope = ((x - home[..., 0]) * out[..., 0] + (y - home[..., 1]) * out[..., 1]) * (0.55 + 0.9 * luck)
    seam = 1 - ramp(0.0, 0.018, edge)
    grain = cloud(x, y, 10, seed + 5)
    deep = np.clip(1.08 - 0.95 * ring ** 1.5 + 0.34 * (luck - 0.5) - slope * 1.3 + 0.2 * seam + 0.16 * (grain - 0.5), 0.04, 1)
    shade = np.clip(0.45 + 0.35 * luck + 0.45 * (grain - 0.5) - 0.35 * seam, 0, 1)
    glow = np.clip(seam * (1 - ramp(0.3, 0.85, ring)) + 0.5 * blur(seam, 5), 0, 1)
    save(name, np.where(gone, deep, 0), shade, glow, blur(gone.astype(float), 1))


def smoke(name, seed):
    """Four puffs. RG: normal, B: thickness, A: cover."""
    sheet = np.zeros((SIZE, SIZE, 4))
    half = SIZE // 2
    for k in range(4):
        luck = np.random.default_rng(seed + k)
        x, y = grid(half, half)
        x, y = x + 0.12 * (cloud(x, y, 3, seed + k * 7) - 0.5), y + 0.12 * (cloud(x, y, 3, seed + k * 7 + 3) - 0.5)
        top = np.full(x.shape, -1.0)
        for i in range(64):
            a, r = luck.uniform(0, 2 * np.pi), 0.62 * luck.random() ** 0.6
            big = luck.uniform(0.1, 0.32) * (1.1 - 0.75 * r)
            px, py, pz = np.cos(a) * r, np.sin(a) * r, 0.42 * (1 - r) * luck.uniform(0.2, 1)
            inside = big * big - (x - px) ** 2 - (y - py) ** 2
            top = np.maximum(top, np.where(inside > 0, pz + np.sqrt(np.maximum(inside, 0)), -1))
        thick = np.clip(top, 0, 1)
        thick = blur(thick, 7) * 0.7 + blur(thick, 20) * 0.3
        thick = np.clip(thick + 0.13 * (cloud(x, y, 4, seed + 90 + k, 3) - 0.5) * ramp(0.0, 0.2, thick), 0, 1)
        dy, dx = np.gradient(thick, 2.0 / half)
        long = np.sqrt(dx * dx + dy * dy + 0.55)
        cover = ramp(0.02, 0.62, thick + 0.35 * (cloud(x, y, 6, seed + 50 + k, 4) - 0.5) * ramp(0.0, 0.1, thick)) * (1 - ramp(0.82, 0.99, np.hypot(*grid(half, half))))
        cell = np.stack([-dx / long * 0.5 + 0.5, dy / long * 0.5 + 0.5, thick / max(thick.max(), 0.01), cover], -1)
        sheet[(k // 2) * half:(k // 2 + 1) * half, (k % 2) * half:(k % 2 + 1) * half] = cell
    save(name, *(sheet[..., i] for i in range(4)))


os.makedirs(OUT, exist_ok=True)
crack("crack_a", 11, 8, 2)
crack("crack_b", 27, 10, 2)
split("split", 5)
furrows("gouge", 60, [(0.0, 0.42, 0.03, 0.98, 0.12, 1), (0.5, 0.07, 0.2, 0.8, 0.1, 2), (-0.46, 0.05, 0.1, 0.62, 0.1, 3)])
furrows("claw", 80, [(-0.66, 0.1, 0.12, 0.86, 0.35, 1), (-0.22, 0.135, 0.03, 0.97, 0.25, 2), (0.22, 0.135, 0.05, 0.94, 0.2, 3), (0.64, 0.1, 0.16, 0.82, 0.15, 4)])
furrows("rut", 95, [(0.0, 0.46, 0, 1, 0.0, 1)], 2.2, False)
scorch("scorch", 33)
pit("pit", 71, 5)
pit("pit_wide", 74, 9)
smoke("smoke", 12)
save("dull", np.ones((8, 8)), np.full((8, 8), 0.95), np.zeros((8, 8)))
print("BUILT", sorted(os.listdir(OUT)))
