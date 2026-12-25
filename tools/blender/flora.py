"""Draws the leaf atlas: blender -b --factory-startup -P flora.py -- <out folder>
Atlas channels: red = light and veins, green = tone of each leaf, blue = wood, stem or flower, alpha = mask."""
import math, sys
import bpy
import numpy as np

OUT = sys.argv[sys.argv.index('--') + 1]
CELL, FINE = 512, 1024
yy, xx = np.mgrid[0:FINE, 0:FINE]
xx, yy = (xx + 0.5) / FINE, (yy + 0.5) / FINE
oval = lambda u: np.sin(np.pi * u ** 0.75) ** 0.85
lance = lambda u: np.sin(np.pi * u ** 0.6) ** 1.1
lobed = lambda u: oval(u) * (1 + 0.2 * np.sin(u * 24))
blade = lambda u: (1 - u) ** 0.7 * np.minimum(u * 14, 1)
strip = lambda u: np.ones_like(u)


class Cell:
    def __init__(self, seed, wide=1.0, tall=1.0):
        self.rng = np.random.default_rng(seed)
        self.x, self.y = (xx - 0.5) * wide, yy * tall
        self.light, self.tone, self.wood, self.mask = (np.zeros((FINE, FINE)) for _ in range(4))

    def paint(self, inside, light, tone, wood=0.0):
        self.light = np.where(inside, light, self.light)
        self.tone = np.where(inside, tone, self.tone)
        self.wood = np.where(inside, wood, self.wood)
        self.mask = np.where(inside, 1.0, self.mask)

    def shadow(self, near, power=0.3):
        self.light = self.light * (1 - power * np.clip(near, 0, 1))

    def leaf(self, at, turn, long, wide, shape=oval, bend=0.0, veins=9.0, light=1.0, wood=0.0):
        dx, dy = self.x - at[0], self.y - at[1]
        u = (dx * math.cos(turn) + dy * math.sin(turn)) / long
        v = (-dx * math.sin(turn) + dy * math.cos(turn)) / long - bend * u * u
        inner = (u > 0) & (u < 1)
        half = np.where(inner, wide * shape(np.clip(u, 1e-4, 1 - 1e-4)), 0)
        self.shadow(np.where((u > -0.03) & (u < 1.05), 1 - (np.abs(v + 0.03) - half) / 0.07, 0) * (np.abs(v) < half + 0.1))
        side = np.abs(v) / np.maximum(half, 1e-4)
        vein = 0.5 + 0.5 * np.cos((u - np.abs(v) * 0.8) * veins * math.tau)
        glow = 0.62 + 0.2 * u + np.where(v > 0, 0.1, -0.08) - 0.1 * side ** 3 + 0.07 * vein ** 6
        glow = np.where(np.abs(v) < 0.012 + 0.012 * (1 - u), glow + 0.16, glow)
        self.paint(inner & (np.abs(v) < half), np.clip(glow * light, 0, 1), self.rng.random(), wood)

    def palm(self, at, turn, size, lobes=5, light=1.0):
        dx, dy = self.x - at[0], self.y - at[1]
        far, way = np.hypot(dx, dy) / size, np.angle(np.exp(1j * (np.arctan2(dy, dx) - turn)))
        point = np.abs(np.arcsin(np.sin(way * lobes / 2 + math.pi / 2))) / (math.pi / 2)
        edge = (0.52 + 0.48 * point ** 1.7) * (1 - 0.42 * np.abs(way / np.pi) ** 1.6) * np.clip((np.pi - np.abs(way)) * 2.6 + 0.35, 0.12, 1)
        self.shadow(1 - (far - edge) / 0.22)
        rib = np.exp(-(np.abs(np.sin(way * lobes / 2)) * far * 9) ** 2) * (np.cos(way * lobes / 2) ** 2 > 0.5)
        self.paint(far < edge, np.clip((0.6 + 0.25 * far + 0.12 * np.sin(way) + 0.2 * rib) * light, 0, 1), self.rng.random())

    def stem(self, points, wide, light=0.5, wood=1.0, tone=0.5):
        for a, b in zip(points, points[1:]):
            d = (b[0] - a[0], b[1] - a[1])
            along = np.clip(((self.x - a[0]) * d[0] + (self.y - a[1]) * d[1]) / (d[0] ** 2 + d[1] ** 2), 0, 1)
            gap = np.hypot(self.x - a[0] - along * d[0], self.y - a[1] - along * d[1])
            self.paint(gap < wide, light + 0.25 * (1 - gap / wide), tone, wood)

    def done(self):
        small = lambda a: a.reshape(CELL, 2, CELL, 2).mean((1, 3))
        cover = small(self.mask)
        parts = []
        for part in (self.light, self.tone, self.wood):
            mean = (part * self.mask).sum() / max(self.mask.sum(), 1)
            parts.append(np.where(cover > 0, small(part * self.mask) / np.maximum(cover, 1e-4), mean))
        return np.dstack(parts + [cover])


