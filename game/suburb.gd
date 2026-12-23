extends "res://street.gd"

const Particles = preload("res://particles.gd")
const RIPPLES := 12
const WAKE_EVERY := 9
const CALM_EVERY := 80
const BED := -6.5
const HOLE := Vector3(0, 7.4, -1.0)
const HOLE_SIZE := 2.9
const MIST := Color("44575f")
const DUSK := Color("2c2d3d")
const WATER_Z := -5.9
const SIDE := 30.0
const KERB := 16
const TREES := [[Vector3(-34, 0, -15), 1.7], [Vector3(34, 0, -17), 1.6], [Vector3(-19, 0, -31), 2.2], [Vector3(20, 0, -34), 2.4], [Vector3(-5, 0, -47), 2.6], [Vector3(-33, 0, -44), 2.8], [Vector3(34, 0, -49), 3.0], [Vector3(9, 0, -62), 3.2], [Vector3(-17, 0, -66), 3.3], [Vector3(29, 0, -25), 1.9]]
const DROWNED := [["building_D", Vector3(-31, -5.0, -36), 9.0, 0.5], ["building_G", Vector3(32, -6.0, -38), 9.5, -0.4], ["building_H", Vector3(-10, -7.5, -56), 10.0, 0.2], ["building_C", Vector3(16, -6.5, -52), 10.0, -0.3], ["building_F", Vector3(0, -3.0, -78), 13.0, 0.0], ["building_E", Vector3(-30, -3.0, -76), 13.0, 0.3], ["building_B", Vector3(32, -3.0, -80), 14.0, -0.2]]
const LILIES := [Vector3(-17, 0.12, -9), Vector3(-14.5, 0.12, -7.6), Vector3(16, 0.12, -8), Vector3(19, 0.12, -11), Vector3(-20, 0.12, -14), Vector3(13, 0.12, -23), Vector3(-12, 0.12, -25), Vector3(21, 0.12, -20)]
const GROWTH := [["bush", 8.0], ["bench", 5.0], ["bush", 9.0], ["streetlight", 5.4], ["trash_A", 5.0], ["bush", 7.5]]

var _plants: Dictionary
var _pond: ShaderMaterial
var _ripples := PackedVector4Array()
var _next := 0
var _clock := 0
var _last := Vector3.INF
var _moved := 0.0
var _wash := Particles.make("wash")
var _pour := Particles.make("pour")


func _build() -> void:
	_env.fog_depth_begin = 46.0
	_env.fog_depth_end = 118.0
	_sheet(preload("res://shaders/mud.gdshader"), Vector2(150, 60), Vector3(0, 0, 24.0 + WATER_Z + 6.0))
	_pond = _sheet(preload("res://shaders/pond.gdshader"), Vector2(190, 130), Vector3(0, 0.02, WATER_Z - 65.0), Vector2i(210, 150))
	_ripples.resize(RIPPLES)
	var bed := PlaneMesh.new()
	bed.size = Vector2(190, 130)
	Build.add(self, bed, Build.paint(Color("5b6a52")), Vector3(0, BED, WATER_Z - 65.0))
	Build.add(self, Build.box(Vector3(190, -BED, 0.4)), Build.paint(Color("6d756f")), Vector3(0, BED * 0.5, WATER_Z + 0.2))
	var mirror := ReflectionProbe.new()
	mirror.position = Vector3(0, 6, -40)
	mirror.size = Vector3(200, 80, 160)
	mirror.max_distance = 110.0
	mirror.reflection_mask = WATER_LAYER
	mirror.cull_mask = 1
	mirror.update_mode = ReflectionProbe.UPDATE_ALWAYS
	add_child(mirror)
	for spray: GPUParticles3D in [_wash, _pour]:
		spray.emitting = false
		add_child(spray)
	_plants = Build.parts("res://assets/hydra/suburb.glb")
	for title: String in _plants:
		for mesh: MeshInstance3D in _plants[title].get_children():
			if mesh.name.ends_with("Skin"):
				mesh.material_override.disable_fog = false
				mesh.material_override.roughness = 1.0
	_sun.light_volumetric_fog_energy = 1.3
	_stage.light_energy = 0.5
	var edge := _stage.duplicate()
	edge.light_color = Color("9fe6ff")
	edge.light_energy = 1.5
	edge.rotation_degrees = Vector3(-24, 152, 0)
	add_child(edge)
	for i in KERB:
		Build.add(self, Build.box(Vector3(3.86, 2.3, 1.1)), Build.stone(Color("9aa19c")), Vector3(-29.4 + i * 3.92, 0.19 + 0.04 * sin(i * 2.3), WATER_Z - 0.12 + 0.05 * sin(i * 5.0)), Vector3(0.04 * sin(i * 3.1), 0.03 * sin(i * 7.0), 0.025 * cos(i * 4.0)))
	var town := RandomNumberGenerator.new()
	town.seed = 12
	for side: float in [-1.0, 1.0]:
		for row: Array in [[SIDE, 7.4, 36.0, -10.0], [SIDE + 13.0, 11.0, 40.0, -24.0]]:
			var z: float = row[2]
			while z > row[3]:
				z -= _house(HOUSES[town.randi() % HOUSES.size()], side, row[0], z, row[1] * town.randf_range(0.94, 1.1), 1.0).x
	for side: float in [-1.0, 1.0]:
		_breach(Vector3(SIDE * side, HOLE.y, HOLE.z), side)
	for spot: Array in DROWNED:
		var house := _piece(spot[0] + "_withoutBase", spot[1], spot[2], _wall)
		house.rotation = Vector3(0.05 * sin(spot[1].x), spot[3], 0.07 * cos(spot[1].z))
		add_child(house)
	for spot: Array in TREES:
		_plant("Tree", spot[0], spot[1], spot[0].x, self)
	for i in LILIES.size():
		_plant("Lily", LILIES[i], 1.5 + 0.5 * sin(i * 2.0), i * 1.7, self)
	for i in 19:
		var x := -30.0 + i * 3.3
		_plant("Reeds", Vector3(x, 0, WATER_Z - 0.5 - 0.9 * absf(sin(i * 2.3))), 0.55 + 0.25 * absf(cos(i * 1.7)), i * 1.3, self)


