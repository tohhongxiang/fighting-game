extends "res://effects.gd"

const BOULDER_RADIUS := 3.1
const CAR_RADIUS := 5.2
const MAX_BOULDERS := 3
const FLIGHT := 26
const DANGER := 4.0
const LOB := {flight = FLIGHT, arch = 12.0, power = 0.6, glint = 16, size = 1.0, full = 1.0, lock = FLIGHT, hard = false}
const SKID := 14
const SKID_FAR := 2.6
const SMEAR := 0.8
const FULL := Vector3(4.0, 3.6, 4.0)
const CROSSWISE := Transform3D(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, -0.8, 0))
const RING_SPEED := 18.0 / 60.0
const RING_END := 34.0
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
const RAY_HALF := 0.9
const RAY_ROOT := 6.0
const TIDE_SPEED := 0.3
const TIDE_HALF := 1.0
const TIDE_CREST := 2.4
const TIDE_BULGE := 2.3
const POOLS := ["acid", "water", "ice", "gas"]
const ARROW_FRAMES := 78

var _card := QuadMesh.new()


func clear_all() -> void:
	clear(["warning", "stray", "splat", "fire", "pool", "glob", "step", "blast", "rock", "boulder", "returned", "beam", "trench", "topple", "falling", "ring", "rend", "tide", "sweep", "breath", "bullet", "sight"])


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


func boulder(pos: Vector3, tell: int, hand: Object, car: Node3D = null, radius := 0.0, hold := Callable(), follow := Callable(), pace := LOB) -> void:
	var state := {aimed = true, rest = false, car = car != null, to = pos}
	if radius == 0.0:
		radius = CAR_RADIUS if car else BOULDER_RADIUS
	if not hold.is_valid():
		hold = func() -> Vector3: return hand.pos + Vector3(0, 2.6, 0.4)
	var paint := Build.stone(Color("a89f94"))
	paint.next_pass = Build.paint(Color.WHITE, false, Build.INK, 0.03).next_pass
	var stone := Build.add(self, _rocks[0], paint)
	stone.scale = FULL
	if car:
		stone.scale = Vector3.ONE
		stone.mesh = null
		car.reparent(stone, false)
		car.position = Vector3.ZERO
	_carry(stone, hold.call(), car, pace.size)
	stone.set_meta("state", state)
	var trail := Particles.make("meteor", 1.0)
	trail.emitting = false
	stone.add_child(trail)
	_track("rock", _zone(pos, Vector2(radius, radius), false), func(t: int, spot: Node3D) -> bool:
		_heat(spot, t, tell)
		spot.position = Vector3(state.to.x, spot.position.y, state.to.z)
		return t >= tell or not state.aimed)
	var from := [Vector3.ZERO]
	_track("boulder", stone, func(t: int, _stone: Node3D) -> bool:
		if state.rest:
			if pace.hard and t <= tell + SKID:
				var gone := float(t - tell) / SKID
				var way := Build.flat(state.to - from[0]).normalized()
				stone.position = state.to.lerp(main.clamp_to_street(state.to + way * SKID_FAR, 1.9), 1.0 - pow(1.0 - gone, 3.0)) + Vector3.UP * (1.0 + 1.3 * sin(PI * gone) * (1.0 - gone))
				stone.rotate(Vector3.UP.cross(way).normalized(), 0.22 * (1.0 - gone))
			return false
		if t == tell - pace.glint:
			main.glint(stone.position)
		if t < tell - pace.flight:
			if hand.out() or main.titan.kneel > 0 or main.titan.reeling():
				shatter(stone)
				return false
			if follow.is_valid() and t < tell - pace.lock:
				state.to = follow.call()
			_carry(stone, hold.call(), car, pace.size)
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
		var u: float = float(t - tell + pace.flight) / pace.flight
		stone.position = from[0].lerp(state.to + Vector3(0, 1.0, 0), u) + Vector3(0, pace.arch * u * (1.0 - u), 0)
		if car == null:
			stone.scale = stone.scale.move_toward(FULL * pace.full, 0.2)
		stone.rotation += Vector3(0.17, 0.05, 0)
		if pace.hard and t < tell:
			if t == tell - pace.flight:
				state.turn = stone.basis.orthonormalized()
			state.turn = Basis(Vector3.UP.cross(state.to - from[0]).normalized(), 0.5) * state.turn
			var way: Vector3 = (state.to - from[0]).normalized()
			stone.basis = Basis(Vector3.RIGHT + way * way.x * SMEAR, Vector3.UP + way * way.y * SMEAR, Vector3.BACK + way * way.z * SMEAR) * state.turn.scaled_local(Vector3.ONE if car else FULL * lerpf(pace.size, pace.full, u))
			spray("step_dust", Build.flat(stone.position), 2.0)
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
		paint.next_pass.albedo_color = Build.ACT
		paint.set_shader_parameter("tint", Color("8fd8ea"))
		var resting := boulders()
		if resting.size() > MAX_BOULDERS:
			shatter(resting[0])
		return false)


