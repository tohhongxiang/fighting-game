extends "res://street.gd"

const Looking = preload("res://looking.gd")
const Flora = preload("res://flora.gd")
const FACADE = preload("res://shaders/facade.gdshader")
const RELIC = preload("res://shaders/relic.gdshader")
const CRYSTAL = preload("res://shaders/crystal.gdshader")
const SIDE := 32.5
const EDGE_Z := -14.2
const BRINK := -28.0
const BELOW := -46.0
const PITCH := 17.0
const SPAN := 2.5
const SIDES := [[1, 61.0, 13.0, 36.0], [1, 48.0, 13.5, 44.0], [1, 34.0, 13.0, 30.0], [1, 20.5, 11.0, 46.0], [1, 9.0, 14.0, 38.0], [1, -5.5, 12.0, 58.0], [1, -18.0, 14.0, 42.0], [1, -33.0, 13.0, 66.0], [-1, 61.0, 13.0, 40.0], [-1, 48.0, 13.5, 32.0], [-1, 34.0, 13.0, 34.0], [-1, 20.5, 11.0, 51.0], [-1, 9.0, 14.0, 42.0], [-1, -5.5, 12.0, 10.0], [-1, -18.0, 14.0, -9.0], [-1, -33.0, 13.0, 8.0]]
const BACK := [[-66.0, -58.0, 20.0, 26.0], [-50.0, -92.0, 18.0, 28.0], [-27.0, -78.0, 15.0, 6.0], [-9.0, -104.0, 15.0, -8.0], [11.0, -84.0, 16.0, -14.0], [30.0, -72.0, 15.0, 12.0], [38.0, -108.0, 20.0, 64.0], [-30.0, -150.0, 22.0, 46.0], [20.0, -168.0, 24.0, 58.0], [-78.0, -140.0, 24.0, 50.0], [76.0, -150.0, 26.0, 88.0], [0.0, 80.0, 78.0, 52.0]]
const PEOPLE := [[Vector3(-13.5, 0, -17.5), 0, 0.6], [Vector3(-11.6, 0, -19.2), 1, 0.9], [Vector3(-9.0, 0, -22.6), 2, 0.2], [Vector3(16.6, 0, -17.4), 2, -0.5], [Vector3(24.0, 0, -16.6), 1, -0.8], [Vector3(30.6, 0, 3.0), 0, -1.5], [Vector3(-30.6, 0, 7.5), 2, 1.5], [Vector3(-30.4, 0, -5.0), 1, 1.2], [Vector3(30.5, 0, 13.0), 1, -1.4], [Vector3(-12.0, 0, 25.4), 0, 3.0], [Vector3(13.0, 0, 25.6), 2, 3.3]]

var paving := ShaderMaterial.new()

var _bits: Dictionary
var _facade := ShaderMaterial.new()
var _fitting := ShaderMaterial.new()
var _crystal := ShaderMaterial.new()
var _shard: ShaderMaterial
var _avenue := ShaderMaterial.new()
var _block: ArrayMesh


func _build() -> void:
	_fitting.shader = preload("res://shaders/fitting.gdshader")
	_crystal.shader = CRYSTAL
	_shard = _crystal.duplicate()
	_shard.set_shader_parameter("glint", 1.0)
	_avenue.shader = preload("res://shaders/avenue.gdshader")
	_avenue.set_shader_parameter("pitch", PITCH)
	paving.shader = preload("res://shaders/paving.gdshader")
	_facade.shader = FACADE
	var grain := Looking._noise(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 8.0 / 512.0)
	Looking.dress(paving)
	paving.set_shader_parameter("grain", grain)
	_facade.set_shader_parameter("grain", grain)
	_block = ArrayMesh.new()
	_block.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Build.box(Vector3.ONE).get_mesh_arrays())
	_bits = Build.parts("res://assets/medusa/terrace.glb")
	for title: String in _bits:
		for mesh: MeshInstance3D in _bits[title].get_children():
			mesh.material_override = _shard if title.begins_with("Shard") else _fitting
			if title.begins_with("Shard") or title in ["Panel", "Gondola", "Cable"]:
				mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_floor()
	for row: Array in SIDES:
		_tower(Vector3(row[0] * (SIDE + 7.0), 0, row[1] - row[2] * 0.5), Vector3(14.0, row[3], row[2]))
	for row: Array in BACK:
		_tower(Vector3(row[0], 0, row[1]), Vector3(row[2], row[3], 14.0))
	_town()
	_brink()
	for i in 16:
		var x := -30.0 + i * 4.0
		var whole := absf(x) > 13.0
		_put("Trough" if whole else "Rubble", Vector3(x, 0, EDGE_Z), 1.0, 0.0 if whole else i * 2.0, whole)
		if whole:
			for k in 3:
				var bush := Flora.bush(i * 3 + k, [1.5, 1.1, 1.3][k], ["bush", "bloom", "fern"][(i + k) % 3])
				bush.position = Vector3(x - 1.2 + k * 1.2, 1.0, EDGE_Z)
				add_child(bush)
	_put("Fountain", Vector3(-24.8, 0, -22.2), 0.72, 0.0)
	var pond := CylinderMesh.new()
	pond.top_radius = 4.8
	pond.bottom_radius = 4.8
	pond.height = 0.05
	var water := Build.paint(Color("20383c"))
	water.roughness = 0.03
	water.metallic_specular = 0.8
	Build.add(self, pond, water, Vector3(-24.8, 0.62, -22.2))
	_put("Tram", Vector3(20.6, 0, -23.6), 0.95, 0.1)
	for row: Array in PEOPLE:
		_put("Person%d" % row[1], row[0], 1.25, row[2])


