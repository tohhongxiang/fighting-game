extends "res://arena.gd"

const PILLARS := [Vector3(-22.0, 0, -13.0), Vector3(22.0, 0, -13.0), Vector3(-12.5, 0, 9.6), Vector3(12.5, 0, 9.6), Vector3(-22.5, 0, 13.0), Vector3(22.5, 0, 13.0)]
const FRESH := [Vector3(-12.5, 0, -10.0), Vector3(12.5, 0, -10.0), Vector3(-12.5, 0, 9.6), Vector3(12.5, 0, 9.6), Vector3(-22.0, 0, -13.0)]
const WALLS := [["WallA", Vector3(-15.5, 0, -16.5), 0.0], ["WallB", Vector3(15.5, 0, -16.5), 0.0], ["WallC", Vector3(-8.0, 0, 18.0), 0.0], ["WallB", Vector3(8.5, 0, 18.0), 0.0], ["WallA", Vector3(-24.0, 0, 0.0), 1.571], ["WallC", Vector3(24.0, 0, 0.0), 1.571], ["WallB", Vector3(0.0, 0, 1.0), 0.0]]
const LABYRINTH := [[Vector3(-17.6, 0, 8.6), 1.125], [Vector3(17.6, 0, 8.6), 2.017], [Vector3(-8.6, 0, 17.6), 0.446], [Vector3(8.6, 0, 17.6), 2.696], [Vector3(-17.6, 0, -8.6), 2.017], [Vector3(17.6, 0, -8.6), 1.125], [Vector3(-8.0, 0, 4.0), 1.571], [Vector3(8.0, 0, 4.0), 1.571]]
const JARS := [[Vector3(-17.0, 0, 18.4), 0.3], [Vector3(17.0, 0, 18.4), 1.0], [Vector3(-25.8, 0, -6.5), 0.0], [Vector3(25.8, 0, -6.5), 2.0], [Vector3(-10.8, 0, -18.8), 0.7]]
const BONES := [Vector3(-28.0, 19.8, -27.0), Vector3(28.0, 19.8, -27.0)]
const WINGS := {
	east = {at = Vector3(30, 0, 0), out = Vector3.RIGHT, half = 7.0, deep = 12.0, gate = "Gate", tall = 6.0, lane = Rect2(0, -2.5, 27, 5)},
	west = {at = Vector3(-30, 0, 0), out = Vector3.LEFT, half = 7.0, deep = 12.0, gate = "Gate", tall = 6.0, lane = Rect2(-27, -2.5, 27, 5)},
	north = {at = Vector3(0, 0, -23), out = Vector3.FORWARD, half = 8.0, deep = 12.0, gate = "Gate", tall = 6.0, lane = Rect2(-3, -21, 6, 21)},
	south = {at = Vector3(0, 0, 23), out = Vector3.BACK, half = 8.0, deep = 8.0, gate = "Low", tall = 2.3, lane = Rect2(-3, 0, 6, 17)},
}
const STONE := Vector3(8.1, 4.0, 1.5)
const LID := Vector2(8.0, 6.0)
const STUB := 1.3
const SUNK := 26
const WING_LIGHT := 9.0
const BONE_SCALE := 0.75
const BONE_TURN := 0.75
const BONE_REACH := 45.0
const HOOK := Vector3(0, 2.0, 7.8)
const JAR_SIZE := 1.6
const JAR_BLAST := 6.5
const PILLAR_SIZE := 2.35
const PILLAR_TALL := 6.8
const WALL_HALF := 4.0
const WALL_THICK := 0.75
const WALL_TALL := 3.4
const BEAD := 1.35
const RISE_TELL := 54
const RISE_FRAMES := 16
const REFILL := 420
const MAZE_MOST := 8
const SHIFT := 140
const LAST_SHIFT := 56
const VIEW_ROOM := 9.0
const GHOST := 0.55
const FADE := 0.1
const SPREAD := 0.5
const BODY := [0.3, 1.7]
const CALM := Color("00a3bd")
const SLOTS := 32
const PILLAR_FOOT := 1.9
const WALL_FOOT := 0.82
const SCARS := 9
const CRUMBS := 210
const CRUMB_MOST := 0.42

