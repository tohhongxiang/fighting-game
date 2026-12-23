import math, os, sys
import bpy, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from sculpt import *

LONG = 40.0
ROW = 1.0
SHOULDER, ELBOW, WRIST = (7.2, 3.9, -1.2), (11.4, 5.4, 1.2), (10.4, 1.05, 6.4)
THUMB = (9.3, 0.85, 6.7)
FINGERS = [(-1.05, 9.3), (-0.35, 10.0), (0.4, 10.1), (1.1, 9.5)]
SOCKETS = [((0, 8.2, 0.4), (0, 1, 0.45), 2.0), ((3.7, 6.7, 1.7), (0.4, 0.8, 0.6), 1.6), ((5.5, 4.0, 2.4), (0.75, 0.3, 0.8), 1.6), ((0, 4.4, 3.6), (0, 0.15, 1), 1.6)]
BONES = {
    'hips': ((0, 0.5, -7.0), (0, 1.6, -4.4), 4.2), 'spine': ((0, 1.6, -4.4), (0, 3.4, -2.2), 4.0), 'chest': ((0, 3.4, -2.2), (0, 6.6, 0.6), 4.4),
    'upper': (SHOULDER, ELBOW, 1.5), 'fore': (ELBOW, WRIST, 1.2), 'hand': (WRIST, (10.4, 0.95, 7.2), 0.9), 'thumb': (THUMB, (8.3, 0.45, 8.2), 0.5),
}
PARENTS = {'spine': 'hips', 'chest': 'spine', 'upper': 'chest', 'fore': 'upper', 'hand': 'fore', 'thumb': 'hand'}
MIDDLE = ('hips', 'spine', 'chest', 'top', 'low')
COLLARS = ('top', 'inner', 'outer', 'low')
for title, (at, way, r) in zip(COLLARS, SOCKETS):
    w = Vector(way).normalized()
    BONES[title] = (tuple(Vector(at) - w * 0.3), tuple(Vector(at) + w * 1.2), r * 0.95)
    PARENTS[title] = 'chest'
NECKS = {
    'Fire': dict(tall=0.8, fin=0.0, lean=0.7), 'Cold': dict(tall=0.95, fin=0.0, lean=1.2), 'Lightning': dict(tall=0.7, fin=0.0, lean=0.5),
    'Acid': dict(tall=1.15, fin=0.8, lean=0.7), 'Poison': dict(tall=1.0, fin=0.8, lean=0.9), 'Crown': dict(tall=0.9, fin=0.0, lean=0.8), 'Tail': dict(tall=1.0, fin=0.0, lean=0.8),
}


def ring(a, y, r):
    return Vector((math.sin(a) * r, y, -math.cos(a) * r))