func _exit_tree() -> void:
	for title: String in _bits:
		_bits[title].free()


func bit(title: String) -> Node3D:
	return _bits[title].duplicate()


func outlined(wide: float) -> ShaderMaterial:
	var paint: ShaderMaterial = _fitting.duplicate()
	paint.next_pass = Build.shade(preload("res://shaders/edge.gdshader"), {width = wide})
	paint.next_pass.render_priority = 1
	return paint


func _put(title: String, at: Vector3, size: float, turn: float, fitted := false) -> void:
	var node := bit(title)
	node.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at)
	add_child(node)
	if not fitted:
		stony(node, Color("a9adb0"), 1.0)


static func stony(node: Node3D, tint: Color, edged := 0.0) -> void:
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var old := mesh.material_override as StandardMaterial3D
		var paint := ShaderMaterial.new()
		paint.shader = RELIC
		paint.set_shader_parameter("tint", tint)
		paint.set_shader_parameter("edged", edged)
		if old and old.albedo_texture:
			paint.set_shader_parameter("print", old.albedo_texture)
			paint.set_shader_parameter("printed", 1.0)
		mesh.material_override = paint


func glint(panels: Array[Dictionary]) -> void:
	var panes := PackedVector4Array()
	panes.resize(8)
	for i in mini(panels.size(), 8):
		var at: Vector3 = panels[i].node.position
		panes[i] = Vector4(at.x, at.z, panels[i].node.rotation.y, 1.0 if panels[i].drop == 0 else 0.0)
	paving.set_shader_parameter("panes", panes)


func _floor() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(SIDE * 2.0, 90.0)
	sheet.subdivide_width = 130
	sheet.subdivide_depth = 180
	Build.add(self, sheet, paving, Vector3(0, 0, BRINK + 45.0))
	Build.add(self, Build.box(Vector3(SIDE * 2.0 + 0.8, 1.6, 0.5)), _fitting, Vector3(0, -0.85, BRINK - 0.1))


func _tower(at: Vector3, size: Vector3) -> void:
	for step: Array in [[1.0, 0.0], [0.72, 7.0]]:
		if step[1] > 0.0 and size.y < 20.0:
			continue
		var tall: float = size.y - BELOW + step[1]
		var node := Build.add(self, _block, _facade, Vector3(at.x, BELOW + tall * 0.5, at.z))
		node.scale = Vector3(size.x * step[0], tall, size.z * step[0])


func _crowd(mesh: Mesh, paint: Material, spots: Array[Transform3D]) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = paint
	add_child(node)
	return node


func _shape(title: String) -> Mesh:
	return _bits[title].get_child(0).mesh


func _town() -> void:
	var town := RandomNumberGenerator.new()
	town.seed = 4
	var blocks: Array[Transform3D] = []
	var units: Array[Transform3D] = []
	for column in range(-10, 11):
		for row in range(0, 15):
			var at := Vector3(column * PITCH + PITCH * 0.5, 0, -row * PITCH - PITCH * 0.5)
			if at.x > -46.0 and at.z > BRINK - 6.0 or at.x > 46.0 and at.z > -46.0:
				continue
			var wide := Vector2(town.randf_range(9.5, 12.5), town.randf_range(9.5, 12.5))
			var tall := town.randf_range(6.0, 24.0) + (12.0 if row > 8 and town.randf() < 0.3 else 0.0)
			blocks.append(Transform3D(Basis.from_scale(Vector3(wide.x, tall, wide.y)), Vector3(at.x, BELOW + tall * 0.5, at.z)))
			if row < 8:
				units.append(Transform3D(Basis(Vector3.UP, town.randi() % 4 * PI / 2.0), Vector3(at.x + town.randf_range(-2.0, 2.0), BELOW + tall, at.z + town.randf_range(-2.0, 2.0))))
	for row: Array in SIDES + BACK:
		if row[3] is float and row[3] < 20.0:
			var side: bool = row[0] is int
			var at := Vector3(row[0] * (SIDE + 7.0), row[3], row[1] - row[2] * 0.5) if side else Vector3(row[0], row[3], row[1])
			for i in 4:
				units.append(Transform3D(Basis(Vector3.UP, PI * 0.5 * (i % 2)), at + Vector3([-3.6, 3.4, -3.2, 3.6][i], 0, [-3.4, -2.6, 3.0, 3.4][i])))
	_crowd(_block, _facade, blocks).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_crowd(_shape("Machine"), _fitting, units)
	var masts: Array[Transform3D] = []
	for row: Array in BACK:
		if row[3] > 20.0:
			masts.append(Transform3D(Basis.from_scale(Vector3.ONE * 1.6), Vector3(row[0] - 2.0, row[3] + 7.0, row[1])))
	masts.append(Transform3D(Basis.IDENTITY, Vector3(-38.0, 10.0, -12.0)))
	_crowd(_shape("Mast"), _fitting, masts)
	var streets := PlaneMesh.new()
	streets.size = Vector2(420, 330)
	Build.add(self, streets, _avenue, Vector3(0, BELOW, -150))


