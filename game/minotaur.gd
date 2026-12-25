extends "res://minotaur_moves.gd"

const BAG := ["cleave", "charge", "whirl", "throw", "stomp", "hurl", "charge", "gore", "smash"]
const PAUSE := Vector2i(3, 1)
const RETREAT := 34
const LAST_BAG := ["flurry", "leap", "rush", "gore", "flurry", "leap", "stomp", "rush"]
const LAST_PAUSE := 1
const CHAIN := 5
const HASTE := 4
const QUICK := 0.22
const SLIDING := 0.36
const CALM_DEEDS := ["_despair", "_gasp", "_stuck", "_reel", "_roar"]
const DOUSED := ["warning", "stray", "splat", "fire", "glob", "blast", "rock", "topple", "ring", "rend"]
const DESPAIR := {still = 34, rise = 66, lift = 84, crack = 94, snap = 102, roar = LAST_ROAR, curtain = 122, fall = 150, drop = 160, end = 182}
const PLASTER := 24.0
const RUSH_RUNS := 3
const RUSH_TELL := Vector2i(46, 31)
const RUSH_TOP := 1.15
const RUSH_AHEAD := 22.0
const RUSH_TURN := 0.028
const RUSH_LOCK := 9
const PAST := 6.0
const RUSH_NEAR := 11.0
const RUN_ROOM := Rect2(-16.0, -11.0, 32.0, 14.5)
const LOPE := 20.0
const GROUNDED := 0.42
const HOOF_FALL := {left_hand = 0.0, right_hand = 0.12, left_hoof = 0.5, right_hoof = 0.62}
const FLURRY := {hits = 6, tell = 36, gap = 27, rest = 16}
const LEAP := {crouch = 34, again = 24, air = 24, rest = 22, stay = 20}
const LEAPS := 2
const LEAP_RADIUS := 7.0
const LEAP_HIGH := 7.5
const LEAP_SHORT := 9.0
const LEAP_CRACK := 34.0
const GASP := 84

var _bag: Array[String] = []
var _haste := false
var _beats := 0
var _opened := false
var _tracks := {}
var _strides := 0
var _jumped := Vector3.ZERO
var _lands := Vector3.ZERO
var _astray := Vector3.INF


func hasty() -> bool:
	return _haste


func tick() -> void:
	if fallen >= FALL_FRAMES:
		return
	_haste = false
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
		_haste = _dire and _clock % HASTE == 0 and _attack.is_valid() and _t > 1 and _pace < QUICK and _speed.length() < SLIDING and not _doing(CALM_DEEDS)
		if _haste:
			_tick_attack()
	_settle()


func _tick_attack() -> void:
	if not _attack.is_valid():
		_stalk()
		_pause = mini(_pause, 1) - 1 if desperate() and not _dire else _pause - 1
		if _pause <= 0:
			_choose()
		return
	if _attack.call(_t):
		_stop()
		_pause = LAST_PAUSE if _dire else RETREAT if _in_front() and _has_room_behind() else PAUSE.y if _fury else PAUSE.x
	_t += 1


func _stalk() -> void:
	var hero: Vector3 = main.player.position
	_turn_to(hero)
	var from := Build.flat(frame.at - hero)
	from = Vector3(from.x * 0.7, 0, minf(from.z, -4.0)).normalized()
	var limp := 0.6 if parts.hooves <= 0.0 else 1.0
	_walk_to(_inside(hero + from * KEEP), WALK * limp * (3.0 if _in_front() else 2.2 if _dire else 1.35 if _fury else 1.0))


func _choose() -> void:
	_fury = furious()
	_t = 0
	_marks.clear()
	if desperate() and not _dire:
		_attack = _despair if main.arena.settled() else Callable()
		_last = "despair"
		return
	if _dire:
		_choose_last()
		return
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
		title = _draw(options, BAG)
	_bag.erase(title)
	_last = title
	_attack = options[title]
	_runs = 0
	_begun = 0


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


