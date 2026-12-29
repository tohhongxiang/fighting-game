extends "res://hydra_body.gd"

const Limb = preload("res://limb.gd")
const STRIKE_FRAMES := 6
const BITE_RADIUS := 5.2
const CHAIN_RADIUS := 5.6
const LOCK_FRAMES := 22
const CUT_OFF := 18.0
const SNAP := 14
const FRESH := 360
const LOCK_LINE := 8
const SLAM_HALF := 3.8
const SLAM_GAP := 10.6
const REACH := 40.0
const SWEEP_HALF := 3.4
const SURGE_RADIUS := 10.0
const BREATH_HALF := 3.4
const BREATH_TIME := 22
const FROST_RADIUS := 5.0
const BOLT_RADIUS := 3.7
const PRISM_HALF := 1.9
const PRISM_FAN := 0.3
const CLAW_RADIUS := 4.8
const CLAW_LINE := 7.0
const CLAW_WIDE := 15.6
const DRAG := 2.5
const CLAW_REACH := 10.0
const LUNGE := 6.0
const TOSS_LUNGE := 7.5
const TOSS_REACH := 12.0
const SWIPE_DEEP := 4.2
const SWIPE_LONG := 10.0
const QUARRY_RADIUS := 5.4
const BEAM_SWEEPS := 2
const BEAM_ANGLE := 1.5
const BEAM := ["lightning", "fire"]
const PITCH := {flight = 16, arch = 2.0, glint = 26, size = 1.0, full = 1.15, lock = 26, hard = true}
const WHIP := 9
const RAKE := 4.0
const RAKE_FRAMES := 24
const HAUL := 26
const REND_HALF := 1.7
const REND_FAN := 0.42
const REND_TIME := 16
const CLAW_STRIKE := 7
const PRISM := ["poison", "fire", "acid", "cold", "lightning"]
const LAST_PRISM := ["fire", "lightning", "fire", "lightning", "fire"]
const HORNS_UP := -2.6
const FIN_WIDE := 10.0
const CLAIM := 100
const BURST := 176
const BITTEN := 206
const TURN := 250
const STRIKE := 306
const BACK := 332
const COURSE := {
	poison = {up = 4, sees = 92, foe = "fire", spot = Vector3(-2.5, 5.0, -9.5), hush = Vector3(-4.5, 6.0, -9.0), rear = Vector3(-4.0, 6.0, -3.6), end = Vector3(-4.8, 2.4, -1.6)},
	fire = {up = 50, sees = 80, foe = "poison", spot = Vector3(7.0, 7.6, -11.0), hush = Vector3(11.5, 3.4, -8.0), rear = Vector3(11.0, 9.0, -4.0), end = Vector3(5.8, 3.0, -1.4)},
	acid = {up = 104, sees = 124, foe = "lightning", spot = Vector3(-12.5, 7.5, -11.0), hush = Vector3(-14.0, 8.5, -10.5), rear = Vector3(-12.0, 9.5, -4.0), end = Vector3(-8.4, 4.6, -1.6)},
	lightning = {up = 112, sees = 132, foe = "acid", spot = Vector3(-7.0, 12.0, -12.0), hush = Vector3(-8.0, 13.5, -10.5), rear = Vector3(-6.6, 14.0, -4.6), end = Vector3(-4.6, 7.6, -2.6)},
	cold = {up = 120, sees = 138, foe = "fire", spot = Vector3(4.0, 13.0, -12.0), hush = Vector3(7.5, 14.5, -10.5), rear = Vector3(7.0, 14.0, -4.6), end = Vector3(5.6, 7.8, -2.8)},
	crown = {up = 172, sees = 1000, foe = "fire", spot = Vector3(0.0, 16.0, -9.0), hush = Vector3(0.0, 16.0, -8.0), rear = Vector3(0.0, 16.0, -4.4), end = Vector3(0.5, 5.4, -2.2)},
}
const FIN_DEEP := 7.0
const TEAM := 3
const OPENING := 120
const BANK_DEEP := 25.0
const BANDS := 0.9

var _aims: Array[Vector3] = []
var _slam_first := 0.0
var _rested := 0


func _haste(calm: int, angry: int) -> int:
	return maxi(angry * 9 / 10, 36) if _dire else angry if _fury else calm


func _rest_for(calm: int, angry: int) -> int:
	return angry / 2 if _dire else angry if _fury else calm


func _hue(head: Head) -> String:
	return "" if _dire else head.element


func _ahead(frames: float) -> Vector3:
	return main.clamp_to_street(main.player.position + main.player.velocity * frames, 1.5)


func _ready_heads(near: Vector3, kind := "") -> Array[Head]:
	var ready: Array[Head] = whole().filter(func(h: Head) -> bool: return h.able() and not h.busy and (kind == "" or h.kind == kind))
	ready.sort_custom(func(a: Head, b: Head) -> bool: return _astray(a, near) < _astray(b, near))
	return ready


func _astray(head: Head, near: Vector3) -> float:
	return absf(wrapf(Coast.angle(_home(head)) - Coast.angle(near), -PI, PI))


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
		var out := _home(head) + _frame.basis * (Vector3(0, -3.0, 1.5) if t < 26 else Vector3(1.5 * sin(t * 0.5 + head.id), 1.0 if head.kind != "crown" else 0.3, 3.5))
		if head.kind == "poison" and t >= 26:
			out += _frame.basis * Vector3(0.0, -2.5, -1.0)
		head.goal = out
		head.gain = 1.8
		head.jaw_to = 0.1 if t < 26 else 0.85
		if t >= 26:
			head.look_to = (_bare(head, main.player.position, 0.2) + Vector3(0.25 * sin(t * 0.7 + head.id), 0, 0)).normalized()
	_push.x += 0.14 if t < 26 else -0.3 if t < 62 else 0.2
	if t == 66:
		main.jolt(0.5, Vector3.DOWN)
		main.sfx.play("land")
		for paw in _trunk.paws:
			main.hazards.spray("dust_ring", paw.home(), 1.4)
	if t == 28:
		_enraged = _fury
		main.roar(crown().pos)
		if _fury:
			main.surge(crown().pos)
	return t >= (92 if _fury else 76)


func _hunger(t: int) -> bool:
	if main._camera.shot.is_valid() and main._camera._leaving and t < BACK:
		_t = BACK - 1
		_depth_to = 0.0
	_push.x += 0.36 * smoothstep(TURN, STRIKE - 14.0, t) * (1.0 - smoothstep(BACK, BACK + 20.0, t)) - 0.1 * float(t > STRIKE - 14 and t < STRIKE)
	if t >= TURN and t < BACK:
		_forth_to = LUNGE * 0.5
	if t >= BURST - 2:
		_depth_to = 0.0
		_depth = lerpf(_depth, 0.0, 0.13)
	if t in [CLAIM, CLAIM + 14, CLAIM + 26]:
		main.sfx.play("hiss")
	if t > BURST - 34 and t < BURST and t % 4 == 0:
		main.street.ripple(_frame * Vector3(rng.randf_range(-5, 5), 0, rng.randf_range(-15, -9)), remap(t, BURST - 34, BURST, 0.2, 1.1))
		main.jolt(0.12)
	if t == BURST:
		main.plunge(_frame * Vector3(0, 0, -11.0), 12.0, 1.3)
		for side: float in [-1.0, 1.0]:
			main.plunge(_frame * Vector3(8.0 * side, 0, -12.0), 6.0, 0.8)
		main.sfx.play("splash")
		main.jolt(0.45)
	elif t == TURN + 6:
		main.sfx.play("roar")
	elif t == TURN + 26:
		main.sfx.play("land")
		main.jolt(0.4, Vector3.DOWN)
		_grapple(1.4)
	for head in whole():
		_hungry(head, t)
	if t == STRIKE:
		for i in 3:
			main.hazards.delay(2 * i, func() -> void: main.sfx.play("bite"))
		main.jolt(0.6)
		main.player.gust(_body, 0.9)
		_jar(Vector3(0.03, 0, 0))
		main.hazards.wave(main.player.position + Vector3.UP * 2.0, 9.0)
	if t == BACK:
		_solo_gap = OPENING
		if not main._camera._leaving:
			main.curtain()
	if t < BACK + 34:
		return false
	_greeting = false
	return true


