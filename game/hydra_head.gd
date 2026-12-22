extends Node3D

const Build = preload("res://build.gd")
const Particles = preload("res://particles.gd")
const Neck = preload("res://neck.gd")
const CREST := {fang = "FangCrest", marsh = "MarshCrest", flame = "FlameCrest", crown = "CrownCrest"}
const MOUTH := "Mouth"
const SNOUT := 0.42
const STUMP_FRAMES := 240
const GROW_FRAMES := 46
const CHARRED := 3

enum Life { WHOLE, STUMP, GROWING, BURNT }

var id := 0
var lane := 0
var twin := 0.0
var kind := ""
var size := 1.0
var health := 0.0
var sear := 0.0
var life := Life.WHOLE
var age := 0
var numb := 0
var bed := Vector3.ZERO

var pos := Vector3.ZERO
var was := Vector3.ZERO
var speed := Vector3.ZERO
var goal := Vector3.ZERO
var gain := 1.0
var look := Vector3.BACK
var look_to := Vector3.BACK
var jaw := 0.0
var jaw_to := 0.0
var flat := 0.0
var flat_to := 0.0

var start := 0
var from := Vector3.ZERO
var driven := false
var busy := false
var resting := false
var heat := 0.0
var gleam := 1.0

var neck: Neck
var skull: Node3D

var _mouth: Node3D
var _stump: Node3D
var _ring: MeshInstance3D
var _glow := OmniLight3D.new()
var _drip: GPUParticles3D
var _scales: ShaderMaterial
var _eyes: StandardMaterial3D
var _glare := Build.paint(Color(1.0, 0.95, 0.8, 0.42), true)
var _char := Build.paint(Color(0.05, 0.03, 0.06, 0.82), true)


func build(parts: Dictionary, scales: ShaderMaterial) -> void:
	neck = Neck.new(self, [parts.HydraLinkA, parts.HydraLinkB])
	skull = _copy(parts.HydraSkull, self)
	_mouth = _copy(parts.HydraJaw, skull)
	_mouth.name = MOUTH
	_copy(parts[CREST[kind]], skull)
	_stump = _copy(parts.HydraStump, self)
	_scales = scales.duplicate()
	_eyes = skull.get_node("HydraSkullGlow").material_override.duplicate()
	for mesh: MeshInstance3D in skull.find_children("*", "MeshInstance3D", true, false):
		if mesh.name.ends_with("Skin"):
			mesh.material_override = _scales
		elif mesh.name.ends_with("Glow"):
			mesh.material_override = _eyes
	_ring = Build.add(self, Build.hoop(0.88, 1.0), Build.paint(Color(Build.ACT, 0.95), true))
	_glow.omni_range = 11.0
	_glow.light_color = Build.DANGER
	_glow.position = Vector3(0, 0.2, 2.0)
	skull.add_child(_glow)
	_drip = Particles.make("ichor", 0.9, Color("c58cff"))
	_stump.add_child(_drip)
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 3


func _copy(part: Node3D, parent: Node3D) -> Node3D:
	var node: Node3D = part.duplicate()
	parent.add_child(node)
	return node


func able() -> bool:
	return life == Life.WHOLE and numb == 0


func has_skull() -> bool:
	return life in [Life.WHOLE, Life.GROWING]


func title() -> String:
	return "crown" if kind == "crown" else "head %d" % id


func nape() -> Vector3:
	return pos - look * (1.5 * size if has_skull() else 0.0)


func low(pitch := SNOUT) -> float:
	return size * (0.8 + 1.65 * maxf(pitch, 0.0))


func release() -> void:
	busy = false
	driven = false
	resting = false
	flat_to = 0.0


func pose(root: Vector3, side_lean: float, fury: float, alive: bool, lit: bool, bleeding: bool) -> void:
	var side := Vector3.UP.cross(look).normalized()
	var up := look.cross(side)
	var reach := nape() - root
	var lean := (Build.flat(reach) * 0.028 + Vector3(side_lean * 0.05 + twin * 0.12, 1.0, 0.2)).normalized()
	var above := reach.normalized().slerp(Vector3(0, -0.94, 0.34), smoothstep(9.0, 3.0, nape().y))
	neck.lay(root, lean.slerp(reach.normalized(), flat), nape(), look.slerp(above, 0.45 * (1.0 - flat)).normalized(), up, size, flat)
	var grown := smoothstep(0.0, GROW_FRAMES, age) if life == Life.GROWING else 1.0
	skull.visible = has_skull()
	skull.transform = Transform3D(Basis(side, up, look).scaled_local(Vector3.ONE * size * lerpf(0.25, 1.0, grown)), pos - look * 0.75 * size)
	_mouth.transform = Transform3D(Basis(Vector3.RIGHT, jaw), Vector3(0, -0.12, -0.25))
	_scales.set_shader_parameter("heat", heat)
	_scales.set_shader_parameter("fury", fury)
	_eyes.albedo_color = Color.WHITE * 1.7 * gleam
	_glow.visible = heat > 0.02
	_glow.light_energy = 5.0 * heat * heat
	_stump.visible = not has_skull()
	var wide := size * Neck.SLIM
	_stump.transform = Transform3D(Basis(look.cross(up) * wide, look * wide, up * wide), pos)
	_drip.emitting = life == Life.STUMP or bleeding and kind == "crown"
	var left := 1.0 - age / float(STUMP_FRAMES)
	_ring.visible = life == Life.STUMP and alive and (left > 0.3 or age % 10 < 6)
	_ring.transform = Transform3D(Basis(Quaternion(Vector3.UP, look)).scaled(Vector3.ONE * size * lerpf(0.85, 2.2, clampf(left, 0.0, 1.0))), pos)
	var cover := _glare if lit else _char if life == Life.BURNT and kind != "crown" else null
	for part: Node3D in [skull, _mouth, _stump] + neck.links.slice(0, CHARRED):
		for mesh in part.get_children():
			if mesh is MeshInstance3D and not mesh.name.ends_with("Line"):
				mesh.material_overlay = cover
