extends "res://minotaur_body.gd"

const STRIKE := 7
const LOCK := 18
const CLEAVE_RADIUS := 5.8
const CLEAVE_NEAR := 9.5
const CLEAVE_FAR := 17.0
const CRACK_LONG := 15.0
const CRACK_HALF := 2.1
const CRACK_TIME := 18
const WHIRL_RADIUS := 13.5
const SPIN := 26
const CHARGE_HALF := 4.7
const CHARGE_TOP := 0.95
const CHARGE_LOCK := 13
const CHARGE_LEAST := 16.0
const BLIND_TELL := 10
const RUN_LEAST := 6.0
const RETREAT := 34
const HORNS_AHEAD := 9.0
const FRONT := 6.5
const PILLAR_GRIP := 1.2
const GORE_RADIUS := 5.8
const GORE_AHEAD := 9.0
const THROW_HALF := 3.2
const THROW_FAR := 26.0
const THROW_OUT := 26
const THROW_BACK := 28
const STOMP_RADIUS := 6.2
const STOMP_LIFT := 5.4
const DEBRIS := 3.8
const HURL_RADIUS := 5.2
const PITCH := {flight = 8, arch = 1.0, glint = 19, size = 0.8, full = 1.2, lock = 24, hard = true}
const FOLLOW := 22
const LET_GO := 8.8
const SLANT := 0.95
const REAR := 11
const DIG := 18
const RIP := 32
const DIG_RADIUS := 3.0
const WHIP := 9
const LOAD := 3
const THROW_STRIDE := 4.6
const THROW_LEAST := 11.0
const SWAT_RADIUS := 6.6
const FIST_RADIUS := 5.3
const RUBBLE_RADIUS := 3.2
const BAG := ["cleave", "charge", "whirl", "throw", "stomp", "hurl", "charge", "gore", "smash"]
const PAUSE := Vector2i(3, 1)
const SLABS := Vector2i(4, 5)
const SLAB_RADIUS := 3.4
const CHOPS := Vector2i(3, 4)
const RUNS := Vector2i(1, 2)

var _aim := Vector3.ZERO
var _dig := Vector3.ZERO
var _way := Vector3.FORWARD
var _marks: Array[Node3D] = []
var _bag: Array[String] = []
var _runs := 0
var _begun := 0
var _spin_from := 0.0
var _spin_next := Vector3.ZERO
var _rubble := 0
var _dazed := false
var _late := 0
var _fists := {}


func tick() -> void:
	if fallen >= FALL_FRAMES:
		return
	_clock += 1
	_tick_lit()
	_heat = move_toward(_heat, 0.0, 0.04)
	_axe_heat = move_toward(_axe_heat, 0.0, 0.04)
	if doomed():
		_tick_doomed()
	elif health <= 0.0:
		_tick_fall()
	elif kneel > 0:
		_tick_kneel()
	else:
		frame.kneeling = lerpf(frame.kneeling, 0.0, 0.15)
		stagger = maxf(stagger - 0.05, 0.0)
		_blade_driven = false
		for hand in frame.hands:
			hand.driven = false
		_stand_easy()
		_tick_attack()
	_settle()


func _tick_attack() -> void:
	if not _attack.is_valid():
		_stalk()
		_pause -= 1
		if _pause <= 0:
			_choose()
		return
	if _attack.call(_t):
		_stop()
		_pause = RETREAT if _in_front() and _has_room_behind() else PAUSE.y if _fury else PAUSE.x
	_t += 1


func _stalk() -> void:
	var hero: Vector3 = main.player.position
	_turn_to(hero)
	var from := Build.flat(frame.at - hero)
	from = Vector3(from.x * 0.7, 0, minf(from.z, -4.0)).normalized()
	var limp := 0.6 if parts.hooves <= 0.0 else 1.0
	_walk_to(_inside(hero + from * KEEP), WALK * limp * (3.0 if _in_front() else 1.35 if _fury else 1.0))


func _choose() -> void:
	_fury = furious()
	_t = 0
	_marks.clear()
	if _last == "" or _fury and not _enraged:
		_last = "roar"
		_attack = _roar
		return
	var options := _options()
	var gap: Vector3 = Build.flat(main.player.position - frame.at)
	var ahead := gap.normalized().dot(frame.way())
	var title := ""
	if gap.length() < 7.0 and ahead < 0.35 and _last != "swat":
		title = "swat"
	elif gap.length() < 9.0 and ahead > 0.6 and options.has("gore") and _last != "gore" and rng.randf() < 0.45:
		title = "gore"
	elif (_last == "roar" or _in_front()) and options.has("charge"):
		title = "charge"
	else:
		title = _draw(options)
	_bag.erase(title)
	_last = title
	_attack = options[title]
	_runs = 0
	_begun = 0


func _has_room() -> bool:
	return frame.at.distance_to(_inside(main.player.position)) > RUN_LEAST


func _has_throw_room() -> bool:
	return Build.flat(main.player.position - frame.at).length() > THROW_LEAST


func _has_room_behind() -> bool:
	return main.player.position.z > ROOM.position.y + RUN_LEAST


