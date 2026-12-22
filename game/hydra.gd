extends "res://boss.gd"

const Head = preload("res://hydra_head.gd")
const Hide = preload("res://hide.gd")
const Spine = preload("res://spine.gd")
const Neck = preload("res://neck.gd")
const MODELS := ["trunk", "fang", "marsh", "flame", "crown"]
const ARM_REACH := 1.7
const ARM_STEP := 22
const Life = Head.Life
const MAX_HEALTH := 1650.0
const MAX_STAGGER := 100.0
const KNEEL_FRAMES := 220
const RISE_FRAMES := 26
const FALL_FRAMES := 470
const TOPPLE := 0
const LAST_WORD := "Cut"
const BLOCK := 1.9
const TINT := Color("8b2fd0")
const BLOOD := Color("c58cff")
const BAR := [[Color("c79bff"), Color("6a1fae")], [Color("ffe2ff"), Color("b53cff")]]
const GLINT_FRAMES := 16
const STRIKE_FRAMES := 6
const HOME := Vector3(0, 0, -15.0)
const SHORE := -5.5
const WANDER := 5.0
const LANES := [
	{kind = "fang", root = Vector3(-7.0, 1.6, 1.4), home = Vector3(-13.4, 10.2, 7.2)},
	{kind = "marsh", root = Vector3(-3.6, 2.6, 2.4), home = Vector3(-7.0, 11.4, 6.0)},
	{kind = "crown", root = Vector3(0, 3.2, 1.3), home = Vector3(0, 12.0, 4.6)},
	{kind = "flame", root = Vector3(3.6, 2.6, 2.4), home = Vector3(7.0, 11.4, 6.0)},
	{kind = "fang", root = Vector3(7.0, 1.6, 1.4), home = Vector3(13.4, 10.2, 7.2)},
]
const SINGLE := {size = 1.6, health = 110.0, sear = 170.0}
const TWIN := {size = 1.15, health = 65.0, sear = 95.0}
const CROWN_SIZE := 2.1
const STUMP_FRAMES := Head.STUMP_FRAMES
const GROW_FRAMES := Head.GROW_FRAMES
const NUMB_FRAMES := 260
const BITE_RADIUS := 3.4
const SNAP_RADIUS := 3.0
const SLAM_HALF := 1.9
const SWEEP_HALF := 2.3
const SURGE_RADIUS := 7.5
const BREATH_HALF := 1.4
const BREATH_TIME := 16
const DEATH_FRAMES := 46
const WALL_HIT := 306
const ROCK_FRAMES := 46
const TUMBLE_FRAMES := 52
const SIDE_FURY := 240
const HUNT_TELL := 48
const ACT_FRAMES := 44
const REVENGE_GAP := 16
const DIVE_EVERY := 4
const HORNS_UP := -2.6
const TANK_REACH := 3.2
const DEEP := 21.0
const CHIN := -0.16
const EDGE := 18.0

var heads: Array[Head] = []

var _parts := {}
var _count := 0
var _body := HOME
var _depth := 0.0
var _depth_to := 0.0
var _body_node: Node3D
var _hide := Hide.new("trunk")
var _arms: Array[Dictionary] = []
var _tail: Spine
var _tail_line := Neck.new()
var _aims: Array[Vector3] = []
var _team: Array[Head] = []
var _power := 0.0
var _cut := false
var _loose: Node3D
var _dying := {}
var _side_wait := 200
var _act_wait := 60
var _dives := 0
var _halo: MeshInstance3D


func _init() -> void:
	health = MAX_HEALTH


func _ready() -> void:
	for file: String in MODELS:
		_parts.merge(Build.parts("res://assets/hydra/%s.glb" % file))
	_body_node = _parts.Body
	add_child(_body_node)
	_hide.wear(_body_node)
	for side: float in [-1.0, 1.0]:
		var arm: Node3D = _parts.Arm.duplicate()
		add_child(arm)
		_hide.wear(arm)
		_arms.append({node = arm, side = side, x = 0.0, from = 0.0, to = 0.0, step = ARM_STEP})
	_tail = Spine.new(_parts.Tail)
	var holder := Node3D.new()
	holder.name = "Tail"
	holder.add_child(_tail)
	add_child(holder)
	_hide.wear(holder, true)
	_hide.tell("size", 1.5)
	for i in LANES.size():
		_grow(i, 0.0, SINGLE if i != 2 else {size = CROWN_SIZE, health = INF, sear = 0.0})
	_halo = Build.add(self, Build.hoop(0.9, 1.0), Build.paint(Color(Build.ACT, 0.9), true))
	_halo.visible = false
	for head in heads:
		head.goal = _home(head)
		head.pos = head.goal
		head.was = head.pos
	_pose()


func _exit_tree() -> void:
	for title: String in _parts:
		if is_instance_valid(_parts[title]) and not _parts[title].is_inside_tree():
			_parts[title].free()


