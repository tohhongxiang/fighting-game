extends Node3D

const Build = preload("res://build.gd")
const CARS := [["car_sedan", Vector3(-10.6, 0, 7.5), 0.35], ["car_taxi", Vector3(10.8, 0, 3.0), -0.25], ["car_hatchback", Vector3(-10.4, 0, -8.5), -0.3], ["car_police", Vector3(10.4, 0, -14.0), 2.9], ["car_stationwagon", Vector3(-24.0, 0, 3.0), 1.2], ["car_sedan", Vector3(24.5, 0, 4.0), -1.4]]
const COLUMNS := [Vector3(-18.5, 0, -3.0), Vector3(18.5, 0, -3.0), Vector3(-18.5, 0, 9.0), Vector3(18.5, 0, 9.0)]
const CAR_SIZE := 1.9
const BLAST_RADIUS := 5.5
const BLAST_FUSE := 24
const SLIDE_FUSE := 48
const COLUMN_SIZE := 1.6
const COLUMN_TALL := 10.0
const TOPPLE_FRAMES := 30
const TOWER_SIZE := 3.4
const SPLASH_RADIUS := 6.0
const SPLASH_FRAMES := 40

var main: Node3D
var cars: Array[Dictionary] = []
var columns: Array[Dictionary] = []
var towers: Array[Dictionary] = []


func _ready() -> void:
	for car: Array in CARS:
		var node: Node3D = main.street.useful(car[0], car[1], 5.2)
		node.rotation.y = car[2]
		add_child(node)
		cars.append({kind = car[0], pos = car[1], node = node, fuse = -1, push = Vector3.ZERO})
	var parts := Build.parts("res://assets/city/column.glb")
	for spot: Vector3 in COLUMNS:
		var node: Node3D = parts.Column.duplicate()
		node.position = spot
		node.get_node("ColumnLine").material_override = Build.paint(Color("00a3bd"), true)
		add_child(node)
		columns.append({kind = "column", pos = spot, node = node})
	parts.Column.free()
	for roof: Vector3 in main.street.roofs:
		var node: Node3D = main.street.useful("watertower", roof, 11.0)
		add_child(node)
		towers.append({pos = roof + Vector3.UP * 4.5, node = node})


func blocks() -> Array:
	return cars.map(func(c: Dictionary) -> Array: return [c.pos, CAR_SIZE]) + columns.map(func(c: Dictionary) -> Array: return [c.pos, COLUMN_SIZE])


func light(car: Dictionary, fuse := BLAST_FUSE) -> void:
	if car.fuse >= 0:
		return
	car.fuse = fuse
	main.hazards.warn_blast(car, BLAST_RADIUS, fuse)


func near(list: Array[Dictionary], at: Vector3, reach: float) -> Array[Dictionary]:
	return list.filter(func(thing: Dictionary) -> bool: return Build.flat(thing.pos - at).length() < reach)


func light_near(center: Vector3, radius: float) -> bool:
	var close := near(cars, center, radius + 1.0)
	for car in close:
		light(car)
	return not close.is_empty()


func burst(center: Vector3, radius: float) -> bool:
	var close := near(cars, center, radius + 1.4)
	for car in close:
		_explode(car, "")
	return not close.is_empty()


func take_car(car: Dictionary) -> Node3D:
	if not car in cars or car.fuse >= 0:
		return null
	cars.erase(car)
	return car.node


func strike(reaches: Callable, way: Vector3, force: float) -> Vector3:
	var contact := Vector3.ZERO
	for car in cars:
		if reaches.call(car.pos, 1.7):
			contact = car.pos + Vector3.UP
			car.push = way * (0.42 + 0.22 * force)
			light(car, SLIDE_FUSE)
	for column in columns.duplicate():
		if reaches.call(column.pos, 1.0):
			contact = column.pos + Vector3.UP * 1.5
			if force >= 1.0:
				_topple(column, way)
	return contact


func shot(from: Vector3, to: Vector3) -> bool:
	for car in cars:
		if main.near_line(car.pos + Vector3.UP * 0.8, from, to, 1.4):
			light(car)
			return true
	for tower in towers.duplicate():
		if main.near_line(tower.pos, from, to, TOWER_SIZE):
			_drop(tower)
			return true
	return false


func shake(center: Vector3, radius: float) -> bool:
	var close := near(columns, center, radius + 1.2)
	for column in close:
		_topple(column, Build.flat(column.pos - center).normalized())
	return not close.is_empty()


func clear_path(from: Vector3, to: Vector3) -> void:
	for car in cars.duplicate():
		if main.near_line(car.pos, from, to, 4.0):
			cars.erase(car)
			main.hazards.toss(car.node, Vector3(0.25 * signf(car.pos.x - to.x), 0.4, -0.1), Vector3(0.1, 0.03, 0.12))


func drop_columns(from: Vector3, to: Vector3) -> void:
	for column in columns.duplicate():
		if main.near_line(column.pos, from, to, 4.0):
			_topple(column, Build.flat(column.pos - Geometry3D.get_closest_point_to_segment(column.pos, from, to)).normalized())


func tick() -> void:
	for car in cars.duplicate():
		if car.fuse < 0:
			continue
		car.fuse -= 1
		if car.push != Vector3.ZERO:
			car.pos = main.clamp_to_street(car.pos + car.push, 1.0)
			car.push *= 0.985
			car.node.rotation.y += 0.09
			if car.fuse % 4 == 0:
				main.hazards.spray("drag_sparks", car.pos, 0.7)
			for target: Dictionary in main.titan.targets():
				if target.part != "body" and target.pos.y < 5.0 and Build.flat(target.pos - car.pos).length() < target.radius + 1.6:
					car.fuse = 0
		car.node.position = car.pos + Vector3.UP * 0.12 * absf(sin(car.fuse * 1.3))
		if car.fuse <= 0:
			_explode(car, "" if car.push != Vector3.ZERO else "Exploding " + car.kind.get_slice("_", 0))


func _explode(car: Dictionary, title: String) -> void:
	if not car in cars:
		return
	cars.erase(car)
	car.fuse = 0
	main.wreck(car.pos, car.node, BLAST_RADIUS, title)


func _topple(column: Dictionary, way: Vector3) -> void:
	columns.erase(column)
	var axis := Vector3.UP.cross(way).normalized()
	main.hazards.warn_rake(column.pos, column.pos + way * (COLUMN_TALL + 1.2), 2.3, TOPPLE_FRAMES, "topple")
	main.sfx.play("crumble")
	main.hazards.track_prop("falling", column.node, func(t: int, node: Node3D) -> bool:
		node.basis = Basis(axis, PI / 2.0 * pow(t / float(TOPPLE_FRAMES), 2.2))
		if t < TOPPLE_FRAMES:
			return false
		main.column_falls(column.pos, way, COLUMN_TALL, "Falling " + column.kind, column.has("lit"))
		return true)


func _drop(tower: Dictionary) -> void:
	towers.erase(tower)
	var from: Vector3 = tower.node.position
	var spot := Vector3(8.5 * signf(from.x), 0, from.z + 4.0)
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