var walls: Array[Dictionary] = []
var wings := {}

var _clock := 0
var _shaped := {}
var _scars := []
var _crumbs: Array[MultiMesh] = []
var _crumb := 0
var _staged := 0


func _ready() -> void:
	_from = Vector3(0, 30, 0)
	for i in JARS.size():
		_spots.append({kind = "amphora", pos = JARS[i][0], turn = JARS[i][1], size = JAR_SIZE, blast = JAR_BLAST})
	for i in PILLARS.size():
		_stand("pillar", _edged("Pillar"), PILLARS[i], Vector3.ONE, 0.0, PILLAR_SIZE, PILLAR_TALL)
	for spot: Array in WALLS:
		_raise_wall(spot[0], spot[1], spot[2])
	for at: Vector3 in BONES:
		var node := _part("Beast")
		var turn := signf(at.x) * BONE_TURN
		var hook := TorusMesh.new()
		hook.inner_radius = 0.75
		hook.outer_radius = 1.1
		Build.add(node, hook, Build.cue(CALM, 0.01), HOOK, Vector3(PI / 2.0, turn, 0))
		node.transform = Transform3D(Basis.from_euler(Vector3(0.08, -turn, 0)).scaled(Vector3.ONE * BONE_SCALE), at)
		add_child(node)
		towers.append({pos = node.transform * HOOK, node = node, size = 3.2})
	_fill()
	for i in 3:
		var pile := MultiMesh.new()
		pile.transform_format = MultiMesh.TRANSFORM_3D
		pile.mesh = main.street.copy_mesh("Rock%d" % i)
		pile.instance_count = CRUMBS / 3
		for j in pile.instance_count:
			pile.set_instance_transform(j, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.DOWN))
		var node := MultiMeshInstance3D.new()
		node.multimesh = pile
		node.material_override = main.street.paint
		node.custom_aabb = AABB(Vector3(-50, -1, -50), Vector3(100, 4, 100))
		add_child(node)
		_crumbs.append(pile)
	for title: String in WINGS:
		_close(title)
	_carve()


func _close(title: String) -> void:
	var plan: Dictionary = WINGS[title]
	var node := Node3D.new()
	node.transform = Transform3D(Basis.looking_at(plan.out), plan.at)
	add_child(node)
	var wing := {node = node, open = false, gates = [], lids = [], walls = [], lamp = OmniLight3D.new()}
	for side: float in [-1.0, 1.0]:
		wing.gates.append(_panel(node, plan.gate, Transform3D(Basis.from_scale(Vector3(plan.half / 8.0, 1, 1)), Vector3(side * plan.half * 0.5, 0, 0))))
		wing.walls.append(_panel(node, "Maze", _block(Vector3(plan.deep + 1.2, plan.tall, 1.4), PI / 2.0, Vector3(side * (plan.half + 0.7), 0, -plan.deep * 0.5))))
		for z: float in [0.25, 0.75]:
			wing.lids.append(_panel(node, "Lid", Transform3D(Basis.from_scale(Vector3((plan.half + 1.0) / LID.x, 1, (plan.deep + 1.0) * 0.5 / LID.y)), Vector3(side * (plan.half + 1.0) * 0.5, plan.tall + 0.2, -plan.deep * z))))
	wing.walls.append(_panel(node, "Maze", _block(Vector3(plan.half * 2.0 + 2.8, plan.tall, 1.4), 0.0, Vector3(0, 0, -plan.deep - 0.7))))
	wing.lamp.light_color = main.street.WARM
	wing.lamp.omni_range = 17.0
	wing.lamp.light_energy = WING_LIGHT
	wing.lamp.visible = false
	wing.lamp.position = Vector3(0, 4.2, -plan.deep * 0.6)
	node.add_child(wing.lamp)
	wings[title] = wing


func _block(size: Vector3, turn: float, at: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(size / STONE), at)


