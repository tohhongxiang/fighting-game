extends "res://effects.gd"

const Boulder = preload("res://boulder.gd")
const BOULDER_RADIUS := 3.1
const CAR_RADIUS := 5.2
const MAX_BOULDERS := 3
const FLIGHT := 26
const FIREBALL := 36
const DANGER := 4.0
const LOB := {flight = FLIGHT, arch = 12.0, power = 0.6, glint = 16, size = 1.0, full = 1.0, lock = FLIGHT, hard = false}
const RETURN_DUE := 5
const SKID := 14
const SKID_FAR := 2.6
const COOLING := 50
const SPLIT := 0.3
const OPENING := 3
const SMEAR := 0.8
const FULL := Vector3(4.0, 3.6, 4.0)
const CROSSWISE := Transform3D(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, -0.8, 0))
const RING_SPEED := 18.0 / 60.0
const RING_END := 34.0
const RING_CALM := 12
const SLABS := 56
const BULLET_SPEED := 4.5
const BULLET_FRAMES := 24
const TRACER_FRAMES := 9
const BLAZE = preload("res://shaders/blaze.gdshader")
const STREAM = preload("res://shaders/stream.gdshader")
const PUFFS := 70
const LIVE_FRAMES := 70
const LIVE_TELL := 26
const GAS_FUSE := 26
const ICE_FRAMES := 420
const BEAMS := ["beam", "breath", "sweep"]
const LAMPS := 4
const RAY_HALF := 0.9
const RAY_ROOT := 6.0
const TIDE_SPEED := 0.3
const TIDE_HALF := 1.0
const TIDE_CREST := 2.4
const TIDE_BULGE := 2.3
const TIDE_TALL := 6.6
const TIDE_REACH := 1.65
const ARC_VAST := 10.0
const TIDE_ROUND := 32.0
const Coast = preload("res://coast.gd")
const DRY := 26
const SMOTHER := 20
const EVER := 1 << 20
const SPIKE_GAP := 1.35
const SPIKE_RISE := 7.0
const SPIKE_TALL := Vector2(0.6, 2.9)
const SPIKE_LIFE := 110
const BASALT := Color("574f5c")
const SPIKE_LAYERS := [[0.0, 1.0, 0.22, 0.0], [-0.55, 0.66, 0.1, -0.32], [0.6, 0.6, 0.1, 0.34], [-0.95, 0.36, -0.1, -0.6], [0.98, 0.34, -0.1, 0.6], [-0.3, 0.42, -0.45, -0.1], [0.34, 0.46, -0.42, 0.12]]
const FLAME_LIFE := 34.0
const POOLS := ["acid", "water", "ice", "gas"]
const Reflection = preload("res://reflection.gd")
const ARROW_FRAMES := 78

static var _thorn_mesh: Mesh
static var _sleeve := Build.shade(preload("res://shaders/halo.gdshader"))


func _ready() -> void:
	super()
	# Without this hidden stone, the shader compiles in the first throw and stops the game for seconds.
	var early := Boulder.new(scars.land, false)
	add_child(early)
	early.position = Vector3.DOWN * 3.0
	early.scale = Vector3.ONE * 0.01


func clear_all() -> void:
	clear(["warning", "stray", "splat", "fire", "pool", "glob", "step", "blast", "rock", "boulder", "returned", "beam", "trench", "topple", "falling", "ring", "rend", "tide", "sweep", "breath", "bullet", "sight", "spikes"])


func warn_circle(pos: Vector3, radius: float, tell: int, kind := "warning", element := "") -> Node3D:
	var circle := _zone(pos, Vector2(radius, radius), false, element)
	_track(kind, circle, func(t: int, node: Node3D) -> bool:
		_heat(node, t, tell)
		return t >= tell)
	return circle


func warn_lane(center: Vector3, half: float, way: float, tell: int, long := 18.2, element := "") -> Node3D:
	var node := _zone(center, Vector2(long, half), true, element)
	node.get_meta("paint").set_shader_parameter("way", way)
	_track("warning", node, func(t: int, lane: Node3D) -> bool:
		_heat(lane, t, tell)
		return t >= tell + 26)
	return node


func warn_arc(middle: float, away: float, reach: float, half: float, way: float, tell: int, element := "", outward := false, stay := 26) -> Node3D:
	var node := _zone(Coast.HUB, Vector2(half, half), true, element)
	node.set_meta("reach", reach)
	node.set_meta("outward", outward)
	var paint: ShaderMaterial = node.get_meta("paint")
	paint.set_shader_parameter("way", way)
	paint.set_shader_parameter("outward", outward)
	paint.set_shader_parameter("vast", half > ARC_VAST)
	lay_arc(node, middle, away)
	_track("warning", node, func(t: int, lane: Node3D) -> bool:
		_heat(lane, t, tell)
		return t >= tell + stay)
	return node


func lay_arc(node: Node3D, middle: float, away: float) -> void:
	var bend := Coast.RADIUS + away
	var half: Vector2 = node.get_meta("half")
	var deep := half.x if node.get_meta("outward") else half.y
	var long: float = node.get_meta("reach") * bend
	half = Vector2(deep, long) if node.get_meta("outward") else Vector2(long, deep)
	node.rotation.y = middle
	node.get_child(0).mesh.size = _volume(Vector2.ONE * (bend + deep))
	node.set_meta("half", half)
	node.set_meta("bend", bend)
	node.get_meta("paint").set_shader_parameter("half_size", half)
	node.get_meta("paint").set_shader_parameter("bend", bend)


static func lane_at(node: Node3D, spot: Vector3) -> Vector3:
	var local := node.transform.affine_inverse() * spot
	if not node.has_meta("bend"):
		return local
	var bend: float = node.get_meta("bend")
	var along := atan2(local.x, local.z) * bend
	var off := Vector2(local.x, local.z).length() - bend
	return Vector3(off, 0, along) if node.get_meta("outward") else Vector3(along, 0, off)


