extends "res://effects.gd"

const BOULDER_RADIUS := 2.6
const CAR_RADIUS := 4.4
const MAX_BOULDERS := 3
const FLIGHT := 26
const RING_SPEED := 18.0 / 60.0
const RING_END := 27.0
const SLABS := 56
const BULLET_SPEED := 1.1
const FLAME = preload("res://shaders/flame.gdshader")
const ARROW_FRAMES := 78

var _tongue := _make_tongue()
var _fire_paint := Build.paint(Color(2.3, 0.72, 0.05), true, Color(1.5, 0.25, 0.02), 0.07)
var _core_paint := Build.paint(Color(2.8, 1.9, 0.5), true, Color(2.3, 0.72, 0.05), 0.1)


func clear_all() -> void:
	clear(["warning", "stray", "fire", "pool", "glob", "step", "blast", "rock", "boulder", "returned", "beam", "trench", "topple", "falling", "ring", "bullet", "sight"])


func warn_circle(pos: Vector3, radius: float, tell: int, kind := "warning") -> void:
	_track(kind, _zone(pos, Vector2(radius, radius), false), func(t: int, node: Node3D) -> bool:
		_heat(node, t, tell)
		return t >= tell)


func warn_lane(center: Vector3, half: float, way: float, tell: int, long := 18.2) -> void:
	var node := _zone(center, Vector2(long, half), true)
	node.get_meta("paint").set_shader_parameter("way", way)
	_track("warning", node, func(t: int, lane: Node3D) -> bool:
		_heat(lane, t, tell)
		return t >= tell + 26)


func boulder(pos: Vector3, tell: int, hand: RefCounted, car: Node3D = null) -> void:
	var state := {aimed = true, rest = false, car = car != null}
	var radius := CAR_RADIUS if car else BOULDER_RADIUS
	var paint := Build.stone(Color("a89f94"))
	paint.next_pass = Build.paint(Color.WHITE, false, Build.INK, 0.03).next_pass
	var stone := Build.add(self, _rocks[0], paint, hand.pos)
	stone.scale = Vector3(4.0, 3.6, 4.0)
	if car:
		stone.scale = Vector3.ONE
		stone.mesh = null
		car.reparent(stone, false)
		car.position = Vector3.ZERO
	stone.set_meta("state", state)
	var trail := Particles.make("meteor", 1.0)
	trail.emitting = false
	stone.add_child(trail)
	_track("rock", _zone(pos, Vector2(radius, radius), false), func(t: int, spot: Node3D) -> bool:
		_heat(spot, t, tell)
		return t >= tell or not state.aimed)
	var from := [Vector3.ZERO]
	_track("boulder", stone, func(t: int, _stone: Node3D) -> bool:
		if state.rest:
			return false
		if t < tell - FLIGHT:
			if hand.out() or main.titan.kneel > 0 or main.titan.reeling():
				shatter(stone)
				return false
			stone.position = hand.pos + Vector3(0, 2.6, 0.4)
			from[0] = stone.position
			return false
		if t == tell - FLIGHT:
			trail.emitting = true
			main.sfx.play("swing_heavy")
			main.sfx.play("whistle")
		if t == tell - main.titan.GLINT_FRAMES:
			main.glint(stone.position)
		var u := float(t - tell + FLIGHT) / FLIGHT
		stone.position = from[0].lerp(pos + Vector3(0, 1.0, 0), u) + Vector3(0, 12.0 * u * (1.0 - u), 0)
		stone.rotation += Vector3(0.17, 0.05, 0)
		if t < tell:
			return false
		trail.emitting = false
		if car:
			_release(stone)
			main.wreck(pos, stone, radius, "Hurled car")
			return false
		main.crash(pos, radius, "Hurled boulder", 0.6)
		state.rest = true
		paint.next_pass.albedo_color = Build.ACT
		paint.set_shader_parameter("tint", Color("8fd8ea"))
		var resting := boulders()
		if resting.size() > MAX_BOULDERS:
			shatter(resting[0])
		return false)


func stones() -> Array:
	return _items.filter(func(i: Dictionary) -> bool: return i.kind == "boulder").map(func(i: Dictionary) -> Node3D: return i.node)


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
			main.wreck(Build.flat(stone.position), stone, CAR_RADIUS, "")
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