func _grow(lane: int, twin: float, build: Dictionary, at := -1) -> Head:
	var head := Head.new()
	head.id = _count
	_count += 1
	head.lane = lane
	head.twin = twin
	head.kind = LANES[lane].kind
	head.size = build.size
	head.health = build.health
	head.sear = build.sear
	add_child(head)
	head.build(_parts)
	heads.insert(heads.size() if at < 0 else at, head)
	return head


func furious() -> bool:
	return health <= MAX_HEALTH * 0.5


func doomed() -> bool:
	return health <= 0.0 and not _cut


func center() -> Vector3:
	return _body


func crown() -> Head:
	return heads.filter(func(h: Head) -> bool: return h.kind == "crown")[0]


func weak_spot() -> Vector3:
	return _loose.position if _cut else crown().nape()


func execute() -> void:
	main.vault()


func whole() -> Array[Head]:
	return heads.filter(func(h: Head) -> bool: return h.life == Life.WHOLE)


func stumps() -> Array[Head]:
	return heads.filter(func(h: Head) -> bool: return h.life == Life.STUMP)


func gauges() -> Array:
	var burnt := heads.filter(func(h: Head) -> bool: return h.life == Life.BURNT).size()
	return [["Heads: %d" % whole().size(), whole().size() / 9.0], ["Burned: %d" % burnt, burnt / (heads.size() - 1.0)]]


func targets() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if _cut or _depth > 6.0:
		return []
	var boss := crown()
	if doomed():
		return [{part = "plug", pos = boss.nape(), radius = 2.2}]
	for head in whole():
		var exposed := kneel > 0 and head == boss
		list.append({part = "plug" if exposed else head.title(), pos = _touch(head), radius = 1.45 * head.size})
	list.append({part = "body", pos = _body + Vector3(0, 3.0 - _depth, 1.5), radius = 5.5})
	return list


func _touch(head: Head) -> Vector3:
	if not head.resting:
		return head.pos
	var best := head.pos
	for joint: Vector3 in head.neck.joints:
		if joint.y < 3.0 and joint.z > SHORE and joint.distance_to(main.player.position) < best.distance_to(main.player.position):
			best = joint
	return best


func solids() -> Array[Vector3]:
	var list: Array[Vector3] = []
	for head in heads:
		if not head.resting:
			continue
		for along: float in [-1.4, 0.0, 1.2]:
			list.append(Build.flat(head.pos + head.look * along * head.size))
		if head.flat > 0.5:
			for joint: Vector3 in head.neck.joints:
				if joint.y < 3.0:
					list.append(Build.flat(joint))
	return list


func flinch(part: String, way: Vector3, force: float) -> void:
	for head in heads:
		if head.title() == part or part == "plug" and head.kind == "crown":
			if head.driven:
				head.look = (head.look + way * 0.3 * force).normalized()
			else:
				head.speed += (way * 0.5 + Vector3(0, 0.25, 0)) * force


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
	health = maxf(health - damage * share, 0.0)
	if health <= 0.0:
		_fall()
	elif kneel == 0 and _depth < 1.0:
		stagger += push
		if stagger >= MAX_STAGGER:
			_start_kneel()


func numb(part: String) -> void:
	for head in whole():
		if head.title() == part:
			head.numb = NUMB_FRAMES
			_drop(head)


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
	head.health = 0.0
	head.flat_to = 0.0
	head.bed = Vector3(clampf(head.pos.x, -EDGE + 3.0, EDGE - 3.0), 0, clampf(head.pos.z, SHORE + 3.0, SHORE + 8.5))
	main.part_broken(head.pos)
	main.hazards.spray("ichor", head.pos, 1.9, BLOOD)
	main.hazards.toss(loose, Vector3(rng.randf_range(-0.16, 0.16), 0.55, 0.12), Vector3(0.13, 0.07, 0.1), 110)


func _severed_copy(head: Head) -> Node3D:
	var loose: Node3D = head.skull.duplicate()
	main.hazards.add_child(loose)
	if head.kind != "crown":
		for mesh: MeshInstance3D in loose.find_children("*", "MeshInstance3D", true, false):
			if mesh.material_override:
				mesh.material_override = mesh.material_override.duplicate()
	return loose


func _drop(head: Head) -> void:
	if head.hunt >= 0:
		_side_wait = SIDE_FURY
	elif head in _team and _attack.is_valid() and _attack.get_method() not in ["_chain", "_slam"]:
		main.hazards.clear(["warning", "glob"])
		_stop()
		_pause = 24
	head.release()


func _regrow(head: Head) -> void:
	main.regrown(head.pos)
	if head.twin != 0.0:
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


func _start_kneel() -> void:
	stagger = 0.0
	kneel = KNEEL_FRAMES
	_call_off()
	_stop()
	_pause = 26
	main.hazards.clear(["warning", "stray", "glob"])
	main.felled(Build.flat(weak_spot()))


func _fall() -> void:
	_call_off()
	_stop()
	kneel = 0
	_depth_to = 0.0
	main.hazards.clear_all()
	main.last_stand(_mourning_spot())


