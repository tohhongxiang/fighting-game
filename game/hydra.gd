extends "res://hydra_moves.gd"

const STUMP_FRAMES := Head.STUMP_FRAMES
const REVENGE_GAP := 16
const LAST_BAG := ["cascade", "thrash", "tempest", "chain", "chain", "slam", "sweep", "prism", "claw", "swipe", "rend", "toss", "beam", "tide", "beam"]
const LAST_RARE := ["thrash", "prism", "beam", "tempest", "cascade"]
const BAG := ["chain", "slam", "sweep", "prism", "claw", "swipe", "rend", "toss", "quarry", "beam", "tide", "dive"]
const ALONE := ["prism", "beam", "tide", "dive"]
const HUSH := ["_dive", "_roar", "_hunger", "_beam", "_tide", "_prism", "_despair", "_cascade", "_gasp"]
const LAST_HUSH := ["_roar", "_despair", "_cascade", "_gasp"]
const LAST_ALONE := ["gasp"]
const TINTED := ["_tempest", "_prism", "_beam"]
const CLEAR := 6.0
const STALE := 100
const PATIENCE := 60
const SOLO_MOST := 2
const SIGNS := ["warning", SOLO, "splat"]
const CROWD := 4
const SOLO_GAP := 60
const PAUSE := Vector2i(130, 75)
const LAST_PAUSE := 4
const LAST_GAP := 10
const BREATHLESS := 8
const ROLL_LEAST := 4
const WINDED := 600
const SPENT := 780
const GASP := 116
const SAG := 40
const GRIP := 78
const CRY := 118
const DESPAIR := 176
const ROLL_TELL := 42
const ROLL_GAP := 14
const HUNT_GAP := 20
const ROLL_TURN := 62
const ROLL_REST := Vector2i(90, 24)
const ROLL_WIDE := 0.82
const THRASH_APART := 8.4
const STORM_HALF := 3.7
const OWN_POWER := 0.6
const LAST_POWER := 0.9
const KING_POWER := 0.55

var _act_wait := 60
var _bag: Array[String] = []
var _next := ""
var _waited := 0
var _beats := 0
var _opened := false
var _opening := false
var _spin := 0.0


func tick() -> void:
	if fallen >= FALL_FRAMES:
		return
	_clock += 1
	_tick_lit()
	_forth_to = ASHORE * _ashore_to
	_brace_to = 0.0
	_swell = lerpf(_swell, 0.0, 0.08)
	for paw in _trunk.paws:
		paw.driven = false
	for head: Head in heads.duplicate():
		head.heat = move_toward(head.heat, 0.0, 0.05)
		head.numb = maxi(head.numb - 1, 0)
		head.driven = false
		head.waits = false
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
	if kneel > 0 or not _dire or _doing(["_gasp"]):
		_rested = main.frame
	if _dire:
		main.hazards.dry(SIGNS, CLEAR, STALE)
	_settle()


func _live(head: Head) -> void:
	head.age += 1
	if health <= 0.0:
		return
	if head.life == Life.STUMP and head.age >= head.span:
		_regrow(head)
	elif head.life == Life.GROWING and head.age >= GROW_FRAMES + (REVENGE_GAP if head.twin > 0.0 else 0):
		head.life = Life.WHOLE
		if kneel == 0 and _depth < 1.0 and not _doing(LAST_HUSH if _dire else HUSH):
			_begin(head, _strike)


func _tick_attack() -> void:
	if not _attack.is_valid():
		_pause = 0 if desperate() and not _dire else _pause - 1
		if _pause <= 0:
			_choose()
		return
	if _attack.get_bound_arguments().any(func(a: Variant) -> bool: return a is Object and not a.able()):
		_stop()
		_pause = 10
		return
	if _attack.call(_t):
		_stop()
		_pause = LAST_PAUSE if _dire else PAUSE.y if _fury else PAUSE.x
	_t += 1


func _begin(head: Head, deed: Callable) -> void:
	head.release()
	head.marks.clear()
	head.busy = true
	head.clock = 0
	head.fury = _fury
	head.deed = deed.bind(head)
	_solo_gap = maxi(_solo_gap, LAST_GAP if _dire else SOLO_GAP)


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
	if _solo_gap > 0 or _attack.is_valid() and _t == 0 or _solos() >= SOLO_MOST + int(_fury) + int(_dire) or _crowded():
		return
	var due := heads.filter(func(h: Head) -> bool: return h.wait <= 0 and h.able() and not h.busy and not h in _team and not h in _attack.get_bound_arguments())
	due.sort_custom(func(a: Head, b: Head) -> bool: return a.wait < b.wait)
	if not due.is_empty() and _next == "" and not _doing(LAST_HUSH if _dire else HUSH):
		_begin(due[0], _own_deed(due[0]))


