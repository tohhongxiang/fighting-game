extends Node3D

const Build = preload("res://build.gd")
const Clutter = preload("res://clutter.gd")
const Shrub = preload("res://flora.gd")
const Heaven = preload("res://sky.gd")
const GROUND = preload("res://shaders/ground.gdshader")
const KIT = preload("res://shaders/kit.gdshader")
const ROLES := {streetlight = 2, trafficlight_A = 3, bench = 4}
const CARS := {car_sedan = Color("8aa6b2"), car_taxi = Color("bd9c52"), car_hatchback = Color("8a9f86"), car_police = Color("66798a"), car_stationwagon = Color("a89a80")}

const CITY := "res://assets/city/"
const FRONT := 23.4
const LAMP_HEAD := Vector3(-0.19, 0.84, 0.0)
const CURB := 18.6
const BLOCK := 6.6
const CORNER_Z := -9.0
const LEDGE := Vector3(2.6, 32.5, 13.0)
const HOUSES := ["building_D", "building_F", "building_H", "building_G", "building_C", "building_E", "building_B"]
const SQUARE := [["bush", Vector3(21.5, 0, 9.5), 9.0, 0.0], ["bench", Vector3(23.5, 0, 9.5), 5.2, 1.57], ["streetlight", Vector3(36.0, 0, -5.0), 5.4, 1.57], ["bush", Vector3(36.0, 0, 7.5), 9.0, 0.6], ["streetlight", Vector3(36.0, 0, 9.5), 5.4, 1.57], ["bench", Vector3(35.6, 0, 3.6), 5.2, 1.57], ["bush", Vector3(33.5, 0, -5.5), 8.0, 1.1], ["bush", Vector3(30.0, 0, 16.6), 9.0, 0.3], ["streetlight", Vector3(20.0, 0, 16.6), 5.4, 3.14]]
const FURNITURE := [["streetlight", 5.4, 19.3], ["bush", 5.0, 22.2], ["firehydrant", 4.6, 19.5], ["bench", 5.2, 21.7], ["trash_A", 5.0, 20.4], ["streetlight", 5.4, 19.3], ["trafficlight_A", 6.0, 19.2], ["dumpster", 4.4, 21.8], ["box_A", 5.4, 20.7]]

var main: Node3D
var props: Array[Dictionary] = []
var roofs: Array[Vector3] = []
var walls := {}
var lots: Array[Dictionary] = []
var sky: Heaven

var _paint: StandardMaterial3D
var _furniture: Node3D
var _wall := ShaderMaterial.new()
var _kits := {}
var _sun: DirectionalLight3D
var _env: Environment


func _ready() -> void:
	_paint = Build.paint(Color.WHITE)
	_paint.albedo_texture = load(CITY + "citybits_texture.png")
	_wall.shader = preload("res://shaders/masonry.gdshader")
	_wall.set_shader_parameter("palette", _paint.albedo_texture)
	_light()
	_build()


func _build() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(150, 190)
	sheet.subdivide_width = 149
	sheet.subdivide_depth = 189
	var ground := ShaderMaterial.new()
	ground.shader = GROUND
	Build.add(self, sheet, ground, Vector3(0, 0, -45))
	var town := RandomNumberGenerator.new()
	town.seed = 7
	for side: float in [-1.0, 1.0]:
		for row: Array in [[FRONT, BLOCK, CORNER_Z, -95.0], [FRONT + 11.0, BLOCK * 1.55, CORNER_Z, -95.0], [plaza_front(), BLOCK * 1.15, 36.0, CORNER_Z], [main.PLAZA.end.x + 13.0, BLOCK * 1.6, 40.0, CORNER_Z]]:
			var z: float = row[2]
			var count := 0
			while z > row[3]:
				var tall: float = [1.0, 1.2, 2.6, 3.8][town.randi() % 4]
				if row[0] == FRONT:
					tall = 2.5 if count == 1 else 1.0
				elif row[0] < FRONT + 11.0 or row[0] == plaza_front():
					tall = 1.0
				var near: bool = row[0] == FRONT or row[0] == plaza_front()
				var house := _house(HOUSES[town.randi() % HOUSES.size()], side, row[0], z, row[1] * town.randf_range(0.94, 1.12), tall)
				lots[-1].near = near
				if row[0] == FRONT and count == 1:
					_ledge(Vector3(side * FRONT, 0, z - 5.0), side)
				if row[0] == FRONT and count == 0:
					roofs.append(Vector3(side * (FRONT + 2.6), house.y, z - house.x / 2.0))
				if row[0] == plaza_front() and z > 4.0 and z - house.x <= 4.0:
					roofs.append(Vector3(side * (plaza_front() + 2.6), house.y, z - house.x / 2.0))
				z -= house.x
				count += 1
	for i in 9:
		var tower := _piece(HOUSES[i % HOUSES.size()] + "_withoutBase", Vector3(-52 + i * 13, -1, -112), BLOCK * (1.5 + 0.35 * (i % 3)), _wall)
		tower.scale.y *= 2.2
		add_child(tower)
	var dressing := Clutter.new()
	dressing.street = self
	dressing.lots = lots
	add_child(dressing)