func shot_down() -> void:
	for tank: Dictionary in main.arena.cars:
		tank.node.visible = false
	for tree: Dictionary in main.arena.columns:
		tree.node.find_child("*Line", true, false).visible = false
	var at := weak_spot()
	var king := crown()
	_loose = _severed_copy(king)
	king.life = Life.BURNT
	_dying = {tumble = _loose.transform, lands = Vector3(clampf(at.x - 7.0, -EDGE + 5.0, EDGE), 0.75 * CROWN_SIZE, 4.0)}
	_cut = true
	main.slain(at)


func _stop() -> void:
	_attack = Callable()
	_team.clear()
	for head in heads:
		if head.hunt < 0:
			head.release()


func loom() -> void:
	_clock += 1
	_call_off()
	_stop()
	_depth_to = 0.0
	for head in heads:
		_rest(head)
		head.jaw_to = 0.3 + 0.2 * sin(_clock * 0.06 + head.id)
	_settle()


func idle() -> void:
	_clock += 1
	for head in heads:
		_rest(head)
	_settle()


func tick() -> void:
	if fallen >= FALL_FRAMES:
		return
	_clock += 1
	_tick_lit()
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
		_tick_side()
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
		if kneel == 0 and _depth < 1.0:
			_hunt(head, _ahead(14.0))


func _home(head: Head) -> Vector3:
	var lane: Dictionary = LANES[head.lane]
	var apart := Vector3(head.twin * 1.9, 1.8 * head.twin * signf(lane.home.x), 0)
	var sway := Vector3(1.5 * sin(_clock * (0.02 + 0.004 * (head.id % 4)) + head.id * 1.9), 1.2 * sin(_clock * (0.029 + 0.005 * (head.id % 3)) + head.id * 2.7), 1.3 * sin(_clock * (0.016 + 0.003 * (head.id % 5)) + head.id))
	return _body + lane.home + apart + sway - Vector3(0, _depth * 1.7, 0)


func _rest(head: Head) -> void:
	head.gain = 1.0
	head.goal = _home(head)
	head.look_to = _toward(head, main.player.position + Vector3(0, 1.5, 0))
	head.look_to = Vector3(head.look_to.x, maxf(head.look_to.y, CHIN), head.look_to.z).normalized()
	head.jaw_to = 0.24 + 0.34 * pow(maxf(sin(_clock * 0.028 + head.id * 1.7), 0.0), 3.0)
	if not head.busy:
		head.flat_to = 0.0
	match head.life:
		Life.STUMP:
			var beat := _clock * 0.13 + head.id
			head.goal = head.bed + Vector3(0.8 * sin(beat), 2.3 + 0.7 * sin(beat * 1.7), 0.5 * cos(beat))
			head.look_to = Vector3(0.35 * sin(beat * 0.7), -0.25 + 0.2 * sin(beat), 1.0).normalized()
			head.gain = 1.6
		Life.BURNT:
			head.goal = _body + LANES[head.lane].root * Vector3(1.6, 0, 0) + Vector3(head.twin * 2.0, 1.3 - _depth * 1.7, 9.6 + 0.5 * absf(head.twin))
			head.look_to = Vector3(0.1 * signf(LANES[head.lane].root.x), -0.35, 1.0).normalized()
			head.gain = 0.5
		Life.GROWING:
			var burst := sin(PI * minf(head.age / float(GROW_FRAMES), 1.0))
			head.goal = head.goal.lerp(main.player.position + Vector3(4.0 * head.twin, 5.5, -5.0), 0.75 * burst)
			head.gain = 3.0
			head.jaw_to = 0.95
			head.look_to.y = 0.05
		_:
			if heads.any(func(h: Head) -> bool: return h.life == Life.GROWING) and not head.busy:
				head.goal += Vector3(0, 1.0, -3.0)
			elif _attack.is_valid() and not head.busy:
				head.goal.z += 1.6
			if head.act >= 0:
				_act_out(head)
			if head.numb > 0:
				head.goal = Vector3(head.goal.x, head.low(0.3) + 0.2 * sin(_clock * 0.1 + head.id), SHORE + 3.5)
				head.look_to = Vector3(0.2 * sin(_clock * 0.07), -0.3, 1.0).normalized()
				head.jaw_to = 0.5
				head.resting = Build.flat(head.goal - head.pos).length() < 2.0


func _toward(head: Head, at: Vector3) -> Vector3:
	var way := (at - head.pos).normalized()
	way.z = maxf(way.z, 0.25)
	way.y = clampf(way.y, -0.8, 0.5)
	return way.normalized()


func _bare(head: Head, at: Vector3, chin := 0.12) -> Vector3:
	var way := _toward(head, at)
	return Vector3(way.x, chin, way.z).normalized()


