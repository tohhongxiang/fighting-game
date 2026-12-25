extends RefCounted

const Rig = preload("res://medusa_rig.gd")
const LINKS := Rig.LINKS
const LINK := Rig.LINK
const STEPS := 6
const FALL := 0.022
const FASTEST := 8.0
const FOLD := 1.0
const WALL := Vector2(28.5, 46.0)
const UNROLL := 1.8
const GRAVE := 0.6

var line := PackedVector3Array()
var speed := PackedVector3Array()
var fastest := 0.0

var _taken := PackedVector2Array()
var _light := PackedFloat32Array()
var _thick := PackedFloat32Array()


func _init() -> void:
	for i in LINKS + 1:
		_thick.append(thick(i))
		_light.append(1.0 / (_thick[i] * _thick[i]))


static func wall(z: float) -> float:
	return lerpf(WALL.x, WALL.y, smoothstep(-13.0, -8.0, z))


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


func cast(led: PackedVector3Array, ways: PackedVector3Array, side: Vector3, beat: float, plan: Dictionary) -> PackedVector3Array:
	var last := 0.0
	for k in ways.size():
		var u := (k + 1.0) / ways.size()
		var due: float = plan.time * lerpf(plan.handle, 1.0, pow(u, 1.0 / UNROLL))
		var part := 1.0 - (due - beat) / minf(lerpf(plan.wide.x, plan.wide.y, u), due)
		if part <= 0.0:
			break
		var i := led.size()
		var way := ways[k]
		var up := side.slide(way).normalized()
		var over := way.cross(up)
		if _taken.size() == k:
			var from := (line[i] - line[i - 1]).normalized()
			var least: float = -plan.back if k == 0 else last - PI
			if side == Vector3.UP:
				least = -GRAVE - (fposmod(atan2(way.y, way.dot(Vector3(ways[0].x, 0, ways[0].z).normalized())) + GRAVE, TAU) - GRAVE)
			_taken.append(Vector2(least + fposmod(atan2(from.dot(up), from.dot(way)) - least, TAU), asin(clampf(from.dot(over), -1.0, 1.0))))
		var left := 1.0 - ease(minf(part, 1.0), plan.curve)
		var angle := _taken[k].x * left
		if k > 0:
			angle = clampf(angle, last - FOLD, last + FOLD)
		last = angle
		way = (way * cos(angle) + up * sin(angle)) * cos(_taken[k].y * left) + over * sin(_taken[k].y * left)
		var spot := led[i - 1] + way * LINK
		var most := wall(spot.z)
		if absf(spot.x) > most:
			spot.x = clampf(spot.x, -most, most)
			spot.z = led[i - 1].z + (1.0 if way.z > 0.0 else -1.0) * sqrt(maxf(LINK * LINK - pow(spot.x - led[i - 1].x, 2.0) - pow(spot.y - led[i - 1].y, 2.0), 0.0))
		spot.y = maxf(spot.y, _thick[i])
		led.append(spot)
	return led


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
			spot.x = clampf(spot.x, -wall(spot.z), wall(spot.z))
			line[i] = spot
			speed[i] = ((spot - old[i]) * STEPS).limit_length(FASTEST)
	for i in first:
		speed[i] = led[i] - from[i]
	fastest = 0.0
	for i in range(first, LINKS + 1):
		fastest = maxf(fastest, speed[i].length())


func _unfold(first: int) -> void:
	var least := 2.0 * LINK * cos(FOLD * 0.5)
	for i in range(first + 1, LINKS + 1):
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
