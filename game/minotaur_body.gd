extends "res://boss.gd"

const Frame = preload("res://minotaur_frame.gd")
const Hand = Frame.Hand
const Foot = Frame.Foot
const MAX_HEALTH := 2300.0
const MAX_STAGGER := 130.0
const KNEEL_FRAMES := 230
const RISE_FRAMES := 34
const FALL_FRAMES := 430
const TOPPLE := 0
const SOFT_FLASH := 0.35
const LAST_WORD := "Say his name"
const Theseus = preload("res://theseus.gd")
const HEART := Vector3(1.7, 9.3, 2.7)
const SPIKE_SLIDE := 1.9

enum Myth { BOWS, LISTENS, REARS }

const BLOCK := 1.9
const TINT := Color("3f4192")
const BLOOD := Color("ffc04a")
const BAR := [[Color("8f95ff"), Color("3a3cb0")], [Color("ffe2a0"), Color("ffae1a")]]
const GLINT_FRAMES := 16
const START := Vector3(0, 0, -11.0)
const ROOM := Rect2(-22.0, -20.0, 44.0, 28.0)
const CORNER := 31.0
const PARTS := {axe = 620.0, horns = 620.0, hooves = 580.0}
const LIVE := ["warning", "stray", "rend", "sweep", "splat", "glob"]
const KEEP := 12.5
const WALK := 0.145
const TURN := 0.032
const LEAD := 3.6
const GAIT := 1.5
const STEP_FRAMES := 20
const BACKSTEP := 0.8
const LIMP := 0.4
const STRIDES := 0.6
const SPRING := 1.75
const CALM := 0.85
const LOOSE := 0.5
const CHOKE := 3.2
const HAFT_NEAR := 3.2
const INERTIA := 7.0
const SWAY := 0.24
const STUMP := 4.7
const SHAFT_HELD := 0.9
const SHAFT_TIP := 3.9
const DIRE_SHARE := 0.25
const LAST_ROAR := 116
const STOOP := Vector3(0.12, 0, 0)
const FACE_UP := Vector3(-0.3, 0, 0)
const STUCK_OPEN := 190
const LAST_STUCK := 80
const REEL_FRAMES := 100
const FLOOR := 1.05
const BLADE_LOW := 1.2
const BLADE_ROOM := 2.0
const BLADE_PAST := 1.5
const BLADE_PULL := 0.6
const HAND_ROOM := 1.3
const HEAD_ROOM := 3.4
const BODY_ROOM := 4.2
const REST_BLADE := Vector3(8.6, 3.4, 7.6)
const REST_GRIP := Vector3(9.0, 4.8, 2.0)
const REST_LEFT := Vector3(-8.4, 5.2, 3.2)
const REST_NORMAL := Vector3(0.75, 0.6, -0.3)
const BUCKLE := 86
const DROP_AXE := 58
const KNEES := 122
const REACHING := 196
const THUD := 250
const STILL := 330

var frame := Frame.new()
var parts := PARTS.duplicate()

var _speed := Vector3.ZERO
var _moved := Vector3.ZERO
var _sink_to := 0.0
var _slide_to := Vector3.ZERO
var _tilt_to := Vector3.ZERO
var _lean_to := Vector3.ZERO
var _look_to := Vector3.ZERO
var _jaw_to := 0.0
var _pace := 0.12
var _push := Vector3.ZERO
var _bob := 0.0
var _blade := Vector3.ZERO
var _blade_was := Vector3.ZERO
var _blade_speed := Vector3.ZERO
var _blade_to := Vector3.ZERO
var _blade_gain := 1.0
var _blade_from := Vector3.ZERO
var _blade_driven := false
var _blade_low := BLADE_LOW
var _normal := Vector3.UP
var _normal_to := Vector3.UP
var _both := false
var _loose := false
var _shed := false
var _shed_from := Transform3D.IDENTITY
var _shed_to := Transform3D.IDENTITY
var _shed_left := 0
var _open := 0
var _pinned := Vector3.INF
var _heat := 0.0
var _axe_heat := 0.0
var _power := 0.0
var _slain := false
var _shoved := -1
var _shove := 0.0
var _swing_speed := Vector2.ZERO
var _flow: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _damp := CALM
var _drive := Vector3.ZERO
var _clasp := 0.0
var _turning := 0.0
var _dire := false
var _dread := 0.0
var _short := false
var _shaft: Node3D
var _point := Vector3.FORWARD
var _point_to := Vector3.FORWARD
var _choke := CHOKE
var _grave := Vector3.ZERO
var _grave_yaw := 0.0
var _halo: MeshInstance3D
var _gleam := 1.0
var myth := Myth.BOWS
var _spike: Node3D
var _spike_at := Transform3D.IDENTITY
var _reared := 0


func _init() -> void:
	health = MAX_HEALTH


func _ready() -> void:
	add_child(frame)
	frame.build()
	_halo = Build.add(self, Build.hoop(0.86, 1.0), Build.paint(Color(Build.ACT, 0.9), true))
	_halo.material_override.no_depth_test = true
	frame.at = START
	for foot in frame.feet:
		foot.pos = frame.stance(foot)
	_stand_easy()
	_snap_still()


func _snap_still() -> void:
	frame.sink = _sink_to
	frame.slide = _slide_to
	frame.tilt = _tilt_to
	frame.lean = _lean_to
	frame.look = _look_to
	frame.trunk()
	for hand in frame.hands:
		hand.pos = hand.goal
		hand.was = hand.pos
	_blade = _blade_to
	_blade_was = _blade
	_normal = _normal_to
	for i in 3:
		_pose()


func furious() -> bool:
	return health <= MAX_HEALTH * 0.5


