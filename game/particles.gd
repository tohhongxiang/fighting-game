extends RefCounted

const Build = preload("res://build.gd")
const GLOW = preload("res://assets/fx/flare_01.png")
const SHEET = preload("res://assets/fx/marks/smoke.png")
const LIT = preload("res://shaders/puff.gdshader")
const SPARKLE = preload("res://shaders/spark.gdshader")
const RUBBLE = preload("res://shaders/rubble.gdshader")
const DROP = preload("res://shaders/drop.gdshader")

const PALE := [Color(1.0, 1.0, 1.0, 1.0), Color(0.94, 0.94, 0.96, 0.7), Color(0.88, 0.88, 0.92, 0.0)]
const FIRE := [Color(1.9, 1.2, 0.5, 1.0), Color(1.6, 0.5, 0.08, 0.9), Color(0.5, 0.08, 0.02, 0.0)]
const HEAT := [Color(2.2, 1.5, 0.7), Color(2.0, 0.6, 0.1), Color(0.6, 0.1, 0.0, 0.0)]
const WHITE := [Color(2.0, 2.0, 2.0, 1.0), Color(1.4, 1.4, 1.4, 0.8), Color(1, 1, 1, 0.0)]
const SPARK := [Color(1.5, 1.5, 1.5, 1.0), Color(0.75, 0.75, 0.75, 0.7), Color(0.4, 0.4, 0.4, 0.0)]
const COAL := [Color(0.3, 0.28, 0.33, 0.0), Color(0.36, 0.34, 0.4, 0.6), Color(0.5, 0.5, 0.58, 0.0)]
const BLAZE := [Color(2.6, 1.7, 0.6, 1.0), Color(1.0, 0.35, 0.1, 0.8), Color(0.35, 0.33, 0.38, 0.5), Color(0.5, 0.5, 0.55, 0.0)]

const STREAK := 14.0

