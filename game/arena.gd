extends Node3D

const Build = preload("res://build.gd")
const Clutter = preload("res://clutter.gd")
const Plinth = preload("res://plinth.gd")
const EDGE_INK = preload("res://shaders/edge.gdshader")
const CARS := [["car_sedan", Vector3(-9.5, 0, 14.0), 0.35], ["car_taxi", Vector3(20.0, 0, 15.5), -0.6], ["car_hatchback", Vector3(-10.5, 0, -10.5), -0.3], ["car_police", Vector3(9.0, 0, -31.0), 2.9], ["car_stationwagon", Vector3(-36.0, 0, 4.0), 1.2], ["car_sedan", Vector3(35.5, 0, 4.5), -1.4], ["tanker", Vector3(-20.5, 0, 14.0), 0.5], ["tanker", Vector3(12.5, 0, -10.5), -0.5]]
const COLUMNS := [Vector3(-13.5, 0, 4.0), Vector3(13.5, 0, 4.0), Vector3(-22.5, 0, -4.5), Vector3(22.5, 0, -5.0), Vector3(-38.5, 0, -5.2), Vector3(38.5, 0, -5.2)]
const WET := [[Vector3(-24.5, 0, 2.0), 3.4], [Vector3(23.5, 0, 0.5), 3.6], [Vector3(-4.0, 0, -31.0), 4.2], [Vector3(9.5, 0, 24.5), 3.4], [Vector3(-34.0, 0, -4.0), 3.2]]
const CAR_SIZE := 1.9
const CAR_REACH := 1.7
const SLIDE_SPEED := 0.72
const BLAST_RADIUS := 6.0
const TANKER_BLAST := 9.0
const TANKER_SIZE := 2.4
const TANKER_ENDS := [-2.6, 2.9]
const TANKER_WIDE := 2.0
const BLAST_FUSE := 24
const SLIDE_FUSE := 48
const COLUMN_SIZE := 2.7
const COLUMN_TALL := 11.6
const COLUMN_HITS := 3
const COLUMN_SWAY := 22
const COLUMN_SCALE := Vector3(1.65, 1.15, 1.65)
const TOPPLE_FRAMES := 30
const TOWER_SIZE := 3.4
const TOWER_REACH := 42.0
const SPLASH_RADIUS := 7.5
const SPLASH_FRAMES := 40
const AIM_CONE := 0.45
const DROP_FRAMES := 40
const DROP_ROOM := 6.0
const NUDGE := 0.7
const EDGE := Color("00a3bd")
const DIM := 0.3
const SHED_FRAMES := 80
const GLOW := 9.0
const LETTERS := [["fuel", Vector3(1.3, 2.35, 0.1), 2.6], ["hazard", Vector3(1.3, 2.1, -1.85), 1.0], ["number", Vector3(1.22, 1.75, 2.75), 0.8], ["rust", Vector3(1.3, 2.2, 0.85), 0.5], ["rust", Vector3(1.3, 2.0, -3.1), 0.45]]

var main: Node3D
var cars: Array[Dictionary] = []
var columns: Array[Dictionary] = []
var towers: Array[Dictionary] = []

var plinth: Plinth

var _spots := []
var _from := Vector3(0, 0, -48)
var _stumps: Array[Dictionary] = []
var _bits: Dictionary


func _ready() -> void:
	_bits = Build.parts("res://assets/city/column.glb")
	for title: String in _bits:
		Build.cast(_bits[title], Build.ACT * 0.25)
	_letter()
	for car: Array in CARS:
		var wide := TANKER_SIZE if car[0] == "tanker" else CAR_SIZE
		_spots.append({kind = car[0], pos = car[1], turn = car[2], size = wide, blast = TANKER_BLAST if car[0] == "tanker" else BLAST_RADIUS})
	for spot: Vector3 in COLUMNS:
		_stand("column", _marked(_bits.Column), spot, COLUMN_SCALE, spot.x, COLUMN_SIZE, COLUMN_TALL)
	for roof: Vector3 in main.street.roofs:
		var node := _marked(_bits.Tower)
		node.position = roof
		add_child(node)
		towers.append({pos = roof + Vector3.UP * 4.5, node = node, size = TOWER_SIZE})
	_fill()
	plinth = Plinth.new()
	plinth.main = main
	add_child(plinth)
	_stumps.append({pos = Plinth.AT, size = Plinth.SIZE})
	for spot: Array in WET:
		main.hazards.puddle(spot[0], spot[1])


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for title: String in _bits:
		_bits[title].free()


