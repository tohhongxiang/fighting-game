extends "res://hydra_body.gd"

const STRIKE_FRAMES := 6
const STUMP_FRAMES := Head.STUMP_FRAMES
const BITE_RADIUS := 5.2
const SNAP_RADIUS := 4.6
const CHAIN_RADIUS := 5.6
const LOCK_FRAMES := 22
const LOCK_LINE := 8
const SLAM_HALF := 3.8
const SLAM_GAP := 10.6
const SWEEP_HALF := 3.4
const SURGE_RADIUS := 10.0
const BREATH_HALF := 3.4
const BREATH_TIME := 22
const FROST_RADIUS := 5.0
const BOLT_RADIUS := 3.7
const PRISM_HALF := 1.9
const PRISM_FAN := 0.3
const CLAW_RADIUS := 4.8
const CLAW_LINE := 1.5
const CLAW_REACH := 10.0
const LUNGE := 5.0
const TOSS_LUNGE := 6.5
const TOSS_REACH := 12.0
const SWIPE_DEEP := 4.2
const SWIPE_LONG := 10.0
const QUARRY_RADIUS := 5.4
const BEAM_SWEEPS := 2
const BEAM_ANGLE := 1.5
const BEAM := ["lightning", "fire"]
const REND_HALF := 1.7
const REND_FAN := 0.42
const REND_TIME := 16
const CLAW_STRIKE := 7
const PRISM := ["poison", "fire", "acid", "cold", "lightning"]
const REVENGE_GAP := 16
const HORNS_UP := -2.6
const BAG := ["chain", "slam", "sweep", "prism", "claw", "swipe", "rend", "toss", "quarry", "beam", "tide", "dive"]
const ALONE := ["prism", "beam", "tide", "dive"]
const HUSH := ["_dive", "_roar", "_beam", "_tide", "_prism"]
const TEAM := 3
const PATIENCE := 60
const SOLO_MOST := 2
const SOLO_GAP := 60
const OPENING := 120
const PAUSE := Vector2i(130, 75)
const OWN_POWER := 0.6
const DEEP := 21.0

var _aims: Array[Vector3] = []
var _act_wait := 60
var _slam_first := 0.0
var _bag: Array[String] = []
var _next := ""
var _waited := 0


func tick() -> void:
	if fallen >= FALL_FRAMES:
		return
	_clock += 1
	_tick_lit()
	_forth_to = 0.0
	_brace_to = 0.0
	_swell = lerpf(_swell, 0.0, 0.08)
	for paw in _trunk.paws:
		paw.driven = false
	for head: Head in heads.duplicate():
		head.heat = move_toward(head.heat, 0.0, 0.05)
		head.numb = maxi(head.numb - 1, 0)
		head.driven = false
		_live(head)
		_rest(head)
	if doomed():
		_tick_doomed()
	elif health <= 0.0:
		_tick_fall()
	elif kneel > 0:
		_tick_kneel()
	else:
		stagger = maxf(stagger - 0.05, 0.0)
		_tick_attack()
		_tick_heads()
		_tick_acts()
	_settle()


func _live(head: Head) -> void:
	head.age += 1
	if health <= 0.0:
		return
	if head.life == Life.STUMP and head.age >= STUMP_FRAMES:
		_regrow(head)
	elif head.life == Life.GROWING and head.age >= GROW_FRAMES + (REVENGE_GAP if head.twin > 0.0 else 0):
		head.life = Life.WHOLE
		if kneel == 0 and _depth < 1.0 and not _doing(HUSH):
			_begin(head, _strike)


func _tick_attack() -> void:
	if not _attack.is_valid():
		_pause -= 1
		if _pause <= 0:
			_choose()
		return
	if _attack.get_bound_arguments().any(func(a: Variant) -> bool: return a is Object and not a.able()):
		_stop()
		_pause = 10
		return
	if _attack.call(_t):
		_stop()
		_pause = PAUSE.y if _fury else PAUSE.x
	_t += 1


func _begin(head: Head, deed: Callable) -> void:
	head.release()
	head.busy = true
	head.clock = 0
	head.fury = _fury
	head.deed = deed.bind(head)
	_solo_gap = maxi(_solo_gap, SOLO_GAP)


func _tick_heads() -> void:
	_solo_gap -= 1
	for head: Head in heads.duplicate():
		if head.deed.is_valid():
			if not head.able() or head.deed.call(head.clock):
				_quit(head)
			else:
				head.clock += 1
		elif head.able() and not head.busy:
			head.wait -= 3 if head.kind == "fire" and not stumps().is_empty() else 1
	if _solo_gap > 0 or _solos() >= SOLO_MOST + int(_fury):
		return
	var due := heads.filter(func(h: Head) -> bool: return h.wait <= 0 and h.able() and not h.busy and not h in _team and not h in _attack.get_bound_arguments())
	due.sort_custom(func(a: Head, b: Head) -> bool: return a.wait < b.wait)
	if not due.is_empty() and _next == "" and not _doing(HUSH):
		_begin(due[0], _own_deed(due[0]))


func _own_deed(head: Head) -> Callable:
	var own: Dictionary = {acid = _spit, lightning = _storm, cold = _frost, fire = _breath, poison = _fumes}
	if head.kind == "crown" and _ready_heads(Vector3.ZERO, "fire").is_empty() and rng.randf() < 0.5:
		return _breath
	var hungry: bool = head.kind == "fire" and not stumps().is_empty()
	return own[head.kind] if own.has(head.kind) and (hungry or rng.randf() < OWN_POWER) else _strike


func _tick_acts() -> void:
	_act_wait -= 1
	for head in heads:
		head.act = -1 if head.busy or not head.able() or head.act >= ACT_FRAMES else head.act + int(head.act >= 0)
	if _act_wait > 0 or _depth > 1.0:
		return
	_act_wait = rng.randi_range(45, 100)
	var free := whole().filter(func(h: Head) -> bool: return h.able() and not h.busy and h.act < 0)
	if free.size() > 0:
		var actor: Head = free[rng.randi() % free.size()]
		actor.act = 0
		actor.mood = rng.randi() % 3


func _ahead(frames: float) -> Vector3:
	return main.clamp_to_street(main.player.position + main.player.velocity * frames, 1.5)


func _ready_heads(near: Vector3, kind := "") -> Array[Head]:
	var ready: Array[Head] = whole().filter(func(h: Head) -> bool: return h.able() and not h.busy and (kind == "" or h.kind == kind))
	ready.sort_custom(func(a: Head, b: Head) -> bool: return absf(_home(a).x - near.x) < absf(_home(b).x - near.x))
	return ready


func _choose() -> void:
	_fury = furious()
	_t = 0
	if _last == "" or _fury and not _enraged:
		_last = "roar"
		_attack = _roar
		return
	_waited += 1
	if _next == "" or _waited > PATIENCE and not _next in ALONE:
		_next = _pick()
		_waited = 0
	if _next in ALONE and _solos() > 0:
		return
	var options := _options()
	var title := _next
	if options.has(title):
		_attack = options[title]
		_last = title
	elif title in ["chain", "slam"] and whole().size() >= TEAM:
		return
	_next = ""