const LOOKS := {
	dust_ring = {amount = 26, life = 1.5, puff = true, colors = PALE, size = [2.0, 3.6], grow = [0.3, 1.0, 1.35], ring = 1.0, out = [4.0, 9.0], drag = [5.0, 8.0], pull = 0.7, spin = 30.0},
	plume = {amount = 18, life = 1.0, puff = true, colors = PALE, size = [1.2, 2.4], grow = [0.25, 1.0, 1.5], speed = [8.0, 19.0], spread = 24.0, drag = [13.0, 19.0], spin = 60.0},
	debris = {amount = 30, life = 1.25, rock = true, colors = [Color.WHITE, Color.WHITE], size = [0.12, 0.55], grow = [1.0, 1.0, 0.0], speed = [9.0, 23.0], spread = 58.0, pull = -36.0, spin = 700.0},
	chips = {amount = 12, life = 0.8, rock = true, colors = [Color.WHITE, Color.WHITE], size = [0.05, 0.24], grow = [1.0, 1.0, 0.0], speed = [7.0, 17.0], spread = 60.0, pull = -34.0, spin = 900.0},
	embers = {amount = 34, life = 1.9, picture = GLOW, colors = FIRE, glow = true, size = [0.16, 0.42], grow = [1.0, 0.8, 0.0], speed = [3.0, 13.0], spread = 65.0, drag = [2.0, 5.0], pull = 2.5, churn = 5.0},
	cinders = {amount = 7, life = 0.95, picture = GLOW, colors = [Color(1.7, 0.75, 0.2, 1.0), Color(1.1, 0.24, 0.03, 0.85), Color(0.25, 0.02, 0.0, 0.0)], glow = true, size = [0.1, 0.24], grow = [1.0, 0.8, 0.3], speed = [2.5, 8.0], spread = 62.0, pull = -13.0},
	roll = {amount = 46, life = 1.15, puff = true, colors = [Color(1, 1, 1, 1.0), Color(0.97, 0.97, 0.98, 0.8), Color(0.92, 0.92, 0.95, 0.0)], size = [0.6, 0.95], grow = [0.35, 1.0, 1.35], ring = 0.5, out = [3.6, 4.6], drag = [8.0, 9.5], pull = 0.5, spin = 60.0},
	sparks = {amount = 20, life = 0.4, colors = WHITE, glow = true, size = [0.7, 1.5], speed = [13.0, 34.0], spread = 62.0, pull = -34.0, trail = 0.11},
	bloom = {amount = 44, life = 0.45, colors = SPARK, glow = true, size = [0.9, 2.2], speed = [16.0, 46.0], spread = 180.0, drag = [16.0, 30.0], pull = -12.0, trail = 0.16},
	gather = {amount = 46, life = 0.5, picture = GLOW, colors = [Color(1, 1, 1, 0), Color(1.6, 1.6, 1.6, 1), Color(2.4, 2.4, 2.4, 1)], glow = true, size = [0.16, 0.4], grow = [1.0, 0.8, 0.3], ball = 1.0, out = [-2.1, -1.8], twist = 0.35},
	flame = {amount = 26, life = 0.45, picture = GLOW, colors = HEAT, glow = true, size = [0.8, 1.7], grow = [1.0, 0.6, 0.1], speed = [0.3, 1.6], spread = 180.0},
	meteor = {amount = 44, life = 0.85, puff = true, colors = BLAZE, size = [1.1, 2.2], grow = [0.5, 1.0, 1.5], speed = [0.2, 1.4], spread = 180.0, spin = 90.0},
	chimney = {amount = 30, life = 2.4, puff = true, colors = COAL, size = [1.0, 1.9], grow = [0.4, 1.0, 1.9], speed = [3.0, 5.5], spread = 11.0, pull = 1.5, spin = 45.0, churn = 1.6},
	drag_dust = {amount = 40, life = 0.9, puff = true, colors = PALE, size = [1.2, 2.4], grow = [0.3, 1.0, 1.4], speed = [2.0, 7.0], spread = 70.0, drag = [4.0, 7.0], ball = 0.9, spin = 60.0},
	drag_sparks = {amount = 50, life = 0.45, colors = HEAT, glow = true, size = [0.8, 1.7], speed = [9.0, 24.0], spread = 65.0, pull = -28.0, trail = 0.1},
	step_dust = {amount = 6, life = 0.6, puff = true, colors = PALE, size = [0.5, 1.0], grow = [0.3, 1.0, 1.4], speed = [0.6, 2.0], spread = 80.0, drag = [2.0, 3.0], spin = 50.0},
	scarves = {amount = 9, life = 0.8, leaf = true, colors = [Color("8f0f1c"), Color("6a0a14")], size = [0.09, 0.2], grow = [1.0, 1.0, 0.0], speed = [1.0, 5.0], spread = 80.0, drag = [2.0, 4.0], ball = 0.6, churn = 4.0, spin = 500.0},
	ichor = {amount = 60, life = 0.8, picture = GLOW, colors = [Color(3.0, 2.3, 1.0), Color(2.6, 1.5, 0.3), Color(1.2, 0.4, 0.05, 0.0)], glow = true, size = [0.3, 0.75], grow = [1.0, 0.9, 0.3], speed = [4.0, 11.0], spread = 38.0, pull = -24.0},
	water = {amount = 90, life = 1.3, picture = GLOW, colors = [Color(0.85, 0.96, 1.1, 0.95), Color(0.6, 0.82, 1.0, 0.8), Color(0.6, 0.8, 1.0, 0.0)], size = [0.7, 1.9], grow = [0.7, 1.0, 0.6], speed = [5.0, 15.0], spread = 62.0, pull = -26.0},
	spatter = {ball = 0.6, amount = 70, life = 1.2, drop = true, colors = [Color(0.74, 0.92, 0.95, 0.7), Color(0.6, 0.84, 0.9, 0.55)], size = [0.03, 0.1], grow = [1.0, 0.9, 0.0], speed = [5.0, 15.0], spread = 62.0, pull = -26.0},
	wash = {amount = 240, life = 0.8, drop = true, colors = [Color(0.74, 0.92, 0.95, 0.7), Color(0.6, 0.84, 0.9, 0.55)], size = [0.015, 0.05], grow = [1.0, 0.9, 0.0], ring = 7.0, speed = [2.0, 7.5], spread = 32.0, out = [0.5, 2.5], pull = -19.0},
	pour = {amount = 300, life = 0.9, drop = true, colors = [Color(0.74, 0.92, 0.95, 0.7), Color(0.6, 0.84, 0.9, 0.55)], size = [0.015, 0.045], grow = [1.0, 0.9, 0.0], ring = 5.5, speed = [0.0, 2.0], spread = 80.0, pull = -24.0},
	steam = {amount = 24, life = 1.3, puff = true, colors = [Color(0.7, 0.72, 0.75, 0.0), Color(0.68, 0.7, 0.74, 0.44), Color(0.9, 0.93, 1.0, 0.0)], size = [1.4, 2.8], grow = [0.4, 1.0, 1.9], speed = [1.5, 4.5], spread = 50.0, pull = 3.0, ball = 1.2, spin = 40.0, churn = 1.5},
	gas = {amount = 34, life = 3.0, puff = true, colors = [Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.5), Color(0.7, 0.7, 0.7, 0.0)], size = [0.55, 0.95], grow = [0.5, 1.0, 1.3], speed = [0.05, 0.25], spread = 80.0, ball = 0.62, spin = 30.0, churn = 0.8},
	aura = {amount = 26, life = 0.7, picture = GLOW, colors = [Color(1.6, 1.6, 1.6, 0.0), Color(1.6, 1.6, 1.6, 1.0), Color(1.0, 1.0, 1.0, 0.0)], glow = true, size = [0.25, 0.6], grow = [0.6, 1.0, 0.2], speed = [1.0, 2.6], spread = 20.0, pull = 1.0, ball = 0.75, churn = 2.0},
	drops = {amount = 24, life = 0.5, picture = GLOW, colors = [Color(1.4, 1.4, 1.4, 0.9), Color(0.9, 0.9, 0.9, 0.6), Color(0.6, 0.6, 0.6, 0.0)], glow = true, size = [0.3, 0.7], grow = [1.0, 0.7, 0.1], speed = [0.2, 1.0], spread = 180.0, pull = -9.0},
	burst = {amount = 240, life = 1.3, drop = true, colors = [Color(0.86, 0.95, 0.97, 0.75), Color(0.74, 0.88, 0.92, 0.5)], size = [0.02, 0.07], grow = [1.0, 0.9, 0.2], ball = 0.8, speed = [5.0, 17.0], spread = 46.0, pull = -26.0},
	froth = {amount = 60, life = 0.8, drop = true, colors = [Color(0.86, 0.95, 0.97, 0.75), Color(0.74, 0.88, 0.92, 0.5)], size = [0.015, 0.05], grow = [1.0, 0.9, 0.2], ball = 0.9, speed = [2.0, 7.5], spread = 48.0, pull = -17.0},
	drip = {amount = 90, life = 1.4, drop = true, colors = [Color(0.86, 0.95, 0.97, 0.75), Color(0.74, 0.88, 0.92, 0.5)], size = [0.015, 0.035], grow = [1.0, 1.0, 1.0], ball = 0.9, speed = [0.0, 0.6], spread = 180.0, pull = -16.0},
	mist = {amount = 10, life = 2.4, puff = true, soft = true, colors = [Color(0.9, 0.96, 0.97, 0.0), Color(0.9, 0.96, 0.97, 0.17), Color(0.9, 0.96, 0.97, 0.0)], size = [2.0, 4.2], grow = [0.4, 1.0, 1.8], ball = 1.0, speed = [1.0, 4.5], spread = 70.0, drag = [2.0, 3.0], spin = 25.0},
	brume = {amount = 26, life = 2.6, puff = true, soft = true, colors = [Color(0.86, 0.94, 0.95, 0.0), Color(0.86, 0.94, 0.95, 0.6), Color(0.86, 0.94, 0.95, 0.0)], size = [1.2, 2.4], grow = [0.4, 1.0, 1.7], ring = 0.9, out = [0.3, 1.1], speed = [0.4, 1.3], spread = 50.0, drag = [0.3, 0.6], spin = 16.0},
	haze = {amount = 46, life = 14.0, puff = true, colors = [Color(0.8, 0.9, 0.92, 0.0), Color(0.8, 0.9, 0.92, 0.065), Color(0.8, 0.9, 0.92, 0.0)], size = [9.0, 17.0], grow = [0.8, 1.0, 1.2], speed = [0.2, 0.7], spread = 90.0, spin = 3.0},
	drool = {amount = 14, life = 1.1, picture = GLOW, colors = [Color(1.6, 1.6, 1.6, 0.0), Color(1.4, 1.4, 1.4, 0.9), Color(0.9, 0.9, 0.9, 0.0)], glow = true, size = [0.1, 0.26], grow = [1.0, 0.8, 0.4], speed = [0.1, 0.7], spread = 180.0, pull = -9.0, ball = 0.55},
	grit = {amount = 46, life = 1.1, rock = true, colors = [Color.WHITE, Color.WHITE], size = [0.03, 0.16], grow = [1.0, 1.0, 0.0], speed = [5.0, 17.0], spread = 66.0, pull = -30.0, spin = 900.0, ball = 0.5},
	soot = {amount = 16, life = 1.4, puff = true, colors = [Color(0.5, 0.3, 0.16, 0.7), Color(0.13, 0.12, 0.13, 0.5), Color(0.2, 0.19, 0.2, 0.28), Color(0.3, 0.3, 0.32, 0.0)], size = [1.5, 2.8], grow = [0.4, 1.0, 1.7], speed = [2.0, 8.0], spread = 32.0, drag = [2.0, 4.0], pull = 1.6, ball = 0.7, spin = 30.0},
	smoulder = {amount = 22, life = 2.2, puff = true, colors = [Color(0.16, 0.13, 0.12, 0.0), Color(0.13, 0.12, 0.13, 0.85), Color(0.22, 0.21, 0.22, 0.4), Color(0.3, 0.29, 0.3, 0.0)], size = [1.6, 2.8], grow = [0.4, 1.0, 1.7], speed = [2.5, 5.0], spread = 14.0, pull = 1.0, ball = 0.8, spin = 30.0},
	pillar = {amount = 26, life = 2.2, puff = true, colors = [Color(0.5, 0.2, 0.07, 0.8), Color(0.15, 0.13, 0.13, 0.62), Color(0.22, 0.21, 0.22, 0.32), Color(0.32, 0.31, 0.33, 0.0)], size = [2.0, 3.6], grow = [0.4, 1.0, 1.6], speed = [2.5, 8.5], spread = 9.0, drag = [1.6, 2.6], pull = 0.5, ball = 0.8, spin = 24.0},
	wake = {amount = 40, life = 0.75, puff = true, colors = [Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0)], size = [1.8, 3.0], grow = [0.8, 1.0, 0.7], speed = [0.2, 1.4], spread = 180.0, ball = 1.0, spin = 60.0},
	veil = {amount = 5, life = 1.5, puff = true, colors = [Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0.0)], size = [2.2, 3.8], grow = [0.4, 1.0, 1.5], speed = [1.0, 3.5], spread = 50.0, drag = [1.0, 2.0], ball = 1.0, spin = 30.0},
	pall = {amount = 12, life = 3.6, puff = true, colors = [Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0.0)], size = [3.0, 5.0], grow = [0.5, 1.0, 1.5], ring = 1.6, out = [0.6, 2.2], drag = [0.5, 1.0], pull = 0.35, spin = 14.0},
	ash = {amount = 130, life = 5.0, picture = GLOW, colors = [Color(2.2, 1.6, 1.2, 0.0), Color(2.4, 1.3, 0.8, 1.0), Color(1.6, 0.5, 0.2, 0.0)], glow = true, size = [0.1, 0.26], grow = [0.7, 1.0, 0.2], speed = [0.4, 1.6], spread = 40.0, pull = 0.7, churn = 3.0, hall = Vector3(30, 3, 22)},
	casing = {amount = 1, life = 0.9, shell = true, colors = [Color("e6b24c"), Color("e6b24c")], size = [1.0, 1.0], speed = [6.0, 8.0], spread = 12.0, pull = -22.0, spin = 1100.0},
}

