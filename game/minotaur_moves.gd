extends "res://minotaur_body.gd"

const STRIKE := 9
const LOCK := 18
const CLEAVE_RADIUS := 5.8
const CHOP_REACH := 15.0
const LEAD_IN := 4
const WRENCH := 6
const TUG := 24
const LOOSEN := 8
const UNDER_ARM := Vector3(0.0, 7.4, 1.0)
const CLEAVE_NEAR := 9.5
const CLEAVE_FAR := 17.0
const CRACK_LONG := 15.0
const CRACK_HALF := 2.1
const CRACK_TIME := 18
const WHIRL_RADIUS := 13.5
const SPIN := 26
const RAMP := 12.0
const TREAD := 9
const TREAD_STEP := 7
const AXE_OUT := 1.47
const HAND_OUT := 0.61
const LOADED := -1.5
const CHARGE_HALF := 4.7
const CHARGE_TOP := 1.1
const SET_OFF := 18.0
const SKID_ROOM := 6.0
const SKID_SLOW := 0.89
const CHARGE_LOCK := 13
const CHARGE_LEAST := 16.0
const GATE_FAR := 26.0
const GATE_PAST := 18.0
const GATE_GRIP := 2.5
const GATE_REEL := 58
const BLIND_TELL := 10
const PLOUGH := Vector3(0.3, -0.46, -0.44)
const TOUCHES := 0.3
const RUN_LEAST := 6.0
const HORNS_AHEAD := 9.0
const FRONT := 6.5
const SIGHT := 5.0
const PILLAR_GRIP := 1.2
const GORE_RADIUS := 5.8
const GORE_AHEAD := 9.0
const GORE_DRIVE := 7
const TOSS := 16
const THROW_HALF := 3.2
const THROW_FAR := 26.0
const THROW_OUT := 26
const THROW_BACK := 28
const THROW_WHIP := 10
const SLING_ASIDE := 0.3
const THROW_SPEED := 2.3
const CATCH := 8
const SPIN_RATE := 0.62
const STOMP_RADIUS := 6.2
const STOMP_LIFT := 2.9
const STOMP_LEAN := 9
const STOMP_DROP := 7
const DEBRIS := 3.8
const HURL_RADIUS := 5.2
const Hazards = preload("res://hazards.gd")
const PITCH := {flight = 8, arch = 1.0, glint = 19, size = 0.8, full = 1.2, lock = 24, hard = true}
const FOLLOW := 28
const RELEASED := Vector3(-7.0, 14.0, 4.5)
const FLIGHT_SPEED := 2.6
const LET_GO := 8.8
const ARM_SLOT := Vector3(-0.55, 0.755, 0.357)
const REAR := 11
const DIG := 18
const RIP := 28
const DIG_RADIUS := 3.0
const WHIP := 10
const LOAD := 3
const HIPS_FIRST := 5
const ELBOW_LEADS := Vector3(-0.5, -0.4, 0.8)
const THROW_STRIDE := 5.8
const THROW_LEAST := 11.0
const CATCH_HIMSELF := 14
const SWAT_RADIUS := 6.6
const SWAT_DRIVE := 7
const FIST_RADIUS := 5.3
const FIST_DRIVE := 7
const RUBBLE_RADIUS := 3.2
const SLABS := Vector2i(4, 5)
const SLAB_RADIUS := 3.4
const CHOPS := Vector2i(3, 4)
const RUNS := Vector2i(1, 2)

var _aim := Vector3.ZERO
var _dig := Vector3.ZERO
var _way := Vector3.FORWARD
var _marks: Array[Node3D] = []
var _runs := 0
var _begun := 0
var _spin_from := 0.0
var _spin_next := Vector3.ZERO
var _spin_rate := 0.0
var _rubble := 0
var _dazed := false
var _late := 0
var _slung := Transform3D.IDENTITY
var _flight := PITCH.duplicate()
var _caught := Transform3D.IDENTITY
var _fists := {}


func _has_room() -> bool:
	return frame.at.distance_to(_inside(main.player.position)) > RUN_LEAST


func _has_throw_room() -> bool:
	return Build.flat(main.player.position - frame.at).length() > THROW_LEAST


func _has_room_behind() -> bool:
	return main.player.position.z > ROOM.position.y + RUN_LEAST


func _in_front() -> bool:
	return frame.at.z > main.player.position.z - 3.0


func _ahead(frames: float) -> Vector3:
	return main.clamp_to_street(main.player.position + main.player.velocity * frames, 1.0)


func _mark(spot: Vector3, radius: float, tell: int, kind := "warning") -> void:
	_marks.append(main.hazards.warn_circle(spot, radius, tell, kind))


func _follow(i: int, spot: Vector3) -> void:
	if not _marks.is_empty() and i < _marks.size() and is_instance_valid(_marks[i]):
		_marks[i].position = Vector3(spot.x, _marks[i].position.y, spot.z)


func _warm(t: int, tell: int, spot: Vector3, size := 9.0) -> void:
	if t == tell - GLINT_FRAMES:
		main.glint(spot, size)


func _in_reach(spot: Vector3, near: float, far: float) -> Vector3:
	var gap := Build.flat(spot - frame.at)
	var way := gap.normalized() if gap.length() > 0.5 else frame.way()
	return main.clamp_to_street(frame.at + way * clampf(gap.length(), near, far), 0.5)


func _swing_arc(from: Vector3, to: Vector3, pivot: Vector3, u: float, over := Vector3.ZERO) -> Vector3:
	var a := from - pivot
	var b := to - pivot
	var axis := a.cross(b).normalized()
	var turn := a.angle_to(b)
	if over != Vector3.ZERO and axis.dot(over) < 0.0:
		axis = -axis
		turn = TAU - turn
	return pivot + a.normalized().rotated(axis, turn * u) * lerpf(a.length(), b.length(), u)


func _roar(t: int) -> bool:
	_turn_to(main.player.position)
	_speed *= 0.8
	_pace = 0.13
	if t < 26:
		var u := smoothstep(0.0, 26.0, t)
		_sink_to = 1.6 * u
		_lean_to = Vector3(0.5 * u, 0, 0)
		_look_to = Vector3(0.1, 0, 0)
		_blade_to = frame.base() * Vector3(11.0, 2.0, 8.0)
	elif t < 58:
		_sink_to = -0.5
		_lean_to = Vector3(-0.32, 0.06 * sin(t * 0.7), 0)
		_look_to = Vector3(-0.24, 0.14 * sin(t * 0.55), 0.05 * sin(t * 0.9))
		_jaw_to = 0.62
		_heat = 1.0
		_blade_to = frame.base() * Vector3(15.0, 13.0, 2.0)
		_normal_to = frame.base().basis * Vector3(0.2, 0.3, 1.0)
		frame.hands[1].goal = frame.base() * Vector3(9.6, 11.5, 2.4)
		frame.hands[0].goal = frame.base() * Vector3(-11.0, 11.0, 4.0)
		frame.hands[0].open_to = 0.8
	if t == 30:
		_enraged = _fury
		main.roar(ankle())
		if _fury:
			main.surge(ankle())
			main.arena.reshape()
	return t >= 72


func _clear_sight(watched: bool) -> void:
	for thing: Dictionary in main.arena.columns + main.arena.walls + main.arena.cars:
		thing.node.visible = not watched or not main.near_line(thing.pos, Build.flat(main._camera.position), Build.flat(ankle()), SIGHT)


func _cleave(t: int) -> bool:
	t -= _begun
	var tell := (34 if _fury else 40) if _runs == 0 else 27 if _fury else 31
	var last := _runs >= (CHOPS.y if _fury else CHOPS.x) - 1
	var rest := (34 if _fury else 46) if last else 14
	var strike := tell - STRIKE
	var base := frame.base()
	if t == 0:
		_aim = _in_reach(_ahead(8.0), CLEAVE_NEAR, CLEAVE_FAR)
		_marks.clear()
		_mark(_aim, CLEAVE_RADIUS, tell)
		_blade_from = base.affine_inverse() * _blade
		main.sfx.play("groan")
	if t < tell - LOCK:
		var hero := _ahead(8.0)
		var gap := Build.flat(hero - frame.at)
		_turn_to(hero, 0.06)
		_walk_to(_inside(hero - gap.normalized() * 13.5), 0.2 if gap.length() > CLEAVE_FAR - 2.0 else 0.0)
		_aim = _in_reach(hero, CLEAVE_NEAR, CLEAVE_FAR)
		_follow(0, _aim)
	else:
		_turn_to(_aim, 0.05)
		_speed = _speed.lerp(frame.way() * clampf(Build.flat(_aim - frame.at).length() - CHOP_REACH, -1.2, 3.6) * 0.12 if t < tell else Vector3.ZERO, 0.3)
	if t < strike:
		_raise_axe(t, strike, base)
		_warm(t, tell, _blade)
	elif t <= tell:
		_chop(t - strike, base)
		if t == tell:
			_split(_aim)
	elif t < tell + rest:
		_hang_on_axe(t - tell, rest if last else 1 << 20, base)
	if t < tell + rest:
		return false
	_runs += 1
	_begun = _t + 1
	return last