func _pick() -> String:
	var options := _options()
	if options.size() > 1:
		options.erase(_last)
	var hero: Vector3 = main.player.position
	var lure: String = ("beam" if _fury else "prism") if _last == "roar" else ["claw", "swipe"][rng.randi() % 2] if hero.z < CLAW_LINE and rng.randf() < 0.3 else ""
	var title: String = lure if options.has(lure) else _draw_from(options)
	_bag.erase(title)
	return title


func _options() -> Dictionary:
	var hero: Vector3 = main.player.position
	var ready := _ready_heads(hero)
	var king := crown()
	var edge := ready.filter(func(h: Head) -> bool: return h.lane in [0, 4])
	var options := {tide = _tide}
	if ready.size() >= mini(TEAM, whole().size()):
		options.merge({chain = _chain, slam = _slam})
	if not ready.is_empty():
		options.sweep = _sweep.bind(edge[-1] if not edge.is_empty() else ready[-1])
	if king.able():
		options.merge({prism = _prism.bind(king), beam = _beam.bind(king)})
	var paw := _ready_paw(hero)
	if paw:
		options.rend = _rend.bind(paw)
		if hero.z < CLAW_LINE:
			options.claw = _claw.bind(paw)
			options.swipe = _swipe.bind(paw)
	for hand in _trunk.paws:
		var tanks: Array[Dictionary] = main.arena.near(main.arena.cars, Vector3(_body.x + Paw.SHOULDER.x * hand.side, 0, HOME.z + TOSS_LUNGE), TOSS_REACH).filter(func(c: Dictionary) -> bool: return c.fuse < 0 and c.drop == 0 and hero.distance_to(c.pos) > 4.0)
		if hand.able() and not tanks.is_empty():
			options.toss = _toss.bind(hand, tanks[0])
	if not edge.is_empty():
		options.quarry = _quarry.bind(edge[0])
	if stumps().is_empty() and heads.all(func(h: Head) -> bool: return h.numb == 0 and h.life != Life.GROWING):
		options.dive = _dive
	return options


func _draw_from(options: Dictionary) -> String:
	var open := func(title: String) -> bool: return options.has(title)
	if not _bag.any(open):
		_bag.assign(BAG)
	var ready: Array = _bag.filter(open)
	return ready[rng.randi() % ready.size()]


func _biter(ready: Array[Head]) -> Head:
	var fangs := ready.filter(func(h: Head) -> bool: return h.lane in [0, 4])
	return ready[0] if fangs.is_empty() else fangs[0]


func _enlist(head: Head) -> void:
	head.busy = true
	_team.append(head)


func _heat(head: Head, t: int, tell: int) -> void:
	head.heat = maxf(head.heat, float(t) / tell)
	if t == tell - GLINT_FRAMES:
		main.glint(head.eye(), 6.0 if _team.size() < 2 else 4.0)


func _launch(head: Head) -> void:
	head.from = head.pos
	main.sfx.play("swing_heavy")


func _roar(t: int) -> bool:
	for head in whole():
		var out := _home(head) + (Vector3(0, -3.0, 1.5) if t < 26 else Vector3(1.5 * sin(t * 0.5 + head.id), 1.0 if head.kind != "crown" else 0.3, 3.5))
		if head.kind == "poison" and t >= 26:
			out += Vector3(-4.5, -2.5, -2.0)
		head.goal = out
		head.gain = 1.8
		head.jaw_to = 0.1 if t < 26 else 0.85
		if t >= 26:
			head.look_to = (_bare(head, main.player.position, 0.2) + Vector3(0.25 * sin(t * 0.7 + head.id), 0, 0)).normalized()
	var peak := 104 if _greeting else 62
	_push.x += 0.14 if t < 26 else -0.3 if t < peak else 0.2
	if t == 66:
		main.jolt(0.5, Vector3.DOWN)
		main.sfx.play("land")
		for paw in _trunk.paws:
			main.hazards.spray("dust_ring", paw.home(), 1.4)
	if _greeting and t in range(30, 63, 8):
		var singer := heads[[0, 4, 1, 3, 5][(t - 30) / 8]]
		main.hazards.wave(singer.pos + singer.look * 2.5, 9.0, singer.glow())
		main.hazards.flash(_muzzle(singer), 7.0, singer.glow(), main.hazards.FLARE, 9)
		main.sfx.play("cry")
	if _greeting and t == 72:
		main.scream(_muzzle(crown()))
	if _greeting and t >= 72 and t % 5 == 0 and t < 112:
		main.hazards.wave(_muzzle(crown()), 26.0, crown().glow())
		main.street.ripple(_body + Vector3(0, 0, 4), 0.7)
		main.jolt(0.55)
	if t == 28:
		_enraged = _fury
		main.roar(crown().pos)
		if _fury:
			main.surge(crown().pos)
	if t == 128 and _greeting:
		_greeting = false
		_solo_gap = OPENING
		main.curtain()
		return true
	return not _greeting and t >= (92 if _fury else 76)


func _mark(spot: Vector3, radius: float, tell: int, element: String) -> void:
	_aims.append(spot)
	_marks.append(main.hazards.warn_circle(spot, radius, tell, "warning", element))


func _follow(i: int, t: int, tell: int, spot: Vector3) -> void:
	if t < tell - LOCK_FRAMES:
		_aims[i] = spot
		_marks[i].position = spot + Vector3.UP * _marks[i].position.y


func _strike(t: int, head: Head) -> bool:
	var tell := 38 if head.fury else 46
	if t == 0:
		head.aims = [_ahead(6.0)]
		head.marks.append(main.hazards.warn_circle(head.aims[0], BITE_RADIUS, tell, SOLO, head.element))
	elif t < tell - LOCK_FRAMES:
		head.aims[0] = _ahead(6.0)
		head.marks[0].position = head.aims[0] + Vector3.UP * head.marks[0].position.y
	return _bite(head, t, tell, 38 if head.fury else 56, head.aims[0], "Bite", BITE_RADIUS)


func _chain(t: int) -> bool:
	var tell := 42 if _fury else 46
	var gap := 27 if _fury else 31
	var hits := clampi(whole().size(), 3, 7)
	if t == 0:
		_aims.clear()
	if t % gap == 0 and _aims.size() < hits and _team.size() == _aims.size():
		var spot := _ahead(6.0)
		var ready := _ready_heads(spot)
		if not ready.is_empty():
			var biter := _biter(ready) if _team.size() % 2 == 0 else ready[0]
			_enlist(biter)
			biter.start = t
			_mark(spot, CHAIN_RADIUS, tell, biter.element)
	var busy := false
	var team := _team.duplicate()
	for i in team.size():
		if not is_instance_valid(team[i]):
			continue
		var head: Head = team[i]
		if head.busy and head.able() and team.rfind(head) == i:
			_follow(i, t - head.start, tell, _ahead(6.0))
			if _bite(head, t - head.start, tell, 50 if i == hits - 1 else 5, _aims[i], "Snap chain", CHAIN_RADIUS):
				head.release()
			else:
				busy = true
	return not busy and t > gap