func _crowded() -> bool:
	return _dire and SIGNS.reduce(func(sum: int, kind: String) -> int: return sum + main.hazards.count(kind), 0) >= CROWD


func _own_deed(head: Head) -> Callable:
	var own: Dictionary = {acid = _spit, lightning = _storm, cold = _frost, fire = _breath, poison = _fumes}
	if head.kind == "crown" and _ready_heads(Vector3.ZERO, "fire").is_empty() and rng.randf() < (KING_POWER if _dire else 0.5):
		return _breath
	if _dire and head.kind != "fire" and _tints().any(func(e: String) -> bool: return e != head.kind):
		return _strike
	var hungry: bool = head.kind == "fire" and not stumps().is_empty()
	return own[head.kind] if own.has(head.kind) and (hungry or rng.randf() < (LAST_POWER if _dire else OWN_POWER)) else _strike


func _tints() -> Array:
	var shown := heads.filter(func(h: Head) -> bool: return h in _team and _doing(TINTED) or h.deed.is_valid() and h.deed.get_method() != "_strike").map(func(h: Head) -> String: return h.element)
	return shown.filter(func(e: String) -> bool: return e != "fire")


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


func _choose() -> void:
	_fury = furious()
	_t = 0
	if desperate() and not _dire:
		_last = "despair"
		_attack = _despair
		return
	if _last == "" or _fury and not _enraged:
		_last = "roar"
		_attack = _hunger if _greeting else _roar
		return
	_waited += 1
	if _next == "" and (_beats >= BREATHLESS or main.frame - _rested > WINDED):
		_next = "gasp"
	var alone := LAST_ALONE if _dire else ALONE
	if _next == "" or _waited > PATIENCE and not _next in alone:
		_next = _pick()
		_waited = 0
	if _next in alone and _solos() > 0:
		var paw := _ready_paw(main.player.position)
		if _dire and paw and not _last in ["claw", "rend"] and main.frame - _rested < SPENT:
			_last = "claw" if Coast.at(main.player.position) < CLAW_LINE else "rend"
			_attack = (_claw if _last == "claw" else _rend).bind(paw)
		return
	var options := _options()
	var title := _next
	if title in ["prism", "beam"] and crown().busy or _crowded():
		return
	if options.has(title):
		_attack = options[title]
		_last = title
		_beats = 0 if title == "gasp" else _beats + int(_dire)
	elif title in ["chain", "slam"] and whole().size() >= TEAM:
		return
	_next = ""


func _pick() -> String:
	var options := _options()
	options.erase("gasp")
	if options.size() > 1:
		options.erase(_last)
	var hero: Vector3 = main.player.position
	var lure: String = ("beam" if _fury else "prism") if _last == "roar" else ["claw", "swipe"][rng.randi() % 2] if Coast.at(hero) < CLAW_LINE and rng.randf() < 0.3 else ""
	for rare: String in LAST_RARE if _dire else []:
		if options.has(rare) and rare in _bag and not (rare in ["prism", "beam"] and crown().busy):
			lure = rare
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
		if Coast.at(hero) < CLAW_LINE:
			options.claw = _claw.bind(paw)
			options.swipe = _swipe.bind(paw)
	for hand in _trunk.paws:
		var tanks: Array[Dictionary] = main.arena.near(main.arena.cars, _frame * Vector3(Paw.SHOULDER.x * hand.side, 0, HOME.z + TOSS_LUNGE), TOSS_REACH).filter(func(c: Dictionary) -> bool: return c.fuse < 0 and c.drop == 0 and hero.distance_to(c.pos) > 4.0)
		if hand.able() and not tanks.is_empty():
			options.toss = _toss.bind(hand, tanks[0])
	if not _dire and not edge.is_empty():
		options.quarry = _quarry.bind(edge[0])
	if not _dire and stumps().is_empty() and heads.all(func(h: Head) -> bool: return h.numb == 0 and h.life != Life.GROWING):
		options.dive = _dive
	if _dire:
		options.gasp = _gasp
		if main.frame - _rested < FRESH and ready.size() >= mini(ROLL_LEAST, whole().size()):
			options.cascade = _cascade
		if main.frame - _rested < FRESH and ready.size() > 1:
			options.thrash = _thrash
		var pair := [_brewer(["acid", "poison"]), _brewer(["fire", "lightning"])]
		if _tints().is_empty() and pair.all(func(h: Head) -> bool: return h.able() and not h.busy):
			options.tempest = _tempest.bindv(pair)
	return options