func boulder(pos: Vector3, tell: int, hand: Object, car: Node3D = null, radius := 0.0, hold := Callable(), follow := Callable(), pace := LOB) -> void:
	var state := {aimed = true, rest = false, car = car != null, to = pos, push = Vector3.ZERO, due = tell, window = pace.get("due", RETURN_DUE)}
	if radius == 0.0:
		radius = CAR_RADIUS if car else BOULDER_RADIUS
	if not hold.is_valid():
		hold = func() -> Vector3: return hand.pos + Vector3(0, 2.6, 0.4)
	var stone: MeshInstance3D = MeshInstance3D.new() if car else Boulder.new(scars.land)
	add_child(stone)
	stone.scale = Vector3.ONE if car else FULL
	if car:
		car.reparent(stone, false)
		car.position = Vector3.ZERO
	state.carry = func() -> void: _carry(stone, hold.call(), car, pace.size)
	state.carry.call()
	stone.set_meta("state", state)
	var trail := Particles.make("meteor" if car else "wake", 1.0, Color.WHITE if car else scars.land.dust)
	trail.emitting = false
	stone.add_child(trail)
	var circle := _zone(pos, Vector2(radius, radius), false)
	var ground: ShaderMaterial = circle.get_meta("paint")
	_track("rock", circle, func(t: int, spot: Node3D) -> bool:
		_heat(spot, t, tell)
		spot.position = Vector3(state.to.x, spot.position.y, state.to.z)
		return t >= tell or not state.aimed)
	var from := [Vector3.ZERO]
	_track("boulder", stone, func(t: int, _stone: Node3D) -> bool:
		if state.rest:
			if stone is Boulder and t <= tell + COOLING:
				stone.strain(lerpf(1.0, SPLIT, smoothstep(0.0, COOLING, t - tell)))
			if pace.hard and t <= tell + SKID:
				var gone := float(t - tell) / SKID
				var way := Build.flat(state.to - from[0]).normalized()
				stone.position = state.to.lerp(main.clamp_to_street(state.to + way * SKID_FAR, 1.9), 1.0 - pow(1.0 - gone, 3.0)) + Vector3.UP * (1.0 + 1.3 * sin(PI * gone) * (1.0 - gone))
				stone.rotate(Vector3.UP.cross(way).normalized(), 0.22 * (1.0 - gone))
				grind("boulder %d" % stone.get_instance_id(), stone.position, 1.9)
			return false
		state.due = tell - t
		if t == tell - pace.glint:
			main.glint(stone.position)
			if pace.hard:
				if car == null:
					stone.answer(0.05)
				ground.set_shader_parameter("answer", 1.0)
		if t < tell - pace.flight:
			if hand.out() or main.titan.kneel > 0 or main.titan.reeling():
				shatter(stone)
				return false
			if follow.is_valid() and t < tell - pace.lock:
				state.to = follow.call()
			state.carry.call()
			if stone.position != from[0]:
				state.push = (stone.position - from[0]) / (2.0 if main.titan.hasty() else 1.0)
			from[0] = stone.position
			return false
		if t == tell - pace.flight:
			state.flying = true
			trail.emitting = true
			main.sfx.play("swing_heavy")
			main.sfx.play("whistle")
			if pace.hard:
				wave(from[0], 7.0)
				spray("bloom", from[0], 0.8, Color("ffe2b0"), state.to - from[0])
		var steps: float = pace.flight + 1.0
		var u: float = (t - tell + steps) / steps
		var goal: Vector3 = state.to + Vector3.UP
		stone.position = from[0].lerp(goal, u) + Vector3(0, pace.arch * u * (1.0 - u), 0)
		if pace.hard:
			stone.position += (state.push - launch(from[0], state.to, pace)) * steps * u * (1.0 - u) * (1.0 - u)
		if car == null:
			stone.scale = stone.scale.move_toward(FULL * pace.full, 0.2)
		stone.rotation += Vector3(0.17, 0.05, 0)
		if pace.hard and t < tell:
			if t == tell - pace.flight:
				state.turn = stone.basis.orthonormalized()
			state.turn = Basis(Vector3.UP.cross(state.to - from[0]).normalized(), 0.5) * state.turn
			var way: Vector3 = (state.to - from[0]).normalized()
			var smear := SMEAR * smoothstep(0.0, 0.5, u)
			stone.basis = Basis(Vector3.RIGHT + way * way.x * smear, Vector3.UP + way * way.y * smear, Vector3.BACK + way * way.z * smear) * state.turn.scaled_local(Vector3.ONE if car else FULL * lerpf(pace.size, pace.full, u))
			spray("step_dust", Build.flat(stone.position), 2.0)
			if t % 2 == 0:
				spray("grit", stone.position, 0.5, Color.WHITE, -way)
		if t < tell:
			return false
		if pace.hard:
			stone.basis = state.turn.scaled_local(Vector3.ONE if car else FULL * pace.full)
		trail.emitting = false
		if car:
			_release(stone)
			main.wreck(state.to, stone, radius, "Hurled car")
			return false
		if pace.hard:
			main.bombard(state.to, radius, state.to - from[0], "Hurled boulder")
		else:
			main.crash(state.to, radius, "Hurled boulder", pace.power)
		state.rest = true
		state.flying = false
		stone.answer(0.03)
		var resting := boulders()
		if resting.size() > MAX_BOULDERS:
			shatter(resting[0])
		return false)


static func launch(from: Vector3, to: Vector3, pace: Dictionary) -> Vector3:
	return (to + Vector3.UP * (1.0 + pace.arch) - from) / (pace.flight + 1.0)


func _carry(stone: Node3D, at: Variant, car: Node3D, size: float) -> void:
	if at is Vector3:
		stone.position = at
		return
	stone.transform = (at as Transform3D).scaled_local(Vector3.ONE if car else FULL * size)
	if car:
		car.transform = CROSSWISE


func stones() -> Array:
	return _items.filter(func(i: Dictionary) -> bool: return i.kind == "boulder").map(func(i: Dictionary) -> Node3D: return i.node)


func shake_held() -> void:
	for stone: Node3D in stones():
		var state: Dictionary = stone.get_meta("state")
		if not state.rest and not state.get("flying", false):
			state.carry.call()


func strike_spot(stone: Node3D) -> Vector3:
	var state: Dictionary = stone.get_meta("state")
	if not state.rest and state.due <= state.window:
		return state.to + Vector3.UP
	return stone.position if stone.position.y < 10.0 else Vector3.INF


func incoming() -> Array:
	return stones().filter(func(s: Node3D) -> bool: return not s.get_meta("state").rest and s.get_meta("state").due <= s.get_meta("state").window and s.get_meta("state").to.distance_to(main.player.position) < DANGER).map(func(s: Node3D) -> Dictionary: return {part = "incoming", pos = s.get_meta("state").to + Vector3.UP, radius = 2.0})


func boulders() -> Array:
	return stones().filter(func(s: Node3D) -> bool: return s.get_meta("state").rest)


func crush(center: Vector3, radius: float) -> bool:
	var hit := boulders().filter(func(s: Node3D) -> bool: return Build.flat(s.position - center).length() < radius + 1.0)
	for stone: Node3D in hit:
		shatter(stone)
	return not hit.is_empty()


func shatter(stone: Node3D) -> void:
	_release(stone)
	if stone is Boulder:
		stone.strain(1.0)
	_track("bit", stone, func(t: int, _node: Node3D) -> bool:
		if t < OPENING:
			return false
		_burst(stone)
		return true)


func _burst(stone: Node3D, push := Vector3.ZERO) -> void:
	rocks(stone.position, 14, 0.24, 1.2)
	spray("debris", stone.position, 0.8)
	spray("plume", stone.position, 0.7)
	spray("dust_ring", stone.position, 1.0)
	main.sfx.play("rock")
	if not stone is Boulder:
		return
	for part: Node3D in stone.pieces():
		add_child(part)
		var out := (part.position - stone.position).normalized()
		toss(part, push + out * randf_range(0.1, 0.2) + Vector3.UP * randf_range(0.14, 0.3), Vector3(out.z, randf_range(-1, 1), -out.x) * randf_range(0.08, 0.2), 130, 0.6)


func _release(stone: Node3D) -> void:
	stone.get_meta("state").aimed = false
	_items = _items.filter(func(i: Dictionary) -> bool: return i.node != stone)


func return_boulder(stone: Node3D, power: float) -> void:
	_release(stone)
	var from := stone.position
	spray("bloom", from, 0.6, Color("ff3a58"))
	_track("returned", stone, func(t: int, _stone: Node3D) -> bool:
		var u := t / 13.0
		stone.position = from.lerp(main.titan.ankle(), u) + Vector3(0, 5.0 * u * (1.0 - u), 0)
		stone.rotation -= Vector3(0.4, 0.1, 0)
		if t < 13:
			return false
		main.ankle_struck(stone.position, power)
		if stone is Boulder:
			_burst(stone)
		if stone.get_meta("state").car:
			_release(stone)
			main.wreck(Build.flat(stone.position), stone, CAR_RADIUS, "", true)
			return false
		return true)