func _panel(holder: Node3D, title: String, place: Transform3D) -> Dictionary:
	var node := _part(title)
	node.transform = place
	holder.add_child(node)
	return {node = node}


func breach(at: Vector3, radius: float) -> bool:
	for title: String in WINGS:
		var plan: Dictionary = WINGS[title]
		var gate: Transform3D = Transform3D(Basis.looking_at(plan.out), plan.at)
		var local := gate.affine_inverse() * Build.flat(at)
		if not wings[title].open and absf(local.x) < plan.half and local.z < radius:
			_open_wing(title)
			return true
	return false


func gate_ahead(from: Vector3, way: Vector3) -> float:
	for title: String in WINGS:
		var plan: Dictionary = WINGS[title]
		var facing := way.dot(plan.out)
		if wings[title].open or facing < 0.5:
			continue
		var far: float = (plan.at - from).dot(plan.out) / facing
		if far > 0.0 and (from + way * far).distance_to(plan.at) < plan.half - 0.5:
			return far
	return INF


func open_all(wait: int) -> void:
	var shut := WINGS.keys().filter(func(title: String) -> bool: return not wings[title].open)
	for i in shut.size():
		main.hazards.delay(1 + i * wait, _open_wing.bind(shut[i]))


func lanes() -> Array:
	return WINGS.keys().filter(func(title: String) -> bool: return wings[title].open or title == "south").map(func(title: String) -> Rect2: return WINGS[title].lane)


func _open_wing(title: String) -> void:
	var wing: Dictionary = wings[title]
	var plan: Dictionary = WINGS[title]
	if wing.open:
		return
	wing.open = true
	main.open_ground(_outline())
	var inside: Vector3 = plan.at + plan.out * plan.deep * 0.5
	for gate: Dictionary in wing.gates:
		_burst(plan.gate, gate.node.global_transform, plan.at - plan.out * 5.0, 1.3)
		gate.node.queue_free()
	for lid: Dictionary in wing.lids:
		_burst("Lid", lid.node.global_transform, inside, 0.35)
		lid.node.queue_free()
	for wall: Dictionary in wing.walls:
		if wall.node.global_position.z > plan.at.z + 1.0:
			_sink(wall.node, plan.tall)
	var across: Vector3 = plan.out.cross(Vector3.UP) * plan.half
	_scar(plan.at - across, plan.at + across, WALL_FOOT, 30)
	for i in 5:
		main.hazards.spray("plume", plan.at + across * (i - 2) * 0.45, 1.0)
		main.hazards.spray("drag_dust", inside + across * (i - 2) * 0.4, 2.2, Color.WHITE, -plan.out + Vector3.UP * 0.5)
	main.hazards.rocks(plan.at + Vector3.UP * 3.0, 14, 0.4, 1.5, Color("c9c5bd"))
	main.hazards.flash(plan.at + plan.out * 3.0 + Vector3.UP * 3.0, 16.0, main.street.WARM, main.Hazards.FLARE, 16)
	wing.lamp.visible = true
	main.freeze = maxi(main.freeze, 6)
	main.jolt(0.7, plan.out)
	main.sfx.play("wreck")
	main.sfx.play("crumble")


func _sink(node: Node3D, tall: float) -> void:
	var state := {t = 0}
	_shaped[node] = func() -> bool:
		state.t += 1
		node.position.y = -maxf(tall - STUB, 0.0) * pow(minf(state.t / float(SUNK), 1.0), 2.0)
		return state.t >= SUNK


func _outline() -> PackedVector2Array:
	var shape := PackedVector2Array()
	for i in main.HALL.size():
		var from: Vector2 = main.HALL[i]
		var to: Vector2 = main.HALL[(i + 1) % main.HALL.size()]
		shape.append(from)
		for title: String in WINGS:
			var plan: Dictionary = WINGS[title]
			var at := Vector2(plan.at.x, plan.at.z)
			var out := Vector2(plan.out.x, plan.out.z)
			if wings[title].open and at.distance_to((from + to) * 0.5) < 1.0:
				var way := (to - from).normalized()
				shape.append_array([at - way * plan.half, at - way * plan.half + out * plan.deep, at + way * plan.half + out * plan.deep, at + way * plan.half])
	return shape