func _draw(options: Dictionary, bag: Array) -> String:
	var open := func(title: String) -> bool: return options.has(title) and title != _last
	if not _bag.any(open):
		_bag.assign(bag)
	var ready: Array = _bag.filter(open)
	return ready[rng.randi() % ready.size()] if not ready.is_empty() else "swat"


func _last_options() -> Dictionary:
	var options := {flurry = _flurry, swat = _swat}
	if parts.hooves > 0.0:
		options.merge({leap = _leap, stomp = _stomp})
	if parts.horns > 0.0:
		options.merge({rush = _rush, gore = _gore})
	return options


func _choose_last() -> void:
	_break_axe()
	var options := _last_options()
	var gap: Vector3 = Build.flat(main.player.position - frame.at)
	var title := ""
	if not _opened:
		_opened = true
		_beats = CHAIN
		title = ["rush", "leap", "flurry"].filter(func(t: String) -> bool: return options.has(t))[0]
	elif _beats >= CHAIN:
		title = "gasp"
		options.gasp = _gasp
	elif gap.length() < 7.0 and gap.normalized().dot(frame.way()) < 0.35 and _last != "swat":
		title = "swat"
	else:
		title = _draw(options, LAST_BAG)
	_beats = 0 if title == "gasp" else _beats + 1
	_bag.erase(title)
	_last = title
	_attack = options[title]
	_runs = 0
	_begun = 0


func _despair(t: int) -> bool:
	_speed *= 0.8
	if t == 0:
		main.hazards.clear(DOUSED)
		stagger = 0.0
		main.felled(Build.flat(frame.at + frame.way() * 5.0))
		main.sfx.music(false)
		main.sfx.play("groan")
		main._camera.shot = main.cinema.despair
	if t < DESPAIR.rise:
		_sag(t)
	elif t < DESPAIR.snap:
		_lift_up(t)
	elif t < DESPAIR.fall:
		_bellow(t - int(DESPAIR.snap))
	else:
		_drop_on_fours(t - int(DESPAIR.fall))
	_clear_sight(t < DESPAIR.end and main._camera.cine > 0.3)
	if t == DESPAIR.curtain and main._camera.shot.is_valid():
		main.curtain()
	if t >= DESPAIR.end:
		main.arena.reshape(main.arena.columns.size() < 2)
	return t >= DESPAIR.end


func _sag(t: int) -> void:
	var breath := sin(t * 0.14) * smoothstep(20.0, 40.0, t)
	_low_pose(0.03 * breath)
	_sink_to = 2.6
	_look_to = Vector3(-0.62 - 0.06 * breath, 0.05, 0.1)
	_jaw_to = 0.16 + 0.1 * breath
	_heat = 0.6 * maxf(-breath, 0.0)
	_pace = 0.18
	_damp = LOOSE
	frame.kneeling = lerpf(frame.kneeling, 1.0, 0.4)
	_plant_knees()
	if t in [9, 14]:
		main.hazards.impact(frame.base() * Vector3(-7.0 if t == 9 else 7.0, 0, 7.0), 0.8)
		main.jolt(0.3)
		main.sfx.play("step")
	if t in [DESPAIR.still, DESPAIR.still + 20]:
		main.sfx.play("heart")


