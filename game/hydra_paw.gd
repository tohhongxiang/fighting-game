extends RefCounted

const Limb = preload("res://limb.gd")
const Build = preload("res://build.gd")
const SHOULDER := Vector3(7.2, 3.9, -1.2)
const ELBOW := Vector3(11.4, 5.4, 1.2)
const WRIST := Vector3(10.4, 1.05, 6.4)
const FINGERS := [Vector2(-1.05, 9.3), Vector2(-0.35, 10.0), Vector2(0.4, 10.1), Vector2(1.1, 9.5)]
const UNEVEN := [0.04, 0.0, -0.03, 0.02]
const GRIP := 0.6
const LEDGE := 2.1
const REST := -1.6
const PALM := 1.05
const ASHORE := 2.5
const REACH_FRAMES := 18
const THUMB := Vector3(9.3, 0.85, 6.7)
const ARM := 11.7
const CLAW := 1.2
const HEALTH := 400.0
const STRIDE := 0.085
const SPREAD := 0.52
const Coast = preload("res://coast.gd")
const STEP_FRAMES := 22

var side := 1.0
var health := HEALTH
var pos := Vector3.ZERO
var was := Vector3.ZERO
var speed := Vector3.ZERO
var goal := Vector3.ZERO
var gain := 1.0
var from := Vector3.ZERO
var driven := false
var busy := false
var resting := false
var curl := 0.0
var curl_to := 0.0
var tilt := 0.0
var tilt_to := 0.0
var heat := 0.0
var stand := 0.0
var facing := 0.0
var turn := 0.0
var stand_from := 0.0
var stand_to := 0.0
var step := STEP_FRAMES
var ashore := 0.0
var ashore_to := 0.0
var limb: Limb
var lamp := OmniLight3D.new()

var tips: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var dug := false

var _rest := {}


func _init(which: float) -> void:
	side = which
	lamp.light_color = Build.DANGER
	lamp.omni_range = 7.0
	limb = Limb.new(Node3D.new(), Node3D.new(), [SHOULDER.distance_to(ELBOW), ELBOW.distance_to(WRIST)])
	var way := (_own(WRIST) - _own(SHOULDER)).normalized()
	var over := way.cross(_own(ELBOW) - _own(SHOULDER)).normalized()
	_rest = {upper = _laid(_own(SHOULDER), _own(ELBOW), over), fore = _laid(_own(ELBOW), _own(WRIST), over)}


func free_limb() -> void:
	limb.upper.free()
	limb.lower.free()


func title() -> String:
	return "left claw" if side < 0.0 else "right claw"


func able() -> bool:
	return health > 0.0


func out() -> bool:
	return not able()


func home() -> Vector3:
	return Coast.point(stand + SPREAD * side, lerpf(REST, ASHORE, ashore)) + Vector3.UP * lerpf(LEDGE, PALM, ashore)


func ahead() -> Vector3:
	return Basis(Vector3.UP, facing) * Vector3.BACK


func release() -> void:
	busy = false
	driven = false
	resting = false


func shoulder(chest: Transform3D) -> Vector3:
	return chest * _own(SHOULDER)


func bones(chest: Transform3D) -> Dictionary:
	var top := shoulder(chest)
	top += (pos - top).normalized() * 0.5
	var her := Basis(Vector3.UP, turn)
	limb.pose(top, pos, her * Vector3(side, 0.85, -0.55), her * Vector3.RIGHT, PI)
	facing = turn + clampf(wrapf(Coast.angle(pos) - turn, -PI, PI), -0.7, 0.7)
	var arm := Build.flat(pos - top).normalized() * Basis(Vector3.UP, facing)
	var yaw := clampf(atan2(arm.x, arm.z) * lerpf(0.6, 0.12, smoothstep(0.2, GRIP, curl)), -0.7, 0.7)
	var hand := Transform3D(Basis(Vector3.UP, facing + yaw) * Basis(Vector3.RIGHT, tilt), pos) * Transform3D(Basis.IDENTITY, -_own(WRIST))
	var bones := {
		upper = limb.upper.transform * _rest.upper.affine_inverse(), fore = limb.lower.transform * _rest.fore.affine_inverse(),
		hand = hand, thumb = hand * _hinge(THUMB, maxf(curl - GRIP, 0.0) * 0.9 + minf(curl, 0.0) - 0.1),
	}
	for i in FINGERS.size():
		var spot: Vector2 = FINGERS[i]
		var own: float = curl + UNEVEN[i] * minf(absf(curl) * 2.0, 1.0)
		bones["digit%d" % i] = hand * _hinge(Vector3(WRIST.x + spot.x * 0.8, 0.95, 7.2), own * 0.15 - minf(tilt, 0.0) * 0.35)
		bones["tip%d" % i] = bones["digit%d" % i] * _hinge(Vector3(WRIST.x + spot.x * 1.25, 1.55, 3.6 + 0.5 * spot.y), own * 1.0)
		tips[i] = bones["tip%d" % i] * _own(_claw(spot))
	return bones


static func _claw(spot: Vector2) -> Vector3:
	var joint := Vector3(WRIST.x + spot.x * 1.25, 1.55, 3.6 + 0.5 * spot.y)
	var end := Vector3(WRIST.x + spot.x * 1.5, 0.82, spot.y)
	return end + (end - joint).normalized() * CLAW + Vector3(0, -0.45, 0)


func _hinge(at: Vector3, turn: float) -> Transform3D:
	var spot := _own(at)
	return Transform3D(Basis(Vector3.RIGHT, turn), spot) * Transform3D(Basis.IDENTITY, -spot)


func _own(at: Vector3) -> Vector3:
	return at * Vector3(side, 1, 1)


static func _laid(a: Vector3, b: Vector3, over: Vector3) -> Transform3D:
	var y := (b - a).normalized()
	return Transform3D(Basis(over, y, over.cross(y)), a)
