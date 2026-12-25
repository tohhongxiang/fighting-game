extends "res://medusa_body.gd"

const Gaze = preload("res://gaze.gd")
const LOCK := 22
const ROAM := Rect2(-20.0, -17.0, 40.0, 20.0)
const PROWL_MOST := 140
const NEAR_HERO := 22.0
const PACE := Vector2(0.46, 0.58)
const LOCK_LINE := 10
const SLAM_FALL := 8
const SLAM_NEAR := 4.0
const SLAM_TURN := 0.1
const STARE_HALF := 1.5
const STARE_ROOT := 6.0
const STARE_DRAG := 0.06
const SHIELD := 1.7
const MIRROR := 15
const FAN_HALF := 1.7
const FAN_GAP := 0.5
const FAN_TIME := 18
const SWEEP_PAST := 0.9
const SWEEP_LEAST := 1.5
const SWEEP_BACK := 0.35
const ARM_LEAST := 10
const RING_LAP := 20.0
const RING_FROM := 4
const RING_LIFT := 0.25
const SLAM_HALF := 2.5
const RING_RADIUS := 4.6
const RING_WALL := 25.0
const RING_TIGHT := 2.9
const CLAW_RADIUS := 4.3
const CLAW_LINE := 4.0
const CLAW_SIDE := 3.5
const CLAW_STRIKE := 7
const SHARD_RADIUS := 2.7
const LUNGE_HALF := 3.5
const LUNGE_LONG := 11.0
const LASH_RADIUS := 3.6
const LASH_SWELL := 2.5
const LASH_STRIKE := 6
const VENOM_LIFE := 170
const VENOM_TURN := 0.022
const VENOM_COMMIT := 4.5
const VENOM_WIDE := 1.7
const BAG := ["stare", "fan", "sweep", "slam", "constrict", "claw", "scream", "lunge"]
const HAIR_BAG := ["volley", "lash", "drip"]
const QUIET := ["_wake", "_roar", "_constrict", "_scream", "_sweep", "_fan"]
const SWEEP_HALF := 3.0
const SWEEP_LEAD := 0.32
const GLOBS := 3
const DRIP_LIFE := 180
const PAUSE := Vector2i(10, 2)
const HAIR_PAUSE := Vector2i(44, 14)

var _aims: Array[Vector3] = []
var _marks: Array[Node3D] = []
var _bag: Array[String] = []
var _hair_bag: Array[String] = []
var _beams: Array[Gaze] = []
var _ring := 0.0
var _swing := 0.0
var _arc := Vector2.ZERO
var _team: Array[Asp] = []
var _paws: Array[Hand] = []
var _spots: Array[Vector3] = []
var _hair_marks: Array[Node3D] = []
var _hair_fury := false
var _goal := HOME
var _landed := 0
var _caught := false


func tick() -> void:
	if fallen >= FALL_FRAMES:
		return
	if fallen >= STILL:
		fallen += 1
		return
	_clock += 1
	_tick_lit()
	_rest()
	if doomed():
		_tick_doomed()
	elif health <= 0.0:
		_tick_fall()
	elif kneel > 0:
		_tick_kneel()
	else:
		stagger = maxf(stagger - 0.05, 0.0)
		_tick_attack()
		_tick_hair()
	_settle()


func _tick_attack() -> void:
	if not _attack.is_valid():
		_pause -= 1
		if _pause <= 0:
			_choose()
		return
	var now := _attack
	if now.call(_t) and _attack == now:
		_stop()
		_pause = PAUSE.y if _fury else PAUSE.x
	_t += 1


func _stop() -> void:
	super()
	_beams.clear()


func _choose() -> void:
	_fury = furious()
	_t = 0
	if _greeting:
		_attack = _wake
		return
	if _fury and not _enraged:
		_last = "roar"
		_attack = _roar
		return
	var options := _options()
	var open := func(title: String) -> bool: return options.has(title) and (title != _last or options.size() == 1)
	if not _bag.any(open):
		_bag.assign(BAG)
	var ready: Array = _bag.filter(open)
	var near: bool = main.player.position.z < CLAW_LINE and options.has("claw") and _last != "claw" and rng.randf() < 0.3
	_last = "claw" if near else ready[rng.randi() % ready.size()]
	_bag.erase(_last)
	_attack = _prowl.bind(_last)
	_plan_route(_last)


func _plan_route(title: String) -> void:
	var hero: Vector3 = main.player.position
	var x := clampf(-signf(_body.x + 0.01) * rng.randf_range(5.0, ROAM.end.x), ROAM.position.x, ROAM.end.x)
	match title:
		"claw", "lunge", "slam", "constrict":
			x = clampf(hero.x + rng.randf_range(-3.0, 3.0), ROAM.position.x + 2.0, ROAM.end.x - 2.0)
	x = clampf(x, hero.x - NEAR_HERO, hero.x + NEAR_HERO)
	_goal = Vector3(clampf(x, -14.0, 14.0), 0, HOME.z + rng.randf_range(-1.0, 2.0))
	_landed = 0


func _prowl(t: int, title: String) -> bool:
	if t == 0:
		main.sfx.play("scrape")
		main.sfx.play("hiss")
	var from := Build.flat(_body)
	var left := from.distance_to(_goal)
	if _landed == 0 and (t > PROWL_MOST or t > 12 and _slither.passed(from, _goal)):
		_landed = t
	if _landed == 0:
		var pace := (PACE.y if _fury else PACE.x) * smoothstep(-3.0, 12.0, t) * lerpf(0.45, 1.0, smoothstep(1.0, 7.0, left))
		var spot := _slither.swim(from, _goal, pace)
		spot = Vector3(clampf(spot.x, ROAM.position.x, ROAM.end.x), 0, clampf(spot.z, ROAM.position.y, ROAM.end.y))
		var step := spot - from
		_body.x = spot.x
		_side_to = spot.x
		_forth = spot.z - HOME.z
		_base = _forth
		_forth_to = _forth
		_lift_to = -0.5
		_lean_to = Vector3(0.24 + 0.5 * step.z, 0.5 * clampf(step.x * 2.0, -1.0, 1.0), -0.45 * clampf(step.x, -0.5, 0.5))
		if t % 4 == 0:
			main.hazards.spray("step_dust", Build.flat(_tail_at(3 + (t / 4) % (LINKS - 6))), 1.5)
		if t % 9 == 0:
			main.jolt(0.1)
		return false
	_side_to = _body.x
	var options := _options()
	if not options.has(title):
		_last = "lunge"
	_attack = options.get(title, options.lunge)
	_t = -1
	return false