func _letter() -> void:
	if not _bits.has("Tanker"):
		return
	for title in ["Tanker", "Tower"]:
		for mesh: MeshInstance3D in _bits[title].find_children("*Skin", "MeshInstance3D", true, false):
			mesh.layers = Build.WORLD | Build.PROPS
	for side: float in [-1.0, 1.0]:
		for row: Array in LETTERS:
			_bits.Tanker.add_child(Clutter.stick(row[0], Transform3D(Basis(Vector3.UP, side * PI / 2.0), row[1] * Vector3(side, 1, 1)), Vector2.ONE * row[2], Build.PROPS))
		_bits.Tower.add_child(Clutter.stick("tower", Transform3D(Basis(Vector3.UP, side * PI / 4.0), Vector3(1.55 * side, 3.95, 1.55)), Vector2.ONE * 2.9, Build.PROPS, 1.4))
	for i in 5:
		var a := i * 1.3 + 0.6
		_bits.Tower.add_child(Clutter.stick("rust", Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 2.2, 4.3 - 0.9 * (i % 2), cos(a) * 2.2)), Vector2.ONE * (0.45 + 0.1 * (i % 3)), Build.PROPS))


func _fill() -> void:
	for i in _spots.size():
		_park(i)


func _park(i: int) -> Dictionary:
	var spot: Dictionary = _spots[i]
	var node := _vehicle(spot.kind)
	node.position = spot.pos
	node.rotation.y = spot.turn
	add_child(node)
	var car := {kind = spot.kind, pos = spot.pos, node = node, fuse = -1, push = Vector3.ZERO, size = spot.size, blast = spot.blast, home = i, drop = 0, own = false}
	cars.append(car)
	return car


func _vehicle(kind: String) -> Node3D:
	return _marked(_bits.Tanker) if kind == "tanker" else main.street.useful(kind, Vector3.ZERO, 5.2)


func _marked(part: Node3D) -> Node3D:
	var node := part.duplicate()
	for line: MeshInstance3D in node.find_children("*Line", "MeshInstance3D", true, false):
		line.material_override = Build.shade(EDGE_INK, {tint = EDGE, width = 0.0})
	return node


func _stand(kind: String, node: Node3D, at: Vector3, scale_: Vector3, turn: float, wide: float, tall: float) -> void:
	node.position = at
	node.scale = scale_
	node.rotation.y = turn
	add_child(node)
	columns.append({kind = kind, pos = at, node = node, size = wide, tall = tall})


func restock(count: int) -> void:
	for i in _spots.size():
		var at: Vector3 = _spots[i].pos
		var used := cars.any(func(c: Dictionary) -> bool: return c.home == i or c.pos.distance_to(at) < DROP_ROOM)
		if count <= 0 or used or main.player.position.distance_to(at) < DROP_ROOM or Build.flat(main.titan.center()).distance_to(at) < DROP_ROOM * 2.0:
			continue
		count -= 1
		var car := _park(i)
		car.drop = DROP_FRAMES
		car.node.position = at + _from


func blocks() -> Array:
	var list: Array = (cars + columns + _stumps).map(func(c: Dictionary) -> Array: return [c.pos, c.size])
	for truck in cars.filter(func(c: Dictionary) -> bool: return c.kind == "tanker"):
		for end: float in TANKER_ENDS:
			list.append([truck.pos + truck.node.basis.z * end, TANKER_WIDE])
	return list


