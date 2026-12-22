"""Builds the Hydra: blender -b --factory-startup -P build.py -- <part> <out folder>. Parts: Fang Marsh Flame Crown Trunk."""
import os, sys, time
sys.path.insert(0, os.path.dirname(__file__))
from head import *
from trunk import *

part, out = sys.argv[sys.argv.index('--') + 1:][:2]
STEP, TRIS, SIZE = 0.0125, 9000, 1024
bpy.ops.wm.read_factory_settings(use_empty=True)
keep = []


def empty(name):
    ob = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(ob)
    keep.append(ob)
    return ob


def under(parent, ob, name):
    ob.name = parent.name + name
    ob.data.name = ob.name
    ob.parent = parent
    ob.data.materials.clear()
    keep.append(ob)


def baked(high, parent, tris, size, cage, mirror=True):
    low = low_copy(high, 'low', tris, mirror)
    bake(high, low, size, f'{out}/{parent.name.lower()}', cage)
    while low.data.color_attributes:
        low.data.color_attributes.remove(low.data.color_attributes[0])
    paint(low, 'Color', np.zeros((len(low.data.vertices), 3), np.float32))
    under(parent, low, 'Hide')


if part != 'Trunk':
    k = KINDS[part]
    top, low = empty(part + 'Skull'), empty(part + 'Jaw')
    for parent, field, lower in ((top, skull, False), (low, jaw, True)):
        high = field(k, STEP).mesh('high')
        dress(high, k, part, lower)
        baked(high, parent, TRIS if not lower else TRIS * 0.6, SIZE, 0.05)
    bone = teeth_up(k)
    for bits, parent, name in ((bone, top, 'Bone'), (ornaments(part, k), top, 'Horn'), (teeth_low(k), low, 'Bone'), (beard(part, k), low, 'Horn'), (mouth(k, False), top, 'Flesh'), (mouth(k, True), low, 'Flesh'), (eyes(k), top, 'Eyes'), (web(part), top, 'Web')):
        if bits:
            under(parent, bits.mesh('bits'), name)
else:
    height, normal, mask = hide_tile(1024)
    save(normal, f'{out}/neck_n.png')
    save(mask, f'{out}/neck_m.png')
    from numpy import interp
    girth = lambda y: 0.6 + 0.6 * float(smooth(0, 18, np.float32(y)))
    under(empty('Neck'), neck(height, 'neck', girth, 1.0), 'Hide')
    under(empty('Tail'), neck(height, 'tail', lambda y: 0.1 + 1.1 * float(smooth(0, 34, np.float32(y))), 1.3), 'Hide')
    trunk, limb = empty('Body'), empty('Arm')
    high = body(0.075).mesh('high')
    dress_body(high)
    baked(high, trunk, 14000, 2048, 0.35)
    under(trunk, body_bones().mesh('bits'), 'Horn')
    high = arm(0.04).mesh('high')
    dress_arm(high)
    baked(high, limb, 7000, 1024, 0.18, False)
    under(limb, arm_bones().mesh('bits'), 'Horn')
    cut = empty('Stump')
    flesh, bone = stump()
    under(cut, flesh.mesh('bits'), 'Flesh')
    under(cut, bone.mesh('bits'), 'Bone')
bpy.ops.object.select_all(action='DESELECT')
for ob in keep:
    ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=f'{out}/{part.lower()}.glb', use_selection=True, export_yup=False, export_materials='NONE', export_tangents=True, export_vertex_color='ACTIVE', export_active_vertex_color_when_no_material=True, export_animations=False)
print('BUILT', part, [(o.name, len(o.data.polygons)) for o in keep if o.data])
