extends RefCounted

const LINES := 1080.0
const FINE := 1440.0
const LOW := 0.5
const NEAR := 5.0
const YARD := 24.0
const BLUR := 0.008
const TALL := 1.2
const SEEN := 2048
const COARSE := 0.14
const CROWN := {fan = 300, wall = 40}
const HEAVY := 400

static var _bent := {}
static var _dark := {}
static var _kept: Array[Mesh] = []


static func on() -> bool:
	return RenderingServer.get_current_rendering_method() == "mobile"


static func fit(view: Window, lines := view.size.y) -> void:
	var share := clampf(LINES / lines, 0.4, 1.0) if on() else 1.0
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_SPATIAL if share < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = share
	view.mesh_lod_threshold = 6.0
	view.msaa_3d = Viewport.MSAA_DISABLED if lines * share > FINE else Viewport.MSAA_2X
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_VERY_LOW, false)
	RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_BOX)


static func trim(place: Node) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var held: Array[Mesh] = []
	for node: GeometryInstance3D in place.find_children("*", "GeometryInstance3D", true, false):
		if (node.global_transform * node.get_aabb()).size.y > TALL:
			node.layers |= SEEN
		if node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			continue
		if _slight(node) or node.name.ends_with("Vein") or node.name.ends_with("Glow"):
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif node is MeshInstance3D and node.mesh:
			held.append(node.mesh)
			_understudy(node)
	_kept = held


static func _understudy(node: MeshInstance3D) -> void:
	var hull := node.get_node_or_null("../" + node.name.trim_suffix("Skin") + "Line") as MeshInstance3D
	var paint := node.get_active_material(0)
	var lined := node.skin == null and node.name.ends_with("Skin") and hull != null
	if not lined and _bends(paint) or _corners(node.mesh) < HEAVY * 3:
		return
	var side := BaseMaterial3D.CULL_FRONT if lined else BaseMaterial3D.CULL_BACK
	if not lined and paint is ShaderMaterial and "cull_disabled" in paint.shader.code or paint is BaseMaterial3D and paint.cull_mode == BaseMaterial3D.CULL_DISABLED:
		side = BaseMaterial3D.CULL_DISABLED
	if not _dark.has(side):
		_dark[side] = StandardMaterial3D.new()
		_dark[side].cull_mode = side
	var double := MeshInstance3D.new()
	double.mesh = _bare(hull.mesh if lined else node.mesh, COARSE / node.global_basis.get_scale().x)
	double.skin = node.skin
	double.material_override = _dark[side]
	double.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	double.layers = node.layers
	node.add_child(double)
	if node.skin:
		double.skeleton = double.get_path_to(node.get_node(node.skeleton))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _corners(mesh: Mesh) -> int:
	if not mesh is ArrayMesh:
		return mesh.get_faces().size()
	var count := 0
	for i in mesh.get_surface_count():
		count += maxi(mesh.surface_get_array_index_len(i), 0) if mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_INDEX else mesh.surface_get_array_len(i)
	return count


static func _bends(paint: Material) -> bool:
	if not paint is ShaderMaterial:
		return false
	if not _bent.has(paint.shader):
		_bent[paint.shader] = RegEx.create_from_string("VERTEX(\\.\\w+)?\\s*[-+*]?=").search(paint.shader.code.get_slice("void fragment", 0)) != null
	return _bent[paint.shader]