func _lift_up(t: int) -> void:
	var base := frame.base()
	var hand := frame.hands[1]
	var up := smoothstep(DESPAIR.rise, DESPAIR.lift, t)
	var down := pow(clampf((t - float(DESPAIR.crack)) / (DESPAIR.snap - DESPAIR.crack - 1.0), 0.0, 1.0), 2.4)
	var knee := frame.feet[1]
	for foot in frame.feet:
		foot.step = foot.frames
		foot.hold = 3
		foot.pos = foot.pos.lerp(frame.stance(foot) + (base.basis.z * 1.6 if foot == knee else Vector3.ZERO), 0.16)
		foot.yaw = lerp_angle(foot.yaw, frame.yaw, 0.2)
	knee.lift = 2.7 * smoothstep(DESPAIR.lift - 4.0, DESPAIR.crack, t)
	knee.tilt = 0.4 * knee.lift / 2.7
	_pace = 0.12 if down == 0.0 else 0.3
	_damp = CALM
	_sink_to = lerpf(1.6, -0.2, up) + 1.2 * down
	_slide_to = Vector3(-1.2, 0, -0.5) * up
	_tilt_to = Vector3(-0.1, 0, 0) * up
	_lean_to = Vector3(lerpf(0.3, -0.26, up) + 0.75 * down, 0, 0)
	_look_to = Vector3(lerpf(-0.3, 0.3, up) - 0.45 * down, 0, 0)
	_jaw_to = 0.3 * up + 0.4 * down
	_heat = up
	_axe_heat = up
	var high := Vector3(lerpf(4.2, 6.2, up), lerpf(4.0, 19.0, up), lerpf(8.0, 4.6, up) + 5.0 * sin(PI * up)).lerp(Vector3(6.0, 7.4, 6.4), down)
	if t == DESPAIR.crack:
		main.sfx.play("swing_heavy")
	if not armed():
		for fist in frame.hands:
			fist.goal = base * Vector3(3.2 * fist.side, high.y, high.z).lerp(Vector3(4.4 * fist.side, FLOOR, 8.6), down)
			fist.gain = 3.0
			fist.driven = down > 0.0
			if fist.driven:
				fist.pos = fist.pos.lerp(fist.goal, down)
		return
	_both = true
	_choke = 5.0
	_normal_to = base.basis.z
	hand.driven = true
	hand.pos = hand.pos.lerp(base * high, 0.16 if down == 0.0 else 0.16 + 0.84 * down)
	_blade_driven = true
	_blade = _blade.lerp(hand.pos + base.basis.x * 6.0 + Vector3.UP * 0.6 * (1.0 - down), 0.2 if down == 0.0 else 1.0)


func _bellow(k: int) -> void:
	var base := frame.base()
	if k == 0:
		if armed():
			main.hazards.spray("chips", base * Vector3(2.0, 7.4, 6.4), 1.8, Color("8a6a48"))
			main.hazards.spray("sparks", base * Vector3(2.0, 7.4, 6.4), 1.4)
			main.sfx.play("wreck")
		else:
			main.hazards.impact(base * Vector3(0, 0, 8.6), 1.5)
			main.hazards.scar("crack", base * Vector3(0, 0, 8.6), _way, 5.0, BLOOD)
			main.sfx.play("slam")
		main.freeze = maxi(main.freeze, 12)
		main.jolt(0.7, Vector3.DOWN)
		_break_axe()
		_dire = true
		_enraged = true
		_fury = true
		_beats = 0
		_both = false
	var wide := smoothstep(0.0, 16.0, k)
	var roars := smoothstep(DESPAIR.roar - DESPAIR.snap - 6.0, DESPAIR.roar - DESPAIR.snap + 4.0, k)
	var shake := roars * (0.7 + 0.3 * sin(k * 0.4))
	_pace = 0.16
	_damp = LOOSE
	_sink_to = lerpf(1.4, -0.6, wide)
	_slide_to = Vector3(0, 0, 0.8 * wide)
	_tilt_to = Vector3(-0.12 * wide, 0, 0.05 * sin(k * 0.5) * shake)
	_lean_to = Vector3(lerpf(0.4, -0.36, wide), 0.1 * sin(k * 0.62) * shake, 0.05 * sin(k * 0.9) * shake)
	_look_to = Vector3(lerpf(0.0, -0.46, wide), 0.16 * sin(k * 0.55) * shake, 0.08 * sin(k * 0.8) * shake)
	_jaw_to = 0.3 + 0.45 * roars
	_heat = 1.0
	_blade_gain = 1.6
	for hand in frame.hands:
		hand.goal = base * Vector3(11.4 * hand.side, 10.0 + 2.4 * wide + 0.4 * sin(k * 0.7 + hand.side), 2.2)
		hand.gain = 1.8
		hand.open_to = 0.0 if not _bare(hand.side) else 0.8
	_blade_to = frame.hands[1].pos + base.basis * Vector3(0.5, 0.8, 0.25) * STUMP
	_normal_to = base.basis * Vector3(0.2, 0.1, 1.0)
	_point_to = base.basis * Vector3(-0.5, 0.8, 0.25)
	if k == DESPAIR.roar - DESPAIR.snap:
		main.despair(ankle())
		main.arena.crumble(frame.at)
		main.sfx.play("cry")
	if roars > 0.5 and k % 3 == 0:
		var fall := frame.at + Vector3(rng.randf_range(-20, 20), PLASTER, rng.randf_range(-6, 18))
		main.hazards.rocks(fall, 2, 0.08, 0.9, Color("cfc8ba"))
		main.jolt(0.16)


