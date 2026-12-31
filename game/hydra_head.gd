extends Node3D

const Build = preload("res://build.gd")
const Particles = preload("res://particles.gd")
const Hide = preload("res://hide.gd")
const Spine = preload("res://spine.gd")
const Neck = preload("res://neck.gd")
const MOUTH := "Mouth"
const DROOL := "Drool"
const SNOUT := 0.42
const BIG := 1.18
const BOW := 2.4
const DEAD := Color(0.3, 0.26, 0.34)
const HINGE := Vector3(0, -0.1, -0.3)
const STUMP_FRAMES := 240
const GROW_FRAMES := 46
const FLEX := 2.2
const FLEX_MOST := 4.2
const WHIP_MOST := 0.42
const DAZE := 34

enum Life { WHOLE, STUMP, GROWING, BURNT }

var id := 0
var lane := 0
var twin := 0.0
var outward := 0.0
var kind := ""
var element := ""
var size := 1.0
var health := 0.0
var sear := 0.0
var life := Life.WHOLE
var age := 0
var span := STUMP_FRAMES
var numb := 0
var bed := Vector3.ZERO
var seat := Vector3.ZERO
var shove := Vector3.ZERO
var steer := Vector3.INF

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
var coil := 0.0
var coil_to := 0.0
var flex := Vector3.ZERO
var whip := Vector3.ZERO
var buck := 0.0
var daze := 0

var start := 0
var deed := Callable()
var clock := 0
var fury := false
var wait := 0
var aims: Array[Vector3] = []
var marks: Array[Node3D] = []
var act := -1
var mood := 0
var from := Vector3.ZERO
var driven := false
var busy := false
var waits := false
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
var _torch: GPUParticles3D
var _hide: Hide
var _spine: Spine


func build(parts: Dictionary) -> void:
	_hide = Hide.new(kind)
	var title_ := kind.capitalize()
	element = kind if kind != "crown" else "fire"
	skull = _copy(parts[title_ + "Skull"], self)
	_mouth = _copy(parts[title_ + "Jaw"], skull)
	_stump = _copy(parts.Stump, self)
	_hide.wear(skull, false, Hide.INK / size)
	_hide.wear(_mouth, false, Hide.INK / size)
	_hide.wear(_stump)
	_mouth.name = MOUTH
	_spine = _hide.string(self, parts[title_ + "Neck"], size)
	_hide.tell("cores", PackedVector4Array([Vector4(0, 9, 0, 6)]))
	_ring = Build.add(self, Build.hoop(0.88, 1.0), Build.paint(Color(1.9, 0.62, 0.06, 0.95), true))
	_ring.layers = Build.WORLD | Build.ACTORS
	_ring.material_override.no_depth_test = true
	_glow.position = Vector3(0, -0.2, 1.4)
	_glow.shadow_enabled = false
	skull.add_child(_glow)
	_drip = Particles.make("ichor", 0.9, Hide.LOOKS[kind].glow)
	_stump.add_child(_drip)
	_torch = Particles.make("flame", 1.0)
	_stump.add_child(_torch)
	_drool = Particles.make("drool", size * 0.8, Hide.LOOKS[kind].glow)
	_drool.name = DROOL
	_drool.position = Vector3(0, -0.3, 1.6)
	skull.add_child(_drool)


func _copy(part: Node3D, parent: Node3D) -> Node3D:
	var node: Node3D = part.duplicate()
	parent.add_child(node)
	return node


func able() -> bool:
	return life == Life.WHOLE and numb == 0


func out() -> bool:
	return not able()


func has_skull() -> bool:
	return life in [Life.WHOLE, Life.GROWING]


func title() -> String:
	return "crown" if kind == "crown" else "head %d" % id


func nape() -> Vector3:
	return pos - look * (1.5 * size if has_skull() else 0.0)


func brow() -> Vector3:
	return pos + Vector3.UP * size


func eye() -> Vector3:
	return pos + (Vector3.UP * 0.75 + look * 0.35 + Vector3.UP.cross(look) * 0.7) * size


func glow() -> Color:
	if kind != "crown":
		return Hide.LOOKS[kind].glow
	var turn := fposmod(age * 0.008, 1.0) * Hide.ELEMENTS.size()
	var here: Color = Hide.LOOKS[Hide.ELEMENTS[int(turn)]].glow
	var next: Color = Hide.LOOKS[Hide.ELEMENTS[(int(turn) + 1) % Hide.ELEMENTS.size()]].glow
	return here.lerp(next, smoothstep(0.6, 1.0, fmod(turn, 1.0))).lerp(Hide.LOOKS[element].glow, minf(heat * 3.0, 1.0)).lerp(DEAD, 1.0 - gleam)


func low(pitch := SNOUT) -> float:
	return size * (0.8 + 1.65 * maxf(pitch, 0.0))


func release() -> void:
	busy = false
	driven = false
	resting = false
	flat_to = 0.0
	coil_to = 0.0


func flow() -> void:
	coil = lerpf(coil, coil_to, 0.09 if coil_to > coil else 0.28)
	whip += (((-speed * FLEX).limit_length(FLEX_MOST) - flex) * 0.13 - whip * 0.32).limit_length(WHIP_MOST)
	flex += whip
	look = look.rotated(Vector3.UP.cross(look).normalized(), -buck)
	buck *= 0.62
	daze = maxi(daze - 1, 0)


func recoil(power: float) -> void:
	speed = speed * 0.4 - look * power
	buck += 0.13 * power


func arch(root: Vector3, way: Vector3, core: Vector3, seat: Vector3) -> void:
	var side := Vector3.UP.cross(look).normalized()
	var up := look.cross(side)
	var reach := nape() - root
	var bow := side * (outward if absf(way.x) < 0.2 else signf(way.x)) * BOW * smoothstep(9.0, 20.0, reach.length()) * smoothstep(0.0, 6.0, nape().y)
	neck.lay(root, way.slerp(reach.normalized(), 0.75 * flat), nape(), look, up, bow, flat, core, seat, coil, flex)


func girth(knot: int) -> float:
	return size * lerpf(Neck.SLIM, 1.0, smoothstep(0.0, 9.0, Neck.KNOTS[knot]))


func pose(fury: float, alive: bool, lit: bool) -> void:
	var side := Vector3.UP.cross(look).normalized()
	var up := look.cross(side)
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
	var light := glow()
	if kind == "crown":
		_hide.tell("glow", light)
	_glow.light_color = light
	_glow.light_energy = (0.9 + 5.0 * heat * heat) * gleam
	_glow.omni_range = 6.0 + 5.0 * heat
	_glow.visible = _glow.light_energy > 0.0
	_drool.emitting = life == Life.WHOLE and gleam > 0.5
	_stump.visible = not has_skull()
	var swell := smoothstep(span - 60.0, span, age) if life == Life.STUMP else 0.0
	var wide := size * Neck.SLIM * (1.0 + 0.7 * swell + 0.12 * swell * sin(age * 1.3))
	_stump.transform = Transform3D(Basis(look.cross(up) * wide, look * wide, up * wide), pos)
	_drip.emitting = life == Life.STUMP
	_torch.emitting = life == Life.STUMP and alive
	var left := 1.0 - age / float(span)
	_ring.visible = life == Life.STUMP and alive and (left > 0.3 or age % 10 < 6)
	_ring.transform = Transform3D(Basis(Quaternion(Vector3.UP, look)).scaled(Vector3.ONE * size * lerpf(0.85, 2.2, clampf(left, 0.0, 1.0))), pos)
