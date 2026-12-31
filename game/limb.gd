extends RefCounted

const FOLLOW := 0.2
const MAX_TURN := 0.12
const MAX_SNAP := 0.45
const FLOOR_STEPS := 12
const SWING := 1.9
const MAX_BEND := 0.55
const ASIDE_MOST := 0.8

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


static func arc(shoulder: Vector3, target: Vector3, ahead: Vector3, out: Vector3, reach: float, slant: float, least := 1.5, ease := 1.0) -> Transform3D:
	var flat := Vector3(target.x - shoulder.x, 0, target.z - shoulder.z)
	flat = ahead.rotated(Vector3.UP, clampf(ahead.signed_angle_to(flat, Vector3.UP), -ASIDE_MOST, ASIDE_MOST)) if flat.length() > 1.0 else ahead
	target = Vector3(shoulder.x, target.y, shoulder.z) + flat * maxf(Vector2(target.x - shoulder.x, target.z - shoulder.z).length(), reach * least)
	var way := (target - shoulder).normalized()
	for i in int(3 / ease):
		var top := Vector3.UP.slide(way).normalized()
		var arm := top * cos(slant) + out.slide(way).slide(top).normalized() * sin(slant)
		way = way.lerp((target - shoulder - arm * reach).normalized(), ease).normalized()
	var up := Vector3.UP.slide(way).normalized()
	var dir := up * cos(slant) + out.slide(way).slide(up).normalized() * sin(slant)
	return Transform3D(Basis(dir, way, dir.cross(way)), shoulder)


static func pitch(plan: Transform3D, cocked: Vector3, rest: Vector3, reach: float, u: float) -> Vector3:
	var release := plan.origin + plan.basis.x * reach
	var lead := release - plan.basis.y * cocked.distance_to(release) * 0.5
	if u < 1.0:
		return cocked.bezier_interpolate(lead, lead, release, u)
	return (plan.origin + plan.basis.x.rotated(plan.basis.z, SWING * (u - 1.0)) * reach).lerp(rest, (u - 1.0) * (u - 1.0))


static func heave(from: Vector3, over: Vector3, to: Vector3, u: float) -> Vector3:
	var s := u * u / (u * u + (1.0 - u) * (1.0 - u))
	return from.bezier_interpolate(over, over, to, s)


static func fling(from: Vector3, speed: Vector3, goal: Vector3, push: Vector3, left: int) -> Vector3:
	return goal if left <= 1 else from.bezier_interpolate(from + speed * left / 3.0, goal - push * left / 3.0, goal, 1.0 / left)


static func whirl(plan: Transform3D, cocked: Vector3, reach: float, share: float, power: float, tuck: float) -> Vector3:
	var own := cocked * plan.basis
	var far := lerpf(Vector2(own.x, own.y).length(), reach, smoothstep(0.0, 1.0, share)) - tuck * pow(sin(PI * share), 2.0)
	var angle := _back_angle(own) * (1.0 - pow(share, power))
	return plan.basis * Vector3(cos(angle) * far, sin(angle) * far, own.z * pow(1.0 - share, 2.0))


static func whirl_power(plan: Transform3D, cocked: Vector3, reach: float, speed: float, frames: int) -> float:
	return clampf(speed * frames / (-_back_angle(cocked * plan.basis) * reach), 1.3, 3.0)


static func _back_angle(own: Vector3) -> float:
	return minf(atan2(own.y, own.x), -0.6) if own.y < 0.0 or own.x > 0.0 else atan2(own.y, own.x) - TAU


static func palm(axis: Vector3, arm: Vector3) -> Vector3:
	return axis.cross(arm).normalized()


static func follow(after: int, frames: int) -> float:
	return 2.0 - pow(1.0 - float(after) / frames, 3.0)


func bend(pole: Vector3, gain: float) -> void:
	_bend = _bend.normalized().slerp(pole.normalized(), minf(gain, MAX_BEND / maxf(_bend.angle_to(pole), 0.001))) if _bend.length() > 0.1 else pole


func heading() -> Vector3:
	return _bend


func turn_to(way: Vector3) -> void:
	_bend = way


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
	lay(from, to, _bend, floor_height)


func lay(from: Vector3, to: Vector3, pole: Vector3, floor_height := -INF) -> void:
	var far := maxf(from.distance_to(to), 0.5)
	var way := (to - from) / far
	_bend = pole.slide(way.normalized()).normalized()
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


func joint(from: Vector3, to: Vector3, pole: Vector3) -> Vector3:
	var way := (to - from).normalized()
	var fold := _fold(maxf(from.distance_to(to), 0.5))
	return from + way * fold.x + pole.slide(way).normalized() * fold.y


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