func _in_front() -> bool:
	return frame.at.z > main.player.position.z - 3.0


func _options() -> Dictionary:
	var options := {swat = _swat}
	if _has_throw_room():
		options.hurl = _hurl
	if parts.hooves > 0.0:
		options.stomp = _stomp
	if parts.horns > 0.0:
		options.gore = _gore
		if _has_room():
			options.charge = _charge
	if armed():
		options.merge({cleave = _cleave, whirl = _whirl, throw = _throw})
	else:
		options.smash = _smash
	return options


func _draw(options: Dictionary) -> String:
	var open := func(title: String) -> bool: return options.has(title) and title != _last
	if not _bag.any(open):
		_bag.assign(BAG)
	var ready: Array = _bag.filter(open)
	return ready[rng.randi() % ready.size()] if not ready.is_empty() else "swat"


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
	var peak := 78 if _greeting else 58
	_pace = 0.13
	if t < 26:
		var u := smoothstep(0.0, 26.0, t)
		_sink_to = 1.6 * u
		_lean_to = Vector3(0.5 * u, 0, 0)
		_look_to = Vector3(0.1, 0, 0)
		_blade_to = frame.base() * Vector3(11.0, 2.0, 8.0)
	elif t < peak:
		_sink_to = -0.5
		_lean_to = Vector3(-0.05 if _greeting else -0.32, 0.06 * sin(t * 0.7), 0)
		_look_to = Vector3(0.16 if _greeting else -0.24, 0.14 * sin(t * 0.55), 0.05 * sin(t * 0.9))
		_jaw_to = 0.62
		_heat = 1.0
		_blade_to = frame.base() * Vector3(15.0, 13.0, 2.0)
		_normal_to = frame.base().basis * Vector3(0.2, 0.3, 1.0)
		frame.hands[1].goal = frame.base() * Vector3(9.6, 11.5, 2.4)
		frame.hands[0].goal = frame.base() * Vector3(-11.0, 11.0, 4.0)
		frame.hands[0].open_to = 0.8
	if t == 30:
		_enraged = _fury
		if _greeting:
			main.scream(ankle())
		else:
			main.roar(ankle())
		if _fury:
			main.surge(ankle())
			main.arena.reshape()
	if _greeting and t > 30 and t < 72 and t % 6 == 0:
		main.hazards.wave(ankle(), 26.0, BLOOD)
		main.jolt(0.5)
	if _greeting and t >= peak + 22:
		_greeting = false
		main.curtain()
		return true
	return not _greeting and t >= peak + 14


func _cleave(t: int) -> bool:
	t -= _begun
	var tell := (34 if _fury else 40) if _runs == 0 else 27 if _fury else 31
	var chops := CHOPS.y if _fury else CHOPS.x
	var last := _runs >= chops - 1
	var rest := (22 if _fury else 30) if last else 8
	var strike := tell - STRIKE
	if t == 0:
		_aim = _in_reach(_ahead(8.0), CLEAVE_NEAR, CLEAVE_FAR)
		_marks.clear()
		_mark(_aim, CLEAVE_RADIUS, tell)
		main.sfx.play("groan")
	if t < tell - LOCK:
		var hero := _ahead(8.0)
		var gap := Build.flat(hero - frame.at)
		_turn_to(hero, 0.06)
		_walk_to(_inside(hero - gap.normalized() * 13.5), 0.2 if gap.length() > CLEAVE_FAR - 2.0 else 0.0)
		_aim = _in_reach(hero, CLEAVE_NEAR, CLEAVE_FAR)
		_follow(0, _aim)
	else:
		_speed *= 0.8
		_turn_to(_aim, 0.05)
	_both = t >= strike and t < tell + 9
	var side := frame.way().cross(Vector3.UP)
	_normal_to = (side + frame.way() * (0.9 if t < strike else 0.5)).normalized()
	if t < strike:
		var u := smoothstep(0.0, 0.75, float(t) / strike)
		_pace = 0.14
		_lean_to = Vector3(0.1 - 0.42 * u, -0.45 * u, 0.08 * u)
		_look_to = Vector3(-0.25, 0.25 * u, 0)
		_sink_to = 0.9 * u
		_slide_to = Vector3(0, 0, -1.4 * u)
		_blade_gain = 1.6
		_blade_to = frame.base() * Vector3(lerpf(9.0, 9.5, u), lerpf(4.0, 17.6, u), lerpf(8.0, -1.0, u)) + _tremble(0.15 * u)
		frame.hands[1].goal = frame.base() * Vector3(3.4, lerpf(6.0, 13.6, u), lerpf(4.5, 4.6, u))
		frame.hands[1].gain = 1.8
		frame.hands[0].goal = frame.base() * Vector3(-8.0, lerpf(6.0, 9.5, u), 8.0)
		frame.hands[0].open_to = 0.9
		_heat = maxf(_heat, 0.8 * u)
		_axe_heat = u
		_warm(t, tell, _blade)
	elif t <= tell:
		if t == strike:
			_blade_from = _blade
			main.sfx.play("swing_heavy")
		var u := pow(float(t - strike + 1) / (STRIKE + 1), 2.4)
		_pace = 0.42
		_lean_to = Vector3(0.78, 0.05, 0)
		_look_to = Vector3(-0.45, 0, 0)
		_sink_to = 2.6
		_slide_to = Vector3(0, 0, 2.0)
		_blade_driven = true
		_blade = _swing_arc(_blade_from, _aim + Vector3.UP * BLADE_LOW, frame.at + Vector3.UP * 9.0 + frame.way() * 3.0, u)
		frame.hands[1].goal = _blade + (frame.shoulder(frame.hands[1]).lerp(frame.shoulder(frame.hands[0]), 0.35) - _blade).normalized() * 8.0
		frame.hands[1].gain = 7.0
		if t == tell:
			_split(_aim)
	elif t < tell + rest:
		_speed *= 0.5
		_lean_to = Vector3(0.66 + 0.02 * sin(t * 0.2), 0.05, 0)
		_look_to = Vector3(-0.42, 0.1 * sin(t * 0.1), 0)
		_sink_to = 1.9
		_slide_to = Vector3(0, 0, 1.2)
		_blade_to = _aim + Vector3.UP * BLADE_LOW
		_blade_gain = 4.0
		frame.hands[1].goal = _blade_to + (frame.shoulder(frame.hands[1]).lerp(frame.shoulder(frame.hands[0]), 0.35) - _blade_to).normalized() * 8.0
		frame.hands[1].gain = 2.0
		frame.hands[0].goal = frame.base() * Vector3(-7.4, FLOOR, 7.6)
		if t > tell + 20 and t % 13 == 0 and t < tell + 44:
			_push -= frame.way() * 0.05
			main.hazards.spray("drag_sparks", _blade, 0.6)
	if t < tell + rest:
		return false
	_runs += 1
	_begun = _t + 1
	return last


