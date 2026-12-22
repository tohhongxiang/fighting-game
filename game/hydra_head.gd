extends Node3D

const Build = preload("res://build.gd")
const Particles = preload("res://particles.gd")
const Hide = preload("res://hide.gd")
const Spine = preload("res://spine.gd")
const Neck = preload("res://neck.gd")
const MOUTH := "Mouth"
const SNOUT := 0.42
const BIG := 1.18
const BOW := 2.4
const HINGE := Vector3(0, -0.1, -0.3)
const STUMP_FRAMES := 240
const GROW_FRAMES := 46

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
var hunt := -1
var prey := Vector3.ZERO
var act := -1
var mood := 0
var from := Vector3.ZERO
var driven := false
var busy := false
var resting := false
var heat := 0.0
var gleam := 1.0

var neck := Neck.new()
var skull: Node3D

var _mouth: Node3D
var _stump: Node3D
var _ring: MeshInstance3D
var _glow := OmniLight3D.new()
var _drip: GPUParticles3D
var _drool: GPUParticles3D
var _hide: Hide
var _spine: Spine


func build(parts: Dictionary) -> void:
	_hide = Hide.new(kind)
	var title_ := kind.capitalize()
	skull = _copy(parts[title_ + "Skull"], self)
	_mouth = _copy(parts[title_ + "Jaw"], skull)
	_stump = _copy(parts.Stump, self)
	_hide.wear(skull)
	_hide.wear(_mouth)
	_hide.wear(_stump)
	_mouth.name = MOUTH
	_spine = Spine.new(parts.Neck)
	var holder := Node3D.new()
	holder.name = "Neck"
	holder.add_child(_spine)
	add_child(holder)
	_hide.wear(holder, true)
	_hide.tell("size", size)
	_ring = Build.add(self, Build.hoop(0.88, 1.0), Build.paint(Color(Build.ACT, 0.95), true))
	_ring.layers = 3
	_ring.material_override.no_depth_test = true
	_glow.omni_range = 11.0
	_glow.position = Vector3(0, -0.2, 1.4)
	_glow.shadow_enabled = false
	skull.add_child(_glow)
	_drip = Particles.make("ichor", 0.9, Hide.LOOKS[kind].glow)
	_stump.add_child(_drip)
	_drool = Particles.make("drool", size * 0.8, Hide.LOOKS[kind].glow)
	_drool.position = Vector3(0, -0.3, 1.6)
	skull.add_child(_drool)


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


func eye() -> Vector3:
	return pos + (Vector3.UP * 0.75 + look * 0.35 + Vector3.UP.cross(look) * 0.7) * size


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
	neck.lay(root, lean.slerp(reach.normalized(), flat), nape(), look.slerp(above, 0.45 * (1.0 - flat)).normalized(), up, side * signf(side_lean + 0.01) * BOW * smoothstep(9.0, 16.0, reach.length()) * (1.0 - flat) * smoothstep(0.0, 6.0, nape().y), flat)
	_spine.bend(neck)
	var grown := smoothstep(0.0, GROW_FRAMES, age) if life == Life.GROWING else 1.0
	skull.visible = has_skull()
	skull.transform = Transform3D(Basis(side, up, look).scaled_local(Vector3.ONE * size * BIG * (lerpf(0.25, 1.0, grown) + (1.1 * sin(PI * grown) if grown < 1.0 else 0.0))), pos - look * 0.75 * size)
	_mouth.transform = Transform3D(Basis(Vector3.RIGHT, jaw), HINGE)
	_hide.tell("heat", heat)
	_hide.tell("fury", fury)
	_hide.tell("gleam", gleam)
	_hide.tell("lit", 1.0 if lit else 0.0)
	_hide.tell("burnt", 1.0 if life == Life.BURNT and kind != "crown" else 0.0)
	_glow.light_color = Hide.LOOKS[kind].glow.lerp(Build.DANGER, heat * 0.75)
	_glow.light_energy = (0.9 + 5.0 * heat * heat) * gleam
	_drool.emitting = life == Life.WHOLE and gleam > 0.5
	_stump.visible = not has_skull()
	var swell := smoothstep(STUMP_FRAMES - 60.0, STUMP_FRAMES, age) if life == Life.STUMP else 0.0
	var wide := size * Neck.SLIM * (1.0 + 0.7 * swell + 0.12 * swell * sin(age * 1.3))
	_stump.transform = Transform3D(Basis(look.cross(up) * wide, look * wide, up * wide), pos)
	_drip.amount_ratio = 0.3 if bleeding else 1.0
	_drip.emitting = life == Life.STUMP or bleeding and kind == "crown"
	var left := 1.0 - age / float(STUMP_FRAMES)
	_ring.visible = life == Life.STUMP and alive and (left > 0.3 or age % 10 < 6)
	_ring.transform = Transform3D(Basis(Quaternion(Vector3.UP, look)).scaled(Vector3.ONE * size * lerpf(0.85, 2.2, clampf(left, 0.0, 1.0))), pos)
