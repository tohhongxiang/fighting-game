extends RefCounted

const COLS := 6
const ROWS := 7
const BRAID := 9
const TAIL := 5
const FALL := Vector3(0, -0.0105, 0)
const FLOOR := 0.05
const PASSES := 2
const STIFF := 0.065

var points := PackedVector3Array()

var _last := PackedVector3Array()
var _cut := PackedVector3Array()
var _size := PackedFloat32Array()
var _wide := PackedFloat32Array()
var _clock := 0.0


func _init(rest: PackedVector3Array) -> void:
	points = rest.duplicate()
	_last = rest.duplicate()
	_size.resize(rest.size())
	_cut.resize(rest.size())
	_wide.resize(COLS * ROWS)
	for i in rest.size():
		var parent := above(i)
		_cut[i] = rest[i] - rest[parent] if parent >= 0 else Vector3.ZERO
		_size[i] = _cut[i].length()
		if i < COLS * ROWS and i % COLS > 0:
			_wide[i] = rest[i].distance_to(rest[i - 1])


static func above(i: int) -> int:
	if i < COLS * ROWS:
		return i - COLS
	return -1 if i == COLS * ROWS or i == COLS * ROWS + BRAID else i - 1


func shift(by: Vector3) -> void:
	for i in points.size():
		points[i] += by
		_last[i] += by


func settle(at: PackedVector3Array, clock: float) -> void:
	points = at.duplicate()
	_last = at.duplicate()
	_clock = clock


func step(pins: PackedVector3Array, body: Array, chest: Basis, speed: float) -> void:
	_clock += 1.0
	var back := -Vector3(chest.z.x, chest.z.y * clampf(1.2 - 1.6 * chest.y.y, 0.0, 1.0), chest.z.z)
	var gust := Vector3(0.0011, 0, 0.0004) * (1.0 + 0.8 * sin(_clock * 0.021))
	var side := back.cross(Vector3.UP)
	var upright := Basis(Vector3.UP, atan2(-back.x, -back.z))
	for i in points.size():
		if above(i) < 0:
			_last[i] = points[i]
			points[i] = Vector3(pins[i].x, maxf(pins[i].y, FLOOR), pins[i].z)
			continue
		var cloak := i < COLS * ROWS
		var low := float(i / COLS) / ROWS if cloak else 0.5
		var drag := 0.87 if cloak else 0.88
		var flap := sin(_clock * (0.075 + 0.9 * speed) - low * 6.0 + (i % COLS) * 1.1) * (0.0008 + 0.011 * speed) * low
		var move := (points[i] - _last[i]) * drag
		_last[i] = points[i]
		points[i] += move.limit_length(0.6) + FALL + gust * low + (Vector3.UP * flap + side * flap * 0.5 if cloak else Vector3.ZERO)
		points[i] = points[i].lerp(points[above(i)] + upright * _cut[i], STIFF * maxf(chest.y.y, 0.0) if cloak else STIFF * 0.5)
	for pass_ in PASSES:
		for i in range(COLS, points.size()):
			var parent := above(i)
			if parent < 0:
				continue
			var gap := points[i] - points[parent]
			var far := gap.length()
			if far > 0.0001:
				points[i] = points[parent] + gap * lerpf(_size[i] / far, 1.0, 0.0 if far > _size[i] else 0.6)
			if i < COLS * ROWS and i % COLS > 0:
				var across := points[i] - points[i - 1]
				var width := across.length()
				var want := clampf(width, _wide[i] * 0.85, _wide[i] * 1.1)
				if width > 0.0001 and want != width:
					var push := across * (0.5 * (want / width - 1.0))
					points[i] += push
					points[i - 1] -= push
		if pass_ < PASSES - 1:
			continue
		for i in range(COLS, points.size()):
			if above(i) >= 0:
				var free := _outside(points[i], body, back if i < COLS * ROWS else Vector3.ZERO)
				_last[i] += (free - points[i]) * 0.9
				points[i] = free
	for i in range(COLS, points.size()):
		var parent := above(i)
		if parent >= 0:
			var gap := points[i] - points[parent]
			if gap.length() > _size[i] * 1.05:
				points[i] = points[parent] + gap.normalized() * _size[i] * 1.05
			points[i].y = maxf(points[i].y, FLOOR)


func _outside(at: Vector3, body: Array, back: Vector3) -> Vector3:
	for part: Array in body:
		var near := Geometry3D.get_closest_point_to_segment(at, part[0], part[1])
		var out := at - near
		var deep: float = part[2] - out.length()
		if deep > 0.0:
			at = near + (out.normalized() + back * 0.7).normalized() * part[2]
	at.y = maxf(at.y, FLOOR)
	return at