func _hungry(head: Head, t: int) -> void:
	var part: Dictionary = COURSE[head.kind]
	var hero: Vector3 = main.player.position + Vector3.UP
	var foe := _head_of(part.foe)
	var eye: Vector3 = main._camera.position
	head.gain = 1.6
	head.jaw_to = 0.08
	head.look_to = _toward(head, hero)
	if t >= BACK:
		head.goal = _home(head)
		head.jaw_to = 0.3
		return
	if t >= STRIKE - 8:
		var end := _frame * Vector3(part.end.x, part.end.y, (hero * _frame).z + part.end.z)
		if t == STRIKE - 8:
			_launch(head)
		var u := minf((t - STRIKE + 9.0) / 9.0, 1.0)
		head.driven = t <= STRIKE
		head.goal = end
		if head.driven:
			head.pos = head.from.lerp(end, pow(u, 2.2))
			head.look_to = (eye - head.pos).normalized()
			head.look = head.look.slerp(head.look_to, 0.35).normalized()
		head.jaw_to = 1.25 if t < STRIKE - 1 else 0.0
		head.jaw = lerpf(head.jaw, head.jaw_to, 0.55)
		if t == STRIKE:
			head.buck = 0.05
			main.hazards.spray("spatter", _muzzle(head), 0.8)
		elif t > STRIKE:
			head.goal += _tremble(0.12)
			head.look_to = (eye - head.pos).normalized()
			if t == STRIKE + 10 + 2 * head.lane:
				main.hazards.spray("steam", _muzzle(head), 0.7)
		return
	if t >= TURN:
		var load := smoothstep(TURN + 8.0, STRIKE - 10.0, t)
		head.goal = _frame * (part.rear + Vector3(0, 1.2, -0.8) * load)
		head.look_to = (hero.lerp(eye, 0.6) - head.pos).normalized()
		head.look = head.look.slerp(head.look_to, 0.2).normalized()
		head.coil_to = 0.8 * load
		head.jaw_to = 0.1 + 0.4 * load
		return
	if t < part.up:
		head.goal = _lurking(head)
		head.look_to = _frame.basis * Vector3(0, -0.12, 1).normalized()
		return
	var spot: Vector3 = _frame * part.spot
	head.gain = 0.55 if t < part.up + 40 and part.up < CLAIM else 1.5
	if t == part.up and part.up >= CLAIM and head.kind != "crown":
		main.plunge(Build.flat(head.pos), 3.0, 0.4)
	if head.kind == "poison" and t < CLAIM:
		var sniff := maxf(sin((t - 40) * 0.5), 0.0) * smoothstep(38.0, 46.0, t)
		spot += (hero - spot).normalized() * (0.6 + 0.7 * sniff) * smoothstep(34.0, 50.0, t)
		head.look_to = (head.look_to + Vector3.UP * 0.22 * sniff).normalized()
	elif t < BITTEN and foe and t > part.sees:
		var gap := foe.pos - head.pos
		var snap := pow(maxf(sin((t - part.sees) * 0.21), 0.0), 5.0)
		head.look_to = (gap.normalized() + _frame.basis.z * 0.25).normalized()
		head.goal = spot + gap.limit_length(3.2) * snap - gap.limit_length(1.0) * (1.0 - snap)
		head.gain = 3.4
		head.jaw_to = 0.95 if snap < 0.7 else 0.0
		if snap > 0.96 and int(t + head.id) % 3 == 0 and head.kind != "crown":
			main.sfx.play("bite")
			foe.speed += gap.normalized() * 0.22
		return
	elif t >= BITTEN:
		spot = _frame * part.hush
		head.gain = 2.6 if t < BITTEN + 18 else 0.8
		head.look_to = (crown().pos - head.pos + _frame.basis.z * 5.0).normalized()
		if head.kind == "fire":
			head.look_to = _frame.basis * Vector3(0.3, -0.5, 1.0).normalized()
	head.goal = spot
	if head.kind != "crown":
		return
	head.gain = 3.0
	head.jaw_to = 0.9 if t < BITTEN - 2 else 0.0 if t < BITTEN + 16 else 0.1
	if t > BITTEN - 9 and t < BITTEN + 14:
		head.goal = foe.pos + Vector3.UP * 1.8 * head.size
		head.gain = 5.0
		head.look_to = (foe.nape() - head.pos).normalized()
	if t == BITTEN:
		foe.speed += Vector3.DOWN * 0.9 + _frame.basis.x * 0.5
		foe.buck = -0.1
		main.jolt(0.5, Vector3.DOWN)
		main.sfx.play("bite")
		main.sfx.play("land")


func _head_of(kind: String) -> Head:
	var found := whole().filter(func(h: Head) -> bool: return h.kind == kind)
	return null if found.is_empty() else found[0]


func _mark(spot: Vector3, radius: float, tell: int, element: String) -> void:
	_aims.append(spot)
	_marks.append(main.hazards.warn_circle(spot, radius, tell, "warning", element))


func _follow(i: int, t: int, tell: int, spot: Vector3) -> void:
	if t < tell - LOCK_FRAMES:
		_aims[i] = spot
		_marks[i].position = spot + Vector3.UP * _marks[i].position.y


func _strike(t: int, head: Head) -> bool:
	var tell := 38 if head.fury else 46
	var again := tell + SNAP
	var lead := 6.0
	if _dire and t >= again:
		t -= again
		lead = CUT_OFF
	if t == 0:
		head.aims = [_ahead(lead)]
		head.marks.append(main.hazards.warn_circle(head.aims[0], BITE_RADIUS, tell, SOLO, _hue(head)))
	elif t < tell - LOCK_FRAMES:
		head.aims[0] = _ahead(lead)
		head.marks[-1].position = head.aims[0] + Vector3.UP * head.marks[-1].position.y
	return _bite(head, t, tell, 22 if _dire else 38 if head.fury else 56, head.aims[0], "Bite", BITE_RADIUS, 18 if _dire else HAUL)


func _chain(t: int) -> bool:
	var tell := _haste(46, 42)
	var gap := 24 if _dire else 27 if _fury else 31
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
			_mark(spot, CHAIN_RADIUS, tell, _hue(biter))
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