func _raise_axe(t: int, strike: int, base: Transform3D) -> void:
	var stuck := _runs > 0 and t < WRENCH
	var u := 1.0 - pow(1.0 - clampf((t - (WRENCH if _runs > 0 else 0)) / (strike * 0.75), 0.0, 1.0), 2.0)
	var led := t >= strike - LEAD_IN
	if t == 2:
		_plant(frame.feet[0], base * Vector3(-4.6, 0, -3.6), 12, 1.3, 60, -0.35)
	if t == strike - 8:
		_plant(frame.feet[1], base * Vector3(5.4, 0, 4.2), 13, 3.0, 70, 0.45)
	_both = u > 0.95
	_pace = 0.24 if led else 0.13
	_damp = LOOSE if led else CALM
	_sink_to = 0.9 * u
	_slide_to = Vector3(0.2, 0, 1.4) if led else Vector3(-0.8 * u, 0, -1.6 * u)
	_tilt_to = Vector3(0.1, -0.1, 0) if led else Vector3(-0.12, 0.18, 0) * u
	_lean_to = Vector3(0.05 - 0.46 * u, 0.3 * u, -0.06 * u)
	_look_to = Vector3(0.4 * u, -0.38 * u, 0)
	_jaw_to = 0.35 * u
	_heat = maxf(_heat, 0.8 * u)
	_axe_heat = u
	_normal_to = base.basis.x
	frame.hands[1].gain = 2.2
	if stuck:
		_sink_to = 2.4
		_lean_to = Vector3(0.45, 0.1, 0)
		_choke = 2.0
		frame.hands[0].goal = base * Vector3(-7.4, 4.0, 6.0)
		_blade_to = _blade_was
		_blade_gain = 4.0
		_slip_along(7.0, 0.4)
		return
	frame.hands[1].driven = false
	frame.hands[0].goal = base * Vector3(-8.0, 6.0, 5.0).lerp(Vector3(-7.0, 18.0, 5.0), minf(u * 1.8, 1.0))
	frame.hands[0].gain = 2.0
	_elbow_out(frame.hands[1])
	_blade_gain = 2.0
	_blade_to = base * _blade_from.bezier_interpolate(Vector3(13.5, 8.0, 7.0), Vector3(10.0, 20.0, -1.0), Vector3(3.0, 17.2, -8.2), u) + _tremble(0.15 * u)
	frame.hands[1].goal = base * Vector3(7.6, 5.4, 4.0).bezier_interpolate(Vector3(9.0, 10.0, 6.5), Vector3(6.0, 18.0, 5.0), Vector3(0.5, 18.6, -1.2), u)


func _chop(k: int, base: Transform3D) -> void:
	var hand := frame.hands[1]
	if k == 0:
		_blade_from = _blade - hand.pos
		hand.from = hand.pos
		main.sfx.play("swing_heavy")
	var run := float(k + 1) / (STRIKE + 1)
	var u := pow(run, 2.6)
	_both = true
	_choke = lerpf(CHOKE, 2.0, u)
	_pace = 0.28
	_damp = LOOSE
	_sink_to = 1.7
	_slide_to = Vector3(0.3, 0, 2.0)
	_tilt_to = Vector3(0.16, -0.14, 0)
	_lean_to = Vector3(0.45, -0.2, 0)
	_look_to = Vector3(-0.45, 0.12, 0)
	_jaw_to = 0.6
	_axe_heat = 1.0
	_normal_to = base.basis.x
	_blade_driven = true
	hand.driven = true
	var low := _aim + Vector3.UP * BLADE_LOW
	var grip := _on_haft(low, 7.0)
	hand.pos = _swing_arc(hand.from, grip, frame.chest * Vector3(0, 12.0, 0.9), pow(run, 1.7), base.basis.x)
	_blade = hand.pos + _swing_arc(_blade_from, low - grip, Vector3.ZERO, u, base.basis.x)
	frame.feet[0].heel = 0.5 * u


func _slip_along(gap: float, pull: float) -> void:
	var hand := frame.hands[1]
	hand.driven = true
	hand.pos = hand.pos.lerp(_on_haft(_blade, gap), pull)


func _on_haft(blade: Vector3, gap: float) -> Vector3:
	return blade + (frame.hips * UNDER_ARM - blade).normalized() * gap


func _hang_on_axe(k: int, rest: int, base: Transform3D) -> void:
	var tug := rest - TUG
	var way := Build.flat(_aim - frame.at).normalized()
	_both = k < 5 or k >= tug
	_normal_to = base.basis.x
	_blade_to = _aim + Vector3.UP * BLADE_LOW
	_blade_gain = 4.0
	frame.hands[0].goal = base * Vector3(-6.8, FLOOR + 0.2, 6.6)
	frame.hands[0].gain = 2.4
	if k < tug:
		var fold := smoothstep(0.0, 9.0, k) * (1.0 - 0.3 * smoothstep(12.0, 26.0, k))
		_pace = 0.2 if k < 12 else 0.1
		_damp = LOOSE
		_choke = 2.0
		_sink_to = 1.7 + 0.5 * fold
		_slide_to = Vector3(0.4, 0, 1.8 + 0.6 * fold)
		_tilt_to = Vector3(0.16 + 0.04 * fold, -0.14, 0)
		_lean_to = Vector3(0.45 + 0.13 * fold + 0.03 * sin(k * 0.2), -0.2, 0.04)
		_look_to = Vector3(-0.5 - 0.1 * fold, 0.1 * sin(k * 0.1), 0.06)
		_slip_along(7.0 - 1.4 * fold, 0.5)
		frame.feet[0].heel = 0.75 * fold
		return
	var pull := pow(maxf(sin((k - tug) * PI / (TUG - LOOSEN) * 1.5), 0.0), 2.0)
	if k < rest - LOOSEN:
		_pace = 0.2
		_damp = LOOSE
		_choke = 2.0
		_sink_to = 1.9 - 0.3 * pull
		_slide_to = Vector3(0, 0, 0.8 - 2.0 * pull)
		_tilt_to = Vector3(0.1 - 0.12 * pull, 0, 0)
		_lean_to = Vector3(0.45 - 0.45 * pull, 0.1 * pull, 0)
		_look_to = Vector3(-0.45, 0.1, 0.1 * sin(k * 1.7) * pull)
		_jaw_to = 0.5 * pull
		_blade_to += (Vector3.UP * 0.8 - way * 0.7) * pull + _tremble(0.12 * pull)
		_slip_along(7.0, 0.4)
		if pull > 0.6 and k % 3 == 0:
			main.strain(_aim, 0.4 * pull)
		return
	if k == rest - LOOSEN:
		_push -= way * 0.22
		_plant(frame.feet[1], base * Vector3(4.2, 0, -2.6), 11, 1.6, 6, 0.2)
		main.hazards.impact(_aim, 0.5, Vector3.UP - way)
		main.sfx.play("scrape")
	_both = false
	_pace = 0.16
	_damp = LOOSE
	_sink_to = 0.6
	_lean_to = Vector3(-0.22, 0.25, 0)
	_look_to = Vector3(-0.1, -0.2, 0)
	_blade_gain = 1.6
	_blade_to = base * Vector3(8.5, 8.0, 9.0)
	frame.hands[1].goal = base * Vector3(7.0, 8.0, 4.0)


func _split(at: Vector3) -> void:
	main.crash(at, CLEAVE_RADIUS, "Axe cleave", 0.95, false)
	main.sfx.play("land")
	main.sfx.play("scrape")
	main.arena.smash(at, 2.5)
	main.arena.burst(at, 1.6)
	main.arena.breach(at, CLEAVE_RADIUS * 0.6)
	var way := Build.flat(at - frame.at).normalized()
	main.hazards.impact(at, 1.2, way + Vector3.UP)
	main.hazards.scar("split", at + way * 1.5, way, 6.0, Build.GASH)
	for turn: float in [-0.32, 0.32] if _fury else [0.0]:
		var to: Vector3 = main.clamp_to_street(at + way.rotated(Vector3.UP, turn) * CRACK_LONG, 0.5)
		var over := (to - at).normalized() * CRACK_HALF
		main.hazards.warn_rake(at - over, to + over, CRACK_HALF, 26, "warning", CRACK_TIME + 6)
		_later(26, func() -> void: _open_crack(at, to))
	_rubble = mini(_rubble + 1, 3)
	if _runs == (CHOPS.y if _fury else CHOPS.x) - 1:
		_splinter(at)


func _open_crack(from: Vector3, to: Vector3) -> void:
	main.hazards.rend(from, to, CRACK_HALF, CRACK_TIME, "Split floor")
	for i in range(1, 5):
		var spot := from.lerp(to, i / 4.0)
		_later(CRACK_TIME * i / 4, func() -> void: main.hazards.fire(spot, 1.9, 150 if _fury else 120))


func _later(wait: int, deed: Callable) -> void:
	main.hazards.delay(wait, deed)


func _whirl(t: int) -> bool:
	var tell := 38 if _fury else 47
	var turns := 3 if _fury else 2
	var rest := 32 if _fury else 42
	var end := tell + SPIN * turns
	if t == 0:
		_mark(frame.at, WHIRL_RADIUS, tell)
		main.sfx.play("groan")
	if t < tell:
		_load_whirl(t, tell)
	elif t < end:
		_spin_around(t - tell, turns)
	else:
		_stumble(t - end, rest)
	return t >= end + rest


func _load_whirl(t: int, tell: int) -> void:
	var base := frame.base()
	_speed *= 0.7
	if t < tell - LOCK:
		_turn_to(main.player.position, 0.03)
	var u := 1.0 - pow(1.0 - minf(t / (tell * 0.75), 1.0), 2.0)
	if t == 3:
		_plant(frame.feet[0], base * Vector3(-4.6, 0, -2.0), 13, 1.4, 60, -0.4)
	if t == tell - 14:
		_plant(frame.feet[1], base * Vector3(4.8, 0, 1.6), 11, 1.8, 20, 0.3)
	_both = u > 0.6
	_choke = -CHOKE
	_pace = 0.13
	_sink_to = 1.7 * u
	_slide_to = Vector3(-1.0 * u, 0, -0.7 * u)
	_tilt_to = Vector3(0.05, -0.3 * u, 0)
	_lean_to = Vector3(0.3 * u, -0.62 * u, 0.06 * u)
	_look_to = Vector3(-0.3, 0.75 * u, 0)
	_heat = maxf(_heat, 0.7 * u)
	_axe_heat = u
	_normal_to = Vector3.UP
	_blade_gain = 1.8
	_blade_to = base * Vector3(9.0, 4.0, 8.0).bezier_interpolate(Vector3(4.0, 5.0, 14.0), Vector3(-10.0, 6.5, 9.0), _around(0.0, LOADED, 9.4, 9.4), u) + _tremble(0.14 * u)
	frame.hands[1].goal = base * Vector3(7.0, 6.0, 4.5).lerp(Vector3(-2.5, 4.4, 6.6), u)
	frame.hands[1].gain = 2.0
	if not _both:
		frame.hands[0].goal = base * Vector3(-7.5, 8.0, 3.0)
	_warm(t, tell, _blade)
	_spin_from = frame.yaw


static func _around(yaw: float, turn: float, far: float, high: float) -> Vector3:
	return Vector3(sin(yaw + turn) * far, high, cos(yaw + turn) * far)


