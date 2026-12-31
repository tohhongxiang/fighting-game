extends "res://boss.gd"

const Head = preload("res://hydra_head.gd")
const Trunk = preload("res://hydra_trunk.gd")
const Paw = preload("res://hydra_paw.gd")
const Tangle = preload("res://tangle.gd")
const Coast = preload("res://coast.gd")
const MODELS := ["trunk", "acid", "lightning", "crown", "cold", "fire", "poison"]
const Life = Head.Life
const MAX_HEALTH := 2400.0
const MAX_STAGGER := 150.0
const KNEEL_FRAMES := 220
const RISE_FRAMES := 26
const FALL_FRAMES := 380
const TOPPLE := 0
const LAST_WORD := "Strike"
const BLOCK := 1.9
const TINT := Color("8b2fd0")
const BLOOD := Color("c58cff")
const BAR := [[Color("c79bff"), Color("6a1fae")], [Color("ffe2ff"), Color("b53cff")]]
const GLINT_FRAMES := 16
const HOME := Vector3(0, 0, -16.0)
const SHORE := -5.5
const HUB := Vector3(0, 0, SHORE - Coast.RADIUS)
const TURN_MOST := 0.85
const SIGHT := 0.6
const SPLAY := 0.6
const LEVEL := 0.04
const LEAN_AWAY := 5.0
const COVER_ROOM := 0.35
const COVER_FADE := 2.0
const LEASH_PULL := 0.6
const INDOORS := 4.5
const BITE_ROOM := 12.0
const FOLLOW := 0.75
const ROUND := 28.0
const LANES := [
	{kind = "acid", collar = "outer_l", bank = -14.5, root = Vector3(-4.6, 4.9, 3.7), way = Vector3(-0.42, 0.0, 1), home = Vector3(-19.5, 8.4, 11.5)},
	{kind = "lightning", collar = "inner_l", bank = -9.4, root = Vector3(-3.7, 8.2, 3.3), way = Vector3(-0.35, 0.35, 1), home = Vector3(-11.4, 15.6, 9.0)},
	{kind = "crown", collar = "top", bank = 0.0, root = Vector3(0, 10.0, 2.6), way = Vector3(0, 0.65, 1), home = Vector3(0.0, 18.0, 8.4)},
	{kind = "cold", collar = "inner_r", bank = 9.4, root = Vector3(3.7, 8.2, 3.3), way = Vector3(0.35, 0.35, 1), home = Vector3(11.4, 15.6, 9.0)},
	{kind = "fire", collar = "outer_r", bank = 14.5, root = Vector3(4.6, 4.9, 3.7), way = Vector3(0.42, 0.0, 1), home = Vector3(19.5, 8.4, 11.5)},
	{kind = "poison", collar = "low", bank = -4.9, root = Vector3(0, 5.6, 4.8), way = Vector3(0, 0.05, 1), home = Vector3(-0.6, 6.2, 13.6)},
]
const SINGLE := {size = 1.8, health = 110.0, sear = 170.0}
const TWIN := {size = 1.35, health = 65.0, sear = 95.0}
const CROWN_SIZE := 2.35
const TWIN_APART := 1.35
const TWIN_SPREAD := 0.25
const LONELY := Vector3(0, -5.5, 3.0)
const TWIN_WIDE := Vector3(2.8, 2.6, 0)
const GROW_FRAMES := Head.GROW_FRAMES
const NUMB_FRAMES := 260
const NUMB_FAR := 14.0
const MAX_HEADS := 9
const SCRAPE := 3.6
const MAIM_STAGGER := 45.0
const PAIN_FRAMES := 130
const LIVE := ["warning", "beam", "sweep", "rend"]
const SOLO := "stray"
const BREATH := "breath"
const SHOCK_FRAMES := 200
const SHOCK_DAMAGE := 130.0
const SOLO_WAIT := Vector2i(120, 215)
const SOLO_FURY := Vector2i(90, 160)
const DEATH_FRAMES := 46
const LAST_FALL := 236
const ACT_FRAMES := 44
const CHIN := -0.16
const APART_TURNS := 3
const SKULL_ROOM := 1.25
const NECK_ROOM := 0.95
const UPPER_THICK := 1.6
const FORE_THICK := 1.8
const ARM_ROOM := 1.0
const NECK_CONE := 1.1
const NECK_LEAST := 4.5
const NECK_AHEAD := 6.0
const NECK_NEAR := 5.0
const SHY := Vector3(0, 2.2, -3.0)
const LOW_NECK := 2.6
const BED_ROOM := 1.25
const BED_TURNS := 12
const SPRING := 0.42
const SOFT := 0.35
const BRUSH_EVERY := 2
const SKULL_CONE := 1.2
const SCENE_CONE := 1.55
const CORE := Vector3(0.3, 0.5, 0.0)
const EDGE := 24.0
const LAST_SHARE := 0.25
const ASHORE := 4.0
const RISE := 1.1
const STRAND := 3.0
const LAST_NERVE := 1.7
const CROUCH := Vector3(0, -2.4, -1.2)
const SOLO_LAST := Vector2i(6, 30)
const LAST_STUMP := 130
const LAST_PAIN := 24
const BERTH := 6.2
const SLUMP := 1.6
const SLIDE := 3.0
const DEEP := 21.0
const SUNK := 6.0
const LURK := Vector3(1.0, 1.0, -13.5)
const CARRY := 1.0
const DROOP := 1.1
const BACK_OFF := Vector3(0, 3.0, -7.0)
const VENTS := [Vector3(-9.0, 0.1, 1.5), Vector3(9.0, 0.1, 1.5), Vector3(0, 0.1, -9.0)]
const BOIL_EVERY := 9
const SWIM_MOST := 0.0083
const SWIM_GAIN := 0.00021
const SWIM_BRAKE := 0.00039
const SWIM_FROM := 0.12
const SWIM_FAR := 11.5
const LEAN_MOST := Vector3(0.46, 0.42, 0.24)

var heads: Array[Head] = []

var _parts := {}
var _count := 0
var _turn := 0.0
var _frame := _facing(0.0)
var _body := _frame * HOME
var _depth := 0.0
var _depth_to := 0.0
var _trunk := Trunk.new()
var _marks: Array[Node3D] = []
var _hands: Array[Paw] = []
var _forth := 0.0
var _forth_to := 0.0
var _brace := 0.0
var _brace_to := 0.0
var _team: Array[Head] = []
var _power := 0.0
var _slain := false
var _solo_gap := 70
var _shoved := -1
var _shove := 0.0
var _halo: MeshInstance3D
var _lean := Vector3.ZERO
var _lean_speed := Vector3.ZERO
var _forth_speed := 0.0
var _swim := 0.0
var _dire := false
var _dread := 0.0
var _dread_to := 0.0
var _ashore := 0.0
var _ashore_to := 0.0
var _vents: Array[GPUParticles3D] = []
var _push := Vector3.ZERO
var _swell := 0.0
var _greeting := false
var _beds := {}
var _bedded := -1
var _berth := 0.0


func _init() -> void:
	health = MAX_HEALTH