func warn_rake(from: Vector3, to: Vector3, half: float, tell: int, kind := "warning", stay := 0) -> void:
	var gap := to - from
	var node := _zone((from + to) * 0.5, Vector2(gap.length() * 0.5, half), true)
	node.rotation.y = atan2(-gap.z, gap.x)
	node.set_meta("rake", gap.normalized())
	_track(kind, node, func(t: int, lane: Node3D) -> bool:
		_heat(lane, t, tell)
		return t >= tell + stay)


func beam(from: Vector3, to: Vector3, time: int) -> void:
	var node := Node3D.new()
	var core := Build.add(node, _pipe(0.42), Build.paint(Color(3.4, 3.0, 2.0), true))
	var skin := Build.paint(Color(3.0, 1.2, 0.15, 0.55), true)
	skin.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var sheath := Build.add(node, _pipe(1.15), skin)
	var glow := OmniLight3D.new()
	glow.light_color = Build.DANGER
	glow.light_energy = 14.0
	glow.omni_range = 16.0
	node.add_child(glow)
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
		main.scorch(spot)
		if main.beam_blocked(spot):
			state.end = float(t)
		if spot.distance_to(from) - state.last > 2.6 or t == 1:
			state.last = spot.distance_to(from)
			trench(spot, 22)
		return false)


func flames(from: Vector3, to: Vector3, half: float, time: int, mouth: Callable) -> void:
	var node := Node3D.new()
	var skins: Array[MeshInstance3D] = []
	for layer: Array in [[0.2, 0.5, 1.0], [0.55, 1.45, 0.0]]:
		var paint := ShaderMaterial.new()
		paint.shader = FLAME
		paint.set_shader_parameter("core", layer[2])
		var cone := _pipe(layer[0])
		cone.bottom_radius = layer[1]
		cone.radial_segments = 20
		cone.cap_top = false
		cone.cap_bottom = false
		cone.rings = 14
		skins.append(Build.add(node, cone, paint))
	var tongue := Particles.make("meteor", 1.5)
	node.add_child(tongue)
	var glow := OmniLight3D.new()
	glow.light_color = Build.DANGER
	glow.light_energy = 14.0
	glow.omni_range = 16.0
	node.add_child(glow)
	main.sfx.play("beam")
	main.ignite(mouth.call())
	var state := {last = -9.0}
	_track("beam", node, func(t: int, _node: Node3D) -> bool:
		var spot := from.lerp(to, minf(float(t) / time, 1.0))
		var start: Vector3 = mouth.call()
		var gap := spot - start
		var fade := clampf((time + 8.0 - t) / 8.0, 0.0, 1.0)
		for skin in skins:
			var thick := (0.4 + 0.6 * fade) * randf_range(0.9, 1.1)
			skin.material_override.set_shader_parameter("power", fade)
			skin.material_override.set_shader_parameter("long", gap.length())
			skin.transform = Transform3D(_along(gap).scaled_local(Vector3(thick, gap.length(), thick)), start + gap * 0.5)
		glow.position = spot + Vector3.UP * 1.5
		tongue.position = spot + Vector3.UP * 0.6
		if t > time:
			return fade <= 0.0
		main.scorch(spot, "Flame breath", half)
		main.burn(spot, 1.7)
		if spot.distance_to(from) - state.last > 2.3:
			state.last = spot.distance_to(from)
			fire(spot, half, 150)
		return false)


