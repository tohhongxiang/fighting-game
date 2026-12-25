"""A mesh on a skeleton. bones: title -> (start, end, radius). A title outside middle gets a left and a right bone."""
import bpy
from mathutils import Vector


def rig(bits, bones, middle):
    """One mesh on a skeleton. A plate or a claw follows one place, so armour stays stiff and the skin below it bends."""
    names, ends = [], []
    for title, (a, z, r) in bones.items():
        for side in ((1,) if title in middle else (1, -1)):
            names.append(title if title in middle else title + ('_l' if side < 0 else '_r'))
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


def skeleton(ends, names, parents, middle):
    data = bpy.data.armatures.new('Rig')
    ob = bpy.data.objects.new('Rig', data)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode='EDIT')
    for name, (a, z, _) in zip(names, ends):
        bone = data.edit_bones.new(name)
        bone.head, bone.tail = a, z
        title, _, side = name.partition('_')
        parent = parents.get(title)
        if parent:
            bone.parent = data.edit_bones[parent if parent in middle else f'{parent}_{side}']
    bpy.ops.object.mode_set(mode='OBJECT')
    return ob


def dressed(bits, name, rigged, bones, middle, fixed=None):
    """fixed gives the bone of each point that must not blend, or None."""
    names, _, weights = rig(bits, bones, middle)
    for v, bone in enumerate(fixed or []):
        if bone:
            weights[v] = [(names.index(bone), 1.0)]
    ob = bits.mesh(name)
    groups = [ob.vertex_groups.new(name=n) for n in names]
    for v, row in enumerate(weights):
        for i, w in row:
            groups[i].add([v], w, 'REPLACE')
    ob.parent = rigged
    ob.modifiers.new('rig', 'ARMATURE').object = rigged
    return ob