func _bite(head: Head, t: int, tell: int, rest: int, spot: Vector3, title: String, radius: float, out := 10) -> bool:
	var strike := tell - STRIKE_FRAMES
	var down := Build.flat(spot) + Vector3(0, head.low(), 0)
	head.resting = t > tell and t < tell + rest
	if t <= tell:
		_make_way(spot)
	if t < strike:
		var load := smoothstep(strike * 0.1, strike * 0.75, t)
		var cock := smoothstep(strike - 9.0, strike, t)
		var rear := (_home(head) * _frame).lerp(spot * _frame, 0.3)
		head.goal = _frame * Vector3(rear.x, clampf(rear.y, 10.0, 12.4) + 2.4 * load + 0.8 * cock, -4.5 - 2.0 * load - 1.0 * cock) + _tremble(0.22 * load)
		head.gain = 2.2
		head.coil_to = 0.45 * load + 0.4 * cock
		head.look_to = _bare(head, spot)
		head.jaw_to = 0.45 + 0.12 * sin(t * 0.8)
		_push += Vector3(-0.08, 0.004 * _aside(head), 0) * load
		if t == 1:
			main.sfx.play("hiss")
		_heat(head, t, tell)
	elif t < tell:
		if t == strike:
			_launch(head)
			_jar(Vector3(0.05, -0.0016 * _aside(head), 0))
			_surge(0.16)
		var u := (t - strike + 1.0) / (STRIKE_FRAMES + 1.0)
		head.driven = true
		head.pos = head.from.lerp(down, pow(u, 2.2)) + Vector3.UP * 1.6 * sin(PI * u) * (1.0 - u)
		head.look_to = (_front(down - head.from) - Vector3(0, Head.SNOUT, 0)).normalized()
		head.look = head.look.slerp(head.look_to, 0.42).normalized()
		head.jaw_to = 1.25
		head.jaw = lerpf(head.jaw, 1.25, 0.3)
	elif t == tell:
		var way := Build.flat(spot - _root(head)).normalized()
		head.driven = true
		head.pos = down
		head.jaw_to = 0.0
		head.jaw = 0.1
		head.buck = 0.07
		main.crash(spot, radius, title, 0.7, false, head.element)
		main.touch(head.element, spot, radius * 0.6)
		main.hazards.scar("gouge", spot + way * 1.6, way, 2.4)
		main.hazards.impact(spot, 0.6, way)
		main.hazards.spray("bloom", spot + Vector3.UP, 0.8, head.glow())
		main.hazards.wave(spot + Vector3.UP * 0.3, radius, head.glow())
		main.sfx.play("bite")
		_jar(Vector3(0.03, 0, 0))
		if _hits_cover(head, spot, 2.2):
			return true
	elif t < tell + rest:
		var way := Build.flat(down - head.from).normalized()
		if t == tell + 1:
			head.speed = way * 0.4 + Vector3.UP * 0.22
			head.whip += Vector3.UP * 0.3
		head.goal = down + way * 1.1 + _frame.basis.x * 0.25 * sin(t * 0.5)
		head.gain = 2.0
		head.look_to = _frame.basis * Vector3(0.12 * sin(t * 0.4), -Head.SNOUT, 1.0).normalized()
		head.jaw_to = 0.0
	else:
		_haul(head, down, float(t - tell - rest) / out)
		return t >= tell + rest + out
	return false


func _front(gap: Vector3) -> Vector3:
	var way := Build.flat(gap).normalized() * _frame.basis
	return _frame.basis * Vector3(way.x, 0, maxf(way.z, 0.7)).normalized()


func _aside(head: Head) -> float:
	return (head.pos * _frame).x


func _haul(head: Head, from: Vector3, u: float) -> void:
	head.goal = from.lerp(_shored(LANES[head.lane].bank, head.low(), 0.0), 0.8 * u) + Vector3.UP * 5.0 * u * u
	head.gain = 1.1 + 1.3 * u
	head.look_to = _frame.basis * Vector3(0, -Head.SNOUT * (1.0 - u), 1.0).normalized()
	_push.x -= 0.1 * sin(PI * u)
	if Coast.at(head.pos) > 1.0 and head.pos.y < head.low() + 0.7:
		main.hazards.grind("head %d" % head.id, Build.flat(head.pos + head.look * head.size), 1.5 * head.size)


func _slam(t: int) -> bool:
	var tell := _haste(60, 48)
	var rest := _rest_for(84, 62)
	var strike := tell - 8
	if t == 0:
		_aims.clear()
		var hero := _ahead(12.0)
		var ready := _ready_heads(hero)
		var fans := mini(3, ready.size())
		for i in fans:
			_enlist(ready[i])
		_team.sort_custom(func(a: Head, b: Head) -> bool: return (_root(a) * _frame).x < (_root(b) * _frame).x)
		var turn := Coast.angle(hero)
		_slam_first = (fans - 1) * (0.5 if absf(turn) < 0.95 else 1.0 if turn > 0.0 else 0.0)
		main.sfx.play("groan")
	if t < strike - LOCK_LINE:
		_lay_slam(_ahead(12.0))
		for i in _team.size():
			if t == 0:
				_warn_line(_aims[i * 2 + 1], _aims[i * 2], SLAM_HALF, tell, 0, _hue(_team[i]))
			else:
				_shift_line(_marks[i], _aims[i * 2 + 1], _aims[i * 2], SLAM_HALF)
	if t < strike:
		_push.x -= 0.2 * smoothstep(tell * 0.3, strike, t)
		_brace_to = 1.0
	if t == strike - 2:
		_jar(Vector3(0.075, 0, 0))
		_surge(0.34)
	elif t == tell:
		_jar(Vector3(0.03, 0, 0))
		_grapple(1.0)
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
			var hold := smoothstep(strike * 0.2, strike * 0.95, t)
			head.goal = Build.flat(_root(head)) + _frame.basis.x * (i - (team.size() - 1) * 0.5) * 3.5 + way * (8.5 - 2.5 * hold) + Vector3(0, 11.8 + 1.7 * hold, 0) + _tremble(0.22 * hold)
			head.gain = 1.9
			head.coil_to = 0.4 * hold
			head.look_to = _bare(head, end, 0.12 + 0.12 * hold)
			head.jaw_to = 0.95
			_heat(head, t, tell)
		elif t <= tell:
			if t == strike:
				_launch(head)
			head.driven = true
			head.flat_to = 1.0
			head.flat = maxf(head.flat, pow((t - strike) / 8.0, 2.0))
			head.pos = _hammer(_root(head), head.from, end + Vector3(0, 0.95 * head.size, 0), pow((t - strike + 1.0) / 9.0, 2.0))
			var part := (t - strike + 1.0) / 9.0
			head.look_to = (way + Vector3(0, -0.05 - 0.95 * sin(PI * part), 0)).normalized()
			head.look = head.look.slerp(head.look_to, lerpf(0.4, 1.0, part * part)).normalized()
			if t == tell:
				_land_neck(root, end, head)
		elif t < tell + rest:
			if t == tell + 1:
				head.speed = way * 0.5 + Vector3.UP * 0.42
				head.jaw = 0.1
			head.flat_to = 1.0
			head.goal = end + way * 0.8 + _frame.basis * Vector3(0.2 * sin(t * 0.3), 0.95 * head.size, 0)
			head.gain = 2.0
			head.look_to = way
			head.jaw_to = 0.35
		else:
			head.flat_to = 0.0
			_haul(head, end + Vector3(0, 0.95 * head.size, 0), (t - tell - rest) / 14.0)
	return t >= tell + rest + 14 or not team.any(func(h: Head) -> bool: return h.able())


func _hammer(root: Vector3, from: Vector3, to: Vector3, u: float) -> Vector3:
	var a := from - root
	var b := to - root
	return root + a.normalized().slerp(b.normalized(), u) * lerpf(a.length(), b.length(), pow(u, 0.8))


func _lay_slam(hero: Vector3) -> void:
	_aims.clear()
	for i in _team.size():
		var root := Build.flat(_root(_team[i]))
		var far := Coast.point(Coast.angle(hero) + (i - _slam_first) * SLAM_GAP / maxf(hero.distance_to(Coast.HUB), 25.0), Coast.at(hero))
		var end := _edge(root, (far - root).normalized())
		end = end.move_toward(root, maxf(2.5, root.distance_to(end) - minf(root.distance_to(far) + 4.0, REACH)))
		_aims.append_array([end, Coast.cross(root, end)])


func _shift_line(mark: Node3D, from: Vector3, to: Vector3, half: float) -> void:
	var over := (to - from).normalized() * half
	main.hazards.lay_rake(mark, from - over, to + over, half)


func _warn_line(from: Vector3, to: Vector3, half: float, tell: int, stay := 0, element := "") -> void:
	_marks.append(_line(from, to, half, tell, stay, element, "warning"))


func _line(from: Vector3, to: Vector3, half: float, tell: int, stay: int, element: String, kind: String) -> Node3D:
	var over := (to - from).normalized() * half
	return main.hazards.warn_rake(from - over, to + over, half, tell, kind, stay, element)


