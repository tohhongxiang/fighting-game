extends "res://medusa_body.gd"

const Swathe = preload("res://swathe.gd")
const LOCK := 22
const ROAM := Rect2(-23.0, -20.0, 46.0, 29.0)
const ASIDE := 17.0
const NEAR_FRONT := 15.0
const PROWL_MOST := 140
const HUNT_MOST := 46
const HUNT_NEAR := 9.0
const PUSH := 0.018
const BRAKE := 0.022
const NEAR_HERO := 22.0
const PACE := Vector3(0.5, 0.62, 0.74)
const LOCK_LINE := 10
const SLAM_NEAR := 4.0
const WIDEST := 1.9
const BEHIND := 1.8
const ROOM := 1.0
const APPROACH := 0.25
const SHIFTS := 20
const SLAM_TURN := 0.1
const STARE_HALF := 1.5
const STARE_ROOT := 6.0
const STARE_DRAG := 0.06
const SHIELD := 1.7
const MIRROR := 15
const FAN_HALF := 1.7
const FAN_GAP := 0.5
const FAN_TIME := 18
const SWEEP_PAST := 0.14
const SWEEP_COCK := 1.9
const SWEEP_MOST := 9.0
const SWEEP_LIFT := 0.14
const SWEEP_CURL := 1.7
const SWEEP_HALF := 2.4
const SWEEP_CAST := {time = 24.0, handle = 0.42, wide = Vector2(11.0, 4.0), curve = 1.8}
const SLAM_CAST := {time = 19.0, handle = 0.6, wide = Vector2(9.0, 3.0), curve = 2.2}
const SLAM_REAR := Vector2(0.9, 3.7)
const SLAM_ARCH := 0.5
const SLAM_HOP := 0.4
const HIPS := 8
const HELD := 3
const RECOIL := 0.4
const AFTER := 2
const SCRAPE := 1.2
const ARM_LEAST := 10
const RING_LAP := 20.0
const RING_FROM := 4
const RING_LIFT := 0.25
const SLAM_HALF := 2.5
const RING_RADIUS := 4.6
const RING_WALL := 42.0
const RING_TIGHT := 2.9
const CLAW_RADIUS := 4.3
const CLAW_LINE := 11.5
const CLAW_SIDE := 3.5
const CLAW_STRIKE := 8
const CLAW_RAKE := 14
const CLAW_HOLD := 8
const CLAW_LEAST := 5.0
const SHARD_RADIUS := 2.7
const LUNGE_HALF := 3.5
const LUNGE_LONG := 16.0
const SKID := 18
const BITE_LATE := 5
const LASH_RADIUS := 3.6
const LASH_SWELL := 2.5
const LASH_STRIKE := 6
const LASH_CURL := 4
const VENOM_LIFE := 170
const VENOM_TURN := 0.022
const VENOM_COMMIT := 4.5
const VENOM_WIDE := 1.7
const VENOM_LEAST := 7.0
const BAG := ["stare", "fan", "sweep", "slam", "constrict", "claw", "scream", "lunge"]
const HUNT := ["crack", "glare", "pounce", "sweep", "claw", "lunge", "pounce", "crack", "fan", "glare", "constrict", "scream"]
const NOTICE := 46
const CRUSH := 106
const TURNS := Vector2(134, 190)
const GLIDES := Vector2(186, 244)
const OPENS := 268
const LOOMS := 10.5
const LASHES := ["sweep", "slam", "crack"]
const LAST_ONLY := ["glare", "pounce"]
const STEADY := ["_despair", "_scream", "_pant", "_wake"]
const HASTE := 6
const CHAIN := 4
const GASP := 20
const CRACKS := [0.5, 0.24, 0.0]
const CRACK_HALF := 2.1
const CRACK_TELL := 56
const CRACK_GAP := 44
const CRACK_REST := 6
const TAIL_LOCK := 26
const GLARE_STILL := 16
const GLARE_RATE := 0.013
const GLARE_SLIDE := 0.22
const GLARE_DEEP := 3.5
const POUNCE_RADIUS := 6.0
const POUNCE_LEAP := 12
const POUNCE_LONG := 18.0
const POUNCE_WIDE := 23.0
const TIRED := 92
const POUNCE_LIFT := -2.0
const POUNCE_LEAN := Vector2(1.2, 1.8)
const POUNCE_LOOK := -0.8
const POUNCE_WING := Vector3(11.5, 10.5, 2.0)
const DRY := 90
const BLIND := 0.55
const RIP := 92
const GOUGES := [[24, -1.0, 0.7], [33, 1.0, 0.75], [40, -1.0, 0.8], [47, 1.0, 0.7], [54, 0.0, 0.95], [66, 1.0, 0.9], [72, -1.0, 0.95], [80, 0.0, 1.1]]
const CLAW_OUT := 1.15
const CLAW_LONG := 3.4
const HAIR_BAG := ["volley", "lash", "drip"]
const QUIET := ["_wake", "_roar", "_constrict", "_scream", "_sweep", "_crack", "_fan", "_despair", "_pant"]
const TAIL := ["_sweep", "_slam", "_crack", "_constrict"]
const VENOMOUS := ["_volley", "_drip"]
const FAINT := 0.6
const GLOBS := 3
const SPIT_LOAD := 10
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
var _run := 0.0
var _done := ""
var _turn := 0.0
var _chain := 0
var _faint := 0.0
var _dry := 0
var _rush := false
var _blow := -Vector2i.ONE
var _ghost: Whip
var _ribbon: Swathe
var _from := Vector3.ZERO


func tick() -> void:
	_rush = false
	if fallen >= FALL_FRAMES:
		return
	if fallen >= STILL:
		fallen += 1
		return
	_clock += 1
	if _idol and not _greeting:
		_topple_idol()
	_tick_lit()
	_rest()
	if _dire:
		_clear_view()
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


func hasty() -> bool:
	return _rush


func _tick_attack() -> void:
	if not _attack.is_valid():
		_pause -= 1
		if _pause <= 0:
			_choose()
		return
	_rush = _dire and _clock % HASTE == 0 and not _doing(STEADY) and (_t + 1 < _blow.x or _t > _blow.y)
	for i in 2 if _rush else 1:
		var now := _attack
		if not now.is_valid():
			return
		if now.call(_t) and _attack == now:
			_stop()
			_pause = 1 if _dire else PAUSE.y if _fury else PAUSE.x
		_t += 1
		if i == 0 and _attack != now:
			_rush = false
			return


func _stop() -> void:
	super()
	_beams.clear()
	_blow = -Vector2i.ONE


func _choose() -> void:
	_fury = furious()
	_t = 0
	if _greeting:
		_attack = _wake
		return
	if desperate() and not _dire:
		_enraged = true
		_last = "despair"
		_attack = _despair
		return
	if _dire and _chain >= CHAIN:
		_chain = 0
		_last = "pant"
		_attack = _pant
		return
	if _fury and not _enraged:
		_last = "roar"
		_attack = _roar
		return
	var options := _options()
	var open := func(title: String) -> bool: return options.has(title) and (title != _last or options.size() == 1)
	if not _bag.any(open):
		_bag.assign(HUNT if _dire else BAG)
	var ready: Array = _bag.filter(open)
	var near: bool = options.has("claw") and _last != "claw" and rng.randf() < 0.3
	if _dire and _chain == 0 and _last == "despair":
		_last = ["crack", "glare", "pounce", "lunge"].filter(open)[0]
	else:
		_last = "claw" if near else ready[rng.randi() % ready.size()]
	_chain += 1
	_bag.erase(_last)
	_attack = _prowl.bind(_last)
	_plan_route(_last)


func _plan_route(title: String) -> void:
	var hero: Vector3 = main.player.position
	var x := clampf(-signf(_body.x + 0.01) * rng.randf_range(5.0, ROAM.end.x), ROAM.position.x, ROAM.end.x)
	match title:
		"claw", "lunge", "constrict":
			x = clampf(hero.x + rng.randf_range(-3.0, 3.0), ROAM.position.x + 2.0, ROAM.end.x - 2.0)
	x = clampf(x, hero.x - NEAR_HERO, hero.x + NEAR_HERO)
	if _dire:
		x = clampf(x, hero.x - HUNT_NEAR, hero.x + HUNT_NEAR)
	var far := NEAR_FRONT - (4.0 if title == "claw" else 2.0 if _dire else 0.0)
	_goal = Vector3(clampf(x, -ASIDE, ASIDE), 0, clampf(hero.z - far, HOME.z, ROAM.end.y - 3.0) + rng.randf_range(-1.0, 2.0))
	_landed = 0