func _draw_from(options: Dictionary) -> String:
	var open := func(title: String) -> bool: return options.has(title)
	if not _bag.any(open):
		_bag.assign(LAST_BAG if _dire else BAG)
	var ready: Array = _bag.filter(open)
	return ready[rng.randi() % ready.size()]


func _brewer(kinds: Array) -> Head:
	var able := whole().filter(func(h: Head) -> bool: return h.able() and not h.busy and h.kind in kinds)
	return crown() if able.is_empty() else able[rng.randi() % able.size()]


func _despair(t: int) -> bool:
	if t == 0:
		_call_off()
		main.hazards.clear(LIVE + [SOLO, BREATH, "splat", "glob", "tide", "ring"])
		main._camera.shot = main.cinema.despair
		main.sfx.play("groan")
	if t < GRIP:
		_forth_to -= SLIDE
	if t < SAG:
		_push.x += 0.34
	elif t < GRIP:
		_push.x += 0.3 + 0.03 * sin(t * 0.9)
		_dread_to = 0.4
	elif t < CRY:
		_push.x -= 0.28 * smoothstep(GRIP, CRY, t)
	if t in [SAG, SAG + 16, SAG + 30]:
		main.street.ripple(_body + _frame.basis * Vector3(0, 0, 3), 0.9)
		main.hazards.spray("water", _body + _frame.basis * Vector3(rng.randf_range(-8, 8), 0.3, 3.0), 1.6)
	if t == GRIP:
		_ashore_to = 1.0
		_trunk.paws[0].ashore_to = 1.0
	elif t == GRIP + 15:
		_trunk.paws[1].ashore_to = 1.0
		main.plunge(_body + _frame.basis * Vector3(0, 0, 4.0), 8.0, 1.3)
	if t == CRY:
		_howl()
	if t >= CRY and t < DESPAIR - 24:
		_push.x += 0.1
		if (t - CRY) % 9 == 0:
			main.hazards.wave(_muzzle(crown()), 30.0, BLOOD)
			main.jolt(0.45)
	for head in whole():
		_mourn(head, t)
	if t == DESPAIR - 20:
		main.curtain()
	return t >= DESPAIR


func _howl() -> void:
	_dire = true
	_fury = true
	_enraged = true
	_dread_to = 1.0
	_next = "cascade"
	main.despair(_muzzle(crown()))
	main.scream(_muzzle(crown()))
	_jar(Vector3(0.1, 0, 0))
	_grapple(1.4)
	for side: float in [-1.0, 1.0]:
		main.plunge(_body + _frame.basis * Vector3(side * 10.0, 0, 0.0), 9.0, 1.2)


func _mourn(head: Head, t: int) -> void:
	head.numb = 0
	var late := 3 * absi(head.lane - 2)
	if t < GRIP + late:
		head.goal = _shored(_bank(head), head.low(0.34) + 0.12 * sin(t * 0.3 + head.id), _strand() + (6.5 if head.kind == "crown" else 4.6 - head.twin))
		head.gain = 1.5
		head.look_to = _frame.basis * Vector3(0.06 * sin(t * 0.2 + head.id), -0.34, 1.0).normalized()
		head.jaw_to = 0.35
	elif t < CRY:
		var u := smoothstep(GRIP + late, CRY, t)
		head.goal = _home(head) + _frame.basis * Vector3(0, -2.0 * (1.0 - u), -4.5 * u)
		head.gain = 1.5
		head.coil_to = 0.8 * u
		head.look_to = _bare(head, main.player.position, lerpf(-0.3, 0.1, u))
		head.jaw_to = 0.1
	elif t < DESPAIR - 24:
		head.goal = _home(head) + _frame.basis * Vector3(1.6 * sin(t * 0.45 + head.id), 0.6 if head.kind == "crown" else 1.6, 5.0)
		head.gain = 2.6
		head.look_to = (_bare(head, main.player.position, 0.3) + Vector3(0.3 * sin(t * 0.6 + head.id), 0, 0)).normalized()
		head.jaw_to = 1.2
		head.heat = 1.0
		if (t - CRY) == 4 + 4 * head.lane:
			main.hazards.wave(_muzzle(head), 14.0, head.glow())
			main.hazards.flash(_muzzle(head), 7.0, head.glow(), main.hazards.FLARE, 9)
			main.sfx.play("cry")
	else:
		_cock(head, 1.0)


