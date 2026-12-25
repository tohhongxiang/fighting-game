extends "res://street.gd"

const MARBLE = preload("res://shaders/marble.gdshader")
const FLOOR = preload("res://shaders/hall.gdshader")
const PANE = preload("res://shaders/pane.gdshader")
const CASE = preload("res://shaders/vitrine.gdshader")
const LINEN = preload("res://shaders/linen.gdshader")
const Flora = preload("res://flora.gd")
const Reflection = preload("res://reflection.gd")
const BACK := -34.0
const SIDE := 37.0
const BAY := 12.0
const STAND := 28.5
const EDGES := Rect2(-27, -21, 54, 39)
const FRONT_WALL := 62.0
const ROOF := 30.0
const BAYS := ["Window", "PassageA", "Window", "PassageB", "Window", "PassageA", "Window", "Window"]
const REAR := ["Window", "PassageA", "Window", "Window", "PassageB", "Window"]
const PANES := {Window = "Glass", PassageA = "Lunette", PassageB = "Lunette"}
const GLASSES := {CaseA = "CaseGlass", CaseB = "CaseGlass", LongCase = "LongGlass"}
const FINE := ["Sconce", "Globe"]
const HIDDEN := 26.0
const LAMPS := 2.6
const WARM := Color("ffdcae")
const SHOWN := [["Spearman", Vector3(-31.5, 0, -6), 1.7, 1.2], ["Dancer", Vector3(31.5, 0, -6), 1.7, -1.2], ["Dancer", Vector3(-31.5, 0, 18), 1.6, 1.4], ["Spearman", Vector3(31.5, 0, 18), 1.6, -1.4], ["Spearman", Vector3(-6, 0, -30.4), 1.9, 0.1], ["Dancer", Vector3(6, 0, -30.4), 1.9, -0.1]]
const EXHIBITS := [["Bull", Vector3(0, 0, -26.2), 1.3, 1.571], ["CaseA", Vector3(-11.4, 0, -25.8), 1.25, 0.0], ["CaseB", Vector3(11.4, 0, -25.8), 1.25, 0.0], ["LongCase", Vector3(-24.4, 0, -26.2), 1.15, 1.571], ["Tomb", Vector3(24.4, 0, -26.4), 1.15, 1.571], ["Bench", Vector3(-18.0, 0, -25.4), 1.2, 0.0], ["Bench", Vector3(18.0, 0, -25.4), 1.2, 0.0], ["Stele", Vector3(-30.8, 0, -27.0), 1.35, 0.7], ["Armour", Vector3(30.8, 0, -27.0), 1.1, -0.7], ["Sage", Vector3(-18.0, 0, -39.0), 1.3, 0.0], ["Captain", Vector3(18.0, 0, -39.0), 1.3, 0.0]]
const FLANK := [["Lekythos", Vector3(31.0, 0, -19.4), 1.25, 0.0], ["Bench", Vector3(30.8, 0, -15.8), 1.2, 1.571], ["Krater", Vector3(31.0, 0, -12.4), 1.3, 0.0], ["CaseA", Vector3(30.9, 0, -1.4), 1.25, 1.571], ["Sage", Vector3(31.0, 0, 4.8), 1.2, -1.571], ["Bench", Vector3(30.8, 0, 8.2), 1.2, 1.571], ["Armour", Vector3(31.0, 0, 11.6), 1.05, -1.571], ["CaseB", Vector3(30.9, 0, 23.0), 1.25, 1.571], ["Ruin", Vector3(31.4, 0, 32.0), 1.0, 0.1], ["Captain", Vector3(44.0, 0, -16.0), 1.4, -1.571], ["Krater", Vector3(44.0, 0, 8.0), 1.5, 0.0], ["Crate", Vector3(35.0, 0, -31.0), 1.2, 0.3], ["Crate", Vector3(35.4, 0, -28.2), 0.9, 1.1], ["Crate", Vector3(35.1, 1.8, -30.8), 0.8, 0.9]]
const GREENS := [Vector3(30.6, 0, -23.2), Vector3(35.0, 0, 13.0), Vector3(35.0, 0, 3.0), Vector3(30.6, 0, 27.0)]
const BANNERS := [Vector3(-24.0, 22.2, -28.1), Vector3(-12.0, 22.2, -28.1), Vector3(12.0, 22.2, -28.1), Vector3(24.0, 22.2, -28.1)]
const BANNER := Vector2(2.6, 8.6)

var paint := ShaderMaterial.new()