func _prowl(t: int, title: String) -> bool:
	if t == 0:
		_run = 0.1
		_turn = 0.0
		_lie_down()
		_slither.face()
		main.sfx.play("scrape")
		main.sfx.play("hiss")
	var from := Build.flat(_body)
	var left := from.distance_to(_goal)
	if _landed == 0 and (t > (HUNT_MOST if _dire else PROWL_MOST) or t > 12 and _slither.passed(from, _goal)):
		_landed = t
	if _landed == 0:
		_run = minf(_run + PUSH, minf(PACE.z if _dire else PACE.y if _fury else PACE.x, 0.2 + sqrt(2.0 * BRAKE * maxf(left - 1.0, 0.0))))
		var heading := _slither.heading
		var spot := _slither.swim(from, _goal, _run)
		_turn = lerpf(_turn, _slither.heading - heading, 0.15)
		spot = Vector3(clampf(spot.x, ROAM.position.x, ROAM.end.x), 0, clampf(spot.z, ROAM.position.y, maxf(ROAM.end.y, from.z)))
		var step := spot - from
		_fly(spot.x, spot.z - HOME.z)
		_side_to = spot.x
		_base = _forth
		_forth_to = _forth
		_lift_to = -0.9
		_lean_to = Vector3(0.26 + 0.6 * step.z, 0.5 * clampf(step.x * 2.0, -1.0, 1.0), -0.5 * clampf(step.x, -0.6, 0.6) - 4.0 * _turn * _run)
		if t % 4 == 0:
			main.hazards.spray("step_dust", Build.flat(_tail_at(3 + (t / 4) % (LINKS - 6))), 1.5)
		if t % 9 == 0:
			main.jolt(0.1)
		return false
	_side_to = _body.x
	_surge *= 0.6
	_glide *= 0.6
	main.hazards.spray("drag_dust", _spot, 1.6, Color.WHITE, _pace + Vector3.UP * 0.3)
	var options := _options()
	var ready := _bag.filter(func(other: String) -> bool: return other in LASHES and options.has(other) and other != _done)
	if title not in LASHES + LAST_ONLY and ready or not options.has(title):
		_bag.append(title)
		title = ready[0] if ready else "lunge"
		_bag.erase(title)
		_last = title
	_done = title
	_attack = options[title]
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
	if main.player.position.z < _body.z + CLAW_LINE and _rig.hands.any(func(h: Hand) -> bool: return h.able()):
		found.claw = _claw
	if _dire:
		if found.has("slam"):
			found.crack = _crack
		if crown_health > 0.0:
			found.glare = _glare
		if _rig.hands.any(func(h: Hand) -> bool: return h.able()):
			found.pounce = _pounce
	return found


func _ahead(frames: float) -> Vector3:
	return main.clamp_to_street(main.player.position + main.player.velocity * frames, 1.5)


func _edge(from: Vector3, way: Vector3) -> Vector3:
	var area: Rect2 = main.area
	var across := ((area.end.x if way.x > 0.0 else area.position.x) - from.x) / way.x if absf(way.x) > 0.001 else INF
	var along := ((area.end.y if way.z > 0.0 else area.position.y) - from.z) / way.z if absf(way.z) > 0.001 else INF
	return from + way * maxf(minf(across, along), 1.0)


func _breather(calm: int, furious_: int) -> int:
	return GASP if _dire else furious_ if _fury else calm


func _bow() -> void:
	_bowed = true
	_forth_to = maxf(_forth_to, 4.0)
	_lift_to = -2.6
	_lean_to = Vector3(1.86 + 0.05 * sin(_beat * 0.09), 0.0, 0.05 * sin(_clock * 0.05))
	_look_to = Vector3(0.1 * sin(_clock * 0.05), -0.1, 1.0).normalized()
	_jaw_to = 0.35
	for hand in _rig.hands:
		if not hand.busy:
			hand.goal = _body + Vector3(6.4 * hand.side, Hand.PALM, 6.0)
			hand.gain = 1.5 * _vigor
			hand.tilt_to = 0.05
			hand.curl_to = 0.1


func _wake(t: int) -> bool:
	if main._camera._leaving or not main._camera.shot.is_valid():
		_greeting = false
		_gleam = 1.0
		main.arena.silver(0, 0.0)
		return true
	var hero: Vector3 = main.player.position
	if t < TURNS.x:
		_muse()
		if t >= CRUSH - 14:
			_caress(_idol_face(), 0.8, lerpf(0.35, 1.35, smoothstep(CRUSH - 6.0, CRUSH + 3.0, t)))
		if t == CRUSH:
			_behead()
	else:
		var u := smoothstep(TURNS.x - 24.0, TURNS.y - 8.0, t)
		_rig.facing = TURNED * (1.0 - u)
		_gleam = smoothstep(OPENS, OPENS + 16.0, t)
		_look_to = ((main._camera.position if t < GLIDES.x else hero + Vector3.UP) - _rig.head.origin).normalized()
		_look = _look.slerp(_look_to, 0.2).normalized()
		for hand in _rig.hands:
			hand.goal = _rig.chest * Vector3(7.0 * hand.side, 2.6, 2.0)
	for asp in snakes():
		var since := t - NOTICE - asp.id * 5
		if since >= 0 and t < GLIDES.x + 30:
			asp.look = asp.look.slerp((main._camera.position - asp.pos).normalized(), 0.3).normalized()
			asp.goal += (hero - _rig.head.origin).normalized() * 2.4 * smoothstep(0.0, 8.0, since)
			asp.jaw = 0.5 if since < 12 else 0.2
			asp.gain = 2.2
			if since == 0 and asp.id % 3 == 0:
				main.sfx.play("hiss")
	if t == TURNS.x - 6:
		main.arena.silver(0, 1.0)
	if t == GLIDES.x:
		main.arena.silver(0, 0.0)
		main.sfx.play("scrape")
	if t >= GLIDES.x:
		var u := smoothstep(GLIDES.x, GLIDES.y, t)
		var bow := smoothstep(GLIDES.y - 16.0, GLIDES.y + 26.0, t)
		_fly(1.8 * sin(u * TAU) * (1.0 - u), lerpf(MUSING, hero.z - LOOMS - HOME.z, u))
		_forth_to = _forth
		_lift_to = lerpf(0.6, -1.9, bow)
		_lean_to = Vector3(lerpf(0.1, 1.22, bow) + 0.03 * sin(t * 0.09), 0.0, 0.14 * sin((t - GLIDES.y) * 0.05) * bow)
		_vigor = 1.5
		_jaw_to = 0.2 * bow
		for hand in _rig.hands:
			hand.goal = _rig.chest * Vector3(7.8 * hand.side, 5.5, 3.5) if bow < 0.05 else Vector3(_body.x + 6.4 * hand.side, Hand.PALM + 1.2 * (1.0 - bow), hero.z - 2.6)
			hand.gain = 1.4
			hand.tilt_to = lerpf(-0.4, 0.05, bow)
			hand.curl_to = 0.3 + 0.35 * maxf(sin(t * 0.3 + hand.side), 0.0) * bow
		for asp in snakes():
			var turn: float = 0.31 * ceilf(asp.id / 2.0) * signf(ASP_HOME[asp.id].x)
			asp.goal = asp.goal.lerp(_rig.head.origin + Vector3(sin(turn) * 8.6, cos(turn) * 7.6 + 1.2, -1.2) + Vector3(sin(t * 0.07 + asp.id), cos(t * 0.09 + asp.id), 0) * 0.4, bow)
			asp.look = asp.look.slerp((hero + Vector3.UP * 2.0 - asp.pos).normalized(), 0.25 * bow).normalized()
			asp.jaw = lerpf(asp.jaw, 0.9, 0.2 * smoothstep(OPENS - 10.0, OPENS, t))
			asp.gain = 1.8
		if t % 5 == 0 and u < 1.0:
			main.hazards.spray("step_dust", Build.flat(_tail_at(2 + t / 5 % 6)), 1.5)
	if t == GLIDES.y + 12:
		main.crash(Vector3(_body.x, 0, hero.z - 2.6), 1.6, "", 0.3, false)
	if t == OPENS:
		main.glint(eyes(), 9.0)
		main.sfx.play("glint")
	if t >= OPENS:
		_heat = maxf(_heat, 0.55 * smoothstep(OPENS, OPENS + 20.0, t))
		main.player.gust(eyes(), 0.1)
		if t % 9 == 0 and t < OPENS + 44:
			main.sfx.play("hiss")
	if t == OPENS + 62:
		main.curtain()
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
		main.sfx.stop("roar")
		main.surge(eyes())
		main.sfx.play("frost")
		main.sfx.play("hiss")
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
		var wild := _tremble(BLIND) if _dire else Vector3.ZERO
		beam.aim(eyes() + wild * 0.2, end + wild + Vector3.UP * (0.4 if hit.is_empty() else 2.4), half, power * (1.0 - 0.45 * absf(sin(_clock * 1.7) * sin(_clock * 0.61)) * float(_dire)))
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
		_lift_to = 1.3
		_lean_to = Vector3(-0.3 * smoothstep(0.0, 1.0, float(t) / tell), 0.35 * _aims[0].x, 0)
		_heat = maxf(_heat, float(t) / tell)
		_jaw_to = 0.3
		_spread_hands(float(t) / tell)
		if t == tell - GLINT_FRAMES:
			main.glint(eyes(), 11.0)
	elif t < tell + time:
		if t == tell:
			_beam()
			_kick(_aims[0], 0.1)
			main.sfx.play("beam")
			main.ignite(eyes(), Build.hue("stone"))
		_swing = lerpf(_swing if t > tell else 0.0, clampf(_aims[0].signed_angle_to(goal, Vector3.UP), -rate, rate), STARE_DRAG)
		_aims[0] = _aims[0].rotated(Vector3.UP, _swing).normalized()
		_heat = 1.0
		_vigor = 1.5
		_lean_to = Vector3(0.36 + 0.025 * sin(t * 1.9), 0.5 * _aims[0].x, 0.02 * sin(t * 1.3))
		_brace_hands()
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
	return t >= tell + time + _breather(72, 46)