func _carve() -> void:
	var cuts := PackedVector4Array()
	var raised := PackedFloat32Array()
	for pillar in columns:
		cuts.append(Vector4(pillar.pos.x, pillar.pos.z, pillar.pos.x, pillar.pos.z))
		raised.append(PILLAR_FOOT)
	for wall in walls:
		cuts.append(Vector4(wall.a.x, wall.a.z, wall.b.x, wall.b.z))
		raised.append(WALL_FOOT)
	for scar: Array in _scars.slice(maxi(cuts.size() + _scars.size() - SLOTS, 0)):
		cuts.append(Vector4(scar[0].x, scar[0].z, scar[1].x, scar[1].z))
		raised.append(-scar[2])
	main.street.carve(cuts.slice(0, SLOTS), raised.slice(0, SLOTS))


func _scar(from: Vector3, to: Vector3, wide: float, count: int) -> void:
	_scars.append([from, to, wide])
	if _scars.size() > SCARS:
		_scars.pop_front()
	_carve()
	for i in count:
		var spot := from.lerp(to, randf()) + Vector3(randfn(0.0, 1.0), 0, randfn(0.0, 1.0)) * wide
		var size := lerpf(0.12, CRUMB_MOST, pow(randf(), 2.5))
		var turn := Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU).scaled(Vector3.ONE * size)
		_crumbs[_crumb % 3].set_instance_transform(_crumb / 3, Transform3D(turn, spot + Vector3.UP * size * 0.2))
		_crumb = (_crumb + 1) % CRUMBS


func _burst(title: String, place: Transform3D, from: Vector3, power: float) -> void:
	for bit: MeshInstance3D in main.street.crumble(title):
		bit.transform = place * bit.transform
		add_child(bit)
		var away := Build.flat(bit.position - from).normalized()
		main.hazards.toss(bit, (away * randf_range(0.12, 0.3) + Vector3.UP * randf_range(0.12, 0.34)) * power, Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.11, randi_range(70, 120))


func _topple(column: Dictionary, way: Vector3, title: String) -> void:
	super(column, way, title)
	var fall := way if way != Vector3.ZERO else Build.flat(column.pos - main.titan.center()).normalized()
	var place := Transform3D(Basis(Vector3.UP.cross(fall).normalized(), PI / 2.0), column.pos + Vector3.UP * PILLAR_FOOT)
	var wait := {t = TOPPLE_FRAMES}
	_scar(column.pos, column.pos, PILLAR_FOOT, 12)
	_shaped[[column.pos, _clock]] = func() -> bool:
		wait.t -= 1
		if wait.t > 0:
			return false
		_burst("Pillar", place, column.pos, 0.8)
		return true


func ram(pillar: Dictionary, way: Vector3) -> void:
	columns.erase(pillar)
	var hazards: Node3D = main.hazards
	var at: Vector3 = pillar.pos + Vector3.UP * 3.0
	_burst("Pillar", pillar.node.transform, pillar.pos - way * 4.0, 1.4)
	_scar(pillar.pos, pillar.pos, PILLAR_FOOT, 12)
	pillar.node.queue_free()
	hazards.rocks(at, 10, 0.4, 1.5, Color("c9c5bd"))
	hazards.spray("debris", at, 1.0, Color.WHITE, way + Vector3.UP * 0.6)
	hazards.spray("plume", pillar.pos, 1.0)
	main.freeze = maxi(main.freeze, 5)
	main.jolt(0.6, way)
	main.sfx.play("wreck")
	main.sfx.play("crumble")


func _edged(title: String) -> Node3D:
	var node := _part(title)
	var skin: ShaderMaterial = main.street.paint.duplicate()
	skin.next_pass = ShaderMaterial.new()
	skin.next_pass.shader = EDGE_INK
	skin.next_pass.render_priority = 1
	node.get_child(0).material_override = skin
	return node


