extends RefCounted

const Spine = preload("res://spine.gd")
const FOLDER := "res://assets/hydra/"
const HIDE = preload("res://shaders/hide.gdshader")
const NECK = preload("res://shaders/neck.gdshader")
const HORN = preload("res://shaders/horn.gdshader")
const FLESH = preload("res://shaders/flesh.gdshader")
const EYE = preload("res://shaders/eye.gdshader")
const KINDS := ["Hide", "Eyes", "Flesh", "Web", "Bone", "Horn"]
const LOOKS := {
	fang = {deep = Color("030408"), skin = Color("252e40"), armour = Color("6f7685"), horn = Color("d8cfba"), glow = Color("a44bff")},
	marsh = {deep = Color("010503"), skin = Color("17382a"), armour = Color("3f5a35"), horn = Color("8f9f63"), glow = Color("7dff2a")},
	flame = {deep = Color("060101"), skin = Color("45170c"), armour = Color("241a1a"), horn = Color("3a2a28"), glow = Color("ff6a10")},
	crown = {deep = Color("0d0512"), skin = Color("94661d"), armour = Color("f0b440"), horn = Color("ffc552"), glow = Color("ffc861")},
	trunk = {deep = Color("030306"), skin = Color("1f1e2e"), armour = Color("3a3748"), horn = Color("b5ab98"), glow = Color("9443ff")},
}

var paints: Array[ShaderMaterial] = []
var _look: Dictionary


func _init(kind: String) -> void:
	_look = LOOKS[kind]


func wear(part: Node3D, bends := false) -> void:
	for mesh: MeshInstance3D in part.find_children("*", "MeshInstance3D", false, false):
		var kind: String = KINDS.filter(func(k: String) -> bool: return mesh.name.ends_with(k))[0]
		var paint := ShaderMaterial.new()
		match kind:
			"Hide":
				paint.shader = NECK if bends else HIDE
				var file := "neck" if bends else String(mesh.name).trim_suffix(kind).to_lower()
				paint.set_shader_parameter("normal_map", load(FOLDER + file + "_n.png"))
				paint.set_shader_parameter("mask_map", load(FOLDER + file + "_m.png"))
				paint.set_shader_parameter("trunk_deep", LOOKS.trunk.deep)
				paint.set_shader_parameter("trunk_skin", LOOKS.trunk.skin)
			"Eyes":
				paint.shader = EYE
			"Flesh", "Web":
				paint.shader = FLESH
				paint.set_shader_parameter("base", 0.7 if kind == "Flesh" else 0.16)
				paint.set_shader_parameter("wet", 1.0 if kind == "Flesh" else 0.0)
				if kind == "Web":
					paint.set_shader_parameter("meat", _look.skin)
			_:
				paint.shader = HORN
				paint.set_shader_parameter("ridges", 1.0 if kind == "Horn" else 0.0)
		for title: String in _look:
			paint.set_shader_parameter(title, _look[title])
		paint.set_shader_parameter("gold", 1.0 if _look == LOOKS.crown and kind != "Bone" else 0.0)
		if kind == "Bone":
			paint.set_shader_parameter("horn", Color("e6dcc4"))
			paint.set_shader_parameter("deep", Color("4a3527"))
		mesh.material_override = paint
		mesh.layers = 3
		paints.append(paint)


func string(parent: Node3D, part: Node3D, size: float) -> Spine:
	var spine := Spine.new(part)
	var holder := Node3D.new()
	holder.add_child(spine)
	parent.add_child(holder)
	wear(holder, true)
	spine.material_override.set_shader_parameter("size", size)
	return spine


func tell(title: String, value: Variant) -> void:
	for paint in paints:
		paint.set_shader_parameter(title, value)
