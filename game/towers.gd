extends "res://street.gd"

const Looking = preload("res://looking.gd")
const Flora = preload("res://flora.gd")
const FACADE = preload("res://shaders/facade.gdshader")
const RELIC = preload("res://shaders/relic.gdshader")
const CRYSTAL = preload("res://shaders/crystal.gdshader")
const MOON: PackedVector2Array = [Vector2(32, -12), Vector2(31.4, -3.4), Vector2(29.5, 4.2), Vector2(26.6, 10.9), Vector2(22.8, 16.5), Vector2(18, 21), Vector2(12.6, 24.3), Vector2(6.5, 26.3), Vector2(0, 27), Vector2(-6.5, 26.3), Vector2(-12.6, 24.3), Vector2(-18, 21), Vector2(-22.8, 16.5), Vector2(-26.6, 10.9), Vector2(-29.5, 4.2), Vector2(-31.4, -3.4), Vector2(-32, -12)]
const SIDE := 30.0
const EDGE_Z := -14.2
const BRINK := -28.0
const BELOW := -46.0
const PITCH := 17.0
const SPAN := 2.5
const LIP := 2.8
const PARAPET := 2.5
const SLAB := 1.8
const BALCONIES := [Vector3(-33, 0, 5), Vector3(33, 0, 5)]
const BALCONY := 8.0
const WINDOWS := [3.4, 9.0]
const SIDES := [[1, -12.5, 14.0, 42.0, 30.0], [1, -27.5, 13.0, 58.0, 34.0], [1, -41.0, 13.0, 66.0, 38.0], [1, 62.0, 14.0, 36.0, 52.0], [1, 47.0, 14.0, 44.0, 50.0], [1, 32.0, 13.0, 30.0, 54.0], [1, 18.0, 13.0, 46.0, 52.0], [1, 4.0, 14.0, 38.0, 54.0], [-1, -12.5, 14.0, 21.0, 30.0], [-1, -27.5, 13.0, 9.0, 34.0], [-1, -41.0, 13.0, 8.0, 38.0], [-1, 62.0, 14.0, 40.0, 52.0], [-1, 47.0, 14.0, 32.0, 50.0], [-1, 32.0, 13.0, 34.0, 54.0], [-1, 18.0, 13.0, 51.0, 52.0], [-1, 4.0, 14.0, 42.0, 54.0]]
const BACK := [[-66.0, -58.0, 20.0, 26.0], [-50.0, -92.0, 18.0, 28.0], [-27.0, -78.0, 15.0, 6.0], [-9.0, -104.0, 15.0, -8.0], [11.0, -84.0, 16.0, -14.0], [30.0, -72.0, 15.0, 12.0], [38.0, -108.0, 20.0, 64.0], [-30.0, -150.0, 22.0, 46.0], [20.0, -168.0, 24.0, 58.0], [-78.0, -140.0, 24.0, 50.0], [76.0, -150.0, 26.0, 88.0], [0.0, 80.0, 78.0, 52.0]]
const PEOPLE := [[Vector3(-13.5, 0, -17.5), 0, 0.6], [Vector3(-11.6, 0, -19.2), 1, 0.9], [Vector3(-9.0, 0, -22.6), 2, 0.2], [Vector3(16.6, 0, -17.4), 2, -0.5], [Vector3(24.0, 0, -16.6), 1, -0.8]]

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
		_tower(Vector3(row[0] * (row[4] + 7.0), 0, row[1] - row[2] * 0.5), Vector3(14.0, row[3], row[2]))
	for row: Array in BACK:
		_tower(Vector3(row[0], 0, row[1]), Vector3(row[2], row[3], 14.0))
	_town()
	_brink()
	for i in 14:
		var x := -26.0 + i * 4.0
		var whole := absf(x) > 13.0
		_put("Trough" if whole else "Rubble", Vector3(x, 0, EDGE_Z), 1.0, 0.0 if whole else i * 2.0, whole)
		if whole:
			for k in 3:
				var bush := Flora.bush(i * 3 + k, [1.5, 1.1, 1.3][k], ["bush", "bloom", "fern"][(i + k) % 3])
				bush.position = Vector3(x - 1.2 + k * 1.2, 1.0, EDGE_Z)
				add_child(bush)
	_put("Fountain", Vector3(-22.8, 0, -22.2), 0.72, 0.0)
	var pond := CylinderMesh.new()
	pond.top_radius = 4.8
	pond.bottom_radius = 4.8
	pond.height = 0.05
	var water := Build.paint(Color("20383c"))
	water.roughness = 0.03
	water.metallic_specular = 0.8
	Build.add(self, pond, water, Vector3(-22.8, 0.62, -22.2))
	_put("Tram", Vector3(18.6, 0, -23.6), 0.95, 0.1)
	for row: Array in PEOPLE:
		_put("Person%d" % row[1], row[0], 1.25, row[2])
	var garden := border(MOON, 1.7, 3.3)
	for i in range(1, garden.size() - 1, 2):
		var at := garden[i].origin
		if absf(at.x) > 17.0 and not _on_balcony(at, 2.5):
			var stand := Build.add(self, Build.box(Vector3(1.7, 0.7, 1.7)), Build.stone(Color("a9adb0")), at + Vector3.UP * 0.35)
			stand.rotation.y = garden[i].basis.get_euler().y
			_put("Person%d" % (i / 2 % 3), at + Vector3.UP * 0.7, 1.3, atan2(-at.x, -8.0 - at.z) + [2.7, 0.3, -2.4][i / 2 % 3])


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