func _land_neck(from: Vector3, to: Vector3, head: Head) -> void:
	var way := (to - from).normalized()
	main.hit_lane(from, to, SLAM_HALF, "Neck slam", head.element)
	for i in 4:
		var at := from.lerp(to, i / 3.0)
		main.crash(at, 1.9, "", 0.9 if i == 3 else 0.5, false)
		main.touch(head.element, at, 1.5)
	main.hazards.scar("split", from.lerp(to, 0.5), way, from.distance_to(to) * 0.5)
	main.hazards.impact(to, 1.0, way)
	main.hazards.delay(4, func() -> void:
		for i in 3:
			main.hazards.spray("dust_ring", from.lerp(to, 0.2 + 0.3 * i), 1.5))
	main.hazards.spray("water", from - way * 0.8 + Vector3.UP * 0.3, 1.5)
	main.street.ripple(from - way * 2.5, 0.8)
	main.sfx.play("land")
	if main.arena.drop_columns(from, to, 1.0):
		_rebuff(head, to)


func _breath(t: int, head: Head) -> bool:
	head.element = "fire"
	var tell := 42 if head.fury else 50
	var gap := tell + BREATH_TIME + 10
	var start := 16
	if t == 0:
		head.start = 3 if _dire and head.kind == "fire" and main.frame - _rested < FRESH else 2
		main.sfx.play("stoke")
	var side := clampf(LANES[head.lane].home.x, -13.0, 13.0)
	head.goal = _frame * Vector3(side, 9.5, -1.0)
	head.gain = 1.6
	head.heat = 1.0
	var i := (t - start) / gap
	var k := (t - start) % gap
	if t < start:
		return false
	if i >= head.start:
		head.jaw_to = 0.3
		return t >= start + gap * head.start + _rest_for(20, 20)
	if k < tell - LOCK_LINE * 2:
		var mouth := _frame * Vector3(_aside(head), 0, SHORE - 6.0)
		var hero := _ahead(10.0)
		var end: Vector3 = main.clamp_to_street(hero + (hero - mouth).normalized() * 7.0)
		head.aims = [Coast.cross(mouth, end), end]
		if k > 0:
			_shift_line(head.marks[-1], head.aims[0], head.aims[1], BREATH_HALF)
	if k == 0:
		head.marks.append(_line(head.aims[0], head.aims[1], BREATH_HALF, tell, BREATH_TIME, "fire", SOLO))
	var part := clampf(float(k - tell) / BREATH_TIME, 0.0, 1.0)
	head.look_to = _bare(head, head.aims[0].lerp(head.aims[1], part), 0.16 if k < tell - 4 else -0.14)
	head.jaw_to = 0.25 if k < tell - 6 else 1.1
	head.goal.y += 1.5 * minf(float(k) / tell, 1.0)
	_exhale(head, k, tell, BREATH_TIME)
	_heat(head, mini(k, tell), tell)
	if k == tell:
		head.marks.append(main.hazards.stream(head.aims[0], head.aims[1], BREATH_HALF, BREATH_TIME, _muzzle.bind(head), "fire", "Flame breath", BREATH))
	return false


func _exhale(head: Head, t: int, tell: int, time: int, power := 1.0) -> void:
	_brace_to = 1.0
	if t < tell:
		var load := smoothstep(tell * 0.3, tell - 4.0, t)
		_swell = maxf(_swell, 0.09 * smoothstep(0.0, tell, t))
		_push.x -= 0.16 * load
		head.coil_to = 0.6 * load
		head.goal += _frame.basis * Vector3(0, 0.6, -2.4) * load
		if t == tell - 4:
			_jar(Vector3(0.045, 0, 0) * power)
	elif t < tell + time:
		var fade := 1.0 - 0.45 * float(t - tell) / time
		if t == tell:
			_kick(head, power)
		head.goal += (Vector3.UP * 0.8 - Build.flat(head.look).normalized() * 3.8) * power * fade
		head.gain = maxf(head.gain, 1.9)
		head.whip += Vector3(sin(t * 1.9), cos(t * 2.3), 0) * 0.05 * power
		head.buck += 0.016 * power * sin(t * 1.6)
		_push += Vector3(-0.1, 0.03 * sin(t * 1.1), 0.02 * sin(t * 1.7)) * power
		_forth_to -= 1.6 * power * fade
	elif t < tell + time + 12:
		_push.x += 0.12


func _kick(head: Head, power: float) -> void:
	head.recoil(power)
	_jar(Vector3(-0.05, 0.0012 * _aside(head), 0) * power)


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
	_brace_to = 1.0
	_swell = maxf(_swell, 0.08 * smoothstep(0.0, start, t))
	var i := (t - start) / gap
	var beat := posmod(t - start, gap)
	var firing := t < start + gap * (globs - 1) + 1
	head.coil_to = 0.5 * float(firing)
	head.jaw_to = 1.1 if t >= start - 3 and firing or t > start and beat < 4 and i < globs else 0.2
	if firing and beat > gap - 5:
		head.goal += _frame.basis.z * 5.0
		head.gain = 3.0
		_push.x += 0.12
	elif firing:
		head.goal -= _frame.basis.z * 2.5
	if t >= start and i < globs:
		head.look_to = _bare(head, main.player.position, -0.1 if beat > gap - 4 or beat < 3 else 0.2)
		if beat == 0:
			var turn := i * 2.4
			var off := Vector3.ZERO if i == 0 else Vector3(cos(turn), 0, sin(turn)) * apart
			main.hazards.glob(_muzzle(head), main.clamp_to_street(_ahead(18.0) + off, 1.0), tell, head.element, wide)
			main.hazards.spray("bloom", _muzzle(head), 0.4, head.glow())
			main.sfx.play("spit")
			_kick(head, 1.1)
	return t >= start + gap * globs + _rest_for(34, 34)


func _frost(t: int, head: Head) -> bool:
	var tell := 46 if head.fury else 56
	var rings := 2 if head.fury else 1
	var gap := 44
	var rest := tell + gap * (rings - 1) + _rest_for(64, 64)
	if t == 0:
		head.aims = [_shored(clampf(LANES[head.lane].home.x, -9.0, 9.0), 0, 3.0)]
		head.marks.append(main.hazards.warn_circle(head.aims[0], FROST_RADIUS, tell, SOLO, "cold"))
		main.sfx.play("stoke")
	var spot := head.aims[0]
	_exhale(head, t, tell - 8, 16, 0.5)
	head.gain = 1.8
	if t < tell - 8:
		head.goal = spot - Coast.out(spot) * 5.0 + Vector3.UP * 11.5
		head.look_to = _bare(head, spot)
		head.jaw_to = 0.3 + 0.7 * float(t) / tell
		_heat(head, t, tell - 8)
	else:
		head.goal = spot - Coast.out(spot) * 4.5 + Vector3.UP * (head.low(0.3) + 1.6)
		head.look_to = (Coast.out(spot) + Vector3.DOWN * 0.45).normalized()
		head.jaw_to = 0.95 if t < rest - 40 else 0.4
		head.resting = t > tell + 8 and t < rest and head.pos.y < 5.0
	if t == tell - 8:
		head.marks.append(main.hazards.stream(spot - Coast.out(spot) * 1.5, spot, 2.2, 14, _muzzle.bind(head), "cold", "", BREATH))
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
	head.goal = _frame * ((_home(head) * _frame) * Vector3(0.6, 0, 1) + Vector3(0, 13.4, 1.0)) + _tremble(0.15)
	head.gain = 1.6
	head.look_to = _frame.basis * Vector3(0.2 * sin(t * 0.3), 0.5, 1.0).normalized()
	head.jaw_to = 0.95
	head.heat = maxf(head.heat, 0.8)
	_brace_to = 1.0
	_push.x -= 0.1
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
		_kick(head, 0.5)
	return t >= start + gap * (bolts - 1) + tell + _rest_for(20, 20)