func _settle() -> void:
	var drift := clampf(main.player.position.x * 0.5, -WANDER, WANDER)
	if fallen == 0 and kneel == 0 and _depth < 1.0 and not (_attack.is_valid() and _attack.get_method() == "_slam"):
		_body.x += clampf((drift - _body.x) * 0.02, -0.07, 0.07)
	_depth = lerpf(_depth, _depth_to, 0.05)
	_give_way()
	for head in heads:
		if head.driven:
			head.speed = head.pos - head.was
		else:
			head.speed += (head.goal - head.pos) * 0.021 * head.gain - head.speed * 0.29 * sqrt(head.gain)
			head.speed = head.speed.limit_length(1.3)
			head.pos = head.was + head.speed
		if head.life == Life.WHOLE and head.pos.z > SHORE and _depth < 1.0:
			head.pos.y = maxf(head.pos.y, head.low(-head.look.y))
		head.was = head.pos
		head.look = head.look.slerp(head.look_to, 0.14).normalized()
		head.jaw = lerpf(head.jaw, head.jaw_to, 0.25)
		head.flat = lerpf(head.flat, head.flat_to, 0.16)
	_pose()


func _give_way() -> void:
	for head in whole():
		if head.busy or head.resting or kneel > 0 or fallen > 0:
			continue
		if _attack.is_valid() and _attack.get_method() == "_sweep" and head.kind == "fang":
			head.goal += Vector3(0, 6.0, -3.0)
		for other in heads:
			if other == head:
				continue
			if not (other.busy or other.life == Life.STUMP):
				var apart := (head.goal - other.goal) * Vector3(1, 1, 0.5)
				var space := 1.75 * (head.size + other.size)
				if apart.length() < space:
					head.goal += (apart.normalized() + Vector3(0.6 * signf(LANES[head.lane].home.x - LANES[other.lane].home.x + 0.1 * (head.twin - other.twin) + 0.01), 0, 0)).normalized() * (space - apart.length()) * 0.6
				continue
			var tip := other.pos if other.driven else other.goal
			var near := Geometry3D.get_closest_point_to_segment(head.goal, _root(other) + Vector3.UP * 5.0, tip)
			var gap := (head.goal - near) * Vector3(1, 1, 0.3)
			var room := 1.7 * (head.size + other.size)
			if gap.length() < room:
				var out := Vector3(signf(LANES[head.lane].home.x - LANES[other.lane].home.x + 0.1 * (head.twin - other.twin) + 0.01), 0.4, 0)
				head.goal += (gap.normalized() + out).normalized() * (room - gap.length())


func _tick_attack() -> void:
	if not _attack.is_valid():
		_pause -= 1
		if _pause <= 0:
			_choose()
		return
	if _attack.call(_t):
		_stop()
		_pause = 3 if _fury else 14
	_t += 1


func _call_off() -> void:
	for head in heads:
		head.hunt = -1
		head.act = -1


func _hunt(head: Head, aim: Vector3) -> void:
	head.release()
	head.busy = true
	head.hunt = 0
	head.prey = aim
	main.hazards.warn_circle(aim, SNAP_RADIUS, HUNT_TELL, "stray")


func _hunting() -> bool:
	return heads.any(func(h: Head) -> bool: return h.hunt >= 0)


func _tick_side() -> void:
	for head in heads:
		if head.hunt < 0:
			continue
		if not head.able() or _bite(head, head.hunt, HUNT_TELL, 34, head.prey, "Stray bite", SNAP_RADIUS):
			head.release()
			head.hunt = -1
			_side_wait = SIDE_FURY
		else:
			head.hunt += 1
	_side_wait -= 1
	if _hunting() or _side_wait > 0 or not _fury or not _attack.is_valid() or _attack.get_method() in ["_dive", "_roar", "_chain"] or whole().size() < 4:
		return
	var ready := _ready_heads(_ahead(14.0))
	if ready.size() > 1:
		_hunt(ready[1], _ahead(14.0))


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
			head.goal += Vector3(-side * 1.6, 0.6, 1.2) * out
			head.look_to = Vector3(-side * out * 1.3, 0.05, 1.0).normalized()
		_:
			head.goal += Vector3(0.5 * sin(head.act * 0.9), 2.2, -0.6) * out
			head.look_to = Vector3(0.22 * sin(head.act * 0.7), 0.55 * out, 1.0).normalized()
	head.jaw_to = lerpf(head.jaw_to, 0.95, out)
	if head.act == 8 and head.mood != 1:
		main.sfx.play("hiss")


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
	var hero: Vector3 = main.player.position
	var ready := _ready_heads(hero)
	if ready.is_empty():
		_pause = 10
		return
	var fire := _ready_heads(hero, "flame")
	var marsh := _ready_heads(hero, "marsh")
	var edge := ready.filter(func(h: Head) -> bool: return h.kind == "fang")
	var options := {bite = _strike.bind(_biter(ready)), chain = _chain, slam = _slam}
	if not fire.is_empty() or crown() in ready:
		options.breath = _breath.bind(fire[0] if not fire.is_empty() else crown())
	if not marsh.is_empty():
		options.spit = _spit.bind(marsh[0])
	options.sweep = _sweep.bind(edge[-1] if not edge.is_empty() else ready[-1])
	_dives += 1
	if stumps().is_empty() and not _hunting() and _dives >= DIVE_EVERY and heads.all(func(h: Head) -> bool: return h.numb == 0):
		options.dive = _dive
	var opening := _last == "roar"
	options.erase(_last)
	if opening and options.has("breath"):
		_last = "breath"
	elif not stumps().is_empty() and options.has("breath") and rng.randf() < 0.55:
		_last = "breath"
	else:
		_last = options.keys()[rng.randi() % options.size()]
	_attack = options[_last]


