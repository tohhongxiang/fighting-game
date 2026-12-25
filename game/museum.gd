extends "res://street.gd"

const MARBLE = preload("res://shaders/marble.gdshader")
const FLOOR = preload("res://shaders/hall.gdshader")
const PANE = preload("res://shaders/pane.gdshader")
const DAY := Color("a6a8b4")
const DUSK := Color("4b4656")
const BACK := -34.0
const SIDE := 37.0
const BAY := 12.0
const STAND := 28.5
const EDGES := Rect2(-27, -21, 54, 39)
const SHOWN := [["Spearman", Vector3(-31.5, 0, -14), 1.9, 0.9], ["Dancer", Vector3(31.5, 0, -13), 1.9, -0.9], ["Dancer", Vector3(-31.5, 0, 6), 1.7, 1.4], ["Spearman", Vector3(31.5, 0, 7), 1.7, -1.4], ["Spearman", Vector3(-12, 0, -28.5), 2.3, 0.1], ["Dancer", Vector3(12, 0, -28.5), 2.3, -0.1], ["Bench", Vector3(-31.0, 0, -4), 1.2, 1.57], ["Bench", Vector3(31.0, 0, -3), 1.2, 1.57], ["Amphora", Vector3(-32, 0, 14), 1.3, 0.0], ["Amphora", Vector3(32, 0, 15), 1.3, 0.0]]

var paint := ShaderMaterial.new()

var _bits := {}
var _floor := ShaderMaterial.new()
var _pane := ShaderMaterial.new()
var _roof := Node3D.new()


func _build() -> void:
	paint.shader = MARBLE
	_pane.shader = PANE
	_floor.shader = FLOOR
	_floor.set_shader_parameter("low", EDGES.position)
	_floor.set_shader_parameter("high", EDGES.end)
	var scene: Node = load("res://assets/minotaur/hall.glb").instantiate()
	for part in scene.get_children():
		scene.remove_child(part)
		part.owner = null
		part.material_override = paint
		_bits[String(part.name)] = part
	scene.free()
	_env.fog_depth_begin = 48.0
	_env.fog_depth_end = 120.0
	_env.fog_density = 0.55
	_stage.light_energy = 0.9
	var edge := _stage.duplicate()
	edge.light_color = Color("dfe4ff")
	edge.light_energy = 1.1
	edge.rotation_degrees = Vector3(-24, 152, 0)
	add_child(edge)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(SIDE * 2.0 + 4.0, 100)
	Build.add(self, sheet, _floor, Vector3(0, 0, BACK + 48.0))
	for i in 6:
		_bay(Vector3((i - 2.5) * BAY, 0, BACK), 0.0)
	for side: float in [-1.0, 1.0]:
		for i in 5:
			_bay(Vector3(SIDE * side, 0, BACK + BAY * (i + 0.5)), -side * PI / 2.0)
		for i in 5:
			piece("Column", Vector3((SIDE - 3.4) * side, 0, BACK + 5.0 + BAY * i), 1.0, 0.0)
	for i in 5:
		piece("Column", Vector3((i - 2.0) * BAY, 0, BACK + 3.4), 1.0, 0.0)
	Build.add(self, Build.box(Vector3(SIDE * 2.0, 2.4, 5.0)), paint_stone(), Vector3(0, 23.6, BACK + 2.6))
	for side: float in [-1.0, 1.0]:
		Build.add(self, Build.box(Vector3(5.0, 2.4, BAY * 5.0)), paint_stone(), Vector3((SIDE - 2.6) * side, 23.6, BACK + BAY * 2.5))
	add_child(_roof)
	var roof := Build.add(_roof, Build.box(Vector3(SIDE * 2.0, 1.0, 100)), paint_stone(), Vector3(0, 30.6, BACK + 48.0))
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 9:
		for along: float in [0.0, 1.0]:
			var beam := Build.add(_roof, Build.box(Vector3(lerpf(SIDE * 2.0, 1.1, along), 1.4, lerpf(1.1, 100.0, along))), paint_stone(), Vector3((i - 4.0) * 9.0 * along, 29.6, (BACK + 6.0 + i * 9.0) * (1.0 - along) + (BACK + 48.0) * along))
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for spot: Array in SHOWN:
		piece(spot[0], spot[1], spot[2], spot[3])


func paint_stone() -> Material:
	return Build.stone(Color("b4b2ae"))


func _bay(at: Vector3, turn: float) -> void:
	piece("Window", at, 1.0, turn)
	piece("Glass", at, 1.0, turn).material_override = _pane


func piece(title: String, at: Vector3, size: float, turn: float) -> MeshInstance3D:
	var node: MeshInstance3D = copy(title)
	node.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at)
	add_child(node)
	return node


func copy(title: String) -> MeshInstance3D:
	return _bits[title].duplicate()


func _exit_tree() -> void:
	for title: String in _bits:
		_bits[title].free()


func furnish() -> void:
	if _furniture:
		_furniture.free()
	_furniture = Node3D.new()
	add_child(_furniture)
	props.clear()
	var rows := []
	for i in 14:
		rows.append([Vector3(-25.4 + 3.9 * i, 0, EDGES.end.y + 1.0), 0.0])
	for i in 14:
		rows.append([Vector3(-25.4 + 3.9 * i, 0, EDGES.position.y - 1.2), 0.0])
	for side: float in [-1.0, 1.0]:
		for i in 10:
			rows.append([Vector3(STAND * side, 0, EDGES.position.y + 1.8 + 3.9 * i), PI / 2.0])
	for row: Array in rows:
		var node := copy("Rope")
		node.position = row[0]
		node.rotation.y = row[1]
		_furniture.add_child(node)
		props.append({pos = row[0], node = node, barrier = true})


func front(_z: float) -> float:
	return STAND


func plaza_front() -> float:
	return STAND


func mood(fury: float) -> void:
	_roof.visible = main._camera.position.y < 28.0
	_sun.light_color = Color("fff1dc").lerp(Color("e0bda9"), fury)
	_sun.light_energy = lerpf(1.5, 1.25, fury)
	_env.background_color = DAY.lerp(DUSK, fury)
	_env.fog_light_color = _env.background_color
	_env.ambient_light_color = Color("b9bfd8").lerp(Color("8481ac"), fury)
	_env.ambient_light_energy = lerpf(0.3, 0.22, fury)
	_env.volumetric_fog_density = lerpf(0.006, 0.012, fury)
	_beam.set_shader_parameter("tint", _sun.light_color)
	_beam.set_shader_parameter("strength", lerpf(0.13, 0.2, fury))
	_pane.set_shader_parameter("sky", Color("dfe8ff").lerp(Color("d2b3a4"), fury))
	_pane.set_shader_parameter("power", lerpf(0.95, 1.1, fury))
	_floor.set_shader_parameter("fury", fury)