func _bite(head: Head, t: int, tell: int, rest: int, spot: Vector3, title: String, radius: float) -> bool:
	var strike := tell - STRIKE_FRAMES
	var down := Build.flat(spot) + Vector3(0, head.low(), 0)
	head.resting = t > tell and t < tell + rest
	if t < strike:
		var hold := clampf((t - strike * 0.55) / (strike * 0.45), 0.0, 1.0)
		var rear := _home(head).lerp(Vector3(spot.x, 0, -9.0), 0.12)
		head.goal = Vector3(rear.x, clampf(rear.y, 10.0, 13.0) + 1.8 * hold, -7.0 - 4.5 * hold) + _tremble(0.25 * hold)
		head.gain = 2.2
		head.look_to = _bare(head, spot)
		head.jaw_to = 0.3 + 0.7 * smoothstep(0.0, 0.55, float(t) / strike)
		if t == 1:
			main.sfx.play("hiss")
		_heat(head, t, tell)
	elif t < tell:
		if t == strike:
			_launch(head)
		head.driven = true
		head.pos = head.from.lerp(down, pow((t - strike + 1.0) / (STRIKE_FRAMES + 1.0), 1.7))
		head.look_to = (Build.flat(down - head.from).normalized() - Vector3(0, Head.SNOUT, 0)).normalized()
		head.look = head.look.slerp(head.look_to, 0.42).normalized()
		head.jaw_to = 1.05
	elif t == tell:
		head.driven = true
		head.pos = down
		head.jaw_to = 0.0
		head.jaw = 0.1
		main.crash(spot, radius, title, 0.7, false, head.element)
		main.touch(head.element, spot, radius * 0.6)
		main.hazards.spray("bloom", spot + Vector3.UP, 0.8, head.glow())
		main.hazards.wave(spot + Vector3.UP * 0.3, radius, head.glow())
		main.sfx.play("bite")
		if _hits_cover(head, spot, 2.2):
			return true
	elif t < tell + rest:
		head.goal = down + Vector3(0.25 * sin(t * 0.5), 0, 0)
		head.gain = 2.0
		head.look_to = Vector3(0.12 * sin(t * 0.4), -Head.SNOUT, 1.0).normalized()
		head.jaw_to = 0.0
	else:
		head.gain = 2.4
		return t >= tell + rest + 10
	return false


func _slam(t: int) -> bool:
	var tell := 48 if _fury else 60
	var rest := 62 if _fury else 84
	var strike := tell - 8
	if t == 0:
		_aims.clear()
		var hero := _ahead(12.0)
		var ready := _ready_heads(hero)
		var fans := mini(3, ready.size())
		for i in fans:
			_enlist(ready[i])
		_team.sort_custom(func(a: Head, b: Head) -> bool: return _root(a).x < _root(b).x)
		_slam_first = (fans - 1) * (0.5 if absf(hero.x) < EDGE - 9.0 else 1.0 if hero.x > 0.0 else 0.0)
		main.sfx.play("groan")
	if t < strike - LOCK_LINE:
		_lay_slam(_ahead(12.0))
		for i in _team.size():
			if t == 0:
				_warn_line(_aims[i * 2 + 1], _aims[i * 2], SLAM_HALF, tell, 0, _team[i].element)
			else:
				_shift_line(_marks[i], _aims[i * 2 + 1], _aims[i * 2], SLAM_HALF)
	var team := _team.duplicate()
	for i in team.size():
		var head: Head = team[i]
		if not head.able():
			continue
		var root := _aims[i * 2 + 1]
		var end := _aims[i * 2]
		var way := (end - root).normalized()
		head.resting = t > tell and t < tell + rest
		if t < strike:
			var hold := clampf((t - strike * 0.6) / (strike * 0.4), 0.0, 1.0)
			head.goal = Build.flat(_root(head)) + Vector3((i - (team.size() - 1) * 0.5) * 3.5, 0, 0) + way * (4.0 - 4.0 * hold) + Vector3(0, 12.6 + 1.0 * hold, 0) + _tremble(0.22 * hold)
			head.gain = 1.9
			head.look_to = _bare(head, end)
			head.jaw_to = 0.95
			_heat(head, t, tell)
		elif t <= tell:
			if t == strike:
				_launch(head)
			head.driven = true
			head.flat_to = 1.0
			head.flat = maxf(head.flat, float(t - strike) / 8.0)
			var u := pow((t - strike + 1.0) / 9.0, 1.8)
			var down := end + Vector3(0, 0.95 * head.size, 0)
			head.pos = head.from.lerp(down, u) + way * 5.0 * sin(PI * u)
			head.look_to = (way + Vector3(0, -0.15 - 0.6 * (1.0 - u), 0)).normalized()
			head.look = head.look.slerp(head.look_to, 0.4).normalized()
			if t == tell:
				_land_neck(root, end, head)
		elif t < tell + rest:
			head.flat_to = 1.0
			head.goal = end + Vector3(0.2 * sin(t * 0.3), 0.95 * head.size, 0)
			head.gain = 2.0
			head.look_to = way
			head.jaw_to = 0.35
	return t >= tell + rest + 14 or not team.any(func(h: Head) -> bool: return h.able())


func _lay_slam(hero: Vector3) -> void:
	_aims.clear()
	for i in _team.size():
		var root := Build.flat(_root(_team[i]))
		var far := hero + Vector3((i - _slam_first) * SLAM_GAP, 0, 0)
		var reach := minf(root.distance_to(far) + 4.0, 30.0)
		var end: Vector3 = main.clamp_to_street(root + (far - root).normalized() * reach, 2.5)
		_aims.append_array([end, _shore(root, end)])


func _shift_line(mark: Node3D, from: Vector3, to: Vector3, half: float) -> void:
	var over := (to - from).normalized() * half
	main.hazards.lay_rake(mark, from - over, to + over, half)


func _warn_line(from: Vector3, to: Vector3, half: float, tell: int, stay := 0, element := "") -> void:
	_marks.append(_line(from, to, half, tell, stay, element, "warning"))


func _line(from: Vector3, to: Vector3, half: float, tell: int, stay: int, element: String, kind: String) -> Node3D:
	var over := (to - from).normalized() * half
	return main.hazards.warn_rake(from - over, to + over, half, tell, kind, stay, element)


func _shore(root: Vector3, end: Vector3) -> Vector3:
	return root.lerp(end, clampf((SHORE - root.z) / maxf(end.z - root.z, 0.1), 0.0, 1.0))