func _ready() -> void:
	for file: String in MODELS:
		_parts.merge(Build.parts("res://assets/hydra/%s.glb" % file))
	add_child(_trunk)
	_trunk.build(_parts)
	_trunk.hold(_body, 0.0, _lean, 0.0, 0.0)
	for paw in _trunk.paws:
		paw.pos = paw.home()
		paw.was = paw.pos
	for i in LANES.size():
		_grow(i, 0.0, SINGLE if LANES[i].kind != "crown" else {size = CROWN_SIZE, health = INF, sear = 0.0})
	for at: Vector3 in VENTS:
		var vent := Head.Particles.make("steam", 3.2)
		vent.emitting = false
		add_child(vent)
		_vents.append(vent)
	_halo = Build.add(self, Build.hoop(0.9, 1.0), Build.paint(Color(Build.ACT, 0.9), true))
	_halo.visible = false
	for head in heads:
		head.goal = _home(head)
		head.pos = head.goal
		head.was = head.pos
	_pose()


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for title: String in _parts:
		if is_instance_valid(_parts[title]) and not _parts[title].is_inside_tree():
			_parts[title].free()


func _grow(lane: int, twin: float, build: Dictionary, at := -1) -> Head:
	var head := Head.new()
	head.id = _count
	_count += 1
	head.lane = lane
	head.twin = twin
	head.outward = signf(LANES[lane].home.x + 0.1 * twin + 0.001) if LANES[lane].kind != "poison" else -0.35
	head.kind = LANES[lane].kind
	head.size = build.size
	head.health = build.health
	head.sear = build.sear
	head.wait = 40 + 40 * lane + 40 * int(twin > 0.0)
	add_child(head)
	head.build(_parts)
	heads.insert(heads.size() if at < 0 else at, head)
	return head


static func _facing(turn: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn), Coast.HUB) * Transform3D(Basis.IDENTITY, -HUB)


func _shored(along: float, high: float, away: float) -> Vector3:
	return Coast.point(_turn + along / ROUND, away) + Vector3.UP * high


func _ashore_at(spot: Vector3, least: float, most: float) -> Vector3:
	return main.clamp_to_street(Coast.point(Coast.angle(spot), clampf(Coast.at(spot), least, most)), 3.0)


func furious() -> bool:
	return health <= MAX_HEALTH * 0.5


func desperate() -> bool:
	return health > 0.0 and health <= MAX_HEALTH * LAST_SHARE


func doomed() -> bool:
	return health <= 0.0 and not _slain


func center() -> Vector3:
	return _body


func crown() -> Head:
	return heads.filter(func(h: Head) -> bool: return h.kind == "crown")[0]


func weak_spot() -> Vector3:
	return crown().brow()


func greet() -> void:
	if _depth_to < DEEP:
		_sink()
	_greeting = true
	_last = "roar"
	_attack = Callable(self, "_hunger")
	_t = 0
	main._camera.shot = main.cinema.hunger


func _sink() -> void:
	_depth = DEEP
	_depth_to = DEEP
	for head in heads:
		head.goal = _lurking(head)
		head.pos = head.goal
		head.was = head.pos
		head.speed = Vector3.ZERO
		head.seat = Vector3.ZERO
	_pose()


func _lurking(head: Head) -> Vector3:
	return _frame * (LURK + Vector3(0.5 * sin(_clock * 0.011), 0.16 * sin(_clock * 0.03), 0)) if head.kind == "poison" else _home(head)


func execute() -> void:
	main.vault()


func whole() -> Array[Head]:
	return heads.filter(func(h: Head) -> bool: return h.life == Life.WHOLE)


func stumps() -> Array[Head]:
	return heads.filter(func(h: Head) -> bool: return h.life == Life.STUMP)


func gauges() -> Array:
	var burnt := heads.filter(func(h: Head) -> bool: return h.life == Life.BURNT).size()
	return [["Heads: %d" % whole().size(), whole().size() / float(MAX_HEADS)], ["Burned: %d" % burnt, burnt / (heads.size() - 1.0)]]


func targets() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if _slain or _depth > 6.0:
		return []
	var boss := crown()
	if doomed():
		return [{part = "plug", pos = boss.brow(), radius = 2.2}]
	for head in whole():
		var exposed := kneel > 0 and head == boss
		list.append({part = "plug" if exposed else head.title(), pos = _touch(head), radius = 1.45 * head.size})
	for paw in _trunk.paws:
		if paw.able():
			list.append({part = paw.title(), pos = paw.pos + paw.ahead() * 1.4, radius = 1.7})
	list.append({part = "body", pos = _body + _frame.basis * Vector3(0, 3.0 - _depth, 1.5), radius = 5.5})
	return list


func _touch(head: Head) -> Vector3:
	if not head.resting:
		return head.pos
	var best := head.pos
	for joint: Vector3 in head.neck.joints:
		if joint.y < 3.0 and Coast.at(joint) > 0.0 and joint.distance_to(main.player.position) < best.distance_to(main.player.position):
			best = joint
	return best


func solids() -> Array[Vector3]:
	var list: Array[Vector3] = []
	for head in heads:
		if not head.driven:
			for joint: Vector3 in head.neck.joints:
				if joint.y < LOW_NECK and Coast.at(joint) > -1.0:
					list.append(Build.flat(joint))
		if not head.resting:
			continue
		for along: float in [-1.4, 0.0, 1.2]:
			list.append(Build.flat(head.pos + head.look * along * head.size))
	for paw in _trunk.paws:
		if paw.pos.y < 2.5:
			list.append(Build.flat(paw.pos + paw.ahead() * 1.2))
	return list


func flinch(part: String, way: Vector3, force: float) -> void:
	for head in heads:
		if head.title() == part or part == "plug" and head.kind == "crown":
			head.buck += 0.09 * force * float(health > 0.0)
			head.whip += way * 0.5 * force
			if head.driven:
				head.look = (head.look + way * 0.3 * force).normalized()
			else:
				head.speed += (way * 0.8 + Vector3(0, 0.3, 0)) * force
				head.daze = Head.DAZE if health > 0.0 else 0
			_jar(Vector3(-0.012, 0, 0) * force)
	for paw in _trunk.paws:
		if paw.title() == part and not paw.driven:
			paw.speed += (way * 0.35 + Vector3(0, 0.3, 0)) * force


func take(part: String, damage: float, push: float, heavy: bool) -> void:
	if health <= 0.0 or main.player.health <= 0:
		return
	_lit[part] = 4
	var share := 0.4
	match part:
		"burn":
			share = 1.0
		"crown":
			share = 1.0 if whole().size() == 1 else 0.6
		"body":
			share = 0.3
		"plug":
			share = 1.2
			if heavy:
				share = 3.0
				kneel = mini(kneel, RISE_FRAMES + 6)
				main.finisher(weak_spot())
	for head in whole():
		if head.title() == part and head.kind != "crown":
			share = 0.62
			head.health -= damage
			if head.health <= 0.0:
				_sever(head)
	for paw in _trunk.paws:
		if paw.title() == part and paw.able():
			share = 0.5
			paw.health -= damage
			if not paw.able():
				_maim(paw)
	health = maxf(health - damage * share, float(_doing(["_despair"])))
	if health <= 0.0:
		_fall()
	elif kneel == 0 and _depth < 1.0:
		if _shoved != _clock:
			_shove = 0.0
		_shoved = _clock
		stagger += maxf(push - _shove, 0.0) / (LAST_NERVE if _dire else 1.0)
		_shove = maxf(_shove, push)
		if stagger >= MAX_STAGGER:
			_start_kneel()