func _spread_hands(part: float) -> void:
	for hand in _rig.hands:
		if hand.able():
			hand.goal = _rig.chest * Vector3((8.0 + 2.0 * part) * hand.side, 6.0 + 2.5 * part, 4.0)
			hand.tilt_to = -1.0
			hand.curl_to = 0.6


func _kick(way: Vector3, force: float) -> void:
	_sway += Vector3(-force, -0.4 * force * way.x, 0.3 * force * way.x)
	_surge -= force * 1.6


func _brace_hands() -> void:
	for hand in _rig.hands:
		if hand.able():
			hand.goal = _rig.chest * Vector3(7.6 * hand.side, 4.4, -0.6) + _tremble(0.12)
			hand.tilt_to = -0.5
			hand.curl_to = 0.9
			hand.gain = 1.8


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
		return t >= gap * turns + _breather(64, 40)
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
	_lift_to = 1.4 if beat < tell else 0.4
	if beat < tell:
		_spread_hands(float(beat) / tell)
		_lean_to = Vector3(-0.34 * smoothstep(0.0, 0.8, float(beat) / tell), 0, 0)
	else:
		_vigor = 1.8
		_brace_hands()
		_lean_to = Vector3(0.42, 0.03 * sin(t * 1.7), 0)
	if beat == tell - GLINT_FRAMES:
		main.glint(eyes(), 11.0)
	if beat == tell:
		_kick(_aims[1 + lanes / 2], 0.13)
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
		var gap := Build.flat(at - _tail_at(pivot))
		var lies := _rig.yaws[pivot]
		var behind := absf(wrapf(atan2(gap.x, gap.z) - lies, -PI, PI)) > BEHIND
		var near := absf(gap.length() - BEND * LINK * 0.7 - long * 0.5) < long * 0.5 - SLAM_HALF
		if near and not behind and _free(_lane_yaw(at, lies, pivot, lies), pivot, lies):
			return pivot
	return -1


func _ring_for(at: Vector3) -> int:
	for pivot in range(ARM_FROM, RING_FROM - 1, -1):
		var far := Build.flat(_tail_at(pivot) - at).length()
		if far > BEND * LINK + RING_TIGHT and (LINKS - pivot) * LINK > far + RING_LAP:
			return pivot
	return -1


func _arm_yaw(at: Vector3, near := _lies, pivot := _pivot) -> float:
	var gap := Build.flat(at - _tail_at(pivot))
	return near + wrapf(atan2(gap.x, gap.z) - near, -PI, PI)


func _lane_yaw(at: Vector3, near := _lies, pivot := _pivot, lies := _lies) -> float:
	var yaw := _arm_yaw(at, near, pivot)
	for i in 3:
		var gap := Build.flat(at - _reach(yaw, pivot, lies)[pivot + BEND])
		yaw += wrapf(atan2(gap.x, gap.z) - yaw, -PI, PI)
	return yaw


func _free(yaw: float, pivot := _pivot, lies := _lies) -> bool:
	return [yaw, move_toward(yaw, lies, APPROACH)].all(func(turn: float) -> bool:
		return Array(_reach(turn, pivot, lies).slice(pivot + 1)).all(func(spot: Vector3) -> bool: return Whip.room(spot) > ROOM))


func _held(yaw: float) -> float:
	yaw = clampf(yaw, _lies - WIDEST, _lies + WIDEST)
	for i in SHIFTS:
		for side: float in [-1.0, 1.0]:
			var other := yaw + side * i * SLAM_TURN
			if absf(other - _lies) <= WIDEST and _free(other):
				return other
	return yaw


func _follow(turn: float) -> void:
	var yaw := clampf(_swing + clampf(turn, -SLAM_TURN, SLAM_TURN), _lies - WIDEST, _lies + WIDEST)
	if _free(yaw):
		_swing = yaw


func _rehearse(hero: float, side: float, tell: int, gap: int) -> bool:
	_swing = side
	_arc = Vector2(clampf(hero - side * SWEEP_COCK, _lies - WIDEST, _lies + WIDEST), hero + side * SWEEP_PAST)
	_ghost = _whip.twin()
	_ghost.rest()
	_film.clear()
	for beat in gap:
		_sweep_frame(beat, tell)
		if beat > 0 and range(_pivot, LINKS + 1).any(func(i: int) -> bool: return _film[beat][i].distance_to(_film[beat - 1][i]) > SWEEP_MOST):
			_film.clear()
			return false
	return true


func _coil(time: float) -> Dictionary:
	return {time = time, handle = 0.15, wide = Vector2(0.6, 0.45) * time, curve = -1.5}


func _hurl(beat: int, tell: int) -> void:
	_pulse = clampf(float(beat - tell + HIPS) / HIPS, 0.0, 1.0) if beat <= tell else 0.0
	_vigor = 3.2 if beat > tell - HIPS else 1.4


func _sweep_frame(beat: int, tell: int) -> void:
	var s := beat - tell
	var led := _ghost.line.slice(0, _pivot + 1)
	if s < 0:
		var hold := smoothstep(0.0, tell, beat)
		var ways := _shape(_arc.x - 0.35 * _swing * smoothstep(-16.0, -1.0, s), -_swing * SWEEP_CURL * hold, Vector2(SWEEP_LIFT, 0) * hold, beat)
		led = _ghost.cast(led, ways, beat + 1, _coil(tell * 0.8))
	else:
		if s == 0:
			_ghost.rest()
		var time: float = SWEEP_CAST.time
		var ways := _shape(_arc.y - _swing * RECOIL * (1.0 - exp(-maxf(s - time, 0.0) / 9.0)), 0.0, Vector2(SWEEP_LIFT, 0) * maxf(1.0 - s / time, 0.0), beat)
		led = _ghost.cast(led, ways if s <= time else ways.slice(0, HELD), s, SWEEP_CAST)
	_ghost.step(led, AIR if s < SWEEP_CAST.time + 8.0 else 0.08, RUB)
	_film.append(_ghost.line.duplicate())