func _prism(t: int, king: Head) -> bool:
	var tell := _haste(76, 62)
	var time := 26
	var hues := LAST_PRISM if _dire else PRISM
	if t == 0:
		_enlist(king)
		_aims.clear()
		var mouth := _frame * Vector3(0, 0, SHORE - 3.0)
		var way := Build.flat(_ahead(10.0) - mouth).normalized()
		for i in hues.size():
			var turned := way.rotated(Vector3.UP, (i - 2) * PRISM_FAN)
			var end := _edge(mouth, turned)
			_aims.append_array([Coast.cross(mouth, end), end])
			if end != mouth:
				_warn_line(_aims[-2], end, PRISM_HALF, tell, time, hues[i])
		main.sfx.play("stoke")
	king.element = hues[(t / 9) % hues.size()]
	king.goal = _frame * Vector3(0, 12.4 + 1.4 * minf(float(t) / tell, 1.0), -7.0) + _tremble(0.2 * float(t < tell))
	king.gain = 1.8
	king.look_to = _frame.basis * Vector3(0, 0.14 if t < tell else -0.2, 1).normalized()
	king.jaw_to = 0.3 + 0.75 * minf(float(t) / tell * 1.4, 1.0) if t < tell + time else 0.25
	_exhale(king, t, tell, time, 1.25)
	_heat(king, mini(t, tell), tell)
	for head in whole():
		if head != king and head.able() and t < tell + time:
			head.goal += _frame.basis * ((king.pos - head.goal) * _frame.basis * Vector3(0.12, -0.12, 0.0))
			head.jaw_to = 0.7
			head.heat = maxf(head.heat, 0.6 * minf(float(t) / tell, 1.0))
	if t == tell:
		for i in hues.size():
			if _aims[i * 2] == _aims[i * 2 + 1]:
				continue
			main.hazards.stream(_aims[i * 2], _aims[i * 2 + 1], PRISM_HALF, time, _muzzle.bind(king), hues[i], "Prism breath")
		main.roar(king.pos)
	return t >= tell + time + _rest_for(40, 40)


func _edge(from: Vector3, way: Vector3) -> Vector3:
	var start := Vector2(from.x, from.z)
	var end := start + Vector2(way.x, way.z).normalized() * 90.0
	var best := start
	for i: int in main.outline.size():
		var spot: Variant = Geometry2D.segment_intersects_segment(start, end, main.outline[i - 1], main.outline[i])
		if spot != null and spot.distance_squared_to(start) > best.distance_squared_to(start):
			best = spot
	return Vector3(best.x, 0, best.y)


func _ready_paw(near: Vector3) -> Paw:
	var able: Array[Paw] = _trunk.paws.filter(func(p: Paw) -> bool: return p.able())
	able.sort_custom(func(a: Paw, b: Paw) -> bool: return a.pos.distance_to(near) < b.pos.distance_to(near))
	return null if able.is_empty() else able[0]


func _seize(paw: Paw) -> void:
	paw.dug = false
	paw.busy = true
	_hands.append(paw)


func _raise(paw: Paw, t: int, tell: int, over: Vector3) -> void:
	var strike := tell - CLAW_STRIKE
	var hold := smoothstep(0.2, 0.95, float(t) / strike)
	paw.gain = 1.1
	paw.goal = over + _frame.basis * Vector3(0, 9.5 + 2.2 * hold, -2.6 * hold) + _tremble(0.25 * hold)
	paw.curl_to = -0.45
	paw.tilt_to = -1.0
	paw.heat = float(t) / tell
	_push += Vector3(-0.2 * hold, 0.24 * paw.side * hold, 0.13 * paw.side * hold)
	if t == tell - GLINT_FRAMES:
		main.glint(paw.pos + Vector3.UP + paw.ahead() * 1.5, 7.0)
	if t == strike - 3:
		_jar(Vector3(0.06, -0.06 * paw.side, -0.025 * paw.side))
		_surge(0.2)


func _bring_down(paw: Paw, t: int, strike: int, down: Vector3) -> void:
	if t == strike:
		paw.from = paw.pos
		main.sfx.play("swing_heavy")
	var u := (t - strike + 1.0) / (CLAW_STRIKE + 1.0)
	paw.driven = true
	paw.pos = paw.from.lerp(down, pow(u, 2.2)) + _frame.basis * Vector3(0, 0.6, 1.6) * sin(PI * u) * (1.0 - u)
	paw.curl_to = 0.45
	paw.tilt_to = 0.1
	paw.tilt = lerpf(paw.tilt, 0.1, 0.35)
	_push += Vector3(0.36, -0.26 * paw.side, -0.18 * paw.side)


func _rake(paw: Paw, down: Vector3, u: float) -> void:
	paw.dug = false
	paw.goal = down - _frame.basis.x * 1.2 * paw.side * u - Coast.out(down) * clampf(Coast.at(down) - 0.6, 0.0, RAKE) * u
	paw.gain = 1.6
	paw.curl_to = 0.6
	_push += Vector3(-0.12, 0.1 * paw.side, 0) * sin(PI * u)
	if paw.speed.length() > 0.04:
		main.hazards.grind(paw.title(), Build.flat(paw.pos) + paw.ahead() * 2.6, 2.8)


func _claw(t: int, paw: Paw) -> bool:
	var tell := _haste(54, 44)
	var gap := 30
	var rest := _rest_for(74, 56)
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
	_forth_to = maxf(_forth_to, LUNGE)
	for i in _hands.size():
		var hand := _hands[i]
		var beat := t - gap * i
		_follow(i, beat, tell, _claw_spot(hand))
		var down := _aims[i] + Vector3(0, Paw.PALM, 0) - Coast.out(_aims[i]) * 1.4
		hand.resting = beat > tell and beat < tell + rest
		if beat < tell - CLAW_STRIKE:
			_raise(hand, beat, tell, _frame * Vector3(CLAW_WIDE * hand.side, 0, -4.0))
		elif beat <= tell:
			_bring_down(hand, beat, tell - CLAW_STRIKE, down)
			if beat == tell:
				main.crash(_aims[i], CLAW_RADIUS, "Claw slam", 0.95, false)
				_land_paw(hand, _aims[i], 1.0)
				main.arena.burst(_aims[i], 2.0)
				if _hands.is_empty():
					return true
		elif beat < tell + rest:
			if beat == tell + 1:
				_dig(hand, 1.0)
				hand.speed *= 0.2
			hand.goal = down
			_push += Vector3(0.2, -0.16 * hand.side, -0.16 * hand.side) * smoothstep(rest, rest * 0.5, beat - tell)
			if beat > tell + rest - RAKE_FRAMES:
				var u := float(beat - tell - rest + RAKE_FRAMES) / RAKE_FRAMES
				_rake(hand, down, u)
				_forth_to = maxf(_forth_to, LUNGE + DRAG * sin(PI * u))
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
		_aims = [Vector3(_turn + 7.0 * paw.side / ROUND, 0, 0)]
		main.sfx.play("groan")
	if beat == 0:
		main.hazards.warn_arc(_aims[0].x, SWIPE_DEEP - 0.4, (SWIPE_LONG + 0.8) / (Coast.RADIUS + SWIPE_DEEP), SWIPE_DEEP, way, 18 if i else tell)
	beat += i * (tell - 18)
	_forth_to = maxf(_forth_to, LUNGE)
	var u := smoothstep(0.0, 1.0, pow(clampf(float(beat - tell) / across, 0.0, 1.0), 1.25))
	if beat < tell:
		paw.goal = _arc(way, 0.0) + _frame.basis * Vector3(0, 3.2 * (1.0 - smoothstep(tell - 10.0, tell, beat)), -1.0) + _tremble(0.2 * float(beat) / tell)
		paw.gain = 1.7
		paw.curl_to = -0.35
		paw.tilt_to = -0.35
		paw.heat = float(beat) / tell
		_push += Vector3(-0.06, 0.28 * -way, 0.12 * -way) * smoothstep(0.0, tell * 0.7, beat)
		if beat == tell - 4:
			_jar(Vector3(0.02, 0.06 * way, 0.02 * way))
		if beat == tell - GLINT_FRAMES:
			main.glint(paw.pos + Vector3.UP + paw.ahead() * 1.5, 7.0)
	elif beat <= tell + across:
		if beat == tell:
			main.sfx.play("swing_heavy")
			main.sfx.play("scrape")
		var side := Coast.out(paw.pos).cross(Vector3.DOWN) * way
		paw.driven = true
		paw.pos = paw.was.lerp(_arc(way, u), 0.55)
		paw.curl_to = 0.3
		paw.tilt_to = 0.05
		_push += Vector3(0.12, 0.3 * way, -0.1 * way)
		_hit_arc(paw.pos, 2.3, SWIPE_DEEP - 0.4, SWIPE_DEEP, "Claw swipe")
		main.hazards.grind(paw.title(), Build.flat(paw.pos) + paw.ahead() * 2.4, 2.8)
		if beat % 6 == 0:
			main.hazards.scar("claw", paw.pos + paw.ahead() * 2.4, side, 2.4)
		if beat % 3 == 0:
			main.hazards.rocks(Build.flat(paw.pos) + paw.ahead() * 2.0, 2, 0.28, 0.8)
			main.jolt(0.24)
	else:
		paw.goal = _arc(way, 1.0) + paw.ahead() * 0.8
		paw.resting = true
	return i == passes - 1 and beat >= tell + across + 44


