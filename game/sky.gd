extends Node3D

const Build = preload("res://build.gd")
const SKY = preload("res://shaders/sky.gdshader")
const SHADE = preload("res://shaders/shade.gdshader")
const Lean = preload("res://lean.gd")
const Dome = preload("res://dome.gd")
const SKY_LEAN = preload("res://shaders/sky_lean.gdshader")
const AIR = preload("res://shaders/air.gdshader")
const CUBE := 16
const HAZE := 0.11
const VEIL := {Talos = 2.4, Hydra = 2.8, Minotaur = 0.7, Medusa = 1.8}
const PUFFS := 84
const SKYLINE := -80.0
const BANKS := {Talos = AABB(Vector3(-70, -6, -92), Vector3(140, 48, 76)), Hydra = AABB(Vector3(-80, -6, -92), Vector3(160, 44, 80)), Minotaur = AABB(Vector3(-38, -2, -36), Vector3(76, 34, 60)), Medusa = AABB(Vector3(-90, -46, -96), Vector3(180, 58, 78))}
const LOOKS := {
	Talos = [
		{sun = Color("ffdcae"), fill = Color("86a4ff"), lift = 0.2, glow = Color("ffdcae"), mist = Color("fff0dc"), power = 5.0, high = 37.0, turn = -168.0, shaft = 1.4, dust = Vector3(0.05, 0.075, 0.11), veil = Color("86a4e4"), shade = Color("7f92c4"), glare = 4.0, cover = 0.5, pace = 0.0012, gloom = 0.6, ambient = 0.8, fog = 0.0007, bank = 0.009, cool = Color("b4c4ff"), warm = Color("fff0d8"), rich = 1.06, rim = Color("ffe0b8"), open = 0.85, far = 170.0, stage = 0.55},
		{sun = Color("ffcb90"), fill = Color("6c96ff"), lift = 0.26, glow = Color("ffa850"), mist = Color("c8bcb4"), power = 5.2, high = 34.0, turn = -169.5, shaft = 1.25, dust = Vector3(0.05, 0.1, 0.27), veil = Color("56699a"), shade = Color("6a64a0"), glare = 3.8, cover = 0.55, pace = 0.0026, gloom = 0.66, ambient = 0.65, fog = 0.0009, bank = 0.0075, cool = Color("a8acff"), warm = Color("ffe2bc"), rich = 1.04, rim = Color("ffb27a"), open = 0.45, far = 170.0, stage = 0.6},
		{sun = Color("ffc4a0"), fill = Color("6c8ed0"), lift = 0.42, glow = Color("ff3a0c"), mist = Color("98a0b0"), power = 5.2, high = 30.0, turn = -171.0, shaft = 1.1, dust = Vector3(0.04, 0.17, 0.46), veil = Color("2a3a54"), shade = Color("1c1430"), glare = 3.0, cover = 0.63, pace = 0.009, gloom = 0.72, ambient = 0.5, fog = 0.0011, bank = 0.0058, cool = Color("8cb0ff"), warm = Color("ffd4b4"), rich = 1.0, rim = Color("ff9a70"), open = 0.32, far = 170.0, stage = 0.7},
	],
	Hydra = [
		{sun = Color("f6f0d4"), fill = Color("78c8e0"), lift = 0.26, glow = Color("f4f0da"), mist = Color("e6efec"), power = 4.0, high = 42.0, turn = -152.0, shaft = 1.4, dust = Vector3(0.1, 0.105, 0.11), veil = Color("78b4bc"), shade = Color("7c9aa4"), glare = 3.0, cover = 0.62, pace = 0.0022, gloom = 0.6, ambient = 0.85, fog = 0.0009, bank = 0.009, cool = Color("a8d8e4"), warm = Color("fff6dc"), rich = 1.06, rim = Color("9fe6ff"), open = 0.85, far = 170.0, stage = 0.5},
		{sun = Color("ffc498"), fill = Color("5cb0f0"), lift = 0.3, glow = Color("ffa060"), mist = Color("9cbabe"), power = 4.2, high = 37.0, turn = -155.0, shaft = 1.05, dust = Vector3(0.07, 0.11, 0.2), veil = Color("3c6c78"), shade = Color("40586c"), glare = 3.0, cover = 0.66, pace = 0.0045, gloom = 0.66, ambient = 0.7, fog = 0.0011, bank = 0.005, cool = Color("98b0f0"), warm = Color("ffe0cc"), rich = 1.04, rim = Color("a8c8ff"), open = 0.3, far = 170.0, stage = 0.55},
		{sun = Color("ffd0a4"), fill = Color("46a4cc"), lift = 0.46, glow = Color("ff6a1c"), mist = Color("88a8ae"), power = 4.8, high = 31.0, turn = -158.0, shaft = 0.9, dust = Vector3(0.05, 0.12, 0.26), veil = Color("1a434c"), shade = Color("10282e"), glare = 2.8, cover = 0.66, pace = 0.013, gloom = 0.72, ambient = 0.55, fog = 0.0012, bank = 0.0042, cool = Color("70c8e0"), warm = Color("ffd0b8"), rich = 1.0, rim = Color("8fd0ff"), open = 0.25, far = 170.0, stage = 0.65},
	],
	Minotaur = [
		{sun = Color("fff0d4"), fill = Color("8fa8ff"), lift = 0.24, glow = Color("fff0d4"), mist = Color("f0eef0"), power = 4.6, high = 47.0, turn = -150.0, shaft = 1.4, dust = Vector3(0.05, 0.06, 0.08), veil = Color("a4b4e0"), shade = Color("98a8d0"), glare = 3.2, cover = 0.5, pace = 0.0, gloom = 0.0, ambient = 0.7, fog = 0.0006, bank = 0.0045, cool = Color("b4c0f4"), warm = Color("fff2da"), rich = 1.05, rim = Color("dfe4ff"), open = 0.2, far = 170.0, stage = 0.7},
		{sun = Color("f6f0ee"), fill = Color("8098d8"), lift = 0.32, glow = Color("ffa860"), mist = Color("b0b4c0"), power = 4.8, high = 43.0, turn = -154.0, shaft = 1.1, dust = Vector3(0.05, 0.09, 0.2), veil = Color("8078cc"), shade = Color("7870b0"), glare = 3.0, cover = 0.5, pace = 0.0, gloom = 0.0, ambient = 0.6, fog = 0.0007, bank = 0.0035, cool = Color("a8a4fa"), warm = Color("f2f0f0"), rich = 1.03, rim = Color("cfc8ff"), open = 0.05, far = 170.0, stage = 0.7},
		{sun = Color("eeeefa"), fill = Color("7c94c8"), lift = 0.48, glow = Color("ff5414"), mist = Color("98a0b4"), power = 5.0, high = 39.0, turn = -158.0, shaft = 1.0, dust = Vector3(0.04, 0.16, 0.32), veil = Color("1a2c78"), shade = Color("101c60"), glare = 2.6, cover = 0.5, pace = 0.0, gloom = 0.0, ambient = 0.5, fog = 0.0006, bank = 0.0035, cool = Color("94aeec"), warm = Color("f0eff2"), rich = 1.0, rim = Color("a8b0ff"), open = 0.0, far = 170.0, stage = 0.75},
	],
	Medusa = [
		{sun = Color("fff0d2"), fill = Color("80b8ff"), lift = 0.16, glow = Color("fff0d8"), mist = Color("e8f0fa"), power = 4.6, high = 38.0, turn = -132.0, shaft = 1.4, dust = Vector3(0.025, 0.035, 0.045), veil = Color("74b0f4"), shade = Color("9cb8dc"), glare = 3.8, cover = 0.42, pace = 0.0014, gloom = 0.6, ambient = 0.8, fog = 0.0002, bank = 0.004, cool = Color("acd0ff"), warm = Color("fff4e0"), rich = 1.06, rim = Color("cfe4ff"), open = 0.85, far = 300.0, stage = 0.5},
		{sun = Color("ffca88"), fill = Color("6ca0ff"), lift = 0.24, glow = Color("ffac50"), mist = Color("c4c6d2"), power = 4.6, high = 33.0, turn = -138.0, shaft = 1.2, dust = Vector3(0.04, 0.08, 0.22), veil = Color("566090"), shade = Color("7478b4"), glare = 2.8, cover = 0.49, pace = 0.003, gloom = 0.66, ambient = 0.65, fog = 0.0004, bank = 0.005, cool = Color("a4b0ff"), warm = Color("ffe6c0"), rich = 1.04, rim = Color("ffd8b0"), open = 0.25, far = 230.0, stage = 0.55},
		{sun = Color("ffc8a8"), fill = Color("6890f8"), lift = 0.4, glow = Color("ff7c54"), mist = Color("8096bc"), power = 5.0, high = 28.0, turn = -145.0, shaft = 1.0, dust = Vector3(0.05, 0.13, 0.2), veil = Color("424660"), shade = Color("2a1858"), glare = 2.4, cover = 0.6, pace = 0.01, gloom = 0.72, ambient = 0.52, fog = 0.0004, bank = 0.0042, cool = Color("9aa0ff"), warm = Color("ffd2a8"), rich = 1.0, rim = Color("b8b4ff"), open = 0.1, far = 205.0, stage = 0.65},
	],
}