func _carry(stone: Node3D, at: Variant, car: Node3D, size: float) -> void:
	if at is Vector3:
		stone.position = at
		return
	stone.transform = (at as Transform3D).scaled_local(Vector3.ONE if car else FULL * size)
	if car:
		car.transform = CROSSWISE


func stones() -> Array:
	return _items.filter(func(i: Dictionary) -> bool: return i.kind == "boulder").map(func(i: Dictionary) -> Node3D: return i.node)


func incoming() -> Array:
	return stones().filter(func(s: Node3D) -> bool: return s.get_meta("state").get("flying", false) and s.get_meta("state").to.distance_to(main.player.position) < DANGER).map(func(s: Node3D) -> Dictionary: return {part = "incoming", pos = s.get_meta("state").to + Vector3.UP, radius = 2.0})


func boulders() -> Array:
	return stones().filter(func(s: Node3D) -> bool: return s.get_meta("state").rest)


func crush(center: Vector3, radius: float) -> bool:
	var hit := boulders().filter(func(s: Node3D) -> bool: return Build.flat(s.position - center).length() < radius + 1.0)
	for stone: Node3D in hit:
		shatter(stone)
	return not hit.is_empty()


func shatter(stone: Node3D) -> void:
	_release(stone)
	rocks(stone.position, 8, 0.3, 1.1)
	spray("dust_ring", stone.position, 1.0)
	main.sfx.play("rock")
	stone.queue_free()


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
	node.position = Vector3((from.x + to.x) * 0.5, node.position.y, (from.z + to.z) * 0.5)
	node.rotation.y = atan2(-gap.z, gap.x)
	node.get_child(0).mesh.size = size * 2.0
	node.get_meta("paint").set_shader_parameter("half_size", size)
	node.set_meta("half", size)
	node.set_meta("rake", gap.normalized())


func beam(from: Vector3, to: Vector3, time: int) -> void:
	var node := Node3D.new()
	var core := Build.add(node, _pipe(0.42), Build.paint(Color(3.4, 3.0, 2.0), true))
	var skin := Build.paint(Color(3.0, 1.2, 0.15, 0.55), true)
	skin.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var sheath := Build.add(node, _pipe(1.15), skin)
	var glow := _lamp(node, Build.DANGER, 14.0, 16.0)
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
	var glow := _lamp(node, Build.hue(element), 12.0, 16.0)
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
		glow.light_energy = 12.0 * fade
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
		if t % 2 == 0:
			crater(spot, half * 0.9)
			spray("plume", spot, 0.7)
			rocks(spot, 2, 0.32, 1.1)
			main.street.crush(spot, half)
			main.jolt(0.22)
		if t % 5 == 1:
			main.sfx.play("rock")
		return t >= time)


func ray(mouth: Callable, reach: Callable, time: int, element: String) -> void:
	var node := Node3D.new()
	var skins: Array[MeshInstance3D] = []
	for layer: Array in [[0.32, Color(3.6, 3.4, 3.0)], [0.8, Color(Build.hue(element) * 2.0, 0.5)]]:
		var paint := Build.paint(layer[1], true)
		if layer[0] > 0.5:
			paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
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
		if t % 2 == 0:
			crater(Build.flat(from.lerp(to, randf_range(0.15, 1.0))), 1.1, Build.hue(element) * 2.0)
		main.jolt(0.14)
		return false)