func _land_neck(from: Vector3, to: Vector3, head: Head) -> void:
	main.hit_lane(from, to, SLAM_HALF, "Neck slam", head.element)
	for i in 4:
		var at := from.lerp(to, i / 3.0)
		main.crash(at, 1.9, "", 0.9 if i == 3 else 0.5, false)
		main.touch(head.element, at, 1.5)
	main.sfx.play("land")
	if main.arena.drop_columns(from, to, 1.0):
		_rebuff(head, to)


func _breath(t: int, head: Head) -> bool:
	head.element = "fire"
	var tell := 42 if head.fury else 50
	var gap := tell + BREATH_TIME + 10
	var start := 16
	var rakes := 2
	if t == 0:
		main.sfx.play("stoke")
	var side := clampf(_home(head).x, -13.0, 13.0)
	head.goal = Vector3(side, 9.5, -7.0)
	head.gain = 1.6
	head.heat = 1.0
	var i := (t - start) / gap
	var k := (t - start) % gap
	if t < start:
		return false
	if i >= rakes:
		head.jaw_to = 0.3
		return t >= start + gap * rakes + 20
	if k < tell - LOCK_LINE * 2:
		var mouth := Vector3(head.pos.x, 0, SHORE - 6.0)
		var hero := _ahead(10.0)
		var end: Vector3 = main.clamp_to_street(hero + (hero - mouth).normalized() * 7.0)
		head.aims = [_shore(mouth, end), end]
		if k > 0:
			_shift_line(head.marks[-1], head.aims[0], head.aims[1], BREATH_HALF)
	if k == 0:
		head.marks.append(_line(head.aims[0], head.aims[1], BREATH_HALF, tell, BREATH_TIME, "fire", SOLO))
	var part := clampf(float(k - tell) / BREATH_TIME, 0.0, 1.0)
	head.look_to = _bare(head, head.aims[0].lerp(head.aims[1], part), 0.12 if k < tell - 4 else -0.14)
	head.jaw_to = 0.3 + 0.75 * smoothstep(0.0, 0.55, float(k) / tell)
	_exhale(k, tell, BREATH_TIME)
	if k < tell:
		head.goal += Vector3(0, 1.5, -2.5) * float(k) / tell
	_heat(head, mini(k, tell), tell)
	if k == tell:
		head.marks.append(main.hazards.stream(head.aims[0], head.aims[1], BREATH_HALF, BREATH_TIME, _muzzle.bind(head), "fire", "Flame breath", BREATH))
	return false


func _exhale(t: int, tell: int, time: int) -> void:
	_brace_to = 1.0
	if t < tell:
		_swell = maxf(_swell, 0.09 * smoothstep(0.0, tell, t))
		_push.x -= 0.16 * smoothstep(tell * 0.3, tell, t)
	elif t < tell + time:
		_push += Vector3(0.26, 0.03 * sin(t * 1.1), 0.02 * sin(t * 1.7))


func _spit(t: int, head: Head) -> bool:
	return _lob(t, head, 4 if head.fury else 3, 4.2, 6.4)


func _fumes(t: int, head: Head) -> bool:
	return _lob(t, head, 3 if head.fury else 2, 5.4, 9.5)


func _lob(t: int, head: Head, globs: int, wide: float, apart: float) -> bool:
	var tell := 42 if head.fury else 50
	var gap := 13
	var start := 14
	head.goal = _home(head) * Vector3(1, 0, 1) + Vector3(0, 12.0, 0)
	head.gain = 1.4
	_exhale(t, start, gap * globs)
	var i := (t - start) / gap
	var beat := (t - start) % gap
	head.jaw_to = 0.9 if t > start and i < globs else 0.2
	if t >= start and i < globs:
		head.goal.z += 3.0 * sin(PI * beat / gap)
		head.look_to = _bare(head, main.player.position, -0.22 if beat < 4 else 0.12)
		if beat == 0:
			var turn := i * 2.4
			var off := Vector3.ZERO if i == 0 else Vector3(cos(turn), 0, sin(turn)) * apart
			main.hazards.glob(_muzzle(head), main.clamp_to_street(_ahead(18.0) + off, 1.0), tell, head.element, wide)
			main.sfx.play("spit")
	return t >= start + gap * globs + 34


func _frost(t: int, head: Head) -> bool:
	var tell := 46 if head.fury else 56
	var rings := 2 if head.fury else 1
	var gap := 44
	var rest := tell + gap * (rings - 1) + 64
	if t == 0:
		head.aims = [Vector3(clampf(_home(head).x, -9.0, 9.0), 0, SHORE + 3.0)]
		head.marks.append(main.hazards.warn_circle(head.aims[0], FROST_RADIUS, tell, SOLO, "cold"))
		main.sfx.play("stoke")
	var spot := head.aims[0]
	_exhale(t, tell - 8, 16)
	head.gain = 1.8
	if t < tell - 8:
		head.goal = Vector3(spot.x, 11.5, -9.0)
		head.look_to = _bare(head, spot)
		head.jaw_to = 0.3 + 0.7 * float(t) / tell
		_heat(head, t, tell - 8)
	else:
		head.goal = Vector3(spot.x, head.low(0.3) + 1.6, spot.z - 4.5)
		head.look_to = Vector3(0, -0.45, 1.0).normalized()
		head.jaw_to = 0.95 if t < rest - 40 else 0.4
		head.resting = t > tell + 8 and t < rest and head.pos.y < 5.0
	if t == tell - 8:
		head.marks.append(main.hazards.stream(spot + Vector3(0, 0, -1.5), spot, 2.2, 14, _muzzle.bind(head), "cold", "", BREATH))
	if t >= tell and (t - tell) % gap == 0 and (t - tell) / gap < rings:
		main.crash(spot, FROST_RADIUS, "Frost breath", 0.7, false, "cold")
		main.hazards.ring(spot, 0, "cold")
		main.sfx.play("frost")
	if t > tell and t < tell + 56 and (t - tell) % 14 == 0:
		for side: float in [-1.0, 1.0]:
			var way := Build.flat(main.player.position - spot).normalized().rotated(Vector3.UP, side * rng.randf_range(0.3, 0.9))
			var at: Vector3 = spot + way * (3.0 + (t - tell) * main.hazards.RING_SPEED)
			if main.clamp_to_street(at).distance_to(at) < 0.5:
				main.hazards.patch("ice", at, 2.6, main.hazards.ICE_FRAMES)
	return t >= rest + 12