func _arc(way: float, u: float) -> Vector3:
	var along := way * (u * 2.0 - 1.0) * (SWIPE_LONG - 1.5) / (Coast.RADIUS + SWIPE_DEEP)
	return Coast.point(_aims[0].x + along, 0.6 + 2.6 * sin(PI * u)) + Vector3.UP * Paw.PALM


func _hit_arc(at: Vector3, along: float, away: float, half: float, title: String, element := "") -> void:
	var hero: Vector3 = main.player.position
	var turn := along / (Coast.RADIUS + away)
	main.trace(["pill", Coast.point(Coast.angle(at) - turn, away), Coast.point(Coast.angle(at) + turn, away), half])
	var off := absf(wrapf(Coast.angle(hero) - Coast.angle(at), -PI, PI)) * (Coast.RADIUS + away)
	if off < along + main.Player.RADIUS and absf(Coast.at(hero) - away) < half + main.Player.RADIUS:
		main._hurt(at, title, element)


func _toss(t: int, paw: Paw, tank: Dictionary) -> bool:
	var tell := 74 if _fury else 84
	var grab := 30
	var leave: int = tell - PITCH.flight - 2
	var hold := _frame.basis * Vector3(0, -0.6, 2.2)
	if t == 0:
		_seize(paw)
		main.sfx.play("groan")
	_forth_to = TOSS_LUNGE
	if t < tell - PITCH.lock:
		_aims = [_ahead(10.0)]
	if t < grab:
		paw.goal = tank.pos + _frame.basis * Vector3(0, 2.4 - 1.0 * float(t) / grab, -2.2)
		paw.gain = 1.8
		paw.curl_to = -0.3
		_push += Vector3(0.18, -0.1 * paw.side, 0)
	elif t == grab:
		var prey: Node3D = main.arena.take_car(tank)
		if prey == null:
			return true
		main.tear(paw.pos)
		main.hazards.boulder(_ahead(10.0), tell - grab, paw, prey, 0.0, func() -> Vector3: return paw.pos + hold, _ahead.bind(10.0), PITCH)
	elif t <= leave - WHIP:
		var cock := smoothstep(grab, leave - WHIP, t)
		paw.goal = _body + _frame.basis * Vector3(13.0 * paw.side, 7.5 + 3.4 * cock, 3.0 - 5.0 * cock) + _tremble(0.15 * cock)
		paw.gain = 1.3
		paw.heat = cock
		paw.curl_to = 0.8
		paw.tilt_to = -0.7
		_forth_to = TOSS_LUNGE - 4.0 * cock
		_push += Vector3(-0.24, 0.3 * paw.side, 0.14 * paw.side) * cock
		if t == leave - WHIP - 2:
			_jar(Vector3(0.08, -0.075 * paw.side, -0.03 * paw.side))
			_surge(0.4)
	elif t <= leave:
		var release := _body + _frame.basis * Vector3(5.6 * paw.side, 9.6, 5.8)
		paw.driven = true
		paw.pos = Limb.fling(paw.pos, paw.speed, release, main.hazards.launch(release + hold, _aims[0], PITCH), leave - t + 1)
		paw.tilt_to = 0.3
		_push += Vector3(0.36, -0.3 * paw.side, -0.1 * paw.side)
		if t == leave:
			_jar(Vector3(0.035, -0.03 * paw.side, 0))
			_grapple(0.7)
	elif t < leave + 22:
		paw.goal = _body + _frame.basis * Vector3(-1.0 * paw.side, 3.4, 8.0)
		paw.gain = 1.5
		paw.curl_to = -0.4
		paw.tilt_to = 0.5
		_push += Vector3(0.3, -0.3 * paw.side, -0.1 * paw.side)
	else:
		paw.busy = false
	return t >= tell + 16


func _quarry(t: int, head: Head) -> bool:
	var side := signf(LANES[head.lane].home.x)
	var inside := 42
	var out := 66
	var tell := 72 if _fury else 84
	var leave: int = out + tell - PITCH.flight - 2
	side = 1.0 if (main.street.hole(1.0) - head.pos).length() < (main.street.hole(-1.0) - head.pos).length() else -1.0
	var hole: Vector3 = main.street.hole(side)
	var into: Vector3 = main.street.wall(side)
	if t == 0:
		_enlist(head)
		main.sfx.play("groan")
	head.gain = 1.9
	if t < out + tell - PITCH.lock:
		_aims = [_ahead(10.0)]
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
			main.hazards.boulder(_ahead(10.0), tell, head, null, QUARRY_RADIUS, _jaws.bind(head), _ahead.bind(10.0), PITCH.merged({due = PITCH.flight}))
	elif t <= leave - WHIP:
		var hold := smoothstep(out, leave - WHIP, t)
		head.goal = _frame * Vector3(13.0 * side, 11.0 + 1.8 * hold, -4.0 - 3.0 * hold) + _tremble(0.2 * hold)
		head.look_to = _bare(head, main.player.position, 0.12 + 0.2 * hold)
		head.jaw_to = 0.5
		head.coil_to = 0.8 * hold
		_push += Vector3(-0.2, 0.12 * side, 0) * hold
		_heat(head, t - out, leave - out)
		if t == leave - WHIP:
			_jar(Vector3(0.07, -0.03 * side, 0))
			_surge(0.3)
	elif t <= leave:
		var goal := _frame * Vector3(10.0 * side, 9.5, 0.0)
		head.driven = true
		head.pos = Limb.fling(head.pos, head.speed, goal, main.hazards.launch(goal + _jaws(head) - head.pos, _aims[0], PITCH), leave - t + 1)
		head.look_to = _bare(head, _aims[0], -0.05)
		head.jaw_to = 1.1 if t > leave - 3 else 0.5
	else:
		if t == leave + 1:
			main.hazards.spray("bloom", _muzzle(head), 0.7, head.glow())
		if t == leave + 3:
			_kick(head, 1.15)
		head.goal = _frame * Vector3(12.0 * side, 10.0, -2.5)
		head.gain = 1.3
		head.look_to = _bare(head, main.player.position, 0.1)
		head.jaw_to = 1.0 if t < leave + 16 else 0.3
	return t >= out + tell + 24


func _plunge(head: Head, at: Vector3, way: Vector3, jaw: float) -> void:
	head.driven = true
	head.pos = at
	head.look_to = way
	head.jaw_to = jaw


func _jaws(head: Head) -> Vector3:
	return head.pos + head.look * 2.4 * head.size + Vector3.DOWN * 0.7