def cluster(seed, shape, count, long, wide, veins=9.0, spread=1.25, reach=0.62):
    c = Cell(seed)
    r = c.rng
    twigs = [(0, 0.02, math.pi / 2)] + [(0, 0.12 + 0.1 * i, math.pi / 2 + s * (0.5 + 0.25 * r.random())) for i, s in enumerate((1, -1, 1, -1, 1))]
    ends = []
    for x, y, a in twigs:
        size = reach if a == math.pi / 2 else reach * (0.75 - y * 0.45)
        end = (x + math.cos(a) * size, y + math.sin(a) * size)
        c.stem([(x, y), end], 0.007)
        ends.append(((x, y), end, a))
    spots = []
    for i in range(count):
        (x, y), end, a = ends[i % len(ends)]
        k = 0.15 + 0.85 * (i / count) ** 0.8
        spots.append((k, x + (end[0] - x) * k, y + (end[1] - y) * k, a + (1 if (i // len(ends)) % 2 else -1) * spread * (1.1 - k) + r.normal(0, 0.22)))
    for k, x, y, a in spots:
        size = long * (0.75 + 0.5 * r.random())
        c.leaf((x, y), a, size, wide, shape, r.normal(0, 0.18), veins, 0.72 + 0.3 * k)
    return c.done()


def strand(seed, shape, long, wide, step, tall=3.6, across=0.9, sway=0.05, palms=0.0):
    c = Cell(seed, across, tall)
    r = c.rng
    line = lambda y: sway * math.sin(y * 2.3 + seed) + sway * 0.5 * math.sin(y * 5.1)
    c.stem([(line(y), y) for y in np.linspace(0.05, tall, 24)], 0.012)
    y, side = tall - 0.05, 1
    while y > 0.12:
        k = min(1, 0.45 + y / tall)
        if palms:
            c.palm((line(y) + side * palms * 0.8, y), -math.pi / 2 + side * 0.7 + r.normal(0, 0.3), palms * (0.7 + 0.5 * r.random()) * k)
        else:
            c.leaf((line(y), y), -math.pi / 2 + side * (0.55 + 0.2 * r.random()), long * (0.7 + 0.5 * r.random()) * k, wide, shape, -side * 0.18, 5.0, 0.75 + 0.25 * r.random())
        side, y = -side, y - step * (0.7 + 0.6 * r.random())
    return c.done()


def spray(seed):
    c = Cell(seed)
    r = c.rng
    for i in range(15):
        a = math.pi / 2 + (i % 2 * 2 - 1) * (1.15 - i * 0.075)
        y = 0.02 + i * 0.042
        long = 0.46 * (1 - i / 19)
        c.stem([(0, y), (math.cos(a) * long, y + math.sin(a) * long)], 0.006)
        for k in np.linspace(0.15, 1, 13):
            for s in (1, -1):
                c.leaf((math.cos(a) * long * k, y + math.sin(a) * long * k), a + s * 0.62, 0.13 * (1.15 - k * 0.4), 0.09, lance, 0, 1, 0.7 + 0.3 * k * r.random() + 0.1)
    return c.done()


def grass(seed, count, lean, wide):
    c = Cell(seed)
    r = c.rng
    for i in range(count):
        x = r.normal(0, 0.12)
        c.leaf((x, -0.01), math.pi / 2 - x * 2.2 + r.normal(0, 0.1), 0.98 * (0.5 + 0.5 * r.random()), wide, blade, r.normal(0, lean), 0.01, 0.6 + 0.5 * r.random())
    return c.done()


def reeds(seed):
    c = Cell(seed, 1.1, 3.0)
    r = c.rng
    for i in range(16):
        x = r.normal(0, 0.2)
        c.leaf((x, 0), math.pi / 2 - x * 0.35 + r.normal(0, 0.06), 2.1 + 0.8 * r.random(), 0.013, blade, r.normal(0, 0.07), 0.01, 0.55 + 0.4 * r.random())
    for i in range(5):
        x, tall = -0.36 + i * 0.18 + r.normal(0, 0.03), 2.0 + 0.75 * r.random()
        c.stem([(x, 0), (x * 1.15, tall)], 0.011, 0.6, 0.0)
        c.stem([(x * 1.15, tall - 0.42), (x * 1.17, tall - 0.08)], 0.034, 0.34, 1.0)
        c.stem([(x * 1.17, tall), (x * 1.17, tall + 0.1)], 0.007, 0.5, 1.0)
    return c.done()


def fern(seed):
    c = Cell(seed)
    for i in range(27):
        y, side = 0.05 + i * 0.034, i % 2 * 2 - 1
        long = 0.44 * math.sin(math.pi * min(1, 0.14 + y * 0.88)) ** 0.8
        a = math.pi / 2 - side * (1.2 - 0.45 * y)
        c.leaf((0, y), a, long, 0.1, lambda u: (1 - u) ** 0.45 * np.minimum(u * 9, 1) * (0.72 + 0.28 * np.abs(np.sin(u * 30))), 0.12 * side, 14, 0.72 + 0.3 * y)
    c.stem([(0, 0), (0, 0.97)], 0.008, 0.55, 0.4)
    return c.done()


def carpet(seed, count, size):
    c = Cell(seed)
    r = c.rng
    for i in range(count):
        a, far = i * 2.4, 0.42 * math.sqrt((i + 0.5) / count)
        c.palm((math.cos(a) * far, 0.5 + math.sin(a) * far), r.normal(-math.pi / 2, 0.9), size * (0.7 + 0.6 * r.random()), light=0.75 + 0.3 * r.random())
    return c.done()


def lily(seed):
    c = Cell(seed)
    dx, dy = c.x, c.y - 0.5
    far, way = np.hypot(dx, dy) / 0.48, np.arctan2(dy, dx)
    edge = (0.97 + 0.02 * np.sin(way * 9)) * np.clip(np.abs(way) * 5.5 - 0.35, 0.1, 1)
    rib = np.exp(-(np.sin(way * 9) * far * 7) ** 2)
    c.paint(far < edge, np.clip(0.62 + 0.16 * far + 0.16 * rib * (1 - far) + 0.18 * (far > edge - 0.06), 0, 1), 0.35 + 0.3 * far)
    return c.done()


def petals(seed):
    c = Cell(seed)
    for ring, (count, long) in enumerate(((9, 0.47), (8, 0.36), (6, 0.24))):
        for i in range(count):
            c.leaf((0, 0.5), i / count * math.tau + ring * 0.4, long, 0.24, oval, 0, 0.01, 1.05 - 0.05 * ring, 1.0)
    return c.done()


def duckweed(seed):
    c = Cell(seed)
    r = c.rng
    for i in range(210):
        a, far = i * 2.4, 0.46 * math.sqrt((i + 0.5) / 210)
        x, y = math.cos(a) * far + r.normal(0, 0.02), 0.5 + math.sin(a) * far + r.normal(0, 0.02)
        c.leaf((x, y), r.random() * 6.3, 0.05 + 0.045 * r.random(), 0.4, oval, 0, 0.01, 0.7 + 0.35 * r.random())
    return c.done()


def litter(seed):
    c = Cell(seed)
    r = c.rng
    for i in range(34):
        a, far = i * 2.4, 0.4 * math.sqrt((i + 0.5) / 34)
        c.leaf((math.cos(a) * far, 0.5 + math.sin(a) * far), r.random() * 6.3, 0.13 + 0.07 * r.random(), 0.2, lobed, r.normal(0, 0.3), 6, 0.55 + 0.5 * r.random(), 0.6 * r.random())
    return c.done()


def twigs(seed):
    c = Cell(seed)
    r = c.rng

    def grow(at, a, long, wide, left):
        end = (at[0] + math.cos(a) * long, at[1] + math.sin(a) * long)
        c.stem([at, end], wide, 0.45)
        if left:
            for s in (-1, 1):
                grow(end, a + s * (0.3 + 0.3 * r.random()), long * (0.62 + 0.2 * r.random()), wide * 0.66, left - 1)
            grow(((at[0] + end[0]) / 2, (at[1] + end[1]) / 2), a + r.choice((-1, 1)) * 0.8, long * 0.5, wide * 0.5, left - 1)
    grow((0, 0), math.pi / 2, 0.3, 0.014, 4)
    return c.done()


CELLS = [
    cluster(1, lobed, 46, 0.25, 0.2), strand(2, lance, 0.42, 0.085, 0.052), cluster(3, oval, 36, 0.3, 0.2, 7), spray(4),
    grass(5, 30, 0.2, 0.026), reeds(6), fern(7), carpet(8, 40, 0.13),
    lily(9), duckweed(10), strand(11, lance, 0.3, 0.05, 0.016, 2.6, 0.8, 0.07), cluster(12, oval, 74, 0.17, 0.27, 5, 1.4),
    petals(13), twigs(14), strand(15, oval, 0.2, 0.2, 0.1, 3.2, 0.9, 0.09, 0.15), litter(16),
]


def save(pixels, name):
    tall, wide = pixels.shape[:2]
    image = bpy.data.images.new(name, wide, tall, alpha=True)
    image.colorspace_settings.name = 'Non-Color'
    image.alpha_mode = 'CHANNEL_PACKED'
    image.pixels.foreach_set(pixels.astype(np.float32).ravel())
    image.filepath_raw = f'{OUT}/{name}.png'
    image.file_format = 'PNG'
    image.save()


atlas = np.vstack([np.hstack(CELLS[row * 4:row * 4 + 4]) for row in (3, 2, 1, 0)])
save(atlas, 'leaves')
print('BUILT flora', atlas.shape)
