"""Builds the Hydra: blender -b --factory-startup -P build.py -- <part> <out folder>. Parts: Fire Cold Lightning Acid Poison Crown Trunk Body."""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from head import *
from trunk import *

part, out = sys.argv[sys.argv.index('--') + 1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
keep = []


def empty(name):
    ob = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(ob)
    keep.append(ob)
    return ob


def under(parent, bits, name):
    ob = bits.mesh(parent.name + name)
    ob.parent = parent
    keep.append(ob)


girth = lambda y: 0.68 + 0.3 * float(smooth(2, 18, y))
if part == 'Body':
    hide_, horn_ = torso_hide(0.09), bones()
    names, ends, _ = rig(hide_, BONES, MIDDLE)
    rigged = skeleton(ends, names, PARENTS, MIDDLE)
    keep += [rigged, dressed(hide_, 'BodyHide', rigged, BONES, MIDDLE), dressed(horn_, 'BodyHorn', rigged, BONES, MIDDLE)]
elif part == 'Trunk':
    under(empty('Tail'), neck('Tail', lambda y: 0.12 + 1.3 * float(smooth(0, 34, y))), 'Hide')
    cut = empty('Stump')
    flesh, bone = stump()
    under(cut, flesh, 'Flesh')
    under(cut, bone, 'Bone')
else:
    top, low = empty(part + 'Skull'), empty(part + 'Jaw')
    for bits, name, lower in parts(part, KINDS[part], 0.02):
        under(low if lower else top, bits, name)
    under(empty(part + 'Neck'), neck(part, girth), 'Hide')
bpy.ops.object.select_all(action='DESELECT')
for ob in keep:
    ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=f'{out}/{part.lower()}.glb', use_selection=True, export_yup=False, export_materials='NONE', export_texcoords=False, export_vertex_color='ACTIVE', export_active_vertex_color_when_no_material=True, export_animations=False, export_apply=False)
print('BUILT', part, [(o.name, len(o.data.polygons)) for o in keep if o.type == 'MESH'])