def neck(kind, radius):
    """A neck of 40 m along y. Angle 0 is the belly: wide scutes. Shield plates cover the sides, and spikes or a fin run along the back."""
    k, b, rnd = NECKS[kind], Bits(), random.Random(9)
    rows, sides = int(LONG / ROW), 10
    for i in range(rows):
        y, r, far = i * ROW, radius(i * ROW), radius((i + 1) * ROW)
        pts = [ring(j / sides * math.tau, y, r * 0.93) for j in range(sides)] + [ring(j / sides * math.tau, y + ROW, far * 0.93) for j in range(sides)]
        faces = [(j, (j + 1) % sides + sides, (j + 1) % sides) for j in range(sides)] + [(j, j + sides, (j + 1) % sides + sides) for j in range(sides)]
        b.put((pts, faces, [[(0.3 + 0.12 * ((j + i) % 3), SKIN, 0.0)] * 3 for j in list(range(sides)) * 2]))
        arc = [-0.72, -0.26, 0.26, 0.72]
        front = [ring(a, y - 0.05, r * 0.98) for a in arc]
        lip = [ring(a, y + ROW * 1.12, far * (1.13 if abs(a) < 0.5 else 1.04)) for a in arc]
        root = [ring(a, y + ROW * 1.05, far * 0.92) for a in arc]
        faces = [(j, 4 + j, 5 + j, j + 1) for j in range(3)] + [(4 + j, 8 + j, 9 + j, 5 + j) for j in range(3)]
        b.put((front + lip + root, faces, [[(0.62 + 0.16 * (j == 1), BELLY, 0.0)] * 4 for j in range(3)] + [[(0.3, SKIN, 1.0)] * 4] * 3))
        for a in ((1.12, 1.78, 2.42) if i % 2 else (1.42, 2.1, 2.72)):
            for side in (1, -1):
                turn = a * side
                out = ring(turn, 0, 1)
                b.put(plate(ring(turn, y + ROW * 0.45, (r + far) * 0.47), out, (0, 1, 0), 1.75 * rnd.uniform(0.92, 1.1), r * 0.95, 0.2, 0.17, rnd.uniform(0.5, 0.72)))
        if i % 2 or k['fin']:
            tall = r * k['tall'] * (1.0 if i % 4 < 2 else 0.72)
            foot = Vector((0, y + 0.35, r * 0.85))
            t = horn([foot, foot + Vector((0, 0.32 * tall * k['lean'], tall * 0.75)), foot + Vector((0, tall * k['lean'], tall * 1.35))], 0.2 * r, 4, 5)
            b.put((t[0], t[1], [[(c[0] * 0.9 + 0.1, HORN, 0.0) for c in face] for face in t[2]]))
        if k['fin'] and i < rows - 1:
            tall = r * k['tall'] * k['fin']
            pts = [Vector((0, y + 0.35, r * 0.8)), Vector((0, y + 0.35 + tall * k['lean'] * 0.8, r * 0.85 + tall * 1.15)), Vector((0, y + 0.35 + ROW * 0.6 + tall * k['lean'] * 0.4, r * 0.85 + tall * 0.6)), Vector((0, y + 0.35 + ROW, far * 0.8)), Vector((0, y + 0.35 + ROW + tall * k['lean'] * 0.8, far * 0.85 + tall * 1.15))]
            faces = [(0, 1, 2), (0, 2, 3), (3, 2, 4)]
            b.put((pts, faces + [f[::-1] for f in faces], [[(0.5, SKIN, 0.3)] * 3] * 6))
    return b


def finger(x, z):
    """Root, raised knuckle and end of one long finger."""
    return (10.4 + x * 0.8, 0.95, 7.2), (10.4 + x * 1.25, 1.55, 0.5 * 7.2 + 0.5 * z), (10.4 + x * 1.5, 0.82, z)


for i, spot in enumerate(FINGERS):
    root, joint, end = finger(*spot)
    BONES[f'digit{i}'] = (root, joint, 0.36)
    BONES[f'tip{i}'] = (joint, end, 0.32)
    PARENTS[f'digit{i}'] = 'hand'
    PARENTS[f'tip{i}'] = f'digit{i}'


