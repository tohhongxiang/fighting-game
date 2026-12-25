extends "res://arena.gd"

const Gaze = preload("res://gaze.gd")
const Towers = preload("res://towers.gd")
const Glasswork = preload("res://glasswork.gd")
const PANELS := [[Vector3(-14.5, 0, 4.0), 0.35], [Vector3(14.5, 0, 4.0), -0.35], [Vector3(-5.0, 0, 16.0), 0.15], [Vector3(-23.5, 0, 14.0), 0.7], [Vector3(23.5, 0, 14.0), -0.7]]
const STATUES := [[Vector3(-9.0, 0, 9.5), "car_taxi", 0.7], [Vector3(9.0, 0, 13.0), "car_sedan", -0.5], [Vector3(-22.5, 0, -3.5), "car_hatchback", 1.2], [Vector3(23.0, 0, -2.0), "car_stationwagon", 2.0]]
const GONDOLAS := [Vector3(-27.5, 14.5, -2.0), Vector3(27.5, 14.5, -2.0)]
const HALF := 3.0
const POST := 0.75
const TALL := 5.0
const GONDOLA_REACH := 40.0
const GONDOLA_FALL := 38
const TRICKLE := 420
const MOST_STONES := 7
const WEAR := 46.0
const FLUNG := 34
const FLUNG_RADIUS := 3.0
const STONE := Color("a7abad")
const CREAK := 34
const TIPS := 14
const FLIES := 38
const SLAMS := 6
const LEANT := 0.55
const MIDDLE := 2.6
const CORNER := 3.8
const TILE_RADIUS := 3.0
const WINDOWS := [9.0, 13.4, 3.4]
const GAZES := ["_stare", "_fan", "_glare"]

var panels: Array[Dictionary] = []

var _clock := 0
var _glasswork := Glasswork.new()


func _ready() -> void:
	_glasswork.main = main
	add_child(_glasswork)
	for i in PANELS.size():
		_raise(i)
	for spot: Array in STATUES:
		statue(spot[0], main.street._piece(spot[1], Vector3.ZERO, 5.0), spot[2])
	for at: Vector3 in GONDOLAS:
		var node: Node3D = main.street.bit("Gondola")
		var ink := _edge(node, 0.05)
		var ropes: Node3D = main.street.bit("Cable")
		ropes.scale.y = 40.0
		ropes.position.y = 2.6
		node.add_child(ropes)
		for side: float in [-1.0, 1.0]:
			_stencil(node, "07" if at.x < 0.0 else "12", Vector3(-0.55, 0.91, 1.15 * side), 0.005)
			_stencil(node, "MAX 240 KG", Vector3(0.42, 0.91, 1.15 * side), 0.0016)
		node.position = at
		node.rotation.y = PI / 2.0
		add_child(node)
		towers.append({pos = at + Vector3.UP * 1.2, node = node, size = 2.9, ink = ink})


func _stencil(node: Node3D, words: String, at: Vector3, size: float) -> void:
	var text := Label3D.new()
	text.text = words
	text.font = preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
	text.font_size = 96
	text.pixel_size = size
	text.outline_size = 0
	text.modulate = Color("1d2430")
	text.shaded = true
	text.double_sided = false
	text.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	text.position = at
	text.rotation.y = 0.0 if at.z > 0.0 else PI
	node.add_child(text)


func _edge(node: Node3D, wide: float) -> ShaderMaterial:
	var paint: ShaderMaterial = main.street.outlined(wide)
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = paint
	return paint.next_pass


func _ink() -> void:
	var gazing: bool = main.titan._doing(GAZES) and main.titan._heat > 0.0
	var shield: Dictionary = _between(Build.flat(main.titan.eyes()), main.player.position) if gazing else {}
	for panel in panels:
		panel.ink.set_shader_parameter("power", 1.0 if panel == shield.get("panel") else DIM)
	for tower in towers:
		tower.ink.set_shader_parameter("power", 1.0 if tower.pos.distance_to(main.player._gaze) < tower.size else DIM)