func _maim(paw: Paw) -> void:
	paw.release()
	main.part_broken(paw.pos)
	main.hazards.spray("ichor", paw.pos, 1.9, BLOOD)
	stagger += MAIM_STAGGER
	if paw in _hands:
		main.hazards.clear(LIVE)
		_stop()
		_pause = 30


func numb(part: String) -> void:
	for head in whole():
		if head.title() == part:
			head.numb = NUMB_FRAMES
			_drop(head)


func quench() -> void:
	take("burn", SHOCK_DAMAGE, 0.0, false)
	if health > 0.0:
		_start_kneel(SHOCK_FRAMES)


func bait() -> Array:
	var open := stumps() if not stumps().is_empty() else whole()
	return open.map(func(h: Head) -> Vector3: return h.pos)


func sear(at: Vector3, radius: float) -> void:
	for head in stumps():
		if health > 0.0 and Build.flat(head.pos - at).length() < radius + 1.6 * head.size:
			head.life = Life.BURNT
			head.age = 0
			main.seared(head.pos, head.sear / SINGLE.sear)
			take("burn", head.sear, 30.0, false)


func _sever(head: Head) -> void:
	_drop(head)
	var loose := _severed_copy(head)
	head.life = Life.STUMP
	head.age = 0
	head.span = LAST_STUMP if _dire else Head.STUMP_FRAMES
	head.health = 0.0
	head.flat_to = 0.0
	head.bed = _ashore_at(head.pos, _strand() + 3.0, 12.0)
	var pain := LAST_PAIN if _dire else PAIN_FRAMES
	_solo_gap = maxi(_solo_gap, pain)
	_pause = maxi(_pause, pain)
	main.part_broken(head.pos)
	main.hazards.spray("ichor", head.pos, 1.9, head.glow())
	main.hazards.toss(loose, Vector3(rng.randf_range(-0.16, 0.16), 0.55, 0) + Coast.out(head.pos) * 0.12, Vector3(0.13, 0.07, 0.1), 110)


func _severed_copy(head: Head) -> Node3D:
	var loose: Node3D = head.skull.duplicate()
	main.hazards.add_child(loose)
	loose.get_node(Head.DROOL).emitting = false
	for mesh: MeshInstance3D in loose.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = mesh.material_override.duplicate()
	return loose


func _drop(head: Head) -> void:
	if head.deed.is_valid():
		_quit(head)
	elif head in _team and not _doing(["_chain", "_slam", "_cascade", "_thrash"]):
		main.hazards.clear(LIVE)
		_stop()
		_pause = 24
	main.hazards.drop(head.marks)
	head.marks.clear()
	head.release()


func _quit(head: Head) -> void:
	main.hazards.drop(head.marks)
	head.marks.clear()
	head.aims.clear()
	head.deed = Callable()
	head.release()
	var span := SOLO_LAST if _dire else SOLO_FURY if _fury else SOLO_WAIT
	head.wait = rng.randi_range(span.x, span.y)


func _hits_cover(head: Head, at: Vector3, radius: float) -> bool:
	if not (main.arena.shake(at, radius) or main.arena.burst(at, radius)):
		return false
	_rebuff(head, at)
	return true


func _rebuff(head: Head, at: Vector3) -> void:
	main.rebuffed(at, Vector3.FORWARD)
	take(head.title(), 40.0, 14.0, false)
	numb(head.title())


func _regrow(head: Head) -> void:
	main.regrown(head.pos)
	if head.twin != 0.0 or heads.filter(func(h: Head) -> bool: return h.life != Life.BURNT).size() >= MAX_HEADS:
		head.life = Life.GROWING
		head.age = 0
		head.health = TWIN.health
		return
	var at := heads.find(head)
	heads.erase(head)
	for side: float in [-1.0, 1.0]:
		var twin := _grow(head.lane, side, TWIN, at + int(side > 0.0))
		twin.life = Life.GROWING
		twin.pos = head.pos + Vector3(side * 0.6, 0, 0)
		twin.was = twin.pos
		twin.look = head.look
	head.queue_free()


func _start_kneel(frames := KNEEL_FRAMES) -> void:
	if _doing(["_despair"]):
		return
	stagger = 0.0
	kneel = frames
	_greeting = false
	_call_off()
	_stop()
	_make_room()
	_pause = 26
	_depth_to = 0.0
	main.hazards.clear(LIVE + [SOLO, BREATH])
	main.felled(Build.flat(weak_spot()))


func _fall() -> void:
	_call_off()
	_stop()
	kneel = 0
	_depth_to = 0.0
	_ashore_to = 0.0
	for paw in _trunk.paws:
		paw.ashore_to = 0.0
	main.hazards.clear_all()
	main.last_stand(_mourning_spot())
	for tank: Dictionary in main.arena.cars:
		tank.node.visible = false
	main.arena.cars.clear()
	main.arena.drop_columns(Coast.HUB, Coast.HUB, 2.0 * Coast.RADIUS)
	for tree: Dictionary in main.arena.columns:
		tree.node.find_child("*Line", true, false).visible = false


func shot_down() -> void:
	_slain = true
	main.slain(weak_spot())


func _stop() -> void:
	_attack = Callable()
	_berth = 0.0
	_team.clear()
	_hands.clear()
	_marks.clear()
	for head in heads:
		if not head.deed.is_valid():
			head.release()
	for paw in _trunk.paws:
		paw.release()


func loom() -> void:
	_clock += 1
	_call_off()
	_stop()
	_depth_to = 0.0
	for head in heads:
		head.numb = 0
		_rest(head)
		if head.life == Life.WHOLE:
			head.goal = perch(head)
		head.jaw_to = 0.3 + 0.2 * sin(_clock * 0.06 + head.id)
	_settle()


func perch(head: Head) -> Vector3:
	return _home(head) + (_frame.basis * BACK_OFF if head.kind == "poison" else Vector3.ZERO)


func idle() -> void:
	_clock += 1
	if _depth_to < DEEP:
		_sink()
	for head in heads:
		_rest(head)
		head.goal = _lurking(head)
		head.gain = 0.5
		head.jaw_to = 0.04
		head.look_to = _frame.basis * Vector3(0.12 * sin(_clock * 0.013), -0.12, 1).normalized()
	_settle()


func _home(head: Head) -> Vector3:
	var lane: Dictionary = LANES[head.lane]
	var apart := TWIN_WIDE * Vector3(head.twin, head.twin * signf(lane.home.x), 0)
	var sway := Vector3(1.5 * sin(_clock * (0.02 + 0.004 * (head.id % 4)) + head.id * 1.9), 1.2 * sin(_clock * (0.029 + 0.005 * (head.id % 3)) + head.id * 2.7), 1.3 * sin(_clock * (0.016 + 0.003 * (head.id % 5)) + head.id))
	var carried: Vector3 = (_trunk.chest * (lane.root as Vector3) - _body) * _frame.basis - lane.root + Vector3(0, _depth, 0)
	if head.kind == "poison":
		sway *= 0.5
	if head.kind == "crown" and whole().size() < 3:
		apart = LONELY
	sway.z -= maxf(_forth - ASHORE * _ashore, 0.0)
	return _body + _frame.basis * (lane.home + CROUCH * _ashore + apart + sway + carried * 0.7 - Vector3(0, _depth * 1.7, 0))