func _split(at: Vector3) -> void:
	main.crash(at, CLEAVE_RADIUS, "Axe cleave", 0.95, false)
	main.sfx.play("land")
	main.sfx.play("scrape")
	main.arena.smash(at, 2.5)
	main.arena.burst(at, 1.6)
	var way := Build.flat(at - frame.at).normalized()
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
		_later(CRACK_TIME * i / 4, func() -> void: main.hazards.fire(spot, 1.9, 190 if _fury else 120))


func _later(wait: int, deed: Callable) -> void:
	main.hazards.delay(wait, deed)


func _whirl(t: int) -> bool:
	var tell := 38 if _fury else 47
	var turns := 3 if _fury else 2
	var rest := 24 if _fury else 32
	var end := tell + SPIN * turns
	var base := frame.base()
	if t == 0:
		_mark(frame.at, WHIRL_RADIUS, tell)
		main.sfx.play("groan")
	if t < tell:
		_speed *= 0.7
		if t < tell - LOCK:
			_turn_to(main.player.position, 0.03)
		var u := smoothstep(0.0, 0.8, float(t) / tell)
		_lean_to = Vector3(0.3 * u, -0.85 * u, -0.1 * u)
		_look_to = Vector3(-0.3, 0.75 * u, 0)
		_sink_to = 1.7 * u
		_blade_gain = 1.5
		_blade_to = base * Vector3(lerpf(9.0, 10.5, u), lerpf(4.0, 6.4, u), lerpf(8.0, -5.5, u)) + _tremble(0.14 * u)
		frame.hands[1].goal = base * Vector3(8.0, 6.2, 0.5)
		_normal_to = Vector3.UP
		_heat = maxf(_heat, 0.7 * u)
		_axe_heat = u
		_warm(t, tell, _blade)
		_spin_from = frame.yaw
		if t == tell - 1:
			_blade_from = _blade - frame.at
	elif t < end:
		var k := t - tell
		if k == 0:
			main.sfx.play("swing_heavy")
		if k % SPIN == 0:
			_aim = _spin_next if k > 0 else frame.at
			_mark(_aim, WHIRL_RADIUS, SPIN)
			_marks[-1].get_meta("paint").set_shader_parameter("veil", 0.3)
			main.sfx.play("swing_heavy")
			if k < SPIN * (turns - 1):
				_spin_next = _inside(_aim + Build.flat(main.player.position - _aim).limit_length(12.0 if _fury else 8.0))
				_mark(_spin_next, WHIRL_RADIUS, SPIN)
		_speed = _speed.lerp(Build.flat(_aim - frame.at) * 0.09, 0.25)
		var u := (k + 1.0) / SPIN
		frame.yaw = _spin_from + TAU * u
		for foot in frame.feet:
			foot.step = foot.frames
			foot.pos = frame.stance(foot)
			foot.yaw = frame.yaw
			foot.lift = 0.3
		_pace = 0.3
		_sink_to = 1.5
		_lean_to = Vector3(0.3, 0.35, 0.05)
		_look_to = Vector3(-0.3, 0.2, 0)
		var out := frame.way().rotated(Vector3.UP, 1.2)
		_blade_driven = true
		_blade = _blade_was.lerp(frame.at + out * (WHIRL_RADIUS - 3.2) + Vector3.UP * 2.6, 0.65)
		_normal_to = Vector3.UP
		frame.hands[1].goal = frame.at + out.rotated(Vector3.UP, 0.12) * 6.6 + Vector3.UP * 5.2
		frame.hands[1].gain = 6.0
		frame.hands[0].goal = frame.at - out * 7.0 + Vector3.UP * 7.0
		frame.hands[0].gain = 3.0
		_axe_heat = 1.0
		_sweep_hit("Axe whirl")
		if k % 3 == 0:
			main.hazards.spray("drag_sparks", Build.flat(_blade) + Vector3.UP * 0.3, 0.8)
			main.hazards.rocks(Build.flat(_blade), 1, 0.25, 0.8)
			main.jolt(0.2)
			main.arena.smash(_blade, 2.2)
	else:
		_speed *= 0.7
		if t == end:
			frame.yaw = wrapf(frame.yaw, -PI, PI)
			main.crash(Build.flat(_blade), 3.0, "", 0.6, false)
			_splinter(Build.flat(_blade))
		_sink_to = 1.4
		_lean_to = Vector3(0.45, 0.4, 0.12)
		_look_to = Vector3(-0.2, -0.3 + 0.1 * sin(t * 0.2), 0.12)
		_blade_to = frame.base() * Vector3(4.0, BLADE_LOW + 0.2, 12.0)
		frame.hands[1].goal = frame.base() * Vector3(6.0, 4.5, 6.0)
		_normal_to = Vector3.UP
	return t >= end + rest