func _swept(from: int, to: int) -> Array[PackedVector2Array]:
	var all: Array[PackedVector2Array] = []
	for beat in range(from, to + 1):
		for path in _between(beat):
			all = Swathe.join(all, Swathe.trail(path, SWEEP_HALF + 0.3))
	return all


func _between(beat: int) -> Array[PackedVector3Array]:
	var paths: Array[PackedVector3Array] = []
	for part in 3:
		var path := PackedVector3Array()
		for i in range(_pivot, LINKS + 1):
			path.append(_film[beat - 1][i].lerp(_film[beat][i], (part + 1) / 3.0))
		paths.append(path)
	return paths


func _tail_hits(beat: int, title: String) -> void:
	for path in _between(beat):
		for i in path.size() - 1:
			main.trace(["pill", path[i], path[i + 1], SWEEP_HALF - main.Player.RADIUS])
			if main.near_line(main.player.position, Build.flat(path[i]), Build.flat(path[i + 1]), SWEEP_HALF):
				main.hit_point(main.player.position + (Build.flat(path[i]) - main.player.position).normalized() * 0.4, 1.0, title)


func _warn_swathe(at: Vector3, tell: int, stay: int, bright := 0.0) -> Swathe:
	var mark := Swathe.new(at, _swing, (_arc.x + _arc.y) * 0.5, bright)
	main.hazards._track("warning", mark, func(t: int, node: Node3D) -> bool:
		main.hazards._heat(node, t, tell)
		return t >= tell + stay)
	return mark


func _sweep(t: int) -> bool:
	var tell := 50 if _fury else 62
	var time := int(SWEEP_CAST.time)
	var across := time + (22 if _fury else 26)
	var gap := tell + across
	var turn := t / gap
	var beat := t % gap
	var turns := 2 if _fury else 1
	if t == 0:
		_grab_tail(_arm_for(main.player.position))
	_side_to = _body.x
	if turn >= turns:
		_film.clear()
		_drag = 0.12
		_lean_to = Vector3(0.2, 0.0, 0.0)
		return t - gap * turns >= 40
	if beat == 0:
		var hero := _held(_lane_yaw(main.player.position))
		var from := _arc.y if turn > 0 else _arm_yaw(_tail_at(LINKS))
		var side := 1.0 if hero > from else -1.0
		if not _rehearse(hero, side, tell, gap) and not _rehearse(hero, -side, tell, gap):
			return true
		_blow = Vector2i(t + tell, t + tell + across)
		_marks = [_warn_swathe(_tail_at(_pivot), tell, time + AFTER)] as Array[Node3D]
		_ribbon = _warn_swathe(_tail_at(_pivot), tell, time + AFTER, 1.0)
		main.sfx.play("groan")
	if beat == 1:
		_marks[0].lay(_swept(tell, tell + time + AFTER))
	_frame = beat
	_striking = beat >= tell
	_hurl(beat, tell)
	if beat < tell - HIPS:
		var hold := smoothstep(0.0, 1.0, float(beat) / tell)
		_lift_to = -0.9 * hold
		_lean_to = Vector3(0.28 * hold, -0.95 * _swing * hold, 0.2 * _swing * hold)
	elif beat < tell + time * 0.35:
		_lift_to = 0.5
		_lean_to = Vector3(0.3, 1.15 * _swing, -0.26 * _swing)
	else:
		_lean_to = Vector3(0.1, 0.35 * _swing, -0.05 * _swing)
	if beat == tell - GLINT_FRAMES:
		main.glint(_rig.blade.position, 9.0)
	if beat == tell - HIPS:
		main.sfx.play("scrape")
	if beat == tell + int(time * SWEEP_CAST.handle):
		main.sfx.play("swing_heavy")
	if beat >= tell - GLINT_FRAMES and is_instance_valid(_ribbon):
		_ribbon.lay(_swept(beat, beat))
	if beat < tell or beat > tell + time + AFTER:
		return false
	_tail_hits(beat, "Tail sweep")
	var line := _film[beat]
	for i in range(_pivot, LINKS):
		main.arena.smash(line[i], line[i + 1], 1.5)
	for stone: Node3D in main.hazards.boulders():
		if range(_pivot, LINKS).any(func(i: int) -> bool: return main.near_line(Build.flat(stone.position), Build.flat(line[i]), Build.flat(line[i + 1]), 2.6)):
			main.arena.fling(stone, _ahead(rng.randf_range(4.0, 22.0)))
	for i: int in [LINKS, LINKS - 3]:
		if line[i].y < 1.4 and _whip.speed[i].length() > SCRAPE:
			main.hazards.grind("tail %d" % i, line[i], 0.5 if i == LINKS else 1.2)
	if beat % 3 == 0:
		main.hazards.spray("drag_dust", Build.flat(line[_pivot + 4 + rng.randi() % 5]), 1.6, Color.WHITE, _whip.speed[LINKS] + Vector3.UP)
		main.street.crush(line[LINKS], 1.8)
		main.jolt(0.16)
	if beat == tell + time:
		_report(line[LINKS], line[LINKS] - line[LINKS - 2])
	return false


func _report(tip: Vector3, way: Vector3) -> void:
	way = way.normalized()
	var paint := Build.paint(Color(1.5, 1.45, 1.35, 0.7), true)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.1
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.cap_bottom = false
	var puff := Build.add(main.hazards, cone, paint, tip)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	main.hazards._track("bit", puff, func(t: int, node: Node3D) -> bool:
		var wide := 0.6 + 0.45 * t
		node.basis = Basis(Quaternion(Vector3.UP, way)).scaled_local(Vector3(wide, 1.2 + 0.3 * t, wide))
		paint.albedo_color.a = 0.7 * (1.0 - t / 8.0)
		return t >= 8)
	main.hazards.flash(tip, 8.0, Color("fff1c8"), main.hazards.STAR, 5)
	main.hazards.wave(tip, 8.0)
	main.sfx.play("zap")
	main.jolt(0.45)


func _slam(t: int) -> bool:
	var tell := 46 if _fury else 58
	var rest := 34 if _fury else 58
	var gap := tell + rest
	var turns := 2 if _fury else 1
	var turn := mini(t / gap, turns - 1)
	var beat := t - turn * gap
	_side_to = _body.x
	if beat == 0:
		_marks.clear()
		if t == 0:
			_grab_tail(_arm_for(_ahead(8.0)))
		_swing = _held(_lane_yaw(_ahead(8.0), _lies if t == 0 else _swing))
		_blow = Vector2i(t + tell - int(SLAM_CAST.time), t + tell)
	var strike := tell - int(SLAM_CAST.time)
	_drag = AIR
	_rub = RUB
	if beat < tell - TAIL_LOCK:
		if beat > 0:
			var off := Build.flat(_ahead(8.0) - _aims[0])
			if off.length() > SLAM_NEAR:
				_follow(wrapf(atan2(off.x, off.z) - _swing, -PI, PI) * 0.2)
		var path := _reach(_swing)
		_aims = [Build.flat(path[_pivot + BEND]), Build.flat(path[LINKS]) + Vector3(sin(_swing), 0, cos(_swing)) * 1.5]
		if beat == 0:
			_marks.append(main.hazards.warn_rake(_aims[0], _aims[1], SLAM_HALF, tell))
			main.sfx.play("groan")
		main.hazards.lay_rake(_marks[0], _aims[0], _aims[1], SLAM_HALF)
	_look_to = _toward(_aims[1])
	if beat == tell - GLINT_FRAMES:
		main.glint(_rig.blade.position, 9.0)
	if beat < strike:
		_load(_swing, beat, strike)
		return false
	_crash_down(_swing, beat - strike)
	if beat == tell:
		_land(_aims, SLAM_HALF, "Tail slam", 0.9)
		if _fury and turn == 1:
			main.hazards.ring(_aims[1].lerp(_aims[0], 0.25))
	return turn == turns - 1 and beat >= gap + 10