static func _bare(mesh: Mesh, gap: float) -> Mesh:
	var key := "bare%d" % roundi(gap * 100.0)
	if mesh.has_meta(key):
		return mesh.get_meta(key)
	var whole := ArrayMesh.new()
	for i in mesh.get_surface_count():
		var lists := mesh.surface_get_arrays(i)
		var few := []
		few.resize(Mesh.ARRAY_MAX)
		for part: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_INDEX, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
			few[part] = lists[part]
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, few)
		var sewn := SurfaceTool.new()
		sewn.create_from(plain, 0)
		sewn.deindex()
		sewn.index()
		few = sewn.commit_to_arrays()
		var ladder := ImporterMesh.new()
		ladder.add_surface(Mesh.PRIMITIVE_TRIANGLES, few)
		ladder.generate_lods(60.0, -1.0, [])
		var steps := {}
		for k in ladder.get_surface_lod_count(0):
			if ladder.get_surface_lod_size(0, k) < gap:
				few[Mesh.ARRAY_INDEX] = ladder.get_surface_lod_indices(0, k)
			else:
				steps[ladder.get_surface_lod_size(0, k)] = ladder.get_surface_lod_indices(0, k)
		whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, few, [], steps)
	mesh.set_meta(key, whole)
	return whole


static func _slight(node: GeometryInstance3D) -> bool:
	var size := Vector3.ZERO
	if node is MeshInstance3D and node.mesh and node.skin == null:
		size = node.mesh.get_aabb().size * node.global_basis.get_scale()
	elif node is MultiMeshInstance3D and node.multimesh.mesh and node.multimesh.instance_count and node.custom_aabb == AABB():
		size = node.multimesh.mesh.get_aabb().size * node.global_basis.get_scale() * node.multimesh.get_instance_transform(0).basis.get_scale()
	else:
		return false
	return size.x + size.y + size.z - size[size.max_axis_index()] - size[size.min_axis_index()] < LOW


static func slim(node: MultiMeshInstance3D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var crowd := node.multimesh
	var piles := {}
	for i in crowd.instance_count:
		var at := node.transform * crowd.get_instance_transform(i)
		var size := at.basis.get_scale()[at.basis.get_scale().max_axis_index()]
		var far := maxf(Vector2(at.origin.x, at.origin.z).length() - YARD, NEAR)
		var level := _level(crowd.mesh, far * BLUR / size)
		var key := Vector2i(level, int(size * crowd.mesh.get_aabb().get_longest_axis_size() < LOW))
		piles.get_or_add(key, []).append(i)
	for key: Vector2i in piles:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = crowd.use_custom_data
		many.mesh = coarse(crowd.mesh, key.x)
		many.instance_count = piles[key].size()
		for i in many.instance_count:
			many.set_instance_transform(i, crowd.get_instance_transform(piles[key][i]))
			if many.use_custom_data:
				many.set_instance_custom_data(i, crowd.get_instance_custom_data(piles[key][i]))
		var part: MultiMeshInstance3D = node.duplicate()
		part.multimesh = many
		if key.y:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_sibling(part)
	node.queue_free()


static func _level(mesh: Mesh, gap: float) -> int:
	if not mesh.has_meta("steps"):
		mesh.set_meta("steps", RenderingServer.mesh_get_surface(mesh.get_rid(), 0).get("lods", []).map(func(lod: Dictionary) -> float: return lod.edge_length))
	return mesh.get_meta("steps").filter(func(size: float) -> bool: return size < gap).size()


static func coarse(mesh: Mesh, level: int) -> Mesh:
	if level == 0:
		return mesh
	var key := "coarse%d" % level
	if not mesh.has_meta(key):
		var whole := RenderingServer.mesh_get_surface(mesh.get_rid(), 0)
		var bytes: PackedByteArray = whole.lods[level - 1].index_data
		var lists := mesh.surface_get_arrays(0)
		var list := PackedInt32Array()
		var step := 4 if whole.vertex_count > 65535 else 2
		for i in bytes.size() / step:
			list.append(bytes.decode_u32(i * step) if step == 4 else bytes.decode_u16(i * step))
		lists[Mesh.ARRAY_INDEX] = list
		var thin := ArrayMesh.new()
		thin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, lists)
		thin.surface_set_material(0, mesh.surface_get_material(0))
		mesh.set_meta(key, thin)
	return mesh.get_meta(key)


static func thin(spots: Array[Transform3D]) -> Array[Transform3D]:
	var few: Array[Transform3D] = []
	for i in range(0, spots.size(), 2):
		few.append(spots[i].scaled_local(Vector3.ONE * 1.32))
	return few
