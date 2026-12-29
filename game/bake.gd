extends Node

const Lean = preload("res://lean.gd")
const WIDE := [4096, 4096, 2048]
const PAGES := 3

static var _codes := {}

var _node: MeshInstance3D
var _values: Dictionary
var _done: Callable


static func lay(node: MeshInstance3D, whole: Rect2, dense: Rect2, done := Callable()) -> void:
	if not Lean.on() or DisplayServer.get_name() == "headless":
		return
	var baker := new()
	baker._node = node
	baker._done = done
	baker._values = {whole = Vector4(whole.position.x, whole.position.y, whole.end.x, whole.end.y), dense = Vector4(dense.position.x, dense.position.y, dense.end.x, dense.end.y)}
	node.add_child(baker)


static func _kind(from: Shader, word: String) -> Shader:
	var key := from.resource_path + word
	if not _codes.has(key):
		_codes[key] = Shader.new()
		_codes[key].code = "#define %s\n%s" % [word, from.code.replace("#include \"", "#include \"res://shaders/")]
	return _codes[key]


func _ready() -> void:
	var paint: ShaderMaterial = _node.get_active_material(0)
	for row: Dictionary in paint.shader.get_shader_uniform_list():
		var value: Variant = paint.get_shader_parameter(row.name)
		if value is NoiseTexture2D:
			while value.get_image() == null:
				await get_tree().process_frame
	var views := []
	for page in PAGES:
		var view := SubViewport.new()
		view.size = Vector2i.ONE * WIDE[page]
		view.own_world_3d = true
		view.msaa_3d = Viewport.MSAA_DISABLED
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		var eye := Camera3D.new()
		eye.projection = Camera3D.PROJECTION_ORTHOGONAL
		eye.size = 400.0
		eye.far = 200.0
		eye.position = Vector3(0, 100, 0)
		eye.rotation.x = -PI / 2.0
		eye.environment = Environment.new()
		eye.environment.background_mode = Environment.BG_COLOR
		eye.environment.background_color = Color.BLACK
		eye.environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
		eye.environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		var sheet := MeshInstance3D.new()
		sheet.mesh = _node.mesh
		sheet.position = _node.global_position
		sheet.material_override = paint.duplicate()
		sheet.material_override.shader = _kind(paint.shader, "BAKE")
		for key: String in _values:
			sheet.material_override.set_shader_parameter(key, _values[key])
		sheet.material_override.set_shader_parameter("page", page)
		view.add_child(eye)
		view.add_child(sheet)
		add_child(view)
		views.append(view)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var pages := []
	for view: SubViewport in views:
		var image := view.get_texture().get_image()
		image.generate_mipmaps()
		pages.append(ImageTexture.create_from_image(image))
	var flat: ShaderMaterial = paint.duplicate()
	flat.shader = _kind(paint.shader, "BAKED")
	for key: String in _values:
		flat.set_shader_parameter(key, _values[key])
	flat.set_shader_parameter("pages", pages)
	_node.material_override = flat
	if _done:
		_done.call(flat)
	queue_free()