static var _puff: NoiseTexture3D

var env := Environment.new()
var sun := DirectionalLight3D.new()
var stage := DirectionalLight3D.new()
var edge := DirectionalLight3D.new()
var fill := DirectionalLight3D.new()
var look := {}
var lid: MultiMeshInstance3D

var _plan: Array
var _paint := ShaderMaterial.new()
var _shade := ShaderMaterial.new()
var _bank := FogMaterial.new()
var _where: AABB
var _veil := 1.0
var _drift := 0.0
var _last := Vector2.INF
var _air_paint: ShaderMaterial
var _dome: Dome


static func puff() -> NoiseTexture3D:
	if _puff == null:
		_puff = NoiseTexture3D.new()
		_puff.width = 64
		_puff.height = 64
		_puff.depth = 64
		_puff.seamless = true
		_puff.noise = FastNoiseLite.new()
		_puff.noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_puff.noise.frequency = 0.045
		_puff.noise.fractal_octaves = 4
	return _puff


func _init(title: String) -> void:
	_plan = LOOKS[title]
	_where = BANKS[title]
	_veil = VEIL[title]


func _ready() -> void:
	_paint.shader = SKY_LEAN if Lean.on() else SKY
	if Lean.on():
		_dome = Dome.new(_paint)
		add_child(_dome)
	_feed("puff", puff())
	_air()
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	sun.light_angular_distance = 0.6
	sun.light_specular = 0.45
	sun.shadow_enabled = true
	sun.shadow_blur = 1.0
	sun.directional_shadow_max_distance = 110.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.42
	sun.directional_shadow_pancake_size = 150.0
	add_child(sun)
	stage.rotation_degrees = Vector3(-38, 18, 0)
	stage.light_color = Color("fff0dc")
	edge.rotation_degrees = Vector3(-24, 152, 0)
	edge.light_energy = 1.3
	stage.light_cull_mask = Build.ACTORS
	edge.light_cull_mask = Build.ACTORS
	fill.rotation_degrees = Vector3(-66, 20, 0)
	fill.light_specular = 0.15
	fill.light_indirect_energy = 0.0
	for light: DirectionalLight3D in [stage, edge, fill]:
		light.light_volumetric_fog_energy = 0.0
		light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		add_child(light)
	var bank := FogVolume.new()
	bank.position = _where.get_center()
	bank.size = _where.size
	bank.material = _bank
	_bank.edge_fade = 0.45
	add_child(bank)
	_cover()
	if Lean.on():
		_thin()
	get_parent().ready.connect(_open, CONNECT_ONE_SHOT)
	blend(0.0, 0.0)