func _spun(k: float, turns: int) -> float:
	var top := TAU * turns / (SPIN * turns - RAMP * 0.5)
	return top * (k * k / (2.0 * RAMP) if k < RAMP else k - RAMP * 0.5)


func _spin_around(k: int, turns: int) -> void:
	if k % SPIN == 0:
		_aim = _spin_next if k > 0 else frame.at
		_mark(_aim, WHIRL_RADIUS, SPIN)
		_marks[-1].get_meta("paint").set_shader_parameter("veil", 0.3)
		main.sfx.play("swing_heavy")
		if k < SPIN * (turns - 1):
			_spin_next = _inside(_aim + Build.flat(main.player.position - _aim).limit_length(12.0 if _fury else 8.0))
			_mark(_spin_next, WHIRL_RADIUS, SPIN)
	_speed = _speed.lerp(Build.flat(_aim - frame.at) * 0.09, 0.25)
	frame.yaw = _spin_from + _spun(k + 1, turns)
	_spin_rate = _spun(k + 1, turns) - _spun(k, turns)
	for i in 2:
		if (k + i * 5) % TREAD == 0 and k > 2:
			_tread(frame.feet[i], frame.yaw + _spin_rate * 8.0, TREAD_STEP)
	var pull := _spin_rate / 0.27
	var free := smoothstep(0.0, RAMP, k + 1.0)
	_pace = 0.22
	_damp = LOOSE
	_sink_to = 0.7
	_slide_to = Vector3(-0.8, 0, 0) * pull
	_tilt_to = Vector3(0.06, 0, 0.16 * pull)
	_lean_to = Vector3(0.26, 0.3, 0.16 * pull)
	_look_to = Vector3(-0.3, 0.5, 0)
	_jaw_to = 0.5
	_axe_heat = 1.0
	_normal_to = Vector3.UP
	_blade_driven = true
	_blade = frame.at + _around(frame.yaw, lerpf(LOADED, AXE_OUT, free), lerpf(9.4, WHIRL_RADIUS - 3.2, free), lerpf(9.4, 2.6, smoothstep(0.0, 6.0, k + 1.0)))
	var hand := frame.hands[1]
	hand.driven = true
	hand.pos = hand.pos.lerp(frame.at + _around(frame.yaw, lerpf(-0.36, HAND_OUT, free), lerpf(7.0, 6.1, free), lerpf(4.4, 6.2, free)), 0.4 + 0.6 * free)
	frame.hands[0].goal = frame.base() * Vector3(-9.6, 8.6, 1.6)
	frame.hands[0].gain = 5.0
	frame.hands[0].open_to = 0.8
	_sweep_hit("Axe whirl")
	main.hazards.grind("axe", Build.flat(_blade), 1.0, Build.DANGER)
	if k % 4 == 0:
		main.jolt(0.16)
		main.arena.smash(_blade, 2.2)


func _tread(foot: Foot, yaw: float, frames: int) -> void:
	var spot := Vector3(3.5, 0, 0.8) if foot.side > 0.0 else Vector3(-2.6, 0, 0.6)
	_plant(foot, frame.at + _speed * 7.0 + Basis(Vector3.UP, yaw) * spot, frames, 1.2, TREAD, 0.5)
	foot.wide = 2.4 if foot.side > 0.0 else 1.6


func _stumble(k: int, rest: int) -> void:
	var hand := frame.hands[1]
	if k == 0:
		frame.yaw = wrapf(frame.yaw, -PI, PI)
		_splinter(Build.flat(_blade))
		main.sfx.play("scrape")
	_spin_rate *= 0.86
	frame.yaw = wrapf(frame.yaw + _spin_rate, -PI, PI)
	_speed *= 0.86
	_axe_heat = 1.0 - k / float(rest)
	_normal_to = Vector3.UP
	if k in [1, 6]:
		_tread(frame.feet[1 if k == 1 else 0], frame.yaw + _spin_rate * 6.0, 8)
	if k < 16:
		_push += _around(frame.yaw, AXE_OUT, 0.03, 0.0)
		_pace = 0.2
		_damp = LOOSE
		_sink_to = 2.1
		_slide_to = Vector3(0.8, 0, 0.6)
		_tilt_to = Vector3(0.16, 0.1, -0.12)
		_lean_to = Vector3(0.42, 0.42, -0.14)
		_look_to = Vector3(-0.35, 0.2, -0.1)
		_blade_driven = true
		_blade = frame.at + _around(frame.yaw, AXE_OUT, WHIRL_RADIUS - 3.2, lerpf(2.6, BLADE_LOW, minf(k / 5.0, 1.0)))
		hand.driven = true
		hand.pos = hand.pos.lerp(frame.at + _around(frame.yaw, HAND_OUT, 6.1, 5.2), 0.6)
		frame.hands[0].goal = frame.base() * Vector3(-9.0, 9.0, 3.5)
		frame.hands[0].gain = 2.0
		main.hazards.grind("axe", Build.flat(_blade), 1.0, Build.DANGER)
		if k == 5:
			main.crash(Build.flat(_blade), 3.0, "", 0.6, false)
		return
	hand.driven = false
	_pace = 0.09
	if k > rest * 0.55:
		_turn_to(main.player.position, 0.06)
	_sink_to = 1.4 + 0.2 * sin(k * 0.3)
	_lean_to = Vector3(0.42 + 0.06 * sin(k * 0.3), 0.15, 0.05)
	_look_to = Vector3(-0.3, 0.12 * sin(k * 0.17), 0.12 * sin(k * 0.13))
	_jaw_to = 0.4
	_blade_to = frame.base() * Vector3(9.0, BLADE_LOW + 0.2, 7.5)
	hand.goal = frame.base() * Vector3(7.4, 4.6, 2.5)


func _sweep_hit(title: String) -> void:
	var gap := Build.flat(main.player.position - frame.at)
	var arm := Build.flat(_blade - frame.at)
	var past := Build.flat(_blade_was - frame.at)
	var off := arm.signed_angle_to(gap, Vector3.UP)
	main.trace(["pill", frame.at + arm.normalized() * 3.0, frame.at + arm.normalized() * WHIRL_RADIUS, 0.3])
	var swept := absf(past.signed_angle_to(arm, Vector3.UP)) + 0.2
	if gap.length() < WHIRL_RADIUS and gap.length() > 3.0 and off < 0.2 and off > -swept:
		main.hit_point(main.player.position, 1.0, title)


func _charge(t: int) -> bool:
	if t == 0:
		_late = BLIND_TELL if _in_front() else 0
		_begun = 0
		_dazed = false
		main.sfx.play("groan")
	var tell := (44 if _fury else 50) + _late if _runs == 0 else 36 if _fury else 41
	t -= _begun
	if t == 0:
		_lay_charge(false)
		_marks = [main.hazards.warn_rake(frame.at, _aim, CHARGE_HALF, tell, "warning", 58)]
	if t < tell:
		if t < tell - CHARGE_LOCK:
			_turn_to(main.player.position, 0.08)
			_lay_charge(true)
		_ready_to_run(t, tell)
		return false
	var k := t - tell
	if k == 0:
		main.sfx.play("cry")
		main.hazards.spray("dust_ring", frame.at, 1.6)
	var left := (_aim - frame.at).dot(_way)
	if _dazed:
		return _skid(k)
	_speed = _way * lerpf(0.1, CHARGE_TOP, pow(minf(k / SET_OFF, 1.0), 1.4))
	_run_pose(k)
	var horns: Vector3 = frame.at + _way * HORNS_AHEAD
	main.hit_box_turned(frame.at + _way * FRONT, _way, Vector2(CHARGE_HALF - 0.3, 3.4), "Charge")
	main.arena.smash(horns, 3.4)
	main.arena.smash(frame.at + _way * 4.0, 3.4)
	if main.arena.burst(horns, 2.2):
		take("body", 60.0, 30.0, false)
	main.street.crush(horns, 3.0)
	if k % 6 == 5:
		main.hazards.fire(main.clamp_to_street(frame.at - _way * 3.0), 2.0, 150)
	if k % 4 == 0:
		main.hazards.spray("drag_dust", frame.at, 1.4)
		main.jolt(0.3)
	for pillar: Dictionary in main.arena.columns:
		var gap := Build.flat(pillar.pos - horns)
		if pillar.node.position.y > -1.0 and gap.dot(_way) < pillar.size + PILLAR_GRIP and gap.dot(_way) > -3.0 and gap.slide(_way).length() < CHARGE_HALF + 0.5:
			_catch(pillar)
			return false
	if main.arena.breach(horns, GATE_GRIP):
		_start_reel(GATE_REEL)
		return false
	if left < 1.0 + SKID_ROOM * _speed.length() and not _reaches_gate(GATE_FAR) or k > 80:
		_dazed = true
		_begun = _t - tell
		_fling_rubble()
		_splinter(frame.at + _way * 10.0)
		if _fury:
			_warned_ring(frame.at + _way * 8.0)
	return false


func _warned_ring(at: Vector3) -> void:
	main.hazards.warn_circle(at, 3.6, 18, "topple")
	main.hazards.ring(at, 18)


func _reaches_gate(most: float) -> bool:
	var far: float = main.arena.gate_ahead(frame.at, _way)
	return far < most and _free_run(_way) + HORNS_AHEAD > far - GATE_GRIP


func _lay_charge(moving: bool) -> void:
	var hero := _ahead(6.0)
	var gap := Build.flat(hero - frame.at)
	_way = gap.normalized() if gap.length() > 1.0 else frame.way()
	if moving:
		_way = frame.way()
	var far := maxf(gap.length() + (9.0 if _way.z < 0.3 else 5.0), CHARGE_LEAST)
	if _reaches_gate(gap.length() + GATE_PAST):
		far = INF
	_aim = frame.at + _way * maxf(minf(far, _free_run(_way)), 1.0)
	if moving and not _marks.is_empty() and is_instance_valid(_marks[0]):
		main.hazards.lay_rake(_marks[0], frame.at, _aim + _way * HORNS_AHEAD, CHARGE_HALF)