func light(car: Dictionary, fuse := BLAST_FUSE) -> void:
	if car.fuse >= 0 or car.drop > 0:
		return
	car.fuse = fuse
	car.glow = OmniLight3D.new()
	car.glow.position = Vector3.UP * 2.2
	car.glow.light_color = Build.DANGER
	car.glow.light_energy = 0.0
	car.glow.omni_range = 11.0
	car.node.add_child(car.glow)
	main.hazards.warn_blast(car, car.blast, fuse)


func near(list: Array[Dictionary], at: Vector3, reach: float) -> Array[Dictionary]:
	return list.filter(func(thing: Dictionary) -> bool: return Build.flat(thing.pos - at).length() < reach)


func light_near(center: Vector3, radius: float) -> bool:
	var close := near(cars, center, radius + 1.0)
	for car in close:
		light(car)
	return not close.is_empty()


func burst(center: Vector3, radius: float) -> bool:
	var close := cars.filter(func(c: Dictionary) -> bool: return Build.flat(c.pos - center).length() < radius + c.size * 0.75)
	for car: Dictionary in close:
		_explode(car, "")
	return not close.is_empty()


func nudge(at: Vector3, radius: float) -> void:
	for car in cars:
		var gap := Build.flat(car.pos - at)
		if car.fuse < 0 and car.drop == 0 and gap.length() < radius + car.size:
			car.pos = main.clamp_to_street(car.pos.move_toward(Build.flat(at) + gap.normalized() * (radius + car.size), NUDGE), 1.0)
			car.node.position = car.pos


func touched(from: Vector3, to: Vector3, radius: float) -> Array[Dictionary]:
	return columns.filter(func(c: Dictionary) -> bool:
		var near := Geometry3D.get_closest_points_between_segments(from, to, c.pos, c.pos + Vector3.UP * c.tall)
		return near[0].distance_to(near[1]) < radius + c.size)


func take_car(car: Dictionary) -> Node3D:
	if not car in cars or car.fuse >= 0 or car.drop > 0:
		return null
	cars.erase(car)
	return car.node


func strike(reaches: Callable, way: Vector3, force: float) -> Vector3:
	var contact := Vector3.ZERO
	for car in cars:
		if car.drop == 0 and reaches.call(car.pos, car.size - 0.2):
			contact = car.pos + Vector3.UP
			car.own = true
			car.push = aimed(car.pos, way, SLIDE_SPEED * SLIDE_FUSE) * (SLIDE_SPEED + 0.2 * force)
			light(car, SLIDE_FUSE)
	for column in columns.duplicate():
		if reaches.call(column.pos, column.size - 0.6):
			contact = column.pos + Vector3.UP * 1.5
			if force >= 1.0 or column.kind == "column" and _crack(column, way):
				_topple(column, aimed(column.pos, way, column.tall + 3.0), "Falling " + column.kind)
	return contact


func _crack(column: Dictionary, way: Vector3) -> bool:
	var hit: int = column.get("hits", 0) + 1
	column.hits = hit
	if hit >= COLUMN_HITS:
		return true
	column.rest = column.get("rest", column.node.basis)
	var face: Vector3 = column.pos - way * column.size * 0.6 + Vector3.UP * (1.2 + 1.4 * hit)
	var axis := Vector3.UP.cross(way).normalized()
	main.hazards.scars.fracture(column.node, Transform3D(Basis(axis, -way, axis.cross(-way)), face), Vector3(3.4, 3.0, 5.0) * (0.8 + 0.4 * hit))
	main.hazards.rocks(face, 9, 0.3, 1.1)
	main.hazards.spray("plume", face, 0.7)
	main.hazards.spray("debris", face, 0.7, Color.WHITE, Vector3.UP - way)
	main.sfx.play("rock")
	main.hazards._track("bit", Node3D.new(), func(t: int, _node: Node3D) -> bool:
		if not column in columns or column.hits > hit:
			return true
		var left := 1.0 - t / float(COLUMN_SWAY)
		column.node.basis = Basis(axis, 0.02 * hit * (1.0 - left) + 0.06 * left * left * sin(t * 0.7)) * column.rest
		return t >= COLUMN_SWAY)
	return false