func _rest(head: Head) -> void:
	head.gain = 1.0
	head.coil_to = 0.0
	head.goal = _home(head)
	head.look_to = _toward(head, main.player.position + Vector3(0, 1.5, 0) + _frame.basis.x * LANES[head.lane].home.x * SPLAY)
	head.look_to = Vector3(head.look_to.x, maxf(head.look_to.y, CHIN), head.look_to.z).normalized()
	if not stumps().is_empty() and head.kind == "fire":
		head.look_to = _toward(head, stumps()[0].pos)
		head.heat = maxf(head.heat, 0.45 + 0.2 * sin(_clock * 0.2))
	head.jaw_to = 0.24 + 0.34 * pow(maxf(sin(_clock * 0.028 + head.id * 1.7), 0.0), 3.0)
	if not head.busy:
		head.flat_to = 0.0
		if head.daze > 0:
			head.look_to = (head.look_to + Vector3.UP.cross(head.look_to) * 0.7 * sin(head.daze * 0.55) * head.daze / Head.DAZE).normalized()
	head.goal += _frame.basis * SHY * smoothstep(13.0, 5.5, Coast.at(main.player.position)) * (1.0 if head.kind == "poison" else 0.4)
	match head.life:
		Life.STUMP:
			var beat := _clock * 0.13 + head.id
			head.goal = head.bed + Vector3(0.8 * sin(beat), 2.3 + 0.7 * sin(beat * 1.7), 0.5 * cos(beat))
			head.look_to = _frame.basis * Vector3(0.35 * sin(beat * 0.7), -0.25 + 0.2 * sin(beat), 1.0).normalized()
			head.look_to = _along_neck(head)
			head.gain = 1.6
		Life.BURNT:
			var from: Vector3 = LANES[head.lane].root
			head.goal = _body + _frame.basis * ((from + Vector3(0, -0.5, 6.8) if from.y > 6.0 else Vector3(from.x * 2.0, 3.4, 12.0)) + Vector3(head.twin * 2.0, -_depth * 1.7, 0.5 * absf(head.twin)))
			head.look_to = _frame.basis * Vector3(0.1 * signf(LANES[head.lane].root.x), -0.35, 1.0).normalized()
			head.gain = 0.5
		Life.GROWING:
			var burst := sin(PI * minf(head.age / float(GROW_FRAMES), 1.0))
			head.goal = head.goal.lerp(main.player.position + _frame.basis * Vector3(4.0 * head.twin, 5.5, -5.0), 0.75 * burst)
			head.gain = 3.0
			head.jaw_to = 0.95
			head.look_to.y = 0.05
		_:
			if heads.any(func(h: Head) -> bool: return h.life == Life.GROWING) and not head.busy:
				head.goal += _frame.basis * Vector3(0, 1.0, -3.0)
			elif _attack.is_valid() and not head.busy:
				head.goal += _frame.basis * Vector3(0, 0, 1.6)
			if head.act >= 0:
				_act_out(head)
			if head.numb > 0:
				var root := _root(head) * _frame
				head.goal = _shored(clampf((head.pos * _frame).x, root.x - NUMB_FAR, root.x + NUMB_FAR), head.low(0.3) + 0.2 * sin(_clock * 0.1 + head.id), _strand() + 5.5)
				head.look_to = _frame.basis * Vector3(0.2 * sin(_clock * 0.07), -0.3, 1.0).normalized()
				head.jaw_to = 0.5
				head.resting = Build.flat(head.goal - head.pos).length() < (5.0 if head.resting else 2.0)


func _toward(head: Head, at: Vector3) -> Vector3:
	var way := (at - head.pos).normalized() * _frame.basis
	way.z = maxf(way.z, 0.25)
	way.y = clampf(way.y, -0.8, 0.5)
	return _frame.basis * way.normalized()


func _bare(head: Head, at: Vector3, chin := 0.12) -> Vector3:
	var way := _toward(head, at)
	return Vector3(way.x, chin, way.z).normalized()


func _make_way(at: Vector3) -> void:
	if _hands.is_empty():
		_forth_to = minf(_forth_to, maxf((at * _frame).z - HOME.z - BITE_ROOM, -SLIDE))


func _settle() -> void:
	for head in whole():
		if head.resting and kneel == 0 and _depth < 1.0:
			_make_way(head.pos)
	_paddle()
	_boil()
	_depth = lerpf(_depth, _depth_to, 0.05)
	_forth_speed += (_forth_to - _forth) * 0.022 - _forth_speed * 0.18
	_forth += _forth_speed
	_brace = move_toward(_brace, _brace_to, 0.05)
	_ashore = move_toward(_ashore, _ashore_to, 0.025)
	_body = _frame * Vector3(0, RISE * smoothstep(0.0, 1.0, _ashore), HOME.z + _forth)
	_give_way()
	_nudge()
	if _clock % BRUSH_EVERY == 0 and health > 0.0 and _depth < 1.0:
		_brush_cover()
	for head in heads:
		_move_head(head)
	_sway()
	for paw in _trunk.paws:
		_move_paw(paw)
	_pose()


func slump() -> void:
	if health <= 0.0:
		return
	for head in whole():
		if head.numb > 0:
			_rest(head)
			head.gain = SLUMP
			_move_head(head)
			_bend(head)
			head.neck.close(head.size)
			_dress(head)


func _move_head(head: Head) -> void:
	var seat := _root(head)
	if head.driven:
		head.speed = head.pos - head.was
		head.steer = head.pos
	else:
		if head.seat != Vector3.ZERO:
			head.was += _carried(head, seat, seat - head.seat)
		if head.has_skull() and health > 0.0 and kneel <= RISE_FRAMES and _depth < 1.0:
			head.goal = _leashed(head, head.goal)
		head.goal = _outdoors(head.goal)
		head.steer = head.goal if head.steer == Vector3.INF else head.steer.lerp(head.goal, SOFT)
		head.speed += (head.steer - head.pos) * 0.021 * head.gain - head.speed * 0.29 * sqrt(head.gain)
		head.speed = head.speed.limit_length(1.3)
		head.pos = head.was + head.speed
		if head.has_skull() and health > 0.0 and not _greeting and _depth < 1.0:
			if kneel <= RISE_FRAMES:
				head.pos = head.pos.lerp(_leashed(head, head.pos, NECK_NEAR), LEASH_PULL * (0.3 if head.resting else 1.0))
	if head.life == Life.WHOLE and Coast.at(head.pos) > 0.0 and _depth < 1.0:
		head.pos.y = maxf(head.pos.y, head.low(-head.look.y))
	head.was = head.pos
	head.seat = seat
	head.look = head.look.slerp(_within_neck(head), 0.14).normalized()
	head.flow()
	head.jaw = lerpf(head.jaw, head.jaw_to, 0.25)
	head.flat = lerpf(head.flat, head.flat_to, 0.16)