func _load(yaw: float, beat: int, time: int) -> void:
	if beat == 0:
		_whip.rest()
	var hold := smoothstep(0.0, time, beat)
	_cast = {ways = _shape(yaw, 0.0, SLAM_REAR + Vector2(0.25, 0.35) * smoothstep(time - 12.0, time, beat), beat), beat = beat + 1, plan = _coil(time * 0.8)}
	_hurl(beat, time)
	if beat < time - HIPS:
		_lift_to = 1.2 * hold
		_lean_to = Vector3(-0.42 * hold, -0.6 * sin(yaw) * hold, 0.2 * sin(yaw) * hold)
	else:
		_lift_to = -1.4
		_lean_to = Vector3(0.85, 0.5 * sin(yaw), 0.0)


func _crash_down(yaw: float, s: int) -> void:
	var time := int(SLAM_CAST.time)
	_striking = s <= time
	if s == 0:
		_whip.rest()
	if s == int(time * SLAM_CAST.handle):
		main.sfx.play("swing_heavy")
	var fall := 1.0 - pow(minf(float(s) / time, 1.0), 3.0)
	var ways := _shape(yaw, 0.0, Vector2(1.0, -0.4) * SLAM_ARCH * fall, s)
	_cast = {ways = ways if _striking else ways.slice(0, HELD), beat = s, plan = SLAM_CAST}
	if s == time + 1:
		for i in range(_pivot + HELD, LINKS + 1):
			_whip.speed[i] = Build.flat(_whip.speed[i]) * 0.3 + Vector3.UP * SLAM_HOP * (i - _pivot) / (LINKS - _pivot)
	_drag = AIR if s < time + 8 else 0.06
	_vigor = 3.0 if s < time else 1.0
	if s < time * 0.4:
		_lift_to = -1.4
		_lean_to = Vector3(0.85, 0.5 * sin(yaw), 0.0)
	else:
		var settle := exp(-maxf(s - time - 8.0, 0.0) / 14.0)
		_lift_to = -0.6 * settle
		_lean_to = Vector3(0.14 + 0.2 * settle, 0.25 * sin(yaw) * settle, 0.0)


func _land(lane: Array[Vector3], half: float, title: String, power: float) -> void:
	main.hit_lane(lane[0].move_toward(lane[1], half), lane[1].move_toward(lane[0], half), half - 0.35, title)
	var way := (lane[1] - lane[0]).normalized()
	for i in 4:
		main.crash(lane[0].lerp(lane[1], (i + 1) / 4.0) - way * 1.5 * float(i == 3), 2.0, "", power if i == 3 else power * 0.5, false)
	var tip := lane[1] - way * 1.5 + Vector3.UP * 0.4
	main.hazards.scar("split", lane[0].lerp(lane[1], 0.5), way, lane[0].distance_to(lane[1]) * 0.5)
	main.hazards.impact(tip, 1.2, way + Vector3.UP * 0.6)
	_report(tip, way)
	for i in 6:
		main.hazards.spray("step_dust", lane[0].lerp(lane[1], (i + 0.5) / 6.0), 2.0)
	main.arena.smash(lane[0], lane[1], 1.2)
	main.arena.pound(lane[0], lane[1])
	main.sfx.play("land")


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
	var spot := Build.flat(_laid[_pivot])
	for i in range(_pivot, first):
		spot += Vector3(sin(_yaw_goal[i]), 0, cos(_yaw_goal[i])) * LINK
	return spot + side


func _haul(share: float, along: float, most: float) -> void:
	_drag = 0.06
	var spot := _laid[_pivot]
	for i in range(_pivot, LINKS):
		spot += Rig.way(_yaw_goal[i], _pitch_goal[i]) * LINK
		spot.y = maxf(spot.y, Whip.thick(i + 1))
		_whip.steer(i + 1, spot, 6.0, share * smoothstep(0.0, 6.0, along - (i - _pivot)), most)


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
		_haul(0.2, t * 0.4, 1.4)
		if t % 7 == 0:
			main.hazards.spray("step_dust", Build.flat(_tail_at(8 + rng.randi() % 12)), 1.6)
		if t == tell - GLINT_FRAMES:
			main.glint(_aims[0] + Vector3.UP * 3.0, 9.0)
		return false
	_ring = lerpf(_ring, RING_TIGHT, 0.4)
	_wrap(_aims[0], _ring)
	_haul(0.6, INF, 2.6)
	if t == tell:
		var around := range(_pivot + BEND, LINKS + 1).any(func(i: int) -> bool: return Build.flat(_tail_at(i) - _aims[0]).length() < RING_RADIUS + 2.0)
		main.crash(_aims[0], RING_RADIUS - 0.6, "Constriction" if _caught and around else "", 0.9, false)
		main.arena.smash(_aims[0], _aims[0] + Vector3(0.1, 0, 0), 3.0)
		main.sfx.play("bite")
	return t >= tell + _breather(40, 24)


func _claw_spot(hand: Hand) -> Vector3:
	var top := hand.shoulder(_rig.chest)
	var root := Build.flat(top)
	var far := sqrt(maxf(Hand.REACH * Hand.REACH - pow(top.y - Hand.PALM, 2.0), 9.0)) + 1.4
	var spot := root + (_ahead(5.0) - root).limit_length(far)
	spot.x = _body.x + hand.side * maxf((spot.x - _body.x) * hand.side, -2.0)
	spot.z = maxf(spot.z, _body.z + CLAW_LEAST)
	return main.clamp_to_street(spot, 0.5)


func _claw(t: int) -> bool:
	var tell := 36 if _fury else 44
	var gap := 24 if _fury else 30
	var able := _rig.hands.filter(func(h: Hand) -> bool: return h.able())
	var hits := 4 if _fury else 3
	_forth_to = maxf(_forth_to, _base + 4.5)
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
		_strike_hand(hand, i, beat, tell, i > 0 and _paws[i - 1] == hand and beat < tell - gap + CLAW_HOLD)
	return t >= gap * (hits - 1) + tell + _breather(52, 30)


func _paw(i: int) -> Hand:
	var aside: float = main.player.position.x - _body.x
	var side := signf(aside) if absf(aside) > CLAW_SIDE else _swing * (1.0 if i % 2 == 0 else -1.0)
	for turn: float in [side, -side]:
		var hand: Hand = _rig.hands[int(turn > 0.0)]
		if hand.able():
			return hand
	return null


func _strike_hand(hand: Hand, i: int, beat: int, tell: int, held: bool) -> void:
	if beat == tell - LOCK:
		_blow = Vector2i(_t + LOCK - CLAW_STRIKE, _t + LOCK)
	if beat < tell - LOCK:
		_aims[i] = _claw_spot(hand)
		_marks[i].position = _aims[i] + Vector3.UP * _marks[i].position.y
	if held:
		return
	hand.busy = true
	hand.resting = beat > tell
	var down := _aims[i] + Vector3(-0.4 * hand.side, Hand.PALM, -1.6)
	if beat < tell - CLAW_STRIKE:
		var hold := smoothstep(0.2, 0.9, float(beat) / tell)
		hand.goal = _rig.chest * Vector3(8.8 * hand.side, 12.0 + 3.0 * hold, 1.5) + _tremble(0.2 * hold)
		hand.gain = 2.0
		hand.curl_to = -0.35
		hand.tilt_to = -1.25
		_lean_to += Vector3(-0.26, 0.42 * hand.side, 0.06 * hand.side) * hold
		_heat = maxf(_heat, 0.4 * hold)
		if beat == tell - GLINT_FRAMES:
			main.glint(hand.palm(), 7.0)
	elif beat <= tell:
		if beat == tell - CLAW_STRIKE:
			hand.from = hand.pos
			main.sfx.play("swing_heavy")
		_vigor = 3.0
		_lean_to += Vector3(0.42, -0.24 * hand.side, -0.2 * hand.side)
		hand.driven = true
		hand.pos = hand.from.bezier_interpolate(hand.from + Vector3(0, -1.0, 4.0), down + Vector3(0, 2.0, 1.0), down, pow((beat - tell + CLAW_STRIKE + 1.0) / (CLAW_STRIKE + 1.0), 2.4))
		hand.curl_to = 0.5
		hand.tilt_to = 0.0
		hand.tilt = lerpf(hand.tilt, 0.0, 0.35)
		if beat == tell:
			main.crash(_aims[i], CLAW_RADIUS, "Claw strike", 0.8, false)
			main.arena.smash(_aims[i], _aims[i] + Vector3(0.1, 0, 0), 1.6)
	else:
		var drag := smoothstep(0.0, CLAW_RAKE, beat - tell)
		hand.goal = down + Vector3(-1.8 * hand.side, 0, -3.4) * drag
		hand.gain = 2.6
		hand.curl_to = 0.7
		_lean_to += Vector3(0.34, -0.2 * hand.side, -0.16 * hand.side) * (1.0 - drag)
		if beat < tell + CLAW_RAKE and hand.pos.y < Hand.PALM + 0.5:
			for k in 3:
				main.hazards.grind("claw %d %d" % [hand.side, k], hand.palm() + Vector3((k - 1) * 0.75, 0, 0.6), 0.34)