func desperate() -> bool:
	return health > 0.0 and health <= MAX_HEALTH * DIRE_SHARE


func doomed() -> bool:
	return health <= 0.0 and not _slain


func center() -> Vector3:
	return frame.at


func armed() -> bool:
	return parts.axe > 0.0


func heart() -> Vector3:
	return frame.chest * HEART


func weak_spot() -> Vector3:
	return heart() if myth == Myth.REARS else frame.on_head(Frame.RING)


func ankle() -> Vector3:
	return frame.on_head(Frame.FACE)


func execute() -> void:
	main.rite = Theseus.new(main)


func exposed() -> bool:
	return _open > 0 or kneel > RISE_FRAMES or doomed()


func reeling() -> bool:
	return kneel > 0 or _attack.is_valid() and _attack.get_method() in ["_reel", "_stuck", "_gasp"]


func out() -> bool:
	return kneel > 0 or health <= 0.0


func gauges() -> Array:
	var list := [["Axe", parts.axe / PARTS.axe], ["Horns", parts.horns / PARTS.horns]]
	return list


func targets() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if _slain:
		return list
	if doomed():
		return [{part = "plug", pos = weak_spot(), radius = 2.0}]
	var face := frame.on_head(Frame.FACE)
	if exposed():
		list.append({part = "plug", pos = weak_spot(), radius = 2.3})
	list.append({part = "horns" if parts.horns > 0.0 else "head", pos = face, radius = 2.4})
	if armed() and not _loose:
		list.append({part = "axe", pos = _blade, radius = 2.3})
	for foot in frame.feet:
		list.append({part = "hooves" if parts.hooves > 0.0 else "leg", pos = foot.pos + Vector3.UP * (1.4 + foot.lift), radius = 1.7})
	var belly := frame.hips * Vector3(0, 7.4, -1.0)
	list.append({part = "body", pos = belly, radius = maxf(3.0, belly.y - 2.4)})
	list.append({part = "body", pos = frame.chest * Vector3(0, 12.0, 0.8), radius = 3.8})
	return list


func solids() -> Array[Vector3]:
	var list: Array[Vector3] = []
	for foot in frame.feet:
		if foot.lift < 2.0:
			list.append(Build.flat(foot.pos))
	for spot: Vector3 in [frame.on_head(Frame.FACE), frame.on_head(Vector3(0, 0, 0.2)), frame.hands[0].pos, frame.hands[1].pos, frame.chest * Vector3(1.6, 11.0, 2.0), frame.chest * Vector3(-1.6, 11.0, 2.0), frame.hips * Vector3(0, 7.0, 0.0)]:
		if spot.y < 3.4:
			list.append(Build.flat(spot))
	if fallen >= THUD:
		for spot: Vector3 in [Vector3(0, 9.0, 0), Vector3(4.6, 12.0, 0.8), Vector3(-4.6, 12.0, 0.8), Vector3(3.0, 12.5, 0), Vector3(-3.0, 12.5, 0)]:
			list.append(Build.flat(frame.chest * spot))
	return list


func bait() -> Array:
	return frame.feet.map(func(f: Foot) -> Vector3: return Build.flat(f.pos)) + [Build.flat(frame.at)]


func flinch(part: String, way: Vector3, force: float) -> void:
	_push += way * 0.05 * force
	if part in ["horns", "head", "plug"]:
		frame.look += Vector3(-0.05, 0.05 * signf(way.x), 0) * force
	frame.lean += Vector3(-0.02 * force, 0, 0.015 * signf(way.x) * force)


func take(part: String, damage: float, push: float, heavy: bool) -> void:
	if health <= 0.0 or main.player.health <= 0 or _doing(["_despair"]):
		return
	_lit[part] = 4
	var share := 0.5
	match part:
		"plug":
			share = 1.3
			if heavy:
				share = 3.0
				if kneel > 0:
					kneel = mini(kneel, RISE_FRAMES + 6)
				main.finisher(weak_spot())
		"head", "horns":
			share = 0.75
		"hooves", "axe":
			share = 0.62
		"burn":
			share = 1.0
	if parts.has(part) and parts[part] > 0.0:
		parts[part] -= damage
		if parts[part] <= 0.0:
			_break(part)
	health = maxf(health - damage * share, 0.0)
	if health <= 0.0:
		_fall()
	elif kneel == 0:
		if _shoved != _clock:
			_shove = 0.0
		_shoved = _clock
		stagger += maxf(push - _shove, 0.0)
		_shove = maxf(_shove, push)
		if stagger >= MAX_STAGGER:
			_start_kneel()


func _break(part: String) -> void:
	parts[part] = 0.0
	stagger += 40.0
	match part:
		"axe":
			main.part_broken(_blade)
			_drop_axe(Vector3(0.1, 0.34, 0.12))
			if _doing(["_cleave", "_whirl", "_throw"]):
				_break_off()
		"horns":
			var spot := frame.on_head(Frame.TIP)
			main.part_broken(spot)
			_drop_horn()
			if _doing(["_charge", "_gore", "_stuck"]):
				_break_off()
		"hooves":
			main.part_broken(frame.feet[1].pos + Vector3.UP * 1.5)
			if _doing(["_stomp"]):
				_break_off()


func _break_off() -> void:
	main.hazards.clear(LIVE)
	_stop()
	_pause = 26


func _drop_horn() -> void:
	var loose := snap_horn(1)
	main.hazards.keep(loose, frame.base().basis * Vector3(0.09, 0.4, -0.05), Vector3(0.09, 0.05, 0.12), 1.1)