func _sweep_hit(title: String) -> void:
	var gap := Build.flat(main.player.position - frame.at)
	var arm := Build.flat(_blade - frame.at)
	var past := Build.flat(_blade_was - frame.at)
	var off := arm.signed_angle_to(gap, Vector3.UP)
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
	_speed = _way * lerpf(0.3, CHARGE_TOP, smoothstep(0.0, 14.0, k))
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
	if left < 2.0 or k > 80:
		_dazed = true
		_begun = _t - tell
		_fling_rubble()
		_splinter(frame.at + _way * 6.0)
		if _fury:
			main.hazards.ring(frame.at + _way * 4.0)
	return false


func _lay_charge(moving: bool) -> void:
	var hero := _ahead(6.0)
	var gap := Build.flat(hero - frame.at)
	_way = gap.normalized() if gap.length() > 1.0 else frame.way()
	if moving:
		_way = frame.way()
	var far := maxf(gap.length() + (9.0 if _way.z < 0.3 else 5.0), CHARGE_LEAST)
	var end := frame.at + _way * far
	_aim = _inside(end)
	var room := far
	if _aim.distance_to(end) > 0.1:
		for axis: int in [0, 2]:
			var low: float = ROOM.position.x if axis == 0 else ROOM.position.y
			var high: float = ROOM.end.x if axis == 0 else ROOM.end.y
			if absf(_way[axis]) > 0.01:
				room = minf(room, ((high if _way[axis] > 0.0 else low) - frame.at[axis]) / _way[axis])
		_aim = frame.at + _way * maxf(room, 1.0)
	if moving and not _marks.is_empty() and is_instance_valid(_marks[0]):
		main.hazards.lay_rake(_marks[0], frame.at, _aim + _way * HORNS_AHEAD, CHARGE_HALF)


func _ready_to_run(t: int, tell: int) -> void:
	var u := smoothstep(0.0, 0.6, float(t) / tell)
	_speed *= 0.7
	_sink_to = 1.5 * u
	_slide_to = Vector3(0, 0, -1.4 * u)
	_tilt_to = Vector3(0.22 * u, 0, 0)
	_lean_to = Vector3(0.62 * u, 0.12 * sin(t * 0.4) * u, 0)
	_look_to = Vector3(0.02, 0.1 * sin(t * 0.3), 0.08 * sin(t * 0.5))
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
	_blade_to = frame.base() * Vector3(10.5, 4.4, -6.0)
	_blade_gain = 2.0
	_normal_to = Vector3(0, 1, 0.2)
	frame.hands[1].goal = frame.base() * Vector3(8.8, 5.0, 1.6)
	frame.hands[0].goal = frame.base() * Vector3(-9.2, 4.6, 1.8)


func _run_pose(k: int) -> void:
	_pace = 0.25
	var beat := sin(k * 0.62)
	_sink_to = 0.8 + 0.3 * beat
	_tilt_to = Vector3(0.3 + 0.04 * beat, 0, 0.05 * cos(k * 0.31))
	_lean_to = Vector3(0.72 - 0.05 * beat, 0.12 * sin(k * 0.31), 0)
	_look_to = Vector3(0.02, 0, 0)
	_heat = 1.0
	_trail_arms()


