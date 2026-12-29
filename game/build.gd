extends RefCounted

const CRIMSON := Color("d8122f")
const DANGER := Color("ffa008")
const ACT := Color("7ff4ff")
const INK := Color("0d0a18")
const ICHOR := Color("ffd36a")
const MOLTEN := Color(2.6, 1.6, 0.35)
const ELEMENTS := {
	fire = [Color("fff0a0"), Color("ff8a12"), Color("d62406")], cold = [Color("ffffff"), Color("a6dcff"), Color("4a86d8")],
	lightning = [Color("ffffff"), Color("6aa8ff"), Color("2a48e8")], acid = [Color("f4ffb0"), Color("bdf01c"), Color("5c8a06")],
	poison = [Color("f6c8ff"), Color("b545f2"), Color("5a1696")], stone = [Color("fff6d0"), Color("ffcf5a"), Color("8d8a7c")],
}
const GASH := Color(2.4, 0.12, 0.4)
const WORLD := 1
const ACTORS := 2
const WATER := 4
const WALLS := 128
const PROPS := 256
const EARTH := 512
const SUN := 1024
const FLESH := 32768


static func paint(color: Color, glow := false, outline := Color.TRANSPARENT, width := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.disable_fog = glow or width > 0.0
	if glow:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if width > 0.0:
		var edge := paint(outline, true)
		edge.cull_mode = BaseMaterial3D.CULL_FRONT
		edge.grow = true
		edge.grow_amount = width
		m.next_pass = edge
	return m


static func cue(tint: Color, width := 0.0) -> ShaderMaterial:
	return shade(preload("res://shaders/cue.gdshader"), {tint = tint, width = width})


static func hue(element: String) -> Color:
	return ELEMENTS[element][1] if element != "" else DANGER


static func ramp(shader: Shader, element: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	for i in 3:
		m.set_shader_parameter(["core", "body", "edge"][i], ELEMENTS[element][i])
	return m


static func add(parent: Node, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	node.rotation = rot
	parent.add_child(node)
	return node


static func stone(tint: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/stone.gdshader")
	m.set_shader_parameter("tint", tint)
	return m


static func shade(shader: Shader, values := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	for key: String in values:
		m.set_shader_parameter(key, values[key])
	return m


static func cast(part: Node3D, react := Color.BLACK, stripe := 0.0) -> Node3D:
	var m := shade(preload("res://shaders/cast.gdshader"), {react = react, stripe = stripe})
	for mesh: MeshInstance3D in part.find_children("*Skin", "MeshInstance3D", true, false):
		mesh.material_override = m
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return part


static func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func quilt(whole: Rect2, dense: Rect2, near: float, far: float) -> ArrayMesh:
	var rows := [_cuts(whole, dense, 0, near, far), _cuts(whole, dense, 1, near, far)]
	var wide: int = rows[0].size()
	var points := PackedVector3Array()
	var ups := PackedVector3Array()
	var order := PackedInt32Array()
	for z: float in rows[1]:
		for x: float in rows[0]:
			points.append(Vector3(x, 0, z))
			ups.append(Vector3.UP)
	for k: int in rows[1].size() - 1:
		for i in wide - 1:
			var at := k * wide + i
			order.append_array([at, at + 1, at + wide, at + 1, at + wide + 1, at + wide])
	var lists := []
	lists.resize(Mesh.ARRAY_MAX)
	lists[Mesh.ARRAY_VERTEX] = points
	lists[Mesh.ARRAY_NORMAL] = ups
	lists[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, lists)
	mesh.custom_aabb = AABB(Vector3(whole.position.x, -2, whole.position.y), Vector3(whole.size.x, 4, whole.size.y))
	return mesh


static func _cuts(whole: Rect2, dense: Rect2, side: int, near: float, far: float) -> PackedFloat32Array:
	var cuts := PackedFloat32Array([whole.position[side]])
	while cuts[-1] < whole.end[side] - 0.01:
		var at: float = cuts[-1]
		var inside: bool = at >= dense.position[side] - 0.01 and at < dense.end[side] - 0.01
		var stop: float = dense.position[side] if at < dense.position[side] - 0.01 else dense.end[side] if inside else whole.end[side]
		cuts.append(minf(at + (near if inside else far), stop))
	return cuts


static func ball(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 12
	m.rings = 6
	return m


static func hoop(inner: float, outer: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 64
	m.ring_segments = 4
	return m


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


static func level(v: Vector2) -> Vector3:
	return Vector3(v.x, 0.0, v.y)


static func parts(path: String) -> Dictionary:
	var scene: Node = load(path).instantiate()
	var found := {}
	for part in scene.get_children():
		scene.remove_child(part)
		part.owner = null
		found[String(part.name)] = part
		for mesh: MeshInstance3D in part.get_children():
			mesh.owner = null
			mesh.material_override = _part_paint(mesh.mesh.surface_get_material(0).resource_name)
			if mesh.name.ends_with("Line"):
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.free()
	return found


static func _part_paint(kind: String) -> StandardMaterial3D:
	if kind == "Line":
		return paint(INK, true)
	var m := paint(Color.WHITE, kind == "Glow")
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	if kind == "Skin":
		m.roughness = 0.62
		m.metallic = 0.15
	else:
		m.albedo_color = Color(1.7, 1.7, 1.7)
	return m