func _storm(t: int, head: Head) -> bool:
	var tell := 38 if head.fury else 44
	var bolts := 7 if head.fury else 6
	var gap := 15 if head.fury else 17
	var start := 20
	if t == 0:
		main.sfx.play("stoke")
	head.goal = _home(head) * Vector3(0.6, 0, 1) + Vector3(0, 13.4, 1.0) + _tremble(0.15)
	head.gain = 1.6
	head.look_to = Vector3(0.2 * sin(t * 0.3), 0.5, 1.0).normalized()
	head.jaw_to = 0.95
	head.heat = maxf(head.heat, 0.8)
	_exhale(t, start, gap * bolts)
	if t >= start and (t - start) % gap == 0 and head.aims.size() < bolts:
		var i := head.aims.size()
		var spot := _ahead(16.0)
		if i % 3 == 1:
			var off := rng.randf_range(0.0, TAU)
			spot = main.clamp_to_street(spot + Vector3(cos(off), 0, sin(off)) * 6.0, 1.0)
		elif i % 3 == 2:
			var wet: Array[Node3D] = main.hazards.pools("water", spot, 9.0)
			if not wet.is_empty():
				spot = Build.flat(wet[rng.randi() % wet.size()].position)
		head.aims.append(spot)
		head.marks.append(main.hazards.warn_circle(spot, BOLT_RADIUS, tell, SOLO, "lightning"))
	var landed := t - start - tell
	if landed >= 0 and landed % gap == 0 and landed / gap < head.aims.size():
		main.strike_bolt(head.pos + Vector3.UP * 2.0, head.aims[landed / gap], BOLT_RADIUS)
	return t >= start + gap * (bolts - 1) + tell + 20


func _prism(t: int, king: Head) -> bool:
	var tell := 62 if _fury else 76
	var time := 26
	if t == 0:
		_enlist(king)
		_aims.clear()
		var mouth := Vector3(_body.x, 0, SHORE - 3.0)
		var way := Build.flat(_ahead(10.0) - mouth).normalized()
		for i in PRISM.size():
			var turned := way.rotated(Vector3.UP, (i - 2) * PRISM_FAN)
			var end: Vector3 = mouth + turned * 40.0
			end = mouth + turned * mouth.distance_to(main.clamp_to_street(end)) if absf(turned.x) < 0.1 else _edge(mouth, turned)
			_aims.append_array([_shore(mouth, end), end])
			_warn_line(_aims[-2], end, PRISM_HALF, tell, time, PRISM[i])
		main.sfx.play("stoke")
	king.element = PRISM[(t / 9) % PRISM.size()]
	king.goal = Vector3(_body.x, 12.4 + 1.4 * minf(float(t) / tell, 1.0), -10.0) + _tremble(0.2 * float(t < tell))
	king.gain = 1.8
	king.look_to = Vector3(0, 0.14 if t < tell else -0.2, 1).normalized()
	king.jaw_to = 0.3 + 0.75 * minf(float(t) / tell * 1.4, 1.0) if t < tell + time else 0.25
	_exhale(t, tell, time)
	_heat(king, mini(t, tell), tell)
	for head in whole():
		if head != king and head.able() and t < tell + time:
			head.goal += (king.pos - head.goal) * Vector3(0.12, -0.12, 0.0)
			head.jaw_to = 0.7
			head.heat = maxf(head.heat, 0.6 * minf(float(t) / tell, 1.0))
	if t == tell:
		for i in PRISM.size():
			main.hazards.stream(_aims[i * 2], _aims[i * 2 + 1], PRISM_HALF, time, _muzzle.bind(king), PRISM[i], "Prism breath")
		main.roar(king.pos)
	return t >= tell + time + 40


func _edge(from: Vector3, way: Vector3) -> Vector3:
	var area: Rect2 = main.stage.ground[0]
	var across := ((area.end.x if way.x > 0.0 else area.position.x) - from.x) / way.x
	var along := (area.end.y - from.z) / maxf(way.z, 0.05)
	return from + way * minf(across, along)


func _ready_paw(near: Vector3) -> Paw:
	var able: Array[Paw] = _trunk.paws.filter(func(p: Paw) -> bool: return p.able())
	able.sort_custom(func(a: Paw, b: Paw) -> bool: return absf(a.pos.x - near.x) < absf(b.pos.x - near.x))
	return null if able.is_empty() else able[0]


func _seize(paw: Paw) -> void:
	paw.dug = false
	paw.busy = true
	_hands.append(paw)


func _raise(paw: Paw, t: int, tell: int, over: Vector3) -> void:
	var hold := smoothstep(0.35, 0.95, float(t) / tell)
	paw.gain = 1.1
	paw.goal = over + Vector3(0, 9.5 + 2.2 * hold, -1.5 * hold) + _tremble(0.25 * hold)
	paw.curl_to = -0.45
	paw.tilt_to = -1.0
	paw.heat = float(t) / tell
	_push += Vector3(-0.2 * hold, -0.16 * paw.side * hold, 0.12 * paw.side * hold)
	if t == tell - GLINT_FRAMES:
		main.glint(paw.pos + Vector3(0, 1.0, 1.5), 7.0)


func _bring_down(paw: Paw, t: int, strike: int, down: Vector3) -> void:
	if t == strike:
		paw.from = paw.pos
		main.sfx.play("swing_heavy")
	paw.driven = true
	paw.pos = paw.from.lerp(down, pow((t - strike + 1.0) / (CLAW_STRIKE + 1.0), 1.9))
	paw.curl_to = 0.45
	paw.tilt_to = 0.1
	paw.tilt = lerpf(paw.tilt, 0.1, 0.35)
	_push += Vector3(0.36, 0.2 * paw.side, -0.1 * paw.side)


func _claw(t: int, paw: Paw) -> bool:
	var tell := 44 if _fury else 54
	var gap := 30
	var rest := 56 if _fury else 74
	if t == 0:
		_aims.clear()
		_seize(paw)
		_mark(_claw_spot(paw), CLAW_RADIUS, tell, "")
		main.sfx.play("groan")
	if _fury and t == gap:
		var other: Paw = _trunk.paws.filter(func(p: Paw) -> bool: return p != paw)[0]
		if other.able():
			_seize(other)
			_mark(_claw_spot(other), CLAW_RADIUS, tell, "")
	_forth_to = LUNGE
	for i in _hands.size():
		var hand := _hands[i]
		var beat := t - gap * i
		_follow(i, beat, tell, _claw_spot(hand))
		var down := _aims[i] + Vector3(0, Paw.PALM, -1.4)
		hand.resting = beat > tell and beat < tell + rest
		if beat < tell - CLAW_STRIKE:
			_raise(hand, beat, tell, Vector3(_aims[i].x + 8.0 * hand.side, 0, -3.2))
		elif beat <= tell:
			_bring_down(hand, beat, tell - CLAW_STRIKE, down)
			if beat == tell:
				main.crash(_aims[i], CLAW_RADIUS, "Claw slam", 0.95, false)
				main.hazards.scratch(_aims[i] + Vector3(0, 0, 0.6), Vector3(0.2 * hand.side, 0, 1), 4.5, 3.4)
				main.sfx.play("land")
				main.arena.burst(_aims[i], 2.0)
				if _hands.is_empty():
					return true
		elif beat < tell + rest:
			if beat == tell + 1:
				_dig(hand, 1.0)
			hand.goal = down
			_push.x += 0.14
		else:
			hand.busy = false
			hand.resting = false
	return t >= tell + rest + gap * (_hands.size() - 1) + 12