func _drop_on_fours(k: int) -> void:
	_beast_pose()
	_pace = 0.2
	_damp = LOOSE
	for hand in frame.hands:
		hand.gain = 3.0
	if k == DESPAIR.drop - DESPAIR.fall:
		for side: float in [-1.0, 1.0]:
			main.hazards.impact(frame.base() * Vector3(5.6 * side, 0, 8.4), 0.9)
		main.jolt(0.5)
		main.sfx.play("land")


func _beast_pose(sway := 0.0) -> void:
	var base := frame.base()
	_sink_to = 1.0
	_slide_to = Vector3(0, 0, -0.6)
	_tilt_to = Vector3(0.68, 0.06 * sway, 0)
	_lean_to = Vector3(0.1, 0.1 * sway, 0)
	_look_to = Vector3(-1.12, 0.6 * _look_to.y, 0.05 * sway)
	_jaw_to = 0.35
	_heat = maxf(_heat, 0.8)
	for hand in frame.hands:
		hand.goal = base * Vector3(5.6 * hand.side, FLOOR + 0.3, 8.4)
	_blade_to = frame.hands[1].pos + base.basis * Vector3(0.72, 0.06, 0.68) * STUMP
	_normal_to = Vector3.UP
	_point_to = base.basis * Vector3(-0.72, 0.06, 0.68)


func _rush(t: int) -> bool:
	if t == 0:
		_begun = 0
		_dazed = false
	t -= _begun
	var tell := RUSH_TELL.x if _runs == 0 else RUSH_TELL.y
	if t == 0:
		_way = frame.way()
		_astray = Vector3.INF if _has_room() and Build.flat(main.player.position - frame.at).length() > RUSH_NEAR else Vector3(-10.0 * signf(frame.at.x + 0.1), 0, -9.0)
		_shake_ceiling(2)
		_marks = [main.hazards.warn_rake(frame.at, frame.at + _way * RUSH_AHEAD, CHARGE_HALF, tell, "warning", 200)]
		main.sfx.play("groan" if _runs == 0 else "cry")
	if t < tell:
		_gather_to_rush(t, tell)
		return false
	var k := t - tell
	if _dazed:
		return _tumble(k)
	if k == 0:
		_tracks.clear()
		_strides = 0
		main.sfx.play("cry")
		main.hazards.spray("dust_ring", frame.at, 1.8)
	var gap := Build.flat(_quarry() - frame.at)
	if gap.dot(_way) > 0.0:
		_turn_to(_quarry(), RUSH_TURN)
	_way = frame.way()
	_speed = _way * lerpf(0.12, RUSH_TOP, pow(minf(k / 15.0, 1.0), 1.4))
	_lope()
	_lay_rush()
	var sticks := _runs == RUSH_RUNS - 1
	if sticks:
		main.arena.beckon(frame.at, frame.at + _way * RUSH_AHEAD, CHARGE_HALF)
	var horns: Vector3 = frame.at + _way * HORNS_AHEAD
	main.hit_box_turned(frame.at + _way * FRONT, _way, Vector2(CHARGE_HALF - 0.3, 3.4), "Bull rush")
	main.arena.smash(horns, 3.8)
	main.arena.smash(frame.at + _way * 3.0, 3.8)
	main.street.crush(horns, 3.0)
	if main.arena.burst(horns, 2.2):
		take("body", 60.0, 30.0, false)
	if k % 8 == 7:
		main.hazards.fire(main.clamp_to_street(frame.at - _way * 4.0), 1.8, 110)
	for pillar: Dictionary in main.arena.columns.duplicate():
		var off := Build.flat(pillar.pos - horns)
		if pillar.node.position.y > -1.0 and off.dot(_way) < pillar.size + PILLAR_GRIP and off.dot(_way) > -3.0 and off.slide(_way).length() < CHARGE_HALF + 0.5:
			if sticks:
				_catch(pillar)
				return false
			main.arena.ram(pillar, _way)
	if k > 16 and (gap.dot(_way) < -PAST or _room_ahead() < 1.0 + SKID_ROOM * _speed.length()) or k > 90:
		_dazed = true
		_begun = _t - tell
		main.hazards.drop([_marks[0]])
		if sticks:
			_splinter(main.clamp_to_street(frame.at + _way * 10.0))
		main.hazards.ring(main.clamp_to_street(frame.at + _way * 6.0))
	return false