static var _made := {}
static var _shapes := {}


static func make(title: String, size := 1.0, tint := Color.WHITE) -> GPUParticles3D:
	var look: Dictionary = LOOKS[title]
	var key := "%s %.1f %s" % [title, size, tint.to_html()]
	if not _made.has(key):
		if not _shapes.has(title):
			_shapes[title] = _shape(look)
		_made[key] = [_motion(look, size, tint), _shapes[title]]
	var node := GPUParticles3D.new()
	node.amount = look.amount
	node.lifetime = look.life
	node.process_material = _made[key][0]
	node.draw_pass_1 = _made[key][1]
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if look.has("trail"):
		node.trail_enabled = true
		node.trail_lifetime = look.trail
	return node


static func _motion(look: Dictionary, size: float, tint: Color) -> ParticleProcessMaterial:
	var p := ParticleProcessMaterial.new()
	p.color = tint
	p.direction = Vector3.UP
	p.spread = look.get("spread", 45.0)
	var speed: Array = look.get("speed", [0.0, 0.0])
	p.initial_velocity_min = speed[0] * size
	p.initial_velocity_max = speed[1] * size
	var out: Array = look.get("out", [0.0, 0.0])
	p.radial_velocity_min = out[0] * size
	p.radial_velocity_max = out[1] * size
	p.orbit_velocity_min = look.get("twist", 0.0) * 0.6
	p.orbit_velocity_max = look.get("twist", 0.0)
	var drag: Array = look.get("drag", [0.0, 0.0])
	p.damping_min = drag[0] * size
	p.damping_max = drag[1] * size
	p.gravity = Vector3(0, look.get("pull", 0.0), 0)
	p.scale_min = look.size[0] * (sqrt(size) if look.has("trail") else size)
	p.scale_max = look.size[1] * (sqrt(size) if look.has("trail") else size)
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -look.get("spin", 0.0)
	p.angular_velocity_max = look.get("spin", 0.0)
	p.particle_flag_align_y = look.has("drop")
	p.particle_flag_rotate_y = look.has("rock") or look.has("leaf")
	if look.has("drop"):
		p.scale_over_velocity_max = STREAK
		p.scale_over_velocity_curve = _streak()
	if look.has("ring"):
		p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = look.ring * size
		p.emission_ring_inner_radius = look.ring * size * 0.4
		p.emission_ring_height = 0.2
	elif look.has("ball"):
		p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
		p.emission_sphere_radius = look.ball * size
	elif look.has("hall"):
		p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		p.emission_box_extents = look.hall
	if look.has("churn"):
		p.turbulence_enabled = true
		p.turbulence_noise_strength = look.churn
		p.turbulence_noise_scale = 2.0
		p.turbulence_influence_min = 0.06
		p.turbulence_influence_max = 0.2
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array(range(look.colors.size()).map(func(i: int) -> float: return i / (look.colors.size() - 1.0)))
	ramp.colors = PackedColorArray(look.colors)
	var strip := GradientTexture1D.new()
	strip.gradient = ramp
	strip.use_hdr = true
	p.color_ramp = strip
	if look.has("grow"):
		var curve := Curve.new()
		curve.max_value = 2.0
		for i in 3:
			curve.add_point(Vector2(i / 2.0, look.grow[i]))
		var line := CurveTexture.new()
		line.curve = curve
		p.scale_curve = line
	return p