func warn_blast(car: Dictionary, radius: float, tell: int) -> void:
	_track("blast", _zone(car.pos, Vector2(radius, radius), false), func(t: int, node: Node3D) -> bool:
		node.position = Vector3(car.pos.x, node.position.y, car.pos.z)
		_heat(node, t, tell)
		return t >= tell or car.fuse == 0)


func track_prop(kind: String, node: Node3D, step: Callable) -> void:
	node.reparent(self)
	_track(kind, node, step)


func warn_rake(from: Vector3, to: Vector3, half: float, tell: int, kind := "warning", stay := 0, element := "") -> Node3D:
	var node := _zone((from + to) * 0.5, Vector2(from.distance_to(to) * 0.5, half), true, element)
	lay_rake(node, from, to, half)
	_track(kind, node, func(t: int, lane: Node3D) -> bool:
		_heat(lane, t, tell)
		return t >= tell + stay)
	return node


func lay_rake(node: Node3D, from: Vector3, to: Vector3, half: float) -> void:
	var gap := to - from
	var size := Vector2(gap.length() * 0.5, half)
	node.position = Vector3((from.x + to.x) * 0.5, 0.0, (from.z + to.z) * 0.5)
	node.rotation.y = atan2(-gap.z, gap.x)
	node.get_child(0).mesh.size = _volume(size)
	node.get_meta("paint").set_shader_parameter("half_size", size)
	node.set_meta("half", size)
	node.set_meta("rake", gap.normalized())


func beaming() -> bool:
	return _items.any(func(i: Dictionary) -> bool: return i.kind in BEAMS)


func beam(from: Vector3, to: Vector3, time: int) -> void:
	var node := Node3D.new()
	var core := Build.add(node, _pipe(0.42), Build.paint(Color(2.6, 1.9, 0.9), true))
	var skin := Build.paint(Color(1.7, 0.55, 0.05, 0.6), true)
	skin.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var sheath := Build.add(node, _pipe(1.15), skin)
	var glow := _lamp(node, Build.DANGER, 14.0, 16.0)
	shimmer(glow, 7.0, Vector3.UP)
	main.sfx.play("beam")
	main.ignite(main.titan.furnace())
	var state := {end = float(time), last = 0.0}
	_track("beam", node, func(t: int, _node: Node3D) -> bool:
		var u := minf(t, state.end) / time
		var spot := from.lerp(to, u)
		var mouth: Vector3 = main.titan.furnace()
		var gap := spot - mouth
		var fade := clampf((state.end + 6.0 - t) / 6.0, 0.0, 1.0)
		for pipe: MeshInstance3D in [core, sheath]:
			var thick := fade * randf_range(0.85, 1.15)
			pipe.transform = Transform3D(_along(gap).scaled_local(Vector3(thick, gap.length(), thick)), mouth + gap * 0.5)
		glow.position = spot + Vector3.UP * 1.5
		if t > state.end:
			return fade <= 0.0
		main.scorch(spot, "Furnace beam", main.titan.RAKE_HALF)
		grind("beam", spot, 1.5, Build.MOLTEN)
		if main.beam_blocked(spot):
			state.end = float(t)
		if spot.distance_to(from) - state.last > 2.6 or t == 1:
			state.last = spot.distance_to(from)
			trench(spot, 22)
		return false)


func stream(from: Vector3, to: Vector3, half: float, time: int, mouth: Callable, element: String, title: String, kind := "beam") -> Node3D:
	var paint := Build.ramp(STREAM, element)
	paint.set_shader_parameter("half_", half)
	var node := _crowd(PUFFS, paint)
	node.custom_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 60, 120))
	var glow := _lamp(node, Build.hue(element), 0.0, 12.0)
	var bright := 5.0 / (1 + count(kind))
	main.sfx.play("beam" if element == "fire" else "steam")
	main.ignite(mouth.call(), Build.hue(element))
	var state := {last = -9.0}
	_track(kind, node, func(t: int, _node: Node3D) -> bool:
		var spot := from.lerp(to, minf(float(t) / time, 1.0))
		var fade := clampf((time + 12.0 - t) / 12.0, 0.0, 1.0)
		paint.set_shader_parameter("from", mouth.call())
		paint.set_shader_parameter("to", spot + Vector3.UP * 0.5)
		paint.set_shader_parameter("power", fade)
		glow.position = spot + Vector3.UP * 1.5
		glow.light_energy = bright * fade
		if t > time:
			return fade <= 0.0
		main.scorch(spot, title, half, element)
		main.touch(element, spot, half)
		if spot.distance_to(from) - state.last > half * 1.5:
			state.last = spot.distance_to(from)
			leave(element, spot, half)
		return false)
	return node


func rend(from: Vector3, to: Vector3, half: float, time: int, title := "Claw rend") -> void:
	_track("rend", Node3D.new(), func(t: int, _node: Node3D) -> bool:
		var spot := from.lerp(to, minf(float(t) / time, 1.0))
		main.hit_point(spot, half + main.Player.RADIUS, title)
		for i in 3:
			grind("%s %d" % [title, i], spot + (to - from).normalized().cross(Vector3.UP) * half * 0.62 * (i - 1), half * 0.3)
		if t % 2 == 0:
			spray("plume", spot, 0.7)
			spray("grit", spot, 0.6)
			rocks(spot, 2, 0.3, 0.9)
			main.street.crush(spot, half)
			main.jolt(0.22)
		if t % 5 == 1:
			main.sfx.play("rock")
		return t >= time)


func spikes(from: Vector3, to: Vector3, half: float, time: int, title: String) -> Node3D:
	var way := (to - from).normalized()
	var across := Vector3.UP.cross(way)
	var paint := Build.stone(BASALT)
	paint.next_pass = Build.paint(Color.WHITE, false, Build.INK, 0.05).next_pass
	var rows := int(from.distance_to(to) / SPIKE_GAP)
	var node := _crowd(rows * SPIKE_LAYERS.size(), paint, _thorn())
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	node.custom_aabb = AABB(from, Vector3.ZERO).expand(to).grow(7.0)
	var list := []
	for i in rows:
		var u := (i + 0.5) / rows
		var at := from.lerp(to, u)
		if main.clamp_to_street(at).distance_to(at) > half:
			continue
		for layer: Array in SPIKE_LAYERS:
			var size: float = lerpf(SPIKE_TALL.x, SPIKE_TALL.y, pow(u, 0.75)) * layer[1] * randf_range(0.85, 1.15)
			var turn := Basis(way, -layer[3] * randf_range(0.8, 1.2)) * Basis(across, layer[2] + randf_range(-0.08, 0.08)) * Basis(Vector3.UP, randf() * TAU)
			list.append({at = at + across * layer[0] * half + way * randf_range(-0.35, 0.35), u = u, size = size, turn = turn * Basis.from_scale(Vector3(size * 0.85, size, size * 0.85)), gone = false})
	for i in node.multimesh.instance_count:
		node.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), from))
	var state := {list = list, from = from, to = to, half = half, wall = [], age = 0, grown = time, lit = -1}
	node.set_meta("state", state)
	_track("spikes", node, func(t: int, _node: Node3D) -> bool:
		state.age = t
		if t <= time + SPIKE_RISE or state.lit < 0 and t > SPIKE_LIFE:
			var sunk := smoothstep(SPIKE_LIFE, SPIKE_LIFE + 40.0, t)
			for i in list.size():
				var spike: Dictionary = list[i]
				var risen: float = clampf((t - spike.u * time) / SPIKE_RISE, 0.0, 1.0)
				var high := 1.0 - pow(1.0 - risen, 3.0) + 0.22 * sin(PI * risen)
				if risen > 0.0:
					node.multimesh.set_instance_transform(i, Transform3D(spike.turn, spike.at + Vector3.UP * 2.3 * spike.size * (high - 1.0 - sunk)))
		if t <= time:
			_thrust(state, float(t) / time, t, title)
		paint.set_shader_parameter("heat", smoothstep(time, time + 34.0, t))
		if state.lit >= 0:
			return _blaze(node, state, t - state.lit)
		if t == SPIKE_LIFE:
			state.wall.clear()
		return t >= SPIKE_LIFE + 40)
	return node