func _biter(ready: Array[Head]) -> Head:
	var fangs := ready.filter(func(h: Head) -> bool: return h.kind == "fang")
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
		var out := _home(head) + (Vector3(0, -3.0, 1.5) if t < 26 else Vector3(1.5 * sin(t * 0.5 + head.id), 2.5 if head.kind != "crown" else 0.5, 3.5))
		head.goal = out
		head.gain = 1.8
		head.jaw_to = 0.1 if t < 26 else 0.85
		if t >= 26:
			head.look_to = (_toward(head, main.player.position) + Vector3(0.25 * sin(t * 0.7 + head.id), 0.5, 0)).normalized()
	if t == 28:
		_enraged = _fury
		main.roar(crown().pos)
		if _fury:
			main.surge(crown().pos)
	return t >= (92 if _fury else 76)


func _strike(t: int, head: Head) -> bool:
	var tell := 34 if _fury else 44
	if t == 0:
		_aims = [_ahead(16.0)]
		_enlist(head)
		main.hazards.warn_circle(_aims[0], BITE_RADIUS, tell)
	var done := _bite(head, t, tell, 10 if _fury else 60, _aims[0], "Bite", BITE_RADIUS)
	if not _fury:
		return done
	var gap := 26
	if t == gap:
		var ready := _ready_heads(_ahead(14.0))
		if ready.is_empty():
			return done
		_enlist(ready[0])
		_aims.append(_ahead(14.0))
		main.hazards.warn_circle(_aims[1], BITE_RADIUS, tell)
	if _team.size() < 2:
		return done
	return _bite(_team[1], t - gap, tell, 46, _aims[1], "Second bite", BITE_RADIUS)


func _chain(t: int) -> bool:
	var tell := 40 if _fury else 44
	var gap := 25 if _fury else 28
	var hits := clampi(whole().size(), 3, 7)
	if t == 0:
		_aims.clear()
	if t % gap == 0 and _aims.size() < hits and _team.size() == _aims.size():
		var spot := _ahead(12.0)
		var ready := _ready_heads(spot)
		if not ready.is_empty():
			_aims.append(spot)
			var biter := _biter(ready) if _team.size() % 2 == 0 else ready[0]
			_enlist(biter)
			biter.start = t
			main.hazards.warn_circle(spot, SNAP_RADIUS, tell)
	var busy := false
	var team := _team.duplicate()
	for i in team.size():
		var head: Head = team[i]
		if head.busy and head.able() and team.rfind(head) == i:
			if _bite(head, t - head.start, tell, 50 if i == hits - 1 else 5, _aims[i], "Snap chain", SNAP_RADIUS):
				head.release()
			else:
				busy = true
	return not busy and t > gap


func _bite(head: Head, t: int, tell: int, rest: int, spot: Vector3, title: String, radius: float) -> bool:
	if not head.able():
		return true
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
		main.crash(spot, radius, title, 0.7, false)
		main.sfx.play("bite")
		if main.arena.burst(spot, radius * 0.6):
			numb(head.title())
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
		var fans := mini(3 if _fury else 1, ready.size())
		for i in fans:
			_enlist(ready[i])
		_team.sort_custom(func(a: Head, b: Head) -> bool: return _root(a).x < _root(b).x)
		var first := (fans - 1) * (0.5 if absf(hero.x) < EDGE - 9.0 else 1.0 if hero.x > 0.0 else 0.0)
		for i in _team.size():
			var root := Build.flat(_root(_team[i]))
			var far := hero + Vector3((i - first) * 9.0, 0, 0)
			var way := (far - root).normalized()
			var reach := minf(root.distance_to(far) + 4.0, 26.0)
			var end: Vector3 = main.clamp_to_street(root + way * reach, 2.5)
			_aims.append(end)
			main.hazards.warn_rake(_shore(root, end), end, SLAM_HALF, tell)
		main.sfx.play("groan")
	var team := _team.duplicate()
	for i in team.size():
		var head: Head = team[i]
		if not head.able():
			continue
		var root := Build.flat(_root(head))
		var end := _aims[i]
		var way := (end - root).normalized()
		head.resting = t > tell and t < tell + rest
		if t < strike:
			var hold := clampf((t - strike * 0.6) / (strike * 0.4), 0.0, 1.0)
			head.goal = root + Vector3((i - (team.size() - 1) * 0.5) * 3.5, 0, 0) + way * (3.0 - 3.0 * hold) + Vector3(0, 13.0 + 1.0 * hold, 0) + _tremble(0.22 * hold)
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
				_land_neck(_shore(root, end), end)
		elif t < tell + rest:
			head.flat_to = 1.0
			head.goal = end + Vector3(0.2 * sin(t * 0.3), 0.95 * head.size, 0)
			head.gain = 2.0
			head.look_to = way
			head.jaw_to = 0.35
	return t >= tell + rest + 14 or not team.any(func(h: Head) -> bool: return h.able())