def torso(step):
    f = Field((-14.5, -3.4, -12.0), (14.5, 11.5, 11.6), step)
    f.add(f.ball((0, -0.4, -7.0), (4.4, 3.4, 4.4)))
    f.add(f.ball((0, 1.4, -3.6), (4.9, 4.2, 4.2)), 1.2)
    f.add(f.ball((0, 4.0, -0.9), (6.2, 4.4, 4.0)), 1.4)
    f.add(f.ball((2.3, 3.2, 1.9), (2.7, 3.0, 1.9)), 0.7)
    f.add(f.cone((0, -2.6, 1.0), (0, 3.0, 2.4), 2.6, 2.4), 1.2)
    f.add(f.cone((1.6, 7.0, -1.6), (6.6, 4.9, -1.6), 1.5, 1.6), 0.9)
    f.add(f.cone((0, 7.6, -1.4), (0, 1.6, -9.6), 1.5, 1.1), 1.4)
    f.add(f.ball((4.6, -0.6, -7.2), (2.7, 3.2, 3.6)), 0.8)
    for at, way, r in SOCKETS:
        a, w = V(*at), V(*way) / np.linalg.norm(way)
        f.add(f.cone(tuple(a - w * 3.2), tuple(a - w * 0.9), r * 1.3, r * 0.72), 1.0)
    f.add(f.ball((7.4, 4.3, -1.2), (2.2, 2.0, 2.1)), 0.6)
    f.add(f.cone(SHOULDER, ELBOW, 1.75, 1.15), 0.5)
    f.add(f.ball((9.2, 5.1, -0.1), (1.7, 1.35, 1.5)), 0.4)
    f.add(f.ball(ELBOW, 1.15), 0.3)
    f.add(f.cone((11.3, 5.0, 1.7), (10.9, 2.9, 4.2), 1.3, 1.2), 0.4)
    f.add(f.cone((10.9, 2.9, 4.2), WRIST, 1.15, 0.72), 0.3)
    f.add(f.cone((10.4, 1.0, 6.5), (10.4, 0.85, 7.4), 0.8, 0.88, (1.3, 0.68, 1)), 0.35)
    for x, z in FINGERS:
        root, k, end = finger(x, z)
        f.add(f.cone(root, k, 0.33, 0.27), 0.14)
        f.add(f.ball(k, 0.31), 0.06)
        f.add(f.cone(k, end, 0.27, 0.19), 0.06)
    f.add(f.cone(THUMB, (8.65, 1.0, 7.5), 0.34, 0.26), 0.14)
    f.add(f.cone((8.65, 1.0, 7.5), (8.3, 0.62, 8.2), 0.26, 0.18), 0.06)
    return f


def torso_hide(step):
    ob = low_copy(torso(step).mesh('high'), 4400)
    seen, b = Surface(ob), Bits()

    def colour(c, n):
        shade = 0.44 + 0.26 * n.y + 0.1 * n.z + 0.07 * math.sin(c.x * 3.1 + c.y * 2.3 + c.z * 2.7)
        return (shade, SKIN, 0.0)

    b.skin(ob, colour)
    open_ = lambda q: all((q - Vector((math.copysign(1, q.x) * a[0], a[1], a[2])) - Vector(w).normalized() * 0.6).length > r * 1.12 for a, w, r in SOCKETS)
    core = Vector((0, 2.6, -4.0))

    def scutes(path, wide, rows, side=1):
        """Belly plates along a path on the skin. Each one lies over the next, down to the keel."""
        line = curve(path, rows + 1)
        for i in range(rows):
            here, far = line[i], line[i + 1]
            flow = (far - here).normalized()
            w = wide[0] + (wide[1] - wide[0]) * i / max(rows - 1, 1)
            across = flow.cross((here - core).normalized()).normalized()
            n = 5
            strip = lambda q, out: [skin_at(q + across * w * (j / (n - 1) * 2 - 1), out * (1.0 if 0 < j < n - 1 else 0.6)) for j in range(n)]
            pts = strip(here - flow * 0.05, 0.12) + strip(here.lerp(far, 1.18), 0.4) + strip(here.lerp(far, 1.08), 0.0)
            faces = [(j, n + j, n + j + 1, j + 1) for j in range(n - 1)] + [(n + j, 2 * n + j, 2 * n + j + 1, n + j + 1) for j in range(n - 1)]
            rgb = [[(0.74 - 0.09 * abs(j - 1.5) + 0.05 * (i % 2), BELLY, 0.0)] * 4 for j in range(n - 1)] + [[(0.3, SKIN, 0.0)] * 4] * (n - 1)
            if ((pts[n] - pts[0]).cross(pts[1] - pts[0])).dot(pts[0] - core) < 0:
                faces = [f[::-1] for f in faces]
            b.put((pts, faces, rgb), side < 0)

    def skin_at(q, out):
        at = seen.tree.ray_cast(core, (q - core).normalized())[0]
        return at + (q - core).normalized() * out if at else q

    scutes([(0, 2.7, 4.6), (0, 1.4, 5.0), (0, 0.0, 4.6), (0, -1.6, 3.4)], (2.5, 3.0), 5)
    scutes([(0, 7.3, 3.0), (0, 6.6, 3.8), (0, 6.0, 4.4)], (1.3, 1.1), 2)
    scutes([(3.3, 5.7, 3.2), (2.7, 4.4, 4.2), (2.3, 3.2, 4.6), (1.9, 2.2, 4.8)], (1.15, 1.25), 4, -1)
    scutes([(5.3, 2.7, 3.2), (4.5, 1.9, 3.8), (3.3, 1.2, 4.4), (2.3, 0.6, 4.8)], (1.15, 1.3), 4, -1)
    shingles(b, seen, (0, 6.0, -0.8), (0, -0.4, -8.6), 11, (-1.5, 1.5, 7), 1.75, keep=open_, lift=0.26, ridge=0.2, shade=0.6, grow=0.85)
    for s in (1, -1):
        side = lambda q: Vector((q[0] * s, q[1], q[2]))
        shingles(b, seen, side((4.8, 4.6, -1.2)), side(ELBOW), 8, (-1.7, 1.7, 5), 1.35, up=(0, 1, -0.2), keep=open_, lift=0.3, shade=0.62)
        shingles(b, seen, side((11.3, 4.8, 1.8)), side((10.4, 1.2, 6.2)), 9, (-1.9, 1.9, 5), 1.15, up=(0.35, 0.7, 0.7), lift=0.28, shade=0.6, grow=0.65)
        shingles(b, seen, side((10.4, 0.8, 6.3)), side((10.4, 0.8, 7.8)), 3, (-1.0, 1.0, 4), 0.8, lift=0.22, shade=0.58)
        for (a, w, r) in SOCKETS:
            if a[0] == 0 and s < 0:
                continue
            w = Vector(w).normalized()
            a = Vector(a)
            top = w.orthogonal().normalized()
            for i in range(11):
                turn = i / 11 * math.tau
                out = top * math.cos(turn) + w.cross(top) * math.sin(turn)
                b.put(plate(side(a - w * 0.35 + out * r * 1.02), side(out), side(-w - out * 0.15), 1.6, r * 0.72, 0.2, 0.2, 0.56 + 0.1 * (i % 2)))
    return b