func _tide(t: int) -> bool:
	var tell := _haste(74, 62)
	var waves := 3 if _fury and not _dire else 2
	var gap := 50
	if t == 0:
		main.hazards.warn_arc(0.0, BANK_DEEP * 0.5, 1.52, BANK_DEEP * 0.5, 1.0, tell, "", true, maxi(40, gap * (waves - 1) + 14))
		main.sfx.play("groan")
	if t < tell:
		var hold := smoothstep(0.0, 1.0, float(t) / tell)
		_push.x -= 0.3 * hold
		_brace_to = 1.0
		_depth_to = 0.9 * hold
		for head in whole():
			head.goal += _frame.basis * Vector3(0, 1.0, -4.0 * hold)
			head.jaw_to = 0.7
	else:
		_depth_to = 0.0
		_forth_to = maxf(_forth_to, LUNGE * (1.0 - smoothstep(tell + 16.0, tell + 40.0, t)))
		_push.x += 0.38 * (1.0 - smoothstep(tell + 10.0, tell + 40.0, t))
	for head in whole():
		if head.kind == "poison" and not head.busy and t < tell + gap * waves:
			head.goal += _frame.basis * Vector3(0, 0.8, -1.5)
	if t == tell - 3:
		_jar(Vector3(0.09, 0, 0))
		_surge(0.5)
		for head in whole():
			if not head.driven:
				head.speed += _frame.basis * Vector3(0, -0.25, 0.9)
	if t == tell:
		_grapple(1.2)
	if t >= tell and (t - tell) % gap == 0 and (t - tell) / gap < waves:
		for i in range(-2, 3):
			main.plunge(Coast.point(_turn + 0.45 * i, -2.5), 6.0, 1.3 if i == 0 else 0.7)
		main.hazards.tide(-1.3, BANK_DEEP)
	if t == tell + 46:
		main.arena.restock(3)
		for i in 4:
			main.hazards.patch("water", main.clamp_to_street(Coast.point(-0.75 + 0.5 * i, rng.randf_range(5.0, 16.0)), 2.0), 3.4, 800)
		for side: float in [-1.0, 1.0]:
			main.hazards.patch("water", main.clamp_to_street(Coast.point(1.4 * side, 7.5), 3.0), 5.5, 1200)
	return t >= tell + gap * (waves - 1) + _rest_for(74, 74)


func _beam(t: int, king: Head) -> bool:
	var tell := _haste(72, 60)
	var pace := 40 if _fury else 48
	var gap := 26
	if t == 0:
		_enlist(king)
		_aims = [Vector3(signf(main.player.position.x + 0.01), 0, 0), Vector3(_turn, 0, 0)]
		main.sfx.play("stoke")
	var turn := pace + gap
	var i := maxi(t - tell, 0) / turn
	var beat := t - tell - i * turn
	var way := -_aims[0].x * (1.0 if i % 2 == 0 else -1.0)
	if t == 0 or t > tell and i < BEAM_SWEEPS - 1 and beat == pace:
		var next := way if t == 0 else -way
		main.hazards.warn_arc(_aims[1].x, BANK_DEEP * 0.5, 1.3, BANK_DEEP * 0.5, next, tell if t == 0 else gap, BEAM[0 if t == 0 else i + 1])
	king.element = BEAM[mini(i + int(beat >= pace), BEAM_SWEEPS - 1)]
	var part := smoothstep(0.0, 1.0, clampf(float(beat) / pace, 0.0, 1.0)) if t >= tell else 0.0
	var angle := way * BEAM_ANGLE * (part * 2.0 - 1.0) if i < BEAM_SWEEPS else -way * BEAM_ANGLE
	var aim := Vector3(sin(angle + _aims[1].x), -0.05, cos(angle + _aims[1].x))
	king.gain = 2.4
	king.goal = _frame * Vector3(-2.5 * sin(angle), 3.6, SHORE - 5.5)
	_forth_to -= SLIDE + 3.0
	king.look_to = aim
	king.jaw_to = 1.05 if t > tell - 14 else 0.3 + 0.5 * float(t) / tell
	king.heat = maxf(king.heat, clampf(float(t) / tell, 0.0, 1.0))
	if t == tell - GLINT_FRAMES:
		main.glint(king.eye(), 9.0)
	_brace_to = 1.0
	if t < tell:
		_swell = maxf(_swell, 0.09 * smoothstep(0.0, tell, t))
		_push.x -= 0.16 * smoothstep(tell * 0.3, tell, t)
		king.coil_to = 0.4
	else:
		king.whip += Vector3(sin(t * 1.9), cos(t * 2.3), 0) * 0.05
		_push += Vector3(0.12, 0.03 * sin(t * 1.1), 0)
	for head in whole():
		if not head.busy:
			head.goal += _frame.basis * (Vector3(signf(LANES[head.lane].home.x) * 1.5, 1.5, -3.0) if head.kind != "poison" else Vector3(-9.0, 1.0, -2.0))
	if t >= tell and i < BEAM_SWEEPS:
		if beat < pace:
			king.look = king.look.slerp(aim, 0.8).normalized()
		if beat == 0:
			main.hazards.ray(_muzzle.bind(king), _reach.bind(king), pace, king.element)
			king.buck = 0.06
			_jar(Vector3(-0.045, 0, 0))
	king.resting = t > tell + turn * BEAM_SWEEPS - gap
	return t >= tell + turn * BEAM_SWEEPS + _rest_for(30, 30)


func _reach(king: Head) -> Vector3:
	var from := Build.flat(_muzzle(king))
	return main.arena.cover(from, _edge(from, Build.flat(king.look).normalized())) + Vector3.UP * 0.9


func _claw_spot(paw: Paw) -> Vector3:
	var hero := _ahead(6.0)
	var root := _frame * Vector3(Paw.SHOULDER.x * paw.side, 0, HOME.z + LUNGE + 0.8)
	return main.clamp_to_street(root + (hero - root).limit_length(CLAW_REACH), 1.0)


func _rend(t: int, paw: Paw) -> bool:
	var tell := _haste(58, 46)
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
	_forth_to = maxf(_forth_to, 2.5)
	var down := _aims[0] + Vector3(0, Paw.PALM, 0) - Coast.out(_aims[0]) * 1.4
	if beat < tell - CLAW_STRIKE:
		_raise(hand, beat, tell, _aims[0] + _frame.basis * Vector3(6.0 * hand.side, 0, 1.0))
	elif beat <= tell:
		_bring_down(hand, beat, tell - CLAW_STRIKE, down)
		if beat == tell:
			main.crash(_aims[0], 2.6, "Claw rend", 0.95, false)
			_land_paw(hand, _aims[0], 1.2)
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
		_push.x += 0.16 * float(beat < tell + REND_TIME)
	return t >= last + _rest_for(70, 70)


func _aim_rend(paw: Paw, tell: int) -> void:
	var from := _shored(9.0 * paw.side, 0, 1.2)
	var out := Coast.out(from)
	var way := Build.flat(_ahead(12.0) - from).normalized()
	way += out * maxf(0.35 - way.dot(out), 0.0)
	_aims = [from]
	for i: int in [-1, 0, 1]:
		var turned := way.normalized().rotated(Vector3.UP, i * REND_FAN)
		turned += out * maxf(0.05 - turned.dot(out), 0.0)
		_aims.append(_edge(from, turned.normalized()))
		_warn_line(from, _aims[-1], REND_HALF, tell, REND_TIME)
	main.sfx.play("groan")