func _shore(root: Vector3, end: Vector3) -> Vector3:
	return root.lerp(end, clampf((SHORE - root.z) / maxf(end.z - root.z, 0.1), 0.0, 1.0))


func _land_neck(from: Vector3, to: Vector3) -> void:
	main.hit_lane(from, to, SLAM_HALF, "Neck slam")
	for i in 4:
		var at := from.lerp(to, i / 3.0)
		main.crash(at, 1.9, "", 0.9 if i == 3 else 0.5, false)
		main.arena.burst(at, 1.9)
	main.sfx.play("land")


func _breath(t: int, head: Head) -> bool:
	var tell := 42 if _fury else 50
	var gap := tell + BREATH_TIME + 10
	var start := 16
	var rakes := 3 if _fury else 2
	if t == 0:
		_enlist(head)
		main.sfx.play("stoke")
	if not head.able():
		return true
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
	if k == 0:
		var mouth := Vector3(head.pos.x, 0, SHORE - 6.0)
		var hero := _ahead(10.0)
		var end: Vector3 = main.clamp_to_street(hero + (hero - mouth).normalized() * 7.0)
		_aims = [_shore(mouth, end), end]
		main.hazards.warn_rake(_aims[0], _aims[1], BREATH_HALF, tell, "warning", BREATH_TIME)
	var part := clampf(float(k - tell) / BREATH_TIME, 0.0, 1.0)
	head.look_to = _bare(head, _aims[0].lerp(_aims[1], part), 0.12 if k < tell - 4 else -0.14)
	head.jaw_to = 0.3 + 0.75 * smoothstep(0.0, 0.55, float(k) / tell)
	if k < tell:
		head.goal += Vector3(0, 1.5, -2.5) * float(k) / tell
	if k == tell - GLINT_FRAMES:
		main.glint(head.eye(), 6.0)
	if k == tell:
		main.hazards.flames(_aims[0], _aims[1], BREATH_HALF, BREATH_TIME, _muzzle.bind(head))
	return false


func _muzzle(head: Head) -> Vector3:
	return head.pos + head.look * 1.5 * head.size


func _spit(t: int, head: Head) -> bool:
	var tell := 40 if _fury else 48
	var globs := 4 if _fury else 3
	var gap := 13
	var start := 12
	if t == 0:
		_enlist(head)
	if not head.able():
		return true
	head.goal = _home(head) * Vector3(1, 0, 1) + Vector3(0, 12.0, 0)
	head.gain = 1.4
	var i := (t - start) / gap
	var beat := (t - start) % gap
	head.jaw_to = 0.9 if t > start and i < globs else 0.2
	if t >= start and i < globs:
		head.goal.z += 3.0 * sin(PI * beat / gap)
		head.look_to = _bare(head, main.player.position, -0.22 if beat < 4 else 0.12)
		if beat == 0:
			var turn := i * 2.4
			var off := Vector3.ZERO if i == 0 else Vector3(cos(turn), 0, sin(turn)) * 5.2
			main.hazards.glob(_muzzle(head), main.clamp_to_street(_ahead(18.0) + off, 1.0), tell)
			main.sfx.play("spit")
	return t >= start + gap * globs + 34


func _sweep(t: int, head: Head) -> bool:
	var tell := 48 if _fury else 60
	var across := 26 if _fury else 32
	var turn := tell + across + 8
	var last := not _fury
	if t == 0:
		_enlist(head)
		_aims = [Vector3(0, 0, clampf(main.player.position.z, SHORE + SWEEP_HALF, 12.0)), Vector3(signf(_home(head).x + 0.01), 0, 0)]
		main.hazards.warn_lane(_aims[0], SWEEP_HALF, -_aims[1].x, tell, EDGE + 3.0)
		main.sfx.play("groan")
	if not head.able():
		return true
	var side := _aims[1].x
	if _fury and t >= turn:
		if t == turn:
			main.hazards.warn_lane(_aims[0], SWEEP_HALF, side, 40, EDGE + 3.0)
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
		main.hit_box(head.pos, Vector2(2.4, SWEEP_HALF), "Neck sweep")
		main.arena.shake(head.pos, 1.6)
		for tank: Dictionary in main.arena.near(main.arena.cars, head.pos, TANK_REACH):
			main.arena.light(tank)
		if t % 4 == 0:
			main.hazards.rocks(Build.flat(head.pos), 1, 0.24, 0.8)
			main.hazards.spray("water", Build.flat(head.pos), 0.5)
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
		_dives = 0
		main.sfx.play("groan")
		main.hazards.geyser(_body + Vector3(0, 0, 3.0), 7.0)
	if t < burst - 14:
		_depth_to = DEEP
	if t == sink:
		_aims = [Vector3(clampf(main.player.position.x, -WANDER - 4.0, WANDER + 4.0), 0, SHORE + 2.5)]
		main.hazards.warn_circle(_aims[0], SURGE_RADIUS, swim)
	if t >= sink and t < burst:
		_body.x = lerpf(_body.x, _aims[0].x, 0.07)
		if t % 5 == 0:
			main.hazards.spray("water", Vector3(_body.x + rng.randf_range(-3, 3), 0.3, -9.0), 1.1)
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
			head.goal = Vector3(clampf(_body.x + low.x * 0.95 + head.twin * 2.4, -EDGE, EDGE), head.low(0.25) + 0.25 + 0.2 * sin(t * 0.12 + head.id), SHORE + 3.4 + 0.25 * absf(low.x) - head.twin * 1.5)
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
				main.hazards.spray("water", Vector3(king.pos.x + side * 2.2, 0.1, king.pos.z), 0.55, Color.WHITE, Vector3(side, 0.7, 0.4))
	if t == burst:
		main.landing(_aims[0], SURGE_RADIUS, "Surge")
		main.sfx.play("splash")
		main.hazards.geyser(_aims[0] + Vector3(0, 0, -2.5), 9.0)
		if _fury:
			main.hazards.ring(_aims[0], 34)
	return t >= burst + rest + 8


