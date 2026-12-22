extends "res://effects.gd"

const BOULDER_RADIUS := 2.6
const MAX_BOULDERS := 3
const FLIGHT := 26
const ORB_SPEED := 13.0 / 60.0
const ORB_HIT := 1.0
const RING_SPEED := 18.0 / 60.0
const RING_END := 27.0
const SLABS := 56
const BULLET_SPEED := 1.1
const ARROW_FRAMES := 78


func clear_all() -> void:
	clear(["warning", "step", "blast", "rock", "boulder", "returned", "orb", "ring", "bullet", "sight"])


func warn_circle(pos: Vector3, radius: float, tell: int, kind := "warning") -> void:
	_track(kind, _zone(pos, Vector2(radius, radius), false), func(t: int, node: Node3D) -> bool:
		_heat(node, t, tell)
		return t >= tell)


func warn_lane(z: float, half: float, way: float, tell: int) -> void:
	var node := _zone(Vector3(0, 0, z), Vector2(17, half), true)
	node.get_meta("paint").set_shader_parameter("way", way)
	_track("warning", node, func(t: int, lane: Node3D) -> bool:
		_heat(lane, t, tell)
		return t >= tell + 26)


func boulder(pos: Vector3, tell: int, hand: RefCounted) -> void:
	var state := {aimed = true, rest = false}
	var paint := Build.stone(Color("a89f94"))
	paint.next_pass = Build.paint(Color.WHITE, false, Build.INK, 0.03).next_pass
	var stone := Build.add(self, _rocks[0], paint, hand.pos)
	stone.scale = Vector3(4.0, 3.6, 4.0)
	stone.set_meta("state", state)
	var trail := Particles.make("meteor", 1.0)
	trail.emitting = false
	stone.add_child(trail)
	_track("rock", _zone(pos, Vector2(BOULDER_RADIUS, BOULDER_RADIUS), false), func(t: int, spot: Node3D) -> bool:
		_heat(spot, t, tell)
		return t >= tell or not state.aimed)
	var from := [Vector3.ZERO]
	_track("boulder", stone, func(t: int, _stone: Node3D) -> bool:
		if state.rest:
			return false
		if t < tell - FLIGHT:
			if hand.health <= 0.0 or main.titan.kneel > 0:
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
		main.crash(pos, BOULDER_RADIUS, "Hurled boulder", 0.6)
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
		return true)


func orb(from: Vector3, way: Vector3) -> void:
	var node := Build.add(self, Build.ball(0.62), Build.paint(Build.DANGER * 1.5, true, Build.INK, 0.09), from)
	Build.add(node, Build.ball(0.4), Build.paint(Build.CORE * 1.6, true), Vector3(0, 0.22, 0.32))
	node.add_child(Particles.make("flame"))
	_track("orb", node, func(t: int, ball: Node3D) -> bool:
		ball.position += way * ORB_SPEED
		ball.position.y = lerpf(from.y, 1.2, minf(t / 30.0, 1.0))
		ball.scale = Vector3.ONE * (1.0 + 0.12 * sin(t * 0.7))
		if t >= 24 and main.hit_point(ball.position, ORB_HIT, "Furnace shot"):
			return true
		return t > 170 or absf(ball.position.x) > 17.0)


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
		var gap: Vector3 = main.titan.ankle() - from
		line.look_at_from_position(from + gap * 0.5, from + gap)
		line.scale = Vector3(1, 1, gap.length() * minf(t / 20.0, 1.0))
		paint.albedo_color.a = 0.4 + 0.25 * sin(t * 0.12)
		return main.arrow != null)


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
		var goal: Vector3 = main.titan.ankle()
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