func _options() -> Dictionary:
	var found := {scream = _scream, lunge = _lunge}
	if _ring_for(main.player.position) >= 0:
		found.constrict = _constrict
	if crown_health > 0.0:
		found.merge({stare = _stare, fan = _fan})
	if blade_health > 0.0 and _arm_for(main.player.position) >= 0:
		found.merge({sweep = _sweep, slam = _slam})
	if main.player.position.z < CLAW_LINE and _rig.hands.any(func(h: Hand) -> bool: return h.able()):
		found.claw = _claw
	return found


func _ahead(frames: float) -> Vector3:
	return main.clamp_to_street(main.player.position + main.player.velocity * frames, 1.5)


func _edge(from: Vector3, way: Vector3) -> Vector3:
	var area: Rect2 = main.stage.ground[0]
	var across := ((area.end.x if way.x > 0.0 else area.position.x) - from.x) / way.x if absf(way.x) > 0.001 else INF
	var along := ((area.end.y if way.z > 0.0 else area.position.y) - from.z) / way.z if absf(way.z) > 0.001 else INF
	return from + way * maxf(minf(across, along), 1.0)


func _bow() -> void:
	_bowed = true
	_forth_to = maxf(_forth_to, 4.0)
	_lift_to = -2.6
	_lean_to = Vector3(1.86, 0.0, 0.03 * sin(_clock * 0.08))
	_look_to = Vector3(0.1 * sin(_clock * 0.05), -0.1, 1.0).normalized()
	_jaw_to = 0.35
	for hand in _rig.hands:
		if not hand.busy:
			hand.goal = _body + Vector3(6.4 * hand.side, Hand.PALM, 6.0)
			hand.gain = 1.5
			hand.tilt_to = 0.05
			hand.curl_to = 0.1


func _wake(t: int) -> bool:
	_gleam = smoothstep(46.0, 60.0, t)
	_lift_to = lerpf(-1.8, 0.8, smoothstep(30.0, 66.0, t))
	_lean_to = Vector3(lerpf(0.6, -0.06, smoothstep(30.0, 66.0, t)), 0, 0)
	_look_to = Vector3(0, lerpf(-0.5, -0.12, smoothstep(20.0, 60.0, t)), 1).normalized()
	_jaw_to = 0.0 if t < 62 else 0.75
	for hand in _rig.hands:
		hand.goal = _rig.chest * (Vector3(2.2 * hand.side, 12.0, 4.2) if t < 44 else Vector3(10.0 * hand.side, 9.5, 4.0))
		hand.gain = 1.2
		hand.tilt_to = -1.35
		hand.curl_to = 0.5 if t < 44 else 0.1
	if t == 1:
		main.sfx.play("stoke")
	if t == 50:
		main.glint(eyes(), 12.0)
	if t == 64:
		_heat = 1.0
		main.scream(eyes())
		for asp in snakes():
			main.sfx.play("hiss")
	if t > 64:
		_heat = maxf(_heat, 0.5)
		if t % 6 == 0:
			main.hazards.wave(eyes(), 18.0, Build.hue("stone"))
		for asp in snakes():
			asp.jaw = 0.95
			asp.goal += (asp.pos - _rig.head.origin).normalized() * 1.2
	if t >= 112:
		_gleam = 1.0
		_greeting = false
		main.curtain()
		return true
	return false


func _roar(t: int) -> bool:
	_lean_to = Vector3(0.75 if t < 28 else -0.22, 0, 0)
	_lift_to = -1.5 if t < 28 else 1.4
	_jaw_to = 0.1 if t < 28 else 0.85
	for hand in _rig.hands:
		hand.goal = _rig.chest * (Vector3(3.5 * hand.side, 7.0, 5.0) if t < 28 else Vector3(10.6 * hand.side, 11.0, 3.0))
		hand.gain = 1.6
		hand.tilt_to = -1.3
	if t >= 28:
		_look_to = Vector3(0.12 * sin(t * 0.6), 0.05, 1).normalized()
		_heat = 0.9
		for asp in snakes():
			asp.jaw = 0.95
			asp.goal += (asp.pos - _rig.head.origin).normalized() * 1.6
	if t == 30:
		_enraged = true
		main.roar(eyes())
		main.surge(eyes())
		main.sfx.play("wail")
		main.arena.restock(2)
	return t >= 80


func _mark_lane(from: Vector3, way: Vector3, half: float, tell: int, stay: int) -> void:
	_marks.append(main.hazards.warn_rake(from, _edge(from, way) + way * half, half, tell, "warning", stay, "stone"))


func _beam() -> Gaze:
	var beam := Gaze.new()
	var state := {idle = 0}
	beam.set_meta("state", state)
	main.hazards._track("gaze", beam, func(_t: int, _node: Node3D) -> bool:
		state.idle += 1
		return state.idle > 3)
	_beams.append(beam)
	return beam


func _shine(beam: Gaze, from: Vector3, way: Vector3, half: float, power: float) -> bool:
	var to := _edge(from, way)
	var hit: Dictionary = main.arena.glass_between(from, to)
	var end: Vector3 = to if hit.is_empty() else hit.at
	if is_instance_valid(beam):
		beam.get_meta("state").idle = 0
		beam.set_meta("line", [from, end])
		beam.aim(eyes(), end + Vector3.UP * (0.4 if hit.is_empty() else 2.4), half, power)
	var stop := end - way * (0.0 if hit.is_empty() else half + 0.4)
	if from.distance_to(stop) > STARE_ROOT + half:
		main.hit_lane(from + way * (STARE_ROOT + half), stop, half - 0.2, "Petrifying gaze", "stone")
	if _clock % 3 == 0:
		main.hazards.spray("chips", end + Vector3.UP * 0.4, 0.9, Color("b9bcbd"))
		main.jolt(0.12)
	if hit.is_empty():
		main.street.crush(end, 1.4)
		return false
	var hero: Vector3 = main.player.position
	var behind := Geometry3D.get_closest_point_to_segment(hero, hit.at, to).distance_to(hero) < half + SHIELD
	hit.panel.charge += 2 if behind else 0
	if hit.panel.charge >= MIRROR:
		_reflect(hit.panel, hit.at)
		return true
	main.arena.burden(hit.panel, 1.0)
	return false