func _tick_kneel() -> void:
	kneel -= 1
	var down := kneel > RISE_FRAMES
	for head in whole():
		if not down:
			head.resting = false
			continue
		var home: Vector3 = LANES[head.lane].home
		var king := head.kind == "crown"
		head.goal = Vector3(clampf(_body.x + home.x * 1.05 + head.twin * 2.4, -EDGE, EDGE), head.low(0.34), SHORE + (7.0 if king else 3.2 - head.twin))
		head.gain = 1.5
		head.look_to = Vector3(home.x * 0.03, -0.28 + 0.06 * sin(_clock * 0.09 + head.id), 1.0).normalized()
		head.jaw_to = 0.5 + 0.12 * sin(_clock * 0.12 + head.id)
		head.resting = head.pos.y < head.low() + 1.0


func _mourning_spot() -> Vector3:
	return Vector3(clampf(_body.x, -8.0, 8.0), 0, 0.5)


func _tick_doomed() -> void:
	for head in whole():
		if head.kind == "crown":
			head.goal = _mourning_spot() + Vector3(0, 3.0 + 0.25 * sin(_clock * 0.06), 0)
			head.gain = 1.2
			head.look_to = (_toward(head, main.player.position + Vector3(0, 1.0, 0)) + Vector3(0.05 * sin(_clock * 0.05), 0, 0)).normalized()
			head.jaw_to = 0.4 + 0.2 * sin(_clock * 0.09)
		else:
			head.goal = _home(head) + Vector3(signf(LANES[head.lane].home.x) * 3.0, -4.5, -1.0)
			head.jaw_to = 0.3


func _tick_fall() -> void:
	fallen += 1
	var king := crown()
	var others := heads.filter(func(h: Head) -> bool: return h != king)
	for i in others.size():
		_die(others[i], 70 + 170 * i / others.size(), Vector3(LANES[others[i].lane].home.x * 1.25 + others[i].twin * 3.0, 0.7 * others[i].size, -3.4 - 1.1 * absf(others[i].twin) - (4.0 if others[i].life == Life.BURNT else 0.0)))
	_die(king, WALL_HIT - DEATH_FRAMES, Vector3(-main.street.SIDE + 1.6, 9.0, -4.0))
	if fallen > WALL_HIT:
		king.driven = true
		king.pos = Vector3(-main.street.SIDE + 1.6, 9.0, -4.0).lerp(Vector3(-15.5, 0.9, -5.0), pow(minf((fallen - WALL_HIT) / 60.0, 1.0), 2.0))
		if fallen == WALL_HIT + 60:
			main.jolt(0.5)
			main.sfx.play("land")
			main.hazards.spray("water", king.pos, 2.0)
	_tumble()
	if fallen == WALL_HIT:
		main.tear(king.pos)
		main.jolt(1.0)
		main.hazards.bury(king.pos + Vector3(1.0, 1.5, 1.5), Build.flat(_dying.lands) + Vector3(0.4, 0, -1.3), ROCK_FRAMES)


func _die(head: Head, at: int, spot: Vector3) -> void:
	if fallen < at:
		if head.life == Life.BURNT and head.kind != "crown":
			return
		var rage := smoothstep(0.0, 30.0, fallen)
		head.goal = _home(head) + Vector3(2.4 * sin(fallen * 0.13 + head.id * 2.0), 1.5 * rage, 3.0)
		head.look_to = Vector3(0.7 * sin(fallen * 0.17 + head.id), 0.35, 0.8).normalized()
		head.jaw_to = 0.95
		head.gain = 1.6
		return
	var u := minf((fallen - at) / float(DEATH_FRAMES), 1.0)
	if fallen == at:
		head.from = head.pos
		main.sfx.play("groan")
	head.driven = true
	head.pos = head.from.lerp(spot, pow(u, 2.2)) + Vector3(0, 2.0 * sin(PI * u) * (1.0 - u), 0)
	head.look_to = Vector3(0.45 * signf(spot.x - _body.x), lerpf(0.3, -0.2, u), 1.0).normalized()
	head.jaw_to = 0.3
	head.gleam = 1.0 - u
	if u == 1.0 and fallen == at + DEATH_FRAMES and head.kind != "crown":
		main.jolt(0.55, Vector3.DOWN * 0.6)
		main.sfx.play("land")
		main.hazards.spray("water", spot, 2.0)
		main.hazards.spray("dust_ring", spot, 1.6)