func snap_horn(i: int) -> Node3D:
	frame.horned[i] = false
	var scene: Node = load("res://assets/minotaur/kit.glb").instantiate()
	var loose: Node3D = scene.get_node("Horn")
	scene.remove_child(loose)
	scene.free()
	frame.hide_.wear(loose)
	main.hazards.add_child(loose)
	var side := i * 2.0 - 1.0
	loose.transform = Transform3D(frame.head.basis.orthonormalized() * Basis(Vector3.RIGHT, Frame.NOD) * Basis(Vector3.UP, PI * float(i == 0)), frame.on_head(Frame.TIP * Vector3(side, 1, 1))).scaled_local(Vector3.ONE * Frame.HEAD_SIZE)
	return loose


func pierce(horn: Node3D) -> void:
	_spike = horn
	_spike_at = frame.chest.affine_inverse() * horn.transform


func _drop_axe(way: Vector3) -> void:
	if _shed:
		return
	_shed = true
	_loose = true
	_both = false
	if _shaft:
		main.hazards.keep(_shaft, frame.base().basis * Vector3(-0.14, 0.2, 0.1), Vector3(0.12, 0.03, 0.05), 0.5)
		_shaft = null
	_shed_from = frame.axe.transform
	_shed_left = 0
	var flat := Build.flat(_shed_from.basis.y)
	flat = flat.normalized() if flat.length() > 0.2 else frame.way()
	var middle: Vector3 = main.clamp_to_street(_shed_from * Vector3(0, 6.0, 0) + way * 12.0, 7.0)
	_shed_to = Transform3D(Basis(flat.cross(Vector3.UP), flat, Vector3.UP), middle + Vector3.UP * 0.75 - flat * 6.0)


func _tick_shed() -> void:
	if not _shed or _shed_left > 90:
		return
	_shed_left += 1
	var u := minf(_shed_left / 30.0, 1.0)
	var bounce := 0.0
	if _shed_left > 30:
		var k := (_shed_left - 30) / 26.0
		bounce = 1.1 * absf(sin(k * PI)) * maxf(1.0 - k, 0.0)
	var turn := _shed_from.basis.get_rotation_quaternion().slerp(_shed_to.basis.get_rotation_quaternion(), smoothstep(0.0, 1.0, u))
	var middle := (_shed_from * Vector3(0, 6.0, 0)).lerp(_shed_to * Vector3(0, 6.0, 0), u)
	middle.y = lerpf((_shed_from * Vector3(0, 6.0, 0)).y, (_shed_to * Vector3(0, 6.0, 0)).y, pow(u, 2.1)) + bounce
	var basis_ := Basis(turn) * Basis(Vector3.RIGHT, 0.05 * bounce)
	frame.axe.transform = Transform3D(basis_, middle - basis_.y * 6.0)
	if _shed_left == 30:
		main.crash(Build.flat(middle), 4.0, "", 0.8, false)
		main.sfx.play("wreck")


func numb(part: String) -> void:
	if part != "axe":
		_start_reel(REEL_FRAMES)


func rattled(at: Vector3, radius: float) -> void:
	if Build.flat(frame.at - at).length() < radius + 4.0:
		_start_reel(REEL_FRAMES)


func quench() -> void:
	take("burn", 120.0, 0.0, false)
	if health > 0.0:
		_start_kneel(190)


func graze(power: float) -> void:
	take("head", 90.0 + 60.0 * power, 45.0, false)
	_start_reel(REEL_FRAMES + 20)


func _start_reel(frames: int) -> void:
	if kneel > 0 or health <= 0.0 or _doing(["_stuck", "_reel", "_roar", "_despair"]):
		return
	main.hazards.clear(LIVE)
	_stop()
	_open = frames
	_attack = Callable(self, "_reel").bind(frames)
	_t = 0


func _start_kneel(frames := KNEEL_FRAMES) -> void:
	if _doing(["_despair"]):
		return
	stagger = 0.0
	kneel = frames
	_stop()
	_pause = 26
	main.hazards.clear(LIVE)
	main.felled(Build.flat(frame.at + frame.way() * 6.0))
	main.arena.shake(Build.flat(frame.at + frame.way() * 6.0), 5.0)


func _fall() -> void:
	kneel = 0
	_stop()
	main.hazards.clear_all()
	var room := Rect2(-9.0, -12.0, 18.0, 4.0)
	_grave = Vector3(clampf(frame.at.x, room.position.x, room.end.x), 0, clampf(frame.at.z, room.position.y, room.end.y))
	_grave_yaw = clampf(atan2(main.player.position.x - _grave.x, main.player.position.z - _grave.z), -0.3, 0.3)
	main.last_stand(_grave + Basis(Vector3.UP, _grave_yaw) * Vector3(0, 0, 11.0))
	main.arena.clear_floor(_grave + Vector3(0, 0, 12.0), 27.0)


func shot_down() -> void:
	_slain = true
	main.slain(weak_spot())


func _stop() -> void:
	_attack = Callable()
	_open = 0
	main.arena.beckon(frame.at, frame.at, -INF)
	_loose = _shed
	_both = false
	_blade_driven = false
	_pinned = Vector3.INF
	_heat = 0.0
	for hand in frame.hands:
		hand.driven = false
		hand.gain = 1.0
		hand.held = 0.0
		hand.face = Vector3.ZERO
	for foot in frame.feet:
		foot.hold = 0


func _break_axe() -> void:
	if _short or _shed:
		return
	_short = true
	_shaft = frame.break_axe()


func _bare(side: float) -> bool:
	return not armed() if side > 0.0 else _shaft == null


func _doing(names: Array) -> bool:
	return _attack.is_valid() and _attack.get_method() in names


func loom() -> void:
	_clock += 1
	_stop()
	_stand_easy()
	_look_to.x += 0.06 * sin(_clock * 0.09)
	_jaw_to = 0.18 + 0.14 * sin(_clock * 0.06)
	_speed *= 0.85
	_settle()