func _scream(t: int) -> bool:
	var tell := 46
	var start := 38
	var waves := 5 if _fury else 4
	var gap := 20 if _fury else 26
	var pulse := exp(-((t - start) % gap) / 7.0) if t >= start else 1.0
	_vigor = 1.0 if t < start - 8 else 2.2
	_lean_to = Vector3(-0.36 * smoothstep(0.0, 1.0, t / 24.0) if t < start - 8 else 0.62 + 0.14 * pulse, 0.03 * sin(t * 1.4), 0)
	_lift_to = 1.2 if t < start - 8 else -0.6
	_look_to = Vector3(0, 0.15 if t < start - 8 else 0.05, 1).normalized()
	_jaw_to = 0.1 if t < start - 8 else 0.95
	_heat = maxf(_heat, 0.6 * smoothstep(0.0, start, t))
	for hand in _rig.hands:
		if hand.able():
			hand.goal = _rig.chest * (Vector3(3.0 * hand.side, 8.0, 5.0) if t < start - 8 else Vector3(9.0 * hand.side, 8.0, -1.0))
			hand.tilt_to = -1.3
			hand.gain = 1.7
	if t == 0:
		main.sfx.play("stoke")
	if t == start - 8:
		main.roar(eyes())
		main.sfx.stop("roar")
		main.sfx.play("frost")
		main.sfx.play("hiss")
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
	var rest := _breather(70, 48)
	if t == 0:
		_blow = Vector2i(tell, tell + dash + BITE_LATE)
		_marks.clear()
		_marks.append(main.hazards.warn_rake(_body, _body + Vector3(0, 0, 10), LUNGE_HALF, tell, "warning", dash + BITE_LATE))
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
		var load := smoothstep(0.2, 0.9, hold)
		_forth_to = _base - 3.0 * load
		_side_to = _body.x
		_lift_to = 0.9 * smoothstep(0.0, 0.4, hold) - 3.0 * load
		_lean_to = Vector3(-0.5 * load, -0.4 * _aims[2].x * load, 0)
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
		_from = Vector3(_body.x, 0, _forth)
	if t < tell + dash + rest:
		_bow()
		_look_to = Vector3(_aims[2].x * 0.5, 0.05, 1.0).normalized()
		_forth_to = clampf(goal.z - HOME.z, 0.0, LUNGE_LONG)
		_side_to = clampf(goal.x, -ASIDE, ASIDE)
	if t < tell + dash:
		var u := pow(float(t - tell + 1) / dash, 1.9)
		_fly(lerpf(_from.x, _side_to, u), lerpf(_from.z, _forth_to, u))
		_vigor = 3.4
		_jaw_to = 1.0
		main.jolt(0.3)
	if t >= tell and t < tell + dash + BITE_LATE:
		var nose := Geometry3D.get_closest_point_to_segment(Build.flat(_rig.face(Rig.EYES)), _aims[0].move_toward(_aims[1], LUNGE_HALF), _aims[1].move_toward(_aims[0], LUNGE_HALF))
		main.hit_point(nose, LUNGE_HALF - 0.3, "Serpent lunge")
		main.street.crush(nose, 2.4)
		main.hazards.spray("drag_dust", nose, 1.6)
	if t == tell + dash:
		main.crash(_aims[1] - _aims[2] * 2.5, 2.4, "", 0.9, false)
		main.arena.smash(_aims[0], _aims[1], 1.4)
		main.sfx.play("bite")
		_surge = minf(_surge, 0.9)
		if _fury:
			main.hazards.ring(_aims[1] - _aims[2] * 2.5, 8)
	if t > tell + dash and t < tell + dash + SKID:
		_drag_hands()
	return t >= tell + dash + rest


func _drag_hands() -> void:
	for hand in _rig.hands:
		if hand.pos.y < Hand.PALM + 0.5:
			for k in 3:
				main.hazards.grind("claw %d %d" % [hand.side, k], hand.palm() + Vector3((k - 1) * 0.75, 0, 0.6), 0.34)


func _gouge(t: int, side: float) -> float:
	var pull := 0.0
	for tear: Array in GOUGES:
		if tear[1] == side or tear[1] == 0.0:
			var gone: float = t - tear[0]
			if gone >= 0.0 and gone < 12.0:
				pull = maxf(pull, tear[2] * (gone / 3.0 if gone < 3.0 else 1.0 - smoothstep(4.0, 12.0, gone)))
	return pull


func _hook(hand: Hand, pull: float) -> void:
	var fingers := Vector3(-0.84 * hand.side, 0.26 - 0.3 * pull, -0.4).normalized()
	var back := Vector3(0.3 * hand.side, 0.3, 1.0).slide(fingers).normalized()
	var face := _rig.head.basis.orthonormalized()
	hand.grip = face * Basis(back.cross(fingers), back, fingers)
	hand.hook_to = 1.0
	hand.goal = _rig.face(Vector3((0.62 + 0.16 * pull) * hand.side, 1.9 - 0.85 * pull, 1.6 + 0.1 * pull)) + face * (back * CLAW_OUT - fingers * CLAW_LONG)
	hand.curl_to = 0.75 + 0.35 * pull
	hand.gain = 5.0


func _despair(t: int) -> bool:
	_side_to = _body.x
	if t == 0:
		main.hazards.clear(LIVE + HAIR_LIVE + ["ring", "pool"])
		_hush()
		main._camera.shot = main.cinema.despair
		main.sfx.play("groan")
	var rise := smoothstep(RIP + 8.0, RIP + 20.0, t)
	var left := _gouge(t, -1.0)
	var right := _gouge(t, 1.0)
	var pain := smoothstep(14.0, 60.0, t)
	var clawing := t >= 12 and t < RIP
	_vigor = 2.6
	_lift_to = lerpf(-1.6 - 0.8 * maxf(left, right), 1.6, rise)
	_lean_to = Vector3(lerpf(0.5 + 0.35 * maxf(left, right), -0.3, rise), 0.35 * (right - left) + 0.05 * sin(t * 1.9) * pain * (1.0 - rise), 0.3 * (left - right) + 0.05 * sin(t * 2.3) * pain * (1.0 - rise))
	_look_to = Vector3(0.7 * (left - right) + 0.2 * sin(t * 0.37) * pain * (1.0 - rise), lerpf(-0.12 + 0.5 * minf(left, right), 0.05, rise), 1.0).normalized()
	if t < 12:
		_lean_to.x = -0.3
		_look_to = Vector3(0.0, 0.3, 1.0).normalized()
	_look = _look.slerp(_look_to, 0.2).normalized()
	_jaw_to = 0.95 if t >= RIP + 10 else 0.25 + 0.6 * maxf(left, right) + 0.12 * sin(t * 1.1)
	_heat = maxf(_heat, 0.75 * pain * (1.0 - smoothstep(RIP, RIP + 6.0, t)))
	for hand in _rig.hands:
		if clawing:
			_hook(hand, right if hand.side > 0.0 else left)
		else:
			hand.goal = _rig.chest * (Vector3(9.2 * hand.side, 12.6, 3.4) if t < 12 or t >= RIP + 10 else Vector3(10.2 * hand.side, 8.6, 6.5)) + _tremble(0.18 * rise)
			hand.gain = 4.0 if t < RIP + 10 else 2.0
			hand.tilt_to = -0.9 if t < RIP + 10 else -1.35
			hand.curl_to = 0.5 if t < RIP + 10 else 0.2 + 0.2 * sin(t * 0.7)
	for tear: Array in GOUGES:
		if t == tear[0]:
			var from := _rig.face(Vector3(0.7 * tear[1], 1.9, 2.0))
			main.sfx.play("scrape")
			main.sfx.play("bite")
			main.hazards.spray("chips", from, 0.9, BLOOD, Vector3(tear[1], 0.3, 0.6))
			main.jolt(0.18)
			_bleed = maxf(_bleed, 0.05)
	for asp in snakes():
		asp.jaw = 0.4 + 0.55 * maxf(rise, maxf(left, right))
		asp.goal += (asp.pos - _rig.head.origin).normalized() * (2.4 * rise - 1.4 * float(clawing)) + Vector3(sin(t * 0.43 + asp.id * 1.7), sin(t * 0.61 + asp.id * 2.3), cos(t * 0.52 + asp.id)) * 1.7 * pain * (1.0 - rise)
		asp.look = asp.look.slerp((asp.pos - _rig.head.origin + _tremble(4.0)).normalized(), 0.35 * (1.0 - rise)).normalized()
		asp.gain = 2.4
	if t == RIP:
		_dire = true
		main.sfx.play("shatter")
		main.sfx.play("hiss")
		main.freeze = maxi(main.freeze, 8)
		main.jolt(0.5)
		for side: float in [-1.0, 1.0]:
			var from := _rig.face(Vector3(0.7 * side, 1.95, 2.0))
			main.hazards.spray("sparks", from, 1.2, BLOOD, Vector3(side, 0.35, 0.5))
			main.hazards.spray("chips", from, 2.0, BLOOD, Vector3(side, 0.4, 0.5))
	if t > RIP and t % 9 == 0:
		main.hazards.spray("chips", _rig.face(Vector3(0.6 * (1.0 if t % 2 else -1.0), 0.8, 2.0)), 0.5, BLOOD, Vector3.DOWN)
	if t == RIP + 14:
		main.despair(_rig.chest * Vector3(0, 6.5, 2.0))
		main.sfx.play("wail")
		main.sfx.play("cry")
		main.arena.restock(3)
	if t >= RIP + 14 and t < RIP + 66 and t % 9 == 0:
		main.hazards.wave(eyes(), 20.0, Build.hue("stone"))
		main.hazards.spray("drag_dust", _spot + Vector3(0, 0, 3), 2.0)
	if t == RIP + 62:
		main.curtain()
	if t < RIP + 118:
		return false
	_chain = 0
	return true


