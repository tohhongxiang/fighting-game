extends Node3D

const Build = preload("res://build.gd")
const Looking = preload("res://looking.gd")
const GLASS = preload("res://shaders/glass.gdshader")
const CRACK = preload("res://shaders/crack.gdshader")
const PRISM = preload("res://shaders/prism.gdshader")
const SLAB := Vector3(5.7, 4.5, 0.12)
const MIDDLE := Vector3(0, 2.85, 0)
const MIRRORS := 2
const FADE := 0.08
const FAN := 9.0
const LITTER := 40

var main: Node3D

var _lenses: Array[Looking] = []
var _shown: Array[Dictionary] = []


func _ready() -> void:
	for i in MIRRORS:
		var lens := Looking.new()
		add_child(lens)
		_lenses.append(lens)
		_shown.append({})


static func glaze(panel: Dictionary, seed_: int) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = GLASS
	var crack := ShaderMaterial.new()
	crack.shader = CRACK
	var web := Build.add(panel.node, Build.box(SLAB), crack, MIDDLE)
	web.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	web.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	for skin: ShaderMaterial in [paint, crack]:
		skin.set_shader_parameter("seed", seed_ * 3.7)
	var sheet := Build.add(panel.node, Build.box(SLAB), paint, MIDDLE)
	sheet.layers = Build.WATER
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fan := QuadMesh.new()
	fan.size = Vector2(FAN, FAN)
	fan.orientation = PlaneMesh.FACE_Y
	var light := ShaderMaterial.new()
	light.shader = PRISM
	var floor_ := Build.add(panel.node, fan, light)
	floor_.layers = Build.WATER
	floor_.visible = false
	panel.merge({paint = paint, crack = crack, sheet = sheet, prism = floor_, seen = 0.0})


static func strike(panel: Dictionary, from: Vector3, at: Vector3) -> void:
	var way := Build.flat(at - from).normalized()
	var local: Vector3 = panel.node.transform.affine_inverse() * Vector3(at.x, 0, at.z)
	if panel.shine < 0.01:
		for skin: ShaderMaterial in [panel.paint, panel.crack]:
			skin.set_shader_parameter("mark", Vector2(clampf(local.x, -2.6, 2.6), -0.45))
	panel.prism.global_transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), Vector3(at.x, 0.07, at.z) + way * FAN * 0.5)


static func tune(panel: Dictionary, wear: float) -> void:
	for skin: ShaderMaterial in [panel.paint, panel.crack]:
		skin.set_shader_parameter("wear", wear)
	panel.paint.set_shader_parameter("shine", panel.shine)
	panel.prism.visible = panel.shine > 0.01
	panel.prism.material_override.set_shader_parameter("power", panel.shine)


func litter(at: Vector3, along: Vector3) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = main.street._shape("Shard")
	many.instance_count = LITTER
	for i in LITTER:
		var spot := at + along * randf_range(-1.1, 1.1) + Vector3(randfn(0.0, 1.0), 0.05, randfn(0.0, 1.0))
		many.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(PI / 2.0 + randf_range(-0.16, 0.16), randf() * TAU, 0)).scaled_local(Vector3.ONE * randf_range(0.06, 0.26)), spot))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = main.street._shard
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.hazards._track("bit", node, func(t: int, bits: Node3D) -> bool:
		bits.position.y = -0.12 * smoothstep(420.0, 600.0, t)
		return t >= 600)


func _process(_delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null or DisplayServer.get_name() == "headless":
		return
	var panels: Array[Dictionary] = main.arena.panels
	var best := panels.duplicate()
	best.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _worth(a, eye) > _worth(b, eye))
	best = best.slice(0, MIRRORS).filter(func(p: Dictionary) -> bool: return _worth(p, eye) > 0.0)
	for i in MIRRORS:
		if not _shown[i] in best:
			_shown[i] = {}
	for panel: Dictionary in best:
		if not panel in _shown and {} in _shown:
			var i := _shown.find({})
			_shown[i] = panel
			panel.seen = 0.0
			panel.paint.set_shader_parameter("mirror", _lenses[i].get_texture())
	for panel in panels:
		panel.seen = minf(panel.seen + FADE, 1.0) if panel in _shown else 0.0
		panel.paint.set_shader_parameter("seen", panel.seen)
	for i in MIRRORS:
		var fresh: bool = not _shown[i].is_empty() and (_shown[i] == best[0] or _shown[i].seen < 1.0 or Engine.get_process_frames() % 2 == 0)
		_lenses[i].look(_shown[i].sheet.get_global_transform_interpolated() if fresh else Transform3D.IDENTITY, eye, fresh)


func _worth(panel: Dictionary, eye: Camera3D) -> float:
	var place: Transform3D = panel.sheet.get_global_transform_interpolated()
	if panel.drop > 0:
		return 0.0
	var from := eye.get_global_transform_interpolated().origin
	var gap := from - place.origin
	var seen := false
	for i in 9:
		seen = seen or eye.is_position_in_frustum(place * Vector3((i % 3 - 1) * 2.4, (i / 3 - 1) * 2.0, 0))
	if not seen:
		return 0.0
	var worth := absf(gap.normalized().dot(place.basis.z)) * 100.0 / gap.length_squared()
	worth *= 1.0 + 2.0 * smoothstep(9.0, 3.0, main.player.position.distance_to(panel.pos))
	return worth * (1.35 if panel in _shown else 1.0)