func _stand_easy() -> void:
	var gap: Vector3 = main.player.position - frame.at
	var off := clampf(wrapf(atan2(gap.x, gap.z) - frame.yaw, -PI, PI), -0.8, 0.8)
	var breath := sin(_clock * lerpf(0.045, 0.09, _dread))
	_pace = 0.1
	_damp = CALM
	_choke = CHOKE
	frame.blown *= 0.8
	var rests := clampf(1.8 * sin(_clock * 0.021), -1.0, 1.0)
	_sink_to = 0.3 + 0.14 * breath + 0.9 * _dread
	_slide_to = Vector3(0.6 * rests, 0, 0)
	_tilt_to = Vector3(0, 0, -0.045 * rests)
	_lean_to = STOOP + Vector3(0.045 * breath * (1.0 + _dread) + 0.26 * _dread, off * 0.35, 0.05 * rests)
	_look_to = FACE_UP + Vector3(0.05 * sin(_clock * 0.031), off * 0.7, 0.07 * sin(_clock * 0.017))
	_jaw_to = 0.05 + 0.22 * pow(maxf(sin(_clock * 0.02), 0.0), 6.0)
	_blade_gain = 1.0
	_normal_to = frame.base().basis * REST_NORMAL
	_both = false
	var sway := Vector3(0, 0.25 * breath, 0.3 * sin(_clock * 0.03))
	_blade_to = frame.base() * (REST_BLADE + sway)
	frame.hands[1].goal = frame.base() * (REST_GRIP + sway * 0.7)
	frame.hands[0].goal = frame.base() * (REST_LEFT + sway)
	if _shed:
		frame.hands[1].goal = frame.base() * (REST_LEFT * Vector3(-1, 1, 1) - sway)
	_point_to = frame.base().basis * Vector3(-0.35, -0.45, 0.9)
	for hand in frame.hands:
		hand.gain = 1.0
		hand.open_to = 0.0
		hand.face = Vector3.ZERO
	for foot in frame.feet:
		foot.heel = 0.0


func _turn_to(at: Vector3, rate := TURN) -> float:
	var gap := at - frame.at
	if gap.length() < 1.0:
		return 0.0
	var off := wrapf(atan2(gap.x, gap.z) - frame.yaw, -PI, PI)
	_turning = lerpf(_turning, clampf(off * 0.12, -rate, rate), 0.25)
	frame.yaw = wrapf(frame.yaw + _turning, -PI, PI)
	return off


func _walk_to(goal: Vector3, pace: float) -> void:
	var gap := Build.flat(goal - frame.at)
	var want := gap.limit_length(1.0) * pace if gap.length() > 1.2 else Vector3.ZERO
	want += _off_things(want)
	_speed = _speed.lerp(want, 0.07)


func _off_things(want: Vector3) -> Vector3:
	var push := Vector3.ZERO
	for thing: Dictionary in main.arena.columns:
		var gap := Build.flat(frame.at - thing.pos)
		if gap.length() < 6.5:
			push += (gap.normalized() + gap.normalized().cross(Vector3.UP) * signf(gap.cross(want).y + 0.01) * 0.8) * 0.09 * (1.0 - gap.length() / 6.5)
	return push


func _inside(at: Vector3) -> Vector3:
	var best := _within(at, ROOM)
	var over := maxf(absf(best.x) + absf(best.z) - CORNER, 0.0) * 0.5
	best -= Vector3(signf(best.x), 0, signf(best.z)) * over
	for lane: Rect2 in main.arena.lanes():
		var spot := _within(at, lane)
		if spot.distance_to(at) < best.distance_to(at):
			best = spot
	return best


static func _within(at: Vector3, room: Rect2) -> Vector3:
	return Vector3(clampf(at.x, room.position.x, room.end.x), 0, clampf(at.z, room.position.y, room.end.y))


func _free_run(way: Vector3) -> float:
	var near := 0.0
	for i in 60:
		if not _clear_at(near + 1.0, way):
			break
		near += 1.0
	var far := near + 1.0
	for i in 4:
		var half := (near + far) * 0.5
		if _clear_at(half, way):
			near = half
		else:
			far = half
	return near


func _clear_at(far: float, way: Vector3) -> bool:
	var at := Build.flat(frame.at) + way * far
	return _inside(at).distance_to(at) < 0.05


func _plant(foot: Foot, spot: Vector3, frames: int, high := 1.6, hold := 40, toe := 0.0) -> void:
	foot.mark = main.clamp_to_street(spot)
	foot.from = foot.pos
	foot.yaw_from = foot.yaw
	foot.step = 0
	foot.frames = frames
	foot.high = high
	foot.toe = toe
	foot.hold = frames + hold
	foot.wide = 0.0