def claw(points, thick):
    pts, faces, tone = tube(curve(points, 8), lambda u: thick * (1 - u) ** 1.05 + 0.003, 5)
    return pts, faces, [[(0.4 + 0.6 * c[0],) * 3 for c in face] for face in tone]


def bones():
    b = Bits()
    for i in range(8):
        z = -1.2 - i * 1.15
        y = 7.4 - 0.78 * i
        b.put(horn([(0, y - 0.9, z), (0, y + 0.7, z - 0.7), (0, y + 1.9 - 0.12 * i, z - 2.3)], 0.55, 5, 5))
        b.put(horn([(2.0 + 0.1 * i, y - 1.6, z), (2.5 + 0.1 * i, y - 0.2, z - 0.7), (2.8 + 0.1 * i, y + 0.6, z - 1.9)], 0.38, 5, 5), True)
    for x, y, z, l in ((7.0, 5.9, -1.6, 2.4), (8.3, 6.0, -1.0, 2.0), (6.0, 6.3, -2.6, 2.0), (11.6, 6.0, 0.7, 2.1)):
        b.put(horn([(x, y - 0.5, z), (x + 0.35 * l, y + 0.45 * l, z - 0.3 * l), (x + 0.5 * l, y + 0.75 * l, z - 0.95 * l)], 0.42, 6, 5), True)
    for x, y, z in ((11.75, 4.3, 3.0), (11.6, 3.2, 4.3), (11.3, 2.2, 5.3)):
        b.put(horn([(x - 0.3, y, z), (x + 0.5, y + 0.5, z - 0.2), (x + 1.0, y + 0.6, z - 0.9)], 0.26, 5, 5), True)
    for x, z in FINGERS:
        _, joint, end = map(Vector, finger(x, z))
        way = (end - joint).normalized()
        b.put(claw([end - way * 0.2, end + way * 0.45 + Vector((0, -0.02, 0)), end + way * 0.88 + Vector((0, -0.17, 0)), end + way * 1.2 + Vector((0, -0.45, 0))], 0.3), True)
    end, way = Vector((8.3, 0.62, 8.2)), Vector((-0.35, -0.38, 0.7)).normalized()
    b.put(claw([end - way * 0.2, end + way * 0.5, end + way * 0.95 + Vector((0, -0.12, 0)), end + way * 1.25 + Vector((0, -0.36, 0))], 0.25), True)
    return b


