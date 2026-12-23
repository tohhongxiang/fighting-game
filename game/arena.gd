extends Node3D

const Build = preload("res://build.gd")
const CARS := [["car_sedan", Vector3(-9.5, 0, 12.0), 0.35], ["car_taxi", Vector3(20.5, 0, 8.0), -0.25], ["car_hatchback", Vector3(-13.0, 0, -9.0), -0.3], ["car_police", Vector3(12.0, 0, -17.5), 2.9], ["car_stationwagon", Vector3(-33.0, 0, 4.0), 1.2], ["car_sedan", Vector3(32.0, 0, 13.0), -1.4], ["tanker", Vector3(-20.5, 0, 6.5), 0.5], ["tanker", Vector3(20.0, 0, -6.0), -0.7]]
const COLUMNS := [Vector3(-13.0, 0, 3.0), Vector3(13.0, 0, 3.0), Vector3(-27.5, 0, -2.0), Vector3(27.5, 0, -2.0), Vector3(-18.0, 0, -8.5), Vector3(18.0, 0, -7.5)]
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
const COLUMN_SCALE := Vector3(1.65, 1.15, 1.65)
const TOPPLE_FRAMES := 30
const TOWER_SIZE := 3.4
const TOWER_REACH := 34.0
const SPLASH_RADIUS := 7.5
const SPLASH_FRAMES := 40
const AIM_CONE := 0.45
const DROP_FRAMES := 40
const DROP_ROOM := 6.0
const NUDGE := 0.7

var main: Node3D
var cars: Array[Dictionary] = []
var columns: Array[Dictionary] = []
var towers: Array[Dictionary] = []

var _spots := []
var _from := Vector3(0, 0, -48)
var _bits: Dictionary


func _ready() -> void:
	_bits = Build.parts("res://assets/city/column.glb")
	for car: Array in CARS:
		var wide := TANKER_SIZE if car[0] == "tanker" else CAR_SIZE
		_spots.append({kind = car[0], pos = car[1], turn = car[2], size = wide, blast = TANKER_BLAST if car[0] == "tanker" else BLAST_RADIUS})
	for spot: Vector3 in COLUMNS:
		_stand("column", _marked(_bits.Column), spot, COLUMN_SCALE, spot.x, COLUMN_SIZE, COLUMN_TALL)
	for roof: Vector3 in main.street.roofs:
		var node: Node3D = main.street.useful("watertower", roof, 11.0)
		add_child(node)
		towers.append({pos = roof + Vector3.UP * 4.5, node = node, size = TOWER_SIZE})
	_fill()


func _exit_tree() -> void:
	for title: String in _bits:
		_bits[title].free()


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
	node.find_child("*Line", true, false).material_override = Build.paint(Color("00a3bd"), true)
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
	var list: Array = (cars + columns).map(func(c: Dictionary) -> Array: return [c.pos, c.size])
	for truck in cars.filter(func(c: Dictionary) -> bool: return c.kind == "tanker"):
		for end: float in TANKER_ENDS:
			list.append([truck.pos + truck.node.basis.z * end, TANKER_WIDE])
	return list


func light(car: Dictionary, fuse := BLAST_FUSE) -> void:
	if car.fuse >= 0 or car.drop > 0:
		return
	car.fuse = fuse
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
			if force >= 1.0:
				_topple(column, aimed(column.pos, way, column.tall + 3.0), "Falling " + column.kind)
	return contact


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
	main.hazards.track_prop("falling", column.node, func(t: int, node: Node3D) -> bool:
		node.basis = Basis(axis, PI / 2.0 * pow(t / float(TOPPLE_FRAMES), 2.2)) * from
		if t < TOPPLE_FRAMES:
			return false
		main.column_falls(column.pos, way, column.tall, title, column.has("lit"))
		return true)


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
			return false
		main.splash(spot, SPLASH_RADIUS)
		return true)