func _sweep(t: int, head: Head) -> bool:
	var tell := _haste(60, 48)
	var across := 34 if _fury else 42
	var turn := tell + across + 8
	var last := not _fury
	if t == 0:
		_enlist(head)
		_aims = [Vector3(_span(), 0, _row(main.player.position)), Vector3(signf(LANES[head.lane].home.x + 0.01), 0, 0)]
		_marks.append(main.hazards.warn_arc(_aims[0].x, _aims[0].z, BANDS + 0.1, SWEEP_HALF, -_aims[1].x, tell, _hue(head)))
		main.sfx.play("groan")
	if t < tell - LOCK_LINE * 2:
		_aims[0] = Vector3(_span(), 0, _row(main.player.position))
		main.hazards.lay_arc(_marks[0], _aims[0].x, _aims[0].z)
	var side := _aims[1].x
	if _fury and t >= turn:
		if t == turn:
			main.hazards.warn_arc(_aims[0].x, _aims[0].z, BANDS + 0.1, SWEEP_HALF, side, 40, _hue(head))
		t -= turn
		tell = 40
		side = -side
		last = true
	return _drag(head, t, tell, across, _rest_for(60, 44), side, _aims[0], last)


func _span() -> float:
	var hero := Coast.angle(main.player.position)
	return clampf(_turn, hero - BANDS + 0.3, hero + BANDS - 0.3)


func _row(at: Vector3) -> float:
	return clampf(Coast.at(at), SWEEP_HALF, BANK_DEEP - 2.0)


func _drag(head: Head, t: int, tell: int, across: int, stay: int, side: float, row: Vector3, last: bool, title := "Neck sweep") -> bool:
	var rest := tell + across + stay
	var low := head.low(0.15)
	var facing := Basis(Vector3.UP, row.x)
	head.resting = last and t > tell + across and t < rest
	if t < tell:
		var hold := smoothstep(tell * 0.4, tell, t)
		head.goal = _swept(row, (BANDS - 0.05 * (1.0 - hold)) * side, low + 3.5 * (1.0 - hold), -2.5 * (1.0 - hold)) + _tremble(0.18 * hold)
		head.gain = 1.8
		head.look_to = facing.rotated(Vector3.UP, 0.6 * side) * Vector3(-side * 0.75, -0.15, 0.75).normalized()
		head.jaw_to = 0.9
		_push += Vector3(-0.04, 0.12 * side, 0.05 * side) * hold
		_heat(head, t, tell)
		if t == tell - 3:
			_jar(Vector3(0.02, -0.05 * side, -0.02 * side))
	elif t <= tell + across:
		var u := smoothstep(0.0, 1.0, pow(float(t - tell) / across, 1.3))
		head.driven = true
		if t == tell:
			_launch(head)
			main.sfx.play("scrape")
		var out := Coast.out(head.pos)
		var way := out.cross(Vector3.UP) * side
		head.pos = _swept(row, lerpf(BANDS, -BANDS, u) * side, low, 0.0).lerp(head.from, pow(1.0 - minf(u * 6.0, 1.0), 2.0))
		head.look_to = (way + out * 0.35 + Vector3.DOWN * 0.1).normalized()
		head.jaw_to = 0.9
		_push += Vector3(0.06, -0.14 * side, -0.05 * side)
		_hit_arc(head.pos, 2.4, row.z, SWEEP_HALF, title, head.element)
		if t % 5 == 0:
			main.touch(head.element, Build.flat(head.pos), 2.0)
		if _hits_cover(head, head.pos, 1.3):
			return true
		main.hazards.grind("head %d" % head.id, Build.flat(head.pos), 2.0 * head.size)
		if t % 4 == 0:
			main.hazards.rocks(Build.flat(head.pos), 2, 0.24, 0.8)
			main.hazards.spray("spatter", Build.flat(head.pos), 0.8, Color.WHITE, way + Vector3.UP + out * 0.3)
			main.street.crush(head.pos, 2.6)
			main.jolt(0.26)
	elif t < rest:
		head.goal = _swept(row, -BANDS * side * (0.92 if last else 1.0), low, 0.0)
		head.gain = 1.6
		head.look_to = (Coast.out(head.pos) + Vector3.DOWN * 0.35).normalized()
	return t >= rest + 12


func _swept(row: Vector3, along: float, high: float, nearer: float) -> Vector3:
	return main.clamp_to_street(Coast.point(row.x + along, row.z + nearer), 1.0) + Vector3.UP * high


func _dive(t: int) -> bool:
	var sink := 46
	var swim := 58 if _fury else 74
	var burst := sink + swim
	var rest := 60 if _fury else 86
	if t == 0:
		main.sfx.play("groan")
		main.plunge(_body + _frame.basis * Vector3(0, 0, 3.0), 7.0, 0.7)
	if t < burst - 14:
		_depth_to = DEEP
	if t == sink:
		_aims = [Coast.point(clampf(Coast.angle(main.player.position), -TURN_MOST - 0.2, TURN_MOST + 0.2), 2.5)]
		main.hazards.warn_circle(_aims[0], SURGE_RADIUS, swim)
	if t >= sink and t < burst:
		_steer(lerpf(_turn, Coast.angle(_aims[0]), 0.07))
		if t % 5 == 0:
			main.hazards.spray("spatter", _frame * Vector3(rng.randf_range(-3, 3), 0.3, -9.0), 1.1)
			main.jolt(0.14)
	if t >= burst - 14:
		_depth_to = 0.0
		_depth = lerpf(_depth, 0.0, 0.16)
	for head in whole():
		if t < burst - 30:
			head.goal -= _frame.basis.z * ((head.goal - _body).dot(_frame.basis.z) - 3.0)
			head.gain = 1.5
			head.look_to = _frame.basis * Vector3(0, -0.6, 0.8).normalized()
		elif t < burst:
			head.goal = _home(head) + Vector3(0, _depth * 1.7, 0)
			head.goal -= _frame.basis.z * maxf((head.goal * _frame).z - SHORE + 3.5, 0.0)
			head.gain = 3.0
			head.jaw_to = 0.9
		elif t < burst + rest:
			var low := LANES[head.lane].home as Vector3
			head.goal = _shored(_bank(head), head.low(0.25) + 0.25 + 0.2 * sin(t * 0.12 + head.id), 5.4 + 0.2 * absf(low.x) - head.twin * 1.5)
			head.gain = 1.4
			head.look_to = _frame.basis * Vector3(low.x * 0.02, -0.25, 1.0).normalized()
			head.jaw_to = 0.45
			head.resting = head.pos.y < head.low() + 1.0
	if t >= sink and t < burst - 30:
		var king := crown()
		var u := float(t - sink) / (swim - 30)
		var from := 1.0 if _turn > Coast.angle(_aims[0]) else -1.0
		var there := _facing(Coast.angle(_aims[0]))
		king.goal = there * Vector3(from * FIN_WIDE * cos(PI * u), HORNS_UP, SHORE - 4.0 - FIN_DEEP * sin(PI * u))
		king.look_to = there.basis * Vector3(-from * sin(PI * u), 0.1, 0.6 * absf(cos(PI * u)) + 0.3).normalized()
		king.gain = 4.0
		if t % 3 == 0:
			for side: float in [-1.0, 1.0]:
				main.hazards.spray("spatter", Vector3(king.pos.x + side * 2.2, 0.1, king.pos.z), 0.55, Color.WHITE, Vector3(side, 0.7, 0.4))
	if t == burst:
		main.landing(_aims[0], SURGE_RADIUS, "Surge")
		_jar(Vector3(0.09, 0, 0))
		_grapple(1.3)
		for side: float in [-1.0, 1.0]:
			main.plunge(_body + _frame.basis * Vector3(side * 9.0, 0, 1.0), 7.0, 1.0)
		for head in whole():
			head.whip += Vector3.DOWN * 0.9
		main.sfx.play("splash")
		main.plunge(_aims[0] - Coast.out(_aims[0]) * 2.5, 9.0, 1.5)
		main.street.ripple(_body, 1.2)
		main.arena.restock(3)
		for i in 3:
			main.hazards.patch("water", main.clamp_to_street(Coast.point(Coast.angle(_aims[0]) + (i - 1) * 0.3, 6.5 + 3.0 * (i % 2)), 2.0), 3.6, 900)
		if _fury:
			main.hazards.ring(_aims[0], 34)
	return t >= burst + rest + 8