func _outdoors(at: Vector3) -> Vector3:
	return main.clamp_to_street(at, INDOORS) + Vector3.UP * at.y if Coast.at(at) > 8.0 else at


func _carried(head: Head, seat: Vector3, far: Vector3) -> Vector3:
	if not head.resting:
		return far * CARRY
	var ahead := _frame.basis.z
	return ahead * maxf(far.dot(ahead), 0.0) * smoothstep(NECK_AHEAD + 2.0, NECK_AHEAD, (head.nape() - seat).dot(ahead))


func _paddle() -> void:
	var gap := clampf(Coast.angle(main.player.position) * (0.9 if _dire else FOLLOW), -TURN_MOST, TURN_MOST) - _turn
	var free := fallen == 0 and kneel == 0 and _depth < 1.0 and not _doing(["_slam", "_claw", "_swipe", "_toss", "_despair", "_thrash"])
	var want := signf(gap) * minf(SWIM_MOST * (1.6 if _dire else 1.0), sqrt(1.6 * SWIM_BRAKE * absf(gap))) if free and absf(gap) > (0.013 if _swim != 0.0 else SWIM_FROM) else 0.0
	var brakes := absf(want) < absf(_swim) or want * _swim < 0.0
	if brakes and absf(_swim) > 0.0026 and _clock % 7 == 0:
		main.street.ripple(_body + _frame.basis * Vector3(signf(_swim) * 8.0, 0, 2.0), 57.0 * absf(_swim))
	_swim = move_toward(_swim, want, (SWIM_BRAKE if brakes else SWIM_GAIN) * (1.8 if _dire else 1.0))
	_steer(_turn + _swim)
	_push += Vector3(0, 1.3, -1.1) * _swim * SWIM_FAR


func _steer(turn: float) -> void:
	_turn = turn
	_frame = _facing(turn)
	for paw in _trunk.paws:
		paw.turn = turn


func _boil() -> void:
	_dread = move_toward(_dread, _dread_to if fallen < 60 else 0.0, 0.012)
	for i in VENTS.size():
		_vents[i].position = _body + _frame.basis * VENTS[i]
		_vents[i].emitting = _dread > 0.1 and _depth < 4.0
		_vents[i].amount_ratio = 0.5 * _dread
	if _dread > 0.1 and _depth < 4.0 and _clock % BOIL_EVERY == 0:
		main.street.ripple(_body + Vector3(randf_range(-11, 11), 0, randf_range(-9, 4)), 0.25 * _dread)


func _jar(way: Vector3) -> void:
	_lean_speed += way


func _surge(far: float) -> void:
	_forth_speed += far


func _grapple(power: float) -> void:
	for paw in _trunk.paws:
		if paw.able() and not paw.busy and paw.step >= Paw.STEP_FRAMES:
			main.hazards.scar("claw", paw.home() + paw.ahead() * SCRAPE, paw.ahead(), 1.5 + 0.8 * power)
			main.hazards.impact(paw.home() + paw.ahead() * SCRAPE * 0.5, 0.25 * power, Vector3.UP + paw.ahead())
	main.street.ripple(_body + _frame.basis * Vector3(0, 0, 4.0), 0.6 * power)


func _sway() -> void:
	var want := Vector3(0.025 * sin(_clock * 0.021), clampf((main.player.position * _frame).x * 0.012, -0.2, 0.2), 0) + _push
	for head in heads:
		if head.busy and head.life == Life.WHOLE:
			var pull := (head.pos - _home(head)) * _frame.basis
			want += Vector3(pull.z * 0.016 - pull.y * 0.014, pull.x * 0.011, -pull.x * 0.006)
	_lean_speed += (want.clamp(Vector3(-0.3, -0.35, -0.18), Vector3(0.38, 0.35, 0.18)) - _lean) * 0.045 - _lean_speed * 0.2
	_lean = (_lean + _lean_speed).clamp(-LEAN_MOST, LEAN_MOST)
	_push = Vector3.ZERO


func _move_paw(paw: Paw) -> void:
	if not paw.busy:
		_stand(paw)
	if paw.driven:
		paw.speed = paw.pos - paw.was
	else:
		paw.speed += (paw.goal - paw.pos) * 0.05 * paw.gain - paw.speed * 0.42 * sqrt(paw.gain)
		paw.pos = paw.was + paw.speed
	var root := paw.shoulder(_trunk.chest)
	paw.pos = root + (paw.pos - root).limit_length(Paw.ARM)
	if Coast.at(paw.pos) > -0.6 and paw.pos.y < Paw.PALM:
		paw.pos.y = Paw.PALM
		paw.speed.y = 0.0
	paw.was = paw.pos
	paw.curl = lerpf(paw.curl, paw.curl_to, 0.2)
	paw.tilt = lerpf(paw.tilt, paw.tilt_to, 0.2)


func _land_paw(paw: Paw, at: Vector3, power: float) -> void:
	main.hazards.scar("claw", at + paw.ahead() * 0.8, paw.ahead(), 2.6 * power)
	main.hazards.impact(at, 0.9 * power, Vector3.UP * 0.6 + paw.ahead())
	main.street.ripple(Coast.point(Coast.angle(at), -2.0), 0.6 * power)
	main.sfx.play("land")
	_jar(Vector3(0.035, -0.02 * paw.side, -0.012 * paw.side) * power)


func _dig(paw: Paw, size: float) -> void:
	paw.dug = true
	for tip in paw.tips:
		if tip.y < 0.5 and Coast.at(tip) > 0.3:
			main.hazards.hole(tip, size, func() -> bool: return paw.dug)


func _stand(paw: Paw) -> void:
	paw.gain = 1.6
	paw.heat = 0.0
	if not paw.able():
		paw.dug = false
		paw.goal = _trunk.chest * Vector3(9.2 * paw.side, 1.6, 4.6)
		paw.curl_to = 1.0
		paw.tilt_to = 0.6
		return
	var still: bool = _trunk.paws.all(func(p: Paw) -> bool: return p.step >= Paw.STEP_FRAMES)
	if still and absf(_turn - paw.stand) > Paw.STRIDE and _depth < 1.0 and fallen == 0:
		paw.step = 0
		paw.stand_from = paw.stand
		paw.stand_to = _turn + signf(_turn - paw.stand) * Paw.STRIDE * 0.7
		main.hazards.scratch(paw.home() + paw.ahead() * SCRAPE, paw.ahead(), 1.8)
	if _depth > 2.0:
		paw.stand = _turn
		paw.step = Paw.STEP_FRAMES
	if paw.step < Paw.STEP_FRAMES:
		paw.step += 1
		paw.stand = lerpf(paw.stand_from, paw.stand_to, smoothstep(0.0, 1.0, paw.step / float(Paw.STEP_FRAMES)))
		if paw.step == Paw.STEP_FRAMES:
			main.jolt(0.12)
			main.hazards.spray("step_dust", paw.home(), 2.0)
	var lift := 1.8 * sin(PI * paw.step / float(Paw.STEP_FRAMES)) + 12.0 * maxf(-_lean.x - 0.07, 0.0) + 3.4 * sin(PI * _brace)
	paw.goal = paw.home() + _frame.basis * Vector3(1.3 * paw.side * _brace, lift - _depth, 0.5 * lift)
	if kneel > RISE_FRAMES or doomed() or fallen > 0:
		paw.dug = false
		paw.goal = _frame * Vector3(12.5 * paw.side, -1.2, -13.5)
	var grip := lerpf(Paw.GRIP, 0.45, paw.ashore)
	if paw.ashore != paw.ashore_to:
		paw.ashore = move_toward(paw.ashore, paw.ashore_to, 1.0 / Paw.REACH_FRAMES)
		paw.goal += Vector3(0, 6.5 * sin(PI * paw.ashore), 0)
		paw.gain = 2.6
		lift = 1.0
		if paw.ashore == 1.0:
			paw.pos = paw.home()
			paw.speed = Vector3.ZERO
			main.crash(paw.pos, 2.6, "", 0.8, false)
			_land_paw(paw, paw.home() + paw.ahead() * SCRAPE * 0.5, 1.2)
			_grapple(0.6)
	paw.curl_to = -0.3 if lift > 0.8 else grip
	if paw.dug and (lift > 0.3 or _depth > 1.0 or paw.speed.length() > 0.1):
		paw.dug = false
	elif not paw.dug and lift < 0.1 and paw.speed.length() < 0.02 and paw.curl > grip - 0.08 and _depth < 0.5 and health > 0.0:
		_dig(paw, 0.62)
	paw.tilt_to = -0.12 * lift