func _raise(i: int) -> Dictionary:
	var node: Node3D = main.street.bit("Panel")
	var ink := _edge(node, 0.05)
	node.position = PANELS[i][0]
	node.rotation.y = PANELS[i][1]
	add_child(node)
	var panel := {kind = "panel", home = i, pos = PANELS[i][0], turn = PANELS[i][1], node = node, ink = ink, wear = 0.0, shine = 0.0, charge = 0, drop = 0, rock = 99.0}
	Glasswork.glaze(panel, i)
	panels.append(panel)
	return panel


func _ends(panel: Dictionary) -> Array[Vector3]:
	var along := Vector3(cos(panel.turn), 0, -sin(panel.turn)) * HALF
	return [panel.pos - along, panel.pos + along]


func blocks() -> Array:
	var list := []
	for panel in panels:
		if panel.drop > 0:
			continue
		var ends := _ends(panel)
		for i in 5:
			list.append([ends[0].lerp(ends[1], i / 4.0), POST])
	return list


func statue(at: Vector3, node: Node3D, turn := 0.0) -> void:
	Towers.stony(node, STONE)
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mesh.material_override.next_pass = Build.cue(Color("00a3bd"), 0.02)
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.y = turn
	holder.add_child(node)
	holder.set_meta("state", {aimed = false, rest = true, car = false, to = at})
	main.hazards._track("boulder", holder, func(_t: int, _node: Node3D) -> bool: return false)


func bloom(at: Vector3) -> void:
	if main.hazards.boulders().size() >= MOST_STONES or not near_things(at, 3.6).is_empty():
		return
	var node := Node3D.new()
	for i in 6:
		var a := i * 1.05
		var rock := Build.add(node, main.hazards._rocks[i % 3], null, Vector3(cos(a), 0.45, sin(a)) * (0.0 if i == 0 else 1.0), Vector3(0.5 * cos(a), a, -0.5 * sin(a)))
		rock.scale = Vector3(1.1, 2.6 if i == 0 else 1.7, 1.1)
	statue(at, node, at.x)
	main.hazards.spray("dust_ring", at, 1.1)
	main.sfx.play("rock")


func nudge(at: Vector3, radius: float) -> void:
	for panel in panels:
		var ends := _ends(panel)
		var near := Geometry3D.get_closest_point_to_segment(Build.flat(at), ends[0], ends[1])
		var gap := near - Build.flat(at)
		if panel.drop == 0 and gap.length() < radius + 0.5:
			var from: Vector3 = panel.pos
			panel.pos = main.clamp_to_street(from + gap.normalized() * minf(radius + 0.5 - gap.length(), NUDGE), HALF)
			if panel.pos.distance_to(from) < 0.02 and gap.length() < radius * 0.5:
				shatter(panel)
				return
	for stone: Node3D in main.hazards.boulders():
		var gap := Build.flat(stone.position - at)
		if gap.length() < radius + 1.4:
			stone.position = main.clamp_to_street(stone.position + gap.normalized() * minf(radius + 1.4 - gap.length(), NUDGE), 1.0)


func near_things(at: Vector3, reach: float) -> Array:
	var all: Array = panels.map(func(p: Dictionary) -> Vector3: return p.pos) + main.hazards.boulders().map(func(s: Node3D) -> Vector3: return Build.flat(s.position)) + [main.player.position]
	return all.filter(func(spot: Vector3) -> bool: return spot.distance_to(at) < reach)


func fling(stone: Node3D, to: Vector3) -> void:
	main.hazards._release(stone)
	var from := stone.position
	main.hazards.warn_circle(to, FLUNG_RADIUS, FLUNG, "splat")
	main.sfx.play("whistle")
	main.hazards._track("flung", stone, func(t: int, node: Node3D) -> bool:
		var u := float(t) / FLUNG
		node.position = from.lerp(to, u) + Vector3.UP * 13.0 * u * (1.0 - u)
		node.rotation += Vector3(0.21, 0.06, 0.1)
		if t < FLUNG:
			return false
		main.crash(to, FLUNG_RADIUS, "Hurled statue", 0.6, false)
		main.hazards.rocks(to, 9, 0.3, 1.1)
		return true)