func _fence(rows: Array, wide := 9) -> void:
	var bits := Build.parts(CITY + "street_bits.glb")
	Build.cast(bits.Barrier, Color.BLACK, 1.0)
	for z: float in rows:
		var half := wide if z > 0.0 else 5
		for i in range(-half, half + 1):
			var wall: Node3D = bits.Barrier.duplicate()
			wall.position = Vector3(i * 3.9, 0, z)
			wall.rotation.y = 0.05 * sin(i * 4.0 + z)
			wall.scale.y = 0.62 if z > 0.0 else 1.0
			_furniture.add_child(wall)
			props.append({pos = wall.position, node = wall, barrier = true})
	for title: String in bits:
		bits[title].free()


func furnish() -> void:
	if _furniture:
		_furniture.free()
	_furniture = Node3D.new()
	add_child(_furniture)
	props.clear()
	for side: float in [-1.0, 1.0]:
		for i in 12:
			var kind: Array = FURNITURE[(i * 2 + int(side > 0) * 3) % FURNITURE.size()]
			var spot := Vector3(kind[2] * side, 0.05, -9.0 - i * 3.9)
			_furnish_at(kind[0], spot, kind[1], -side * PI / 2.0)
	for spot: Array in SQUARE:
		for side: float in [-1.0, 1.0]:
			var at := Vector3(spot[1].x * side, 0.05, spot[1].z)
			_furnish_at(spot[0], at, spot[2], side * spot[3])
	_fence([main.STREET.end.y + 1.5, main.STREET.position.y - 1.5])


func _furnish_at(kind: String, at: Vector3, size: float, turn: float) -> void:
	var node := Shrub.potted(props.size(), size * 0.2) if kind == "bush" else _piece(kind, at, size)
	node.position = at
	node.rotation.y = turn
	if kind == "streetlight":
		var lamp := OmniLight3D.new()
		lamp.position = LAMP_HEAD
		lamp.light_color = Color("ffc27a")
		lamp.light_energy = 2.4
		lamp.omni_range = 9.0
		lamp.light_volumetric_fog_energy = 0.6
		node.add_child(lamp)
	_furniture.add_child(node)
	props.append({pos = at, node = node})


func mood(fury: float, dread := 0.0) -> void:
	sky.blend(fury, dread)


func stir(_at: Vector3, _sunk: float) -> void:
	pass


func brim(_at: Vector3, wide: float) -> float:
	return wide


func ripple(_at: Vector3, _strength: float) -> void:
	pass


func crush(center: Vector3, radius: float) -> void:
	for prop: Dictionary in props.duplicate():
		var away: Vector3 = Build.flat(prop.pos - center)
		if away.length() > radius + 1.0 or prop.has("barrier") and main.titan.fallen == 0:
			continue
		props.erase(prop)
		var way: Vector3 = away.normalized() * randf_range(0.12, 0.3) + Vector3.UP * randf_range(0.3, 0.55)
		var spin := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.25
		main.hazards.toss(prop.node, way, spin)


func useful(kind: String, spot: Vector3, size: float) -> Node3D:
	var node := _piece(kind, spot, size)
	var skin := Build.shade(KIT, {palette = _paint.albedo_texture, role = 1, siren = kind == "car_police", body = CARS.get(kind, Color("8c9aa0")), react = Build.ACT * 0.25})
	skin.next_pass = Build.cue(Color("00a3bd"), 0.012)
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = skin
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return node


func _house(kind: String, side: float, front: float, z: float, size: float, tall: float) -> Vector2:
	var node := _piece(kind + "_withoutBase", Vector3.ZERO, size, _wall)
	var box: AABB = node.find_children("*", "MeshInstance3D", true, false)[0].get_aabb()
	node.scale.y *= tall
	node.rotation.y = -side * PI / 2.0
	node.position = Vector3(side * (front + box.end.z * size), -0.1 * size, z - box.size.x * size / 2.0)
	add_child(node)
	lots.append({node = node, kind = kind[9], size = size, tall = tall, near = false})
	return Vector2(box.size.x * size + 0.35, (box.end.y * tall - 0.1) * size)


func front(z: float) -> float:
	return FRONT if z < CORNER_Z else plaza_front()


func plaza_front() -> float:
	return main.PLAZA.end.x + 1.6


func _ledge(foot: Vector3, side: float) -> void:
	walls[side] = foot
	var skin := Build.stone(Color("a39a8a"))
	skin.next_pass = Build.paint(Color.WHITE, false, Build.INK, 0.06).next_pass
	for part: Array in [[0.55, 1.0], [-0.35, 0.72]]:
		Build.add(self, Build.box(Vector3(LEDGE.x * part[1], 0.9, LEDGE.z)), skin, foot + Vector3(-side * LEDGE.x * part[1] * 0.5, LEDGE.y + part[0], 0))


func _piece(kind: String, spot: Vector3, size: float, paint: Material = _paint) -> Node3D:
	var node: Node3D = load(CITY + kind + ".gltf").instantiate()
	node.position = spot
	node.scale = Vector3.ONE * size
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _kit(kind) if paint == _paint else paint
		if paint == _wall:
			mesh.layers = Build.WORLD | Build.WALLS
			mesh.set_instance_shader_parameter("bay", 0.0 if kind[9] in "BD" else 0.2)
	return node


func _kit(kind: String) -> ShaderMaterial:
	var role: int = ROLES.get(kind, 0)
	if not _kits.has(role):
		_kits[role] = Build.shade(KIT, {palette = _paint.albedo_texture, role = role})
	return _kits[role]


func _light() -> void:
	sky = Heaven.new(main.stage.title)
	add_child(sky)
	_env = sky.env
	_sun = sky.sun
