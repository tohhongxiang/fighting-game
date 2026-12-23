extends RefCounted

const FOLLOW := 0.2
const MAX_TURN := 0.12
const MAX_SNAP := 0.45
const FLOOR_STEPS := 12

var upper: Node3D
var lower: Node3D
var sizes: Array
var thick := 1.0

var _bend := Vector3.ZERO


func _init(top: Node3D, bottom: Node3D, lengths: Array, wide := 1.0) -> void:
	thick = wide
	upper = top
	lower = bottom
	sizes = lengths


func missing(from: Vector3, to: Vector3) -> Vector3:
	var gap := to - from
	return gap.normalized() * maxf(gap.length() - (sizes[0] + sizes[1]) * 0.985, 0.0)


func pose(from: Vector3, to: Vector3, pole: Vector3, hinge: Vector3, spread: float, floor_height := -INF) -> void:
	var span := to - from
	var far := maxf(span.length(), 0.5)
	var way := span / far
	var axis := way.normalized()
	var ideal := axis.cross(hinge)
	var want := _inside((pole - axis * pole.dot(axis)).normalized(), ideal, axis, spread, _bend)
	var bend := _bend - axis * _bend.dot(axis)
	if bend.length() < 0.1:
		_bend = want
	elif want != Vector3.ZERO:
		bend = bend.normalized()
		var turn := clampf(bend.signed_angle_to(want, axis) * FOLLOW, -MAX_TURN, MAX_TURN)
		var kept := _inside(bend.rotated(axis, turn), ideal, axis, spread, bend)
		_bend = bend.rotated(axis, clampf(bend.signed_angle_to(kept, axis), -MAX_SNAP, MAX_SNAP))
	var fold := _fold(far)
	var joint := from + way * fold.x + _bend * fold.y
	for i in FLOOR_STEPS:
		if joint.y >= floor_height:
			break
		_bend = (_bend + (Vector3.UP - way * way.y) * 0.04).normalized()
		joint = from + way * fold.x + _bend * fold.y
	var side := way.cross(_bend).normalized()
	_lay(upper, from, joint, sizes[0], side)
	_lay(lower, joint, to, sizes[1], side)


func keep_off(from: Vector3, to: Vector3, pole: Vector3, escape: Callable) -> Vector3:
	var span := to - from
	var axis := span.normalized()
	var fold := _fold(maxf(span.length(), 0.5))
	var bend := pole.slide(axis).normalized()
	var push: Vector3 = escape.call(from + axis * fold.x + bend * fold.y)
	var inward := push.normalized()
	var free := inward.slide(axis)
	if free.length() < 0.05 or fold.y < 0.1:
		return pole
	var most := minf((bend.dot(inward) + push.length() / fold.y) / free.length(), 1.0)
	var rest := bend.slide(free.normalized()).normalized()
	return free.normalized() * most + rest * sqrt(1.0 - most * most)


func _fold(far: float) -> Vector2:
	var slack := maxf(1.0, far / (sizes[0] + sizes[1]) * 1.001)
	var a: float = sizes[0] * slack
	var b: float = sizes[1] * slack
	var along := clampf((a * a + far * far - b * b) / (2.0 * far), -a, a)
	return Vector2(along, sqrt(maxf(a * a - along * along, 0.0)))


func _lay(part: Node3D, from: Vector3, to: Vector3, size: float, side: Vector3) -> void:
	var up := to - from
	var y := up.normalized()
	part.transform = Transform3D(Basis(side * thick, y * up.length() / size, side.cross(y) * thick), from)


static func opening(spread: float, sideways: float) -> float:
	return lerpf(PI, spread, smoothstep(0.3, 0.8, sideways))


static func _inside(dir: Vector3, ideal: Vector3, axis: Vector3, spread: float, near: Vector3) -> Vector3:
	if ideal.length() < 0.3 or dir == Vector3.ZERO:
		return dir
	var wide := opening(spread, ideal.length())
	ideal = ideal.normalized()
	if absf(ideal.signed_angle_to(dir, axis)) <= wide:
		return dir
	var left := ideal.rotated(axis, wide)
	var right := ideal.rotated(axis, -wide)
	return left if left.angle_to(near) < right.angle_to(near) else right