func _between(from: Vector3, to: Vector3) -> Dictionary:
	var best := {}
	var least := INF
	for panel in panels:
		if panel.drop > 0:
			continue
		var ends := _ends(panel)
		var hit: Variant = Geometry2D.segment_intersects_segment(Vector2(from.x, from.z), Vector2(to.x, to.z), Vector2(ends[0].x, ends[0].z), Vector2(ends[1].x, ends[1].z))
		if hit == null:
			continue
		var at := Vector3(hit.x, 0, hit.y)
		if at.distance_to(from) < least:
			least = at.distance_to(from)
			best = {panel = panel, at = at}
	return best


func glass_between(from: Vector3, to: Vector3) -> Dictionary:
	var best := _between(from, to)
	if best:
		Glasswork.strike(best.panel, from, best.at)
	return best


func burden(panel: Dictionary, amount: float) -> void:
	panel.wear += amount
	panel.shine = 1.0
	if panel.wear >= WEAR:
		shatter(panel)


func shatter(panel: Dictionary) -> void:
	if not panel in panels:
		return
	panels.erase(panel)
	var ends := _ends(panel)
	_glasswork.litter(panel.pos, panel.pos - ends[0])
	for i in 26:
		var bit: Node3D = main.street.bit(["Shard", "Shard1", "Shard2"][i % 3])
		main.hazards.add_child(bit)
		bit.position = ends[0].lerp(ends[1], randf()) + Vector3.UP * randf_range(0.8, 4.8)
		bit.rotation = Vector3(randf(), randf(), randf()) * TAU
		bit.scale = Vector3.ONE * randf_range(0.25, 0.85)
		main.hazards.toss(bit, Vector3(randf_range(-0.2, 0.2), randf_range(0.05, 0.4), randf_range(-0.2, 0.2)), Vector3(0.2, 0.1, 0.24) * randf_range(-1, 1), 60)
	main.hazards.spray("sparks", panel.pos + Vector3.UP * 2.5, 2.0, Color("dff4ff"))
	main.hazards.wave(panel.pos + Vector3.UP * 2.0, 6.0, Color("dff4ff"))
	main.sfx.play("frost")
	main.sfx.play("shatter")
	panel.node.queue_free()


func smash(from: Vector3, to: Vector3, radius: float) -> void:
	for panel in panels.duplicate():
		var ends := _ends(panel)
		var near := Geometry3D.get_closest_points_between_segments(from, to, ends[0], ends[1])
		if panel.drop == 0 and near[0].distance_to(near[1]) < radius + 0.4:
			shatter(panel)


func clear_glass() -> void:
	for panel in panels.duplicate():
		shatter(panel)


func strike(reaches: Callable, way: Vector3, force: float) -> Vector3:
	var contact := Vector3.ZERO
	for item: Dictionary in main.hazards._items.duplicate():
		if item.kind == "venom" and is_instance_valid(item.node) and reaches.call(item.node.position, 1.2):
			contact = item.node.position
			pop(item)
	if force < 1.0:
		return contact
	for panel in panels:
		if panel.drop > 0 or not _ends(panel).any(func(at: Vector3) -> bool: return reaches.call(at.lerp(panel.pos, 0.35), 1.0)):
			continue
		contact = panel.pos + Vector3.UP * 1.6
		panel.pos = main.clamp_to_street(panel.pos + way * 3.0 * force, HALF)
		panel.turn = atan2(way.x, way.z)
		main.hazards.spray("drag_sparks", panel.pos, 1.0)
	return contact


func pop(item: Dictionary) -> void:
	main.hazards.spray("water", item.node.position, 0.4, Build.hue("acid"))
	main.hazards.flash(item.node.position, 3.0, Build.hue("acid"))
	main.hazards.drop([item.node])


func shot(from: Vector3, to: Vector3) -> bool:
	for item: Dictionary in main.hazards._items.duplicate():
		if item.kind == "venom" and is_instance_valid(item.node) and main.near_line(item.node.position, from, to, 1.3):
			pop(item)
			return true
	for panel in panels:
		var ends := _ends(panel)
		var hit: Variant = Geometry2D.segment_intersects_segment(Vector2(from.x, from.z), Vector2(to.x, to.z), Vector2(ends[0].x, ends[0].z), Vector2(ends[1].x, ends[1].z))
		if panel.drop == 0 and hit != null and lerpf(from.y, to.y, clampf((Vector2(hit) - Vector2(from.x, from.z)).length() / maxf(Vector2(to.x - from.x, to.z - from.z).length(), 0.01), 0.0, 1.0)) < TALL:
			panel.shine = 0.5
			return false
	return super(from, to)