func _tick_feet() -> void:
	for foot in frame.feet:
		foot.hold = maxi(foot.hold - 1, 0)
	var pace := _moved.length()
	var lead := _moved * minf(LEAD / maxf(pace, 0.01), 7.0)
	var busy := frame.feet.any(func(f: Foot) -> bool: return f.step < f.frames and f.step < int(f.frames * (0.55 if pace > 0.4 else 0.92)))
	var worst: Foot = null
	var most := GAIT + minf(pace * 3.0, 1.8)
	for foot in frame.feet:
		var home := frame.stance(foot) + lead
		if foot.step >= foot.frames and foot.hold == 0 and not (foot.lift > 0.0 and _doing(["_stomp", "_hurl"])):
			var off := Build.flat(home - foot.pos).length() + 2.2 * absf(wrapf(foot.yaw - frame.yaw, -PI, PI))
			if off > most:
				most = off
				worst = foot
	if worst and not busy:
		worst.step = 0
		worst.frames = int(clampf(STEP_FRAMES - pace * 13.0, 9.0, STEP_FRAMES))
		worst.from = worst.pos
		worst.yaw_from = worst.yaw
		worst.mark = Vector3.INF
		worst.high = 1.1 + 0.5 * minf(pace, 1.0)
		worst.toe = 0.0
	for foot in frame.feet:
		if foot.step < foot.frames:
			foot.step += 1
			var u := float(foot.step) / foot.frames
			var planned := foot.mark != Vector3.INF
			foot.to = foot.mark if planned else frame.stance(foot) + _moved * (foot.frames - foot.step) + lead
			foot.pos = foot.from.lerp(foot.to, smoothstep(0.0, 1.0, u))
			if planned and foot.wide > 0.0:
				var out := foot.from - frame.at
				var goal := foot.to - frame.at
				foot.pos = frame.at + out.normalized().rotated(Vector3.UP, wrapf(out.signed_angle_to(goal, Vector3.UP), -BACKSTEP, TAU - BACKSTEP) * u) * lerpf(out.length(), goal.length(), u)
			foot.yaw = foot.yaw_from + wrapf(frame.yaw + foot.toe - foot.yaw_from, -PI, PI) * u
			foot.lift = foot.high * (smoothstep(0.0, 0.5, u) * (1.0 - pow(u, 4.0)) if planned else sin(PI * pow(u, 0.8)))
			foot.tilt = lerpf(foot.tilt, (0.8 * (1.0 - u / 0.4) if u < 0.4 else -0.2 * (1.0 - u)) * minf(0.5 + pace * 1.6, 1.0), 0.45)
			if foot.step == foot.frames:
				foot.lift = 0.0
				foot.tilt = 0.0
				_footfall(foot, maxf(pace, 0.4 * foot.high) if planned else pace)
		else:
			foot.tilt = lerpf(foot.tilt, foot.heel, 0.35)
			if not _doing(["_stomp", "_charge", "_hurl"]):
				foot.lift = lerpf(foot.lift, 0.0, 0.3)


func _footfall(foot: Foot, pace: float) -> void:
	_bob += 0.09 + 0.22 * pace + (LIMP if parts.hooves <= 0.0 and foot.side > 0.0 else 0.0)
	if pace > STRIDES:
		main.hazards.impact(foot.pos, 0.45 * pace, frame.way() + Vector3.UP)
	main.jolt(0.14 + 0.3 * pace, Vector3.DOWN * 0.2)
	main.hazards.spray("dust_ring", foot.pos, 0.6 + 0.6 * pace)
	main.sfx.play("step")
	main.street.crush(foot.pos, 1.8)
	main.hazards.crush(foot.pos, 1.8)
	main.arena.nudge(foot.pos, 1.8)
	main.arena.smash(foot.pos, 1.6)


func _settle() -> void:
	_power = move_toward(_power, 1.0 if _enraged and health > 0.0 else 0.0, 0.02)
	_dread = move_toward(_dread, float(_dire and health > 0.0 and not (_doing(["_despair"]) and _t < LAST_ROAR)), 0.02)
	main.mood(_power if health > 0.0 else 1.0, _dread)
	_open = maxi(_open - 1, 0)
	var before := frame.at
	frame.at = _inside(frame.at + _speed + _push) if fallen < BUCKLE else frame.at
	if _pinned == Vector3.INF and fallen == 0 and not _doing(["_charge"]):
		frame.at = _off_pillars(frame.at, BODY_ROOM, 0.22)
	_turning *= 0.94
	var pull := frame.base().basis.inverse() * (frame.at - before - _moved)
	_drive = _drive.lerp(pull if fallen == 0 and kneel == 0 else Vector3.ZERO, 0.18)
	_moved = frame.at - before
	_push *= 0.7
	if fallen < BUCKLE and frame.kneeling < 0.3:
		_tick_feet()
	_bob *= 0.84
	var bear := clampf(frame.feet[0].lift - frame.feet[1].lift, -1.6, 1.6)
	frame.sink = _spring(0, Vector3(frame.sink, 0, 0), Vector3(_sink_to + _bob * 2.4, 0, 0), _pace * 1.4).x
	frame.slide = _spring(1, frame.slide, _slide_to + Vector3(0.55 * bear, 0, 0), _pace * 1.1)
	frame.tilt = _spring(2, frame.tilt, _tilt_to + (Vector3(_drive.z, 0, -_drive.x) * INERTIA).limit_length(SWAY) + Vector3(0, 0, -0.04 * bear), _pace * 1.1)
	frame.lean = _spring(3, frame.lean, _lean_to + Vector3(_bob * 0.2, 0, 0), _pace)
	frame.look = _spring(4, frame.look, _look_to, _pace * 1.3)
	frame.jaw = lerpf(frame.jaw, _jaw_to, 0.25)
	_flutter()
	frame.trunk()
	_hold_pin()
	if _clock % 4 == 0 and health > 0.0:
		_brush()
	_tick_shed()
	_move_blade()
	_clasp = move_toward(_clasp, float(_both and not _loose), 0.12)
	for hand: Hand in [frame.hands[1], frame.hands[0]]:
		_move_hand(hand)
	_pose()


func _spring(i: int, now: Vector3, goal: Vector3, pace: float) -> Vector3:
	if pace >= 1.0:
		_flow[i] = Vector3.ZERO
		return goal
	var stiff := pace * SPRING
	_flow[i] = (_flow[i] + (goal - now) * stiff * stiff) / (1.0 + 2.0 * _damp * stiff + stiff * stiff)
	return now + _flow[i]