var _bits := {}
var _floor := ShaderMaterial.new()
var _pane := ShaderMaterial.new()
var _case := ShaderMaterial.new()
var _linen := ShaderMaterial.new()
var _roof := Node3D.new()
var _open := false
var _pots: Array[Node3D] = []
var _lights: Array[Light3D] = []
var _dimmed := 0.0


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
	_case.shader = CASE
	_linen.shader = LINEN
	_linen.set_shader_parameter("size", BANNER)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(102, 118)
	var ground := Build.add(self, sheet, _floor, Vector3(0, 0, 10))
	ground.layers = Build.WATER
	if DisplayServer.get_name() != "headless":
		var mirrored := Reflection.of(main)
		mirrored.lay(ground, _floor, sheet.size)
		_floor.set_shader_parameter("glassy", 1.0)
	for i in 6:
		var x := (i - 2.5) * BAY
		_bay(REAR[i], Vector3(x, 0, BACK), 0.0)
		_bay(REAR[i], Vector3(x, 0, FRONT_WALL), PI)
		piece("Cornice", Vector3(x, 22.4, BACK + 2.7), 1.0, 0.0)
		piece("Cornice", Vector3(x, 22.4, FRONT_WALL - 2.7), 1.0, PI)
		_lamp(Vector3(x, 12.2, BACK + 3.4), i % 5 != 0)
	for side: float in [-1.0, 1.0]:
		var turn := -side * PI / 2.0
		for z: float in [BACK, FRONT_WALL]:
			piece("Corner", Vector3(SIDE * side, 0, z), 1.0, 0.0)
		for i in 8:
			var z := BACK + BAY * (i + 0.5)
			_bay(BAYS[i], Vector3(SIDE * side, 0, z), turn)
			piece("Cornice", Vector3((SIDE - 2.7) * side, 22.4, z), 1.0, turn)
			_lamp(Vector3((SIDE - 3.4) * side, 12.2, z), i in [1, 2, 3, 4])
			if i > 0:
				_column(Vector3((SIDE - 3.4) * side, 0, BACK + BAY * i), turn)
	for i in 5:
		_column(Vector3((i - 2.0) * BAY, 0, BACK + 3.4), 0.0)
		_column(Vector3((i - 2.0) * BAY, 0, FRONT_WALL - 3.4), PI)
	add_child(_roof)
	for i in 6:
		for j in 8:
			var open := i in [1, 2, 3, 4]
			var at := Vector3((i - 2.5) * BAY * 1.03, ROOF, BACK + BAY * (j + 0.5))
			piece("Skylight" if open else "Coffer", at, 1.03, 0.0, _roof)
			if open:
				_glaze(piece("Roofglass", at, 1.03, 0.0, _roof), _pane)
	for spot: Array in SHOWN:
		piece(spot[0], spot[1], spot[2], spot[3])
		_spot(spot[1], 6.0 * spot[2])
	for at: Vector3 in BANNERS:
		_banner(at, 0.0)
	for side: float in [-1.0, 1.0]:
		for z: float in [-28.0, -4.0, 20.0]:
			_banner(Vector3((SIDE - 1.3) * side, 19.6, z), -side * PI / 2.0)
		_exit(Vector3((SIDE - 0.4) * side, 9.2, -16.0), -side * PI / 2.0)
	_litter()
	for i in 4:
		_pots.append(Flora.potted(i + 20, 4.6, "cypress"))


func _column(at: Vector3, turn: float) -> void:
	piece("Column", at, 1.0, turn)
	piece("Sconce", at + Basis(Vector3.UP, turn) * Vector3(0, 6.6, 1.68), 1.5, turn)


func _lamp(at: Vector3, lit: bool) -> void:
	piece("Globe", at, 1.25, 0.0)
	if lit:
		_glow(at, 15.0, 5.0)


func _glow(at: Vector3, reach: float, power: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = WARM
	light.light_energy = power
	light.omni_range = reach
	light.light_volumetric_fog_energy = 0.4
	light.omni_attenuation = 1.3
	light.light_size = 0.5
	_hang(light)


func _hang(light: Light3D) -> void:
	light.set_meta("power", light.light_energy)
	_lights.append(light)
	add_child(light)


func _spot(at: Vector3, tall: float) -> void:
	var from := Vector3(at.x * 0.6, 17.0, at.z * 0.6)
	var light := SpotLight3D.new()
	light.light_color = WARM
	light.light_energy = 9.0
	light.spot_range = 27.0
	light.spot_angle = 17.0
	light.spot_attenuation = 0.6
	light.light_volumetric_fog_energy = 0.6
	_hang(light)
	light.look_at_from_position(from, at + Vector3.UP * tall * 0.5)


func _banner(at: Vector3, turn: float) -> void:
	var sheet := PlaneMesh.new()
	sheet.size = BANNER
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.subdivide_width = 14
	sheet.subdivide_depth = 12
	var cloth := Build.add(self, sheet, _linen, at - Vector3(0, BANNER.y * 0.5, 0), Vector3(0, turn, 0))
	cloth.extra_cull_margin = 1.0
	Build.add(cloth, Build.box(Vector3(BANNER.x + 0.5, 0.14, 0.14)), Build.paint(Color("6e552c")), Vector3(0, BANNER.y * 0.5, 0))


func _exit(at: Vector3, turn: float) -> void:
	var sign_ := Build.add(self, Build.box(Vector3(2.5, 0.95, 0.22)), Build.paint(Color("0d2018")), at, Vector3(0, turn, 0))
	var word := TextMesh.new()
	word.text = "EXIT"
	word.font_size = 60
	word.pixel_size = 0.011
	word.depth = 0.05
	var glow := Build.paint(Color("53e08c"))
	glow.emission_enabled = true
	glow.emission = Color("35d878")
	glow.emission_energy_multiplier = 2.4
	Build.add(sign_, word, glow, Vector3(0, 0, 0.13))


func _litter() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	for kind in 3:
		var crowd := MultiMesh.new()
		crowd.transform_format = MultiMesh.TRANSFORM_3D
		crowd.mesh = _bits["Rock%d" % kind].mesh
		crowd.instance_count = 150
		for i in crowd.instance_count:
			var side := -1.0 if i % 2 else 1.0
			var at := Vector3(side * dice.randf_range(28.8, 36.4), 0, dice.randf_range(-33.0, 30.0)) if i % 3 else Vector3(dice.randf_range(-30.0, 30.0), 0, -22.6 - 11.0 * dice.randf())
			var wide := 0.08 + 0.42 * pow(dice.randf(), 4.0)
			crowd.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(dice.randf(), dice.randf(), dice.randf()) * TAU).scaled(Vector3.ONE * wide), at + Vector3.UP * wide * 0.25))
		var node := MultiMeshInstance3D.new()
		node.multimesh = crowd
		node.material_override = paint
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func _bay(title: String, at: Vector3, turn: float) -> void:
	piece(title, at, 1.0, turn)
	var glass := piece(PANES[title], at, 1.0, turn)
	_glaze(glass, _pane)
	if title != "Window" and at.z < 20.0:
		_glow(at + Basis(Vector3.UP, turn) * Vector3(0, 9.0, -5.5), 15.0, 7.0)