func _swipe(t: int, paw: Paw) -> bool:
	var tell := 36 if _fury else 44
	var across := 20
	var turn := tell + across + 18
	var passes := 2 if _fury else 1
	var i := mini(t / turn, passes - 1)
	var beat := t - i * turn
	var way := paw.side * (2.0 * i - 1.0)
	if t == 0:
		_seize(paw)
		_aims = [Vector3(clampf(_body.x + 6.5 * paw.side, -EDGE + 7.0, EDGE - 7.0), 0, SHORE + SWIPE_DEEP - 0.4)]
		main.sfx.play("groan")
	if beat == 0:
		main.hazards.warn_lane(_aims[0], SWIPE_DEEP, way, 18 if i else tell, SWIPE_LONG + 0.8)
	beat += i * (tell - 18)
	_forth_to = LUNGE
	var u := smoothstep(0.0, 1.0, float(beat - tell) / across)
	if beat < tell:
		var out := _arc(paw, way, 0.0)
		paw.goal = out + Vector3(0, 3.2 * (1.0 - smoothstep(tell - 10.0, tell, beat)), -1.0) + _tremble(0.2 * float(beat) / tell)
		paw.gain = 1.7
		paw.curl_to = -0.35
		paw.tilt_to = -0.35
		paw.heat = float(beat) / tell
		_push += Vector3(-0.06, 0.24 * -way, 0.1 * -way)
		if beat == tell - GLINT_FRAMES:
			main.glint(paw.pos + Vector3(0, 1.0, 1.5), 7.0)
	elif beat <= tell + across:
		if beat == tell:
			main.sfx.play("swing_heavy")
			main.sfx.play("scrape")
		paw.driven = true
		paw.pos = paw.was.lerp(_arc(paw, way, u), 0.55)
		paw.curl_to = 0.3
		paw.tilt_to = 0.05
		_push += Vector3(0.12, 0.3 * way, -0.1 * way)
		main.hit_box(Vector3(paw.pos.x, 0, _aims[0].z), Vector2(2.3, SWIPE_DEEP), "Claw swipe")
		if beat % 3 == 0:
			main.hazards.scratch(paw.pos + Vector3(0, 0, 2.4), Vector3(way, 0, 0.2 * cos(PI * u)), 4.2, 3.0)
			main.hazards.rocks(Build.flat(paw.pos) + Vector3(0, 0, 2.0), 2, 0.28, 0.8)
			main.jolt(0.24)
	else:
		paw.goal = _arc(paw, way, 1.0)
		paw.resting = true
	return i == passes - 1 and beat >= tell + across + 44


func _arc(paw: Paw, way: float, u: float) -> Vector3:
	var x := _aims[0].x + way * (u * 2.0 - 1.0) * (SWIPE_LONG - 1.5)
	var root := Vector3(_body.x + Paw.SHOULDER.x * paw.side, 0, HOME.z + LUNGE)
	var spot := Vector3(x, 0, SHORE + 0.6 + 2.6 * sin(PI * u))
	return root + (spot - root).limit_length(CLAW_REACH + 0.6) + Vector3(0, Paw.PALM, 0)


func _toss(t: int, paw: Paw, tank: Dictionary) -> bool:
	var tell := 74 if _fury else 84
	var grab := 30
	var release: int = tell - main.hazards.FLIGHT
	if t == 0:
		_seize(paw)
		main.sfx.play("groan")
	_forth_to = TOSS_LUNGE
	if t < grab:
		paw.goal = tank.pos + Vector3(0, 2.4 - 1.0 * float(t) / grab, -2.2)
		paw.gain = 1.8
		paw.curl_to = -0.3
		_push.x += 0.18
	elif t == grab:
		var prey: Node3D = main.arena.take_car(tank)
		if prey == null:
			return true
		main.tear(paw.pos)
		main.hazards.boulder(_ahead(10.0), tell - grab, paw, prey, 0.0, func() -> Vector3: return paw.pos + Vector3(0, -0.6, 2.2), _ahead.bind(10.0))
	elif t < release:
		var hold := float(t - grab) / (release - grab)
		paw.goal = Vector3(_body.x + 14.0 * paw.side, 10.5, -4.5) + _tremble(0.2 * hold)
		paw.gain = 0.9
		paw.heat = hold
		paw.curl_to = 0.8
		paw.tilt_to = -0.5
		_push += Vector3(-0.2 * hold, -0.16 * paw.side, 0)
	elif t < release + 10:
		paw.goal = Vector3(_body.x + 5.0 * paw.side, 5.0, -4.0)
		paw.gain = 5.0
		paw.curl_to = -0.4
		paw.tilt_to = 0.3
		_push += Vector3(0.36, 0.2 * paw.side, 0)
	else:
		paw.busy = false
	return t >= tell + 16


func _quarry(t: int, head: Head) -> bool:
	var side := signf(LANES[head.lane].home.x)
	var inside := 42
	var out := 66
	var tell := 72 if _fury else 84
	var release: int = out + tell - main.hazards.FLIGHT
	var hole := Vector3(main.street.SIDE * side, main.street.HOLE.y, main.street.HOLE.z)
	var into := Vector3(side, -0.02, 0.0)
	if t == 0:
		_enlist(head)
		main.sfx.play("groan")
	head.gain = 1.9
	if t < inside - 8:
		head.goal = hole - into * 8.0
		head.look_to = into
		head.jaw_to = 0.8
	elif t < inside:
		if t == inside - 8:
			_launch(head)
		_plunge(head, head.from.lerp(hole - into * 1.2, pow((t - inside + 9.0) / 8.0, 1.6)), into, 0.9)
	elif t < out - 10:
		if t == inside:
			main.tear(hole)
			main.jolt(0.5)
			main.sfx.play("bite")
		if t % 5 == 0:
			main.hazards.rocks(hole - into, 2, 0.2, 0.9)
			main.jolt(0.16)
		_plunge(head, hole - into * (1.2 + 0.5 * sin(t * 0.9)), into, 0.75)
	elif t <= out:
		if t == out - 10:
			head.from = head.pos
			main.tear(hole)
		_plunge(head, head.from.lerp(hole - into * 9.0, smoothstep(0.0, 1.0, (t - out + 10.0) / 10.0)), into, 0.5)
		if t == out:
			main.hazards.boulder(_ahead(10.0), tell, head, null, QUARRY_RADIUS, _jaws.bind(head), _ahead.bind(10.0))
	elif t < release:
		var hold := float(t - out) / (release - out)
		head.goal = Vector3(clampf(_body.x + 13.0 * side, -EDGE, EDGE), 11.0 + 1.5 * hold, -8.0 - 2.0 * hold) + _tremble(0.2 * hold)
		head.look_to = _bare(head, main.player.position)
		head.jaw_to = 0.5
		_heat(head, t - out, release - out)
	else:
		head.goal = Vector3(clampf(_body.x + 11.0 * side, -EDGE, EDGE), 9.0, -3.0)
		head.gain = 4.0 if t < release + 10 else 1.4
		head.look_to = _bare(head, main.player.position, -0.1)
		head.jaw_to = 1.0 if t < release + 16 else 0.3
	return t >= out + tell + 24