func _pant(t: int) -> bool:
	_bow()
	_lift_to = -3.4
	_lean_to.x = 1.7 + 0.14 * sin(t * 0.19)
	_jaw_to = 0.45 + 0.3 * sin(t * 0.19)
	if t % 33 == 5:
		main.sfx.play("hiss")
		main.hazards.spray("step_dust", _rig.head.origin * Vector3(1, 0, 1), 1.4)
	return t >= TIRED


func _crack(t: int) -> bool:
	_side_to = _body.x
	if t == 0:
		_marks.clear()
		_aims.clear()
		_grab_tail(_arm_for(_ahead(8.0)))
		_arc.x = 1.0 if rng.randf() < 0.5 else -1.0
		main.sfx.play("groan")
	var i := clampi((t - CRACK_TELL + CRACK_GAP - 1 - CRACK_REST) / CRACK_GAP, 0, CRACKS.size() - 1)
	var left := CRACK_TELL + i * CRACK_GAP - t
	var span := int(SLAM_CAST.time)
	var show := CRACK_TELL if i == 0 else CRACK_GAP - 1 - CRACK_REST
	if left == show:
		_blow = Vector2i(t + left - span, t + left)
		_swing = _held(_lane_yaw(_ahead(8.0)) + CRACKS[i] * _arc.x)
		_marks.append(main.hazards.warn_rake(Vector3.ZERO, Vector3.BACK, CRACK_HALF, left))
		_aims.resize(2)
	if left > TAIL_LOCK or left == show:
		var off := Build.flat(_ahead(8.0) - (_aims[0] if left < show or i > 0 else _tail_at(_pivot)))
		var want := _swing + wrapf(atan2(off.x, off.z) + CRACKS[i] * _arc.x - _swing, -PI, PI)
		_follow(want - _swing)
		var path := _reach(_swing)
		_aims[0] = Build.flat(path[_pivot + BEND])
		_aims[1] = Build.flat(path[LINKS]) + Vector3(sin(_swing), 0, cos(_swing)) * 1.5
		main.hazards.lay_rake(_marks[-1], _aims[0], _aims[1], CRACK_HALF)
	_drag = AIR
	_rub = RUB
	_look_to = _toward(_aims[1])
	if left == GLINT_FRAMES:
		main.glint(_rig.blade.position, 9.0)
	if left > span:
		_load(_swing, show - left, show - span)
		return false
	_crash_down(_swing, span - left)
	if left == 0:
		_land(_aims, CRACK_HALF, "Tail crack", 0.6 + 0.15 * i)
	return left < -26


func _glare(t: int) -> bool:
	var tell := 46
	var time := 132
	var from := Build.flat(_rig.head.origin)
	if t == 0:
		_lie_down()
		_slither.face()
		_swing = 1.0 if main.player.position.x > _body.x else -1.0
		_aims = [Build.flat(_ahead(4.0) - from).normalized().rotated(Vector3.UP, -0.5 * _swing)]
		_marks.clear()
		_mark_lane(from + _aims[0] * STARE_ROOT, _aims[0], STARE_HALF, tell, 0)
		_goal = Vector3(-ASIDE * signf(_body.x + 0.01), 0, _body.z)
		_run = 0.0
		_arc.x = 0.0
		main.sfx.play("stoke")
	if t < tell:
		main.hazards.lay_rake(_marks[0], from + _aims[0] * STARE_ROOT, _edge(from, _aims[0]) + _aims[0] * STARE_HALF, STARE_HALF)
		_lift_to = 1.4
		_lean_to = Vector3(-0.34 * float(t) / tell, 0.4 * _aims[0].x, 0)
		_heat = maxf(_heat, float(t) / tell)
		_brace_hands()
		if t == tell - GLINT_FRAMES:
			main.glint(eyes(), 11.0)
	elif t < tell + time:
		if t == tell:
			_beam()
			_kick(_aims[0], 0.12)
			main.sfx.play("beam")
			main.ignite(eyes(), Build.hue("stone"))
		var rate := 0.0 if t < tell + GLARE_STILL or main.player.ills.has("stone") else GLARE_RATE
		var goal := Build.flat(main.player.position - from).normalized()
		_arc.x = lerpf(_arc.x, clampf(_aims[0].signed_angle_to(goal, Vector3.UP), -rate, rate), STARE_DRAG)
		_aims[0] = _aims[0].rotated(Vector3.UP, _arc.x).normalized()
		_slide_on(GLARE_SLIDE)
		_heat = 1.0
		_vigor = 1.5
		_jaw_to = 0.8
		_lean_to = Vector3(0.38 + 0.03 * sin(t * 1.9), 0.55 * _aims[0].x, -0.5 * _pace.x)
		_brace_hands()
		if _shine(_beams[0], Build.flat(_rig.head.origin), _aims[0], STARE_HALF, clampf((tell + time - t) / 8.0, 0.0, 1.0)):
			return false
	else:
		_bow()
	if t < tell + time:
		_look_to = (_aims[0] + Vector3.DOWN * 0.3 + Vector3(0.22 * sin(t * 0.9), 0.12 * sin(t * 1.6), 0)).normalized()
		_look = _look.slerp(_look_to, 0.35).normalized()
	return t >= tell + time + GASP


func _slide_on(most: float) -> void:
	var from := Build.flat(_body)
	if from.distance_to(_goal) < 4.0:
		_goal.x = -_goal.x
	_run = minf(_run + PUSH * 0.5, most)
	var spot := _slither.swim(from, _goal, _run)
	_fly(clampf(spot.x, ROAM.position.x, ROAM.end.x), clampf(spot.z, ROAM.position.y, maxf(_base + HOME.z + GLARE_DEEP, from.z)) - HOME.z)
	_side_to = _body.x
	_forth_to = _forth
	_base = _forth