func _glaze(glass: MeshInstance3D, skin: Material) -> void:
	glass.material_override = skin
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


func _exhibit(spot: Array, side := 1.0) -> void:
	var node := copy(spot[0])
	node.transform = Transform3D(Basis(Vector3.UP, spot[3] * side).scaled(Vector3.ONE * spot[2]), spot[1] * Vector3(side, 1, 1))
	_furniture.add_child(node)
	if GLASSES.has(spot[0]):
		var glass := copy(GLASSES[spot[0]])
		_glaze(glass, _case)
		node.add_child(glass)
	props.append({pos = Build.flat(node.position), node = node})


func piece(title: String, at: Vector3, size: float, turn: float, parent: Node3D = self) -> MeshInstance3D:
	var node: MeshInstance3D = copy(title)
	node.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at)
	if title in FINE or at.z > HIDDEN and parent != _roof:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func copy(title: String) -> MeshInstance3D:
	return _bits[title].duplicate()


func copy_mesh(title: String) -> Mesh:
	return _bits[title].mesh


func crumble(title: String) -> Array[MeshInstance3D]:
	var list: Array[MeshInstance3D] = []
	while _bits.has("%sBit%d" % [title, list.size()]):
		list.append(copy("%sBit%d" % [title, list.size()]))
	return list


func carve(cuts: PackedVector4Array, raised: PackedFloat32Array) -> void:
	_floor.set_shader_parameter("cut_count", cuts.size())
	_floor.set_shader_parameter("cuts", cuts)
	_floor.set_shader_parameter("raised", raised)


func _exit_tree() -> void:
	for title: String in _bits:
		_bits[title].free()
	for pot in _pots:
		pot.free()


func furnish() -> void:
	if _furniture:
		_furniture.free()
	_furniture = Node3D.new()
	add_child(_furniture)
	props.clear()
	var rows := []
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
	for spot: Array in EXHIBITS:
		_exhibit(spot)
	for side: float in [-1.0, 1.0]:
		for spot: Array in FLANK:
			_exhibit(spot, side)
		for i in GREENS.size():
			var plant: Node3D = _pots[i].duplicate()
			plant.position = GREENS[i] * Vector3(side, 1, 1)
			_furniture.add_child(plant)
			props.append({pos = plant.position, node = plant})


func front(_z: float) -> float:
	return STAND


func plaza_front() -> float:
	return STAND


func mood(fury: float, dread := 0.0) -> void:
	_uncover(main._camera.position.y > 28.0)
	sky.blend(fury, dread)
	_pane.set_shader_parameter("sky", Color("dfe8ff").lerp(Color("d2b3a4"), fury).lerp(Color("d0755c"), dread))
	_dim(dread)
	_pane.set_shader_parameter("power", lerpf(0.95, 1.1, fury))


func _dim(dread: float) -> void:
	if dread == _dimmed:
		return
	_dimmed = dread
	paint.set_shader_parameter("lamps", lerpf(LAMPS, LAMPS * 0.45, dread))
	for light in _lights:
		light.light_energy = light.get_meta("power") * lerpf(1.0, 0.4, dread)


func _uncover(open: bool) -> void:
	if open == _open:
		return
	_open = open
	for panel: MeshInstance3D in _roof.get_children():
		if panel.material_override == _pane:
			panel.visible = not open
		else:
			panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if open else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
