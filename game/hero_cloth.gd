extends RefCounted

const STEPS := 3
const FALL := 0.0085
const AIR := 0.075
const CALM := 0.985
const REST := 0.94
const CREEP := 0.015
const RUB := 0.35
const STILL := 0.8
const FLOOR := 0.04
const SKIN := 0.03
const FASTEST := 0.9
const STRETCH := 1.02
const SPREAD := 0.72
const STAY := 0.3
const GALE := 0.3
const FLUTTER := 0.55
const BRISK := 0.2
const HEAVE := 0.8
const TWIRL := 0.1
const HEAVY := 3.5
const INHERIT := 0.7
const COAST := 0.95
const SINK := 0.16

var points := PackedVector3Array()
var tow := Vector3.ZERO
var cols: int
var rows: int
var loop: bool
var pace := 1.0
var heft := 1.0
var steps := STEPS
var firm := INF
var haul := Vector3.DOWN

var _last := PackedVector3Array()
var _push := PackedVector3Array()
var _a := PackedInt32Array()
var _b := PackedInt32Array()
var _long := PackedFloat32Array()
var _hard := PackedFloat32Array()
var _weave := PackedInt32Array()
var _drop := PackedFloat32Array()
var _ribs: Array[Vector2i] = []
var _open := PackedFloat32Array()
var _clock := 0.0
var _pace := Vector3.ZERO


func _init(rest: PackedVector3Array, wide: int, closed: bool) -> void:
	points = rest.duplicate()
	_last = rest.duplicate()
	_push.resize(rest.size())
	cols = wide
	rows = rest.size() / wide
	loop = closed
	_drop.resize(rest.size())
	for i in range(cols, rest.size()):
		_drop[i] = _drop[i - cols] + rest[i].distance_to(rest[i - cols])
	for r in range(1, rows):
		for c in cols:
			var i := r * cols + c
			_tie(rest, i - cols, i, 1.0)
			if c + 1 < cols or loop:
				_tie(rest, i, r * cols + (c + 1) % cols, 0.8)
				_tie(rest, i - cols, r * cols + (c + 1) % cols, 0.25)
				_tie(rest, i, (r - 1) * cols + (c + 1) % cols, 0.25)
			if r > 1:
				_tie(rest, i - cols * 2, i, 0.12)
			if c + 2 < cols:
				_tie(rest, i, i + 2, 0.08)
			for far: int in [cols / 2, cols - 1] if not loop else []:
				if c + far < cols:
					_ribs.append(Vector2i(i, i + far))
					_open.append(rest[i].distance_to(rest[i + far]) * SPREAD)


func _tie(rest: PackedVector3Array, a: int, b: int, hard: float) -> void:
	_a.append(a)
	_b.append(b)
	_long.append(rest[a].distance_to(rest[b]))
	_hard.append(hard)
	if hard >= 0.8:
		_weave.append(_hard.size() - 1)


func shift(by: Vector3) -> void:
	for i in points.size():
		points[i] += by
		_last[i] += by


func carry(by: Transform3D) -> void:
	points = by * points
	_last = by * _last
	_pace = by.basis * _pace


func settle(at: PackedVector3Array) -> void:
	points = at.duplicate()
	_last = at.duplicate()
	_pace = Vector3.ZERO


func step(pins: PackedVector3Array, body: Array, wind: Vector3, front: Plane, turn: float, home := PackedVector3Array(), leash := 0.0) -> void:
	_clock += pace
	_ride(pins, turn)
	_blow(wind)
	var from := points.slice(0, cols)
	var stir := wind.length() + absf(turn)
	for i in cols:
		stir = maxf(stir, wind.length() + pins[i].distance_to(from[i]) * 3.0)
	var keep := pow(lerpf(REST, CALM, clampf(stir / pace * 6.0, 0.0, 1.0)), pace)
	var start := points.duplicate()
	var count := points.size()
	var flow := tow / steps
	for s in steps:
		var u := (s + 1.0) / steps
		for i in cols:
			points[i] = from[i].lerp(pins[i], u)
			_last[i] = points[i]
		for i in range(cols, count):
			var here := points[i]
			points[i] = here + ((here - _last[i] - flow) * keep + flow + _push[i]).limit_length(FASTEST * pace)
			_last[i] = here
		for k in _a.size():
			var a := _a[k]
			var b := _b[k]
			var gap := points[b] - points[a]
			var far := gap.length()
			if far < 0.0001:
				continue
			gap *= (far - _long[k]) / far * _hard[k]
			if a < cols:
				points[b] -= gap
			else:
				gap *= 0.5
				points[a] += gap
				points[b] -= gap
		for k in _ribs.size():
			var rib := _ribs[k]
			var span := points[rib.y] - points[rib.x]
			var width := span.length()
			if width < _open[k] and width > 0.001:
				span *= (_open[k] / width - 1.0) * 0.5 * STAY
				points[rib.x] -= span
				points[rib.y] += span
		for i in range(cols, count):
			var top := points[i % cols]
			var hang := points[i] - top
			var most := _drop[i] * STRETCH
			if hang.length_squared() > most * most:
				points[i] = top + hang.normalized() * most
		for i in range(cols, home.size()):
			points[i] = home[i] + (points[i] - home[i]).limit_length(leash * (i / cols))
		if front.normal != Vector3.ZERO:
			for i in range(cols, count):
				var over := front.distance_to(points[i])
				if over > 0.0:
					points[i] -= front.normal * over * 0.5
					_last[i] = _last[i].lerp(points[i] - _pace / steps, STILL)
		_collide(body, u)
	for pull in 2 if firm < INF else 0:
		_tighten()
	if home.is_empty():
		_settle_down(start, CREEP * pace + stir * 1.6)