func _ready_to_run(t: int, tell: int) -> void:
	var u := smoothstep(0.0, 0.6, float(t) / tell)
	_speed *= 0.7
	_sink_to = 0.8 * u
	_slide_to = Vector3(0, 0, -1.4 * u)
	_tilt_to = Vector3(0.22 * u, 0, 0)
	_lean_to = Vector3(0.42 * u, 0.12 * sin(t * 0.4) * u, 0)
	_look_to = Vector3(-0.25, 0.1 * sin(t * 0.3), 0.08 * sin(t * 0.5))
	_heat = maxf(_heat, u)
	main.arena.beckon(frame.at, _aim + _way * HORNS_AHEAD, CHARGE_HALF)
	_trail_arms()
	var foot := frame.feet[1]
	var beat := (t % 22) / 22.0
	if t > 6 and t < tell - 8 and foot.step >= foot.frames:
		foot.lift = 0.9 * maxf(sin(beat * TAU), 0.0)
		foot.tilt = 0.7 * maxf(sin(beat * TAU), 0.0)
		foot.pos = frame.stance(foot) + frame.way() * 1.7 * cos(beat * TAU)
		if t % 22 == 14:
			main.hazards.scratch(foot.pos, frame.way(), 3.4, 1.6)
			main.hazards.spray("drag_dust", foot.pos, 0.8, Color.WHITE, -frame.way() + Vector3.UP)
			main.sfx.play("scrape")
	elif t >= tell - 8:
		foot.lift = 0.0
		foot.tilt = 0.0
	_warm(t, tell, frame.on_head(Frame.BROW), 11.0)


func _trail_arms() -> void:
	frame.hands[1].trails = true
	_blade_to = frame.base() * Vector3(12.0, 4.4, -4.0)
	_blade_gain = 2.0
	_normal_to = Vector3(0, 1, 0.2)
	frame.hands[1].goal = frame.base() * Vector3(9.4, 4.8, 2.8)
	frame.hands[0].goal = frame.base() * Vector3(-9.2, 4.6, 1.8)


func _run_pose(k: int) -> void:
	_pace = 0.22
	_damp = LOOSE
	var beat := sin(k * 0.62)
	var gone := minf(k / SET_OFF, 1.0)
	_sink_to = -0.2 * gone + 0.2 * beat
	_tilt_to = Vector3(0.24 + 0.05 * beat, 0, 0.05 * cos(k * 0.31))
	_lean_to = Vector3(0.55 - 0.05 * beat, 0.14 * sin(k * 0.31), 0)
	_plough(smoothstep(0.0, 0.6, gone))
	_heat = 1.0
	_trail_arms()


func _plough(u: float) -> void:
	var side := 1 if _runs % 2 == 0 else -1
	_look_to = Vector3(-0.25, 0, 0).lerp(PLOUGH * Vector3(1, side, side), u)
	_tilt_to.x -= clampf(_drive.z * INERTIA, 0.0, SWAY)
	var tip := frame.on_head(Frame.HORN_TIP * Vector3(side, 1, 1))
	if tip.y > TOUCHES:
		return
	main.hazards.grind("horn", tip, 0.9)
	if _clock % 9 == 0:
		main.sfx.play("scrape")


func _skid(k: int) -> bool:
	var quick := _speed.length()
	_speed *= SKID_SLOW
	var brakes := smoothstep(0.08, 0.5, quick)
	_pace = 0.2 if k < 20 else 0.12
	_damp = LOOSE
	_sink_to = 1.3 + 0.9 * brakes
	_slide_to = Vector3(0, 0, -1.5 * brakes)
	_tilt_to = Vector3(-0.2 * brakes, 0, 0)
	_lean_to = Vector3(0.36 - 0.3 * brakes, 0.1 * sin(k * 0.2), 0)
	_look_to = Vector3(-0.25, 0.35 * sin(k * 0.16) * (1.0 - brakes), 0.15 * sin(k * 0.21))
	_jaw_to = 0.4
	frame.hands[0].goal = frame.base() * Vector3(-10.0, 7.5, 3.5)
	_blade_to = frame.base() * Vector3(12.0, 5.0, 4.0)
	if k == 1:
		main.sfx.play("scrape")
		main.sfx.play("rock")
	if quick > 0.12:
		_dig_in(quick)
	if quick > 0.4:
		main.hit_box_turned(frame.at + _way * FRONT, _way, Vector2(CHARGE_HALF - 0.3, 3.4), "Charge")
		main.arena.smash(frame.at + _way * FRONT, 3.4)
	var again: bool = (_runs < (RUNS.y if _fury else RUNS.x) or _runs < 4 and _in_front()) and parts.horns > 0.0 and _has_room()
	if quick < 0.3:
		_turn_to(main.player.position, 0.06)
	if again and k >= 26:
		_runs += 1
		_dazed = false
		_begun = _t + 1
		return false
	return k >= (34 if _fury else 44)


func _dig_in(quick: float) -> void:
	for foot in frame.feet:
		foot.step = foot.frames
		foot.hold = 4
		foot.pos = _inside(foot.pos + _speed).lerp(frame.base() * Vector3(4.0 * foot.side, 0, 2.6 + 1.2 * foot.side), 0.22)
		foot.yaw = lerp_angle(foot.yaw, frame.yaw, 0.3)
		foot.lift = lerpf(foot.lift, 0.0, 0.4)
		foot.tilt = lerpf(foot.tilt, -0.16, 0.3)
		main.hazards.grind("hoof %d" % int(foot.side), foot.pos, 1.3)
	if _clock % 3 == 0:
		main.jolt(0.12 + 0.12 * quick, _way * 0.2)


func _fling_rubble() -> void:
	for i in _rubble:
		var spot: Vector3 = main.clamp_to_street(main.player.position + Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4)) * float(i > 0), 1.0)
		var from := frame.at + _way * 8.0 + Vector3(i * 2.0 - 2.0, 1.4, 0)
		main.hazards.boulder(spot, 34, self, null, RUBBLE_RADIUS, func() -> Vector3: return from)
	_rubble = 0


func _catch(pillar: Dictionary) -> void:
	main.hazards.clear(LIVE)
	_marks.clear()
	main.rebuffed(pillar.pos + Vector3.UP * 4.0 - _way * pillar.size, -_way)
	main.sfx.play("cry")
	_speed = Vector3.ZERO
	var hold := LAST_STUCK if _dire else STUCK_OPEN
	_open = hold
	_pinned = pillar.pos - _way * (pillar.size + 0.2) + Vector3.UP * 5.6
	_attack = _stuck.bind(pillar, hold)
	_last = "charge"
	_t = -1


func _stuck(t: int, pillar: Dictionary, hold: int) -> bool:
	var free := hold - 14
	_speed = Vector3.ZERO
	if t < free:
		var pull := pow(maxf(sin(t * 0.12), 0.0), 3.0) * float(t > 24)
		frame.yaw = lerp_angle(frame.yaw, atan2(_way.x, _way.z), 0.2)
		_sink_to = frame.sink
		_tilt_to = Vector3(0.25 - 0.12 * pull, 0, 0.05 * sin(t * 0.2))
		_lean_to = Vector3(0.7 - 0.1 * pull, 0.14 * sin(t * 0.17), 0.05 * sin(t * 0.23))
		_look_to = Vector3(0.0, 0.06 * sin(t * 0.33), 0.07 * sin(t * 0.21))
		_jaw_to = 0.2 + 0.3 * pull
		var brace: Vector3 = pillar.pos + _way.cross(Vector3.UP) * -(pillar.size + 0.4)
		frame.hands[0].goal = brace * Vector3(1, 0, 1) + Vector3.UP * 5.2 - _way * 1.0
		frame.hands[0].open_to = 0.8
		frame.hands[0].gain = 1.6
		_blade_to = frame.base() * Vector3(13.0, BLADE_LOW + 0.3, 1.0)
		frame.hands[1].goal = frame.base() * Vector3(8.4, 4.4, 1.0)
		if t > 24 and t % 26 == 8:
			main.jolt(0.25)
			main.hazards.rocks(pillar.pos + Vector3.UP * 5.0 - _way * 2.0, 3, 0.2, 0.7)
			main.hazards.spray("step_dust", pillar.pos + Vector3.UP * 5.0, 2.0)
			main.sfx.play("rock")
		return false
	_pinned = Vector3.INF
	if t == free:
		main.jolt(0.6)
		main.sfx.play("cry")
		if pillar in main.arena.columns:
			main.arena._topple(pillar, _way.rotated(Vector3.UP, 0.7 * signf(sin(_clock))), "Falling pillar")
	_pace = 0.2
	_sink_to = 0.4
	_lean_to = Vector3(-0.25, 0, 0)
	_look_to = Vector3(-0.6, 0, 0)
	_speed = -_way * 0.12
	return t >= free + 34