func _part(title: String) -> Node3D:
	var node := Node3D.new()
	var mesh: MeshInstance3D = main.street.copy(title)
	mesh.name = title + "Skin"
	node.add_child(mesh)
	return node


func _vehicle(_kind: String) -> Node3D:
	return _edged("Amphora")


func _raise_wall(title: String, at: Vector3, turn: float) -> void:
	var node := _part(title)
	node.position = at
	node.rotation.y = turn
	add_child(node)
	var along := Vector3(cos(turn), 0, -sin(turn)) * WALL_HALF
	walls.append({kind = title, pos = at, a = at - along, b = at + along, node = node, tall = WALL_TALL})
	if not _crumbs.is_empty():
		_carve()


func blocks() -> Array:
	var list: Array = (cars + columns.filter(_risen)).map(func(c: Dictionary) -> Array: return [c.pos, c.size])
	for wall in walls.filter(_risen):
		var near := Geometry3D.get_closest_point_to_segment(Build.flat(main.player.position), wall.a, wall.b)
		list.append([near, BEAD])
	return list


func _risen(thing: Dictionary) -> bool:
	return thing.node.position.y > -1.5


func smash(at: Vector3, radius: float) -> bool:
	var hit := walls.filter(func(w: Dictionary) -> bool: return _risen(w) and Geometry3D.get_closest_point_to_segment(Build.flat(at), w.a, w.b).distance_to(Build.flat(at)) < radius + WALL_THICK)
	for wall: Dictionary in hit:
		_shatter_wall(wall, at)
	return not hit.is_empty()


func _shatter_wall(wall: Dictionary, from: Vector3) -> void:
	walls.erase(wall)
	var hazards: Node3D = main.hazards
	for i in 7:
		var spot: Vector3 = wall.a.lerp(wall.b, (i + 0.5) / 7.0)
		var away := Build.flat(spot - from).normalized()
		hazards.spray("debris", spot + Vector3.UP * 1.5, 0.45, Color.WHITE, away + Vector3.UP)
		hazards.rocks(spot, 3, 0.26, 1.2, Color("c9c5bd"))
		if i % 2 == 0:
			hazards.spray("plume", spot, 0.8)
	_burst(wall.kind, wall.node.transform, from, 1.0)
	_scar(wall.a, wall.b, WALL_FOOT, 26)
	wall.node.queue_free()
	main.jolt(0.4)
	main.sfx.play("crumble")
	main.sfx.play("rock")


func shake(center: Vector3, radius: float) -> bool:
	smash(center, radius * 0.7)
	return super(center, radius)


func shot(from: Vector3, to: Vector3) -> bool:
	if super(from, to):
		return true
	return walls.filter(_risen).any(func(w: Dictionary) -> bool:
		var near := Geometry3D.get_closest_points_between_segments(from, to, w.a + Vector3.UP * 1.6, w.b + Vector3.UP * 1.6)
		return near[0].y < WALL_TALL and Build.flat(near[0] - near[1]).length() < WALL_THICK * 0.7)


func beckon(from: Vector3, to: Vector3, half: float) -> void:
	for pillar in columns:
		pillar.ahead = main.near_line(pillar.pos, from, to, half + 0.5)


func _ink() -> void:
	for thing: Dictionary in columns + cars:
		var ahead: bool = thing.get("ahead", false)
		var ink: ShaderMaterial = thing.node.get_child(0).material_override.next_pass
		ink.set_shader_parameter("tint", CALM * 1.6 if ahead else CALM)
		ink.set_shader_parameter("width", 0.16 if ahead else 0.07)
		ink.set_shader_parameter("power", 0.0 if thing.get("veil", 0.0) > 0.0 else 1.0 if ahead else DIM)


func clear_floor(at: Vector3, radius: float) -> void:
	for wall in walls.filter(func(w: Dictionary) -> bool: return Build.flat(w.pos - at).length() < radius):
		_shatter_wall(wall, at)
	for car in near(cars, at, radius):
		cars.erase(car)
		main.hazards.toss(car.node, Vector3(0.25 * signf(car.pos.x - at.x), 0.4, -0.1), Vector3(0.1, 0.03, 0.12))
	for column in near(columns, at, radius):
		_topple(column, Build.flat(column.pos - at).normalized(), "")