func mirror_beam(from: Callable, to: Callable, time: int) -> void:
	var beam := Gaze.new(true)
	main.hazards._track("glare", beam, func(t: int, _node: Node3D) -> bool:
		beam.aim(from.call(), to.call(), 0.9, clampf((time - t) / 6.0, 0.0, 1.0) * minf(t / 5.0, 1.0))
		if t % 4 == 0:
			main.hazards.spray("sparks", to.call(), 1.0, Build.hue("stone"))
			main.jolt(0.2)
		return t >= time)


func restock(count: int, loud := true) -> void:
	var wait := 0
	for i in PANELS.size():
		var at: Vector3 = PANELS[i][0]
		if count <= 0 or panels.any(func(p: Dictionary) -> bool: return p.home == i or p.pos.distance_to(at) < 5.0) or main.player.position.distance_to(at) < 4.5:
			continue
		count -= 1
		var panel := _raise(i)
		panel.drop = 1 + SLAMS + FLIES + TIPS + (0 if loud else CREAK) + wait
		wait += 9
		panel.wall = _window(at)
		panel.node.transform = panel.wall
		_gap(panel.wall)


func tick() -> void:
	_clock += 1
	if _clock % TRICKLE == 0 and main.titan.health > 0.0:
		restock(1, false)
	for panel in panels:
		if panel.drop > 0:
			_fall(panel)
			continue
		panel.shine = move_toward(panel.shine, 0.0, 0.06)
		panel.charge = maxi(panel.charge - 1, 0)
		panel.node.position = panel.node.position.lerp(panel.pos, 0.2)
		panel.rock += 1.0
		panel.node.rotation = Vector3(0.16 * exp(-panel.rock / 11.0) * sin(panel.rock * 0.5), lerp_angle(panel.node.rotation.y, panel.turn, 0.2), 0)
		Glasswork.tune(panel, panel.wear / WEAR)
	main.street.glint(panels)
	_ink()


func _window(home: Vector3) -> Transform3D:
	var near := signf(home.x)
	var eye: Transform3D = main._camera.transform.affine_inverse()
	var wide := tan(deg_to_rad(main._camera.fov * 0.5))
	var best := Vector3(near * (main.street.SIDE - 0.2), WINDOWS[0], home.z - 8.0)
	for side: float in [near, -near]:
		for step in 14:
			for high: float in WINDOWS:
				var at := Vector3(side * (main.street.SIDE - 0.2), high, home.z - step * 2.4)
				var seen := eye * (at + Vector3.UP * MIDDLE)
				var free := get_children().all(func(node: Node) -> bool: return not node.has_meta("gap") or node.position.distance_to(at) > 6.0)
				if free and main.street.walled(at + Vector3.UP * 5.0) and seen.z < 0.0 and absf(seen.y) < -seen.z * wide * 0.8 and absf(seen.x) < -seen.z * wide * 1.6:
					return Transform3D(Basis(Vector3.UP, -side * PI / 2.0), at)
	return Transform3D(Basis(Vector3.UP, -near * PI / 2.0), best)


func _gap(at: Transform3D) -> void:
	var hole := Node3D.new()
	hole.set_meta("gap", true)
	hole.transform = at
	Build.add(hole, Build.box(Vector3(5.9, 4.7, 0.1)), Build.paint(Color("07090c"), true), Vector3(0, 2.85, -0.12))
	for i in 18:
		var bit: Node3D = main.street.bit(["Shard", "Shard1", "Shard2"][i % 3])
		var a := TAU * i / 18.0
		var rim := Vector2(cos(a), sin(a)) / maxf(absf(cos(a)), absf(sin(a)))
		bit.position = Vector3(rim.x * 2.85, 2.85 + rim.y * 2.25, 0.02)
		bit.rotation.z = a + PI / 2.0
		bit.scale = Vector3(0.7, 0.5 + 0.3 * sin(i * 2.4), 0.5)
		hole.add_child(bit)
	add_child(hole)