func _reflect(panel: Dictionary, at: Vector3) -> void:
	main.arena.shatter(panel)
	var from := at + Vector3.UP * 2.4
	reflected(from)
	main.arena.mirror_beam(func() -> Vector3: return from, eyes, 22)


func _stare(t: int) -> bool:
	var tell := 52 if _fury else 64
	var time := 150 if _fury else 125
	var rate := 0.0 if main.player.ills.has("stone") else 0.0108 if _fury else 0.0085
	var from := Build.flat(_rig.head.origin)
	if t == 0:
		_aims = [Build.flat(_ahead(4.0) - from).normalized()]
		_marks.clear()
		_mark_lane(from + _aims[0] * STARE_ROOT, _aims[0], STARE_HALF, tell, 0)
		main.sfx.play("stoke")
	var goal := Build.flat(main.player.position - from).normalized()
	if t >= tell - LOCK_LINE * 2:
		_side_to = _body.x
	if t < tell:
		if t < tell - LOCK_LINE * 2:
			_aims[0] = Build.flat(_ahead(4.0) - from).normalized()
			main.hazards.lay_rake(_marks[0], from + _aims[0] * STARE_ROOT, _edge(from, _aims[0]) + _aims[0] * STARE_HALF, STARE_HALF)
		_lift_to = 0.9
		_lean_to = Vector3(-0.1, 0, 0)
		_heat = maxf(_heat, float(t) / tell)
		_jaw_to = 0.3
		_spread_hands(float(t) / tell)
		if t == tell - GLINT_FRAMES:
			main.glint(eyes(), 11.0)
	elif t < tell + time:
		if t == tell:
			_beam()
			main.sfx.play("beam")
			main.ignite(eyes(), Build.hue("stone"))
		_swing = lerpf(_swing if t > tell else 0.0, clampf(_aims[0].signed_angle_to(goal, Vector3.UP), -rate, rate), STARE_DRAG)
		_aims[0] = _aims[0].rotated(Vector3.UP, _swing).normalized()
		_heat = 1.0
		_lean_to = Vector3(0.22, 0, 0)
		_spread_hands(1.0)
		_jaw_to = 0.7
		if _shine(_beams[0], from, _aims[0], STARE_HALF, clampf((tell + time - t) / 8.0, 0.0, 1.0)):
			return false
		if (t - tell) % 46 == 30:
			var far := _edge(from, _aims[0])
			main.arena.bloom(main.clamp_to_street(from.lerp(far, rng.randf_range(0.45, 0.9)), 2.0))
	else:
		_bow()
	if t < tell + time:
		_look_to = (_aims[0] + Vector3.DOWN * 0.3).normalized()
		_look = _look.slerp(_look_to, 0.35).normalized()
	return t >= tell + time + (46 if _fury else 72)


func _spread_hands(part: float) -> void:
	for hand in _rig.hands:
		if hand.able():
			hand.goal = _rig.chest * Vector3((8.0 + 2.0 * part) * hand.side, 6.0 + 2.5 * part, 4.0)
			hand.tilt_to = -1.0
			hand.curl_to = 0.6


func _fan(t: int) -> bool:
	var tell := 44 if _fury else 56
	var lanes := 5 if _fury else 3
	var turns := 2 if _fury else 1
	var gap := tell + FAN_TIME + 4
	var turn := t / gap
	var beat := t % gap
	var from := Build.flat(_rig.head.origin)
	_look_to = _toward(main.player.position)
	if turn >= turns:
		_bow()
		return t >= gap * turns + (40 if _fury else 64)
	if beat == 0:
		var way := Build.flat(_ahead(8.0) - from).normalized().rotated(Vector3.UP, FAN_GAP * 0.5 * turn)
		_aims = [from]
		_marks.clear()
		_beams.clear()
		for i in lanes:
			_aims.append(way.rotated(Vector3.UP, (i - (lanes - 1) * 0.5) * FAN_GAP))
			_mark_lane(from + _aims[-1] * STARE_ROOT, _aims[-1], FAN_HALF, tell, FAN_TIME)
		main.sfx.play("stoke")
	_heat = maxf(_heat, minf(float(beat) / tell, 1.0))
	_jaw_to = 0.35 if beat < tell else 0.85
	_spread_hands(minf(float(beat) / tell, 1.0))
	_lean_to = Vector3(-0.2 if beat < tell else 0.32, 0, 0)
	if beat == tell - GLINT_FRAMES:
		main.glint(eyes(), 11.0)
	if beat == tell:
		for i in lanes:
			_beam()
		main.sfx.play("beam")
		main.ignite(eyes(), Build.hue("stone"))
	if beat >= tell and beat < tell + FAN_TIME:
		for i in lanes:
			if _shine(_beams[i], _aims[0], _aims[i + 1], FAN_HALF, clampf((tell + FAN_TIME - beat) / 6.0, 0.0, 1.0)):
				return false
		if beat == tell + 8:
			main.arena.bloom(main.clamp_to_street(_aims[0] + _aims[1 + rng.randi() % lanes] * rng.randf_range(12.0, 20.0), 2.0))
	return false


func _tail_at(link: int) -> Vector3:
	return _rig.tail.joints[LINKS - link]


func _arm_for(at: Vector3) -> int:
	for pivot in range(ARM_FROM, ARM_LEAST - 1, -1):
		var long := (LINKS - pivot - BEND) * LINK
		if absf(Build.flat(_tail_at(pivot) - at).length() - BEND * LINK * 0.7 - long * 0.5) < long * 0.5 - SLAM_HALF:
			return pivot
	return -1