func _open() -> void:
	for mesh: GeometryInstance3D in get_parent().find_children("*", "GeometryInstance3D", true, false):
		if mesh != lid and (mesh.global_transform * mesh.get_aabb()).end.z < SKYLINE:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _cover() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.01
	disc.radial_segments = 14
	disc.rings = 0
	var heap := MultiMesh.new()
	heap.transform_format = MultiMesh.TRANSFORM_3D
	heap.use_custom_data = true
	heap.mesh = disc
	heap.instance_count = PUFFS
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	for i in PUFFS:
		heap.set_instance_transform(i, Transform3D())
		heap.set_instance_custom_data(i, Color(luck.randf(), luck.randf(), luck.randf(), luck.randf()))
	lid = MultiMeshInstance3D.new()
	lid.multimesh = heap
	_shade.shader = SHADE
	lid.material_override = _shade
	lid.custom_aabb = AABB(Vector3(-200, 0, -260), Vector3(400, 60, 400))
	lid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	lid.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(lid)


func _air() -> void:
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = _paint
	env.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	env.sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 48.0
	env.fog_density = 1.0
	env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.2
	env.tonemap_agx_contrast = 1.5
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.2
	env.set_glow_level(4, 0.2)
	if Lean.on():
		return
	env.ssao_enabled = true
	env.ssao_radius = 2.6
	env.ssao_intensity = 2.8
	env.ssao_power = 1.5
	env.ssao_light_affect = 0.2
	env.ssil_enabled = true
	env.ssil_radius = 6.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_anisotropy = 0.3
	env.volumetric_fog_length = 125.0
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_sky_affect = 1.0
	env.sdfgi_enabled = true
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.4
	env.sdfgi_use_occlusion = true
	env.sdfgi_bounce_feedback = 0.4