func _fall(panel: Dictionary) -> void:
	panel.drop -= 1
	var node: Node3D = panel.node
	var wall: Transform3D = panel.wall
	var gone: int = SLAMS + FLIES + TIPS - panel.drop
	var stand := Basis(Vector3.UP, panel.turn)
	var from := wall * Vector3(0, MIDDLE, 0)
	if gone < 0:
		if panel.drop % 9 == 0:
			main.glint(from + wall.basis.z, 6.0)
			main.sfx.play("groan")
			main.hazards.spray("grit", from + wall.basis.z * 0.5, 0.8)
		node.transform = wall * Transform3D(Basis(Vector3.BACK, 0.02 * sin(gone * 1.7)), Vector3(0, 0, 0.12 * (1.0 + float(gone) / CREAK)))
		return
	if gone == 0:
		main.hazards.warn_circle(panel.pos, TILE_RADIUS, TIPS + FLIES, "splat")
		main.hazards.spray("sparks", from + wall.basis.z, 2.0, Color("dff4ff"))
		main.hazards.spray("chips", from + wall.basis.z, 2.0, Color("cfe6f2"), wall.basis.z + Vector3.UP * 0.4)
		main.sfx.play("frost")
	var tipped := Basis(Vector3.RIGHT, 0.75 * pow(minf(float(gone) / TIPS, 1.0), 2.0))
	if gone <= TIPS:
		node.transform = wall * Transform3D(tipped, Vector3(0, 0, 0.15))
		return
	if gone <= TIPS + FLIES:
		var u := float(gone - TIPS) / FLIES
		var start := wall * (tipped * Vector3(0, MIDDLE, 0) + Vector3(0, 0, 0.15))
		var spot := start.lerp(panel.pos, u)
		spot.y = lerpf(start.y, CORNER, u * u)
		var turn := Quaternion(wall.basis * tipped).slerp(Quaternion(stand * Basis(Vector3.BACK, LEANT)), u) * Quaternion(Vector3.RIGHT, TAU * u)
		node.transform = Transform3D(Basis(turn), spot - turn * Vector3(0, MIDDLE, 0))
		if gone == TIPS + FLIES:
			main.crash(panel.pos, TILE_RADIUS - 0.35, "Falling window", 0.35, false)
			main.hazards.scar("crack", panel.pos, stand.z, 2.6)
			main.hazards.spray("debris", panel.pos, 0.8)
			main.hazards.spray("sparks", panel.pos + Vector3.UP, 1.4, Color("dff4ff"))
			main.sfx.play("frost")
		return
	var lean := LEANT * (1.0 - pow(float(gone - TIPS - FLIES) / SLAMS, 2.0))
	node.transform = Transform3D(stand * Basis(Vector3.BACK, lean), panel.pos + Vector3.UP * 3.1 * sin(lean))
	if panel.drop == 0:
		panel.rock = 0.0
		main.hazards.spray("dust_ring", panel.pos, 1.6)
		main.hazards.spray("plume", panel.pos, 0.8)
		main.hazards.rocks(panel.pos, 7, 0.22, 0.6)
		main.sfx.play("land")
		main.jolt(0.3, Vector3.DOWN * 0.4)


func _drop(tower: Dictionary) -> void:
	towers.erase(tower)
	var from: Vector3 = tower.node.position
	var spot := Build.flat(main.titan.center()) + Vector3(0, 0, 1.0)
	var near := spot.distance_to(Build.flat(from)) < GONDOLA_REACH
	if not near:
		spot = Vector3(from.x * 0.8, 0, from.z)
	main.sfx.play("groan")
	main.hazards.spray("sparks", tower.pos, 1.6)
	main.hazards.track_prop("falling", tower.node, func(t: int, node: Node3D) -> bool:
		var u := t / float(GONDOLA_FALL)
		node.position = from.lerp(spot + Vector3.UP * (9.0 if near else 0.5), pow(u, 1.5)) + Vector3.UP * 7.0 * u * (1.0 - u)
		node.rotation += Vector3(0.05, 0.02, 0.07)
		if t < GONDOLA_FALL:
			return false
		main.crash(spot, 3.0, "", 0.9, false)
		main.hazards.spray("bloom", node.position, 1.2, Color("dff4ff"))
		main.hazards.spray("debris", node.position, 2.0)
		main.sfx.play("wreck")
		main.sfx.play("shatter")
		if near:
			main.titan.quench()
		return true)