func _hold_pin() -> void:
	if _pinned == Vector3.INF:
		return
	var gap := _pinned - frame.on_head(Vector3(0, 1.6, 1.6))
	frame.at += Build.flat(gap) * 0.4
	frame.sink = clampf(frame.sink - gap.y * 0.4, -1.0, 4.2)
	frame.trunk()


func _flutter() -> void:
	var drive := Vector2(_speed.dot(frame.way()) * 2.4, _speed.dot(frame.way().cross(Vector3.UP)) * 1.6) + Vector2(_bob * 0.8, 0)
	var still := 1.0 if fallen < STILL else 0.0
	_swing_speed = _swing_speed * 0.86 + (drive - frame.swing) * 0.05 * still
	frame.swing = (frame.swing + _swing_speed * still).clamp(Vector2(-1.1, -0.6), Vector2(1.1, 0.6))
	for i in 2:
		var beat := pow(maxf(sin(_clock * (0.033 + 0.011 * i) + i * 2.0), 0.0), 24.0) * still
		frame.ears[i] = lerpf(frame.ears[i], beat * sin(_clock * 0.9) - 0.7 * _heat - 0.6 * float(reeling()), 0.3)


func _move_blade() -> void:
	if _shed:
		return
	if not _blade_driven:
		if _short:
			_blade_to = frame.hands[1].pos + (_blade_to - frame.hands[1].pos).limit_length(STUMP)
		_blade_speed += (_blade_to - _blade) * 0.045 * _blade_gain - _blade_speed * 0.38 * sqrt(_blade_gain)
		_blade = _blade_was + _blade_speed + _speed
	else:
		_blade_speed = (_blade - _blade_was).limit_length(1.2)
	if not _blade_driven:
		_blade = _off_pillars(_blade, BLADE_ROOM)
		_blade = _blade.move_toward(main.clamp_to_street(_blade, -BLADE_PAST) + Vector3.UP * _blade.y, BLADE_PULL)
	_blade.y = maxf(_blade.y, _blade_low)
	_blade_was = _blade
	var face := _normal_to.normalized() * (1.0 if _normal.dot(_normal_to) >= 0.0 else -1.0)
	_normal = _normal.lerp(face, 0.4 if _blade_driven else 0.14).normalized()
	var way := _point_to.normalized()
	_point = _point.slerp(way if _point.dot(way) > -0.9 else -frame.chest.basis.x.slide(_point).normalized(), 0.14).normalized()
	_point.y = maxf(_point.y, (0.2 - frame.hands[0].pos.y) / SHAFT_TIP)
	_point = _point.normalized()


func _off_pillars(at: Vector3, room: float, most := 0.6) -> Vector3:
	for thing: Dictionary in main.arena.columns:
		var gap := Build.flat(at - thing.pos)
		if at.y < thing.tall + 1.0 and gap.length() < thing.size + room:
			at += gap.normalized() * minf(thing.size + room - gap.length(), most)
	return at


func _brush() -> void:
	for foot in frame.feet:
		main.arena.nudge(foot.pos, 1.7)
		main.arena.smash(foot.pos, 1.3)
	for at: Vector3 in [frame.hands[0].pos, frame.hands[1].pos, _blade]:
		if at.y < 3.6:
			main.arena.nudge(at, 1.7)
			main.arena.smash(at, 0.8)


func _move_hand(hand: Hand) -> void:
	var holds := hand.side > 0.0 and not _loose
	var haft := frame.hands[1].pos + (frame.hands[1].pos - _blade).normalized() * _choke
	if _both and hand.side < 0.0 and not _loose:
		hand.goal = haft
		hand.gain = 3.0
	if not hand.driven and hand.goal.y > 2.0:
		var elbow: Vector3 = hand.limb.lower.transform.origin
		var near := Geometry3D.get_closest_points_between_segments(elbow, hand.goal, frame.on_head(Vector3(0, 0.2, 0.0)), frame.on_head(Vector3(0, -0.2, 3.8)))
		var gap := near[0] - near[1]
		if gap.length() < HEAD_ROOM and elbow != Vector3.ZERO:
			hand.goal += (gap.normalized() + frame.chest.basis.x * 0.8 * hand.side).normalized() * (HEAD_ROOM - gap.length())
	if hand.driven:
		hand.speed = (hand.pos - hand.was).limit_length(1.2)
	else:
		hand.speed += (hand.goal - hand.pos) * 0.045 * hand.gain - hand.speed * 0.38 * sqrt(hand.gain)
		hand.pos = _off_pillars(hand.was + hand.speed + _speed, HAND_ROOM) if _pinned == Vector3.INF else hand.was + hand.speed + _speed
	if hand.side < 0.0 and _clasp > 0.0:
		hand.pos = hand.pos.lerp(haft, smoothstep(0.0, 1.0, _clasp))
	var top := frame.shoulder(hand)
	hand.pos = top + (hand.pos - top).limit_length(Frame.REACH + 1.35)
	var near := (hand.pos - top).length()
	if near < 3.6:
		hand.pos = top + (hand.pos - top).normalized() * 3.6
	hand.pos.y = maxf(hand.pos.y, FLOOR)
	if holds:
		var gap := _blade - hand.pos
		if _short:
			_blade = hand.pos + gap.limit_length(STUMP)
			_blade.y = maxf(_blade.y, BLADE_LOW)
			_blade_was = _blade
		elif gap.length() > Frame.LONG - 0.6:
			hand.pos = _blade - gap.normalized() * (Frame.LONG - 0.6)
		elif gap.length() < HAFT_NEAR:
			hand.pos = _blade - gap.normalized() * HAFT_NEAR
	var grasped := (_blade - frame.hands[1].pos).normalized()
	if hand.side < 0.0:
		hand.haft = hand.grain.slerp(grasped, _clasp * _clasp) if _clasp > 0.4 else _point if _shaft else Vector3.ZERO
	else:
		hand.haft = grasped if holds else Vector3.ZERO
	hand.was = hand.pos
	hand.open = lerpf(hand.open, hand.open_to, 0.2)