func _skid(k: int) -> bool:
	_speed *= 0.86
	_pace = 0.16
	_sink_to = 1.6
	_tilt_to = Vector3(-0.1, 0, 0)
	_lean_to = Vector3(0.25, 0.1 * sin(k * 0.2), 0)
	_look_to = Vector3(-0.25, 0.35 * sin(k * 0.16), 0.15 * sin(k * 0.21))
	if k < 12 and k % 3 == 0:
		main.hazards.spray("drag_dust", frame.at, 1.6)
	if k == 1:
		main.sfx.play("scrape")
	var again: bool = (_runs < (RUNS.y if _fury else RUNS.x) or _runs < 4 and _in_front()) and parts.horns > 0.0 and _has_room()
	if k > 14:
		_turn_to(main.player.position, 0.055)
	if again and k >= 24:
		_runs += 1
		_dazed = false
		_begun = _t + 1
		return false
	return k >= (32 if _fury else 42)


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
	_open = STUCK_OPEN
	_pinned = pillar.pos - _way * (pillar.size + 0.2) + Vector3.UP * 5.6
	_attack = _stuck.bind(pillar)
	_last = "charge"
	_t = -1


func _stuck(t: int, pillar: Dictionary) -> bool:
	var free := STUCK_OPEN - 14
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
		_blade_to = frame.base() * Vector3(11.0, BLADE_LOW + 0.3, 5.0)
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
	var rest := 16 if _fury else 24
	if t == 0:
		_aim = _in_reach(_ahead(4.0), 7.5, GORE_AHEAD)
		_mark(_aim, GORE_RADIUS, tell)
	if t < tell - 13:
		_aim = _in_reach(_ahead(4.0), 7.5, GORE_AHEAD)
		_follow(0, _aim)
		_turn_to(_aim, 0.07)
	_speed *= 0.8
	if t < tell - 6:
		var u := smoothstep(0.0, 0.8, float(t) / tell)
		_sink_to = 2.3 * u
		_slide_to = Vector3(0, 0, -1.4 * u)
		_tilt_to = Vector3(0.2 * u, 0, 0)
		_lean_to = Vector3(0.72 * u, -0.2 * u, 0.1 * u)
		_look_to = Vector3(0.22 * u, -0.1, 0.25 * u)
		_heat = maxf(_heat, u)
		_warm(t, tell, frame.on_head(Frame.BROW))
	elif t <= tell:
		if t == tell - 6:
			main.sfx.play("swing_heavy")
		_pace = 0.34
		_push += frame.way() * 0.12
		_sink_to = 1.9
		_slide_to = Vector3(0, 0, 1.6)
		_lean_to = Vector3(0.62, 0.15, -0.1)
		_look_to = Vector3(-0.1, 0.1, -0.2)
		if t == tell:
			main.crash(_aim, GORE_RADIUS, "Horns", 0.8, false)
			main.arena.smash(_aim, 3.0)
			main.arena.burst(_aim, 2.0)
			_splinter(_aim)
	elif t < tell + 16:
		_pace = 0.3
		_sink_to = -0.4
		_lean_to = Vector3(-0.22, 0.1, -0.1)
		_look_to = Vector3(-0.85, 0, -0.25)
		if t == tell + 3:
			main.hazards.rocks(_aim, 9, 0.5, 1.3)
	else:
		_sink_to = 1.6
		_lean_to = Vector3(0.55, 0.05 * sin(t * 0.2), 0)
		_look_to = Vector3(-0.2, 0.15 * sin(t * 0.15), 0.1)
	return t >= tell + 16 + rest