func _quarry() -> Vector3:
	return main.player.position if _astray == Vector3.INF else _astray


func _room_ahead() -> float:
	var far := 60.0
	for axis: int in [0, 2]:
		if absf(_way[axis]) > 0.05:
			var left := (_edge(RUN_ROOM, axis) - frame.at[axis]) / _way[axis]
			far = minf(far, left if left > 3.0 else (_edge(ROOM, axis) - frame.at[axis]) / _way[axis])
	return maxf(far, 0.0)


func _edge(room: Rect2, axis: int) -> float:
	return (room.end if _way[axis] > 0.0 else room.position)[axis / 2]


func _lay_rush() -> void:
	if is_instance_valid(_marks[0]):
		main.hazards.lay_rake(_marks[0], frame.at, frame.at + frame.way() * minf(RUSH_AHEAD, _room_ahead() + HORNS_AHEAD + 1.0), CHARGE_HALF)


func _gather_to_rush(t: int, tell: int) -> void:
	var u := smoothstep(0.0, 0.7, float(t) / tell)
	_speed *= 0.92
	if t < tell - RUSH_LOCK:
		_turn_to(_quarry(), 0.07 if _runs == 0 else 0.12)
	_way = frame.way()
	_lay_rush()
	_beast_pose(sin(t * 0.3))
	_pace = 0.16
	_damp = LOOSE
	_sink_to = 1.0 + 0.8 * u
	_slide_to = Vector3(0, 0, -0.6 - 1.8 * u)
	_heat = maxf(_heat, u)
	for hand in frame.hands:
		hand.gain = 2.4
	if _runs > 0 and _speed.length() > 0.15:
		for foot in frame.feet:
			foot.step = foot.frames
			foot.hold = 3
			foot.pos = _inside(foot.pos + _speed).lerp(frame.base() * Vector3(4.2 * foot.side, 0, -0.6), 0.2)
			foot.yaw = lerp_angle(foot.yaw, frame.yaw, 0.3)
			main.hazards.grind("hoof %d" % int(foot.side), foot.pos, 1.3)
	elif t % 16 == 9 and t < tell - 6:
		var hoof := frame.feet[t / 16 % 2]
		_plant(hoof, frame.stance(hoof) - frame.way() * 1.8, 10, 1.1, 8)
		main.hazards.scratch(hoof.pos, frame.way(), 3.6, 1.6)
		main.hazards.spray("drag_dust", hoof.pos, 1.0, Color.WHITE, -frame.way() + Vector3.UP)
		main.sfx.play("scrape")
	_warm(t, tell, frame.on_head(Frame.BROW), 11.0)