func _thrust(state: Dictionary, u: float, t: int, title: String) -> void:
	var spot: Vector3 = state.from.lerp(state.to, u)
	_scythe(state, spot, state.half, title)
	if main.clamp_to_street(spot).distance_to(spot) > state.half:
		return
	state.wall.append([Build.flat(spot), state.half * lerpf(0.5, 0.85, u), u])
	main.street.crush(spot, state.half)
	rocks(spot, 2, 0.26 + 0.12 * u, 0.9)
	if t % 2 == 0:
		spray("plume", spot, 0.5 + 0.5 * u)
		spray("grit", spot, 0.6)
		main.jolt(0.2)
	if t % 5 == 1:
		main.sfx.play("rock")


func _scythe(state: Dictionary, spot: Vector3, half: float, title: String) -> void:
	if main.titan._doing("_quake"):
		main.hit_box_turned(spot, (state.to - state.from).normalized(), Vector2(half, 1.0), title)


func thorns() -> Array:
	var list := []
	for item in _items:
		if item.kind != "spikes" or not is_instance_valid(item.node):
			continue
		var state: Dictionary = item.node.get_meta("state")
		if state.age > state.grown:
			list.append_array(state.wall)
	return list


func kindle(node: Node3D, half: float, time: int, title: String) -> void:
	var state: Dictionary = node.get_meta("state")
	var paint := Build.ramp(BLAZE, "fire")
	paint.render_priority = 4
	var way: Vector3 = (state.to - state.from).normalized()
	var fires := []
	for i in int(state.from.distance_to(state.to) / 0.4):
		var u: float = i * 0.4 / state.from.distance_to(state.to)
		var at: Vector3 = state.from.lerp(state.to, u)
		if main.clamp_to_street(at).distance_to(at) <= half:
			fires.append({at = at + Vector3.UP.cross(way) * half * 0.75 * sin(i * 2.4), u = u, tall = lerpf(4.0, 9.5, u) * randf_range(0.65, 1.2)})
	var flames := _crowd(fires.size(), paint)
	flames.custom_aabb = AABB(state.from, Vector3.ZERO).expand(state.to).grow(8.0)
	for i in fires.size():
		flames.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), fires[i].at))
	node.add_child(flames)
	state.merge({lit = state.age, blaze = half, time = time, title = title, fires = fires, flames = flames, glow = _lamp(node, Color("ff7a1e"), 0.0, 15.0)}, true)


func _blaze(node: MultiMeshInstance3D, state: Dictionary, t: int) -> bool:
	var u: float = float(t) / state.time
	var spot: Vector3 = state.from.lerp(state.to, minf(u, 1.0))
	for i in state.list.size():
		var spike: Dictionary = state.list[i]
		if spike.gone or spike.u > u:
			continue
		spike.gone = true
		node.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), spike.at))
		if spike.size > 0.5:
			rocks(spike.at + Vector3.UP * spike.size, 2 + int(2.0 * spike.size), 0.3, 0.5 + 0.4 * spike.size)
	state.wall.assign(state.wall.filter(func(w: Array) -> bool: return w[2] > u))
	for i in state.fires.size():
		var fire_: Dictionary = state.fires[i]
		var age: float = t - fire_.u * state.time
		var high: float = fire_.tall * smoothstep(0.0, 4.0, age) * (1.0 - smoothstep(12.0, FLAME_LIFE, age))
		state.flames.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(maxf(high * 0.7, 0.001), maxf(high, 0.001), 1.0)), fire_.at))
	state.glow.position = spot + Vector3.UP * 2.5
	state.glow.light_energy = 14.0 * (1.0 - smoothstep(1.0, 1.0 + FLAME_LIFE / state.time, u))
	if u <= 1.0:
		_scythe(state, spot, state.blaze, state.title)
		if main.clamp_to_street(spot).distance_to(spot) <= state.half:
			main.arena.light_near(spot, state.half * 0.5)
			main.street.crush(spot, state.blaze)
			if t % 2 == 0:
				spray("embers", spot, 1.2)
				spray("pillar", spot, lerpf(0.5, 1.1, u))
				spray("debris", spot + Vector3.UP, 0.7)
				main.jolt(0.24)
			if t % 5 == 0:
				scar("scorch", spot, Vector3.BACK, state.blaze * 0.8, Build.DANGER)
				main.sfx.play("rock")
	return u >= 1.0 + FLAME_LIFE / state.time


static func _thorn() -> Mesh:
	if _thorn_mesh:
		return _thorn_mesh
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var rings := [[-0.35, 0.62], [0.55, 0.46], [1.35, 0.27]]
	var spot := func(k: int, i: int) -> Vector3:
		if k == rings.size():
			return Vector3(0.12, 2.0, -0.05)
		var a := TAU * (i % 6) / 6.0 + 0.35 * k
		return Vector3(cos(a), 0, sin(a)) * rings[k][1] * (1.0 + 0.24 * sin((i % 6) * 2.3 + k * 1.7)) + Vector3(0.05 * k, rings[k][0] + 0.12 * sin((i % 6) * 3.1 + k), 0)
	for k in rings.size():
		for i in 6:
			for corner: Array in [[k, i], [k, i + 1], [k + 1, i]] if k == rings.size() - 1 else [[k, i], [k, i + 1], [k + 1, i], [k, i + 1], [k + 1, i + 1], [k + 1, i]]:
				tool.add_vertex(spot.call(corner[0], corner[1]))
	tool.generate_normals()
	_thorn_mesh = tool.commit()
	return _thorn_mesh


func ray(mouth: Callable, reach: Callable, time: int, element: String) -> void:
	var node := Node3D.new()
	var skins: Array[MeshInstance3D] = []
	for layer: Array in [[0.19, Color(2.2, 2.1, 1.9), BaseMaterial3D.BLEND_MODE_MIX], [0.5, Color(Build.hue(element) * 1.8, 0.5), BaseMaterial3D.BLEND_MODE_ADD]]:
		var paint := Build.paint(layer[1], true)
		paint.blend_mode = layer[2]
		skins.append(Build.add(node, _pipe(layer[0]), paint))
	var glow := _lamp(node, Build.hue(element), 12.0, 15.0)
	main.sfx.play("beam")
	main.ignite(mouth.call(), Build.hue(element))
	_track("sweep", node, func(t: int, _node: Node3D) -> bool:
		var from: Vector3 = mouth.call()
		var to: Vector3 = reach.call()
		var gap := to - from
		var thick := clampf((time - t) / 5.0, 0.0, 1.0) * randf_range(0.85, 1.15)
		for skin in skins:
			skin.transform = Transform3D(_along(gap).scaled_local(Vector3(thick, gap.length(), thick)), from + gap * 0.5)
		glow.position = from + gap * 0.35
		if t >= time:
			return true
		main.hit_lane(from - Build.flat(gap).normalized() * RAY_ROOT, to, RAY_HALF, "Crown beam", element)
		for i in 3:
			var spot := Build.flat(from.lerp(to, (i + fmod(t * 0.37, 1.0)) / 3.0))
			spray("sparks", spot, 1.1, Build.hue(element))
			if t % 3 == 0:
				main.touch(element, spot, 1.0, false)
		grind("ray", Build.flat(to), 0.9, Build.hue(element))
		if t % 4 == 0:
			scar("scorch", Build.flat(from.lerp(to, randf_range(0.15, 1.0))), Vector3.BACK, 1.6, Build.hue(element))
		main.jolt(0.14)
		return false)