func _gore(t: int) -> bool:
	var tell := 28 if _fury else 34
	var rest := 12 if _dire else 22 if _fury else 30
	var base := frame.base()
	if t == 0:
		_aim = _in_reach(_ahead(4.0), 7.5, GORE_AHEAD)
		_mark(_aim, GORE_RADIUS, tell)
		_plant(frame.feet[1], base * Vector3(4.2, 0, -3.0), 12, 1.2, 50, 0.3)
	if t < tell - 13:
		_aim = _in_reach(_ahead(4.0), 7.5, GORE_AHEAD)
		_follow(0, _aim)
		_turn_to(_aim, 0.07)
	_speed *= 0.8
	_trail_arms()
	if t < tell - GORE_DRIVE:
		var u := 1.0 - pow(1.0 - minf(t / (tell * 0.65), 1.0), 2.0)
		_pace = 0.14
		_sink_to = 1.3 * u
		_slide_to = Vector3(0.5 * u, 0, -2.0 * u)
		_tilt_to = Vector3(0.12 * u, 0.12 * u, 0)
		_lean_to = Vector3(0.44 * u, 0.24 * u, 0.1 * u)
		_look_to = Vector3(0.14 * u, -0.3 * u, 0.25 * u)
		_heat = maxf(_heat, u)
		_warm(t, tell, frame.on_head(Frame.BROW))
		if t == tell - GORE_DRIVE - 5:
			_plant(frame.feet[0], base * Vector3(-3.8, 0, 4.4), 10, 1.8, 40, -0.1)
	elif t <= tell:
		if t == tell - GORE_DRIVE:
			main.sfx.play("swing_heavy")
		var run := float(t - tell + GORE_DRIVE + 1) / (GORE_DRIVE + 1)
		_push += frame.way() * 0.17 * run
		_pace = 0.3
		_damp = LOOSE
		_sink_to = -0.3
		_slide_to = Vector3(0, 0, 1.6)
		_tilt_to = Vector3(0.24, 0, 0)
		_lean_to = Vector3(0.6, 0, 0)
		_plough(1.0)
		frame.feet[1].heel = 0.7 * run
		if t == tell:
			main.crash(_aim, GORE_RADIUS, "Horns", 0.8, false)
			main.hazards.impact(_aim, 1.2, Vector3.UP * 2.0 + frame.way())
			main.hazards.scar("claw", _aim, frame.way(), 4.0)
			main.arena.smash(_aim, 3.0)
			main.arena.burst(_aim, 2.0)
			_splinter(_aim)
	elif t < tell + TOSS:
		var up := smoothstep(0.0, 5.0, t - tell)
		_pace = 0.3
		_damp = 0.42
		_sink_to = lerpf(-0.3, -0.7, up)
		_slide_to = Vector3(0, 0, 1.2)
		_tilt_to = Vector3(-0.24 * up, 0, 0)
		_lean_to = Vector3(lerpf(0.62, -0.34, up), 0.12, -0.12)
		_look_to = Vector3(-0.72 * up, 0, -0.28 * up)
		_jaw_to = 0.6
		frame.hands[0].goal = base * Vector3(-11.0, 7.0, 0.5)
		_blade_to = base * Vector3(13.0, 7.0, -2.0)
		if t == tell + 3:
			main.hazards.rocks(_aim, 9, 0.5, 1.3)
			main.hazards.spray("drag_dust", _aim, 1.8, Color.WHITE, Vector3.UP * 1.5 + frame.way())
	else:
		var after := t - tell - TOSS
		_pace = 0.16
		_damp = LOOSE
		_sink_to = 1.7
		_lean_to = Vector3(0.46, 0.05 * sin(t * 0.2), 0)
		_look_to = Vector3(-0.3, 0.15 * sin(t * 0.15), 0.1)
		if after == 4:
			_bob += 0.4
			main.hazards.impact(frame.at, 0.5)
			main.sfx.play("step")
	return t >= tell + TOSS + rest


func _throw(t: int) -> bool:
	var tell := 37 if _fury else 45
	var round_ := THROW_OUT + THROW_BACK
	var turn := tell + round_ + 6
	var i := mini(t / turn, 1)
	var beat := t - i * turn
	if beat == 0:
		_way = _sling_way()
		_aim = frame.at + _way * THROW_FAR
		_marks = [main.hazards.warn_rake(frame.at + _way * 6.0, _aim + _way * THROW_HALF, THROW_HALF, tell, "warning", round_)]
		main.sfx.play("groan")
	_speed *= 0.75
	if beat < tell - LOCK:
		_turn_to(_ahead(8.0), 0.1)
		_way = _sling_way()
		_aim = frame.at + _way * clampf(Build.flat(main.player.position - frame.at).length() + 8.0, 18.0, THROW_FAR)
		main.hazards.lay_rake(_marks[0], frame.at + _way * 6.0, _aim + _way * THROW_HALF, THROW_HALF)
	if beat < tell - THROW_WHIP:
		_draw_back(beat, tell - THROW_WHIP)
		_warm(beat, tell, _blade)
		return false
	if beat < tell:
		_sling(beat - tell + THROW_WHIP)
		_warm(beat, tell, _blade)
		return false
	var k := beat - tell
	if k == 0:
		_loose = true
		_blade_from = _blade
		_caught = frame.axe.transform
		main.sfx.play("whistle")
		for near: float in [6.0, 8.0, 10.0]:
			if main.arena.shake(frame.at + _way * near, 1.0):
				_axe_caught()
				return false
	if k <= round_ and _loose and not _shed and _fly_axe(k, round_):
		return false
	_wait_for_axe(k, round_)
	return i == 1 and k >= round_ + (34 if _fury else 46)


func _sling_way() -> Vector3:
	return frame.way().rotated(Vector3.UP, clampf(frame.way().signed_angle_to(Build.flat(_ahead(8.0) - frame.at), Vector3.UP), -SLING_ASIDE, SLING_ASIDE))


func _draw_back(t: int, whip: int) -> void:
	var base := frame.base()
	var u := 1.0 - pow(1.0 - minf(t / (whip * 0.75), 1.0), 2.0)
	if t == 2:
		_plant(frame.feet[1], base * Vector3(4.8, 0, -3.4), 12, 1.4, 60, 0.6)
	if t == whip - 6:
		_plant(frame.feet[0], base * Vector3(-3.4, 0, 5.0), 11, 2.0, 40, 0.1)
	_pace = 0.13
	_sink_to = 1.4 * u
	_slide_to = Vector3(0.9 * u, 0, -1.6 * u)
	_tilt_to = Vector3(-0.04, 0.34 * u, -0.05 * u)
	_lean_to = Vector3(0.12 + 0.1 * u, 0.66 * u, -0.1 * u)
	_look_to = Vector3(-0.25, -0.85 * u, 0)
	_jaw_to = 0.3 * u
	_blade_gain = 1.8
	_blade_to = base * REST_BLADE.bezier_interpolate(Vector3(13.0, 5.0, 7.0), Vector3(16.0, 7.0, 0.0), Vector3(14.0, 8.0, -5.0), u) + _tremble(0.14 * u)
	frame.hands[1].goal = base * Vector3(7.6, 5.4, 3.2).lerp(Vector3(10.0, 8.6, 2.2), u)
	frame.hands[1].gain = 2.0
	frame.hands[0].goal = base * Vector3(-8.4, 5.2, 3.2).lerp(Vector3(-5.0, 8.4, 10.0), u)
	frame.hands[0].open_to = 0.8
	_normal_to = Vector3.UP
	_axe_heat = u
	_heat = maxf(_heat, 0.6 * u)


func _sling(k: int) -> void:
	var base := frame.base()
	var hand := frame.hands[1]
	if k == 0:
		hand.from = hand.pos
		_blade_from = _blade - hand.pos
		_spin_from = frame.yaw
		main.sfx.play("swing_heavy")
	var run := float(k + 1) / THROW_WHIP
	var u := pow(run, 2.2)
	frame.yaw = _spin_from - 0.42 * pow(run, 1.6)
	_speed = _way * 0.22
	_pace = 0.28
	_damp = LOOSE
	_sink_to = 1.7
	_slide_to = Vector3(-0.4, 0, 1.6)
	_tilt_to = Vector3(0.14, -0.2, 0)
	_lean_to = Vector3(0.34, -0.42, 0.08)
	_look_to = Vector3(-0.35, 0.5, 0)
	_jaw_to = 0.6
	frame.feet[1].heel = 0.6 * u
	frame.hands[0].goal = base * Vector3(-9.0, 7.0, 0.5)
	frame.hands[0].gain = 2.6
	_axe_heat = 1.0
	_normal_to = Vector3.UP
	_blade_driven = true
	hand.driven = true
	hand.pos = _swing_arc(hand.from, base * Vector3(6.0, 6.4, 6.4), frame.shoulder(hand), pow(run, 1.6), Vector3.DOWN)
	_blade = hand.pos + _swing_arc(_blade_from, base.basis * Vector3(2.6, -1.8, 4.6), Vector3.ZERO, u, Vector3.DOWN)


func _fly_axe(k: int, round_: int) -> bool:
	var hand := frame.hands[1]
	var spot: Vector3
	if k <= THROW_OUT:
		var u := float(k) / THROW_OUT
		var start := _blade_from - frame.at
		var ahead := start.dot(_way)
		var far := maxf(Build.flat(_aim - frame.at).length() - ahead, 6.0)
		var aside := Build.flat(start) - _way * ahead
		spot = frame.at + _way * (ahead + far * (1.0 - pow(1.0 - u, clampf(THROW_SPEED * THROW_OUT / far, 1.6, 4.5)))) + aside * pow(1.0 - minf(k / 10.0, 1.0), 2.0)
		spot.y = lerpf(_blade_from.y, 2.2, smoothstep(0.0, 1.0, minf(k / 5.0, 1.0)))
	else:
		var u := float(k - THROW_OUT) / THROW_BACK
		var home := _held_out(hand)
		spot = (_aim + Vector3.UP * 2.2).lerp(home, pow(u, 1.8))
		spot.y = lerpf(2.2, home.y, smoothstep(0.55, 1.0, u))
	_blade = spot
	_blade_was = _blade
	_blade_speed = Vector3.ZERO
	var spin := Basis(Vector3.DOWN, k * SPIN_RATE) * _caught.basis
	if k > round_ - CATCH:
		var rest := (_blade - hand.pos).normalized()
		var level := Vector3.UP.slide(rest).normalized()
		spin = Basis(spin.get_rotation_quaternion().slerp(Basis(rest.cross(level), rest, level).get_rotation_quaternion(), smoothstep(0.0, 1.0, float(k - round_ + CATCH) / CATCH)))
	frame.axe.transform = Transform3D(spin, _blade - spin.y * Frame.LONG)
	if _blade.y < 4.0:
		var edge := Build.flat(_blade)
		if (edge - frame.at).slide(_way).length() < THROW_HALF * 0.5:
			main.hit_point(edge, THROW_HALF + 0.2, "Thrown axe")
		main.arena.smash(_blade, 2.0)
		main.arena.breach(_blade, 1.0)
		main.hazards.grind("axe", edge, 0.8, Build.DANGER)
		if k % 4 == 0 and k <= THROW_OUT:
			main.hazards.fire(main.clamp_to_street(_blade), 1.6, 130)
	if k == THROW_OUT:
		main.crash(main.clamp_to_street(_blade), 2.0, "", 0.6, false)
		_splinter(main.clamp_to_street(_blade))
	if main.arena.shake(_blade, 1.0) and k < THROW_OUT:
		_axe_caught()
		return true
	return false


func _held_out(hand: Frame.Hand) -> Vector3:
	return hand.pos + (_way * 0.9 + _way.cross(Vector3.UP) * -0.42).normalized() * 6.4