func _plunge(head: Head, at: Vector3, way: Vector3, jaw: float) -> void:
	head.driven = true
	head.pos = at
	head.look_to = way
	head.jaw_to = jaw


func _jaws(head: Head) -> Vector3:
	return head.pos + head.look * 2.4 * head.size + Vector3.DOWN * 0.7


func _tide(t: int) -> bool:
	var tell := 62 if _fury else 74
	var waves := 2 if _fury else 1
	var gap := 50
	if t == 0:
		var area: Rect2 = main.stage.ground[0]
		main.hazards.warn_rake(Vector3(0, 0, SHORE), Vector3(0, 0, area.end.y), area.size.x * 0.5, tell, "warning", 40)
		main.sfx.play("groan")
	if t < tell:
		var hold := smoothstep(0.0, 1.0, float(t) / tell)
		_push.x -= 0.3 * hold
		_brace_to = 1.0
		_depth_to = 0.9 * hold
		for head in whole():
			head.goal += Vector3(0, 1.0, -4.0 * hold)
			head.jaw_to = 0.7
	else:
		_depth_to = 0.0
		_forth_to = LUNGE * (1.0 - smoothstep(tell + 16.0, tell + 40.0, t))
		_push.x += 0.38 * (1.0 - smoothstep(tell + 10.0, tell + 40.0, t))
	for head in whole():
		if head.kind == "poison" and not head.busy and t < tell + gap * waves:
			head.goal += Vector3(0, 2.0, -5.0)
	if t >= tell and (t - tell) % gap == 0 and (t - tell) / gap < waves:
		main.plunge(Vector3(_body.x, 0, SHORE - 2.5), 6.0, 1.3)
		main.hazards.tide(SHORE - 1.3, main.stage.ground[0].end.y, main.stage.ground[0].size.x * 0.5 + 1.0)
	if t == tell + 46:
		main.arena.restock(3)
		for i in 4:
			main.hazards.patch("water", main.clamp_to_street(Vector3(-15.0 + 10.0 * i, 0, rng.randf_range(0.0, 10.0)), 2.0), 3.4, 800)
	return t >= tell + gap * (waves - 1) + 74


func _beam(t: int, king: Head) -> bool:
	var tell := 60 if _fury else 72
	var pace := 40 if _fury else 48
	var gap := 26
	if t == 0:
		_enlist(king)
		_aims = [Vector3(signf(main.player.position.x + 0.01), 0, 0)]
		main.sfx.play("stoke")
	var turn := pace + gap
	var i := maxi(t - tell, 0) / turn
	var beat := t - tell - i * turn
	var way := -_aims[0].x * (1.0 if i % 2 == 0 else -1.0)
	var area: Rect2 = main.stage.ground[0]
	if t == 0 or t > tell and i < BEAM_SWEEPS - 1 and beat == pace:
		var next := way if t == 0 else -way
		main.hazards.warn_lane(Vector3(0, 0, area.get_center().y), area.size.y * 0.5, next, tell if t == 0 else gap, EDGE + 3.0, BEAM[0 if t == 0 else i + 1])
	king.element = BEAM[mini(i + int(beat >= pace), BEAM_SWEEPS - 1)]
	var part := smoothstep(0.0, 1.0, clampf(float(beat) / pace, 0.0, 1.0)) if t >= tell else 0.0
	var angle := way * BEAM_ANGLE * (part * 2.0 - 1.0) if i < BEAM_SWEEPS else -way * BEAM_ANGLE
	var aim := Vector3(sin(angle), -0.05, cos(angle))
	king.gain = 2.4
	king.goal = Vector3(_body.x - 2.5 * sin(angle), 3.6, SHORE - 4.2)
	king.look_to = aim
	king.jaw_to = 1.05 if t > tell - 14 else 0.3 + 0.5 * float(t) / tell
	king.heat = maxf(king.heat, clampf(float(t) / tell, 0.0, 1.0))
	if t == tell - GLINT_FRAMES:
		main.glint(king.eye(), 9.0)
	_exhale(mini(t, tell), tell, 1)
	for head in whole():
		if not head.busy:
			head.goal += Vector3(signf(LANES[head.lane].home.x) * 1.5, 1.5, -3.0) if head.kind != "poison" else Vector3(0, -2.8, -3.8)
	if t >= tell and i < BEAM_SWEEPS:
		if beat < pace:
			king.look = king.look.slerp(aim, 0.8).normalized()
		if beat == 0:
			main.hazards.ray(_muzzle.bind(king), _reach.bind(king), pace, king.element)
	king.resting = t > tell + turn * BEAM_SWEEPS - gap
	return t >= tell + turn * BEAM_SWEEPS + 30


func _reach(king: Head) -> Vector3:
	var from := Build.flat(_muzzle(king))
	return main.arena.cover(from, _edge(from, Build.flat(king.look).normalized())) + Vector3.UP * 0.9


func _claw_spot(paw: Paw) -> Vector3:
	var hero := _ahead(6.0)
	var root := Vector3(_body.x + Paw.SHOULDER.x * paw.side, 0, HOME.z + LUNGE + 0.8)
	return main.clamp_to_street(root + (hero - root).limit_length(CLAW_REACH), 1.0)


func _rend(t: int, paw: Paw) -> bool:
	var tell := 46 if _fury else 58
	var again := tell + 40
	var last := tell if not _fury else again + tell
	if t == 0:
		_seize(paw)
		_aim_rend(paw, tell)
	if _fury and t == again:
		var other: Paw = _trunk.paws.filter(func(p: Paw) -> bool: return p != paw)[0]
		if not other.able():
			return true
		paw.release()
		_seize(other)
		_aim_rend(other, tell)
	var hand := _hands[-1]
	var beat := t if t < again or not _fury else t - again
	_forth_to = 2.5
	var down := _aims[0] + Vector3(0, Paw.PALM, -1.4)
	if beat < tell - CLAW_STRIKE:
		_raise(hand, beat, tell, Vector3(_aims[0].x + 6.0 * hand.side, 0, -3.2))
	elif beat <= tell:
		_bring_down(hand, beat, tell - CLAW_STRIKE, down)
		if beat == tell:
			main.crash(_aims[0], 2.6, "Claw rend", 0.95, false)
			main.hazards.scratch(_aims[0] + Vector3(0, 0, 1.0), Vector3(0, 0, 1), 4.0, 3.4)
			main.hazards.patch("water", _aims[0], 3.4, 700)
			main.hazards.spray("spatter", _aims[0], 2.0)
			for i in range(1, _aims.size()):
				main.hazards.rend(_aims[0], _aims[i], REND_HALF, REND_TIME)
	else:
		if beat == tell + 1:
			_dig(hand, 1.0)
		hand.goal = down
		hand.curl_to = 0.9
		hand.resting = true
	return t >= last + 70


