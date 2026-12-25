extends RefCounted

const Build = preload("res://build.gd")
const Spine = preload("res://spine.gd")
const HIDE = preload("res://shaders/hide.gdshader")
const NECK = preload("res://shaders/neck.gdshader")
const NECK_INK = preload("res://shaders/neck_ink.gdshader")
const HORN = preload("res://shaders/horn.gdshader")
const FLESH = preload("res://shaders/flesh.gdshader")
const EYE = preload("res://shaders/eye.gdshader")
const INK := 0.042
const KINDS := ["Hide", "Eyes", "Flesh", "Web", "Bone", "Horn"]
const ELEMENTS := ["acid", "lightning", "cold", "fire", "poison"]
const SCALE := 0
const PLATE := 1
const FUR := 2
const METAL := 3
const SKIN := 4
const LEATHER := 5
const LOOKS := {
	fire = {deep = Color("3a0b10"), skin = Color("a32a1c"), armour = Color("c9a46a"), belly = Color("e8b06a"), horn = Color("dcc48e"), glow = Color("ff6a10"), mail = Color("c23c22"), touch = 2, soak = 1.0},
	cold = {deep = Color("2b3d58"), skin = Color("8198ae"), armour = Color("bccbd8"), belly = Color("b3cbdb"), horn = Color("cfe6f4"), glow = Color("8fdcff"), touch = 1, soak = 0.7},
	lightning = {deep = Color("0e1c46"), skin = Color("2352a8"), armour = Color("4d8ae0"), belly = Color("c9bd95"), horn = Color("d6c192"), glow = Color("4aa0ff"), touch = 4, soak = 1.0},
	acid = {deep = Color("0a0a12"), skin = Color("2a2b3a"), armour = Color("555a70"), belly = Color("a8b07a"), horn = Color("cfc6a6"), glow = Color("c4ff1a"), touch = 3, soak = 1.0},
	poison = {deep = Color("0a2616"), skin = Color("1f7f42"), armour = Color("5db84e"), belly = Color("b9c77a"), horn = Color("ddd6a2"), glow = Color("b03cff"), touch = 5, soak = 1.0},
	crown = {deep = Color("2a1024"), skin = Color("6e2f48"), armour = Color("e0b552"), belly = Color("ecd090"), horn = Color("f2e2b4"), glow = Color("ffd070"), mail = Color("8f3d57"), makes = Vector4i(SCALE, PLATE, METAL, METAL), soak = 0.8},
	minotaur = {deep = Color("07060f"), skin = Color("26285e"), armour = Color("191838"), belly = Color("a8742c"), horn = Color("cfc0a0"), glow = Color("ffb52a"), makes = Vector4i(FUR, METAL, FUR, PLATE)},
	labrys = {deep = Color("121118"), skin = Color("5a3c2c"), armour = Color("5d6274"), belly = Color("a8742c"), horn = Color("b4bac8"), glow = Color("ffb52a"), makes = Vector4i(LEATHER, METAL, METAL, METAL)},
	gorgon = {deep = Color("14120f"), skin = Color("b9beb8"), armour = Color("966d34"), belly = Color("1f5a3c"), horn = Color("d9cfa8"), glow = Color("ffbe2e"), makes = Vector4i(SKIN, SCALE, METAL, METAL), film = 0.6},
	serpent = {deep = Color("04100d"), skin = Color("0f382b"), armour = Color("1a573c"), belly = Color("cbbd8c"), horn = Color("d8c078"), glow = Color("ffbe2e"), makes = Vector4i(SCALE, PLATE, SCALE, PLATE), grid = 2.6, tall = 1.1, film = 0.7, marking = 0.85},
	asp = {deep = Color("06140f"), skin = Color("1b5a3a"), armour = Color("367541"), belly = Color("cfc88e"), horn = Color("dccf9c"), glow = Color("ffbe2e"), grid = 2.0, film = 0.7, marking = 0.4},
	trunk = {deep = Color("171628"), skin = Color("3d3f62"), armour = Color("6a6d96"), belly = Color("c4ad84"), horn = Color("d2c3a0"), glow = Color("9443ff"), grid = 2.4, soak = 1.0},
}

var paints: Array[ShaderMaterial] = []
var _look: Dictionary


func _init(kind: String) -> void:
	_look = LOOKS[kind]


func wear(part: Node3D, bends := false, ink := INK) -> void:
	for mesh: MeshInstance3D in part.find_children("*", "MeshInstance3D", false, false):
		var kind: String = KINDS.filter(func(k: String) -> bool: return mesh.name.ends_with(k))[0]
		var paint := ShaderMaterial.new()
		paint.shader = {Hide = NECK if bends else HIDE, Eyes = EYE, Flesh = FLESH, Web = FLESH}.get(kind, HORN)
		for title: String in _look:
			paint.set_shader_parameter(title, _look[title])
		if bends:
			paint.set_shader_parameter("armour", _look.get("mail", _look.armour))
		if kind == "Hide":
			for title: String in ["deep", "skin", "armour", "belly"]:
				paint.set_shader_parameter("trunk_" + title, LOOKS.trunk[title])
		elif kind == "Web":
			paint.set_shader_parameter("meat", _look.skin)
			paint.set_shader_parameter("web", 1.0)
			paint.set_shader_parameter("base", 0.5)
		elif kind == "Bone":
			paint.set_shader_parameter("horn", Color("f1e8cf"))
			paint.set_shader_parameter("deep", Color("6a5238"))
		if kind in ["Hide", "Horn"]:
			paint.next_pass = _ink(bends, ink)
		mesh.material_override = paint
		mesh.layers = Build.WORLD | Build.ACTORS
		paints.append(paint)


func _ink(bends: bool, width: float) -> Material:
	if not bends:
		return Build.paint(Color.WHITE, false, Build.INK, width).next_pass
	var ink := ShaderMaterial.new()
	ink.shader = NECK_INK
	ink.set_shader_parameter("width", width)
	return ink


func string(parent: Node3D, part: Node3D, size: float) -> Spine:
	var spine := Spine.new(part)
	var holder := Node3D.new()
	holder.add_child(spine)
	parent.add_child(holder)
	wear(holder, true)
	for paint: ShaderMaterial in [spine.material_override, spine.material_override.next_pass]:
		paint.set_shader_parameter("size", size)
	return spine


func tell(title: String, value: Variant) -> void:
	for paint in paints:
		paint.set_shader_parameter(title, value)


func wound(rig: Skeleton3D, hurts: Dictionary) -> void:
	tell("wounds", _spots(rig, hurts.keys(), func(bone: String) -> float: return smoothstep(0.15, 1.0, hurts[bone])))


func crack(rig: Skeleton3D, sizes: Dictionary) -> void:
	tell("cores", _spots(rig, sizes.keys(), func(bone: String) -> float: return sizes[bone]))


func _spots(rig: Skeleton3D, bones: Array, much: Callable) -> PackedVector4Array:
	var spots := PackedVector4Array()
	for bone: String in bones:
		var at := rig.get_bone_global_rest(rig.find_bone(bone)).origin
		spots.append(Vector4(at.x, at.y, at.z, much.call(bone)))
	return spots