func _pose() -> void:
	if _spike:
		var driven := smoothstep(float(REACHING), float(THUD), fallen)
		_spike.transform = frame.chest * (Transform3D(Basis.IDENTITY, Vector3(0, -0.2, -1.0) * SPIKE_SLIDE * driven) * _spike_at)
	var life := 1.0 - smoothstep(KNEES, THUD, fallen)
	_gleam = life
	frame.limbs(_clock, life)
	if not _loose:
		frame.lay_axe(_blade, frame.hands[1].pos, _normal)
	if _shaft:
		var out := _point.cross(Vector3.UP).normalized()
		_shaft.transform = Transform3D(Basis(out, _point, out.cross(_point)), frame.hands[0].pos - _point * SHAFT_HELD)
	frame.hide_.tell("heat", _heat)
	frame.hide_.wound(frame._rig, {hoof_l = 1.0 - parts.hooves / PARTS.hooves, hoof_r = 1.0 - parts.hooves / PARTS.hooves})
	frame.hide_.tell("fury", _power * life)
	frame.hide_.tell("gleam", life)
	frame.hide_.tell("lit", SOFT_FLASH if _lit.has("body") or _lit.has("horns") or _lit.has("head") or _lit.has("plug") or _lit.has("hooves") else 0.0)
	frame.steel.tell("heat", _axe_heat)
	frame.steel.tell("lit", 1.0 if _lit.has("axe") else 0.0)
	var open := exposed()
	frame.gold.tell("glow", Build.ACT)
	for mesh: MeshInstance3D in frame.ring.get_children():
		mesh.material_override.set_shader_parameter("belly", Build.ACT if open else Frame.Hide.LOOKS.labrys.belly)
		mesh.material_override.set_shader_parameter("fury", 0.0)
	_halo.visible = open and myth == Myth.BOWS
	_halo.transform = Transform3D(Basis(Quaternion(Vector3.UP, (main._camera.position - weak_spot()).normalized())).scaled(Vector3.ONE * (1.9 + 0.2 * sin(_clock * 0.3))), weak_spot() + Vector3.DOWN * 0.4)
	for i in 2:
		frame.eyes[i].light_energy = (0.8 + 4.0 * _heat + 1.5 * _power) * life
		frame.puffs[i].emitting = life > 0.5 and (_clock % 150 < 26 or _heat > 0.5)


func _tick_kneel() -> void:
	kneel -= 1
	var down := kneel > RISE_FRAMES
	_speed = Vector3.ZERO
	_pace = 0.16 if down else 0.09
	if not down:
		frame.kneeling = lerpf(frame.kneeling, 0.0, 0.14)
		_stand_easy()
		_pace = 0.09
		for foot in frame.feet:
			foot.pos = foot.pos.lerp(frame.stance(foot), 0.13)
			foot.lift = 0.12 * Build.flat(foot.pos - frame.stance(foot)).length()
		return
	_low_pose(0.05 * sin(_clock * 0.08))
	frame.kneeling = lerpf(frame.kneeling, 1.0, 0.2)
	_plant_knees()


func _plant_knees() -> void:
	for foot in frame.feet:
		foot.step = foot.frames
		foot.lift = lerpf(foot.lift, 0.0, 0.3)
		foot.pos = foot.pos.lerp(frame.base() * Vector3(3.5 * foot.side, 0.8, -8.6), 0.2)
		foot.yaw = lerp_angle(foot.yaw, frame.yaw, 0.2)


func _low_pose(heave: float) -> void:
	_sink_to = 2.95 - heave
	_slide_to = Vector3.ZERO
	_tilt_to = Vector3(0.67, 0, 0)
	_lean_to = Vector3(0.04 + heave, 0, 0.04)
	_look_to = Vector3(-0.69 - heave, 0.08 * sin(_clock * 0.05), 0.06)
	_jaw_to = 0.35 + 2.0 * heave
	for hand in frame.hands:
		hand.goal = frame.base() * Vector3(7.0 * hand.side, FLOOR, 7.0 + 0.8 * hand.side)
		hand.gain = 1.8
		hand.open_to = 0.0
	_blade_to = frame.base() * Vector3(13.5, 1.4, 11.5)
	_blade_gain = 1.8
	_normal_to = Vector3.UP


func _tick_doomed() -> void:
	var gap := Build.flat(_grave - frame.at)
	_stand_easy()
	frame.yaw = lerp_angle(frame.yaw, _grave_yaw, 0.05)
	if gap.length() > 1.0:
		_speed = _speed.lerp(gap.limit_length(8.0) / 8.0 * 0.5, 0.1)
		_lean_to = Vector3(0.45, 0.2 * sin(_clock * 0.2), 0.12 * sin(_clock * 0.16))
		_look_to = Vector3(0.1, 0.3 * sin(_clock * 0.13), 0.1)
		_jaw_to = 0.5
		return
	_speed *= 0.6
	frame.kneeling = lerpf(frame.kneeling, 1.0, 0.1)
	_plant_knees()
	match myth:
		Myth.BOWS:
			_low_pose(0.05 * sin(_clock * 0.06))
		Myth.LISTENS:
			_listen()
		_:
			_reared += 1
			_rear_up(_reared)