func _give_way() -> void:
	if kneel > 0 or health <= 0.0 or _greeting or _depth > SUNK:
		return
	var free := heads.filter(func(h: Head) -> bool: return h.life == Life.WHOLE and (not h.busy or h.waits) and not h.resting)
	for head: Head in free:
		if _doing(["_sweep"]) and head.lane in [0, 4]:
			head.goal += _frame.basis * Vector3(0, 6.0, -3.0)
		for paw in _hands:
			var close := smoothstep(-6.0, 3.0, LANES[head.lane].home.x * paw.side)
			head.goal += _frame.basis * Vector3(-3.0 * paw.side * float(absf(LANES[head.lane].home.x) < 1.0), 4.0, -1.0) * close
			if LANES[head.lane].home.x * paw.side > 12.0:
				head.goal += _frame.basis * Vector3((-5.0 if _doing(["_claw"]) else 1.0) * paw.side, 2.0, 0)
			head.goal = _clear(head, paw.shoulder(_trunk.chest), paw.goal, 3.0 + 1.7 * head.size, signf(LANES[head.lane].home.x * (0.9 if _doing(["_claw"]) else 1.1) - (paw.goal * _frame).x + 0.01))
	var hero: Vector3 = main.player.position + Vector3.UP
	var eye: Vector3 = main._camera.position if _clock > 1 else hero
	for head: Head in free:
		for other in heads:
			if other.busy and not other.waits and other.life == Life.WHOLE:
				var apart: float = absf(LANES[head.lane].home.x - LANES[other.lane].home.x)
				head.goal += _frame.basis.x * _side_of(head, other) * LEAN_AWAY * smoothstep(22.0, 6.0, apart)
		head.goal = _clear(head, hero, hero.lerp(eye, SIGHT), 2.6 * head.size, _side_from(head, hero))
	for turn in APART_TURNS:
		for i in heads.size():
			for k in range(i + 1, heads.size()):
				_part_ways(heads[i], heads[k])
		for head: Head in free:
			for paw in _trunk.paws:
				_off_arm(head, paw)
			head.goal = _off_cover(head, _leashed(head, head.goal))


func _off_cover(head: Head, at: Vector3) -> Vector3:
	for thing: Dictionary in main.arena.columns:
		for ahead: float in [0.0, 1.7]:
			var gap := Build.flat(at + head.look * ahead * head.size - thing.pos)
			var room: float = (thing.size + SKULL_ROOM * head.size + COVER_ROOM) * clampf((thing.tall + head.size + COVER_FADE - at.y) / COVER_FADE, 0.0, 1.0)
			if gap.length() < room:
				at += (gap.normalized() + _frame.basis * Vector3(0, 0.0 if head.resting or kneel > 0 else 0.5, -0.4)).normalized() * (room - gap.length())
	return at


func _brush_cover() -> void:
	for head: Head in heads.duplicate():
		if not head.has_skull() or head.pos.y < 0.0:
			continue
		var tip := head.pos + head.look * 1.5 * head.size
		if head.pos.y < 3.5:
			main.arena.nudge(tip, 0.7 * head.size)
			main.arena.nudge(head.nape(), 0.7 * head.size)
		if not head.driven or not head.able() or _doing(["_quarry"]):
			continue
		var struck: Array[Dictionary] = main.arena.touched(tip, head.nape(), 0.55 * head.size - 0.6)
		for thing in struck:
			main.arena.shake(thing.pos, 0.1)
		if not struck.is_empty():
			var pause: int = main.freeze
			_rebuff(head, struck[0].pos)
			main.freeze = pause
	for paw in _trunk.paws:
		if paw.pos.y < 3.0 and not paw.busy:
			main.arena.nudge(paw.pos + paw.ahead() * 1.6, 1.4)


func _off_arm(head: Head, paw: Paw) -> void:
	var joint: Vector3 = paw.limb.lower.transform.origin
	var arm := [paw.shoulder(_trunk.chest).lerp(joint, 0.5), joint, paw.pos]
	var line := _lines(head)
	for i in line.size() - 1:
		for k in 2:
			var room := (SKULL_ROOM if i == 0 else NECK_ROOM) * head.size + ARM_ROOM
			var near := Geometry3D.get_closest_points_between_segments(line[i], line[i + 1], arm[k], arm[k + 1])
			var gap := near[0] - near[1]
			if gap.length() < room:
				head.goal += (gap.normalized() + _frame.basis * Vector3(0, 0.9, 0.3)).normalized() * (room - gap.length())
				line = _lines(head)


func _limbs() -> Array:
	var list := []
	for paw in _trunk.paws:
		var joint: Vector3 = paw.limb.lower.transform.origin
		list.append([paw.shoulder(_trunk.chest), joint, UPPER_THICK])
		list.append([joint, paw.pos, FORE_THICK])
	return list


func _yields(head: Head) -> float:
	if head.driven or not head.has_skull():
		return 0.0
	if head.resting:
		return 0.0 if head.flat > 0.3 else 0.15
	return 0.5 if head.busy and not head.waits or head.life == Life.GROWING else 1.0


func _part_ways(a: Head, b: Head) -> void:
	var one := _yields(a)
	var two := _yields(b)
	if one + two == 0.0:
		return
	var push := _overlap(a, b, _lines(a), _lines(b)) / (one + two)
	a.goal += push * one
	b.goal -= push * two