func aimed(from: Vector3, way: Vector3, reach: float) -> Vector3:
	var best := way
	var most := AIM_CONE
	for at: Vector3 in main.titan.bait():
		var gap := Build.flat(at - from)
		var fit := gap.normalized().dot(way)
		if gap.length() < reach and fit > most:
			most = fit
			best = gap.normalized()
	return best


func shot(from: Vector3, to: Vector3) -> bool:
	for car in cars:
		if car.drop == 0 and main.near_line(car.pos + Vector3.UP * 0.8, from, to, car.size - 0.5):
			car.own = true
			light(car)
			return true
	for tower in towers.duplicate():
		if main.near_line(tower.pos, from, to, tower.size):
			_drop(tower)
			return true
	return false


func shake(center: Vector3, radius: float) -> bool:
	var close := columns.filter(func(c: Dictionary) -> bool: return Build.flat(c.pos - center).length() < radius + c.size)
	for column: Dictionary in close:
		_topple(column, Build.flat(column.pos - center).normalized(), "")
	return not close.is_empty()


func clear_path(from: Vector3, to: Vector3) -> void:
	for car in cars.duplicate():
		if main.near_line(car.pos, from, to, 2.4 + car.size):
			cars.erase(car)
			main.hazards.toss(car.node, Vector3(0.25 * signf(car.pos.x - to.x), 0.4, -0.1), Vector3(0.1, 0.03, 0.12))


func drop_columns(from: Vector3, to: Vector3, wide := 2.4) -> bool:
	var before := columns.size()
	for column in columns.duplicate():
		if main.near_line(column.pos, from, to, wide + column.size):
			_topple(column, Build.flat(column.pos - Geometry3D.get_closest_point_to_segment(column.pos, from, to)).normalized(), "")
	return columns.size() < before


func cover(from: Vector3, to: Vector3) -> Vector3:
	var end := to
	for column in columns:
		var near := Geometry3D.get_closest_point_to_segment(column.pos, from, to)
		if near.distance_to(column.pos) < column.size and near.distance_to(from) < end.distance_to(from):
			end = near
	return end


func tick() -> void:
	for car in cars.duplicate():
		if car.drop > 0:
			_land(car)
			continue
		if car.fuse < 0:
			continue
		car.fuse -= 1
		car.glow.light_energy = GLOW / (1.0 + 0.3 * maxi(car.fuse, 0))
		if car.push != Vector3.ZERO:
			car.pos = main.clamp_to_street(car.pos + car.push, 1.0)
			car.push *= 0.985
			car.node.rotation.y += 0.09
			if car.fuse % 4 == 0:
				main.hazards.spray("drag_sparks", car.pos, 0.7)
			if main.titan.bait().any(func(at: Vector3) -> bool: return Build.flat(at - car.pos).length() < car.size + 1.4):
				car.fuse = 0
		car.node.position = car.pos + Vector3.UP * 0.12 * absf(sin(car.fuse * 1.3))
		if car.fuse <= 0:
			_explode(car, "" if car.push != Vector3.ZERO else "Exploding " + car.kind.get_slice("_", 0))


func _land(car: Dictionary) -> void:
	car.drop -= 1
	var u: float = car.drop / float(DROP_FRAMES)
	car.node.position = car.pos + _from * u + Vector3.UP * 60.0 * u * (1.0 - u)
	car.node.rotation.x = -TAU * u
	if car.drop == 0:
		main.hazards.spray("dust_ring", car.pos, 1.2)
		main.hazards.spray("drag_sparks", car.pos, 1.0)
		main.jolt(0.22)
		main.sfx.play("step")


func _explode(car: Dictionary, title: String) -> void:
	if not car in cars:
		return
	cars.erase(car)
	car.fuse = 0
	main.wreck(car.pos, car.node, car.blast, title, car.own)