func fire(pos: Vector3, radius: float, life: int) -> void:
	var mud := _pools(pos)
	if not mud.is_empty():
		mud[0].node.set_meta("dry", true)
		spray("steam", pos, 1.6)
		main.sfx.play("steam")
		return
	var node := _zone(pos, Vector2(radius, radius), false)
	node.get_meta("paint").set_shader_parameter("cooled", 0.05)
	var blaze := Particles.make("embers", 0.5)
	node.add_child(blaze)
	var tongues: Array[MeshInstance3D] = []
	for i in 9:
		var a := i * 2.4
		var tongue := Build.add(node, _tongue, _fire_paint if i % 3 else _core_paint, Vector3(cos(a), 0, sin(a)) * radius * 0.28 * sqrt(i), Vector3(0, a, 0))
		tongue.set_meta("tall", radius * randf_range(0.75, 1.25) * (1.25 - 0.09 * i))
		tongues.append(tongue)
	var glow := OmniLight3D.new()
	glow.light_color = Build.DANGER
	glow.omni_range = 7.0
	glow.position = Vector3.UP
	node.add_child(glow)
	_track("fire", node, func(t: int, _node: Node3D) -> bool:
		var left := clampf((life - t) / 30.0, 0.0, 1.0)
		glow.light_energy = 2.6 * left * randf_range(0.8, 1.2)
		blaze.emitting = left > 0.6
		node.get_meta("paint").set_shader_parameter("cooled", lerpf(0.9, 0.05, left))
		var grown := minf(t / 8.0, 1.0) * left
		for i in tongues.size():
			var lick := grown * (1.0 + 0.32 * sin(t * 0.55 + i * 2.1) + 0.2 * sin(t * 0.93 + i))
			tongues[i].scale = Vector3(0.62, 1.0, 0.62) * maxf(tongues[i].get_meta("tall") * lick, 0.01)
			tongues[i].rotation.x = 0.16 * sin(t * 0.3 + i)
		if t % 6 == 0 and left > 0.5:
			main.burn(pos, radius)
		if t > 14 and left > 0.5:
			main.hit_point(pos, radius * 0.8, "Burning ground")
		return t >= life)


func glob(from: Vector3, to: Vector3, tell: int) -> void:
	var sac := ShaderMaterial.new()
	sac.shader = preload("res://shaders/glob.gdshader")
	var bead := SphereMesh.new()
	bead.radius = 1.0
	bead.height = 2.0
	var ball := Build.add(self, bead, sac, from)
	ball.add_child(Particles.make("drops", 1.5))
	warn_circle(to, 3.0, tell)
	_track("glob", ball, func(t: int, drop: Node3D) -> bool:
		var u := float(t) / tell
		var before := drop.position
		drop.position = from.lerp(to, u) + Vector3.UP * 13.0 * u * (1.0 - u)
		drop.basis = _along(before - drop.position).scaled_local(Vector3(0.85, 1.5, 0.85))
		if t < tell:
			return false
		main.splat(to)
		return true)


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
		spray("water", pos + Vector3(cos(i * 1.05), 0.1, sin(i * 1.05)) * tall * 0.7, 1.3, Color.WHITE, Vector3(cos(i * 1.05) * 0.5, 1.6, sin(i * 1.05) * 0.5))
	_track("bit", sheet, func(t: int, _node: Node3D) -> bool:
		var u := t / 34.0
		var high := tall * sin(PI * minf(0.12 + u * 0.88, 1.0))
		sheet.scale = Vector3(tall * (0.75 + 0.5 * u), maxf(high, 0.05), tall * (0.6 + 0.4 * u))
		sheet.position.y = high * 0.5
		paint.set_shader_parameter("age", u)
		return u >= 1.0)


func pool(pos: Vector3, wide: float, life: int) -> void:
	var node := Node3D.new()
	node.position = Build.flat(pos) + Vector3(0, 0.05 + randf() * 0.02, 0)
	node.set_meta("wide", wide)
	node.set_meta("dry", false)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/slime.gdshader")
	paint.set_shader_parameter("seed", randf() * 40.0)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(wide, wide) * 2.2
	Build.add(node, sheet, paint)
	var state := {left = life}
	_track("pool", node, func(t: int, _node: Node3D) -> bool:
		state.left = mini(state.left - 1, 24 if node.get_meta("dry") else life)
		paint.set_shader_parameter("spread", minf(smoothstep(0.0, 16.0, t), clampf(state.left / 24.0, 0.0, 1.0)))
		return state.left <= 0)


func in_pool(at: Vector3) -> bool:
	return not _pools(at).is_empty()


func _pools(at: Vector3) -> Array:
	return _items.filter(func(i: Dictionary) -> bool: return i.kind == "pool" and is_instance_valid(i.node) and Build.flat(i.node.position - at).length() < i.node.get_meta("wide"))


func trench(pos: Vector3, wait: int) -> void:
	crater(pos, 1.9, Build.MOLTEN)
	var node := Node3D.new()
	node.position = pos
	_track("trench", node, func(t: int, _node: Node3D) -> bool:
		if t < wait:
			return false
		main.erupt(pos)
		return true)