func _ring_for(at: Vector3) -> int:
	for pivot in range(ARM_FROM, RING_FROM - 1, -1):
		var far := Build.flat(_tail_at(pivot) - at).length()
		if far > BEND * LINK + RING_TIGHT and (LINKS - pivot) * LINK > far + RING_LAP:
			return pivot
	return -1


func _grab_tail(pivot: int) -> void:
	_loose = false
	_pivot = pivot if pivot >= 0 else ARM_FROM
	_lies = _rig.yaws[_pivot]
	_lay = _rig.yaws.duplicate()
	_yaw_goal = _rig.yaws.duplicate()
	_pitch_goal = _rig.pitches.duplicate()
	_drive.clear()


func _arm_yaw(at: Vector3, near := _lies) -> float:
	var gap := Build.flat(at - _tail_at(_pivot))
	return near + wrapf(atan2(gap.x, gap.z) - near, -PI, PI)


func _tail_hits(first: int, title: String) -> void:
	for i in range(first, LINKS - 1):
		var a := _tail_at(i)
		var b := _tail_at(i + 1)
		if a.y < 3.5 and main.near_line(main.player.position, Build.flat(a), Build.flat(b), BLOCK + main.Player.RADIUS):
			main.hit_point(main.player.position + (Build.flat(a) - main.player.position).normalized() * 0.4, 1.0, title)


func _sweep(t: int) -> bool:
	var tell := 50 if _fury else 62
	var across := 50 if _fury else 58
	var gap := tell + across + 4
	var turn := t / gap
	var beat := t % gap
	var turns := 2 if _fury else 1
	if t == 0:
		_grab_tail(_arm_for(main.player.position))
	_side_to = _body.x
	var root := Build.flat(_tail_at(_pivot))
	if turn >= turns:
		var rest := t - gap * turns
		_supple = 0.8 * smoothstep(0.0, 24.0, rest)
		_whip(_arc.y + 0.3 * _swing * exp(-rest / 9.0) * sin(rest * 0.32), 0.0, 0.9)
		_tail_gain = 0.3
		return rest >= 40
	if beat == 0:
		var hero := _arm_yaw(main.player.position)
		_arc.x = _arc.y if turn > 0 else _arm_yaw(_tail_at(LINKS))
		_swing = 1.0 if hero > _arc.x else -1.0
		_arc.y = _arc.x + _swing * maxf(absf(hero - _arc.x) + SWEEP_PAST, SWEEP_LEAST)
		var floor_: Node3D = main.hazards.warn_circle(root, (LINKS - _pivot) * LINK + SWEEP_HALF, tell + across)
		floor_.set_meta("veil", true)
		floor_.get_meta("paint").set_shader_parameter("veil", 0.3)
		floor_.get_meta("paint").set_shader_parameter("bleach", 0.0)
		_marks = [main.hazards.warn_rake(Vector3.ZERO, Vector3.FORWARD, SWEEP_HALF, tell, "warning", across)] as Array[Node3D]
		var way := Vector3.BACK.rotated(Vector3.UP, _arc.x + SWEEP_LEAD * _swing)
		main.hazards.lay_rake(_marks[0], root + way * LINK, root + way * (LINKS - _pivot) * LINK, SWEEP_HALF)
		main.sfx.play("groan")
	var hold := smoothstep(0.0, 1.0, float(beat) / tell)
	if beat < tell:
		_supple = 1.0
		_whip(lerpf(_arc.x if turn > 0 else _lies, _arc.x - SWEEP_BACK * _swing, hold), 0.75 * hold, 0.8 * hold if turn == 0 else 0.8, -0.11 * hold)
		_tail_gain = 0.16 + 0.2 * hold
		_lean_to = Vector3(0.15, 0.55 * _swing * hold, 0.12 * _swing * hold)
		if beat == tell - GLINT_FRAMES:
			main.glint(_rig.blade.position, 9.0)
		return false
	if beat == tell:
		main.sfx.play("swing_heavy")
		main.sfx.play("scrape")
	var u := clampf(float(beat - tell) / (across - 18.0), 0.0, 1.0)
	var low := smoothstep(0.0, 14.0, beat - tell)
	_supple = lerpf(1.0, 0.35, low)
	_whip(lerpf(_arc.x - SWEEP_BACK * _swing, _arc.y, pow(u, 2.0) / (pow(u, 2.0) + pow(1.0 - u, 1.5))), 0.75 * (1.0 - low), lerpf(0.85, 1.0, low), -0.11 * (1.0 - low))
	_tail_gain = lerpf(0.36, 0.65, low)
	_lean_to = Vector3(0.28, 0.5 * _swing * u, 0.1 * _swing)
	if beat < tell + across:
		var elbow := Build.flat(_tail_at(_pivot + 2))
		var arm := Build.flat(_tail_at(LINKS - 1)) - elbow
		if is_instance_valid(_marks[0]):
			main.hazards.lay_rake(_marks[0], elbow, elbow + arm.rotated(Vector3.UP, SWEEP_LEAD * _swing), SWEEP_HALF)
		_tail_hits(_pivot, "Tail sweep")
		var tip := _tail_at(LINKS - 1)
		main.arena.smash(_tail_at(_pivot), tip, 1.5)
		for stone: Node3D in main.hazards.boulders():
			if main.near_line(Build.flat(stone.position), Build.flat(_tail_at(_pivot + 1)), Build.flat(tip), 2.6):
				main.arena.fling(stone, _ahead(rng.randf_range(4.0, 22.0)))
		if beat % 3 == 0:
			main.hazards.spray("drag_dust", Build.flat(_tail_at(_pivot + rng.randi() % 7)), 1.2)
			main.street.crush(tip, 1.8)
			main.jolt(0.2)
	return false