func _thin() -> void:
	env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	sun.light_angular_distance = 0.0
	env.adjustment_enabled = true
	_air_paint = Build.shade(AIR, {low = _where.position, high = _where.end})
	_air_paint.render_priority = Material.RENDER_PRIORITY_MIN
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE
	var node := Build.add(self, sheet, _air_paint)
	node.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	node.layers = Build.SUN
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


func _cube() -> ImageTexture3D:
	const LUMA := Vector3(0.2126, 0.7152, 0.0722)
	var cool := Vector3(look.cool.srgb_to_linear().r, look.cool.srgb_to_linear().g, look.cool.srgb_to_linear().b)
	var warm := Vector3(look.warm.srgb_to_linear().r, look.warm.srgb_to_linear().g, look.warm.srgb_to_linear().b)
	cool /= cool.dot(LUMA)
	warm /= warm.dot(LUMA)
	var layers: Array[Image] = []
	for b in CUBE:
		var bytes := PackedByteArray()
		for g in CUBE:
			for r in CUBE:
				var shot := Vector3(r, g, b) / (CUBE - 1.0)
				shot *= Vector3.ONE.lerp(cool.lerp(warm, smoothstep(0.02, 0.62, shot.dot(LUMA))), 0.28)
				shot = (Vector3.ONE * shot.dot(LUMA)).lerp(shot, look.rich).clampf(0.0, 1.0) * 255.0
				bytes.append_array([roundi(shot.x), roundi(shot.y), roundi(shot.z)])
		layers.append(Image.create_from_data(CUBE, CUBE, false, Image.FORMAT_RGB8, bytes))
	var cube := ImageTexture3D.new()
	cube.create(Image.FORMAT_RGB8, CUBE, CUBE, CUBE, false, layers)
	return cube


func blend(fury: float, dread: float) -> void:
	if _last == Vector2(fury, dread):
		return
	_last = Vector2(fury, dread)
	for key: String in _plan[0]:
		look[key] = lerp(lerp(_plan[0][key], _plan[1][key], fury), _plan[2][key], dread)
	sun.rotation_degrees = Vector3(-look.high, look.turn, 0)
	sun.light_color = look.sun
	sun.light_energy = look.power
	sun.light_volumetric_fog_energy = look.shaft
	stage.light_energy = look.stage
	edge.light_color = look.rim
	fill.light_color = look.fill
	fill.light_energy = look.lift
	env.ambient_light_energy = look.ambient
	env.volumetric_fog_density = look.fog
	env.fog_light_color = look.veil
	env.fog_aerial_perspective = look.open
	env.fog_depth_end = look.far
	_feed("sun", sun.basis.z)
	_feed("light", look.glow)
	env.volumetric_fog_albedo = look.mist
	_bank.albedo = look.mist
	_feed("power", look.glare)
	_feed("low", maxf(fury, dread))
	for key: String in ["dust", "veil", "shade", "cover"]:
		_feed(key, look[key])
	_shade.set_shader_parameter("sun", sun.basis.z)
	_shade.set_shader_parameter("cover", look.gloom)
	if _air_paint:
		env.adjustment_color_correction = _cube()
		_air_paint.set_shader_parameter("mist", look.mist * look.sun * look.shaft * look.power * HAZE)
		_air_paint.set_shader_parameter("thin", look.fog * _veil)


func _feed(key: String, value: Variant) -> void:
	if _dome:
		_dome.feed(key, value)
	else:
		_paint.set_shader_parameter(key, value)


func grade(film: ShaderMaterial) -> void:
	for key: String in ["cool", "warm", "rich"]:
		film.set_shader_parameter(key, look[key])


func _process(delta: float) -> void:
	_drift += delta * look.pace
	var eye := get_viewport().get_camera_3d()
	_bank.density = look.bank * (1.0 - 0.75 * smoothstep(26.0, 38.0, eye.position.y if eye else 0.0))
	if _air_paint:
		_air_paint.set_shader_parameter("thick", _bank.density * _veil)
	if _dome:
		_dome.drift = _drift
	else:
		_paint.set_shader_parameter("drift", _drift)
	_shade.set_shader_parameter("drift", _drift)
