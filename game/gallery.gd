extends "res://arena.gd"

const PILLARS := [Vector3(-15.0, 0, -6.0), Vector3(15.0, 0, -6.0), Vector3(-12.0, 0, 4.0), Vector3(8.5, 0, 3.5), Vector3(-21.0, 0, 7.0), Vector3(21.0, 0, 7.5)]
const FRESH := [Vector3(0.0, 0, -4.0), Vector3(-13.5, 0, 7.5), Vector3(13.5, 0, 7.5), Vector3(-20.0, 0, -11.0), Vector3(20.0, 0, -11.0)]
const WALLS := [["WallA", Vector3(-15.0, 0, 1.2), 0.0], ["WallB", Vector3(15.5, 0, 0.6), 0.0], ["WallC", Vector3(0.0, 0, 1.0), 0.0], ["WallB", Vector3(-14.2, 0, 13.0), 1.571], ["WallA", Vector3(14.6, 0, 13.0), 1.571], ["WallC", Vector3(-23.0, 0, 0.0), 1.571], ["WallB", Vector3(23.0, 0, 1.0), 1.571]]
const LABYRINTH := [[Vector3(-7.0, 0, -1.0), 1.571], [Vector3(7.0, 0, -1.0), 1.571], [Vector3(-7.5, 0, 9.0), 0.0], [Vector3(7.5, 0, 9.0), 0.0], [Vector3(-18.5, 0, 2.5), 0.0], [Vector3(18.5, 0, 2.5), 0.0], [Vector3(-22.5, 0, 13.0), 1.571], [Vector3(22.5, 0, 13.0), 1.571]]
const JARS := [[Vector3(-11.5, 0, -1.8), 0.3], [Vector3(11.0, 0, -2.0), 1.0], [Vector3(-18.5, 0, 14.0), 0.0], [Vector3(19.0, 0, 14.0), 2.0], [Vector3(0.0, 0, 14.5), 0.7]]
const BONES := [Vector3(-22.0, 19.0, -17.0), Vector3(22.0, 19.0, -17.0)]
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
const VIEW_ROOM := 9.0
const FADED := 0.88
const CALM := Color("00a3bd")

var walls: Array[Dictionary] = []

var _clock := 0
var _shaped := {}


func _ready() -> void:
	_from = Vector3(0, 30, 0)
	for i in JARS.size():
		_spots.append({kind = "amphora", pos = JARS[i][0], turn = JARS[i][1], size = JAR_SIZE, blast = JAR_BLAST})
	for i in PILLARS.size():
		_stand("pillar", _edged("Pillar"), PILLARS[i], Vector3.ONE, 0.0, PILLAR_SIZE, PILLAR_TALL)
	for spot: Array in WALLS:
		_raise_wall(spot[0], spot[1], spot[2])
	for at: Vector3 in BONES:
		var node := _edged("Beast", 0.035)
		node.position = at
		node.rotation = Vector3(0.08, signf(at.x) * -0.5, 0)
		add_child(node)
		towers.append({pos = at + Vector3(0, 0.3, 0), node = node, size = 3.2})
	_fill()


func _edged(title: String, width := 0.07) -> Node3D:
	var node := _part(title)
	var skin: ShaderMaterial = main.street.paint.duplicate()
	skin.next_pass = Build.paint(Color.WHITE, false, CALM, width).next_pass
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
	hazards.toss(wall.node, Build.flat(wall.pos - from).normalized() * 0.3 + Vector3.UP * 0.34, Vector3(0.09, 0.03, 0.07), 60)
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
		var ahead: bool = main.near_line(pillar.pos, from, to, half + 0.5)
		pillar.node.get_child(0).material_override.next_pass.albedo_color = Build.ACT * 1.5 if ahead else CALM


func clear_floor(at: Vector3, radius: float) -> void:
	for wall in walls.filter(func(w: Dictionary) -> bool: return Build.flat(w.pos - at).length() < radius):
		_shatter_wall(wall, at)
	for car in near(cars, at, radius):
		cars.erase(car)
		main.hazards.toss(car.node, Vector3(0.25 * signf(car.pos.x - at.x), 0.4, -0.1), Vector3(0.1, 0.03, 0.12))
	for column in near(columns, at, radius):
		_topple(column, Build.flat(column.pos - at).normalized(), "")


func reshape() -> void:
	for wall in walls.duplicate():
		_shatter_wall(wall, main.titan.center())
	for spot: Array in LABYRINTH:
		_lift_wall(spot[0], spot[1])
	for at: Vector3 in FRESH:
		if not near(columns, at, 5.0).is_empty() or Build.flat(main.titan.center() - at).length() < 7.0:
			continue
		main.hazards.warn_circle(at, 2.6, RISE_TELL, "topple")
		var node := _edged("Pillar")
		_stand("pillar", node, at, Vector3.ONE, 0.0, PILLAR_SIZE, PILLAR_TALL)
		_grow(node, 7.5, func() -> void: main.hit_circle(at, 2.4, "Rising pillar", false))


func _lift_wall(at: Vector3, turn: float) -> void:
	var along := Vector3(cos(turn), 0, -sin(turn)) * WALL_HALF
	main.hazards.warn_rake(at - along, at + along, 1.5, RISE_TELL, "topple", 4)
	_raise_wall("Maze", at, turn)
	_grow(walls[-1].node, 4.4, func() -> void: main.hit_lane(at - along, at + along, 1.2, "Rising wall"))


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
		var mesh: MeshInstance3D = tower.node.get_child(0)
		mesh.transparency = move_toward(mesh.transparency, FADED if covers else 0.0, 0.05)


func tick() -> void:
	super()
	_clock += 1
	_clear_view()
	for node: Variant in _shaped.keys():
		if _shaped[node].call():
			_shaped.erase(node)
	if _clock % SHIFT == 0 and main.titan.furious() and main.titan.health > 0.0 and main.player.health > 0 and main.titan.kneel == 0:
		shift_maze()
	if _clock % REFILL == 0 and main.titan.health > 0.0:
		restock(1)


func _explode(car: Dictionary, title: String) -> void:
	if car in cars:
		main.hazards.fire(car.pos, 3.0, 260)
	super(car, title)


func _drop(tower: Dictionary) -> void:
	towers.erase(tower)
	var from: Vector3 = tower.node.position
	var spot := Build.flat(main.titan.center())
	if spot.distance_to(Build.flat(from)) > TOWER_REACH:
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
		main.sfx.play("shatter")
		if Build.flat(main.titan.center() - spot).length() < SPLASH_RADIUS + 5.0:
			main.titan.quench()
		return true)
