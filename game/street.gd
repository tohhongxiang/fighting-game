extends Node3D

const Build = preload("res://build.gd")
const GROUND = preload("res://shaders/ground.gdshader")

const CITY := "res://assets/city/"
const HAZE := Color("8d94ab")
const FRONT := 23.4
const CURB := 18.6
const WATER_LAYER := 4
const BLOCK := 6.6
const CORNER_Z := -9.0
const LEDGE := Vector3(2.6, 32.5, 13.0)
const CAMERA_WAY := Vector3(0, -0.35, -0.94)
const BEAMS := [Vector3(-12, -30, 5), Vector3(-3, -36, 9), Vector3(9, -28, 4), Vector3(16, -40, 8), Vector3(-20, -48, 7), Vector3(4, -58, 12)]
const HOUSES := ["building_D", "building_F", "building_H", "building_G", "building_C", "building_E", "building_B"]
const SQUARE := [["bush", Vector3(21.5, 0, 9.5), 9.0, 0.0], ["bench", Vector3(23.5, 0, 9.5), 5.2, 1.57], ["streetlight", Vector3(36.0, 0, -5.0), 5.4, 1.57], ["bush", Vector3(36.0, 0, 7.5), 9.0, 0.6], ["streetlight", Vector3(36.0, 0, 9.5), 5.4, 1.57], ["bench", Vector3(35.6, 0, 3.6), 5.2, 1.57], ["bush", Vector3(33.5, 0, -5.5), 8.0, 1.1], ["bush", Vector3(30.0, 0, 16.6), 9.0, 0.3], ["streetlight", Vector3(20.0, 0, 16.6), 5.4, 3.14]]
const FURNITURE := [["streetlight", 5.4, 19.3], ["bush", 5.0, 22.2], ["firehydrant", 4.6, 19.5], ["bench", 5.2, 21.7], ["trash_A", 5.0, 20.4], ["streetlight", 5.4, 19.3], ["trafficlight_A", 6.0, 19.2], ["dumpster", 4.4, 21.8], ["box_A", 5.4, 20.7]]

var main: Node3D
var props: Array[Dictionary] = []
var roofs: Array[Vector3] = []
var walls := {}

var _paint: StandardMaterial3D
var _furniture: Node3D
var _wall := ShaderMaterial.new()
var _sun: DirectionalLight3D
var _beam := ShaderMaterial.new()
var _stage: DirectionalLight3D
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
	var ground := ShaderMaterial.new()
	ground.shader = GROUND
	Build.add(self, sheet, ground, Vector3(0, 0, -45))
	var town := RandomNumberGenerator.new()
	town.seed = 7
	for side: float in [-1.0, 1.0]:
		Build.add(self, Build.box(Vector3(0.35, 0.34, 190)), Build.paint(Color("aab0c0")), Vector3(CURB * side, 0.02, -45))
		for row: Array in [[FRONT, BLOCK, CORNER_Z, -95.0], [FRONT + 11.0, BLOCK * 1.55, CORNER_Z, -95.0], [plaza_front(), BLOCK * 1.15, 36.0, CORNER_Z], [main.PLAZA.end.x + 13.0, BLOCK * 1.6, 40.0, CORNER_Z]]:
			var z: float = row[2]
			var count := 0
			while z > row[3]:
				var tall: float = [1.0, 1.2, 2.6, 3.8][town.randi() % 4]
				if row[0] == FRONT:
					tall = 2.5 if count == 1 else 1.0
				elif row[0] < FRONT + 11.0 or row[0] == plaza_front():
					tall = 1.0
				var house := _house(HOUSES[town.randi() % HOUSES.size()], side, row[0], z, row[1] * town.randf_range(0.94, 1.12), tall)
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


func _fence(rows: Array, wide := 9) -> void:
	var bits := Build.parts(CITY + "street_bits.glb")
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
			var node := _piece(kind[0], spot, kind[1])
			node.rotation.y = -side * PI / 2.0
			_furniture.add_child(node)
			props.append({pos = spot, node = node})
	for spot: Array in SQUARE:
		for side: float in [-1.0, 1.0]:
			var at := Vector3(spot[1].x * side, 0.05, spot[1].z)
			var node := _piece(spot[0], at, spot[2])
			node.rotation.y = side * spot[3]
			_furniture.add_child(node)
			props.append({pos = at, node = node})
	_fence([main.STREET.end.y + 1.5, main.STREET.position.y - 1.5])