func _topple(column: Dictionary, way: Vector3, title: String) -> void:
	columns.erase(column)
	if way == Vector3.ZERO:
		way = Build.flat(column.pos - main.titan.center()).normalized()
	var axis := Vector3.UP.cross(way).normalized()
	var from: Basis = column.node.basis
	if title != "":
		main.hazards.warn_rake(column.pos, column.pos + way * (column.tall + 1.2), 2.6, TOPPLE_FRAMES, "topple")
	main.sfx.play("crumble")
	_snap(column)
	main.hazards.track_prop("falling", column.node, func(t: int, node: Node3D) -> bool:
		node.basis = Basis(axis, PI / 2.0 * pow(t / float(TOPPLE_FRAMES), 2.2)) * from
		if t < TOPPLE_FRAMES:
			return false
		main.column_falls(column.pos, way, column.tall, title, column.has("lit"))
		if column.kind == "column":
			_shed(column, way)
		return true)


func _snap(column: Dictionary) -> void:
	var foot: Array = column.node.find_children("*Foot*", "MeshInstance3D", true, false)
	if foot.is_empty():
		return
	var stump := Node3D.new()
	stump.transform = column.node.transform
	add_child(stump)
	for part: Node3D in foot:
		part.reparent(stump, false)
	_stumps.append(column)
	main.hazards.track_prop("bit", stump, func(t: int, node: Node3D) -> bool:
		node.position.y = -1.6 * smoothstep(TOPPLE_FRAMES * 2.0, TOPPLE_FRAMES * 4.0, t)
		if t < TOPPLE_FRAMES * 4:
			return false
		_stumps.erase(column)
		return true)


func _shed(column: Dictionary, way: Vector3) -> void:
	for i in 4:
		var drum: Node3D = _bits.Drum.duplicate()
		var state := {push = way * 0.1 + way.cross(Vector3.UP) * [0.13, -0.09, 0.07, -0.14][i] + Vector3.UP * (0.12 + 0.05 * (i % 2)), roll = 0.0}
		var lying := Basis(Vector3.UP.cross(way).normalized(), PI / 2.0) * Basis(Vector3.UP, i * 1.9)
		drum.transform = Transform3D(lying.scaled_local(COLUMN_SCALE * (1.0 - 0.06 * i)), column.pos + way * column.tall * (0.24 + 0.22 * i) + Vector3.UP * 1.9)
		add_child(drum)
		main.hazards.track_prop("bit", drum, func(t: int, node: Node3D) -> bool:
			state.push.y -= 0.02
			node.position += state.push
			var low := 1.45 - 3.4 * smoothstep(SHED_FRAMES, SHED_FRAMES * 1.6, t)
			if node.position.y < low:
				node.position.y = low
				state.push *= Vector3(0.93, -0.3 if state.push.y < -0.1 else 0.0, 0.93)
			node.rotate(way, -state.push.dot(way.cross(Vector3.UP)) / 1.6)
			return t >= SHED_FRAMES * 1.6)


func _drop(tower: Dictionary) -> void:
	towers.erase(tower)
	var from: Vector3 = tower.node.position
	var him: Vector3 = Build.flat(main.titan.center())
	var spot := Vector3(from.x - 9.0 * signf(from.x), 0, from.z + 4.0)
	if him.distance_to(Build.flat(from)) < TOWER_REACH:
		spot = him + Build.flat(from - him).normalized() * 4.0
	main.hazards.warn_circle(spot, SPLASH_RADIUS, SPLASH_FRAMES, "topple")
	main.hazards.spray("water", tower.pos, 1.2)
	main.sfx.play("crumble")
	main.sfx.play("groan")
	main.hazards.track_prop("falling", tower.node, func(t: int, node: Node3D) -> bool:
		var u := pow(t / float(SPLASH_FRAMES), 1.6)
		node.position = from.lerp(spot, u) + Vector3.UP * 9.0 * u * (1.0 - u)
		node.rotation.z = -signf(from.x) * -2.2 * u
		if t < SPLASH_FRAMES:
			if t % 3 == 0:
				main.hazards.spray("froth", node.position + Vector3.UP * 4.5, 1.6)
			return false
		main.splash(spot, SPLASH_RADIUS)
		return true)