func tide(from: float, to: float) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/tide.gdshader")
	paint.render_priority = 4
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(TIDE_REACH * TIDE_ROUND * 2.0, to - from + 6.0)
	sheet.subdivide_width = 150
	sheet.subdivide_depth = 120
	var middle := Vector3(0, 0, (from + to) * 0.5)
	var node := Node3D.new()
	var water := Build.add(node, sheet, paint, middle)
	water.layers = Build.WATER
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.custom_aabb = AABB(Vector3(-60, -1, -90), Vector3(120, 12, 140))
	Reflection.of(main).lay(water, paint, Vector2(90, 70))
	paint.set_shader_parameter("sun", main.street._sun.basis.z)
	main.sfx.play("splash")
	var end := int((to - from + TIDE_CREST + TIDE_BULGE) / TIDE_SPEED)
	_track("tide", node, func(t: int, wall: Node3D) -> bool:
		var run := minf(float(t) / end, 1.0)
		var crest := from - TIDE_CREST + t * TIDE_SPEED
		wall.set_meta("front", crest)
		paint.set_shader_parameter("clock", t / 60.0)
		paint.set_shader_parameter("front", crest + TIDE_CREST)
		paint.set_shader_parameter("broken", smoothstep(0.35, 0.8, run))
		paint.set_shader_parameter("tall", TIDE_TALL * smoothstep(0.0, 0.16, run) * lerpf(1.0, 0.42, smoothstep(0.45, 1.0, run)) * (1.0 - smoothstep(end, end + 14.0, t)))
		paint.set_shader_parameter("drain", smoothstep(end + 6.0, end + 70.0, t))
		if t > end:
			return t >= end + 72
		if t % 3 == 0:
			var high := TIDE_TALL * smoothstep(0.0, 0.16, run) * lerpf(1.0, 0.45, smoothstep(0.45, 1.0, run))
			for i in 5:
				var turn := randf_range(-1.5, 1.5)
				var out := Vector3(sin(turn), 0, cos(turn))
				var lip := Coast.point(turn, crest + tide_bulge(turn * TIDE_ROUND) + 2.2) + Vector3.UP * high * 0.85
				if main.clamp_to_street(lip).distance_to(Build.flat(lip)) > 2.0:
					continue
				spray("froth", lip, 1.7, Color.WHITE, out + Vector3.UP * 0.5)
				if i < 2:
					spray("mist", lip + Vector3.UP * 0.6 - out * 1.5, 1.5, Color.WHITE, Vector3.UP * 0.8 - out)
		if t % 4 == 0:
			main.jolt(0.18)
		if t > 5 and absf(tide_gap(wall, main.player.position)) < TIDE_HALF:
			main.hit_point(main.player.position - Coast.out(main.player.position), 2.0, "Tidal wave")
		for item in _items:
			if item.kind in ["fire", "pool"] and is_instance_valid(item.node) and absf(Coast.at(item.node.position) - crest) < 0.5:
				if item.kind == "fire":
					item.node.set_meta("dead", true)
				elif item.node.get_meta("state").kind == "acid":
					item.node.get_meta("state").left = 20
		return false)


static func tide_gap(wave: Node3D, spot: Vector3) -> float:
	return Coast.at(spot) - wave.get_meta("front", -INF) - tide_bulge(Coast.angle(spot) * TIDE_ROUND)


static func tide_bulge(x: float) -> float:
	return 1.5 * sin(x * 0.21) + 0.8 * sin(x * 0.47 + 1.7)


func leave(element: String, spot: Vector3, wide: float, life := 300) -> void:
	match element:
		"fire":
			fire(spot, wide, 120)
		"cold":
			patch("ice", spot, wide * 1.2, ICE_FRAMES)
		"acid":
			patch("acid", spot, wide * 1.1, life)
		"poison":
			patch("gas", spot, wide * 1.4, life)
		"lightning":
			bolt(spot + Vector3(randf_range(-3, 3), 14, randf_range(-3, 3)), spot)


func fire(pos: Vector3, radius: float, life: int) -> void:
	if pools("water", pos, 0.0).size() + pools("ice", pos, 0.0).size() > 0:
		spray("steam", pos, 0.9)
		main.sfx.play("steam")
		return
	var node := _zone(pos, Vector2(radius, radius), false)
	node.get_meta("paint").set_shader_parameter("cooled", 0.05)
	var paint := Build.ramp(BLAZE, "fire")
	paint.render_priority = 4
	scar("scorch", pos, Vector3.BACK, radius * 1.7)
	var haze := shimmer(node, radius * 3.0, Vector3.UP * radius * 1.1)
	var smoke := Particles.make("smoulder", 0.35 * radius)
	smoke.position = Vector3.UP * radius * 0.9
	smoke.preprocess = 0.8
	node.add_child(smoke)
	var cards := 5 + int(radius * 4.0)
	var flames := _crowd(cards, paint)
	for i in cards:
		var a := i * 2.4
		var out := sqrt(float(i) / cards)
		var tall := radius * randf_range(0.75, 1.15) * (1.25 - 0.6 * out) + 0.7
		flames.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(tall * 0.72, tall * 1.0, 1)), Vector3(cos(a), 0, sin(a)) * radius * 0.88 * out))
	node.add_child(flames)
	var blaze := Particles.make("embers", 0.4 + 0.1 * radius)
	node.add_child(blaze)
	var glow := _lamp(node, Color("ff7a1e"), 0.0, 6.0 + 2.4 * radius)
	glow.position = Vector3.UP * (0.8 + 0.4 * radius)
	glow.visible = count("fire") < LAMPS
	node.set_meta("dead", false)
	var state := {left = life}
	_track("fire", node, func(t: int, _node: Node3D) -> bool:
		state.left = mini(state.left - 1, 14 if node.get_meta("dead") else life)
		var left := clampf(state.left / 26.0, 0.0, 1.0)
		glow.light_energy = left * (4.6 + 0.9 * sin(t * 0.31) + 0.6 * sin(t * 0.83 + pos.x))
		blaze.emitting = left > 0.6
		smoke.emitting = left > 0.3
		haze.material_override.set_shader_parameter("power", left)
		node.get_meta("paint").set_shader_parameter("cooled", lerpf(0.9, 0.05, left))
		paint.set_shader_parameter("power", minf(t / 7.0, 1.0) * left)
		if t % 6 == 0 and left > 0.5:
			main.burn(pos, radius)
		if t > 14 and left > 0.5:
			main.hit_point(pos, radius * 0.85, "Burning ground", "fire")
		return state.left <= 0)