func _aim_rend(paw: Paw, tell: int) -> void:
	var from := Vector3(clampf(_body.x + 8.0 * paw.side, -EDGE, EDGE), 0, SHORE + 1.2)
	var way := Build.flat(_ahead(12.0) - from).normalized()
	way.z = maxf(way.z, 0.35)
	_aims = [from]
	for i: int in [-1, 0, 1]:
		var turned := way.normalized().rotated(Vector3.UP, i * REND_FAN)
		turned.z = maxf(turned.z, 0.05)
		_aims.append(_edge(from, turned.normalized()))
		_warn_line(from, _aims[-1], REND_HALF, tell, REND_TIME)
	main.sfx.play("groan")


func _sweep(t: int, head: Head) -> bool:
	var tell := 48 if _fury else 60
	var across := 34 if _fury else 42
	var turn := tell + across + 8
	var last := not _fury
	if t == 0:
		_enlist(head)
		_aims = [Vector3(0, 0, clampf(main.player.position.z, SHORE + SWEEP_HALF, main.stage.ground[0].end.y - 2.0)), Vector3(signf(_home(head).x + 0.01), 0, 0)]
		_marks.append(main.hazards.warn_lane(_aims[0], SWEEP_HALF, -_aims[1].x, tell, EDGE + 3.0, head.element))
		main.sfx.play("groan")
	if t < tell - LOCK_LINE * 2:
		_aims[0].z = clampf(main.player.position.z, SHORE + SWEEP_HALF, main.stage.ground[0].end.y - 2.0)
		_marks[0].position.z = _aims[0].z
	var side := _aims[1].x
	if _fury and t >= turn:
		if t == turn:
			main.hazards.warn_lane(_aims[0], SWEEP_HALF, side, 40, EDGE + 3.0, head.element)
		t -= turn
		tell = 40
		side = -side
		last = true
	var rest := tell + across + (44 if _fury else 60)
	var low := head.low(0.15)
	head.resting = last and t > tell + across and t < rest
	if t < tell:
		var hold := clampf((t - tell * 0.5) / (tell * 0.5), 0.0, 1.0)
		head.goal = _aims[0] + Vector3(EDGE * side, low, -2.5 * (1.0 - hold)) + _tremble(0.18 * hold)
		head.gain = 1.8
		head.look_to = Vector3(-side * 0.75, -0.15, 0.75).normalized()
		head.jaw_to = 0.9
		_heat(head, t, tell)
	elif t <= tell + across:
		var u := smoothstep(0.0, 1.0, float(t - tell) / across)
		head.driven = true
		if t == tell:
			_launch(head)
			main.sfx.play("scrape")
		head.pos = head.from.lerp(_aims[0] + Vector3(-EDGE * side, low, 0), u)
		head.look_to = Vector3(-side, -0.1, 0.35).normalized()
		head.jaw_to = 0.9
		main.hit_box(Vector3(head.pos.x, 0, _aims[0].z), Vector2(2.4, SWEEP_HALF), "Neck sweep", head.element)
		if t % 5 == 0:
			main.touch(head.element, Build.flat(head.pos), 2.0)
		if _hits_cover(head, head.pos, 1.3):
			return true
		if t % 4 == 0:
			main.hazards.rocks(Build.flat(head.pos), 1, 0.24, 0.8)
			main.hazards.spray("spatter", Build.flat(head.pos), 0.5)
			main.street.crush(head.pos, 2.6)
			main.jolt(0.26)
	elif t < rest:
		head.goal = _aims[0] + Vector3(-EDGE * side * (0.92 if last else 1.0), low, 0)
		head.gain = 1.6
		head.look_to = Vector3(-side * 0.3, -0.35, 1.0).normalized()
	return t >= rest + 12


func _dive(t: int) -> bool:
	var sink := 46
	var swim := 58 if _fury else 74
	var burst := sink + swim
	var rest := 60 if _fury else 86
	if t == 0:
		main.sfx.play("groan")
		main.plunge(_body + Vector3(0, 0, 3.0), 7.0, 0.7)
	if t < burst - 14:
		_depth_to = DEEP
	if t == sink:
		_aims = [Vector3(clampf(main.player.position.x, -WANDER - 4.0, WANDER + 4.0), 0, SHORE + 2.5)]
		main.hazards.warn_circle(_aims[0], SURGE_RADIUS, swim)
	if t >= sink and t < burst:
		_body.x = lerpf(_body.x, _aims[0].x, 0.07)
		if t % 5 == 0:
			main.hazards.spray("spatter", Vector3(_body.x + rng.randf_range(-3, 3), 0.3, -9.0), 1.1)
			main.jolt(0.14)
	if t >= burst - 14:
		_depth_to = 0.0
		_depth = lerpf(_depth, 0.0, 0.16)
	for head in whole():
		if t < burst - 30:
			head.goal.z = _body.z + 3.0
			head.gain = 1.5
			head.look_to = Vector3(0, -0.6, 0.8).normalized()
		elif t < burst:
			head.goal = _home(head) + Vector3(0, _depth * 1.7, 0)
			head.goal.z = minf(head.goal.z, SHORE - 3.5)
			head.gain = 3.0
			head.jaw_to = 0.9
		elif t < burst + rest:
			var low := LANES[head.lane].home as Vector3
			head.goal = Vector3(_bank(head), head.low(0.25) + 0.25 + 0.2 * sin(t * 0.12 + head.id), SHORE + 3.4 + 0.25 * absf(low.x) - head.twin * 1.5)
			head.gain = 1.4
			head.look_to = Vector3(low.x * 0.02, -0.25, 1.0).normalized()
			head.jaw_to = 0.45
			head.resting = head.pos.y < head.low() + 1.0
	if t > sink - 8 and t < burst - 30:
		var king := crown()
		king.goal = Vector3(_body.x, HORNS_UP, SHORE - 3.0)
		king.look_to = Vector3(0, 0.1, 1)
		king.gain = 4.0
		if t % 3 == 0:
			for side: float in [-1.0, 1.0]:
				main.hazards.spray("spatter", Vector3(king.pos.x + side * 2.2, 0.1, king.pos.z), 0.55, Color.WHITE, Vector3(side, 0.7, 0.4))
	if t == burst:
		main.landing(_aims[0], SURGE_RADIUS, "Surge")
		main.sfx.play("splash")
		main.plunge(_aims[0] + Vector3(0, 0, -2.5), 9.0, 1.5)
		main.street.ripple(_body, 1.2)
		main.arena.restock(3)
		for i in 3:
			main.hazards.patch("water", main.clamp_to_street(_aims[0] + Vector3((i - 1) * 8.0, 0, 4.0 + 3.0 * (i % 2)), 2.0), 3.6, 900)
		if _fury:
			main.hazards.ring(_aims[0], 34)
	return t >= burst + rest + 8