func _slam(t: int) -> bool:
	var tell := 46 if _fury else 58
	var rest := 30 if _fury else 58
	var gap := tell + rest
	var turns := 2 if _fury else 1
	var turn := mini(t / gap, turns - 1)
	var beat := t - turn * gap
	_side_to = _body.x
	if beat == 0:
		_marks.clear()
		_grab_tail(_arm_for(_ahead(8.0)))
	var strike := tell - SLAM_FALL - LAG * (LINKS - _pivot)
	if beat < strike:
		if beat == 0:
			_swing = _arm_yaw(_ahead(8.0), _lies if t == 0 else _swing)
		else:
			var off := Build.flat(_ahead(8.0) - _aims[0])
			if off.length() > SLAM_NEAR:
				_swing += clampf(wrapf(atan2(off.x, off.z) - _swing, -PI, PI) * 0.2, -SLAM_TURN, SLAM_TURN)
		_reach_out(_swing)
		var from := Build.flat(_rig.coil(_rig.root(), _yaw_goal, _pitch_goal)[_pivot + BEND])
		var way := Vector3(sin(_swing), 0, cos(_swing))
		_aims = [from, from + way * LINK * (LINKS - _pivot - BEND) + way * 1.5]
		if beat == 0:
			_marks.append(main.hazards.warn_rake(_aims[0], _aims[1], SLAM_HALF, tell))
			main.sfx.play("groan")
		main.hazards.lay_rake(_marks[0], _aims[0], _aims[1], SLAM_HALF)
	var hold := smoothstep(0.0, 1.0, float(beat) / strike)
	_look_to = _toward(_aims[1])
	if beat < strike:
		_supple = 1.0
		_whip(lerpf(_lies, _swing, smoothstep(0.0, 0.6, float(beat) / strike)), 1.4 * hold, hold, -0.17 * hold)
		_tail_gain = lerpf(0.06, 0.4, smoothstep(0.0, 24.0, beat))
		_lean_to = Vector3(0.05, 0, -0.2 * signf(sin(_swing)))
		if beat == tell - GLINT_FRAMES:
			main.glint(_rig.blade.position, 9.0)
		return false
	if beat == strike:
		main.sfx.play("swing_heavy")
	var fall := pow(clampf((beat - strike + 1.0) / SLAM_FALL, 0.0, 1.0), 2.0)
	var after := maxf(beat - tell, 0.0)
	_supple = 0.0 if beat <= tell else 0.8 * smoothstep(8.0, 30.0, after)
	_whip(_swing, 1.25 * (1.0 - fall) + 0.2 * exp(-after / 7.0) * maxf(sin(after * 0.4), 0.0), 1.0, -0.17 * (1.0 - fall))
	_tail_gain = 0.85 if beat <= tell else 0.35
	_lean_to = Vector3(0.45, 0, 0)
	if beat == tell:
		main.hit_lane(_aims[0].move_toward(_aims[1], SLAM_HALF), _aims[1].move_toward(_aims[0], SLAM_HALF), SLAM_HALF - 0.35, "Tail slam")
		for i in 4:
			main.crash(_aims[0].lerp(_aims[1], (i + 1) / 4.0), 2.0, "", 0.9 if i == 3 else 0.5, false)
		main.arena.smash(_aims[0], _aims[1], 1.2)
		main.sfx.play("land")
		if _fury and turn == 1:
			main.hazards.ring(_aims[1].lerp(_aims[0], 0.25))
	return turn == turns - 1 and beat >= gap + 10


func _wrap(at: Vector3, radius: float, lift := 0.0) -> void:
	var aim := at
	for i in 3:
		aim += at - _lay_ring(aim, radius, lift)


func _lay_ring(at: Vector3, radius: float, lift: float) -> Vector3:
	var far := maxf(Build.flat(at - _tail_at(_pivot)).length(), radius + 0.5)
	var straight := sqrt(far * far - radius * radius)
	_swing = _arm_yaw(at, _swing)
	var yaw := _swing - atan2(radius, straight)
	var first := mini(_pivot + ceili(straight / LINK), LINKS - 1)
	var side := Vector3(cos(yaw), 0, -sin(yaw)) * radius
	var gone := 0.0
	for i in range(_pivot, LINKS):
		var turn := maxf(gone + LINK - maxf(gone, straight), 0.0) / radius * 0.5
		var bend := smoothstep(-1.0, BEND, i - _pivot)
		_yaw_goal[i] = lerpf(_lies, yaw + turn, bend)
		_pitch_goal[i] = lift * bend
		yaw += turn * 2.0
		gone += LINK
	return Build.flat(_rig.coil(_rig.root(), _yaw_goal, _pitch_goal)[first]) + side


func _constrict(t: int) -> bool:
	var tell := 84 if _fury else 100
	if t == 0:
		_aims = [_ahead(10.0)]
		_marks = [main.hazards.warn_circle(_aims[0], RING_RADIUS, tell)] as Array[Node3D]
		var pivot := _ring_for(_aims[0])
		_grab_tail(pivot if pivot >= 0 else RING_FROM)
		_swing = _arm_yaw(_aims[0])
		main.sfx.play("scrape")
		main.sfx.play("hiss")
	if t < 22:
		_aims[0] = _ahead(10.0)
		_marks[0].position = _aims[0] + Vector3.UP * _marks[0].position.y
	if t == tell - GLINT_FRAMES:
		_caught = main.player.position.distance_to(_aims[0]) < RING_RADIUS + 0.4
	var u := float(t) / tell
	_side_to = _body.x
	_look_to = _toward(_aims[0])
	_lean_to = Vector3(0.35, 0, 0)
	if t < tell - 9:
		_ring = lerpf(10.5, 5.6, smoothstep(0.2, 1.0, u))
		if t > 30 and t % 3 == 0:
			for i in range(6, LINKS - 3):
				main.arena.smash(_tail_at(i), _tail_at(i + 1), 1.6)
		_wrap(_aims[0] + Vector3((clampf(_aims[0].x, _ring - RING_WALL, RING_WALL - _ring) - _aims[0].x) * (1.0 - u * u), 0, 0), _ring, RING_LIFT * (1.0 - smoothstep(0.35, 0.7, u)))
		_supple = 1.0 - 0.7 * smoothstep(0.6, 1.0, u)
		_tail_gain = lerpf(0.02, 0.2, smoothstep(0.0, 60.0, t))
		if t % 7 == 0:
			main.hazards.spray("step_dust", Build.flat(_tail_at(8 + rng.randi() % 12)), 1.6)
		if t == tell - GLINT_FRAMES:
			main.glint(_aims[0] + Vector3.UP * 3.0, 9.0)
		return false
	_ring = lerpf(_ring, RING_TIGHT, 0.4)
	_wrap(_aims[0], _ring)
	_supple = 0.0
	_tail_gain = 0.6
	if t == tell:
		var around := range(_pivot + BEND, LINKS + 1).any(func(i: int) -> bool: return Build.flat(_tail_at(i) - _aims[0]).length() < RING_RADIUS + 2.0)
		main.crash(_aims[0], RING_RADIUS - 0.6, "Constriction" if _caught and around else "", 0.9, false)
		main.arena.smash(_aims[0], _aims[0] + Vector3(0.1, 0, 0), 3.0)
		main.sfx.play("bite")
	return t >= tell + (24 if _fury else 40)