func sac(at: Vector3, element: String, radius: float, drops: float) -> Node3D:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/glob.gdshader")
	paint.set_shader_parameter("glow", Build.hue(element))
	var bead := SphereMesh.new()
	bead.radius = radius
	bead.height = radius * 2.0
	bead.radial_segments = 9
	bead.rings = 5
	var ball := Build.add(self, bead, paint, at)
	ball.add_child(Particles.make("drops", drops, Build.hue(element)))
	return ball


func glob(from: Vector3, to: Vector3, tell: int, element: String, wide: float, life := 300) -> void:
	var ball := sac(from, element, 1.0, 1.5)
	warn_circle(to, wide, tell, "splat", element)
	_track("glob", ball, func(t: int, drop: Node3D) -> bool:
		var u := float(t) / tell
		var before := drop.position
		drop.position = from.lerp(to, u) + Vector3.UP * 13.0 * u * (1.0 - u)
		drop.basis = _along(before - drop.position).scaled_local(Vector3(0.85, 1.5, 0.85) * (0.6 + 0.16 * wide))
		if t < tell:
			return false
		main.splat(to, element, wide, life)
		return true)


func blast(at: Vector3, radius: float) -> void:
	scar("scorch", at, Vector3.BACK, radius * 1.3, Build.DANGER)
	spray("pillar", at + Vector3.UP * 0.5, 0.25 * radius)
	spray("soot", at + Vector3.UP, 0.3 * radius)
	spray("embers", at + Vector3.UP, 0.4 * radius)
	flash(at + Vector3.UP * 1.5, 3.4 * radius, Build.DANGER * 0.6, FLARE, 12)
	flash(at + Vector3.UP * 1.5, 1.6 * radius, Color(0.95, 0.8, 0.42), FLARE, 5)
	var fume := ShaderMaterial.new()
	fume.shader = preload("res://shaders/fireball.gdshader")
	fume.render_priority = 1
	var orb := Build.ball(1.0)
	orb.radial_segments = 28
	orb.rings = 14
	var balls := _crowd(7, fume, orb)
	for i in 7:
		var side := Vector3(cos(i * 1.05), 0.35 + 0.35 * (i % 2), sin(i * 1.05)) * 0.52 if i < 6 else Vector3.UP * 0.55
		balls.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (0.62 if i == 6 else randf_range(0.38, 0.5))), side))
	var node := Node3D.new()
	node.position = Build.flat(at)
	node.add_child(balls)
	var glow := _lamp(node, Color("ff8a30"), 0.0, 5.0 * radius)
	glow.position = Vector3.UP * 3.0
	var haze := shimmer(node, 2.4 * radius, Vector3.UP * radius)
	_track("bit", node, func(t: int, _node: Node3D) -> bool:
		glow.light_energy = 26.0 * pow(maxf(1.0 - t / 30.0, 0.0), 2.0)
		glow.visible = t < 30
		balls.scale = Vector3.ONE * radius * lerpf(0.5, 1.0, 1.0 - pow(maxf(1.0 - t / 12.0, 0.0), 2.0))
		balls.visible = t < FIREBALL
		fume.set_shader_parameter("age", minf(float(t) / FIREBALL, 1.0))
		haze.material_override.set_shader_parameter("power", 1.0 - t / 150.0)
		return t >= 150)


func bolt(from: Vector3, to: Vector3) -> void:
	var node := Node3D.new()
	var paints := [Build.paint(Color(2.4, 2.6, 3.2), true), Build.paint(Color(0.5, 0.9, 3.4, 0.7), true)]
	paints[1].blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var links: Array[MeshInstance3D] = []
	for i in 22:
		links.append(Build.add(node, Build.box(Vector3.ONE), paints[i % 2]))
	var glow := _lamp(node, Build.hue("lightning"), 0.0, 18.0)
	glow.position = to + Vector3.UP * 2.0
	node.visible = false
	_track("bit", node, func(t: int, _node: Node3D) -> bool:
		node.visible = true
		var left := 1.0 - t / 13.0
		glow.light_energy = 16.0 * left
		if t % 3 == 1:
			var last := from
			for i in 11:
				var next := from.lerp(to, (i + 1) / 11.0) + Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * (1.1 if i < 10 else 0.0)
				for k in 2:
					var thick := [0.1, 0.3][k] * left as float
					links[i * 2 + k].transform = Transform3D(_along(next - last).scaled_local(Vector3(thick, last.distance_to(next) * 1.06, thick)), (last + next) * 0.5)
				last = next
		return t >= 12)


func geyser(pos: Vector3, tall: float, wide := tall, life := 34) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/geyser.gdshader")
	paint.set_shader_parameter("seed", randf() * 30.0)
	paint.set_shader_parameter("girth", wide / tall)
	var brim: float = main.street.brim(pos, wide)
	var squash := Vector3(1, 1, brim / wide)
	var wall := CylinderMesh.new()
	wall.top_radius = 1.25
	wall.bottom_radius = 0.8
	wall.height = 1.0
	wall.radial_segments = 40
	wall.rings = 8
	wall.cap_top = false
	wall.cap_bottom = false
	var sheet := Build.add(self, wall, paint, pos)
	for i in maxi(6, int(wide * 1.3)):
		var out := Vector3(cos(i * 1.05), 0, sin(i * 1.05))
		spray("burst", pos + out * squash * wide * 0.7 + Vector3.UP * 0.1, tall * 0.2, Color.WHITE, out * 0.5 + Vector3.UP * 1.6)
	for i in 3:
		spray("mist", pos + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * squash * wide * 0.6 + Vector3.UP * 0.3, tall * 0.3)
	_track("bit", sheet, func(t: int, _node: Node3D) -> bool:
		var u := float(t) / life
		var high := tall * sin(PI * minf(0.12 + u * 0.88, 1.0))
		sheet.scale = Vector3(wide * (0.75 + 0.5 * u), maxf(high, 0.05), brim * (0.6 + 0.4 * u))
		sheet.position.y = high * 0.5
		paint.set_shader_parameter("age", u)
		return u >= 1.0)


func patch(kind: String, pos: Vector3, wide: float, life: int) -> void:
	var node := Node3D.new()
	node.position = Build.flat(pos) + Vector3(0, 0.05 + randf() * 0.02, 0)
	var state := {kind = kind, wide = wide, left = life, live = 0, fuse = 0, thaw = 0}
	node.set_meta("state", state)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/pool.gdshader")
	paint.set_shader_parameter("seed", randf() * 40.0)
	paint.set_shader_parameter("kind", POOLS.find(kind))
	paint.set_shader_parameter("spread", 0.0)
	if kind == "gas":
		var fog := Particles.make("gas", wide, Build.hue("poison"))
		fog.position = Vector3.UP * 0.9
		fog.preprocess = 1.3
		node.add_child(fog)
	paint.render_priority = -1
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(wide, wide) * 2.2
	Reflection.of(main).soak(Build.add(node, sheet, paint), paint, sheet.size)
	_track("pool", node, func(t: int, _node: Node3D) -> bool:
		state.left -= 1
		paint.set_shader_parameter("spread", minf(smoothstep(0.0, 16.0, t), clampf(state.left / 24.0, 0.0, 1.0)))
		match state.kind:
			"acid":
				if t > 16 and state.left > 20:
					main.hit_point(pos, wide * 0.85, "Acid pool", "acid")
			"gas":
				if t > 24 and state.left > 20:
					main.breathe(pos, wide * 0.9)
				if state.fuse > 0:
					state.fuse -= 1
					if state.fuse == 0:
						main.gas_blast(pos, wide)
						return true
			"water":
				_tick_live(pos, state)
				paint.set_shader_parameter("charge", 0.0 if state.live == 0 else minf((LIVE_FRAMES - state.live) / float(LIVE_TELL), 1.0) * minf(state.live / 12.0, 1.0))
			"ice":
				if state.left <= 24 and state.thaw > 0:
					state.merge({kind = "water", left = state.thaw, thaw = 0}, true)
		paint.set_shader_parameter("kind", POOLS.find(state.kind))
		return state.left <= 0)