func _overlap(a: Head, b: Head, one: PackedVector3Array, two: PackedVector3Array) -> Vector3:
	var most := 0.0
	var push := Vector3.ZERO
	for i in one.size() - 1:
		for k in two.size() - 1:
			if i > 1 and k > 1:
				continue
			var room := (SKULL_ROOM if i == 0 else NECK_ROOM) * a.size + (SKULL_ROOM if k == 0 else NECK_ROOM) * b.size
			var reach := 2.0 * (room - most) + one[i].distance_to(one[i + 1]) + two[k].distance_to(two[k + 1])
			if (one[i] + one[i + 1]).distance_squared_to(two[k] + two[k + 1]) >= reach * reach:
				continue
			var near := Geometry3D.get_closest_points_between_segments(one[i], one[i + 1], two[k], two[k + 1])
			var gap := near[0] - near[1]
			if room - gap.length() > most:
				most = room - gap.length()
				push = (gap.normalized() * _frame.basis * Vector3(1, 1, 0.5) + Vector3(0.35 * _side_of(a, b), 0, 0)).normalized() * most
	return _frame.basis * push


func _within_neck(head: Head) -> Vector3:
	var reach := head.nape() - _root(head)
	var turn := reach.angle_to(head.look_to)
	var cone := SCENE_CONE if _greeting or _depth > SUNK else SKULL_CONE
	if not head.has_skull() or turn <= cone or turn > PI - 0.05:
		return head.look_to
	return head.look_to.rotated(head.look_to.cross(reach).normalized(), turn - cone)


func _along_neck(head: Head) -> Vector3:
	var neck := (head.neck.joints[0] - head.neck.joints[1]).normalized()
	var turn := neck.angle_to(head.look_to)
	return head.look_to if turn <= DROOP else neck.slerp(head.look_to, DROOP / turn).normalized()


func _nudge() -> void:
	if _greeting or _depth > SUNK:
		return
	var pushes := {}
	for head in heads:
		pushes[head] = _off_cover(head, _outdoors(head.pos)) - head.pos if head.has_skull() and health > 0.0 else Vector3.ZERO
	var lines := {}
	for head in heads:
		lines[head] = _lines(head, true)
	for i in heads.size():
		for k in range(i + 1, heads.size()):
			var a := heads[i]
			var b := heads[k]
			var one := _yields(a)
			var two := _yields(b)
			if one + two == 0.0:
				continue
			var push := _overlap(a, b, lines[a], lines[b]) / (one + two)
			pushes[a] += push * one
			pushes[b] -= push * two
	for head in heads:
		head.shove = head.shove.lerp(pushes[head], SOFT)
		head.speed += head.shove * SPRING


func _lines(head: Head, drawn := false) -> PackedVector3Array:
	var at := head.pos if head.driven or drawn else head.goal
	var root := _root(head)
	var way := _way(head)
	var nape := at - head.look * 1.5 * head.size
	var out := root + way * minf(5.0, 0.4 * root.distance_to(nape))
	return PackedVector3Array([at + head.look * 1.7 * head.size, nape, (nape + out) * 0.5 + Vector3.UP * 0.6, out])


func _leashed(head: Head, at: Vector3, least := NECK_AHEAD) -> Vector3:
	var root := _root(head)
	var way := _way(head)
	var skull := head.look * 1.5 * head.size
	var gap := at - skull - root
	var turn := way.angle_to(gap)
	if turn > NECK_CONE:
		gap = gap.rotated(gap.cross(way).normalized(), turn - NECK_CONE)
	gap = gap.normalized() * maxf(gap.length(), NECK_LEAST)
	var ahead := Build.flat(head.look).normalized()
	return root + gap + ahead * maxf(least - gap.dot(ahead), 0.0) + skull


func _clear(head: Head, from: Vector3, to: Vector3, room: float, side: float) -> Vector3:
	var gap := (head.goal - Geometry3D.get_closest_point_to_segment(head.goal, from, to)) * _frame.basis * Vector3(1, 1, 0.3)
	if gap.length() >= room:
		return head.goal
	return head.goal + _frame.basis * (gap.normalized() + Vector3(side, 0.4, 0)).normalized() * (room - gap.length())


func _side_from(head: Head, at: Vector3) -> float:
	return signf(LANES[head.lane].home.x - (at * _frame).x + 0.01)


func _side_of(head: Head, other: Head) -> float:
	return signf(LANES[head.lane].home.x - LANES[other.lane].home.x + 0.1 * (head.twin - other.twin) + 0.01)


func _doing(names: Array) -> bool:
	return _attack.is_valid() and _attack.get_method() in names


func _call_off() -> void:
	for head in heads:
		head.act = -1
		if head.deed.is_valid():
			_quit(head)


func _solos() -> int:
	return heads.filter(func(h: Head) -> bool: return h.deed.is_valid()).size()


func _act_out(head: Head) -> void:
	var out := smoothstep(0.0, 9.0, head.act) * (1.0 - smoothstep(22.0, ACT_FRAMES, head.act))
	var hero: Vector3 = main.player.position + Vector3.UP * 2.0
	var side := signf(LANES[head.lane].home.x + 0.1)
	head.gain = 2.6
	match head.mood:
		0:
			head.goal += (hero - head.goal).normalized() * 5.0 * out
			head.look_to = Vector3(head.look_to.x, 0.02, head.look_to.z).normalized()
		1:
			head.goal += _frame.basis * Vector3(-side * 1.6, 0.6, 1.2) * out
			head.look_to = _frame.basis * Vector3(-side * out * 1.3, 0.05, 1.0).normalized()
		_:
			head.goal += _frame.basis * Vector3(0.5 * sin(head.act * 0.9), 2.2, -0.6) * out
			head.look_to = _frame.basis * Vector3(0.22 * sin(head.act * 0.7), 0.55 * out, 1.0).normalized()
	head.jaw_to = lerpf(head.jaw_to, 0.95, out)
	if head.act == 8 and head.mood != 1:
		main.sfx.play("hiss")


func _muzzle(head: Head) -> Vector3:
	return head.pos + head.look * 1.5 * head.size


func ankle() -> Vector3:
	return _pitcher().pos


func graze(_power: float) -> void:
	var head := _pitcher()
	take(head.title(), 90.0, 45.0, false)
	numb(head.title())


func _pitcher() -> Head:
	var ready := whole()
	ready.sort_custom(func(a: Head, b: Head) -> bool: return a.pos.distance_to(main.player.position) < b.pos.distance_to(main.player.position))
	return ready[0]


func _tick_kneel() -> void:
	kneel -= 1
	var down := kneel > RISE_FRAMES
	_push.x += 0.34 if down else 0.0
	_forth_to -= SLIDE * float(down)
	for head in whole():
		if not down:
			head.resting = false
			continue
		var king := head.kind == "crown"
		head.goal = _shored(_bank(head), head.low(0.34), _strand() + (8.5 if king else 5.2 - head.twin))
		head.gain = 1.5
		head.look_to = _frame.basis * Vector3(clampf(_bank(head) * 0.045, -0.8, 0.8), -0.28 + 0.06 * sin(_clock * 0.09 + head.id), 1.0).normalized()
		head.goal = _off_cover(head, head.goal)
		head.jaw_to = 0.5 + 0.12 * sin(_clock * 0.12 + head.id)
		head.resting = head.pos.y < head.low() + 1.0


func _strand() -> float:
	return STRAND * _ashore


func _bank(head: Head) -> float:
	if _bedded != _clock:
		_bedded = _clock
		_make_beds()
	return _beds[head]