func reshape(pillars := true) -> void:
	for wall in walls.duplicate():
		_shatter_wall(wall, main.titan.center())
	for spot: Array in LABYRINTH:
		_lift_wall(spot[0], spot[1])
	for at: Vector3 in FRESH if pillars else []:
		if not near(columns, at, 5.0).is_empty() or Build.flat(main.titan.center() - at).length() < 7.0:
			continue
		main.hazards.warn_circle(at, 2.6, RISE_TELL, "topple")
		var node := _edged("Pillar")
		_stand("pillar", node, at, Vector3.ONE, 0.0, PILLAR_SIZE, PILLAR_TALL)
		_carve()
		_grow(node, 7.5, func() -> void: main.hit_circle(at, 2.4, "Rising pillar", false))


func _lift_wall(at: Vector3, turn: float) -> void:
	var along := Vector3(cos(turn), 0, -sin(turn)) * WALL_HALF
	main.hazards.warn_rake(at - along, at + along, 1.5, RISE_TELL, "topple", 4)
	_raise_wall("Maze", at, turn)
	_grow(walls[-1].node, 4.4, func() -> void: main.hit_lane(at - along, at + along, 1.2, "Rising wall"))


func settled() -> bool:
	return _shaped.is_empty()


func crumble(from: Vector3) -> void:
	for wall in walls.duplicate():
		_shatter_wall(wall, from)


func shift_maze() -> void:
	if walls.size() >= MAZE_MOST:
		_shatter_wall(walls[0], main.titan.center())
	var turn := PI / 2.0 * float(main.titan.rng.randi() % 2)
	var at: Vector3 = main.clamp_to_street(main.player.position + main.player.velocity * 20.0, 4.5)
	var free := func(thing: Dictionary) -> bool: return Build.flat(thing.pos - at).length() > 7.0
	if columns.all(free) and cars.all(free) and walls.all(free) and Build.flat(main.titan.center() - at).length() > 8.0:
		_lift_wall(at, turn)


func _grow(node: Node3D, deep: float, lands: Callable) -> void:
	node.position.y = -deep
	var state := {t = 0}
	_shaped[node] = func() -> bool:
		state.t += 1
		var u := clampf((state.t - RISE_TELL + 4.0) / RISE_FRAMES, 0.0, 1.0)
		if not is_instance_valid(node) or node.get_parent() != self:
			return true
		node.position.y = -deep * pow(1.0 - u, 2.0)
		if state.t == RISE_TELL:
			lands.call()
			main.hazards.spray("dust_ring", Build.flat(node.position), 1.2)
			main.hazards.rocks(Build.flat(node.position), 5, 0.25, 0.9)
			main.jolt(0.3)
			main.sfx.play("rock")
		return u >= 1.0


func _clear_view() -> void:
	var eye: Vector3 = main._camera.position
	for tower in towers:
		var covers := [main.player.position, main.titan.center() + Vector3.UP * 9.0].any(func(at: Vector3) -> bool: return main.near_line(tower.pos, eye, at, VIEW_ROOM))
		for mesh: MeshInstance3D in tower.node.get_children():
			mesh.transparency = move_toward(mesh.transparency, float(covers), 0.05)
			mesh.visible = mesh.transparency < 1.0
	var staged: bool = main._camera.shot.is_valid()
	_staged = roundi(1.0 / FADE) + 1 if staged else maxi(_staged - 1, 0)
	var hero: Vector3 = main.player.position
	var feet := (hero + Vector3.UP * BODY[0]).move_toward(eye, 1.0)
	var head := (hero + Vector3.UP * BODY[1]).move_toward(eye, 1.0)
	for thing: Dictionary in columns + cars + walls + _panels() + (main.street.props if _staged else []):
		if not thing.has("skins"):
			_measure(thing)
		var box: AABB = thing.node.global_transform * thing.box
		var covers := box.intersects_segment(eye, feet) != null or box.intersects_segment(eye, head) != null
		var goal := 1.0 if staged and (covers or thing.has("barrier")) else GHOST if covers else 0.0
		if thing.veil == goal:
			continue
		thing.veil = move_toward(thing.veil, goal, FADE)
		for skin: GeometryInstance3D in thing.skins:
			skin.transparency = thing.veil
			skin.visible = thing.veil < 1.0