func _claw_spot(hand: Hand) -> Vector3:
	var top := hand.shoulder(_rig.chest)
	var root := Build.flat(top)
	var far := sqrt(maxf(Hand.REACH * Hand.REACH - pow(top.y - Hand.PALM, 2.0), 9.0)) + 1.4
	var spot := root + (_ahead(5.0) - root).limit_length(far)
	spot.x = _body.x + hand.side * maxf((spot.x - _body.x) * hand.side, -2.0)
	return main.clamp_to_street(spot, 0.5)


func _claw(t: int) -> bool:
	var tell := 36 if _fury else 44
	var gap := 24 if _fury else 30
	var able := _rig.hands.filter(func(h: Hand) -> bool: return h.able())
	var hits := 4 if _fury else 3
	_forth_to = maxf(_forth_to, 4.5)
	_lean_to = Vector3(0.5, 0, 0)
	_look_to = (_look_to * Vector3(1, 0, 1) + Vector3(0, 0.05, 0)).normalized()
	_lift_to = -2.4
	_jaw_to = 0.45
	if t == 0:
		_aims.clear()
		_marks.clear()
		_paws.clear()
		able.sort_custom(func(a: Hand, b: Hand) -> bool: return absf(a.pos.x - main.player.position.x) < absf(b.pos.x - main.player.position.x))
		_swing = able[0].side
	if t % gap == 0 and _aims.size() < hits:
		var hand := _paw(_aims.size())
		if hand:
			_paws.append(hand)
			_aims.append(_claw_spot(hand))
			_marks.append(main.hazards.warn_circle(_aims[-1], CLAW_RADIUS, tell))
	for i in _aims.size():
		var hand := _paws[i]
		var beat := t - gap * i
		if not hand.able() or beat > tell + gap * 2 - tell or beat < 0:
			continue
		_strike_hand(hand, i, beat, tell)
	return t >= gap * (hits - 1) + tell + (30 if _fury else 52)


func _paw(i: int) -> Hand:
	var aside: float = main.player.position.x - _body.x
	var side := signf(aside) if absf(aside) > CLAW_SIDE else _swing * (1.0 if i % 2 == 0 else -1.0)
	for turn: float in [side, -side]:
		var hand: Hand = _rig.hands[int(turn > 0.0)]
		if hand.able():
			return hand
	return null


func _strike_hand(hand: Hand, i: int, beat: int, tell: int) -> void:
	if beat < tell - LOCK:
		_aims[i] = _claw_spot(hand)
		_marks[i].position = _aims[i] + Vector3.UP * _marks[i].position.y
	hand.busy = true
	hand.resting = beat > tell
	var down := _aims[i] + Vector3(-0.4 * hand.side, Hand.PALM, -1.6)
	if beat < tell - CLAW_STRIKE:
		var hold := smoothstep(0.2, 0.9, float(beat) / tell)
		hand.goal = Vector3(_aims[i].x + 7.0 * hand.side, 9.0 + 2.5 * hold, _aims[i].z - 6.5) + _tremble(0.2 * hold)
		hand.gain = 2.0
		hand.curl_to = -0.35
		hand.tilt_to = -1.25
		_lean_to.y += 0.35 * hand.side * hold
		_heat = maxf(_heat, 0.4 * hold)
		if beat == tell - GLINT_FRAMES:
			main.glint(hand.palm(), 7.0)
	elif beat <= tell:
		if beat == tell - CLAW_STRIKE:
			hand.from = hand.pos
			main.sfx.play("swing_heavy")
		hand.driven = true
		hand.pos = hand.from.lerp(down, pow((beat - tell + CLAW_STRIKE + 1.0) / (CLAW_STRIKE + 1.0), 2.4))
		hand.curl_to = 0.5
		hand.tilt_to = 0.0
		hand.tilt = lerpf(hand.tilt, 0.0, 0.35)
		if beat == tell:
			main.crash(_aims[i], CLAW_RADIUS, "Claw strike", 0.8, false)
			main.hazards.scratch(_aims[i], Vector3(-0.6 * hand.side, 0, 1), 4.4, 3.4)
			main.arena.smash(_aims[i], _aims[i] + Vector3(0.1, 0, 0), 1.6)
	else:
		hand.goal = down
		hand.gain = 1.6


func _scream(t: int) -> bool:
	var tell := 46
	var start := 38
	var waves := 5 if _fury else 4
	var gap := 20 if _fury else 26
	_lean_to = Vector3(0.5 if t < start - 8 else -0.28, 0, 0)
	_lift_to = -1.0 if t < start - 8 else 1.0
	_jaw_to = 0.1 if t < start - 8 else 0.95
	_heat = maxf(_heat, 0.6 * smoothstep(0.0, start, t))
	for hand in _rig.hands:
		if hand.able():
			hand.goal = _rig.chest * (Vector3(3.0 * hand.side, 8.0, 5.0) if t < start - 8 else Vector3(9.5 * hand.side, 12.0, 1.5))
			hand.tilt_to = -1.3
			hand.gain = 1.5
	if t == 0:
		main.sfx.play("stoke")
	if t == start - 8:
		main.roar(eyes())
		main.sfx.play("cry")
		for i in 12:
			var side := 1.0 if i % 2 else -1.0
			var pane := Vector3(main.street.SIDE * side, rng.randf_range(8.0, 24.0), rng.randf_range(-6.0, 16.0))
			main.hazards.spray("sparks", pane, 2.2, Color("dff4ff"), Vector3(-side, 0.3, 0))
			main.hazards.spray("chips", pane, 2.0, Color("cfe6f2"), Vector3(-side, 0.4, 0))
		main.sfx.play("shatter")
		if _fury:
			main.hazards.ring(Build.flat(_body) + Vector3(0, 0, 4), 6)
	var wave := (t - start) / gap
	if t >= start and (t - start) % gap == 0 and wave < waves:
		var turn := rng.randf_range(0.0, TAU)
		for i in 3:
			var a := turn + TAU * i / 3.0
			var spot := _ahead(14.0) + (Vector3.ZERO if i == 0 else Vector3(cos(a), 0, sin(a)) * rng.randf_range(5.2, 8.0))
			_rain(main.clamp_to_street(spot, 1.0), tell)
	return t >= start + gap * (waves - 1) + tell + 16


