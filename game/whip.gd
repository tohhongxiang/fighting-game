extends RefCounted

const Rig = preload("res://medusa_rig.gd")
const LINKS := Rig.LINKS
const LINK := Rig.LINK
const STEPS := 6
const FALL := 0.022
const FASTEST := 8.0
const FOLD := 1.0
const WALL := Vector2(28.5, -10.8)
const OPEN := Vector2(46.0, -1.0)
const UNROLL := 1.8

var line := PackedVector3Array()
var speed := PackedVector3Array()
var fastest := 0.0

var _taken := PackedVector3Array()
var _light := PackedFloat32Array()
var _thick := PackedFloat32Array()


func _init() -> void:
	for i in LINKS + 1:
		_thick.append(thick(i))
		_light.append(1.0 / (_thick[i] * _thick[i]))


static func thick(i: int) -> float:
	return Rig.girth(LINKS - i) * 0.8


func begin(joints: PackedVector3Array) -> void:
	line = joints.duplicate()
	line.reverse()
	speed.resize(LINKS + 1)
	speed.fill(Vector3.ZERO)
	fastest = 0.0
	rest()


func twin() -> RefCounted:
	var other: RefCounted = get_script().new()
	other.line = line.duplicate()
	other.speed = speed.duplicate()
	other._taken = _taken.duplicate()
	return other


func rest() -> void:
	_taken.clear()


func cast(led: PackedVector3Array, ways: PackedVector3Array, beat: float, plan: Dictionary) -> PackedVector3Array:
	var frame := Basis(Quaternion(Vector3.BACK, (led[-1] - led[-2]).normalized()))
	var goal := frame
	for k in ways.size():
		var u := (k + 1.0) / ways.size()
		var due: float = plan.time * lerpf(plan.handle, 1.0, pow(u, 1.0 / UNROLL))
		var part := 1.0 - (due - beat) / minf(lerpf(plan.wide.x, plan.wide.y, u), due)
		if part <= 0.0:
			break
		var i := led.size()
		if _taken.size() == k:
			_taken.append(_folded((line[i] - line[i - 1]).normalized() * frame))
		var done := ease(minf(part, 1.0), plan.curve)
		var way := frame * _taken[k].slerp(_folded(ways[k] * goal).slerp(_folded(ways[k] * frame), pow(done, 6.0)), done)
		goal = Basis(Quaternion(goal.z, ways[k])) * goal
		var spot := led[i - 1] + clear(led[i - 1] + way * LINK, _thick[i]).direction_to(led[i - 1]) * -LINK
		led.append(clear(spot, _thick[i]))
		frame = Basis(Quaternion(frame.z, (led[i] - led[i - 1]).normalized())) * frame
	return led


static func _folded(way: Vector3) -> Vector3:
	return Vector3.BACK.slerp(way, minf(FOLD / maxf(Vector3.BACK.angle_to(way), 0.01), 1.0)) if way.z > -0.999 else Vector3.BACK


static func room(spot: Vector3) -> float:
	return clampf(remap(spot.z, WALL.y, OPEN.y, WALL.x, OPEN.x), WALL.x, OPEN.x) - absf(spot.x)


static func clear(spot: Vector3, low: float) -> Vector3:
	return Vector3(spot.x + minf(room(spot), 0.0) * signf(spot.x), maxf(spot.y, low), spot.z)


func steer(i: int, spot: Vector3, left: float, share: float, most := FASTEST) -> void:
	speed[i] = speed[i].lerp(((spot - line[i]) / left).limit_length(most), share)


func play(path: PackedVector3Array) -> void:
	fastest = 0.0
	for i in LINKS + 1:
		speed[i] = path[i] - line[i]
		fastest = maxf(fastest, speed[i].length())
	line = path


func step(led: PackedVector3Array, drag: float, grip: float) -> void:
	var first := led.size()
	var from := line.duplicate()
	var part := 1.0 / STEPS
	var thin := Vector3(1.0 - drag * part, 1.0, 1.0 - drag * part)
	var old := line.duplicate()
	for s in range(1, STEPS + 1):
		for i in first:
			line[i] = from[i].lerp(led[i], s * part)
		for i in range(first, LINKS + 1):
			old[i] = line[i]
			speed[i] = speed[i] * thin + Vector3.DOWN * FALL * part
			line[i] += speed[i] * part
		_unfold(first)
		_tie(first)
		for i in range(first, LINKS + 1):
			var spot := line[i]
			if spot.y < _thick[i]:
				spot = Vector3(lerpf(spot.x, old[i].x, grip * part), _thick[i], lerpf(spot.z, old[i].z, grip * part))
			spot = clear(spot, _thick[i])
			line[i] = spot
			speed[i] = ((spot - old[i]) * STEPS).limit_length(FASTEST)
	for i in first:
		speed[i] = led[i] - from[i]
	fastest = 0.0
	for i in range(first, LINKS + 1):
		fastest = maxf(fastest, speed[i].length())


func _unfold(first: int) -> void:
	var least := 2.0 * LINK * cos(FOLD * 0.5)
	for i in range(maxi(first, 2), LINKS + 1):
		var gap := line[i] - line[i - 2]
		var far := gap.length()
		if far < least:
			var near := _light[i - 2] if i - 2 >= first else 0.0
			var push := gap / maxf(far, 0.01) * (least - far) / (near + _light[i])
			line[i] += push * _light[i]
			line[i - 2] -= push * near


func _tie(first: int) -> void:
	var count := LINKS + 1 - first
	var ways := PackedVector3Array()
	var over := PackedFloat32Array()
	var pull := PackedFloat32Array()
	over.resize(count)
	pull.resize(count)
	var far := PackedFloat32Array()
	for k in count:
		var gap := line[first + k] - line[first + k - 1]
		far.append(maxf(gap.length(), 0.01))
		ways.append(gap / far[k])
	for k in count:
		var own := _light[first + k]
		var before := _light[first + k - 1] if k > 0 else 0.0
		var side := -before * ways[k].dot(ways[k - 1]) if k > 0 else 0.0
		var base := before + own - (side * over[k - 1] if k > 0 else 0.0)
		over[k] = -own * ways[k].dot(ways[k + 1]) / base if k < count - 1 else 0.0
		pull[k] = (far[k] - LINK - (side * pull[k - 1] if k > 0 else 0.0)) / base
	for k in range(count - 2, -1, -1):
		pull[k] -= over[k] * pull[k + 1]
	for k in count:
		line[first + k] -= (ways[k] * pull[k] - (ways[k + 1] * pull[k + 1] if k < count - 1 else Vector3.ZERO)) * _light[first + k]