func _lope() -> void:
	_strides += 1
	var k := _strides
	var base := frame.base()
	var beat := sin(TAU * k / LOPE)
	_beast_pose()
	_pace = 0.3
	_damp = CALM
	_sink_to = 0.6 - 0.7 * beat
	_tilt_to = Vector3(0.68 - 0.16 * beat, 0, 0)
	_lean_to = Vector3(0.1 + 0.2 * beat, 0, 0)
	_look_to = Vector3(-1.05, 0.6 * _look_to.y, 0.05 * beat)
	_heat = 1.0
	for hand in frame.hands:
		var spot := _stride("left_hand" if hand.side < 0.0 else "right_hand", k, hand.pos, Vector3(5.4 * hand.side, FLOOR, 10.6), 3.4)
		hand.driven = true
		hand.pos = spot
	for foot in frame.feet:
		foot.step = foot.frames
		foot.hold = 3
		var spot := _stride("left_hoof" if foot.side < 0.0 else "right_hoof", k, foot.pos + Vector3.UP * foot.lift, Vector3(3.7 * foot.side, 0, 2.2), 1.6)
		foot.pos = Build.flat(spot)
		foot.lift = spot.y
		foot.tilt = 0.25 * spot.y
		foot.yaw = lerp_angle(foot.yaw, frame.yaw, 0.4)
	_blade_to = frame.hands[1].pos + base.basis * Vector3(0.8, 0.25, 0.5) * STUMP
	_blade_gain = 5.0


func _stride(limb: String, k: int, now: Vector3, reach: Vector3, high: float) -> Vector3:
	var c := fposmod(k / LOPE + HOOF_FALL[limb], 1.0)
	var track: Array = _tracks.get_or_add(limb, [now, c, maxf(c, GROUNDED)])
	var landed: bool = c < track[1]
	track[1] = c
	if c < GROUNDED:
		if landed:
			var weight := minf(_speed.length(), 1.0)
			main.hazards.impact(Build.flat(now), 0.35 + 0.35 * weight, _way + Vector3.UP)
			main.jolt(0.1 + 0.1 * weight)
			main.sfx.play("step")
			track[0] = Vector3(now.x, reach.y, now.z)
			track[2] = GROUNDED
		else:
			track[0] = Vector3(track[0].x, lerpf(now.y, reach.y, 0.4), track[0].z)
		return track[0]
	var u: float = (c - track[2]) / (1.0 - track[2])
	var goal := frame.base() * reach + _speed * LOPE * (1.0 - c)
	return (track[0] as Vector3).lerp(goal, smoothstep(0.0, 1.0, u)) + Vector3.UP * high * sin(PI * u)


func _tumble(k: int) -> bool:
	if _runs < RUSH_RUNS - 1:
		if k < 5:
			_speed *= 0.95
			_lope()
			return false
		_runs += 1
		_dazed = false
		_begun = _t + 1
		return false
	_speed *= 0.9
	_beast_pose()
	_pace = 0.2
	_damp = LOOSE
	_sink_to = 2.7
	_slide_to = Vector3(0, 0, 0.8)
	_tilt_to = Vector3(0.6, 0, 0.12)
	_lean_to = Vector3(0.3, 0.2, 0.1)
	_look_to = Vector3(-0.8, -0.3, 0.2)
	for hand in frame.hands:
		hand.gain = 4.0
	if _speed.length() > 0.12:
		_dig_in(_speed.length())
	if k == 6:
		main.hazards.impact(frame.at + _way * 6.0, 1.3, _way + Vector3.UP)
		main.jolt(0.5, _way)
		main.sfx.play("land")
	return k >= 22


func _gasp(t: int) -> bool:
	var fade := 1.0 - smoothstep(GASP - 22.0, GASP, t)
	var beat := sin(t * 0.13)
	_speed *= 0.8
	if t == 0:
		_open = GASP - 10
		main.sfx.play("groan")
	_pace = 0.12
	_damp = CALM
	_heat = 0.7 * maxf(beat, 0.0)
	_sink_to = (2.95 - 0.25 * beat) * fade
	_slide_to = Vector3(0.3 * sin(t * 0.05), 0, 0.3) * fade
	_tilt_to = Vector3(0.56, 0, 0.05 * sin(t * 0.05)) * fade
	_lean_to = Vector3(0.2 - 0.1 * beat, 0.08 * sin(t * 0.07), 0.04) * fade
	_look_to = Vector3(lerpf(FACE_UP.x, -1.0, fade) + 0.08 * beat, 0.6 * _look_to.y + 0.1 * sin(t * 0.06), 0.1 * sin(t * 0.045))
	_jaw_to = 0.3 + 0.25 * beat
	for hand in frame.hands:
		hand.goal = frame.base() * Vector3(6.6 * hand.side, FLOOR + 1.0 * float(not _bare(hand.side)), 6.2)
		hand.gain = 1.4
	_blade_to = frame.hands[1].pos + frame.base().basis * Vector3(0.45, -0.2, 0.85) * STUMP
	_point_to = frame.base().basis * Vector3(-0.45, -0.2, 0.85)
	if t % 48 == 12:
		main.hazards.spray("steam", frame.on_head(Frame.RING), 1.3, Color.WHITE, frame.way() + Vector3.UP * 0.2)
		main.sfx.play("hiss")
	return t >= GASP