func _rain(spot: Vector3, tell: int) -> void:
	main.hazards.warn_circle(spot, SHARD_RADIUS, tell)
	var cluster := Node3D.new()
	for i in 5:
		var bit: Node3D = main.street.bit("Shard")
		bit.position = Vector3(cos(i * 1.26), 0.6 * sin(i * 2.0), sin(i * 1.26)) * (0.0 if i == 0 else 1.2)
		bit.rotation = Vector3(0.25 * cos(i * 2.0), i, 0.25 * sin(i * 3.0))
		bit.scale = Vector3.ONE * (1.7 if i == 0 else 1.1)
		cluster.add_child(bit)
	cluster.position = spot + Vector3.UP * 50.0
	main.hazards._track("shard", cluster, func(t: int, node: Node3D) -> bool:
		node.position.y = 1.2 + 50.0 * (1.0 - pow(minf(float(t) / tell, 1.0), 2.4))
		if t < tell:
			return false
		if t == tell:
			main.crash(spot, SHARD_RADIUS, "Glass rain", 0.4, false)
			main.hazards.spray("sparks", spot, 1.4, Color("dff4ff"))
			main.sfx.play("frost")
		node.scale = Vector3.ONE * clampf((tell + 50 - t) / 14.0, 0.01, 1.0)
		return t >= tell + 50)


func _lunge(t: int) -> bool:
	var tell := 44 if _fury else 54
	var dash := 12
	var rest := 48 if _fury else 70
	if t == 0:
		_marks.clear()
		_marks.append(main.hazards.warn_rake(_body, _body + Vector3(0, 0, 10), LUNGE_HALF, tell, "warning", dash))
		main.sfx.play("hiss")
	if t < tell - LOCK_LINE * 2:
		var hero := _ahead(8.0)
		var from := Build.flat(_body) + Vector3(0, 0, 3.0)
		var way := Build.flat(hero - from).normalized()
		way = Vector3(way.x, 0, maxf(way.z, 0.35)).normalized()
		_aims = [from, from + way * clampf(from.distance_to(hero) + 3.0, 10.0, 19.0), way]
		main.hazards.lay_rake(_marks[0], _aims[0], _aims[1], LUNGE_HALF)
	var goal: Vector3 = _aims[1] - _aims[2] * 9.0
	if t < tell:
		var hold := float(t) / tell
		_forth_to = _base - 2.0 * hold
		_side_to = _body.x
		_lift_to = 1.2 * hold
		_lean_to = Vector3(-0.32 * hold, 0, 0)
		_jaw_to = 0.9 * hold
		_heat = maxf(_heat, 0.7 * hold)
		_look_to = _toward(_aims[1])
		_spread_hands(hold)
		if t == tell - GLINT_FRAMES:
			main.glint(eyes(), 10.0)
		return false
	if t == tell:
		main.sfx.play("swing_heavy")
		main.sfx.play("scrape")
	if t < tell + dash + rest:
		_bow()
		_look_to = Vector3(_aims[2].x * 0.5, 0.05, 1.0).normalized()
		_forth_to = clampf(goal.z - HOME.z, 0.0, LUNGE_LONG)
		_side_to = clampf(goal.x, -14.0, 14.0)
	if t < tell + dash:
		var u := float(t - tell + 1) / dash
		_forth = lerpf(_forth, _forth_to, 0.3)
		_body.x = lerpf(_body.x, _side_to, 0.28)
		_lean = _lean.lerp(_lean_to, 0.25)
		_lift = lerpf(_lift, _lift_to, 0.25)
		_jaw_to = 1.0
		var nose: Vector3 = _aims[0].move_toward(_aims[1], LUNGE_HALF).lerp(_aims[1].move_toward(_aims[0], LUNGE_HALF), u)
		main.hit_point(nose, LUNGE_HALF - 0.3, "Serpent lunge")
		main.street.crush(nose, 2.4)
		main.jolt(0.3)
		main.hazards.spray("drag_dust", nose, 1.6)
	if t == tell + dash:
		main.crash(_aims[1] - _aims[2] * 2.5, 2.4, "", 0.9, false)
		main.arena.smash(_aims[0], _aims[1], 1.4)
		main.sfx.play("bite")
		if _fury:
			main.hazards.ring(_aims[1] - _aims[2] * 2.5, 8)
	return t >= tell + dash + rest


func _tick_hair() -> void:
	if snakes().is_empty():
		return
	if not _hair.is_valid():
		if main.hazards.count("pool") > 0 or _attack.is_valid() and String(_attack.get_method()) in QUIET:
			return
		_hair_pause -= 1
		if _hair_pause <= 0:
			if _hair_bag.is_empty():
				_hair_bag.assign(HAIR_BAG)
			var title: String = _hair_bag.pop_at(rng.randi() % _hair_bag.size())
			_hair_fury = furious()
			_hair = {volley = _volley, lash = _lash, drip = _drip}[title]
			_hair_t = 0
			_team.clear()
			_hair_marks.clear()
		return
	if _hair.call(_hair_t):
		_calm()
		_hair_pause = HAIR_PAUSE.y if _hair_fury else HAIR_PAUSE.x
	_hair_t += 1


func _calm() -> void:
	super()
	_team.clear()
	_hair_marks.clear()