func _cock(head: Head, load: float) -> void:
	head.waits = true
	head.goal = _home(head) + _frame.basis * Vector3(0, 0.8, -4.5) * load
	head.gain = 1.8
	head.coil_to = 0.8 * load
	head.look_to = _bare(head, main.player.position)
	head.jaw_to = 0.45


func _cascade(t: int) -> bool:
	if t == 0:
		_opening = not _opened
		_opened = true
		_aims = [Vector3(1.0 if main.player.position.x > 0.0 else -1.0, 0, 0)]
		for head in _ready_heads(Vector3.ZERO):
			_enlist(head)
			head.start = -1
		_team.sort_custom(func(a: Head, b: Head) -> bool: return (_root(a) * _frame).x * _aims[0].x < (_root(b) * _frame).x * _aims[0].x)
		main.sfx.play("groan")
	var row := _team.size()
	var turn := (row - 1) * ROLL_GAP + ROLL_TURN
	var over := turn + (row - 1) * HUNT_GAP + ROLL_TELL + (ROLL_REST.x if _opening else ROLL_REST.y)
	var team := _team.duplicate()
	for i in row:
		if not is_instance_valid(team[i]) or not team[i].able() or not team[i].busy:
			continue
		var head: Head = team[i]
		var again: int = turn + (row - 1 - i) * HUNT_GAP
		var from := again if t >= again else i * ROLL_GAP
		if t < from or from != again and t >= from + ROLL_TELL + 18:
			_cock(head, 0.8)
			continue
		var spot := _ahead(6.0)
		if row > 3 and from != again:
			spot = main.clamp_to_street(Coast.point(_turn + _aims[0].x * lerpf(-ROLL_WIDE, ROLL_WIDE, (i + 0.5) / row), Coast.at(spot)), 1.5)
		if t == from:
			head.aims = [spot]
			head.marks = [main.hazards.warn_circle(spot, BITE_RADIUS, ROLL_TELL)]
		elif t < from + ROLL_TELL - LOCK_FRAMES:
			head.aims[0] = spot
			head.marks[0].position = spot + Vector3.UP * head.marks[0].position.y
		if _bite(head, t - from, ROLL_TELL, over - from - ROLL_TELL if from == again else 8, head.aims[0], "Rolling chain", BITE_RADIUS):
			head.release()
	return t > over + 10


func _thrash(t: int) -> bool:
	var tell := 52
	var late := 16
	var across := 32
	var turn := tell + late + across + 8
	if t == 0:
		var ready := _ready_heads(Vector3.ZERO)
		ready.sort_custom(func(a: Head, b: Head) -> bool: return (_root(a) * _frame).x < (_root(b) * _frame).x)
		_enlist(ready[0])
		_enlist(ready[-1])
		_aims = [Vector3(1.0 if (main.player.position * _frame).x < 0.0 else -1.0, 0, 0), Vector3.ZERO, Vector3.ZERO]
		main.sfx.play("groan")
	var part := mini(t / turn, 1)
	var beat := t - part * turn
	tell -= 8 * part
	var way := _aims[0].x * (1.0 - 2.0 * part)
	if beat < tell - LOCK_LINE * 2:
		var near := _row(main.player.position)
		_aims[1] = Vector3(_span(), 0, near)
		_aims[2] = Vector3(_aims[1].x, 0, near + THRASH_APART * (1.0 if near < 11.5 else -1.0))
	var team := _team.duplicate()
	for i in team.size():
		if not is_instance_valid(team[i]) or not team[i].able() or not team[i].busy:
			continue
		var head: Head = team[i]
		var side := 1.0 if i == 1 else -1.0
		side *= 1.0 - 2.0 * part
		var row := _aims[1 if side == way else 2]
		var wait := tell + (0 if side == way else late)
		if beat == 0:
			head.marks = [main.hazards.warn_arc(row.x, row.z, BANDS + 0.1, SWEEP_HALF, -side, wait)]
		elif beat < tell - LOCK_LINE * 2:
			main.hazards.lay_arc(head.marks[0], row.x, row.z)
		if _drag(head, beat, wait, across, 56 if part else 40, side, row, part == 1, "Thrash"):
			head.release()
	if beat >= tell and beat < tell + late + across:
		_crawl(-way * 0.3 * sin(PI * (beat - tell) / (late + across)))
	return t >= turn + tell + late + across + 56 or not team.any(func(h: Variant) -> bool: return is_instance_valid(h) and h.able())