func _breach(at: Vector3, side: float) -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = HOLE_SIZE
	disc.bottom_radius = HOLE_SIZE
	disc.height = 0.5
	disc.radial_segments = 11
	Build.add(self, disc, Build.paint(Color("07060c"), true), at + Vector3(-0.1 * side, 0, 0), Vector3(0, 0, PI / 2.0))
	var bits := Build.parts("res://assets/city/street_bits.glb")
	var brick := Build.stone(Color("8b918f"))
	for i in 17:
		var a := TAU * i / 17.0
		var rim := at + Vector3(-0.25 * side, cos(a) * HOLE_SIZE * (1.0 + 0.08 * sin(i * 5.0)), sin(a) * HOLE_SIZE * (1.0 + 0.08 * cos(i * 3.0)))
		var lump := Build.add(self, bits["Rock%d" % (i % 3)].get_child(0).mesh, brick, rim, Vector3(i, i * 2.0, i * 0.7))
		lump.scale = Vector3.ONE * (0.8 + 0.35 * sin(i * 2.7))
	for i in 7:
		var lump := Build.add(self, bits["Rock%d" % (i % 3)].get_child(0).mesh, brick, Vector3(at.x - (0.6 + 0.35 * (i % 3)) * side, 0.15, at.z - 2.4 + 0.8 * i), Vector3(i, i * 1.3, i * 2.0))
		lump.scale = Vector3.ONE * (0.7 + 0.4 * absf(sin(i * 1.9)))
	for title: String in bits:
		bits[title].free()


func _exit_tree() -> void:
	for title: String in _plants:
		_plants[title].free()


func tree() -> Node3D:
	return _plants.Tree.duplicate()


func chimney() -> Node3D:
	return _plants.Chimney.duplicate()


func pole() -> Node3D:
	return _plants.Pole.duplicate()


func tank() -> Node3D:
	return _plants.Tank.duplicate()


func stir(at: Vector3, sunk: float) -> void:
	_clock += 1
	var here := Vector3(at.x, -sunk, at.z)
	var speed := here - _last if _last != Vector3.INF else Vector3.ZERO
	_last = here
	var pace := speed.length()
	_moved = lerpf(_moved, clampf(pace * 6.0, 0.0, 1.0), 0.12 if pace * 6.0 > _moved else 0.03)
	if _clock % WAKE_EVERY == 0 and pace > 0.015:
		ripple(at + Build.flat(speed).normalized() * 5.0, clampf(pace * 3.0, 0.08, 0.5))
	elif _clock % CALM_EVERY == 0:
		ripple(at, 0.09)
	_wash.position = Vector3(at.x, 0.1, at.z + 0.5)
	_wash.emitting = _moved > 0.3
	_wash.amount_ratio = clampf(_moved, 0.05, 1.0)
	_pour.position = Vector3(at.x, 6.0 - sunk, at.z)
	_pour.emitting = speed.y > 0.05 and sunk < 9.0
	_pond.set_shader_parameter("clock", _clock / 60.0)
	_pond.set_shader_parameter("beast", Vector3(at.x, _moved, at.z))
	_pond.set_shader_parameter("ripples", _ripples)


func ripple(at: Vector3, strength: float) -> void:
	_ripples[_next] = Vector4(at.x, at.z, _clock / 60.0, strength)
	_next = (_next + 1) % RIPPLES


func _sheet(shader: Shader, size: Vector2, at: Vector3, cuts := Vector2i.ZERO) -> ShaderMaterial:
	var sheet := PlaneMesh.new()
	sheet.size = size
	sheet.subdivide_width = cuts.x
	sheet.subdivide_depth = cuts.y
	var paint := ShaderMaterial.new()
	paint.shader = shader
	var node := Build.add(self, sheet, paint, at)
	if cuts != Vector2i.ZERO:
		node.layers = WATER_LAYER
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
			var at := Vector3((28.9 - 0.3 * (i % 2)) * side, 0.03, 16.0 - i * 3.6)
			var node := _piece(GROWTH[i][0], at, GROWTH[i][1])
			node.rotation.y = -side * PI / 2.0
			_furniture.add_child(node)
			props.append({pos = at, node = node})
	_fence([main.stage.ground[0].end.y + 1.5], 8)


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