func puddle(pos: Vector3, wide: float, life := 1 << 30) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/pool.gdshader")
	paint.set_shader_parameter("seed", absf(pos.x) * 1.7 + absf(pos.z))
	paint.set_shader_parameter("kind", POOLS.find("water"))
	paint.render_priority = -1
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(wide, wide) * 2.2
	var node := Build.add(self, sheet, paint, Build.flat(pos) + Vector3.UP * (0.035 + 0.002 * fposmod(pos.x, 5.0)))
	Reflection.of(main).soak(node, paint, sheet.size)
	_track("puddle", node, func(t: int, _node: Node3D) -> bool:
		paint.set_shader_parameter("spread", minf(smoothstep(0.0, 24.0, t), smoothstep(0.0, 240.0, life - t)))
		return t >= life)


func _tick_live(pos: Vector3, state: Dictionary) -> void:
	if state.live == 0:
		return
	state.live -= 1
	var since: int = LIVE_FRAMES - state.live
	if since == LIVE_TELL:
		main.electrify(pos, state.wide)
	if since >= LIVE_TELL and state.live > 12:
		main.hit_point(pos, state.wide * 0.95, "Charged water", "lightning")


func react(element: String, at: Vector3, radius: float) -> void:
	for node in pools("", at, radius):
		var state: Dictionary = node.get_meta("state")
		match [element, state.kind]:
			["fire", "acid"]:
				state.merge({left = 0}, true)
				main.sfx.play("erupt")
				spray("meteor", node.position, 2.0)
				fire(node.position, state.wide, 130)
			["fire", "gas"], ["lightning", "gas"]:
				if state.fuse == 0:
					state.fuse = GAS_FUSE
					warn_circle(node.position, state.wide, GAS_FUSE, "blast", "fire")
			["fire", "ice"]:
				state.merge({kind = "water", left = maxi(state.thaw, 480), thaw = 0}, true)
				spray("steam", node.position, 1.0)
				main.sfx.play("steam")
			["lightning", "water"]:
				if state.live == 0:
					state.live = LIVE_FRAMES
					react("lightning", node.position, state.wide * 0.8)
			["cold", "water"]:
				state.merge({kind = "ice", left = ICE_FRAMES, thaw = state.left, live = 0}, true)
				main.sfx.play("frost")
	if element == "cold":
		for item in _items:
			if item.kind == "fire" and Build.flat(item.node.position - at).length() < radius + 1.0:
				item.node.set_meta("dead", true)


func pools(kind: String, at: Vector3, radius: float) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for item in _items:
		if item.kind == "pool" and is_instance_valid(item.node):
			var state: Dictionary = item.node.get_meta("state")
			if state.left > 0 and (kind == "" or state.kind == kind) and Build.flat(item.node.position - at).length() < state.wide + radius:
				found.append(item.node)
	return found


func delay(wait: int, deed: Callable) -> void:
	_track("rend", Node3D.new(), func(t: int, _node: Node3D) -> bool:
		if t < wait:
			return false
		deed.call()
		return true)


func shard(from: Vector3, to: Vector3, tell: int, wide: float, title: String) -> void:
	warn_circle(to, wide, tell, "splat")
	var stone := Boulder.new(scars.land, false)
	add_child(stone)
	stone.position = from
	stone.scale = Vector3.ONE * wide * 0.62
	_track("glob", stone, func(t: int, _node: Node3D) -> bool:
		var u := float(t) / tell
		stone.position = from.lerp(to, u) + Vector3.UP * 26.0 * u * (1.0 - u)
		stone.rotation += Vector3(0.13, 0.04, 0.07)
		if t < tell:
			return false
		main.crash(to, wide, title, 0.35, false)
		return true)


func falling_stone(spot: Vector3, tell: int, wide: float, title: String) -> void:
	warn_circle(spot, wide, tell, "splat")
	var stone := Boulder.new(scars.land, false)
	add_child(stone)
	stone.position = spot + Vector3.UP * 50.0
	stone.scale = Vector3.ONE * wide * 0.8
	stone.visible = false
	_track("glob", stone, func(t: int, _node: Node3D) -> bool:
		var u := maxf(1.0 - (tell - t) / 22.0, 0.0)
		stone.visible = u > 0.0
		stone.position.y = 34.0 * (1.0 - u * u)
		stone.rotation += Vector3(0.09, 0.02, 0.05)
		if t < tell:
			return false
		main.crash(spot, wide, title, 0.45, false)
		return true)


func trench(pos: Vector3, wait: int) -> void:
	crater(pos, 1.6, Build.MOLTEN)
	var node := Node3D.new()
	node.position = pos
	_track("trench", node, func(t: int, _node: Node3D) -> bool:
		if t < wait:
			return false
		main.erupt(pos)
		return true)


func _lamp(parent: Node3D, color: Color, energy: float, reach: float) -> OmniLight3D:
	var glow := OmniLight3D.new()
	glow.light_color = color
	glow.light_energy = energy
	glow.omni_range = reach
	parent.add_child(glow)
	return glow


func _pipe(radius: float) -> CylinderMesh:
	var pipe := CylinderMesh.new()
	pipe.top_radius = radius
	pipe.bottom_radius = radius * 0.7
	pipe.height = 1.0
	pipe.radial_segments = 10
	return pipe


func _along(gap: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.DOWN, gap.normalized()))


func ring(center: Vector3, wait := 0, element := "") -> void:
	var node := Node3D.new()
	node.position = center
	var rift := ShaderMaterial.new()
	rift.shader = preload("res://shaders/rift.gdshader")
	rift.render_priority = 3
	if element != "":
		rift.set_shader_parameter("hue", Build.hue(element))
		rift.set_shader_parameter("calm", 1.0)
	var floor_ := BoxMesh.new()
	Scars.ghost(Build.add(node, floor_, rift))
	var slabs := _crowd(SLABS, _rock_paint if element == "" else _frost(), _spike())
	slabs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	node.add_child(slabs)
	node.visible = false
	node.set_meta("radius", 0.0)
	_track("ring", node, func(t: int, wave_node: Node3D) -> bool:
		if t < wait:
			return false
		var radius := 3.0 + (t - wait) * RING_SPEED
		wave_node.visible = true
		wave_node.set_meta("radius", radius)
		rift.set_shader_parameter("radius", radius)
		rift.set_shader_parameter("past", smoothstep(1.2, 3.0, radius - Build.flat(main.player.position - center).length()))
		floor_.size = Vector3(radius + 1.5, 0.8, radius + 1.5) * 2.0
		if t % 3 == 0:
			scars.lift(center, radius - 3.0 * RING_SPEED, radius, 0.1)
		if t % 2 == 0:
			var spot := center + Vector3.BACK.rotated(Vector3.UP, randf() * TAU) * radius
			if main.clamp_to_street(spot).distance_to(spot) < 1.0:
				spray("grit", spot, 0.5)
				spray("step_dust", spot, 2.2)
		for i in SLABS:
			var a := TAU * i / SLABS
			var size := (0.8 + 0.5 * sin(i * 7.3)) * (1.0 if element == "" else 1.5)
			var tilt := Basis(Vector3.UP, -a) * Basis(Vector3.BACK, (0.7 if element == "" else -0.5) + 0.3 * sin(i * 3.1))
			slabs.multimesh.set_instance_transform(i, Transform3D(tilt.scaled(Vector3.ONE * size), Vector3(cos(a), 0, sin(a)) * (radius - 0.7 + 0.3 * sin(i * 5.7)) + Vector3(0, (0.25 if element == "" else 0.7) * size, 0)))
		if t < wait + RING_CALM:
			return false
		main.hit_ring(center, radius, 0.65, "Shock ring" if element == "" else "Frost wave", element)
		if element != "":
			main.touch(element, center + Build.flat(main.player.position - center).normalized() * radius, 2.0)
		return radius >= RING_END)