func _crawl(far: float) -> void:
	var to := clampf(_turn + far / SWIM_FAR, -TURN_MOST, TURN_MOST)
	for paw in _trunk.paws:
		if paw.able():
			paw.stand += to - _turn
			main.hazards.grind(paw.title(), Build.flat(paw.home()) + paw.ahead() * 2.4, 2.4)
	_steer(to)
	_push += Vector3(0.12, 0, -0.5 * far)
	if _clock % 6 == 0:
		main.street.ripple(_body + _frame.basis * Vector3(signf(far) * 9.0, 0, 1.0), 1.2 * absf(far) + 0.3)
		main.jolt(0.2)


func _tempest(t: int, brewer: Head, sparker: Head) -> bool:
	var globs := 5
	var pour := 20
	var tell := 44
	var light := pour + globs * 6 + tell
	if t == 0:
		_enlist(brewer)
		if sparker != brewer:
			_enlist(sparker)
		if brewer.kind == "crown":
			brewer.element = "acid"
		_aims.clear()
		_spin = rng.randf_range(0.0, TAU)
		main.sfx.play("stoke")
	var beat := t - pour
	if t < light - 10:
		_cock(brewer, 1.0)
		brewer.jaw_to = 1.1 if t > pour - 4 else 0.3
		_heat(brewer, mini(t, pour), pour)
	if beat >= 0 and beat % 6 == 0 and beat / 6 < globs:
		var i := beat / 6
		var out := Vector3.ZERO if i == 0 else Vector3(cos(_spin + i * TAU / (globs - 1)), 0, sin(_spin + i * TAU / (globs - 1))) * 7.0
		_aims.append(main.clamp_to_street(_ahead(14.0) + out, 1.5))
		main.hazards.glob(_muzzle(brewer), _aims[-1], tell, brewer.element, 4.2, 460)
		main.sfx.play("spit")
		_kick(brewer, 0.7)
	if t > pour + 30 and sparker.kind == "crown":
		sparker.element = "fire"
	if t > pour + 30:
		_cock(sparker, 1.0)
		sparker.goal.y += 1.5
		sparker.look_to = _bare(sparker, main.player.position, 0.25 if t < light + tell else -0.12)
		sparker.jaw_to = 1.1
		_heat(sparker, clampi(t - pour - 30, 0, tell), tell)
	for i in 3:
		var from := light + i * 10
		if t == from:
			_mark(_puddle(i), STORM_HALF, tell, sparker.element)
		elif t == from + tell:
			_ignite(sparker, _aims[globs + i])
	return t >= light + tell + 20 + 16


func _puddle(i: int) -> Vector3:
	var hero := _ahead(8.0)
	var row := _aims.slice(0, 5)
	row.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(hero) < b.distance_to(hero))
	return row[i]


func _ignite(head: Head, at: Vector3) -> void:
	_kick(head, 0.9)
	if head.element == "lightning":
		main.strike_bolt(_muzzle(head), at, STORM_HALF)
		return
	main.hazards.stream(at - Coast.out(at), at, 1.8, 8, _muzzle.bind(head), "fire", "", BREATH)
	main.crash(at, STORM_HALF, "Element storm", 0.6, false, "fire")
	main.touch("fire", at, STORM_HALF)


func _gasp(t: int) -> bool:
	if t == 0:
		_make_room()
	_push.x += 0.3 + 0.05 * sin(t * 0.13)
	_forth_to -= SLIDE
	_swell = maxf(_swell, 0.05 + 0.05 * sin(t * 0.13))
	for head in whole():
		var king := head.kind == "crown"
		if t > GASP - 22:
			_haul(head, head.pos, 1.0)
			continue
		head.goal = _shored(_bank(head), head.low(0.34) + 0.15 * sin(t * 0.13 + head.id), _strand() + (8.5 if king else 5.2 - head.twin))
		head.gain = 1.3
		head.look_to = _frame.basis * Vector3(0.05 * sin(t * 0.07 + head.id), -0.3 + 0.05 * sin(t * 0.13 + head.id), 1.0).normalized()
		head.jaw_to = 0.55 + 0.25 * sin(t * 0.13 + head.id)
		head.resting = head.pos.y < head.low() + 1.0
		if (t + head.id * 9) % 48 == 20:
			main.hazards.spray("steam", _muzzle(head), 0.8)
	if t == 0:
		main.sfx.play("groan")
	return t >= GASP
