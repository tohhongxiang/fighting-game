"""Quick look at one head while sculpting: blender -b -P look.py -- <Kind> <out.png>"""
import os, re, sys
sys.path.insert(0, os.path.dirname(__file__))
from head import *

kind, out = sys.argv[sys.argv.index('--') + 1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
k = KINDS[kind]
table = open(os.path.join(os.path.dirname(__file__), '../../game/hide.gd')).read()
row = re.search(kind.lower() + r' = \{(.*?)\}', table)[1]
PAINT = [re.search(name + r' = Color\("(\w+)"\)', row)[1] for name in ('deep', 'skin', 'armour', 'horn', 'glow')]
tint = lambda h: tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
deep, skin_, armour, horn_, glow = map(tint, PAINT)
mix = lambda a, b, u: tuple(x + (y - x) * u for x, y in zip(a, b))


def shown(name, c):
    if name == 'Hide':
        base = {0: skin_, 1: mix(armour, horn_, 0.6), 2: armour, 3: horn_}[round(c[1] * 3)]
        return mix(mix(deep, base, min(max(c[0], 0), 1)), glow, c[2])
    return {'Bone': mix((0.25, 0.18, 0.1), (0.85, 0.8, 0.68), c[0]), 'Horn': mix(deep, horn_, c[0] ** 0.6), 'Flesh': mix((0.12, 0.02, 0.04), glow, c[0]), 'Eyes': glow, 'Web': mix(skin_, glow, 0.25 + 0.5 * c[0])}[name]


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
    b.inputs['Emission Strength'].default_value = {'Eyes': 3.0, 'Flesh': 0.5, 'Web': 0.25}.get(name, 0.0)
    return m


lower = []
for bits, name, under in parts(kind, k, 0.03):
    bits.rgb = [[shown(name, c) for c in face] for face in bits.rgb]
    o = bits.mesh('b')
    o.data.shade_flat()
    o.data.materials.append(mat(name))
    print(name, under, len(o.data.polygons))
    if under:
        lower.append(o)
import mathutils
turn = mathutils.Matrix.Translation(Vector(HINGE)) @ mathutils.Matrix.Rotation(0.42, 4, 'X')
for o in lower:
    o.matrix_world = turn
sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.samples = 48; sc.cycles.use_denoising = True
pr = bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type = 'OPTIX'; pr.refresh_devices()
sc.cycles.device = 'GPU'
sc.render.resolution_x, sc.render.resolution_y = 900, 700
sc.view_settings.view_transform = 'AgX'
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.35, 0.4, 0.42, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 0.7
for at, power, col in (((5, 7, 5), 900, (1, 0.95, 0.85)), ((-6, 5, -5), 1400, (0.7, 0.85, 1)), ((0, -3, 6), 90, glow)):
    l = bpy.data.lights.new('l', 'AREA'); l.energy = power; l.color = col; l.size = 2
    o = bpy.data.objects.new('l', l); o.location = at; bpy.context.collection.objects.link(o)
    o.rotation_euler = (-Vector(at)).to_track_quat('-Z', 'Y').to_euler()
cam = bpy.data.cameras.new('c'); cam.lens = 50; co = bpy.data.objects.new('c', cam); bpy.context.collection.objects.link(co); sc.camera = co
base, ext = os.path.splitext(out)
for i, at in enumerate(((5.4, 2.2, 9.6), (0.6, 4.4, 10.6), (10.6, 1.0, 1.2), (-5.4, 6.0, 7.0))):
    d = Vector((0, 0.6, 0.2)) - Vector(at)
    z = -d.normalized(); x = Vector((0, 1, 0)).cross(z).normalized(); y = z.cross(x)
    co.matrix_world = mathutils.Matrix((( x[0], y[0], z[0], at[0]), (x[1], y[1], z[1], at[1]), (x[2], y[2], z[2], at[2]), (0, 0, 0, 1)))
    sc.render.filepath = f'{base}_{i}.png'
    bpy.ops.render.render(write_still=True)
