extends SubViewport

const Build = preload("res://build.gd")
const Ripples = preload("res://ripples.gd")
const Lean = preload("res://lean.gd")
const SIZE := Vector2i(640, 360)
const REACH := 100.0
const LOWEST := 0.4
const MARGIN := 4.0
const BASIN := Rect2(-40.0, -30.0, 80.0, 50.0)
const STEP := 0.4
const FAR := 260.0
const HEAD := NodePath("Reflection")
const SHARED := ["ambient_light_energy", "fog_light_color", "fog_depth_end", "fog_aerial_perspective"]

static var _chop: NoiseTexture2D
static var _web: NoiseTexture2D

var _lens := Camera3D.new()
var _still := {}
var _wet := {}
var _basin: Ripples
var _clock := 0
var _from: Environment
var _tick := -1


static func of(main: Node) -> SubViewport:
	if main.has_node(HEAD):
		return main.get_node(HEAD)
	var node := new()
	node.name = String(HEAD)
	node._basin = Ripples.new(BASIN, Vector2i(640, 400), Vector4.ONE)
	main.add_child(node)
	node._lens.cull_mask &= ~Build.SUN
	return node


static func dress(paint: ShaderMaterial) -> void:
	if _chop == null:
		_chop = _noise(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.012)
		_chop.as_normal_map = true
		_chop.bump_strength = 7.0
		_web = _noise(FastNoiseLite.TYPE_CELLULAR, 0.03)
		_web.noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		_web.noise.cellular_jitter = 1.0
		_web.noise.fractal_type = FastNoiseLite.FRACTAL_NONE
		_web.noise.domain_warp_enabled = true
		_web.noise.domain_warp_amplitude = 14.0
		_web.noise.domain_warp_frequency = 0.02
	paint.set_shader_parameter("chop_map", _chop)
	paint.set_shader_parameter("web_map", _web)


static func _noise(kind: FastNoiseLite.NoiseType, often: float) -> NoiseTexture2D:
	var map := NoiseTexture2D.new()
	map.width = 512
	map.height = 512
	map.seamless = true
	map.seamless_blend_skirt = 0.3
	map.noise = FastNoiseLite.new()
	map.noise.noise_type = kind
	map.noise.frequency = often
	map.noise.fractal_octaves = 4
	return map


func _ready() -> void:
	size = SIZE
	use_hdr_2d = true
	msaa_3d = Viewport.MSAA_DISABLED
	positional_shadow_atlas_size = 0
	mesh_lod_threshold = 6.0
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	_lens.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_lens.cull_mask = Lean.SEEN | Build.ACTORS
	add_child(_lens)


func lay(node: Node3D, paint: ShaderMaterial, wide: Vector2) -> void:
	dress(paint)
	if DisplayServer.get_name() != "headless":
		paint.set_shader_parameter("mirror", get_texture())
	_still[node] = wide


func soak(node: Node3D, paint: ShaderMaterial, wide: Vector2) -> void:
	lay(node, paint, wide)
	paint.set_shader_parameter("pool", Vector4(BASIN.position.x, BASIN.position.y, BASIN.size.x, BASIN.size.y))
	_wet[node] = paint


func _physics_process(_delta: float) -> void:
	for nodes: Dictionary in [_still, _wet]:
		for node: Variant in nodes.keys():
			if not is_instance_valid(node):
				nodes.erase(node)
	var paints := _wet.keys().filter(func(node: Node3D) -> bool: return node.is_inside_tree()).map(func(node: Node3D) -> ShaderMaterial: return _wet[node])
	if paints.is_empty():
		return
	_clock += 1
	_tread()
	_basin.tick(paints)
	for paint: ShaderMaterial in paints:
		paint.set_shader_parameter("clock", _clock / 60.0)


func _tread() -> void:
	var main := get_parent()
	if main.player.position.y < STEP:
		_basin.wade("hero", main.player.position, 0.4)
	if "feet" in main.titan:
		for foot: Variant in main.titan.feet:
			if foot is Object and foot.pos.y < STEP * 2.0:
				_basin.wade(foot, foot.pos, 1.8)
	for node in _basin.caught(main.hazards._items):
		_basin.drop(node.position, -0.2, 0.35)


func _process(_delta: float) -> void:
	var eye := get_parent().get_viewport().get_camera_3d()
	if eye == null or DisplayServer.get_name() == "headless":
		return
	var seen := _seen(eye)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if seen.has_area() else SubViewport.UPDATE_DISABLED
	if not seen.has_area():
		return
	if Engine.get_physics_frames() == _tick:
		render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_tick = Engine.get_physics_frames()
	get_parent().street._sun.layers = Build.SUN
	_match(eye.get_world_3d().environment)
	_aim(eye.get_global_transform_interpolated().origin, seen)


func _seen(eye: Camera3D) -> Rect2:
	var from := eye.get_global_transform_interpolated().origin
	var view := Rect2()
	if from.y < LOWEST:
		return view
	var screen := eye.get_viewport().get_visible_rect().size
	for i in 4:
		var way := eye.project_ray_normal(screen * Vector2(i % 2, i / 2))
		var flat := Vector2(way.x, way.z)
		var far := minf(from.y / maxf(-way.y, 0.0001), REACH / maxf(flat.length(), 0.0001))
		var spot := Rect2(Vector2(from.x, from.z) + flat * far, Vector2.ZERO)
		view = spot if i == 0 else view.merge(spot)
	view = view.grow(MARGIN)
	var seen := Rect2()
	for node: Variant in _still.keys():
		if not is_instance_valid(node) or not node.is_inside_tree() or not node.is_visible_in_tree():
			continue
		var part := view.intersection(Rect2(Vector2(node.global_position.x, node.global_position.z) - _still[node] * 0.5, _still[node]))
		if part.has_area():
			seen = seen.merge(part) if seen.has_area() else part
	return seen


func _aim(from: Vector3, seen: Rect2) -> void:
	var middle := seen.get_center()
	var tall := maxf(seen.size.y, seen.size.x * SIZE.y / SIZE.x)
	var gap := from - Vector3(middle.x, 0.0, middle.y)
	_lens.global_transform = Transform3D(Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN), Vector3(from.x, -from.y, from.z))
	_lens.set_frustum(tall, Vector2(gap.x, gap.z), from.y, from.y + FAR)
	RenderingServer.global_shader_parameter_set("mirror_rect", Vector4(middle.x, middle.y, tall * SIZE.x / SIZE.y, tall))


func _match(env: Environment) -> void:
	if env != _from:
		_from = env
		_lens.environment = env.duplicate()
		_lens.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		for effect: String in ["glow_enabled", "volumetric_fog_enabled", "adjustment_enabled"]:
			_lens.environment.set(effect, false)
	for title: String in SHARED:
		_lens.environment.set(title, env.get(title))
