extends "res://street.gd"

const FACADE = preload("res://shaders/facade.gdshader")
const SKY := Color("b4c4d2")
const STORM := Color("56606c")
const SIDE := 29.5
const EDGE_Z := -11.2
const SIDES := [[34.0, 13.0, 30.0], [20.5, 11.0, 46.0], [9.0, 14.0, 38.0], [-5.5, 12.0, 58.0], [-18.0, 14.0, 42.0], [-33.0, 13.0, 66.0]]
const BACK := [[-27.0, -54.0, 15.0, 34.0], [-9.5, -66.0, 13.0, 26.0], [12.0, -62.0, 15.0, 40.0], [31.0, -52.0, 14.0, 30.0], [-48.0, -72.0, 20.0, 90.0], [48.0, -76.0, 22.0, 84.0], [-6.0, -92.0, 20.0, 104.0], [19.0, -96.0, 18.0, 92.0]]
const PEOPLE := [[Vector3(-22.5, 0, -14.5), 0, 0.6], [Vector3(-20.8, 0, -15.6), 1, 0.9], [Vector3(-24.4, 0, -16.6), 2, 0.2], [Vector3(16.6, 0, -14.4), 2, -0.5], [Vector3(24.0, 0, -13.6), 1, -0.8], [Vector3(28.1, 0, 3.0), 0, -1.5], [Vector3(-28.2, 0, 7.5), 2, 1.5], [Vector3(-27.9, 0, -5.0), 1, 1.2], [Vector3(28.0, 0, 13.0), 1, -1.4], [Vector3(-12.0, 0, 20.4), 0, 3.0], [Vector3(13.0, 0, 20.6), 2, 3.3]]

var _bits: Dictionary
var _facades: Array[ShaderMaterial] = []


func _build() -> void:
	_env.fog_depth_begin = 60.0
	_env.fog_depth_end = 210.0
	_sun.light_volumetric_fog_energy = 1.1
	_sun.rotation_degrees = Vector3(-38, -128, 0)
	_stage.light_energy = 0.7
	var edge := _stage.duplicate()
	edge.light_color = Color("cfe4ff")
	edge.light_energy = 1.7
	edge.rotation_degrees = Vector3(-22, 160, 0)
	add_child(edge)
	_bits = Build.parts("res://assets/medusa/terrace.glb")
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(170, 150)
	var floor_ := ShaderMaterial.new()
	floor_.shader = preload("res://shaders/paving.gdshader")
	Build.add(self, sheet, floor_, Vector3(0, 0, -30))
	for side: float in [-1.0, 1.0]:
		for row: Array in SIDES:
			_tower(Vector3(side * (SIDE + 7.0), 0, row[0] - row[1] * 0.5), Vector3(14.0, row[2] * (1.0 if side > 0.0 else 1.12), row[1]))
	for row: Array in BACK:
		_tower(Vector3(row[0], 0, row[1]), Vector3(row[2], row[3], 14.0))
	var kerb := Build.stone(Color("a4a9ae"))
	for i in 14:
		var x := -26.0 + i * 4.0
		var broken := absf(x) < 13.0
		Build.add(self, Build.box(Vector3(3.8, 0.5 if broken else 1.3, 1.0)), kerb, Vector3(x, 0.12 if broken else 0.6, EDGE_Z + 0.08 * sin(i * 3.0)), Vector3(0.05 * sin(i * 2.0), 0.05 * sin(i * 5.0), 0.05 * cos(i * 3.0)))
		if not broken:
			var bush := _piece("bush", Vector3(x, 1.1, EDGE_Z), 8.0)
			add_child(bush)
	_put("Fountain", Vector3(-20.0, 0, -35.0), 1.0, 0.0)
	_put("Tram", Vector3(18.0, 0, -34.0), 1.0, 0.35)
	for row: Array in PEOPLE:
		_put("Person%d" % row[1], row[0], 1.25, row[2])


func _exit_tree() -> void:
	for title: String in _bits:
		_bits[title].free()


func bit(title: String) -> Node3D:
	return _bits[title].duplicate()


func _put(title: String, at: Vector3, size: float, turn: float) -> void:
	var node := bit(title)
	node.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at)
	add_child(node)
	stony(node, Color("a9adb0"))


static func stony(node: Node3D, tint: Color) -> void:
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mesh.name.ends_with("Line"):
			mesh.visible = false
		else:
			mesh.material_override = Build.stone(tint)


func _tower(at: Vector3, size: Vector3) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = FACADE
	paint.set_shader_parameter("seed", _facades.size() * 1.7)
	paint.set_shader_parameter("tint", Color("8c9cab").lerp(Color("a7aeb6"), fmod(_facades.size() * 0.37, 1.0)))
	_facades.append(paint)
	for step: Array in [[1.0, 1.0], [0.72, 1.16]]:
		var solid := ArrayMesh.new()
		solid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Build.box(size * Vector3(step[0], step[1], step[0])).get_mesh_arrays())
		Build.add(self, solid, paint, at + Vector3.UP * size.y * step[1] * 0.5)


func furnish() -> void:
	if _furniture:
		_furniture.free()
	_furniture = Node3D.new()
	add_child(_furniture)
	props.clear()
	for side: float in [-1.0, 1.0]:
		for i in 7:
			var kind: Array = [["bush", 8.0], ["bench", 5.2], ["streetlight", 5.4]][i % 3]
			_furnish(kind[0], Vector3(28.4 * side, 0.03, 15.0 - i * 3.9), kind[1], -side * PI / 2.0)
	for i in 15:
		_furnish(["bush", "bush", "bench"][i % 3], Vector3(-28.0 + i * 4.0, 0.03, main.stage.ground[0].end.y + 1.5), [8.5, 7.5, 5.2][i % 3], PI)


func _furnish(kind: String, at: Vector3, size: float, turn: float) -> void:
	var node := _piece(kind, at, size)
	node.rotation.y = turn
	_furniture.add_child(node)
	props.append({pos = at, node = node})


func front(_z: float) -> float:
	return SIDE


func plaza_front() -> float:
	return SIDE


func mood(fury: float) -> void:
	_sun.light_color = Color("fff1dc").lerp(Color("ffc98a"), fury)
	_sun.light_energy = lerpf(2.3, 1.3, fury)
	_env.background_color = SKY.lerp(STORM, fury)
	_env.fog_light_color = _env.background_color
	_env.ambient_light_color = Color("b4c6dc").lerp(Color("8f9cc0"), fury)
	_env.ambient_light_energy = lerpf(0.55, 0.36, fury)
	_env.volumetric_fog_density = lerpf(0.002, 0.005, fury)
	_beam.set_shader_parameter("tint", _sun.light_color * lerpf(0.4, 0.55, fury))
	for paint in _facades:
		paint.set_shader_parameter("dusk", fury)
		paint.set_shader_parameter("sky", Color("dbe5ee").lerp(Color("98a0b4"), fury))