func _pick_asp(near: Vector3) -> Asp:
	var free := snakes().filter(func(a: Asp) -> bool: return not a.busy)
	free.sort_custom(func(a: Asp, b: Asp) -> bool: return absf(a.pos.x - near.x) < absf(b.pos.x - near.x))
	return null if free.is_empty() else free[0]


func _rear(asp: Asp, at: Vector3, hold: float) -> void:
	asp.goal = _nest(asp) + ((asp.pos - _rig.head.origin).normalized() + Vector3(0, 0.6, 0.5)) * 1.5 * hold
	asp.gain = 1.8
	asp.look = asp.look.slerp((at - asp.pos).normalized(), 0.2).normalized()
	asp.jaw = lerpf(asp.jaw, 0.95, 0.2)


func _volley(t: int) -> bool:
	var shots := mini(5 if _hair_fury else 4, snakes().size() + 1)
	var gap := 11
	var start := 30
	_hair_heat = maxf(_hair_heat, minf(float(t) / start, 1.0))
	if t == 0:
		main.sfx.play("hiss")
	if t == start - GLINT_FRAMES:
		main.glint(_rig.face(Vector3(0, 4.6, 1.0)), 6.0)
	var alive := snakes()
	for asp in alive:
		_rear(asp, main.player.position, 1.0)
	if t >= start and (t - start) % gap == 0 and (t - start) / gap < shots:
		var asp: Asp = alive[((t - start) / gap * 3) % alive.size()]
		_venom(asp.mouth(), (asp.look + Vector3(asp.look.x * 0.8, 0.5, 0)).normalized())
		main.sfx.play("spit")
	return t >= start + gap * shots + 20


func _venom(from: Vector3, way: Vector3) -> void:
	var ball: Node3D = main.hazards.sac(from, "acid", 0.62, 1.2)
	var state := {way = way}
	main.hazards._track("venom", ball, func(t: int, drop: Node3D) -> bool:
		var gap: Vector3 = main.player.position + Vector3.UP - drop.position
		var turn: float = state.way.angle_to(gap)
		if turn > 0.01 and turn < PI - 0.01 and gap.length() > VENOM_COMMIT:
			state.way = state.way.rotated(state.way.cross(gap).normalized(), minf(turn, VENOM_TURN)).normalized()
		drop.position += state.way * minf(0.16 + t * 0.0012, 0.24)
		drop.basis = Basis(Quaternion(Vector3.UP, state.way)).scaled_local(Vector3(0.9, 1.35, 0.9))
		var hit: bool = gap.length() < 1.5 and main.hit_point(drop.position, 1.0 + main.Player.RADIUS, "Venom", "acid")
		if not hit and drop.position.y > 0.4 and t < VENOM_LIFE and not main.titan.kneel > 0:
			return false
		main.hazards.spray("water", drop.position, 0.6, Build.hue("acid"))
		if main.titan.kneel == 0 and not hit:
			main.hazards.patch("acid", main.clamp_to_street(drop.position), VENOM_WIDE, 130)
		main.sfx.play("splash")
		return true)


func _lash(t: int) -> bool:
	var tell := 38 if _hair_fury else 46
	var gap := 20 if _hair_fury else 26
	var hits := mini(6 if _hair_fury else 4, snakes().size() + 2)
	if t == 0:
		_spots.clear()
		main.sfx.play("hiss")
	if t % gap == 0 and _team.size() < hits:
		var asp := _pick_asp(_ahead(6.0))
		if asp:
			asp.busy = true
			_team.append(asp)
			_spots.append(_ahead(6.0))
			_hair_marks.append(main.hazards.warn_circle(_spots[-1], LASH_RADIUS, tell, "stray"))
	for i in _team.size():
		var beat := t - gap * i
		if beat < 0 or _team[i].stone or _team.rfind(_team[i]) != i:
			continue
		_snap(_team[i], i, beat, tell)
	return t >= gap * (hits - 1) + tell + 24


func _snap(asp: Asp, i: int, beat: int, tell: int) -> void:
	var strike := tell - LASH_STRIKE
	if beat < tell - LOCK:
		_spots[i] = _ahead(6.0)
		if is_instance_valid(_hair_marks[i]):
			_hair_marks[i].position = _spots[i] + Vector3.UP * _hair_marks[i].position.y
	var down := _spots[i] + Vector3.UP * 0.9
	if beat < strike:
		_rear(asp, _spots[i], 1.0 + 1.4 * float(beat) / strike)
		asp.swell_to = 1.0 + (LASH_SWELL - 1.0) * float(beat) / strike
		_hair_heat = maxf(_hair_heat, 0.7 * float(beat) / strike)
		if beat == tell - GLINT_FRAMES:
			main.glint(asp.pos, 4.0)
	elif beat <= tell:
		if beat == strike:
			asp.from = asp.pos
			main.sfx.play("swing_heavy")
		asp.driven = true
		asp.pos = asp.from.lerp(down, pow((beat - strike + 1.0) / (LASH_STRIKE + 1.0), 2.2))
		asp.look = asp.look.slerp((down - asp.from).normalized(), 0.5).normalized()
		asp.jaw = 1.0
		if beat == tell:
			asp.jaw = 0.1
			main.crash(_spots[i], LASH_RADIUS, "Snake lash", 0.45, false)
			main.sfx.play("bite")
	elif beat < tell + 9:
		asp.goal = down
		asp.gain = 2.4
	else:
		asp.busy = false
		asp.swell_to = 1.0


func _drip(t: int) -> bool:
	var gap := 12
	var start := 26
	_hair_heat = maxf(_hair_heat, minf(float(t) / start, 1.0))
	for asp in snakes():
		_rear(asp, main.player.position + Vector3.UP * 14.0, 0.8)
	if t >= start and (t - start) % gap == 0 and (t - start) / gap < GLOBS:
		var i := (t - start) / gap
		var asp: Asp = snakes()[(i * 4) % snakes().size()]
		var off := Vector3.ZERO if i == 0 else Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 6.0
		main.hazards.glob(asp.mouth(), main.clamp_to_street(_ahead(16.0) + off, 1.0), 46, "acid" if i % 2 == 0 else "poison", 3.4, DRIP_LIFE)
		main.sfx.play("spit")
	return t >= start + gap * GLOBS + 20
