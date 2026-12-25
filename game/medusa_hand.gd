extends RefCounted

const Limb = preload("res://limb.gd")
const Build = preload("res://build.gd")
const SHOULDER := Vector3(3.7, 10.1, 0.0)
const ELBOW := Vector3(6.7, 6.9, -0.6)
const WRIST := Vector3(7.8, 3.2, 2.0)
const KNUCKLES := [Vector2(-0.62, 3.5), Vector2(-0.2, 3.9), Vector2(0.24, 3.85), Vector2(0.66, 3.4)]
const THUMB := Vector3(7.0, 3.1, 2.6)
const PALM := 0.75
const REACH := 9.0
const FOLD := 3.0
const HEALTH := 330.0

var side := 1.0
var health := HEALTH
var pos := Vector3.ZERO
var was := Vector3.ZERO
var speed := Vector3.ZERO
var goal := Vector3.ZERO
var from := Vector3.ZERO
var gain := 1.0
var driven := false
var busy := false
var resting := false
var curl := 0.0
var curl_to := 0.0
var tilt := 0.0
var tilt_to := 0.0
var yaw := 0.0
var hook := 0.0
var hook_to := 0.0
var grip := Basis.IDENTITY
var limb: Limb

var _rest := {}


func _init(which: float) -> void:
	side = which
	limb = Limb.new(Node3D.new(), Node3D.new(), [SHOULDER.distance_to(ELBOW), ELBOW.distance_to(WRIST)])
	var over := (_own(WRIST) - _own(SHOULDER)).cross(_own(ELBOW) - _own(SHOULDER)).normalized()
	_rest = {upper = _laid(_own(SHOULDER), _own(ELBOW), over), fore = _laid(_own(ELBOW), _own(WRIST), over)}


func free_limb() -> void:
	limb.upper.free()
	limb.lower.free()


func title() -> String:
	return "left hand" if side < 0.0 else "right hand"


func able() -> bool:
	return health > 0.0


func release() -> void:
	busy = false
	driven = false
	resting = false


func shoulder(chest: Transform3D) -> Vector3:
	return chest * _own(SHOULDER)


func palm() -> Vector3:
	return pos + _turn() * Vector3(0, 0, 1.6)


func _turn() -> Basis:
	var free := Basis(Vector3.UP, yaw + 0.25 * side) * Basis(Vector3.RIGHT, tilt)
	return Basis(Quaternion(free).slerp(Quaternion(grip), hook)) if hook > 0.01 else free


func bones(chest: Transform3D) -> Dictionary:
	var top := shoulder(chest)
	var prone := clampf(-chest.basis.z.normalized().y, 0.0, 1.0)
	var pole := chest.basis * Vector3(side, lerpf(0.1, 0.45, hook), lerpf(lerpf(-0.5, 0.0, prone), 0.25, hook))
	limb.bend(pole.slide((pos - top).normalized()), 0.25)
	limb.pose(top, pos, pole, Vector3.RIGHT, PI)
	var hand := Transform3D(_turn(), pos) * Transform3D(Basis.IDENTITY, -_own(WRIST))
	var found := {
		upper = limb.upper.transform * (_rest.upper as Transform3D).affine_inverse(), fore = limb.lower.transform * (_rest.fore as Transform3D).affine_inverse(),
		hand = hand, thumb = hand * _hinge(THUMB, curl * 0.7),
	}
	for i in KNUCKLES.size():
		var spot: Vector2 = KNUCKLES[i]
		var own := curl + 0.08 * sin(i * 2.3)
		found["digit%d" % i] = hand * _hinge(WRIST + Vector3(spot.x * 0.9, 0, 1.35), own * 0.55)
		found["tip%d" % i] = found["digit%d" % i] * _hinge(WRIST + Vector3(spot.x * 1.35, 0.32, 1.35 + (spot.y - 1.35) * 0.5), own * 0.9)
	return found


func _hinge(at: Vector3, turn: float) -> Transform3D:
	var spot := _own(at)
	return Transform3D(Basis(Vector3.RIGHT, turn), spot) * Transform3D(Basis.IDENTITY, -spot)


func _own(at: Vector3) -> Vector3:
	return at * Vector3(side, 1, 1)


static func _laid(a: Vector3, b: Vector3, over: Vector3) -> Transform3D:
	var y := (b - a).normalized()
	return Transform3D(Basis(over, y, over.cross(y)), a)