func _flurry(t: int) -> bool:
	var last: int = FLURRY.hits - 1
	_turn_to(main.player.position, 0.045)
	var gap: Vector3 = Build.flat(main.player.position - frame.at)
	_walk_to(_inside(main.player.position - gap.normalized() * 9.5), 0.34)
	if t % int(FLURRY.gap) == 0 and t / int(FLURRY.gap) <= last:
		_mark(_in_reach(_ahead(8.0), 6.5, 12.5), FIST_RADIUS, FLURRY.tell)
	for i in range(last, -1, -1):
		_pound(t - int(FLURRY.gap) * i, i, FLURRY.hits, FLURRY.tell)
	return t >= FLURRY.tell + FLURRY.gap * last + FLURRY.rest


func _leap(t: int) -> bool:
	t -= _begun
	var crouch: int = LEAP.crouch if _runs == 0 else LEAP.again
	var tell: int = crouch + LEAP.air
	var base := frame.base()
	if t == 0:
		_aim = _in_reach(_ahead(10.0), 8.0, 26.0)
		_mark(_aim, LEAP_RADIUS, tell)
		main.sfx.play("groan")
		for foot in frame.feet:
			_plant(foot, base * Vector3(4.4 * foot.side, 0, -0.8 * foot.side), 10, 0.9, 40, 0.3 * foot.side)
	if t < tell - LOCK - 2:
		_aim = _in_reach(_ahead(10.0), 8.0, 26.0)
		_follow(0, _aim)
		_turn_to(_aim, 0.09)
	if t < crouch:
		_coil(t, crouch, base)
	elif t < tell:
		_fly((t - crouch + 1.0) / LEAP.air, t == crouch)
	else:
		if t == tell:
			_come_down()
		_shake_off(t - tell)
	if _runs < LEAPS - 1 and t >= tell + LEAP.stay:
		_runs += 1
		_begun = _t + 1
		return false
	return t >= tell + LEAP.rest


func _coil(t: int, crouch: int, base: Transform3D) -> void:
	var u := 1.0 - pow(1.0 - minf(t / (crouch * 0.7), 1.0), 2.0)
	_speed *= 0.8
	_pace = 0.15
	_sink_to = 2.7 * u
	_slide_to = Vector3(0, 0, -1.4 * u)
	_tilt_to = Vector3(0.26 * u, 0, 0)
	_lean_to = Vector3(0.12 + 0.34 * u, 0, 0) + _tremble(0.02 * u)
	_look_to = Vector3(-0.3 - 0.3 * u, 0, 0)
	_heat = maxf(_heat, u)
	for hand in frame.hands:
		hand.goal = base * Vector3(REST_LEFT * Vector3(-hand.side, 1, 1)).lerp(Vector3(9.4 * hand.side, 4.6, 0.8), u)
		hand.gain = 2.0
	_blade_to = frame.hands[1].pos + base.basis * Vector3(0.5, 0.1, -0.8) * STUMP
	_point_to = base.basis * Vector3(-0.6, 0.1, -0.5)
	_warm(t, crouch + LEAP.air, frame.on_head(Frame.BROW), 11.0)