func _make_tongue() -> CylinderMesh:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.42
	cone.height = 2.0
	cone.radial_segments = 6
	cone.rings = 1
	return cone


func _pipe(radius: float) -> CylinderMesh:
	var pipe := CylinderMesh.new()
	pipe.top_radius = radius
	pipe.bottom_radius = radius * 0.7
	pipe.height = 1.0
	pipe.radial_segments = 10
	return pipe


func _along(gap: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.DOWN, gap.normalized()))


func ring(center: Vector3, wait := 0) -> void:
	var node := Node3D.new()
	node.position = center
	var glow := Build.add(node, Build.hoop(0.95, 1.0), Build.paint(Build.DANGER * 1.5, true), Vector3(0, 0.3, 0))
	var crowd := MultiMesh.new()
	crowd.transform_format = MultiMesh.TRANSFORM_3D
	crowd.mesh = _rocks[1]
	crowd.instance_count = SLABS
	var slabs := MultiMeshInstance3D.new()
	slabs.multimesh = crowd
	slabs.material_override = _rock_paint
	slabs.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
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
			var size := 0.8 + 0.5 * sin(i * 7.3)
			var tilt := Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.7 + 0.3 * sin(i * 3.1))
			crowd.set_instance_transform(i, Transform3D(tilt.scaled(Vector3.ONE * size), Vector3(cos(a), 0, sin(a)) * (radius - 0.7 + 0.3 * sin(i * 5.7)) + Vector3(0, 0.25 * size, 0)))
		main.hit_ring(center, radius, 0.65, "Shock ring")
		return radius >= RING_END)


func bullet(from: Vector3, to: Vector3) -> void:
	var way := (to - from).normalized()
	var node := Build.add(self, Build.box(Vector3(0.16, 0.16, 2.4)), Build.paint(Color(2.4, 0.5, 0.7), true, Build.CRIMSON, 0.08), from)
	if absf(way.y) < 0.99:
		node.look_at_from_position(from, from + way)
	_track("bullet", node, func(t: int, shot: Node3D) -> bool:
		var start := shot.position
		shot.position += way * BULLET_SPEED
		return main.bullet_hit(start, shot.position) or t > 60 or shot.position.y < 0.0)


func sight() -> void:
	var paint := Build.paint(Color(2.4, 0.25, 0.45, 0.5), true)
	_track("sight", Build.add(self, Build.box(Vector3(0.035, 0.035, 1.0)), paint), func(t: int, line: Node3D) -> bool:
		var from: Vector3 = main.player.position + Vector3.UP * 1.7 + main.player.facing * 1.4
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
	var glow := OmniLight3D.new()
	glow.light_color = Build.ICHOR
	glow.light_energy = 5.0
	glow.omni_range = 9.0
	node.add_child(glow)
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


func bury(from: Vector3, to: Vector3, time: int) -> void:
	var stone := Build.add(self, _rocks[0], Build.stone(Color("8d9189")), from)
	stone.scale = Vector3(8.6, 7.8, 7.8)
	stone.material_override.set_shader_parameter("pits", 0.12)
	for i in 7:
		var lump := Build.add(stone, _rocks[i % 3], stone.material_override, Vector3(cos(i * 0.9), 0.55 * sin(i * 2.1), sin(i * 0.9)) * 0.33, Vector3(i, i * 2.0, i * 3.0))
		lump.scale = Vector3(0.62, 0.55, 0.6)
	for i in 3:
		Build.add(stone, Build.box(Vector3(0.42, 0.2, 0.05)), Build.paint(Color("6d726c")), Vector3(-0.2 + 0.2 * i, 0.32, 0.36), Vector3(0.3 * i, 0.4, 0.2))
	_track("rock", stone, func(t: int, rock: Node3D) -> bool:
		var u := minf(float(t) / time, 1.0)
		if t <= time:
			rock.position = from.lerp(to + Vector3.UP * 3.0, u) + Vector3.UP * 11.0 * u * (1.0 - u)
			rock.rotation = Vector3(2.2, 0.8, 1.4) * u
		if t == time:
			main.landing(to, 4.5, "")
			rocks(to, 14, 0.4, 1.4)
		return false)


func _heat(node: Node3D, t: int, tell: int) -> void:
	node.get_meta("paint").set_shader_parameter("fill", clampf(float(t) / tell, 0.0, 1.0))
