extends RefCounted

const Build = preload("res://build.gd")
const Rig = preload("res://medusa_rig.gd")
const SPACING := 0.5
const ASTRAY := 1.0
const DROP := [-0.95, -0.35]
const OVER := 1.7
const TIP := 4
const SPARE := 60
const SOFT := 16
const SWAY := 0.75
const WAVE := 20.0
const TIGHT := 0.24
const SWING := 5.0

var yaws := PackedFloat32Array()
var pitches := PackedFloat32Array()

var heading := 0.0

var _gone := 0.0
var _swims := false
var _track := PackedVector3Array()
var _high := PackedFloat32Array()


func begin(joints: PackedVector3Array, angles: PackedFloat32Array) -> void:
	_track = PackedVector3Array()
	for i in range(joints.size() - 1, 0, -1):
		var from := Build.flat(joints[i])
		var to := Build.flat(joints[i - 1])
		var steps := maxi(ceili(from.distance_to(to) / SPACING), 1)
		for k in steps:
			_track.append(from.lerp(to, float(k) / steps))
	var tip := Build.flat(joints[0])
	var out := Build.flat(joints[0] - joints[1]).normalized()
	for i in SPARE:
		_track.append(tip + out * SPACING * i)
	face()
	_gone = 0.0
	yaws.resize(Rig.LINKS)
	pitches = angles.duplicate()
	_high.resize(Rig.LINKS + 1)
	_high.fill(0.0)


func face() -> void:
	heading = atan2(_track[0].x - _track[4].x, _track[0].z - _track[4].z)


func passed(from: Vector3, goal: Vector3) -> bool:
	var gap := goal - from
	if gap.length() < 2.5:
		return cos(heading) > 0.3
	return gap.length() < 9.0 and cos(heading) > 0.5 and gap.normalized().dot(Vector3(sin(heading), 0, cos(heading))) < 0.4


func swim(from: Vector3, goal: Vector3, pace: float) -> Vector3:
	var gap := goal - from
	gap.z -= minf(gap.length() * 0.6, SWING)
	_gone += pace
	_swims = true
	var want := atan2(gap.x, gap.z) + SWAY * sin(TAU * _gone / WAVE) * smoothstep(3.0, 11.0, gap.length())
	heading += clampf(wrapf(want - heading, -PI, PI), -TIGHT * pace, TIGHT * pace)
	return from + Vector3(sin(heading), 0, cos(heading)) * pace


func follow(hips: Vector3, beat: float) -> void:
	hips = Build.flat(hips)
	if not _swims and (hips - _track[0]).dot(_track[0] - _track[3]) < 0.0:
		_back_off(hips)
	if hips.distance_to(_track[0]) > (SPACING if _swims else ASTRAY):
		_track.insert(0, hips)
		for i in range(1, SOFT):
			_track[i] = _track[i].lerp((_track[i - 1] + _track[i + 1]) * 0.5, 0.45)
	var joints := PackedVector3Array([hips])
	var last := hips
	var next := 0
	for i in Rig.LINKS:
		var left: float = Rig.LINK * cos(DROP[i] if i < DROP.size() else pitches[i])
		while next < _track.size() - 1 and last.distance_to(_track[next]) < left:
			left -= last.distance_to(_track[next])
			last = _track[next]
			next += 1
		var way := _track[next] - last
		last += (way.normalized() if way.length() > 0.01 else (joints[i] - joints[maxi(i - 1, 0)]).normalized()) * left
		joints.append(last)
	_track.resize(mini(next + SPARE, _track.size()))
	_swims = false
	_climb(joints)
	var before := pitches.duplicate()
	for i in Rig.LINKS:
		var gap := joints[i + 1] - joints[i]
		var yaw := atan2(gap.x, gap.z)
		yaws[i] = yaw if i == 0 else yaws[i - 1] + wrapf(yaw - yaws[i - 1], -PI, PI)
		pitches[i] = DROP[i] if i < DROP.size() else asin(clampf((_high[i + 1] - _high[i]) / Rig.LINK, -0.6, 0.6))
	for i in TIP:
		pitches[Rig.LINKS - TIP + i] = maxf(pitches[Rig.LINKS - TIP + i], 0.1 + 0.2 * i + 0.05 * sin(beat * 0.09 + i))
	for i in Rig.LINKS:
		pitches[i] = lerpf(before[i], pitches[i], 0.15)


func _back_off(hips: Vector3) -> void:
	var near := 0
	while near < _track.size() - SPARE and hips.distance_to(_track[near + 1]) < hips.distance_to(_track[near]):
		near += 1
	_track = _track.slice(near)


func _climb(joints: PackedVector3Array) -> void:
	for i in range(joints.size() - 1, 2, -1):
		var want := 0.0
		for k in range(i + 3, joints.size()):
			var room := (Rig.girth(Rig.LINKS - i) + Rig.girth(Rig.LINKS - k)) * 0.9
			var gap := joints[i].distance_to(joints[k])
			want = maxf(want, (_high[k] + room) * smoothstep(room * OVER, room * 0.7, gap))
		_high[i] = lerpf(_high[i], want, 0.18)
	for pass_ in 2:
		var rough := _high.duplicate()
		for i in range(1, _high.size() - 1):
			_high[i] = maxf(rough[i] * 0.97, (rough[i - 1] + rough[i + 1]) * 0.42)