func _fly(u: float, first: bool) -> void:
	if first:
		_jumped = frame.at
		_lands = _inside(_aim - Build.flat(_aim - frame.at).normalized() * LEAP_SHORT)
		main.hazards.impact(frame.at, 1.3)
		main.hazards.scar("crack", frame.at, frame.way(), 4.0)
		main.jolt(0.4)
		main.sfx.play("swing_heavy")
		main.sfx.play("cry")
	var high := LEAP_HIGH * 4.0 * u * (1.0 - u)
	var strikes := pow(clampf((u - 0.62) / 0.38, 0.0, 1.0), 2.0)
	_speed = _jumped.lerp(_lands, u) - frame.at
	_push = Vector3.ZERO
	_pace = 0.24
	_damp = CALM
	frame.sink = lerpf(2.7, 1.4, u) * (1.0 - sin(PI * u)) - high
	_flow[0] = Vector3.ZERO
	_sink_to = frame.sink
	_slide_to = Vector3(0, 0, 1.0 * strikes)
	_tilt_to = Vector3(lerpf(-0.2, 0.3, strikes), 0, 0)
	_lean_to = Vector3(lerpf(-0.42, 0.5, strikes), 0, 0)
	_look_to = Vector3(lerpf(0.1, -0.75, strikes), 0, 0)
	_jaw_to = 0.7
	_heat = 1.0
	for foot in frame.feet:
		foot.step = foot.frames
		foot.hold = 3
		foot.pos = (foot.pos + _speed).lerp(frame.base() * Vector3(3.8 * foot.side, 0, lerpf(-2.0, 1.4 + foot.side, u)), minf(0.25 + u, 1.0))
		foot.lift = high + 1.3 * sin(PI * u)
		foot.tilt = 0.7 * (1.0 - u)
		foot.yaw = frame.yaw
	for hand in frame.hands:
		var over := frame.chest * Vector3(2.6 * hand.side, 20.0, 2.6)
		hand.driven = true
		hand.pos = (hand.pos + _speed).lerp(over, 0.34) if strikes == 0.0 else hand.pos.lerp(_low_grip(hand.side, _aim + _side_step(hand.side)), strikes)
		_wield(hand, _aim + _side_step(hand.side), strikes)
		_elbow_out(hand)


func _side_step(side: float) -> Vector3:
	return frame.base().basis.x * 2.0 * side


func _come_down() -> void:
	_speed = Vector3.ZERO
	for foot in frame.feet:
		foot.lift = 0.0
		foot.tilt = 0.0
	_bob += 0.9
	main.landing(_aim, LEAP_RADIUS, "")
	main.hit_circle(_aim, LEAP_RADIUS, "Falling bull", false)
	main.hazards.ring(_aim, 12)
	main.arena.restock(1)
	main.hazards.impact(_aim, 1.6, frame.way() + Vector3.UP)
	main.arena.smash(_aim, 5.0)
	main.arena.burst(_aim, 3.0)
	_way = Build.flat(_aim - frame.at).normalized()
	var to: Vector3 = main.clamp_to_street(_aim + _way * LEAP_CRACK, 0.5)
	main.hazards.scar("split", _aim + _way * 4.0, _way, 8.0, Build.GASH)
	if _runs == LEAPS - 1 and to.distance_to(_aim) > 4.0:
		main.hazards.warn_rake(_aim, to + _way * CRACK_HALF, CRACK_HALF, 26, "stray", CRACK_TIME + 6)
		_later(26, _open_crack.bind(_aim, to))
	_shake_ceiling(2 + _runs)


func _shake_off(k: int) -> void:
	var up := smoothstep(20.0, LEAP.rest, k)
	_pace = 0.2 if k < 14 else 0.1
	_damp = LOOSE
	_sink_to = lerpf(2.2, 0.8, up)
	_slide_to = Vector3(0, 0, 1.6 - 1.2 * up)
	_tilt_to = Vector3(0.26, 0, 0) * (1.0 - up)
	_lean_to = Vector3(lerpf(0.42, 0.2, up), 0.05 * sin(k * 0.3), 0)
	_look_to = Vector3(-0.85 + 0.4 * up, 0.1 * sin(k * 0.24), 0.06)
	if k == 9:
		_bob += 0.35
		main.jolt(0.25)
	if k < 26:
		for hand in frame.hands:
			hand.driven = true
			hand.pos = hand.pos.lerp(_low_grip(hand.side, _aim + _side_step(hand.side)), 0.5)
			_wield(hand, _aim + _side_step(hand.side), 1.0)