static func border(shape: PackedVector2Array, out: float, gap: float) -> Array[Transform3D]:
	var ring: PackedVector2Array = Geometry2D.offset_polygon(shape, out, Geometry2D.JOIN_ROUND)[0]
	var first := 0
	for i in ring.size():
		if ring[i].x - ring[i].y > ring[first].x - ring[first].y:
			first = i
	var spots: Array[Transform3D] = []
	var last := ring[first]
	for i in range(1, ring.size()):
		var next := ring[(first + i) % ring.size()]
		if next.y < -12.0:
			break
		while last.distance_to(next) >= gap:
			var way := (next - last).normalized()
			spots.append(Transform3D(Basis(Vector3.UP, atan2(-way.y, way.x)), Vector3(last.x, 0, last.y)))
			last += way * gap
	return spots


static func _on_balcony(at: Vector3, more: float) -> bool:
	return BALCONIES.any(func(middle: Vector3) -> bool: return middle.distance_to(at) < BALCONY + more)


func _floor() -> void:
	var shape: PackedVector2Array = Geometry2D.offset_polygon(MOON, LIP, Geometry2D.JOIN_ROUND)[0]
	var roof := PackedVector2Array([Vector2(-SIDE - 0.4, BRINK), Vector2(SIDE + 0.4, BRINK), Vector2(SIDE + 0.4, -10.0), Vector2(-SIDE - 0.4, -10.0)])
	shape = Geometry2D.merge_polygons(shape, roof)[0]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var bounds := Rect2(shape[0], Vector2.ZERO)
	for spot in shape:
		bounds = bounds.expand(spot)
	for x in range(floori(bounds.position.x), ceili(bounds.end.x)):
		for z in range(floori(bounds.position.y), ceili(bounds.end.y)):
			var tile := PackedVector2Array([Vector2(x, z), Vector2(x + 1, z), Vector2(x + 1, z + 1), Vector2(x, z + 1)])
			for part in Geometry2D.intersect_polygons(tile, shape):
				for k in Geometry2D.triangulate_polygon(part):
					tool.set_color(Color(clampf(_inland(part[k]) / 8.0, 0.0, 1.0), 0, 0))
					tool.add_vertex(Vector3(part[k].x, 0, part[k].y))
	tool.index()
	var whole := bounds.grow(1.0)
	Bake.lay(Build.add(self, tool.commit(), paving), whole, whole.grow(-0.1 * whole.size.x) if whole.size.x < whole.size.y else whole.grow(-0.1 * whole.size.y))
	Build.add(self, _skirt(shape, SLAB), Build.paint(Color("5a6067")), Vector3(0, -0.1, 0))


static func _inland(at: Vector2) -> float:
	var near := INF
	for i in MOON.size():
		near = minf(near, Geometry2D.get_closest_point_to_segment(at, MOON[i - 1], MOON[i]).distance_to(at))
	return near if Geometry2D.is_point_in_polygon(at, MOON) else 0.0