func _wait_for_axe(k: int, round_: int) -> void:
	var base := frame.base()
	var hand := frame.hands[1]
	if k < 14:
		var u := k / 14.0
		if k == 3:
			_plant(frame.feet[1], base * Vector3(3.8, 0, 3.8), 11, 1.5, 12)
		_pace = 0.2
		_damp = LOOSE
		_sink_to = 2.1
		_slide_to = Vector3(-0.8, 0, 2.2)
		_tilt_to = Vector3(0.2, -0.24, 0)
		_lean_to = Vector3(0.5, -0.62, 0.12)
		_look_to = Vector3(-0.45, 0.7, 0)
		hand.goal = base * Vector3(6.0, 6.4, 8.0).lerp(Vector3(-4.5, 4.8, 8.6), smoothstep(0.0, 0.8, u))
		hand.gain = 5.0
		hand.open_to = 0.8
		frame.hands[0].goal = base * Vector3(-9.0, 6.0, -0.5)
		return
	if k < round_:
		_turn_to(frame.at + _way * 20.0, 0.05)
		var near := smoothstep(round_ - 20.0, round_ - 2.0, k)
		if k == round_ - 18:
			_plant(frame.feet[1], base * Vector3(4.6, 0, 2.6), 12, 1.2, 22, 0.2)
		_pace = 0.12
		_sink_to = 1.0 + 0.4 * near
		_slide_to = Vector3(0.3, 0, 0.9 * near)
		_lean_to = Vector3(0.16 + 0.14 * near, -0.3 * near, 0)
		_look_to = Vector3(-0.3, 0.25 * near, 0)
		hand.goal = base * Vector3(7.0, 7.4, 4.0).lerp(Vector3(6.6, 7.6, 8.4), near)
		hand.gain = 1.6
		hand.open_to = 0.9
		return
	if k == round_:
		_loose = _shed
		_blade_speed = (-_way * 1.2).limit_length(1.2)
		hand.speed = -_way * 0.9
		_push -= _way * 0.34
		_plant(frame.feet[1], base * Vector3(4.6, 0, -3.6), 9, 1.2, 26, 0.6)
		main.jolt(0.3, -_way)
		main.hazards.spray("sparks", hand.pos, 0.8)
		main.sfx.play("thud")
		main.sfx.play("scrape")
	var give := 1.0 - smoothstep(8.0, 30.0, k - round_)
	_pace = 0.22 if k < round_ + 8 else 0.1
	_damp = LOOSE
	_sink_to = 0.6 + 1.3 * give
	_slide_to = Vector3(0.6, 0, -1.7) * give
	_tilt_to = Vector3(-0.12, 0.3, 0) * give
	_lean_to = Vector3(0.12 - 0.2 * give, 0.62 * give, -0.08 * give)
	_look_to = Vector3(-0.2, -0.7 * give, 0)
	_normal_to = Vector3.UP
	_blade_gain = 1.2
	_blade_to = base * REST_BLADE.lerp(Vector3(13.0, 6.6, -4.0), give)
	hand.goal = base * REST_GRIP.lerp(Vector3(9.4, 7.4, 0.6), give)
	frame.hands[0].goal = base * Vector3(-7.6, 7.0, 6.0)


func _axe_caught() -> void:
	main.rebuffed(_blade, -_way)
	take("axe", 60.0, 30.0, false)
	_blade = frame.hands[1].pos + frame.way() * 4.0
	_blade_was = _blade
	_start_reel(REEL_FRAMES - 20)


func _stomp(t: int) -> bool:
	var tell := 32 if _fury else 38
	var goes := 3 if _fury else 2
	var turn := tell + 34
	var i := mini(t / turn, goes - 1)
	var beat := t - i * turn
	var foot := frame.feet[i % 2]
	var other := frame.feet[1 - i % 2]
	var side := foot.side
	var base := frame.base()
	if beat == 0:
		_aim = _in_reach(_ahead(4.0), 4.0, 7.0)
		_mark(_aim, STOMP_RADIUS, tell)
		_plant(other, base * Vector3(-3.0 * side, 0, 0.4), 9, 0.8, turn, -0.2 * side)
		foot.hold = 0
		main.sfx.play("groan")
	_speed *= 0.7
	if beat < STOMP_LEAN:
		_pace = 0.16
		_sink_to = 1.6
		_slide_to = Vector3(-1.5 * side, 0, 0.2)
		_tilt_to = Vector3(0.05, 0, 0.1 * side)
		_lean_to = Vector3(0.3, -0.2 * side, 0.12 * side)
		foot.step = foot.frames
		foot.hold = tell
		foot.from = foot.pos
	elif beat < tell - STOMP_DROP:
		_turn_to(_aim, 0.05)
		var u := 1.0 - pow(1.0 - minf((beat - STOMP_LEAN) / ((tell - STOMP_DROP - STOMP_LEAN) * 0.8), 1.0), 2.0)
		foot.pos = foot.from.lerp(base * Vector3(3.2 * side, 0, 1.6), u)
		foot.lift = STOMP_LIFT * u
		foot.tilt = 0.5 * u
		foot.yaw = lerp_angle(foot.yaw, frame.yaw, 0.2)
		_pace = 0.13
		_sink_to = -0.5 * u
		_slide_to = Vector3(-1.4 * side, 0, -0.9 * u)
		_tilt_to = Vector3(-0.16 * u, 0.12 * side * u, 0.12 * side)
		_lean_to = Vector3(-0.24 * u, -0.16 * side * u, 0.2 * side * u)
		_look_to = Vector3(0.1, 0, -0.16 * side)
		_heat = maxf(_heat, 0.7 * u)
		frame.hands[0].goal = base * Vector3(-10.0, 9.5, 3.0)
		_blade_to = base * Vector3(14.0, 9.0, 5.0)
		_warm(beat, tell, foot.pos + Vector3.UP * foot.lift)
	elif beat <= tell:
		var run := (beat - tell + STOMP_DROP + 1.0) / (STOMP_DROP + 1.0)
		var u := pow(run, 2.2)
		if beat == tell - STOMP_DROP:
			foot.from = foot.pos
			main.sfx.play("swing_heavy")
		foot.pos = foot.from.lerp(_aim, pow(run, 1.3))
		foot.lift = STOMP_LIFT * (1.0 - u)
		foot.tilt = 0.5 * (1.0 - u)
		_pace = 0.3
		_damp = LOOSE
		_sink_to = 1.5
		_slide_to = Vector3(0.9 * side, 0, 1.1)
		_tilt_to = Vector3(0.12, -0.12 * side, -0.06 * side)
		_lean_to = Vector3(0.36, 0.2 * side, -0.08 * side)
		_look_to = Vector3(-0.5, 0, 0)
		_jaw_to = 0.6
		frame.hands[0].goal = base * Vector3(-9.0, 4.0, 5.0)
		frame.hands[0].gain = 2.4
		_blade_to = base * Vector3(13.0, 3.6, 6.0)
		if beat == tell:
			foot.lift = 0.0
			_bob += 0.6
			main.crash(_aim, STOMP_RADIUS, "Stomp", 0.95, false)
			main.hazards.impact(_aim, 1.4)
			main.hazards.scar("crack", _aim, _way, STOMP_RADIUS * 0.8)
			main.hazards.ring(_aim)
			if i == goes - 1:
				main.hazards.ring(_aim, 40)
			main.arena.smash(_aim, 4.0)
			main.arena.burst(_aim, 2.0)
			_shake_ceiling(5 if _fury else 4)
	else:
		var after := beat - tell
		var ease_ := smoothstep(8.0, 30.0, after)
		foot.hold = 3
		_pace = 0.18 if after < 10 else 0.1
		_damp = LOOSE
		_sink_to = 1.4 - 0.1 * ease_
		_slide_to = Vector3(0.9 * side, 0, 1.1) * (1.0 - ease_)
		_tilt_to = Vector3(0.12 * (1.0 - ease_), 0, 0)
		_lean_to = Vector3(0.38 - 0.04 * ease_, 0.16 * side, 0)
		_look_to = Vector3(-0.45, 0.1 * sin(beat * 0.1), 0)
		other.heel = 0.6 * (1.0 - ease_)
	return i == goes - 1 and beat >= tell + (18 if _dire else 32 if _fury else 40)


func _splinter(from: Vector3) -> void:
	var turn := rng.randf_range(0.0, TAU)
	for i in SLABS.y if _fury else SLABS.x:
		var off := Vector3(cos(turn + i * 2.4), 0, sin(turn + i * 2.4)) * (0.0 if i % 2 == 0 else rng.randf_range(3.5, 6.5))
		main.hazards.shard(from + Vector3.UP, main.clamp_to_street(_ahead(8.0 + 9.0 * i) + off, 0.6), (33 if _fury else 38) + i * 8, SLAB_RADIUS, "Flying slab")


func _shake_ceiling(stones: int) -> void:
	for i in stones:
		var off := rng.randf_range(0.0, TAU)
		var spot: Vector3 = main.clamp_to_street(_ahead(18.0) + Vector3(cos(off), 0, sin(off)) * (0.0 if i == 0 else rng.randf_range(4.0, 9.0)), 1.0)
		main.hazards.falling_stone(spot, 46 + i * 7, DEBRIS, "Falling stone")