func _brink() -> void:
	var posts: Array[Transform3D] = []
	var glass: Array[Transform3D] = []
	for i in 26:
		_span(posts, glass, Transform3D(Basis.IDENTITY, Vector3(-32.5 + i * SPAN, 0, BRINK + 0.3)))
	for i in 3:
		_span(posts, glass, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-SIDE + 0.4, 0, -20.5 - i * SPAN)))
	var ribs: Array[Transform3D] = []
	var roof: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		for i in 11:
			var at := Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(SIDE * side, 5.1, 24.5 - i * 3.1))
			ribs.append(at)
			if i < 10:
				roof.append(at * Transform3D(Basis(Vector3.FORWARD, -0.1) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(2.6, 3.0, 0.05)), Vector3(-1.38, 0.27, -1.55 * side)))
	_crowd(_shape("Post"), _fitting, posts)
	_crowd(_shape("Rib"), _fitting, ribs)
	_crowd(Build.box(Vector3.ONE), _crystal, glass).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var frosted: ShaderMaterial = _crystal.duplicate()
	frosted.set_shader_parameter("frost", 0.6)
	_crowd(Build.box(Vector3.ONE), frosted, roof).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _span(posts: Array[Transform3D], glass: Array[Transform3D], at: Transform3D) -> void:
	posts.append(at)
	glass.append(at * Transform3D(Basis.from_scale(Vector3(2.3, 1.1, 0.05)), Vector3(SPAN * 0.5, 0.74, 0)))


func furnish() -> void:
	if _furniture:
		_furniture.free()
	_furniture = Node3D.new()
	add_child(_furniture)
	props.clear()
	for side: float in [-1.0, 1.0]:
		for i in 9:
			_furnish(["plant", "bench", "lamp"][i % 3], Vector3(31.0 * side, 0.0, 20.0 - i * 3.9), -side * PI / 2.0, i + int(side) * 9 + 20)
	for i in 17:
		_furnish(["plant", "plant", "bench"][i % 3], Vector3(-32.0 + i * 4.0, 0.0, main.stage.ground[0].end.y + 5.2), PI, i + 40)


func _furnish(kind: String, at: Vector3, turn: float, seed_: int) -> void:
	var node := Flora.potted(seed_, 2.3 + 0.5 * sin(seed_), "cypress" if seed_ % 3 == 0 else "bush") if kind == "plant" else bit(kind.capitalize())
	if kind == "lamp":
		node.add_child(bit("Shade"))
		var light := OmniLight3D.new()
		light.light_color = Color("ffd29a")
		light.light_energy = 2.2
		light.omni_range = 11.0
		light.position = Vector3(0, 5.6, 0)
		node.add_child(light)
	node.position = at
	node.rotation.y = turn
	_furniture.add_child(node)
	props.append({pos = at, node = node})


func walled(at: Vector3) -> bool:
	return SIDES.any(func(row: Array) -> bool: return row[0] == signi(int(at.x)) and at.y < row[3] and at.z < row[1] and at.z > row[1] - row[2])


func front(_z: float) -> float:
	return SIDE


func plaza_front() -> float:
	return SIDE


func mood(fury: float, dread := 0.0) -> void:
	sky.blend(fury, dread)
	_facade.set_shader_parameter("sky", Color("dbe5ee").lerp(Color("98a0b4"), fury))
	_facade.set_shader_parameter("sun", _sun.basis.z)
	for paint: ShaderMaterial in [_facade, _avenue]:
		paint.set_shader_parameter("dusk", maxf(fury, dread))
	_fitting.set_shader_parameter("glow", lerpf(1.5, 3.0, maxf(fury, dread)))