func _throw(t: int) -> bool:
	var tell := 37 if _fury else 45
	var round_ := THROW_OUT + THROW_BACK
	var goes := 2
	var turn := tell + round_ + 6
	var i := mini(t / turn, goes - 1)
	var beat := t - i * turn
	var base := frame.base()
	if beat == 0:
		_way = Build.flat(_ahead(8.0) - frame.at).normalized()
		_aim = frame.at + _way * THROW_FAR
		_marks = [main.hazards.warn_rake(frame.at + _way * 6.0, _aim, THROW_HALF, tell, "warning", round_)]
		main.sfx.play("groan")
	_speed *= 0.75
	if beat < tell - LOCK:
		_turn_to(_ahead(8.0), 0.08)
		_way = Build.flat(_ahead(8.0) - frame.at).normalized()
		_aim = frame.at + _way * clampf(Build.flat(main.player.position - frame.at).length() + 8.0, 18.0, THROW_FAR)
		main.hazards.lay_rake(_marks[0], frame.at + _way * 6.0, _aim + _way * 2.0, THROW_HALF)
	if beat < tell:
		var u := smoothstep(0.0, 0.75, float(beat) / tell)
		_lean_to = Vector3(0.1 + 0.2 * u, -0.75 * u, -0.12 * u)
		_look_to = Vector3(-0.3, 0.7 * u, 0)
		_sink_to = 1.2 * u
		_blade_gain = 1.6
		_blade_to = base * Vector3(lerpf(9.0, 11.0, u), lerpf(4.0, 9.0, u), lerpf(8.0, -6.0, u)) + _tremble(0.14 * u)
		frame.hands[1].goal = base * Vector3(8.6, 9.0, 0.0)
		_normal_to = Vector3.UP
		_axe_heat = u
		_heat = maxf(_heat, 0.6 * u)
		_warm(beat, tell, _blade)
		return false
	var k := beat - tell
	if k == 0:
		_loose = true
		_blade_from = _blade
		main.sfx.play("swing_heavy")
		main.sfx.play("whistle")
	if k <= round_ and _loose and not _shed:
		var home := frame.hands[1].pos
		if k <= THROW_OUT:
			var u := float(k) / THROW_OUT
			var line := (frame.at + _way * 3.0).lerp(_aim, sin(u * PI / 2.0))
			_blade = line + Build.flat(_blade_from - frame.at - _way * 3.0) * pow(1.0 - minf(u * 3.5, 1.0), 2.0)
			_blade.y = lerpf(_blade_from.y, 2.2, minf(u * 3.0, 1.0))
		else:
			var u := float(k - THROW_OUT) / THROW_BACK
			_blade = (_aim + Vector3.UP * 2.2).lerp(home, pow(u, 1.7))
			_blade.y = lerpf(2.2, home.y, smoothstep(0.6, 1.0, u))
		_blade_was = _blade
		_blade_speed = Vector3.ZERO
		var spin := Basis(Vector3.UP, k * 0.75) * Basis(Vector3.RIGHT, PI / 2.0)
		frame.axe.transform = Transform3D(spin, _blade - spin.y * (Frame.LONG - 3.0))
		if _blade.y < 4.0:
			main.hit_point(Build.flat(_blade), THROW_HALF + 0.2, "Thrown axe")
			main.arena.smash(_blade, 2.0)
			if k % 4 == 0:
				main.hazards.spray("drag_sparks", Build.flat(_blade) + Vector3.UP * 0.4, 0.7)
				if k <= THROW_OUT:
					main.hazards.fire(main.clamp_to_street(_blade), 1.6, 130)
		if k == THROW_OUT:
			main.crash(main.clamp_to_street(_blade), 2.0, "", 0.6, false)
			_splinter(main.clamp_to_street(_blade))
		if main.arena.shake(_blade, 1.0) and k < THROW_OUT:
			_axe_caught()
			return false
	if k == round_:
		_loose = _shed
		_push -= _way * 0.25
		main.sfx.play("thud")
	if k < 12:
		_pace = 0.3
		_lean_to = Vector3(0.4, 0.7, 0.1)
		_look_to = Vector3(-0.35, -0.4, 0)
		frame.hands[1].goal = base * Vector3(2.0, 6.5, 9.5)
		frame.hands[1].gain = 4.0
	elif k < round_:
		_lean_to = Vector3(0.2, 0.2, 0)
		frame.hands[1].goal = base * Vector3(7.0, 8.0, 7.0)
		frame.hands[1].open_to = 0.7
		_look_to = Vector3(-0.3, 0, 0)
	return i == goes - 1 and k >= round_ + (28 if _fury else 38)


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
	var side := foot.side
	if beat == 0:
		_aim = _in_reach(_ahead(4.0), 4.0, 7.0)
		_mark(_aim, STOMP_RADIUS, tell)
		foot.step = foot.frames
		foot.from = foot.pos
		main.sfx.play("groan")
	_speed *= 0.7
	if beat < tell - 7:
		_turn_to(_aim, 0.05)
		var u := smoothstep(0.0, 0.8, float(beat) / tell)
		foot.pos = foot.from.lerp(frame.stance(foot) + frame.way() * 1.8, u)
		foot.lift = STOMP_LIFT * u
		foot.tilt = 0.45 * u
		foot.yaw = lerp_angle(foot.yaw, frame.yaw, 0.2)
		_slide_to = Vector3(-1.3 * side * u, 0, -0.7 * u)
		_lean_to = Vector3(-0.3 * u, 0, 0.24 * side * u)
		_look_to = Vector3(-0.12, 0, -0.1 * side)
		_sink_to = -0.2
		_heat = maxf(_heat, 0.7 * u)
		frame.hands[0].goal = frame.base() * Vector3(-10.0, 8.0, 2.0)
		_blade_to = frame.base() * Vector3(14.0, 7.0, 5.0)
		_warm(beat, tell, foot.pos + Vector3.UP * foot.lift)
	elif beat <= tell:
		var u := pow((beat - tell + 8.0) / 8.0, 1.6)
		_pace = 0.35
		if beat == tell - 7:
			foot.from = foot.pos
		foot.pos = foot.from.lerp(_aim, (beat - tell + 8.0) / 8.0)
		foot.lift = STOMP_LIFT * (1.0 - u)
		foot.tilt = 0.45 * (1.0 - u)
		_sink_to = 2.4
		_lean_to = Vector3(0.45, 0, 0)
		_slide_to = Vector3(0, 0, 1.0)
		if beat == tell:
			foot.lift = 0.0
			_bob += 0.8
			main.crash(_aim, STOMP_RADIUS, "Stomp", 0.95, false)
			main.hazards.ring(_aim)
			if i == goes - 1:
				main.hazards.ring(_aim, 40)
			main.arena.smash(_aim, 4.0)
			main.arena.burst(_aim, 2.0)
			_shake_ceiling(5 if _fury else 4)
	else:
		_sink_to = 1.7
		_lean_to = Vector3(0.4, 0.1 * sin(beat * 0.1), 0)
	return i == goes - 1 and beat >= tell + (28 if _fury else 35)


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
	var release: int = tell - int(PITCH.flight)
	var whip := release - WHIP
	var hand := frame.hands[0]
	var base := frame.base()
	var lead := frame.feet[1]
	if t < tell - int(PITCH.lock):
		_aim = main.clamp_to_street(_ahead(10.0), 1.9)
	if t < RIP:
		_pick_up(hand, t, tell)
	elif t < whip:
		_wind_up(hand, t, whip)
	elif t <= release + FOLLOW:
		var after := t - release
		if t == whip:
			main.sfx.play("swing_heavy")
			_footfall(lead, 1.3)
			main.hazards.crater(lead.pos, 2.4)
		var shoulder := frame.shoulder(hand)
		var u := pow(float(t - whip + 1) / (WHIP + 1), 2.0) if after <= 0 else Frame.Limb.follow(after, FOLLOW)
		var plan := Frame.Limb.arc(shoulder, _aim + Vector3.UP * (1.0 + PITCH.arch), frame.way(), -base.basis.x, LET_GO, SLANT)
		var next := Frame.Limb.pitch(plan, frame.chest * hand.from, base * Vector3(-3.5, 3.4, 9.5), LET_GO, u)
		_pace = lerpf(0.07, 0.36, u) if after <= 0 else 0.22
		_speed = frame.way() * 0.5 * u if after <= 0 else _speed * 0.8
		_sink_to = 1.8 if after <= 0 else 2.6
		_slide_to = Vector3(0.6, 0, 2.4)
		_tilt_to = Vector3(0.1, 0.45, 0)
		_lean_to = Vector3(0.62, 0.75, -0.3) if after <= 0 else Vector3(0.85, 0.8, -0.2)
		_look_to = Vector3(-0.45, -0.7, 0) if after <= 0 else Vector3(-0.55, -0.6, 0)
		_blade_to = base * Vector3(11.0, 5.0, -4.0)
		_blade_gain = 2.5
		hand.face = Frame.Limb.palm(plan.basis.z, next - shoulder)
		hand.driven = true
		hand.pos = next
		hand.limb.bend(-plan.basis.y - Vector3.UP * 0.3 if after <= 0 else Vector3.UP - base.basis.x, 0.35)
		hand.open_to = 1.0 if after < 10 else 0.2
		if t == release:
			hand.held = 0.0
			main.jolt(0.3, frame.way())
			main.hazards.spray("drag_dust", lead.pos, 2.2, Color.WHITE, frame.way() + Vector3.UP * 0.5)
	else:
		_speed *= 0.82
		_pace = 0.12
		_sink_to = 1.6
		_lean_to = Vector3(0.6, 0.4, -0.1)
		_look_to = Vector3(-0.4, -0.3, 0)
		hand.goal = base * Vector3(-4.5, 3.4, 8.5)
		hand.gain = 1.5
	if t == release + FOLLOW and _runs < (2 if _fury else 1) and _has_throw_room():
		_runs += 1
		_t = -1
	return t >= release + FOLLOW + (6 if _fury else 18)