func tide(from: float, to: float, side: float) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/tide.gdshader")
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(side * 2.0, to - from + 6.0)
	sheet.subdivide_width = 120
	sheet.subdivide_depth = 110
	var middle := Vector3(0, 0, (from + to) * 0.5)
	var node := Node3D.new()
	var water := Build.add(node, sheet, paint, middle)
	water.layers = main.street.WATER_LAYER
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.custom_aabb = AABB(Vector3(-side, -1, -16), Vector3(side * 2.0, 8, 32))
	main.sfx.play("splash")
	var end := int((to - from + TIDE_CREST + TIDE_BULGE) / TIDE_SPEED)
	_track("tide", node, func(t: int, wall: Node3D) -> bool:
		var run := minf(float(t) / end, 1.0)
		var crest := from - TIDE_CREST + t * TIDE_SPEED
		wall.position.z = crest
		water.position.z = middle.z - crest
		paint.set_shader_parameter("clock", t / 60.0)
		paint.set_shader_parameter("front", crest + TIDE_CREST)
		paint.set_shader_parameter("broken", smoothstep(0.35, 0.8, run))
		paint.set_shader_parameter("tall", 3.5 * smoothstep(0.0, 0.16, run) * lerpf(1.0, 0.42, smoothstep(0.45, 1.0, run)) * (1.0 - smoothstep(end, end + 14.0, t)))
		paint.set_shader_parameter("drain", smoothstep(end + 6.0, end + 70.0, t))
		if t > end:
			return t >= end + 72
		if t % 3 == 0:
			for i in 4:
				var x := randf_range(-side, side)
				spray("spume", Vector3(x, 2.6 * lerpf(1.0, 0.45, run), crest + tide_bulge(x) + 0.9), 1.0, Color.WHITE, Vector3(0, 0.8, 1.0))
		if t % 4 == 0:
			main.jolt(0.18)
		if t > 5 and absf(main.player.position.z - crest - tide_bulge(main.player.position.x)) < TIDE_HALF:
			main.hit_point(main.player.position + Vector3.FORWARD, 2.0, "Tidal wave")
		for item in _items:
			if item.kind in ["fire", "pool"] and is_instance_valid(item.node) and absf(item.node.position.z - crest) < 0.5:
				if item.kind == "fire":
					item.node.set_meta("dead", true)
				elif item.node.get_meta("state").kind == "acid":
					item.node.get_meta("state").left = 20
		return false)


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
		spray("steam", pos, 1.6)
		main.sfx.play("steam")
		return
	var node := _zone(pos, Vector2(radius, radius), false)
	node.get_meta("paint").set_shader_parameter("cooled", 0.05)
	var paint := Build.ramp(BLAZE, "fire")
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
	var glow := _lamp(node, Build.DANGER, 0.0, 5.0 + 1.5 * radius)
	glow.position = Vector3.UP
	node.set_meta("dead", false)
	var state := {left = life}
	_track("fire", node, func(t: int, _node: Node3D) -> bool:
		state.left = mini(state.left - 1, 14 if node.get_meta("dead") else life)
		var left := clampf(state.left / 26.0, 0.0, 1.0)
		glow.light_energy = 3.4 * left * randf_range(0.85, 1.15)
		blaze.emitting = left > 0.6
		node.get_meta("paint").set_shader_parameter("cooled", lerpf(0.9, 0.05, left))
		paint.set_shader_parameter("power", minf(t / 7.0, 1.0) * left)
		if t % 6 == 0 and left > 0.5:
			main.burn(pos, radius)
		if t > 14 and left > 0.5:
			main.hit_point(pos, radius * 0.85, "Burning ground", "fire")
		return state.left <= 0)


func _crowd(amount: int, paint: Material, mesh: Mesh = _card) -> MultiMeshInstance3D:
	var crowd := MultiMesh.new()
	crowd.transform_format = MultiMesh.TRANSFORM_3D
	crowd.mesh = mesh
	crowd.instance_count = amount
	for i in amount:
		crowd.set_instance_transform(i, Transform3D.IDENTITY)
	var node := MultiMeshInstance3D.new()
	node.multimesh = crowd
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return node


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