func _hurl(t: int) -> bool:
	var tell := 61 if _fury else 66
	var release: int = tell - int(_flight.flight) - 2
	var whip := release - WHIP
	var hand := frame.hands[0]
	var base := frame.base()
	var lead := frame.feet[1]
	if t < tell - int(PITCH.lock):
		_aim = main.clamp_to_street(_ahead(10.0), 1.9)
	if t < RIP:
		_pick_up(hand, t, tell)
	elif t <= whip:
		_wind_up(hand, t, whip)
	elif t <= release + FOLLOW:
		var after := t - release
		if t == whip + 1:
			main.sfx.play("swing_heavy")
			_footfall(lead, 1.3)
			main.hazards.crater(lead.pos, 2.4)
		var shoulder := frame.shoulder(hand)
		var plan := _plan_throw(shoulder, base.basis * ARM_SLOT)
		var u := clampf(float(t - whip) / WHIP, 0.0, 1.0)
		var next: Vector3
		if after <= 0:
			_slung = plan
			var goal := plan.origin + plan.basis.x * LET_GO
			next = Frame.Limb.fling(hand.pos, hand.speed, goal, Hazards.launch(goal + frame.grasp(hand).origin - hand.pos, _aim, _flight), 1 - after)
		else:
			_slung.origin = _slung.origin.lerp(shoulder, 0.02 * after)
			next = Frame.Limb.pitch(_slung, hand.from, base * Vector3(-3.5, lerpf(3.4, FLOOR + 0.2, smoothstep(3.0, CATCH_HIMSELF, after)), 9.5), LET_GO, Frame.Limb.follow(after, FOLLOW))
		_speed = frame.way() * 0.28 * u if after <= 0 else _speed * 0.92
		if after <= 0:
			_drive_throw()
		else:
			_carry_through(after)
		_blade_to = base * Vector3(12.0, 5.6, -3.0)
		_blade_gain = 1.6
		frame.feet[0].heel = 0.8 * u
		hand.face = Frame.Limb.palm(plan.basis.z, next - shoulder)
		hand.driven = true
		hand.speed = next - hand.pos
		hand.pos = next
		hand.limb.bend(base.basis * ELBOW_LEADS if after <= 0 else Vector3.UP - base.basis.x, 0.35)
		hand.open_to = 1.0 if after < 10 else 0.2
		if after == 1:
			hand.held = 0.0
			main.jolt(0.3, frame.way())
			main.hazards.spray("drag_dust", lead.pos, 2.2, Color.WHITE, frame.way() + Vector3.UP * 0.5)
		if after == 5:
			_plant(frame.feet[0], base * Vector3(-4.0, 0, 4.2), 12, 2.4, 24, -0.1)
		if after == CATCH_HIMSELF:
			_bob += 0.3
			main.hazards.impact(Build.flat(hand.pos), 0.8, frame.way() + Vector3.UP)
			main.jolt(0.3, Vector3.DOWN)
			main.sfx.play("land")
	else:
		_speed *= 0.82
		_pace = 0.14
		_damp = LOOSE
		_sink_to = 0.4
		_lean_to = Vector3(0.06, 0.1, 0)
		_look_to = Vector3(-0.2, -0.1, 0)
		hand.goal = base * Vector3(-7.0, 3.6, 6.0)
		hand.gain = 1.5
	if t == release + 2 + FOLLOW and _runs < (2 if _fury else 1) and _has_throw_room():
		_runs += 1
		_t = -1
	return t >= release + FOLLOW + (10 if _fury else 22)


func _carry_through(after: int) -> void:
	var fall := 1.0 - pow(1.0 - minf(float(after) / CATCH_HIMSELF, 1.0), 2.0)
	var push := smoothstep(CATCH_HIMSELF + 3.0, FOLLOW, after)
	_pace = lerpf(0.18, 0.13, fall)
	_damp = LOOSE
	_sink_to = 2.1 + 0.7 * fall - 0.9 * push
	_slide_to = Vector3(0.6, 0, 2.2 + 0.8 * fall - 1.2 * push)
	_tilt_to = Vector3(0.16 + 0.1 * fall - 0.1 * push, 0.4, 0)
	_lean_to = Vector3(0.62 + 0.1 * fall - 0.24 * push, 0.7, -0.2)
	_look_to = Vector3(-0.5 - 0.45 * fall, -0.5, 0)
	_jaw_to = 0.6 * fall


func _drive_throw() -> void:
	_pace = 0.21
	_damp = CALM
	_sink_to = 1.7
	_slide_to = Vector3(0.4, 0, 1.0)
	_tilt_to = Vector3(0.08, 0.05, 0)
	_lean_to = Vector3(0.36, 0.05, -0.24)
	_look_to = Vector3(-0.38, -0.05, 0)


func _plan_throw(shoulder: Vector3, arm: Vector3) -> Transform3D:
	var way := (_aim + Vector3.UP * (1.0 + PITCH.arch) - shoulder - arm * LET_GO).slide(arm).normalized()
	return Transform3D(Basis(arm, way, arm.cross(way)), shoulder)


func _pick_up(hand: Frame.Hand, t: int, tell: int) -> void:
	var base := frame.base()
	if t == 0:
		_flight = PITCH.duplicate()
		_dig = frame.at + frame.way().rotated(Vector3.UP, -0.55) * 11.0
		main.hazards.warn_circle(_dig, DIG_RADIUS, DIG)
		main.sfx.play("groan")
	hand.driven = t >= REAR
	hand.open_to = 1.0
	hand.face = base.basis * Vector3(0, -1.0, 0.35)
	_speed *= 0.7
	if t < REAR:
		_pace = 0.22
		_sink_to = -0.5
		_slide_to = Vector3(0, 0, -1.4)
		_lean_to = Vector3(-0.35, -0.6, -0.25)
		_look_to = Vector3(-0.1, 0.4, 0)
		hand.goal = frame.chest * Vector3(-9.0, 17.0, 0.0)
		hand.gain = 5.0
		hand.from = hand.pos
		_heat = maxf(_heat, 0.6 * float(t) / REAR)
		return
	if t == REAR:
		main.sfx.play("swing_heavy")
	if t <= DIG:
		_pace = lerpf(0.1, 0.42, float(t - REAR) / (DIG - REAR))
		_sink_to = 2.5
		_slide_to = Vector3(-1.0, 0, 1.6)
		_lean_to = Vector3(0.95, 0.35, 0.3)
		_look_to = Vector3(-0.5, -0.1, 0)
		var over := frame.chest * Vector3(-8.0, 14.5, 9.5)
		hand.pos = hand.from.bezier_interpolate(over, over, _dig + Vector3.UP * FLOOR, pow(float(t - REAR + 1) / (DIG - REAR + 1), 1.8))
	if t == DIG:
		main.gouge(_dig, DIG_RADIUS - 0.3, "Ground slam")
		main.hazards.boulder(_aim, tell - DIG, self, null, HURL_RADIUS, frame.grasp.bind(hand), func() -> Vector3: return _aim, _flight)
		hand.held = 1.0
	if t > DIG:
		var pull := pow(float(t - DIG) / (RIP - DIG), 2.0)
		_pace = 0.2
		_sink_to = 2.5 - 1.1 * pull
		_slide_to = Vector3(-0.8, 0, 1.6 - 3.0 * pull)
		_lean_to = Vector3(0.95 - 0.5 * pull, 0.35 - 0.5 * pull, 0.3 - 0.4 * pull)
		_look_to = Vector3(-0.5, 0.1, 0.12 * sin(t * 1.9) * pull)
		_jaw_to = 0.6 * pull
		_heat = maxf(_heat, 0.5 + 0.4 * pull)
		hand.pos = _dig + Vector3.UP * (FLOOR + 0.9 * pull) + _tremble(0.1 + 0.25 * pull)
		if (t - DIG) % 5 == 4:
			main.strain(_dig, pull)
	hand.from = hand.pos


func _wind_up(hand: Frame.Hand, t: int, whip: int) -> void:
	var base := frame.base()
	var lead := frame.feet[1]
	var loaded := whip - LOAD
	if t == RIP:
		_flight.flight = clampi(roundi((frame.base() * RELEASED).distance_to(_aim) / FLIGHT_SPEED), 5, 9)
		main.tear(_dig)
		lead.step = lead.frames
		lead.from = lead.pos
		_bob = -0.5
		_plant(frame.feet[0], base * Vector3(-4.2, 0, -3.4), 9, 1.4, 60, -0.5)
	_turn_to(main.player.position, 0.06)
	var u := clampf(float(t - RIP + 1) / (loaded - RIP), 0.0, 1.0)
	var stretch := maxf(float(t - loaded) / LOAD, 0.0)
	var s := float(t - RIP + 1) / (whip - RIP)
	var out := pow(smoothstep(0.2, 1.0, s), 1.3)
	lead.pos = lead.from.lerp(_inside(frame.at + base.basis * Vector3(3.2, 0, THROW_STRIDE)), out)
	lead.yaw = lerp_angle(lead.yaw, frame.yaw, 0.2)
	lead.lift = 4.2 * smoothstep(0.0, 0.45, s) * (1.0 - pow(out, 2.2))
	lead.tilt = -0.3 * out * (1.0 - out)
	_pace = 0.26
	_speed = _speed.lerp(frame.way() * lerpf(-0.16, 0.24, out), 0.4)
	_sink_to = lerpf(-0.5, 1.2, out)
	_slide_to = Vector3(-1.2, 0, -3.0 - stretch)
	_tilt_to = Vector3(-0.2, -0.45, 0)
	_lean_to = Vector3(-0.42, -0.8, -0.24)
	_look_to = Vector3(0.0, 0.85, 0)
	_jaw_to = 0.3
	_blade_to = base * Vector3(10.0, 7.0, 9.0)
	_blade_gain = 1.8
	_heat = maxf(_heat, 0.9)
	hand.driven = true
	hand.pos = Frame.Limb.heave(hand.from, base * Vector3(-14.0, 5.0, 4.0), frame.chest * Vector3(-12.6, 13.4, -0.8 - 1.2 * stretch), u) + _tremble(0.15 * stretch)
	hand.face = Frame.Limb.palm(frame.chest.basis.x, hand.pos - frame.shoulder(hand))
	hand.limb.bend(frame.chest.basis * Vector3(-0.3, -1.0, 0.3), 0.25)
	hand.speed = hand.pos - hand.was
	if t > whip - HIPS_FIRST:
		_drive_throw()