func _panels() -> Array:
	var list := []
	for wing: Dictionary in wings.values():
		list.append_array(wing.walls if wing.open else wing.walls + wing.gates + wing.lids)
	return list


func _measure(thing: Dictionary) -> void:
	var node: Node3D = thing.node
	thing.veil = 0.0
	thing.skins = node.find_children("*", "GeometryInstance3D", true, false)
	if node is GeometryInstance3D:
		thing.skins.append(node)
	var away := node.global_transform.affine_inverse()
	var boxes: Array = thing.skins.map(func(skin: GeometryInstance3D) -> AABB: return away * skin.global_transform * skin.get_aabb())
	thing.box = boxes.reduce(func(sum: AABB, part: AABB) -> AABB: return sum.merge(part)).grow(SPREAD)


func tick() -> void:
	super()
	_clock += 1
	_clear_view()
	_ink()
	for node: Variant in _shaped.keys():
		if typeof(node) == TYPE_OBJECT and not is_instance_valid(node) or _shaped[node].call():
			_shaped.erase(node)
	if _clock % (LAST_SHIFT if main.titan._dire else SHIFT) == 0 and not main._camera.shot.is_valid() and main.titan.desperate() == main.titan._dire and main.titan.furious() and main.titan.health > 0.0 and main.player.health > 0 and main.titan.kneel == 0:
		shift_maze()
	if _clock % REFILL == 0 and main.titan.health > 0.0:
		restock(1)


func _explode(car: Dictionary, title: String) -> void:
	if car in cars:
		main.hazards.fire(car.pos, 3.0, 260)
		_burst("Amphora", car.node.transform, car.pos - Vector3(randf(), 0, randf()), 1.1)
		car.node.get_child(0).visible = false
	super(car, title)


func _drop(tower: Dictionary) -> void:
	towers.erase(tower)
	var from: Vector3 = tower.node.position
	var spot := Build.flat(main.titan.center())
	if spot.distance_to(Build.flat(from)) > BONE_REACH:
		spot = Build.flat(from)
	main.hazards.warn_circle(spot, SPLASH_RADIUS, SPLASH_FRAMES, "topple")
	main.sfx.play("crumble")
	main.sfx.play("groan")
	var tilt: Vector3 = tower.node.rotation
	main.hazards.track_prop("falling", tower.node, func(t: int, node: Node3D) -> bool:
		var u := pow(t / float(SPLASH_FRAMES), 1.8)
		node.position = from.lerp(spot + Vector3.UP * 3.0, u)
		node.rotation = tilt + Vector3(0.5 * u, 0, 0.35 * u)
		if t < SPLASH_FRAMES:
			return false
		main.crash(spot, SPLASH_RADIUS, "", 1.0, false)
		main.hazards.rocks(spot + Vector3.UP * 5.0, 26, 0.4, 1.6, Color("d8d3c6"))
		main.hazards.spray("debris", spot + Vector3.UP * 4.0, 1.8)
		for i in 22:
			var bone := _part("Bone%d" % (i % 2))
			bone.position = spot + Vector3(randf_range(-3, 3), randf_range(3, 6), randf_range(-5, 5))
			bone.rotation = Vector3(randf(), randf(), randf()) * TAU
			add_child(bone)
			main.hazards.toss(bone, Vector3(randf_range(-0.3, 0.3), randf_range(0.1, 0.4), randf_range(-0.3, 0.3)), Vector3(randf(), randf(), randf()) * 0.2, randi_range(80, 130))
		main.sfx.play("shatter")
		if Build.flat(main.titan.center() - spot).length() < SPLASH_RADIUS + 5.0:
			main.titan.quench()
		return true)
