extends "res://street.gd"

const MIST := Color("44575f")
const DUSK := Color("2c2d3d")
const WATER_Z := -5.9
const SIDE := 23.0
const TREES := [[Vector3(-27, 0, -13), 1.7], [Vector3(27, 0, -15), 1.6], [Vector3(-19, 0, -31), 2.2], [Vector3(20, 0, -34), 2.4], [Vector3(-5, 0, -47), 2.6], [Vector3(-33, 0, -44), 2.8], [Vector3(34, 0, -49), 3.0], [Vector3(9, 0, -62), 3.2], [Vector3(-17, 0, -66), 3.3], [Vector3(29, 0, -25), 1.9]]
const DROWNED := [["building_D", Vector3(-31, -5.0, -36), 9.0, 0.5], ["building_G", Vector3(32, -6.0, -38), 9.5, -0.4], ["building_H", Vector3(-10, -7.5, -56), 10.0, 0.2], ["building_C", Vector3(16, -6.5, -52), 10.0, -0.3], ["building_F", Vector3(0, -3.0, -78), 13.0, 0.0], ["building_E", Vector3(-30, -3.0, -76), 13.0, 0.3], ["building_B", Vector3(32, -3.0, -80), 14.0, -0.2]]
const LILIES := [Vector3(-17, 0.12, -9), Vector3(-14.5, 0.12, -7.6), Vector3(16, 0.12, -8), Vector3(19, 0.12, -11), Vector3(-20, 0.12, -14), Vector3(13, 0.12, -23), Vector3(-12, 0.12, -25), Vector3(21, 0.12, -20)]
const GROWTH := [["bush", 8.0], ["bench", 5.0], ["bush", 9.0], ["streetlight", 5.4], ["trash_A", 5.0], ["bush", 7.5]]

var _plants: Dictionary
var _pond: ShaderMaterial


func _build() -> void:
	_env.background_color = MIST
	_env.fog_light_color = MIST
	_env.fog_depth_begin = 46.0
	_env.fog_depth_end = 118.0
	_env.ambient_light_color = Color("86b0c4")
	_sheet(preload("res://shaders/mud.gdshader"), Vector2(150, 60), Vector3(0, 0, 24.0 + WATER_Z + 6.0))
	_pond = _sheet(preload("res://shaders/pond.gdshader"), Vector2(190, 130), Vector3(0, 0.02, WATER_Z - 65.0))
	_plants = Build.parts("res://assets/hydra/suburb.glb")
	for title: String in _plants:
		for mesh: MeshInstance3D in _plants[title].get_children():
			if mesh.name.ends_with("Skin"):
				mesh.material_override.disable_fog = false
				mesh.material_override.roughness = 1.0
	_sun.light_volumetric_fog_energy = 1.3
	_sun.light_energy = 2.0
	_stage.light_energy = 0.5
	var edge := _stage.duplicate()
	edge.light_color = Color("9fe6ff")
	edge.light_energy = 1.5
	edge.rotation_degrees = Vector3(-24, 152, 0)
	add_child(edge)
	for i in 12:
		Build.add(self, Build.box(Vector3(3.9, 0.55, 0.9)), Build.paint(Color("9aa19c")), Vector3(-21.5 + i * 3.92, 0.08, WATER_Z + 0.06 * sin(i * 5.0)), Vector3(0.05 * sin(i * 3.1), 0.03 * sin(i * 7.0), 0.03 * cos(i * 4.0)))
	var town := RandomNumberGenerator.new()
	town.seed = 12
	for side: float in [-1.0, 1.0]:
		for row: Array in [[SIDE, 7.4, 30.0, -10.0], [SIDE + 13.0, 11.0, 34.0, -24.0]]:
			var z: float = row[2]
			while z > row[3]:
				z -= _house(HOUSES[town.randi() % HOUSES.size()], side, row[0], z, row[1] * town.randf_range(0.94, 1.1), 1.0).x
	for spot: Array in DROWNED:
		var house := _piece(spot[0] + "_withoutBase", spot[1], spot[2], _wall)
		house.rotation = Vector3(0.05 * sin(spot[1].x), spot[3], 0.07 * cos(spot[1].z))
		add_child(house)
	for spot: Array in TREES:
		_plant("Tree", spot[0], spot[1], spot[0].x, self)
	for i in LILIES.size():
		_plant("Lily", LILIES[i], 1.5 + 0.5 * sin(i * 2.0), i * 1.7, self)
	for i in 15:
		var x := -23.0 + i * 3.3
		_plant("Reeds", Vector3(x, 0, WATER_Z - 0.5 - 0.9 * absf(sin(i * 2.3))), 0.55 + 0.25 * absf(cos(i * 1.7)), i * 1.3, self)


func _exit_tree() -> void:
	for title: String in _plants:
		_plants[title].free()


func tree() -> Node3D:
	return _plants.Tree.duplicate()


func tank() -> Node3D:
	return _plants.Tank.duplicate()


func stir(at: Vector3, sunk: float) -> void:
	_pond.set_shader_parameter("beast", Vector3(at.x, 1.0 - clampf(sunk / 8.0, 0.0, 1.0), at.z))


func _sheet(shader: Shader, size: Vector2, at: Vector3) -> ShaderMaterial:
	var sheet := PlaneMesh.new()
	sheet.size = size
	var paint := ShaderMaterial.new()
	paint.shader = shader
	Build.add(self, sheet, paint, at)
	return paint


func _plant(kind: String, at: Vector3, size: float, turn: float, parent: Node3D) -> Node3D:
	var node: Node3D = _plants[kind].duplicate()
	node.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at)
	parent.add_child(node)
	for line in node.get_children():
		if line.name.ends_with("Line"):
			line.visible = false
	return node


func furnish() -> void:
	if _furniture:
		_furniture.free()
	_furniture = Node3D.new()
	add_child(_furniture)
	props.clear()
	for side: float in [-1.0, 1.0]:
		for i in GROWTH.size():
			var at := Vector3((21.9 - 0.3 * (i % 2)) * side, 0.03, 12.0 - i * 2.9)
			var node := _piece(GROWTH[i][0], at, GROWTH[i][1])
			node.rotation.y = -side * PI / 2.0
			_furniture.add_child(node)
			props.append({pos = at, node = node})
	_fence([main.stage.ground[0].end.y + 1.5], 7)


func front(_z: float) -> float:
	return SIDE


func plaza_front() -> float:
	return SIDE


func mood(fury: float) -> void:
	_sun.light_color = Color("f3f1de").lerp(Color("e6a08c"), fury)
	_sun.light_energy = lerpf(1.65, 1.0, fury)
	_env.background_color = MIST.lerp(DUSK, fury)
	_env.fog_light_color = _env.background_color
	_env.ambient_light_color = Color("86b0c4").lerp(Color("7b7fb4"), fury)
	_beam.set_shader_parameter("tint", _sun.light_color * lerpf(0.45, 0.4, fury))
	_env.ambient_light_energy = lerpf(0.34, 0.24, fury)
	_env.volumetric_fog_density = lerpf(0.004, 0.0045, fury)