func _swat(t: int) -> bool:
	var tell := 28 if _fury else 34
	var hero := Build.flat(main.player.position - frame.at)
	if t == 0:
		_way = hero.normalized() if hero.length() > 0.5 else -frame.way()
		_aim = main.clamp_to_street(frame.at + _way * 4.5)
		_mark(_aim, SWAT_RADIUS, tell)
		_spin_from = signf((frame.base().basis.inverse() * _way).x + 0.001)
	if t < tell - 16:
		_way = hero.normalized() if hero.length() > 0.5 else _way
		_aim = main.clamp_to_street(frame.at + _way * minf(hero.length(), 6.0))
		_follow(0, _aim)
	var side := _spin_from
	var hand := frame.hands[0] if side < 0.0 or armed() else frame.hands[1]
	var base := frame.base()
	_speed *= 0.8
	if t < tell - SWAT_DRIVE:
		var u := 1.0 - pow(1.0 - minf(t / (tell * 0.65), 1.0), 2.0)
		_pace = 0.14
		_lean_to = Vector3(0.16 * u, -0.62 * side * u, 0.1 * side * u)
		_tilt_to = Vector3(0, -0.24 * side * u, 0)
		_look_to = Vector3(-0.1, 0.9 * side * u, 0)
		_slide_to = Vector3(-1.1 * side * u, 0, 0.3)
		_sink_to = 1.5 * u
		hand.goal = base * Vector3(-1.6 * side - 2.0 * hand.side * float(side * hand.side < 0.0), 9.4, 8.6) + _tremble(0.12 * u)
		hand.gain = 1.8
		_heat = maxf(_heat, 0.6 * u)
		_warm(t, tell, hand.pos, 7.0)
		if t == tell - SWAT_DRIVE - 3:
			_plant(frame.feet[1 if side > 0.0 else 0], frame.at + _way * 3.6 + base.basis.x * 1.6 * side, 8, 1.4, 30, 0.5 * side)
	elif t <= tell:
		if t == tell - SWAT_DRIVE:
			hand.from = hand.pos
			main.sfx.play("swing_heavy")
		var run := float(t - tell + SWAT_DRIVE + 1) / (SWAT_DRIVE + 1)
		_pace = 0.3
		_damp = LOOSE
		frame.yaw += 0.13 * side * run
		_lean_to = Vector3(0.44, 0.62 * side, -0.12 * side)
		_tilt_to = Vector3(0.12, 0.3 * side, 0)
		_look_to = Vector3(-0.3, 0.35 * side, 0)
		_slide_to = Vector3(1.2 * side, 0, 0.4)
		_sink_to = 2.1
		hand.driven = true
		var over := frame.shoulder(hand) + _way * 7.0 + Vector3.UP * 1.0
		hand.pos = hand.from.bezier_interpolate(over, over, _aim + Vector3.UP * FLOOR, pow(run, 2.2))
		if t == tell:
			main.crash(_aim, SWAT_RADIUS, "Backhand", 0.8, false)
			main.hazards.impact(_aim, 1.1, _way + Vector3.UP * 0.6)
			main.hazards.scar("claw", _aim, base.basis.x * side, 4.0)
			_splinter(_aim)
			main.arena.smash(_aim, 3.0)
	else:
		var gone := smoothstep(0.0, 12.0, t - tell)
		_pace = 0.16
		_damp = LOOSE
		_sink_to = 2.0
		_lean_to = Vector3(0.48, 0.5 * side, -0.1 * side)
		_tilt_to = Vector3(0.12, 0.2 * side, 0)
		_slide_to = Vector3(1.0 * side, 0, 0.3)
		hand.goal = _aim + Vector3.UP * FLOOR + base.basis.x * side * 2.4 * gone
		hand.gain = 2.0
		if t < tell + 7:
			main.hazards.grind("fist", hand.pos, 1.6)
	return t >= tell + (14 if _dire else 26 if _fury else 36)


func _smash(t: int) -> bool:
	var tell := 34 if _fury else 42
	var gap := 21 if _fury else 26
	var hits := 5 if _fury else 4
	_turn_to(main.player.position, 0.035)
	_walk_to(_inside(main.player.position - Build.flat(main.player.position - frame.at).normalized() * 9.0), 0.1)
	if t % gap == 0 and t / gap < hits:
		_mark(_in_reach(_ahead(6.0), 6.5, 11.5), FIST_RADIUS, tell)
	_sink_to = 1.3
	for i in range(hits - 1, -1, -1):
		_pound(t - gap * i, i, hits, tell)
	return t >= tell + gap * (hits - 1) + (38 if _fury else 50)


func _pound(beat: int, i: int, hits: int, tell: int) -> void:
	if beat < 0 or beat > tell + 16 or i >= _marks.size():
		return
	var hand := frame.hands[i % 2]
	var side := hand.side
	var base := frame.base()
	if beat < tell - LOCK:
		_follow(i, _in_reach(_ahead(6.0), 6.5, 11.5))
	if beat == tell - LOCK and is_instance_valid(_marks[i]):
		hand.from = Build.flat(_marks[i].position)
	if beat < tell - FIST_DRIVE:
		var u := 1.0 - pow(1.0 - minf(beat / (tell * 0.65), 1.0), 2.0)
		hand.goal = frame.chest * Vector3(8.4 * side, 17.2, 3.0) + _tremble(0.14 * u)
		hand.goal.y = maxf(hand.goal.y, 9.0)
		_cock(hand)
		_elbow_out(hand)
		hand.gain = 2.4
		_pace = 0.2
		_sink_to = 0.2
		_slide_to = Vector3(-0.7 * side, 0, -1.0)
		_tilt_to = Vector3(-0.1, 0.16 * side, 0)
		_lean_to = Vector3(-0.24, 0.42 * side, -0.14 * side)
		_look_to = Vector3(0.06, -0.4 * side, 0)
		_heat = maxf(_heat, 0.7 * u)
		_warm(beat, tell, hand.pos, 7.0)
		if beat == tell - FIST_DRIVE - 1:
			_fists[side] = [hand.from, hand.pos]
			hand.speed = Vector3.ZERO
			_plant(frame.feet[i % 2], base * Vector3(3.9 * side, 0, 3.0), 8, 1.4, 10)
	elif beat <= tell:
		if beat == tell - FIST_DRIVE:
			main.sfx.play("swing_heavy")
		_pace = 0.3
		_damp = LOOSE
		_sink_to = 1.9
		_slide_to = Vector3(0.7 * side, 0, 1.6)
		_tilt_to = Vector3(0.2, -0.14 * side, 0)
		_lean_to = Vector3(0.5, -0.34 * side, -0.14 * side)
		_look_to = Vector3(-0.8, 0.3 * side, 0)
		_jaw_to = 0.5
		hand.driven = true
		var low := _low_grip(side, _fists[side][0])
		var over := (frame.shoulder(hand) + low) * 0.5 + Vector3.UP * 7.0 + base.basis.x * side * 2.0
		hand.pos = (_fists[side][1] as Vector3).bezier_interpolate(over, over, low, pow(float(beat - tell + FIST_DRIVE + 1) / (FIST_DRIVE + 1), 2.2))
		_wield(hand, _fists[side][0], pow(float(beat - tell + FIST_DRIVE + 1) / (FIST_DRIVE + 1), 3.0))
		_elbow_out(hand, 0.6)
		if beat == tell:
			main.crash(_fists[side][0], FIST_RADIUS, "Fist" if _bare(side) else "Broken axe" if side > 0.0 else "Broken shaft", 0.85, false)
			main.hazards.impact(_fists[side][0], 1.1, frame.way() + Vector3.UP)
			main.arena.smash(_fists[side][0], 2.6)
			if i == hits - 1:
				main.hazards.ring(_fists[side][0])
			elif _fury and not _dire or i == 0:
				_splinter(_fists[side][0])
	else:
		hand.goal = _low_grip(side, _fists[side][0])
		hand.gain = 2.0
		if beat < tell + 10:
			hand.driven = true
			hand.pos = hand.pos.lerp(hand.goal, 0.5)
			_wield(hand, _fists[side][0], 1.0)
			_elbow_out(hand, 0.6)
		_damp = LOOSE
		if i == hits - 1 or beat < tell + 8:
			_pace = 0.16
			_sink_to = 1.8
			_slide_to = Vector3(0.7 * side, 0, 1.8)
			_tilt_to = Vector3(0.2, -0.14 * side, 0)
			_lean_to = Vector3(0.52, -0.34 * side, -0.14 * side)
			_look_to = Vector3(-0.75, 0.2 * side, 0)


func _low_grip(side: float, at: Vector3) -> Vector3:
	if _bare(side):
		return at + Vector3.UP * FLOOR
	return at + frame.base().basis * Vector3(0.36 * side, 0.64, -0.68) * (STUMP if side > 0.0 else SHAFT_TIP) + Vector3.UP * (BLADE_LOW if side > 0.0 else 0.0)


func _elbow_out(hand: Frame.Hand, gain := 0.25) -> void:
	hand.limb.bend(frame.chest.basis * Vector3(hand.side, -0.3, 0.2), gain)


func _cock(hand: Frame.Hand) -> void:
	if _bare(hand.side):
		return
	var way := frame.base().basis * Vector3(0.25 * hand.side, 0.6, -0.78)
	if hand.side > 0.0:
		_blade_to = hand.pos + way * STUMP
		_blade_gain = 1.6
		_normal_to = frame.base().basis.x
	else:
		_point_to = way


func _wield(hand: Frame.Hand, at: Vector3, share: float) -> void:
	if _bare(hand.side):
		return
	var back := (frame.base().basis * Vector3(0.36 * hand.side, 0.9, -0.3)).normalized()
	var low := (at + Vector3.UP * (BLADE_LOW if hand.side > 0.0 else 0.0) - _low_grip(hand.side, at)).normalized()
	var way := _swing_arc(back, low, Vector3.ZERO, share, frame.base().basis.x)
	if hand.side > 0.0:
		_blade_driven = true
		_blade = _blade.lerp(hand.pos + way * STUMP, lerpf(0.4, 1.0, share))
		_normal_to = frame.base().basis.x
	else:
		_point = _point.slerp(way, lerpf(0.4, 1.0, share)).normalized()
		_point_to = way


func _reel(t: int, frames: int) -> bool:
	_speed *= 0.85
	if t < 12:
		_push -= frame.way() * 0.06
	var fade := 1.0 - smoothstep(frames - 24.0, frames, t)
	_pace = 0.14
	_sink_to = 1.6 * fade
	_tilt_to = Vector3(0.1 * fade, 0, 0.05 * sin(t * 0.13))
	_lean_to = Vector3((0.72 if t > 10 else -0.35) * fade, 0.25 * sin(t * 0.09) * fade, 0.1 * sin(t * 0.13))
	_look_to = Vector3(-0.05 if t > 10 else -0.6, 0.3 * sin(t * 0.11), 0.2 * sin(t * 0.08))
	_jaw_to = 0.45
	frame.hands[0].goal = frame.base() * Vector3(-4.6, 4.4, 9.0)
	_blade_to = frame.base() * Vector3(12.0, BLADE_LOW + 0.2, 6.0)
	frame.hands[1].goal = frame.base() * Vector3(7.8, 4.0, 3.5)
	if t == 0:
		main.sfx.play("cry")
	return t >= frames