def rig(bits):
    """One mesh on a skeleton. A plate or a claw follows one place, so armour stays stiff and the skin below it bends."""
    names, ends = [], []
    for title, (a, z, r) in BONES.items():
        for side in ((1,) if title in MIDDLE else (1, -1)):
            names.append(title if title in MIDDLE else title + ('_l' if side < 0 else '_r'))
            ends.append((Vector((a[0] * side, *a[1:])), Vector((z[0] * side, *z[1:])), r))

    def weights(p):
        w = []
        for i, (a, z, r) in enumerate(ends):
            d = z - a
            t = min(max((p - a).dot(d) / d.dot(d), 0), 1)
            w.append(((1.0 / max((p - a - d * t).length / r, 0.12)) ** 5, i))
        best = sorted(w, reverse=True)[:3]
        total = sum(x for x, _ in best)
        return [(i, x / total) for x, i in best if x / total > 0.03]

    anchor = {}
    for p, o in zip(bits.pts, bits.owner):
        anchor.setdefault(o, p)
    return names, ends, [weights(p if o < 0 else anchor[o]) for p, o in zip(bits.pts, bits.owner)]


def skeleton(ends, names):
    data = bpy.data.armatures.new('Rig')
    ob = bpy.data.objects.new('Rig', data)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode='EDIT')
    for name, (a, z, _) in zip(names, ends):
        bone = data.edit_bones.new(name)
        bone.head, bone.tail = a, z
        title, _, side = name.partition('_')
        parent = PARENTS.get(title)
        if parent:
            bone.parent = data.edit_bones[parent if parent in MIDDLE else f'{parent}_{side}']
    bpy.ops.object.mode_set(mode='OBJECT')
    return ob


def dressed(bits, name, rigged):
    names, _, weights = rig(bits)
    ob = bits.mesh(name)
    groups = [ob.vertex_groups.new(name=n) for n in names]
    for v, row in enumerate(weights):
        for i, w in row:
            groups[i].add([v], w, 'REPLACE')
    ob.parent = rigged
    ob.modifiers.new('rig', 'ARMATURE').object = rigged
    return ob


def stump():
    flesh, bone = Bits(), Bits()
    pts, faces, tone = [Vector((0, 0.16, 0))], [], [1.0]
    n = 12
    for r_, (r, h, t) in enumerate(((0.35, 0.05, 0.8), (0.8, 0.1, 0.35), (1.0, -0.4, 0.0))):
        for j in range(n):
            w = j / n * math.tau
            q = r * (1 + 0.08 * math.sin(j * 5.0 + r_))
            pts.append(Vector((math.cos(w) * q, h + 0.09 * math.sin(j * 3.7 + r_ * 2), math.sin(w) * q)))
            tone.append(t)
        for j in range(n):
            k = (j + 1) % n
            o = 1 + r_ * n
            faces.append((0, o + k, o + j) if r_ == 0 else (o - n + j, o - n + k, o + k, o + j))
    flesh.put(toned(pts, faces, tone))
    bone.put(tube([Vector((0, -0.2, 0.12)), Vector((0, 0.25, 0.12)), Vector((0.03, 0.55, 0.14))], lambda u: 0.26 - 0.08 * u, 6))
    for j in range(9):
        w = j / 9 * math.tau
        o = Vector((math.cos(w), 0, math.sin(w)))
        flesh.put(horn([o * 0.92 + Vector((0, -0.3, 0)), o * 0.98 + Vector((0, 0.15, 0)), o * (0.85 + 0.3 * math.sin(j * 2.3)) + Vector((0, 0.4 + 0.35 * abs(math.sin(j * 1.7)), 0))], 0.22, 4, 4))
    return flesh, bone