func mood(fury: float) -> void:
	_sun.light_color = Color("ffdfb0").lerp(Color("ff9a4a"), fury)
	_beam.set_shader_parameter("tint", _sun.light_color)
	_env.ambient_light_energy = lerpf(0.36, 0.24, fury)
	_env.volumetric_fog_density = lerpf(0.011, 0.017, fury)


func stir(_at: Vector3, _sunk: float) -> void:
	pass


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
	var skin := Build.paint(Color("b9e6f2"), false, Color("00a3bd"), 0.012)
	skin.albedo_texture = _paint.albedo_texture
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = skin
	return node


func _house(kind: String, side: float, front: float, z: float, size: float, tall: float) -> Vector2:
	var node := _piece(kind + "_withoutBase", Vector3.ZERO, size, _wall)
	var box: AABB = node.find_children("*", "MeshInstance3D", true, false)[0].get_aabb()
	node.scale.y *= tall
	node.rotation.y = -side * PI / 2.0
	node.position = Vector3(side * (front + box.end.z * size), -0.1 * size, z - box.size.x * size / 2.0)
	add_child(node)
	return Vector2(box.size.x * size + 0.35, (box.end.y * tall - 0.1) * size)


func front(z: float) -> float:
	return FRONT if z < CORNER_Z else plaza_front()


func plaza_front() -> float:
	return main.PLAZA.end.x + 1.6


func _ledge(foot: Vector3, side: float) -> void:
	walls[side] = foot
	for part: Array in [[0.55, 1.0], [-0.35, 0.72]]:
		Build.add(self, Build.box(Vector3(LEDGE.x * part[1], 0.9, LEDGE.z)), Build.paint(Color("a39a8a"), false, Build.INK, 0.06), foot + Vector3(-side * LEDGE.x * part[1] * 0.5, LEDGE.y + part[0], 0))


func _piece(kind: String, spot: Vector3, size: float, paint: Material = _paint) -> Node3D:
	var node: Node3D = load(CITY + kind + ".gltf").instantiate()
	node.position = spot
	node.scale = Vector3.ONE * size
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = paint
	return node


func _light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = HAZE
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b9c4ea")
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = HAZE
	env.fog_depth_begin = 34.0
	env.fog_depth_end = 125.0
	env.fog_density = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.ssao_enabled = true
	env.ssao_radius = 3.2
	env.ssao_intensity = 4.5
	env.ssao_power = 1.7
	env.ssao_light_affect = 0.45
	env.volumetric_fog_enabled = true
	env.volumetric_fog_albedo = Color("e8e4e0")
	env.volumetric_fog_anisotropy = 0.25
	env.volumetric_fog_length = 110.0
	env.volumetric_fog_ambient_inject = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.15
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	_env = env
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-43, -150, 0)
	_sun.light_energy = 2.6
	_sun.light_angular_distance = 0.7
	_sun.light_volumetric_fog_energy = 2.2
	_sun.shadow_enabled = true
	_sun.shadow_blur = 1.0
	_sun.directional_shadow_max_distance = 120.0
	add_child(_sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-38, 18, 0)
	fill.light_color = Color("c9d6ff")
	fill.light_energy = 0.3
	fill.light_volumetric_fog_energy = 0.0
	add_child(fill)
	_stage = fill.duplicate()
	_stage.light_color = Color("fff0dc")
	_stage.light_energy = 0.75
	_stage.light_cull_mask = 2
	add_child(_stage)
	_beam.shader = preload("res://shaders/beam.gdshader")
	var up := _sun.basis.z
	var side := up.cross(CAMERA_WAY).normalized()
	for beam: Vector3 in BEAMS:
		var sheet := QuadMesh.new()
		sheet.size = Vector2(beam.z, 64)
		Build.add(self, sheet, _beam, Vector3(beam.x, 8, beam.y)).basis = Basis(side, up, side.cross(up))
	mood(0.0)
