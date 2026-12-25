extends Node3D

const Build = preload("res://build.gd")
const GAZE = preload("res://shaders/gaze.gdshader")

var _skins: Array[MeshInstance3D] = []
var _paint := ShaderMaterial.new()
var _pool := OmniLight3D.new()


func _init() -> void:
	_paint.shader = GAZE
	for wide: float in [1.0, 0.42]:
		var cone := CylinderMesh.new()
		cone.top_radius = wide
		cone.bottom_radius = 0.16 * wide
		cone.height = 1.0
		cone.radial_segments = 14
		cone.rings = 1
		cone.cap_top = false
		cone.cap_bottom = false
		_skins.append(Build.add(self, cone, _paint))
	_pool.light_color = Build.hue("stone")
	_pool.omni_range = 13.0
	add_child(_pool)


func aim(from: Vector3, to: Vector3, half: float, power: float) -> void:
	var gap := to - from
	var y := gap.normalized()
	var x := y.cross(Vector3.UP).normalized()
	for skin in _skins:
		skin.transform = Transform3D(Basis(x * half, y * gap.length(), x.cross(y) * half), from + gap * 0.5)
	_paint.set_shader_parameter("power", power)
	_paint.set_shader_parameter("long_", gap.length())
	_pool.position = to + Vector3.UP * 1.6
	_pool.light_energy = 9.0 * power