func _frost() -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/ice.gdshader")
	return paint


func _spike() -> Mesh:
	var spike := CylinderMesh.new()
	spike.top_radius = 0.0
	spike.bottom_radius = 0.42
	spike.height = 2.2
	spike.radial_segments = 5
	spike.rings = 1
	return spike


func bullet(from: Vector3, to: Vector3) -> void:
	var way := (to - from).normalized()
	var node := Build.add(self, Build.box(Vector3(0.2, 0.2, 3.6)), Build.paint(Color(3.4, 2.6, 1.6), true, Build.CRIMSON, 0.1), from)
	if absf(way.y) < 0.99:
		node.look_at_from_position(from, from + way)
	_track("bullet", node, func(t: int, shot: Node3D) -> bool:
		var start := shot.position
		shot.position += way * BULLET_SPEED
		_tracer(start, shot.position)
		if main.bullet_hit(start, shot.position):
			return true
		if shot.position.y < 0.0:
			var ground: Vector3 = start - way * start.y / way.y
			crater(ground, 0.5)
			spray("plume", ground, 0.4)
			spray("grit", ground, 0.4)
			rocks(ground, 3, 0.16, 0.4)
			main.sfx.play("rock")
		return t > BULLET_FRAMES or shot.position.y < 0.0)


func _tracer(from: Vector3, to: Vector3) -> void:
	var paint := Build.paint(Color(2.6, 1.0, 0.7, 0.8), true)
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var line := Build.add(self, _pipe(0.13), paint)
	if Lean.on():
		Build.add(line, _pipe(1.1), _sleeve)
	_track("bit", line, func(t: int, _node: Node3D) -> bool:
		var left := 1.0 - float(t) / TRACER_FRAMES
		line.transform = Transform3D(_along(to - from).scaled_local(Vector3(left, from.distance_to(to), left)), (from + to) * 0.5)
		paint.albedo_color.a = 0.8 * left
		return t >= TRACER_FRAMES)


func sight() -> void:
	var paint := Build.paint(Color(2.4, 0.25, 0.45, 0.5), true)
	_track("sight", Build.add(self, Build.box(Vector3(0.035, 0.035, 1.0)), paint), func(t: int, line: Node3D) -> bool:
		var from: Vector3 = main.player.muzzle()
		var gap: Vector3 = main.titan.weak_spot() - from
		line.look_at_from_position(from + gap * 0.5, from + gap)
		line.scale = Vector3(1, 1, gap.length() * minf(t / 20.0, 1.0))
		paint.albedo_color.a = 0.4 + 0.25 * sin(t * 0.12)
		return main.struck)


func arrow(from: Vector3, to: Vector3) -> Node3D:
	var gold := Build.paint(Color(3.0, 2.2, 0.8), true)
	var node := Node3D.new()
	Build.add(node, Build.box(Vector3(0.07, 0.07, 1.9)), gold)
	var head := CylinderMesh.new()
	head.top_radius = 0.0
	head.bottom_radius = 0.16
	head.height = 0.5
	Build.add(node, head, gold, Vector3(0, 0, -1.15), Vector3(-PI / 2.0, 0, 0))
	for turn: float in [0.0, PI / 2.0]:
		Build.add(node, Build.box(Vector3(0.02, 0.42, 0.5)), Build.paint(Build.CRIMSON, true), Vector3(0, 0, 0.8), Vector3(0, 0, turn))
	node.add_child(Particles.make("flame", 0.5))
	var glow := _lamp(node, Build.ICHOR, 5.0, 9.0)
	node.position = from
	_track("arrow", node, func(t: int, shaft: Node3D) -> bool:
		var u := t / float(ARROW_FRAMES)
		var goal: Vector3 = main.titan.weak_spot()
		shaft.position = from.lerp(goal, lerpf(u, pow(u, 3.0), 0.7))
		shaft.look_at(goal + (goal - from).normalized())
		shaft.rotate_object_local(Vector3.BACK, t * 0.12)
		if t < ARROW_FRAMES:
			return false
		main.titan.shot_down()
		return true)
	return node


func _heat(node: Node3D, t: int, tell: int) -> void:
	var paint: ShaderMaterial = node.get_meta("paint")
	node.set_meta("left", tell - t)
	paint.set_shader_parameter("fill", clampf(float(t) / tell, 0.0, 1.0))
	paint.set_shader_parameter("drawn", minf(t / 6.0, 1.0))
	paint.set_shader_parameter("urgent", clampf(1.0 - float(tell - t) / SIGNAL, 0.0, 1.0))
	paint.set_shader_parameter("last", float(t >= tell - LAST and t <= tell))


func gob(from: Vector3, to: Vector3, tell: int, wide: float) -> void:
	warn_circle(to, wide, tell, "splat")
	var ball := Build.add(self, Build.ball(0.36 * wide), Build.paint(Build.MOLTEN, true), from)
	ball.add_child(Particles.make("embers", 0.7))
	_track("glob", ball, func(t: int, _node: Node3D) -> bool:
		var u := float(t) / tell
		ball.position = from.lerp(to, u) + Vector3.UP * 30.0 * u * (1.0 - u)
		if t < tell:
			return false
		main.crash(to, wide, "Molten bronze", 0.3, false)
		scar("scorch", to, Vector3.BACK, wide, Build.MOLTEN)
		return true)


func dry(kinds: Array, near: float, age: int) -> void:
	var marks := _items.filter(func(i: Dictionary) -> bool: return i.kind in kinds and is_instance_valid(i.node))
	for item in _items:
		if not is_instance_valid(item.node):
			continue
		if item.kind == "fire" and item.t >= SMOTHER and marks.any(func(m: Dictionary) -> bool: return _beside(m.node, item.node.position) < item.node.get_meta("half").x):
			item.node.set_meta("dead", true)
		if item.kind != "pool" or item.t < age:
			continue
		var state: Dictionary = item.node.get_meta("state")
		if state.left > DRY and state.left < EVER and marks.any(func(m: Dictionary) -> bool: return _beside(m.node, item.node.position) < near):
			state.left = DRY


func _beside(mark: Node3D, at: Vector3) -> float:
	var half: Vector2 = mark.get_meta("half")
	var gap := (mark.transform.affine_inverse() * at).abs()
	return Vector2(maxf(gap.x - half.x, 0.0), maxf(gap.z - half.y, 0.0)).length()
