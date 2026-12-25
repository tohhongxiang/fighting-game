extends RefCounted

const Coast = preload("res://coast.gd")
const LINK := 2.0
const COUNT := 20
const STEPS := 24
const EASE := 4
const EASE_MOST := 40
const BEND := 0.62
const ROOT_SHARE := 0.25
const ROOT_TURN := 0.45
const SKULL_SHARE := 0.8
const SKULL_TURN := 1.0
const SLIM := 0.68
const KNOTS := [3, 6, 9, 12, 15, 18, 21]
const GIVE := [0.25, 1.0, 1.0, 1.0, 1.0, 0.7, 0.0]
const EASE_AWAY := 0.32
const FOOT := 5.0
const QUAY := 1.2
const TUCK := 3.0
const STEM := 3
const STEM_LONG := 3.0
const STEM_LEAST := 1.2
const ROOT_CLOSE := Vector2(0.75, 0.85)
const COIL := 7.0

var joints := PackedVector3Array()
var backs := PackedVector3Array()
var length := 40.0
var base := Vector3.UP
var curve := PackedVector3Array()
var aside := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])

var _ends: Array = []
var _pull := aside.duplicate()


func lay(root: Vector3, rise: Vector3, nape: Vector3, way: Vector3, up: Vector3, bow: Vector3, flat: float, core: Vector3, seat: Vector3, coil := 0.0, flex := Vector3.ZERO) -> void:
	var room := smoothstep(5.0, 13.0, root.distance_to(nape))
	var out := toward(rise, (nape - root).normalized(), lerpf(ROOT_CLOSE.x, ROOT_SHARE, room), lerpf(ROOT_CLOSE.y, ROOT_TURN, room))
	base = out
	var stem := root + out * clampf(0.35 * root.distance_to(nape), STEM_LEAST, STEM_LONG)
	var gap := nape - stem
	var far := gap.length()
	var straight := gap / maxf(far, 0.01)
	var back := toward(way, straight, SKULL_SHARE, SKULL_TURN)
	var from := stem + out * (far * 0.36 + COIL * 0.6 * coil * room) + bow * (1.0 - flat) + flex * 0.5 * room
	var to := nape - back * (far * 0.36 + COIL * coil * room) - bow * (1.0 - flat) + flex * room
	curve = PackedVector3Array()
	for i in STEPS - STEM:
		curve.append(nape.bezier_interpolate(to, from, stem, float(i) / (STEPS - STEM)))
	for i in STEM + 1:
		curve.append(stem.lerp(root, float(i) / STEM))
	_ease(EASE)
	_ends = [root, way, up, core, seat]


func move_aside(push: PackedVector3Array) -> void:
	for i in KNOTS.size():
		_pull[i] = _pull[i].lerp(push[i], EASE_AWAY)
		aside[i] = aside[i].lerp(_pull[i], EASE_AWAY)


func _ease(least: int) -> void:
	for pass_ in EASE_MOST:
		if pass_ >= least and _sharpest(curve) < BEND / LINK:
			break
		var rough := curve.duplicate()
		for i in range(1, STEPS - 2):
			curve[i] = (rough[i - 1] + rough[i] * 2.0 + rough[i + 1]) * 0.25


func _lift(free: PackedVector3Array, thick: float) -> void:
	for i in range(1, STEPS):
		var ashore := Coast.at(curve[i])
		var floor_ := thick + QUAY * (1.0 - smoothstep(0.0, 4.0, absf(ashore)))
		curve[i].y = maxf(curve[i].y, lerpf(curve[i].y, lerpf(minf(free[i].y, floor_), floor_, smoothstep(1.0, 6.0, i)), smoothstep(-FOOT, 0.0, ashore) * smoothstep(STEPS - STEM, STEPS - 2 * STEM, i) * smoothstep(-3.0, 0.0, curve[-1].y)))


func close(thick: float) -> void:
	var free := curve.duplicate()
	var gap: int = KNOTS[0]
	for i in range(1, STEPS):
		var k := i / gap - 1
		var from := aside[k] if k >= 0 else Vector3.ZERO
		var to := aside[k + 1] if k + 1 < aside.size() else Vector3.ZERO
		curve[i] += from.lerp(to, smoothstep(0.0, 1.0, float(i % gap) / gap))
	_lift(free, thick)
	_ease(1)
	_lift(free, thick)
	var root: Vector3 = _ends[0]
	var way: Vector3 = _ends[1]
	var core: Vector3 = _ends[3]
	length = 0.0
	for i in STEPS:
		length += curve[i].distance_to(curve[i + 1])
	curve.append(root.lerp(core, 0.5))
	curve.append(core)
	var link := maxf(LINK, (length + TUCK) / COUNT)
	length *= LINK / link
	follow(curve, _ends[2], way, link)
	var last := clampi(roundi(length / LINK), 1, COUNT - 1)
	var y := (joints[last] - joints[last + 1]).normalized()
	var turn := backs[last].signed_angle_to((_ends[4] as Vector3).slide(y).normalized(), y)
	for i in backs.size():
		var here := (joints[mini(i, COUNT - 1)] - joints[mini(i, COUNT - 1) + 1]).normalized()
		backs[i] = backs[i].rotated(here, turn * smoothstep(0.0, last, i))


static func toward(way: Vector3, goal: Vector3, share: float, most: float) -> Vector3:
	var turn := way.angle_to(goal)
	if turn < 0.01 or turn > PI - 0.01:
		return way
	return way.rotated(way.cross(goal).normalized(), minf(turn * share, most))


static func _sharpest(curve: PackedVector3Array) -> float:
	var worst := 0.0
	for i in range(1, curve.size() - 1):
		var a := curve[i] - curve[i - 1]
		var b := curve[i + 1] - curve[i]
		worst = maxf(worst, a.angle_to(b) / maxf((a.length() + b.length()) * 0.5, 0.05))
	return worst


func follow(path: PackedVector3Array, up: Vector3, way: Vector3, link := LINK) -> void:
	var curve := path.duplicate()
	for i in COUNT:
		curve.append(curve[-1] + Vector3.DOWN * link)
	joints = PackedVector3Array([curve[0]])
	var last := curve[0]
	var left := link
	for i in range(1, curve.size()):
		var next := curve[i]
		var gap := last.distance_to(next)
		while gap >= left and joints.size() <= COUNT:
			last = last.move_toward(next, left)
			joints.append(last)
			gap = last.distance_to(next)
			left = link
		left -= gap
		last = next
	backs = PackedVector3Array()
	var back := up
	var before := way
	for i in COUNT:
		var y := (joints[i] - joints[i + 1]).normalized()
		back = (Quaternion(before, y) * back).slide(y).normalized()
		before = y
		backs.append(back)
	backs.append(back)