func _tumble() -> void:
	var u := minf(fallen / float(TUMBLE_FRAMES), 1.0)
	var from: Transform3D = _dying.tumble
	var lying := Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.35) * Basis(Vector3.RIGHT, 0.12)
	var spin := Basis(Vector3(0.4, 1.0, 0.3).normalized(), (1.0 - u) * 9.0)
	_loose.transform = Transform3D((spin * lying).scaled(Vector3.ONE * CROWN_SIZE), from.origin.lerp(_dying.lands, u) + Vector3.UP * 15.0 * u * (1.0 - u))
	if fallen == TUMBLE_FRAMES:
		main.crash(Build.flat(_dying.lands), 3.0, "", 0.7, false)
	var buried := WALL_HIT + ROCK_FRAMES
	if fallen >= buried:
		crown().gleam = maxf(1.0 - (fallen - buried) / 20.0, 0.0)
	if fallen >= TUMBLE_FRAMES and fallen <= buried:
		var snap := maxf(sin(fallen * 0.21), 0.0) * smoothstep(TUMBLE_FRAMES, TUMBLE_FRAMES + 30.0, fallen)
		_loose.get_node(Head.MOUTH).rotation.x = 0.1 + 0.7 * snap
		if fallen % 30 == 0 and fallen < WALL_HIT:
			main.sfx.play("bite")


func _root(head: Head) -> Vector3:
	return _body + LANES[head.lane].root + Vector3(head.twin * 1.1, -_depth, 0)


func _pose() -> void:
	var strong := _enraged or health <= 0.0
	_power = move_toward(_power, 1.0 if strong else 0.0, 0.03)
	_hide.tell("fury", _power)
	main.street.mood(_power)
	main.street.stir(_body, _depth)
	var life := 1.0 - smoothstep(60.0, WALL_HIT, fallen)
	_body_node.position = _body + Vector3(0, 0.55 * life * sin(_clock * 0.03) - _depth, 0)
	_hide.tell("lit", 1.0 if _lit.has("body") else 0.0)
	_hide.tell("gleam", life)
	_hide.tell("heat", 0.5 * crown().heat)
	_pose_tail(life)
	for arm in _arms:
		_pose_arm(arm)
	for head in heads:
		head.pose(_root(head), LANES[head.lane].root.x, _power, health > 0.0, _lit.has(head.title()) or head.kind == "crown" and _lit.has("plug"), _cut and fallen < WALL_HIT)
	var king := crown()
	_halo.visible = kneel > RISE_FRAMES or doomed()
	_halo.transform = Transform3D(Basis(Quaternion(Vector3.UP, king.look)).scaled(Vector3.ONE * king.size * (1.35 + 0.12 * sin(_clock * 0.3))), king.nape())


func _pose_tail(life: float) -> void:
	var side := 1.0 if _body.x < 0.0 else -1.0
	var line := PackedVector3Array()
	for i in 41:
		var u := i / 40.0
		var wave := sin(u * 9.0 - _clock * 0.035) * life
		line.append(_body + Vector3(side * (15.5 - 12.0 * u + 1.5 * wave * (1.0 - u)), 5.2 * absf(sin(u * 6.6 + 0.9)) * (1.15 - 0.35 * u) - 1.4 + 0.5 * wave - _depth, -5.0 - 8.0 * sin(u * PI) - 1.2 * wave))
	_tail_line.follow(line, Vector3.UP, (line[0] - line[1]).normalized())
	_tail.bend(_tail_line)


func _pose_arm(arm: Dictionary) -> void:
	if arm.step >= ARM_STEP and absf(_body.x - arm.x) > ARM_REACH and _depth < 1.0 and fallen == 0:
		arm.merge({step = 0, from = arm.x, to = _body.x + signf(_body.x - arm.x) * ARM_REACH * 0.7}, true)
	if _depth > 2.0:
		arm.merge({x = _body.x, step = ARM_STEP}, true)
	if arm.step < ARM_STEP:
		arm.step += 1
		arm.x = lerpf(arm.from, arm.to, smoothstep(0.0, 1.0, arm.step / float(ARM_STEP)))
		if arm.step == ARM_STEP:
			main.jolt(0.12)
			main.hazards.spray("step_dust", Vector3(arm.x + 10.7 * arm.side, 0.4, SHORE - 1.0), 2.0)
	var lift := sin(PI * arm.step / float(ARM_STEP)) if arm.step < ARM_STEP else 0.0
	var node: Node3D = arm.node
	node.transform = Transform3D(Basis(Vector3.RIGHT, -0.16 * lift) * Basis.from_scale(Vector3(arm.side, 1, 1)), Vector3(arm.x, 0.9 * lift - _depth, HOME.z))