func _tighten() -> void:
	for k in _weave:
		var a := _a[k]
		var b := _b[k]
		var gap := points[b] - points[a]
		var over := gap.length() - _long[k] * firm
		if over <= 0.0:
			continue
		gap = gap.normalized() * over * (1.0 if a < cols else 0.5)
		points[b] -= gap
		_last[b] -= gap
		if a >= cols:
			points[a] += gap
			_last[a] += gap


func _settle_down(start: PackedVector3Array, most: float) -> void:
	for i in range(cols, points.size()):
		var gap := points[i] - start[i]
		var free := most + SINK * pace * maxf(_drop[i] - points[i % cols].y + points[i].y, 0.0)
		if gap.length_squared() > free * free:
			var slow := start[i] + gap.normalized() * free
			_last[i] += slow - points[i]
			points[i] = slow


func _ride(pins: PackedVector3Array, turn: float) -> void:
	var by := Vector3.ZERO
	var middle := Vector3.ZERO
	for i in cols:
		by += (pins[i] - points[i]) / cols
		middle += points[i] / cols
	var spin := Basis(Vector3.UP, turn - clampf(turn, -TWIRL * pace, TWIRL * pace))
	for i in points.size():
		points[i] = middle + spin * (points[i] - middle)
		_last[i] = middle + spin * (_last[i] - middle)
	var flat := Vector3(by.x, 0, by.z)
	var slow := flat.limit_length(BRISK * pace) + Vector3.UP * by.y * (1.0 - HEAVE)
	shift(by - slow)
	var kick := (slow - _pace) * (INHERIT if slow.length() > _pace.length() else COAST) / steps
	_pace = slow
	for i in points.size():
		_last[i] -= kick


func _blow(wind: Vector3) -> void:
	_push.fill(haul * FALL * pace * pace / (steps * steps))
	for i in range(cols, points.size()):
		if points[i].y > points[i % cols].y:
			_push[i] *= HEAVY
	var gain := AIR * pace / heft / (4.0 * steps * steps)
	for r in rows - 1:
		for c in cols - 1 + int(loop):
			var a := r * cols + c
			var b := r * cols + (c + 1) % cols
			var out := (points[b + cols] - points[a]).cross(points[a + cols] - points[b])
			if out.length_squared() < 0.0000001:
				continue
			out = out.normalized()
			var moved := (points[a] - _last[a] + points[b] - _last[b] + points[a + cols] - _last[a + cols] + points[b + cols] - _last[b + cols]) * 0.25 * steps * Vector3(1, 0.5, 1)
			var eddy := Vector3(sin(_clock * 0.31 + r * 1.3 + c * 0.9), 0.4 * sin(_clock * 0.23 + c * 1.7), cos(_clock * 0.27 + r * 1.1 - c * 0.7)) * wind.distance_to(moved) * 0.22
			var force := out * out.dot((wind + eddy - moved).limit_length(GALE * pace)) * gain + out * sin(_clock * 0.42 - r * 1.25 + c * 0.35) * (wind - moved).limit_length(GALE * pace).length() * FLUTTER * gain
			for i: int in [a, b, a + cols, b + cols]:
				if i >= cols:
					_push[i] += force


func _collide(body: Array, u: float) -> void:
	for part: Array in body:
		var a: Vector3 = part[0].lerp(part[1], u)
		var b: Vector3 = part[2].lerp(part[3], u)
		var way := b - a
		var size := maxf(way.length_squared(), 0.0001)
		var room: float = part[4] + SKIN
		var reach := room * room
		var lean: Vector3 = part[5]
		var slip: Vector3 = (part[1] - part[0] + part[3] - part[2]) * 0.5 / steps
		for i in range(cols, points.size()):
			var at := points[i]
			var near := a + way * clampf((at - a).dot(way) / size, 0.0, 1.0)
			var out := at - near
			var far := out.length_squared()
			if far >= reach:
				continue
			far = sqrt(far)
			var free := near + (out / maxf(far, 0.001) + lean).normalized() * room
			points[i] = free
			_last[i] = (_last[i] + free - at).lerp(free - slip, RUB)
	for i in range(cols, points.size()):
		if points[i].y < FLOOR:
			points[i].y = FLOOR
			_last[i] = _last[i].lerp(points[i], RUB)