static func _skirt(shape: PackedVector2Array, tall: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in shape.size():
		var a := Vector3(shape[i - 1].x, 0, shape[i - 1].y)
		var b := Vector3(shape[i].x, 0, shape[i].y)
		var out := (b - a).cross(Vector3.UP).normalized() * (-1.0 if Geometry2D.is_polygon_clockwise(shape) else 1.0)
		for spot: Vector3 in [a, b, b + Vector3.DOWN * tall, a, b + Vector3.DOWN * tall, a + Vector3.DOWN * tall] if out.dot((b - a).cross(Vector3.UP)) > 0.0 else [b, a, a + Vector3.DOWN * tall, b, a + Vector3.DOWN * tall, b + Vector3.DOWN * tall]:
			tool.set_normal(out)
			tool.add_vertex(spot)
	return tool.commit()


func balcony(i: int) -> Node3D:
	var node := Node3D.new()
	node.position = BALCONIES[i]
	var disc := CylinderMesh.new()
	disc.top_radius = BALCONY + 0.7
	disc.bottom_radius = BALCONY + 0.7
	disc.height = 0.24
	disc.radial_segments = 48
	var glass := Build.shade(preload("res://shaders/ledge.gdshader"))
	Build.add(node, disc, glass, Vector3(0, -0.12, 0))
	node.set_meta("glass", glass)
	var steel := Build.paint(Color("565f68"))
	steel.metallic = 0.7
	steel.roughness = 0.4
	for ring: Vector2 in [Vector2(BALCONY + 0.45, BALCONY + 0.85), Vector2(3.8, 4.0)]:
		Build.add(node, Build.hoop(ring.x, ring.y), steel, Vector3(0, -0.26, 0))
	for k in 4:
		Build.add(node, Build.box(Vector3((BALCONY + 0.6) * 2.0, 0.34, 0.2)), steel, Vector3(0, -0.44, 0), Vector3(0, k * PI / 4.0, 0))
	for z: float in [-3.4, 3.4]:
		Build.add(node, Build.box(Vector3(13.0, 0.7, 0.5)), steel, Vector3(-signf(node.position.x) * 1.5, -0.9, z))
	var posts: Array[Transform3D] = []
	var panes: Array[Transform3D] = []
	var inner: PackedVector2Array = Geometry2D.offset_polygon(MOON, PARAPET)[0]
	for k in 23:
		var turn := Basis(Vector3.UP, TAU * k / 23.0)
		var at := Transform3D(turn, turn * Vector3(-SPAN * 0.5, 0, BALCONY + 0.45))
		var seen := node.position + turn * Vector3(0, 0, BALCONY + 0.45)
		if not Geometry2D.is_point_in_polygon(Vector2(seen.x, seen.z), inner):
			_span(posts, panes, at)
	_parapet(node, posts, panes)
	return node


func stub(i: int) -> Node3D:
	var node := Node3D.new()
	var posts: Array[Transform3D] = []
	var panes: Array[Transform3D] = []
	for at in border(MOON, PARAPET, SPAN):
		if at.origin.distance_to(BALCONIES[i]) < BALCONY + 0.8:
			posts.append(at)
			panes.append(at * Transform3D(Basis.from_scale(Vector3(SPAN, 0.14, 0.3)), Vector3(SPAN * 0.5, 0.1, 0)))
	node.add_child(_loose(_shape("Post"), _fitting, posts))
	node.add_child(_loose(Build.box(Vector3.ONE), Build.paint(Build.DANGER), panes))
	node.visible = false
	return node


func windows() -> Array[Transform3D]:
	var list: Array[Transform3D] = []
	for row: Array in SIDES:
		for high: float in WINDOWS:
			if high + 5.5 > row[3]:
				continue
			for k in 2:
				list.append(Transform3D(Basis.IDENTITY, Vector3(row[0] * (row[4] + 3.6 + 6.4 * k), high, row[1] + 0.2)))
				list.append(Transform3D(Basis(Vector3.UP, -row[0] * PI / 2.0), Vector3(row[0] * (row[4] - 0.2), high, row[1] - 3.6 - 6.4 * k)))
	return list


func _tower(at: Vector3, size: Vector3) -> void:
	for step: Array in [[1.0, 0.0], [0.72, 7.0]]:
		if step[1] > 0.0 and size.y < 20.0:
			continue
		var tall: float = size.y - BELOW + step[1]
		var node := Build.add(self, _block, _facade, Vector3(at.x, BELOW + tall * 0.5, at.z))
		node.scale = Vector3(size.x * step[0], tall, size.z * step[0])


func _loose(mesh: Mesh, paint: Material, spots: Array[Transform3D]) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = paint
	return node


func _crowd(mesh: Mesh, paint: Material, spots: Array[Transform3D]) -> MultiMeshInstance3D:
	var node := _loose(mesh, paint, spots)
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
		for row in range(-4, 15):
			var at := Vector3(column * PITCH + PITCH * 0.5, 0, -row * PITCH - PITCH * 0.5)
			var wide := Vector2(town.randf_range(9.5, 12.5), town.randf_range(9.5, 12.5))
			var tall := town.randf_range(6.0, 24.0) + (12.0 if row > 8 and town.randf() < 0.3 else 0.0)
			blocks.append(Transform3D(Basis.from_scale(Vector3(wide.x, tall, wide.y)), Vector3(at.x, BELOW + tall * 0.5, at.z)))
			if row < 8:
				units.append(Transform3D(Basis(Vector3.UP, town.randi() % 4 * PI / 2.0), Vector3(at.x + town.randf_range(-2.0, 2.0), BELOW + tall, at.z + town.randf_range(-2.0, 2.0))))
	for row: Array in SIDES + BACK:
		if row[3] is float and row[3] < 20.0:
			var side: bool = row[0] is int
			var at := Vector3(row[0] * (row[4] + 7.0), row[3], row[1] - row[2] * 0.5) if side else Vector3(row[0], row[3], row[1])
			for i in 4:
				units.append(Transform3D(Basis(Vector3.UP, PI * 0.5 * (i % 2)), at + Vector3([-3.6, 3.4, -3.2, 3.6][i], 0, [-3.4, -2.6, 3.0, 3.4][i])))
	_crowd(_block, _facade, blocks).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_crowd(_shape("Machine"), _fitting, units)
	var masts: Array[Transform3D] = []
	for row: Array in BACK:
		if row[3] > 20.0:
			masts.append(Transform3D(Basis.from_scale(Vector3.ONE * 1.6), Vector3(row[0] - 2.0, row[3] + 7.0, row[1])))
	masts.append(Transform3D(Basis.IDENTITY, Vector3(-37.0, 21.0, -19.0)))
	_crowd(_shape("Mast"), _fitting, masts)
	var streets := PlaneMesh.new()
	streets.size = Vector2(420, 400)
	Build.add(self, streets, _avenue, Vector3(0, BELOW, -115))


func _brink() -> void:
	var posts: Array[Transform3D] = []
	var glass: Array[Transform3D] = []
	for i in 23:
		_span(posts, glass, Transform3D(Basis.IDENTITY, Vector3(-28.75 + i * SPAN, 0, BRINK + 0.3)))
	for at in border(MOON, PARAPET, SPAN):
		if not _on_balcony(at * Vector3(SPAN * 0.5, 0, 0), 0.4):
			_span(posts, glass, at)
	_parapet(self, posts, glass)


func _parapet(parent: Node3D, posts: Array[Transform3D], glass: Array[Transform3D]) -> void:
	parent.add_child(_loose(_shape("Post"), _fitting, posts))
	var panes := _loose(Build.box(Vector3.ONE), _crystal, glass)
	panes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(panes)


func _span(posts: Array[Transform3D], glass: Array[Transform3D], at: Transform3D) -> void:
	posts.append(at)
	glass.append(at * Transform3D(Basis.from_scale(Vector3(2.3, 1.1, 0.05)), Vector3(SPAN * 0.5, 0.74, 0)))


func furnish() -> void:
	if _furniture:
		_furniture.free()
	_furniture = Node3D.new()
	add_child(_furniture)
	props.clear()
	var garden := border(MOON, 1.7, 3.3)
	for i in range(0, garden.size(), 2):
		var at := garden[i].origin
		if not _on_balcony(at, 2.5):
			var low := absf(at.x) < 20.0
			_furnish("bench" if i % 4 == 0 else "pot" if low else ["plant", "lamp"][i / 2 % 2], at, garden[i].basis.get_euler().y + PI, i + 20)


func _furnish(kind: String, at: Vector3, turn: float, seed_: int) -> void:
	var node := Flora.potted(seed_, 2.3 + 0.5 * sin(seed_), "cypress" if seed_ % 3 == 0 else "bush") if kind == "plant" else Flora.potted(seed_, 1.25, "bush") if kind == "pot" else bit(kind.capitalize())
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