func _tick_fall() -> void:
	fallen += 1
	frame.at = frame.at.lerp(_grave, 0.1)
	frame.yaw = lerp_angle(frame.yaw, _grave_yaw, 0.1)
	_speed = Vector3.ZERO
	_plant_knees()
	frame.kneeling = lerpf(frame.kneeling, 1.0, 0.2)
	_blade_gain = 0.5
	for hand in frame.hands:
		hand.gain = 1.2
	if fallen < DROP_AXE:
		_rear_up(_reared + fallen)
	elif fallen < KNEES:
		_sway_on_knees(fallen)
	elif fallen < REACHING:
		_reach_out(fallen)
	else:
		_go_down(fallen)
	if fallen == DROP_AXE and not _shed:
		_drop_axe(frame.base().basis * Vector3(0.15, 0, -0.6))
	if fallen == 4 or fallen == KNEES:
		main.sfx.play("groan")


func _listen() -> void:
	_drop_axe(Vector3.ZERO)
	_low_pose(0.0)
	_pace = 0.05
	_sink_to = 2.5
	_tilt_to = Vector3(0.42, 0, 0)
	_lean_to = Vector3(-0.06, 0, 0.02)
	_look_to = Vector3(-0.52, 0.0, 0.13)
	_jaw_to = 0.04
	_heat = 0.0
	frame.ears = frame.ears.lerp(Vector2(0.5, 0.5), 0.2)


func _rear_up(t: int) -> void:
	var u := smoothstep(0.0, 26.0, t)
	_pace = 0.13
	_sink_to = 2.6
	_tilt_to = Vector3(-0.42 * u, 0, 0)
	_lean_to = Vector3(-0.72 * u, 0.3 * u + 0.05 * sin(t * 0.35), 0.06)
	_look_to = Vector3(-0.35 * u, -0.95 * u + 0.1 * sin(t * 0.3), 0.25)
	_jaw_to = 0.75
	if _spike:
		_clutch()
		return
	frame.hands[0].goal = frame.base() * Vector3(-10.4, 12.5, 1.0)
	frame.hands[0].open_to = 1.0
	frame.hands[1].goal = frame.base() * Vector3(9.8, 14.5, -2.5)
	frame.hands[1].gain = 2.2
	frame.hands[1].open_to = 1.0


func _clutch() -> void:
	var near := frame.hands[0]
	near.goal = frame.chest * (HEART + Vector3(-1.9, -1.9, 1.2))
	near.gain = 1.6
	near.open_to = 0.35
	var free := frame.hands[1]
	free.goal = frame.base() * Vector3(9.6, 3.4, 1.0)
	free.open_to = 0.8


func _sway_on_knees(t: int) -> void:
	var u := (t - DROP_AXE) / float(KNEES - DROP_AXE)
	_pace = 0.07
	_sink_to = 3.0
	_tilt_to = Vector3(0.1, 0, 0.06 * sin(u * 5.0))
	_lean_to = Vector3(0.25, 0.15 * cos(u * 4.0), 0.14 * sin(u * 5.0))
	_look_to = Vector3(-0.1, 0.2 * sin(u * 4.0), 0.25 * sin(u * 5.0))
	_jaw_to = 0.3
	_clutch()


func _reach_out(t: int) -> void:
	var u := smoothstep(0.0, 1.0, (t - KNEES) / float(REACHING - KNEES - 14))
	_pace = 0.07
	_sink_to = 3.0
	_tilt_to = Vector3(0.15, 0, 0)
	_lean_to = Vector3(0.3, 0.45 * u, -0.05)
	_look_to = Vector3(-0.5, -0.35 * u, 0.1)
	_jaw_to = 0.25 + 0.2 * u
	frame.hands[0].goal = frame.base() * Vector3(-3.4, lerpf(3.0, 8.4, u) + 0.12 * sin(t * 0.5) * u, lerpf(3.0, 13.0, u))
	frame.hands[0].open_to = 1.0
	frame.hands[1].goal = frame.base() * Vector3(9.0, 1.6, 3.0)
	frame.hands[1].open_to = 0.8


func _go_down(t: int) -> void:
	var u := clampf((t - REACHING) / float(THUD - REACHING), 0.0, 1.0)
	var drop := pow(u, 2.3)
	var after := (t - THUD) / 24.0
	var bounce := 0.07 * sin(clampf(after, 0.0, 1.0) * PI) if t > THUD else 0.0
	_pace = 1.0
	if t == REACHING:
		_grave_pose = [frame.sink, frame.tilt, frame.lean, frame.look]
	_sink_to = lerpf(_grave_pose[0], 4.45, drop) - bounce * 5.0
	_tilt_to = (_grave_pose[1] as Vector3).lerp(Vector3(0.78, 0, 0.0), drop) - Vector3(bounce, 0, 0)
	_lean_to = (_grave_pose[2] as Vector3).lerp(Vector3(0.064, 0, 0), drop) - Vector3(bounce, 0, 0)
	_look_to = (_grave_pose[3] as Vector3).lerp(Vector3(-0.944, 0.913, 0.291), drop) + Vector3(0.6 * bounce, 0, 0)
	_jaw_to = 0.3
	var left := frame.base() * Vector3(-7.0, FLOOR, 13.5)
	var right := frame.base() * Vector3(11.0, FLOOR, 7.0)
	var late := smoothstep(0.55, 1.0, u)
	frame.hands[0].goal = (frame.base() * Vector3(-3.4, 8.4, 13.0)).lerp(left, late)
	frame.hands[1].goal = (frame.base() * Vector3(7.6, 1.6, 2.6)).lerp(right, late)
	for hand in frame.hands:
		hand.gain = 2.4
		hand.open_to = 0.6
	if t == THUD:
		var chest := Build.flat(frame.chest * Vector3(0, 11.5, 2.0))
		main.landing(chest, 6.5, "")
		main.sfx.play("fallen")


var _grave_pose := []