func _pounce(t: int) -> bool:
	var tell := 50
	_dry = _clock + DRY
	if t == 0:
		if _hair.is_valid() and _hair.get_method() == "_drip":
			_calm()
		_lie_down()
		_base = _forth
		_blow = Vector2i(tell - POUNCE_LEAP, tell)
		_aims = [_ahead(6.0)]
		_marks = [main.hazards.warn_circle(_aims[0], POUNCE_RADIUS, tell)] as Array[Node3D]
		main.sfx.play("hiss")
	if t < tell - LOCK:
		var spot := _ahead(6.0)
		_aims[0] = main.clamp_to_street(Vector3(clampf(spot.x, maxf(_body.x - 13.0, -POUNCE_WIDE), minf(_body.x + 13.0, POUNCE_WIDE)), 0, minf(spot.z, POUNCE_LONG)), 1.0)
		_marks[0].position = _aims[0] + Vector3.UP * _marks[0].position.y
	_look_to = _toward(_aims[0])
	_side_to = _body.x
	if t < tell - POUNCE_LEAP:
		var hold := float(t) / (tell - POUNCE_LEAP)
		var load := smoothstep(0.0, 0.45, hold) * (1.0 - smoothstep(0.45, 0.8, hold))
		_forth_to = _base - 2.6 * smoothstep(0.1, 0.8, hold)
		_lift_to = 3.0 * smoothstep(0.4, 0.9, hold) - 2.6 * load
		_lean_to = Vector3(0.5 * load - 0.55 * smoothstep(0.45, 0.95, hold), 0, 0)
		_jaw_to = hold
		_heat = maxf(_heat, 0.7 * hold)
		for hand in _rig.hands:
			if hand.able():
				hand.goal = _rig.chest * Vector3(lerpf(7.0, 6.2, hold) * hand.side, lerpf(5.0, 17.0, smoothstep(0.35, 0.95, hold)), lerpf(4.0, 1.0, hold)) + _tremble(0.15 * hold)
				hand.gain = 2.0
				hand.tilt_to = -1.4
				hand.curl_to = -0.3
		if t == tell - GLINT_FRAMES:
			main.glint(eyes(), 11.0)
		return false
	if t == tell - POUNCE_LEAP:
		_from = Vector3(_body.x, 0, _forth)
		main.sfx.play("swing_heavy")
		main.sfx.play("cry")
		for hand in _rig.hands:
			hand.from = hand.pos
	var goal := Vector3(clampf(_aims[0].x, -ASIDE, ASIDE), 0, clampf(_aims[0].z - 10.5 - HOME.z, 0.0, LUNGE_LONG))
	_bow()
	_lift_to = POUNCE_LIFT
	_lean_to.x = lerpf(POUNCE_LEAN.x, POUNCE_LEAN.y, smoothstep(tell + 4.0, tell + 26.0, t)) if t > tell else 1.6
	_look_to.y = POUNCE_LOOK
	for asp in _rig.asps:
		if not asp.busy:
			asp.goal = _rig.head.origin + Vector3(ASP_HOME[asp.id].x * 1.25, 7.0 - 0.5 * absf(ASP_HOME[asp.id].x), -1.0)
			asp.look = asp.look.slerp((asp.goal - _rig.head.origin + Vector3(0, 0, 6.0)).normalized(), 0.2)
	_forth_to = goal.z
	_side_to = goal.x
	if t <= tell:
		var u := pow((t - tell + POUNCE_LEAP + 1.0) / (POUNCE_LEAP + 1.0), 1.8)
		_vigor = 3.6
		_fly(lerpf(_from.x, goal.x, u), lerpf(_from.z, goal.z, u))
		_jaw_to = 1.0
		for hand in _rig.hands:
			if not hand.able():
				continue
			var down := _aims[0] + Vector3(3.0 * hand.side, Hand.PALM, -1.6)
			hand.driven = true
			hand.busy = true
			hand.pos = hand.from.bezier_interpolate(hand.from + Vector3(0, 3.0, 5.0), down + Vector3(0, 7.0, 0), down, u)
			hand.curl_to = 0.3
			hand.tilt_to = 0.0
			hand.tilt = lerpf(hand.tilt, 0.0, 0.3)
		if t == tell:
			_surge = minf(_surge, 0.8)
			main.landing(_aims[0], POUNCE_RADIUS, "Gorgon pounce")
			main.arena.smash(_aims[0], _aims[0] + Vector3(0.1, 0, 0), POUNCE_RADIUS - 1.0)
			main.sfx.play("bite")
		return false
	for hand in _rig.hands:
		hand.busy = false
		hand.resting = true
	if t > tell + 4 and _rig.hands[1].able():
		_rig.hands[1].goal = _rig.chest * POUNCE_WING
		_rig.hands[1].tilt_to = -1.2
		_rig.hands[1].curl_to = 0.5
	if t < tell + SKID:
		_drag_hands()
	return t >= tell + 40


func _clear_view() -> void:
	var hidden := _doing(TAIL)
	if hidden and _hair.is_valid() and String(_hair.get_method()) in VENOMOUS:
		_calm()
		_hair_pause = 1
	_faint = move_toward(_faint, FAINT if hidden else 0.0, 0.05)
	for pool: Node3D in main.hazards.pools("", _body, main.area.size.x):
		for sheet: MeshInstance3D in pool.find_children("*", "MeshInstance3D", false, false):
			sheet.material_override.set_shader_parameter("faint", _faint)


func _tick_hair() -> void:
	if snakes().is_empty():
		return
	if not _hair.is_valid():
		if main.hazards.count("pool") > 0 or _attack.is_valid() and String(_attack.get_method()) in QUIET:
			return
		_hair_pause -= 1
		if _hair_pause <= 0:
			var open := func(title: String) -> bool: return title != "drip" or _clock >= _dry
			if not _hair_bag.any(open):
				_hair_bag.assign(HAIR_BAG)
			var ready := _hair_bag.filter(open)
			var title: String = ready[rng.randi() % ready.size()]
			_hair_bag.erase(title)
			_hair_fury = furious()
			_hair = {volley = _volley, lash = _lash, drip = _drip}[title]
			_hair_t = 0
			_team.clear()
			_hair_marks.clear()
		return
	if _hair.call(_hair_t):
		_calm()
		_hair_pause = 1 if _dire else HAIR_PAUSE.y if _hair_fury else HAIR_PAUSE.x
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


func _spit(asp: Asp, left: int, way: Vector3) -> void:
	if left > 0 and left < SPIT_LOAD:
		asp.goal -= way * 1.7 * (1.0 - float(left) / SPIT_LOAD)
		asp.swell_to = 1.35
	elif left == 0:
		asp.speed += way * 1.5
		asp.swell_to = 1.0
	elif left == -3:
		asp.speed -= way * 1.3 + Vector3.DOWN * 0.3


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
	for i in shots:
		var one: Asp = alive[i * 3 % alive.size()]
		_spit(one, start + i * gap - t, one.look)
	if t >= start and (t - start) % gap == 0 and (t - start) / gap < shots:
		var asp: Asp = alive[((t - start) / gap * 3) % alive.size()]
		if asp.mouth().distance_to(main.player.position) > VENOM_LEAST:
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
		asp.curls = beat >= tell - LASH_CURL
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
	elif beat == tell + 9:
		asp.speed = Vector3(0, 0.9, -1.1)
	else:
		asp.busy = false
		asp.swell_to = 1.0


func _drip(t: int) -> bool:
	var gap := 12
	var start := 26
	_hair_heat = maxf(_hair_heat, minf(float(t) / start, 1.0))
	for asp in snakes():
		_rear(asp, main.player.position + Vector3.UP * 14.0, 0.8)
	for i in GLOBS:
		var one: Asp = snakes()[(i * 4) % snakes().size()]
		_spit(one, start + i * gap - t, one.look)
	if t >= start and (t - start) % gap == 0 and (t - start) / gap < GLOBS:
		var i := (t - start) / gap
		var asp: Asp = snakes()[(i * 4) % snakes().size()]
		var off := Vector3.ZERO if i == 0 else Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 6.0
		main.hazards.glob(asp.mouth(), main.clamp_to_street(_ahead(16.0) + off, 1.0), 46, "acid" if i % 2 == 0 else "poison", 3.4, DRIP_LIFE)
		main.sfx.play("spit")
	return t >= start + gap * GLOBS + 20