func _pick_up(hand: Frame.Hand, t: int, tell: int) -> void:
	var base := frame.base()
	if t == 0:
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
		main.hazards.boulder(_aim, tell - DIG, self, null, HURL_RADIUS, frame.grasp.bind(hand), func() -> Vector3: return _aim, PITCH)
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
		main.tear(_dig)
		lead.step = lead.frames
		lead.from = lead.pos
		_bob = -0.5
	_turn_to(main.player.position, 0.06)
	var u := clampf(float(t - RIP + 1) / (loaded - RIP), 0.0, 1.0)
	var stretch := maxf(float(t - loaded) / LOAD, 0.0)
	var s := float(t - RIP + 1) / (whip - RIP)
	var out := pow(smoothstep(0.2, 1.0, s), 1.3)
	lead.pos = lead.from.lerp(_inside(frame.at + base.basis * Vector3(3.2, 0, THROW_STRIDE)), out)
	lead.yaw = lerp_angle(lead.yaw, frame.yaw, 0.2)
	lead.lift = 3.6 * smoothstep(0.0, 0.45, s) * (1.0 - pow(out, 2.2))
	lead.tilt = -0.3 * out * (1.0 - out)
	_pace = 0.26
	_speed = _speed.lerp(-frame.way() * 0.1 * (1.0 - s) + frame.way() * 0.2 * out, 0.4)
	_sink_to = 0.6
	_slide_to = Vector3(-1.0, 0, -2.4 - stretch)
	_tilt_to = Vector3(-0.1, -0.4, 0)
	_lean_to = Vector3(-0.28, -0.8, -0.2)
	_look_to = Vector3(-0.1, 0.85, 0)
	_jaw_to = 0.3
	_blade_to = base * Vector3(7.0, 6.0, 9.0)
	_blade_gain = 1.6
	_heat = maxf(_heat, 0.9)
	hand.driven = true
	hand.pos = Frame.Limb.heave(hand.from, base * Vector3(-14.0, 5.0, 4.0), frame.chest * Vector3(-13.2, 13.6, -3.0 - 1.2 * stretch), u) + _tremble(0.15 * stretch)
	hand.face = Frame.Limb.palm(frame.chest.basis.x, hand.pos - frame.shoulder(hand))
	hand.limb.bend(-frame.chest.basis.y, 0.25)
	if t == whip - 1:
		hand.from = frame.chest.affine_inverse() * hand.pos