static func _streak() -> CurveXYZTexture:
	var strip := CurveXYZTexture.new()
	for axis: String in ["curve_x", "curve_y", "curve_z"]:
		var line := Curve.new()
		line.add_point(Vector2(0.0, 0.25 if axis == "curve_y" else 1.0))
		line.add_point(Vector2.ONE)
		strip.set(axis, line)
	return strip


static func _shape(look: Dictionary) -> Mesh:
	var paint := Build.paint(Color.WHITE, not look.has("shell"))
	paint.vertex_color_use_as_albedo = true
	var mesh: Mesh
	if look.has("puff"):
		var puff := ShaderMaterial.new()
		puff.shader = LIT
		puff.set_shader_parameter("sheet", SHEET)
		if look.has("soft"):
			puff.set_shader_parameter("tear", 0.0)
		mesh = QuadMesh.new()
		mesh.material = puff
		return mesh
	if look.has("trail"):
		var ribbon := RibbonTrailMesh.new()
		ribbon.size = 0.09
		ribbon.sections = 4
		ribbon.section_length = 0.12
		ribbon.section_segments = 2
		var taper := Curve.new()
		taper.add_point(Vector2(0, 1))
		taper.add_point(Vector2(1, 0))
		ribbon.curve = taper
		ribbon.material = Build.shade(SPARKLE)
		return ribbon
	elif look.has("rock"):
		if not _shapes.has("rock"):
			var bits := Build.parts("res://assets/city/street_bits.glb")
			_shapes.rock = bits.Rock0.get_child(0).mesh.duplicate()
			_shapes.rock.surface_set_material(0, Build.shade(RUBBLE))
			for title: String in bits:
				bits[title].free()
		return _shapes.rock
	elif look.has("drop"):
		var drop := SphereMesh.new()
		drop.radius = 0.36
		drop.height = 5.0
		drop.radial_segments = 6
		drop.rings = 3
		drop.material = ShaderMaterial.new()
		drop.material.shader = DROP
		drop.material.render_priority = 5
		return drop
	elif look.has("leaf"):
		mesh = _rag()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(0, paint)
		return mesh
	elif look.has("shell"):
		var shell := CylinderMesh.new()
		shell.top_radius = 0.07
		shell.bottom_radius = 0.08
		shell.height = 0.32
		shell.radial_segments = 8
		mesh = shell
	else:
		paint.albedo_texture = look.picture
		paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mesh = QuadMesh.new()
	if look.has("glow"):
		paint.render_priority = 4
		paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if look.has("glow") or look.has("picture"):
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = paint
	return mesh


static func _rag() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var left := [Vector3(-0.42, 0.62, 0.3), Vector3(-0.5, 0.2, 0.02), Vector3(-0.34, -0.22, -0.06), Vector3(-0.4, -0.78, 0.24)]
	var right := [Vector3(0.3, 0.5, 0.26), Vector3(0.46, 0.14, 0.06), Vector3(0.28, -0.3, -0.1), Vector3(0.02, -0.46, 0.05)]
	for i in 3:
		for corner: Vector3 in [left[i], right[i], left[i + 1], right[i], right[i + 1], left[i + 1]]:
			tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()
