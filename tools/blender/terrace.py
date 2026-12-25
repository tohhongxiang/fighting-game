"""Builds the things on Medusa's terrace: blender -b --factory-startup -P terrace.py -- <out folder>"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(__file__))
import bpy
from mathutils import Matrix
from sculpt import *

tint = lambda h: tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
STEEL, DARK, PALE, WOOD, STONE = map(tint, ('8d9aa6', '4d5963', 'd5dce2', 'a08c74', 'a9adb0'))


def block(b, size, at, colour, turn=(0, 0, 0), top=(1, 1)):
    x, y, z = (s / 2 for s in size)
    move = Matrix.Translation(at) @ Matrix.Rotation(turn[1], 4, 'Y') @ Matrix.Rotation(turn[0], 4, 'X') @ Matrix.Rotation(turn[2], 4, 'Z')
    pts = [move @ Vector((sx * x * (top[0] if sy > 0 else 1), sy * y, sz * z * (top[1] if sy > 0 else 1))) for sy in (-1, 1) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    faces = [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
    b.put((pts, faces, [[colour] * 4] * 6))


def drum(b, radius, tall, at, colour, sides=14, top=1.0):
    pts = [Vector(at) + Vector((math.cos(i / sides * math.tau) * r, y, math.sin(i / sides * math.tau) * r)) for r, y in ((radius, 0), (radius * top, tall)) for i in range(sides)]
    faces = [(i, sides + i, sides + (i + 1) % sides, (i + 1) % sides) for i in range(sides)] + [tuple(range(sides, 2 * sides))[::-1]]
    b.put((pts, faces, [[colour] * 4] * sides + [[colour] * sides]))


def person(pose):
    f = Field((-1.1, -0.05, -1.1), (1.1, 2.3, 1.1), 0.035)
    hip, neck, head, legs, arms = {
        0: ((0, 0.95, 0), (0.02, 1.5, -0.08), (0.04, 1.72, -0.12), [((-0.3, 0.05, 0.35), (-0.2, 0.55, 0.25)), ((0.2, 0.05, -0.35), (0.18, 0.5, -0.05))], [((-0.42, 1.45, 0.25), (-0.12, 1.85, 0.42)), ((0.42, 1.5, 0.2), (0.16, 1.95, 0.36))]),
        1: ((0, 0.5, -0.1), (0, 1.05, 0.1), (0, 1.28, 0.18), [((-0.2, 0.05, -0.5), (-0.2, 0.08, 0.15)), ((0.24, 0.05, 0.4), (0.24, 0.52, 0.35))], [((-0.4, 0.85, 0.3), (-0.18, 1.25, 0.45)), ((0.42, 0.95, 0.35), (0.3, 1.35, 0.6))]),
        2: ((0, 0.95, 0), (0.04, 1.48, 0.2), (0.06, 1.7, 0.3), [((-0.16, 0.05, -0.62), (-0.14, 0.5, -0.2)), ((0.16, 0.12, 0.6), (0.16, 0.62, 0.42))], [((-0.38, 1.25, 0.45), (-0.36, 1.3, 0.8)), ((0.36, 1.15, -0.1), (0.42, 0.95, -0.4))]),
    }[pose]
    f.add(f.cone(hip, neck, 0.2, 0.23, (1.15, 1, 0.85), False))
    f.add(f.cone(neck, head, 0.1, 0.1, (1, 1, 1), False), 0.08)
    f.add(f.ball(head, (0.15, 0.19, 0.17), False), 0.04)
    f.add(f.cone(hip, (hip[0], hip[1] - 0.35, hip[2]), 0.24, 0.34, (1.1, 1, 0.9), False), 0.12)
    for (foot, knee), side in zip(legs, (-1, 1)):
        top = (hip[0] + 0.12 * side, hip[1], hip[2])
        f.add(f.cone(top, knee, 0.15, 0.11, (1, 1, 1), False), 0.08)
        f.add(f.cone(knee, foot, 0.1, 0.08, (1, 1, 1), False), 0.05)
        f.add(f.cone(foot, (foot[0], 0.05, foot[2] + 0.16), 0.08, 0.07, (1, 1, 1), False), 0.04)
    for (elbow, hand), side in zip(arms, (-1, 1)):
        top = (neck[0] + 0.24 * side, neck[1] - 0.06, neck[2])
        f.add(f.cone(top, elbow, 0.1, 0.08, (1, 1, 1), False), 0.08)
        f.add(f.cone(elbow, hand, 0.075, 0.07, (1, 1, 1), False), 0.04)
    b = Bits()
    b.skin(low_copy(f.mesh('p'), 420, False), lambda c, n: STONE)
    drum(b, 0.75, 0.1, (0, 0, 0), STONE, 9, 0.9)
    return b


def fountain():
    b = Bits()
    n = 18
    for i in range(n):
        a = i / n * math.tau
        block(b, (2.55, 1.5, 1.0), (math.cos(a) * 7.0, 0.6, math.sin(a) * 7.0), STONE, (0, -a + math.pi / 2, 0), (0.98, 0.7))
    drum(b, 1.6, 1.6, (0, 0, 0), STONE, 12, 0.7)
    drum(b, 0.7, 3.0, (0, 1.4, 0), STONE, 9, 0.8)
    drum(b, 0.9, 0.7, (0, 3.9, 0), STONE, 14, 3.2)
    drum(b, 0.45, 2.2, (0, 4.4, 0), STONE, 8, 0.7)
    drum(b, 0.5, 0.5, (0, 6.3, 0), STONE, 12, 2.4)
    return b


def tram():
    b = Bits()
    for x in (-5.2, 5.2):
        block(b, (9.6, 0.7, 3.3), (x, 0.9, 0), STONE)
        block(b, (9.8, 1.5, 3.5), (x, 1.9, 0), STONE)
        block(b, (9.4, 1.5, 3.2), (x, 3.35, 0), STONE, (0, 0, 0), (1.0, 0.94))
        block(b, (9.8, 0.5, 3.4), (x, 4.3, 0), STONE, (0, 0, 0), (0.96, 0.8))
        for i in range(6):
            for s in (1, -1):
                block(b, (0.22, 1.5, 0.12), (x - 4.4 + i * 1.76, 3.35, 1.66 * s), STONE)
        for k in (-3.0, 3.0):
            block(b, (1.8, 0.6, 2.8), (x + k, 0.35, 0), STONE)
    block(b, (0.9, 3.0, 2.6), (0, 2.3, 0), STONE)
    block(b, (0.2, 1.6, 0.2), (-4.6, 5.2, 0), STONE, (0, 0, 0.6))
    return b


def panel():
    b = Bits()
    for x in (-3.0, 3.0):
        block(b, (0.3, 5.3, 0.36), (x, 2.65, 0), STEEL)
        block(b, (0.5, 0.3, 1.9), (x, 0.15, 0), DARK, (0, 0, 0), (0.8, 0.8))
        block(b, (0.18, 1.7, 0.18), (x, 0.9, 0.5), DARK, (-0.5, 0, 0))
        block(b, (0.18, 1.7, 0.18), (x, 0.9, -0.5), DARK, (0.5, 0, 0))
    block(b, (6.3, 0.32, 0.4), (0, 5.25, 0), STEEL)
    block(b, (6.3, 0.4, 0.42), (0, 0.42, 0), STEEL)
    block(b, (0.12, 4.6, 0.2), (0, 2.8, 0), STEEL)
    return b


def gondola():
    b = Bits()
    block(b, (6.2, 0.3, 2.2), (0, 0, 0), WOOD)
    for z in (-1.05, 1.05):
        for y in (0.9, 1.7):
            block(b, (6.2, 0.14, 0.12), (0, y, z), STEEL)
        for i in range(5):
            block(b, (0.14, 1.7, 0.12), (-3.0 + i * 1.5, 0.85, z), STEEL)
    for x in (-3.05, 3.05):
        block(b, (0.2, 2.4, 2.2), (x, 1.2, 0), DARK, (0, 0, 0), (1, 0.3))
        block(b, (0.9, 0.7, 0.9), (x * 0.9, 2.5, 0), PALE)
    for i in range(3):
        block(b, (1.5, 1.9, 0.12), (-1.8 + i * 1.8, 1.2, 0.3 - 0.3 * i), PALE, (0.16, 0, 0))
    return b


def cable():
    b = Bits()
    for x in (-2.75, 2.75):
        block(b, (0.1, 1.0, 0.1), (x, 0.5, 0), DARK)
    return b


def shard():
    pts = [Vector(p) for p in ((0, -1.6, 0), (0.35, 0.2, 0.05), (0.05, 1.0, 0), (-0.3, 0.3, 0.05), (0, 0.2, 0.16), (0, 0.2, -0.12))]
    faces = [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (1, 0, 5), (2, 1, 5), (3, 2, 5), (0, 3, 5)]
    return Bits().put((pts, faces, [[tint('cfe6f2')] * 3] * 8))


out = sys.argv[sys.argv.index('--') + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
keep = []
for title, bits in {'Person0': person(0), 'Person1': person(1), 'Person2': person(2), 'Fountain': fountain(), 'Tram': tram(), 'Panel': panel(), 'Gondola': gondola(), 'Cable': cable(), 'Shard': shard()}.items():
    hub = bpy.data.objects.new(title, None)
    bpy.context.collection.objects.link(hub)
    ob = bits.mesh(title + 'Skin')
    ob.data.shade_flat()
    ob.parent = hub
    keep += [hub, ob]
bpy.ops.object.select_all(action='DESELECT')
for ob in keep:
    ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=f'{out}/terrace.glb', use_selection=True, export_yup=False, export_materials='NONE', export_texcoords=False, export_vertex_color='ACTIVE', export_active_vertex_color_when_no_material=True, export_animations=False, export_apply=False)
print('BUILT', [(o.name, len(o.data.polygons)) for o in keep if o.type == 'MESH'])