func _make_room() -> void:
	var hero := wrapf(Coast.angle(main.player.position) - _turn, -PI, PI) * ROUND
	var gap := -hero
	_berth = (signf(gap) if absf(gap) > 0.5 else -signf(hero + 0.01)) * maxf(BERTH - absf(gap), 0.0)
	_bedded = -1


func _make_beds() -> void:
	_beds.clear()
	for head in heads:
		_beds[head] = clampf(LANES[head.lane].bank + head.twin * 2.2 + (_berth if head.kind == "crown" else 0.0), -EDGE, EDGE)
	var row := heads.duplicate()
	row.sort_custom(func(a: Head, b: Head) -> bool: return LANES[a.lane].bank + a.twin * 2.2 < LANES[b.lane].bank + b.twin * 2.2)
	for turn in BED_TURNS:
		for i in row.size() - 1:
			var short: float = BED_ROOM * (row[i].size + row[i + 1].size) - (_beds[row[i + 1]] - _beds[row[i]])
			var share := 0.5
			if _berth != 0.0:
				share = 0.0 if row[i].kind == "crown" else 1.0 if row[i + 1].kind == "crown" else 0.5
			if short > 0.0:
				_beds[row[i]] = maxf(_beds[row[i]] - short * share, -EDGE)
				_beds[row[i + 1]] = minf(_beds[row[i + 1]] + short * (1.0 - share), EDGE)


func _mourning_spot() -> Vector3:
	return _shored(0, 0, 7.0)


func _tick_doomed() -> void:
	for head in whole():
		if head.kind == "crown":
			head.goal = _mourning_spot() + Vector3(0, 3.0 + 0.25 * sin(_clock * 0.06), 0)
			head.gain = 1.2
			head.look_to = _toward(head, main.player.position + Vector3(0.6 * sin(_clock * 0.05), 1.0, 0)).normalized()
			head.jaw_to = 0.4 + 0.2 * sin(_clock * 0.09)
		else:
			head.goal = _home(head) + _frame.basis * Vector3(signf(LANES[head.lane].home.x) * 3.0, -4.5, -1.0)
			head.look_to = _along_neck(head)
			head.jaw_to = 0.3


func _tick_fall() -> void:
	fallen += 1
	var king := crown()
	var others := heads.filter(func(h: Head) -> bool: return h != king)
	for i in others.size():
		var head: Head = others[i]
		_die(head, 60 + 120 * i / others.size(), _shored(_bank(head), 0.72 * head.size, (2.6 if head.life == Life.BURNT else 5.6 - 1.4 * absf(head.twin))))
	_die(king, LAST_FALL - DEATH_FRAMES, _shored(_bank(king), 0.72 * CROWN_SIZE, 10.0))
	_push.x += 0.38 * smoothstep(LAST_FALL - 30.0, LAST_FALL, fallen)
	_forth_to -= SLIDE
	if fallen == LAST_FALL:
		_depth_to = 1.0
		main.landing(Build.flat(king.pos), 5.0, "")
		main.sfx.play("fallen")
		main.plunge(_body + _frame.basis * Vector3(0, 0, 4.0), 5.0, 1.0)


func _die(head: Head, at: int, spot: Vector3) -> void:
	if fallen < at:
		if head.life == Life.BURNT and head.kind != "crown":
			return
		var rage := smoothstep(0.0, 30.0, fallen)
		head.goal = _home(head) + _frame.basis * Vector3(2.4 * sin(fallen * 0.13 + head.id * 2.0), (3.5 if head.kind == "crown" else 1.5) * rage, 3.0)
		head.look_to = _frame.basis * Vector3(0.7 * sin(fallen * 0.17 + head.id), 0.35, 0.8).normalized()
		head.jaw_to = 0.95
		head.gain = 1.6
		return
	var u := minf((fallen - at) / float(DEATH_FRAMES), 1.0)
	if fallen == at:
		head.from = head.pos
		main.sfx.play("groan")
	head.driven = true
	head.pos = head.from.lerp(spot, pow(u, 2.2)) + Vector3(0, 2.0 * sin(PI * u) * (1.0 - u), 0)
	head.look_to = _frame.basis * Vector3(0.45 * signf((spot * _frame).x), lerpf(0.3, -0.2, u), 1.0).normalized()
	head.jaw_to = 0.3
	head.gleam = 1.0 - u
	if u == 1.0 and fallen == at + DEATH_FRAMES and head.kind != "crown":
		main.jolt(0.55, Vector3.DOWN * 0.6)
		main.sfx.play("land")
		main.hazards.crater(spot, 1.8 * head.size)
		main.hazards.rocks(Build.flat(spot), 5, 0.25, 0.9)
		main.hazards.spray("dust_ring", spot, 1.6)


func _root(head: Head) -> Vector3:
	return _trunk.chest * (LANES[head.lane].root + Vector3(head.twin * TWIN_APART, 0, 0))


func _way(head: Head) -> Vector3:
	var way: Vector3 = (_trunk.chest.basis * (LANES[head.lane].way + Vector3(head.twin * TWIN_SPREAD, 0, 0))).normalized()
	return Vector3(way.x, maxf(way.y, LEVEL), way.z).normalized()


func _bend(head: Head) -> void:
	head.arch(_root(head), _way(head), _trunk.chest * (LANES[head.lane].root * CORE - Vector3(0, 1.0, 2.0)), _trunk.chest.basis * Vector3(0, 1.0, -0.8))


func _close_neck(i: int) -> void:
	heads[i].neck.close(heads[i].size)


func _dress(head: Head) -> void:
	head.pose(_power, health > 0.0, _lit.has(head.title()) or head.kind == "crown" and _lit.has("plug"))


func _pose() -> void:
	var strong := _enraged or health <= 0.0
	_power = move_toward(_power, 1.0 if strong else 0.0, 0.03)
	main.mood(_power, _dread)
	main.street.stir(_body, _depth)
	var life := 1.0 - smoothstep(60.0, LAST_FALL, fallen)
	_trunk.hold(_body, _depth, _lean, life * lerpf(0.012 * sin(_clock * 0.05), 0.026 * sin(_clock * 0.085), _dread) + _swell, _turn)
	_trunk.pose(_body, _depth, _clock, life, {fury = _power, gleam = life, heat = 0.5 * crown().heat, lit = float(_lit.has("body"))}, _lean, _turn)
	for head in heads:
		_bend(head)
	Tangle.part(heads, _limbs() + main.arena.columns.map(func(c: Dictionary) -> Array: return [c.pos, c.pos + Vector3.UP * c.tall, c.size]), _side_of, _frame.basis.x)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(_close_neck, heads.size(), -1, true))
	for head in heads:
		_dress(head)
	for i in LANES.size():
		var out := Vector3.ZERO
		for head in heads:
			if head.lane == i:
				out += head.neck.base
		_trunk.collar(LANES[i].collar, LANES[i].root, LANES[i].way, out)
	var king := crown()
	_halo.visible = kneel > RISE_FRAMES or doomed()
	_halo.transform = Transform3D(Basis(Quaternion(Vector3.UP, king.look)).scaled(Vector3.ONE * king.size * (1.35 + 0.12 * sin(_clock * 0.3))), king.nape())
