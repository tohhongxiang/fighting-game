"""Quick look at one head while sculpting: blender -b -P look.py -- <Kind> <out.png> [step]"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from head import *

kind, out = sys.argv[sys.argv.index('--') + 1:][:2]
step = float(sys.argv[-1]) if sys.argv[-1].startswith('0') else 0.022
bpy.ops.wm.read_factory_settings(use_empty=True)
k = KINDS[kind]
top, low = skull(k, step).mesh('Skull'), jaw(k, step).mesh('Jaw')
dress(top, k, kind, False)
dress(low, k, kind, True)


def mat(color, rough, emit=None, attr=None, metal=0.0):
    m = bpy.data.materials.new('m')
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value = (*color, 1)
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metal
    if attr:
        nt = m.node_tree
        at = nt.nodes.new('ShaderNodeVertexColor'); at.layer_name = attr
        sp = nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(at.outputs[0], sp.inputs[0])
        mx = nt.nodes.new('ShaderNodeMix'); mx.data_type = 'RGBA'
        mx.inputs[6].default_value = (*[c * 0.12 for c in color], 1); mx.inputs[7].default_value = (*color, 1)
        nt.links.new(sp.outputs[0], mx.inputs[0])
        pl = nt.nodes.new('ShaderNodeMix'); pl.data_type = 'RGBA'; pl.inputs[7].default_value = (0.13, 0.12, 0.115, 1)
        nt.links.new(sp.outputs[1], pl.inputs[0]); nt.links.new(mx.outputs[2], pl.inputs[6]); nt.links.new(pl.outputs[2], b.inputs['Base Color'])
        b.inputs['Emission Color'].default_value = (*emit, 1); nt.links.new(sp.outputs[2], b.inputs['Emission Strength'])
    elif emit:
        b.inputs['Emission Color'].default_value = (*emit, 1); b.inputs['Emission Strength'].default_value = 2.5
    return m


GLOW = {'Fang': (0.7, 0.3, 1), 'Marsh': (0.4, 1, 0.1), 'Flame': (1, 0.35, 0.03), 'Crown': (1, 0.7, 0.25)}[kind]
HIDE = {'Fang': (0.05, 0.06, 0.09), 'Marsh': (0.03, 0.09, 0.05), 'Flame': (0.1, 0.03, 0.015), 'Crown': (0.06, 0.03, 0.1)}[kind]
hide, bone, flesh, eye = mat(HIDE, 0.45, GLOW, 'mask'), mat((0.6, 0.53, 0.4), 0.4), mat((0.16, 0.02, 0.05), 0.2, GLOW), mat(GLOW, 0.2, GLOW)
flesh.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = 0.25
lower = [low]
top.data.materials.append(hide); low.data.materials.append(hide)
for bits, m, under in ((teeth_up(k), bone, 0), (ornaments(kind, k), bone, 0), (teeth_low(k), bone, 1), (beard(kind, k), bone, 1), (mouth(k, False), flesh, 0), (mouth(k, True), flesh, 1), (eyes(k), eye, 0), (web(kind), hide, 0)):
    if bits:
        o = bits.mesh('b'); o.data.materials.append(m)
        if under: lower.append(o)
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
for at, power, col in (((5, 7, 5), 900, (1, 0.95, 0.85)), ((-6, 5, -5), 1400, (0.7, 0.85, 1)), ((0, -3, 6), 90, GLOW)):
    l = bpy.data.lights.new('l', 'AREA'); l.energy = power; l.color = col; l.size = 2
    o = bpy.data.objects.new('l', l); o.location = at; bpy.context.collection.objects.link(o)
    o.rotation_euler = (-Vector(at)).to_track_quat('-Z', 'Y').to_euler()
cam = bpy.data.cameras.new('c'); cam.lens = 50; co = bpy.data.objects.new('c', cam); bpy.context.collection.objects.link(co); sc.camera = co
base, ext = os.path.splitext(out)
for i, at in enumerate(((4.6, 1.7, 8.2), (0.5, 3.4, 9.2), (8.6, 0.6, 1.2), (-4.5, 4.8, 6.0))):
    d = Vector((0, 0.35, 0.5)) - Vector(at)
    z = -d.normalized(); x = Vector((0, 1, 0)).cross(z).normalized(); y = z.cross(x)
    co.matrix_world = mathutils.Matrix((( x[0], y[0], z[0], at[0]), (x[1], y[1], z[1], at[1]), (x[2], y[2], z[2], at[2]), (0, 0, 0, 1)))
    sc.render.filepath = f'{base}_{i}.png'
    bpy.ops.render.render(write_still=True)