func _swat(t: int) -> bool:
	var tell := 28 if _fury else 34
	var hero := Build.flat(main.player.position - frame.at)
	if t == 0:
		_way = hero.normalized() if hero.length() > 0.5 else -frame.way()
		_aim = main.clamp_to_street(frame.at + _way * 4.5)
		_mark(_aim, SWAT_RADIUS, tell)
	if t < tell - 16:
		_way = hero.normalized() if hero.length() > 0.5 else _way
		_aim = main.clamp_to_street(frame.at + _way * minf(hero.length(), 6.0))
		_follow(0, _aim)
	if t == 0:
		_spin_from = signf((frame.base().basis.inverse() * _way).x + 0.001)
	var side := _spin_from
	var hand := frame.hands[0] if side < 0.0 or armed() else frame.hands[1]
	_speed *= 0.8
	if t < tell - 6:
		var u := smoothstep(0.0, 0.8, float(t) / tell)
		_lean_to = Vector3(0.1, -0.7 * side * u, -0.1 * side)
		_look_to = Vector3(-0.1, 0.75 * side * u, 0)
		_sink_to = 1.6 * u
		hand.goal = frame.base() * Vector3(-3.5 * side, 10.5, 7.0) + _tremble(0.12 * u)
		hand.gain = 1.8
		_heat = maxf(_heat, 0.6 * u)
		_warm(t, tell, hand.pos, 7.0)
	elif t <= tell:
		if t == tell - 6:
			hand.from = hand.pos
			main.sfx.play("swing_heavy")
		_pace = 0.4
		frame.yaw += 0.07 * side
		_lean_to = Vector3(0.5, 0.75 * side, 0.1 * side)
		_sink_to = 2.4
		hand.driven = true
		hand.pos = hand.from.lerp(_aim + Vector3.UP * FLOOR, pow((t - tell + 7.0) / 7.0, 2.3))
		if t == tell:
			main.crash(_aim, SWAT_RADIUS, "Backhand", 0.8, false)
			_splinter(_aim)
			main.arena.smash(_aim, 3.0)
	else:
		_sink_to = 2.0
		_lean_to = Vector3(0.45, 0.6 * side, 0.1 * side)
		hand.goal = _aim + Vector3.UP * FLOOR
	return t >= tell + (20 if _fury else 28)


func _smash(t: int) -> bool:
	var tell := 34 if _fury else 42
	var gap := 21 if _fury else 26
	var hits := 5 if _fury else 4
	var last := tell + gap * (hits - 1)
	_turn_to(main.player.position, 0.035)
	_walk_to(_inside(main.player.position - Build.flat(main.player.position - frame.at).normalized() * 9.0), 0.1)
	if t % gap == 0 and t / gap < hits:
		_mark(_in_reach(_ahead(6.0), 6.5, 11.5), FIST_RADIUS, tell)
	_sink_to = 1.3
	for i in hits:
		var beat := t - gap * i
		if beat < 0 or beat > tell + 16 or i >= _marks.size():
			continue
		var hand := frame.hands[i % 2]
		if beat < tell - LOCK:
			_follow(i, _in_reach(_ahead(6.0), 6.5, 11.5))
		if beat == tell - LOCK and is_instance_valid(_marks[i]):
			hand.from = Build.flat(_marks[i].position)
		if beat < tell - 6:
			var u := smoothstep(0.0, 0.8, float(beat) / tell)
			hand.goal = frame.base() * Vector3(6.5 * hand.side, 15.5, 3.5) + _tremble(0.14 * u)
			hand.gain = 2.4
			_pace = 0.2
			_sink_to = 0.4
			_lean_to = Vector3(-0.25, 0.5 * hand.side, 0.18 * hand.side)
			_heat = maxf(_heat, 0.7 * u)
			_warm(beat, tell, hand.pos, 7.0)
			if beat == tell - 7:
				_aim = hand.from
				hand.from = hand.pos
				hand.speed = Vector3.ZERO
				_fists[hand.side] = [_aim, hand.pos]
		elif beat <= tell:
			if beat == tell - 6:
				main.sfx.play("swing_heavy")
			_pace = 0.35
			_lean_to = Vector3(0.78, -0.4 * hand.side, -0.12 * hand.side)
			_sink_to = 2.9
			hand.driven = true
			hand.pos = (_fists[hand.side][1] as Vector3).lerp(_fists[hand.side][0] + Vector3.UP * FLOOR, pow((beat - tell + 7.0) / 7.0, 2.4))
			if beat == tell:
				main.crash(_fists[hand.side][0], FIST_RADIUS, "Fist", 0.85, false)
				main.arena.smash(_fists[hand.side][0], 2.6)
				if i == hits - 1:
					main.hazards.ring(_fists[hand.side][0])
				elif _fury or i == 0:
					_splinter(_fists[hand.side][0])
		else:
			hand.goal = _fists[hand.side][0] + Vector3.UP * FLOOR
			hand.gain = 2.0
			_lean_to.x = 0.5
	return t >= last + (34 if _fury else 44)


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