func bolt(from: Vector3, to: Vector3) -> void:
	var node := Node3D.new()
	var paints := [Build.paint(Color(3.2, 3.4, 4.0), true), Build.paint(Color(0.5, 0.9, 3.4, 0.7), true)]
	paints[1].blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var links: Array[MeshInstance3D] = []
	for i in 22:
		links.append(Build.add(node, Build.box(Vector3.ONE), paints[i % 2]))
	var glow := _lamp(node, Build.hue("lightning"), 0.0, 18.0)
	glow.position = to + Vector3.UP * 2.0
	_track("bit", node, func(t: int, _node: Node3D) -> bool:
		var left := 1.0 - t / 13.0
		glow.light_energy = 16.0 * left
		if t % 3 == 1:
			var last := from
			for i in 11:
				var next := from.lerp(to, (i + 1) / 11.0) + Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * (1.1 if i < 10 else 0.0)
				for k in 2:
					var thick := [0.16, 0.5][k] * left as float
					links[i * 2 + k].transform = Transform3D(_along(next - last).scaled_local(Vector3(thick, last.distance_to(next) * 1.06, thick)), (last + next) * 0.5)
				last = next
		return t >= 12)


func geyser(pos: Vector3, tall: float) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/geyser.gdshader")
	paint.set_shader_parameter("seed", randf() * 30.0)
	var wall := CylinderMesh.new()
	wall.top_radius = 1.25
	wall.bottom_radius = 0.8
	wall.height = 1.0
	wall.radial_segments = 40
	wall.rings = 8
	wall.cap_top = false
	wall.cap_bottom = false
	var sheet := Build.add(self, wall, paint, pos)
	for i in 6:
		spray("spatter", pos + Vector3(cos(i * 1.05), 0.1, sin(i * 1.05)) * tall * 0.7, 1.3, Color.WHITE, Vector3(cos(i * 1.05) * 0.5, 1.6, sin(i * 1.05) * 0.5))
	_track("bit", sheet, func(t: int, _node: Node3D) -> bool:
		var u := t / 34.0
		var high := tall * sin(PI * minf(0.12 + u * 0.88, 1.0))
		sheet.scale = Vector3(tall * (0.75 + 0.5 * u), maxf(high, 0.05), tall * (0.6 + 0.4 * u))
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
	Build.add(node, sheet, paint)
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
				spray("steam", node.position, 1.8)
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
	var stone := Build.add(self, _rocks[1], Build.stone(Color("a9a69e")), from)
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
	var stone := Build.add(self, _rocks[0], Build.stone(Color("a9a69e")), spot + Vector3.UP * 50.0)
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
	crater(pos, 1.9, Build.MOLTEN)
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
	var glow := Build.add(node, Build.hoop(0.95, 1.0), Build.paint(Build.hue(element) * 1.5, true), Vector3(0, 0.3, 0))
	var slabs := _crowd(SLABS, _rock_paint if element == "" else Build.paint(Color("c4e8ff") * 1.15, false, Color("3a6fb8"), 0.05), _rocks[1])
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
		glow.scale = Vector3(radius, 5.0, radius)
		for i in SLABS:
			var a := TAU * i / SLABS
			var size := (0.8 + 0.5 * sin(i * 7.3)) * (1.0 if element == "" else 1.5)
			var tilt := Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.7 + 0.3 * sin(i * 3.1))
			slabs.multimesh.set_instance_transform(i, Transform3D(tilt.scaled(Vector3.ONE * size), Vector3(cos(a), 0, sin(a)) * (radius - 0.7 + 0.3 * sin(i * 5.7)) + Vector3(0, 0.25 * size, 0)))
		main.hit_ring(center, radius, 0.65, "Shock ring" if element == "" else "Frost wave", element)
		if element != "":
			main.touch(element, center + Build.flat(main.player.position - center).normalized() * radius, 2.0)
		return radius >= RING_END)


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
			crater(ground, 0.7)
			spray("plume", ground, 0.4)
			rocks(ground, 3, 0.16, 0.5)
			main.sfx.play("rock")
		return t > BULLET_FRAMES or shot.position.y < 0.0)


func _tracer(from: Vector3, to: Vector3) -> void:
	var paint := Build.paint(Color(2.6, 1.0, 0.7, 0.8), true)
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var line := Build.add(self, _pipe(0.13), paint)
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
	node.get_meta("paint").set_shader_parameter("fill", clampf(float(t) / tell, 0.0, 1.0))
