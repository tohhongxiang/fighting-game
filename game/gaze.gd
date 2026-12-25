extends Node3D

const Build = preload("res://build.gd")
const GAZE = preload("res://shaders/gaze.gdshader")
const SHELLS := [[1.0, 0.0], [0.6, 0.0], [0.24, 1.0]]
const GLOWS := [[0.35, 2.6, 9.0], [0.7, 3.6, 10.0], [1.0, 9.0, 13.0]]
const SPLIT := [Color("ff5a30"), Color("6cff7a"), Color("5a8cff")]

var _skins: Array[MeshInstance3D] = []
var _paints: Array[ShaderMaterial] = []
var _pools: Array[OmniLight3D] = []
var _turns: Array[float] = []


func _init(split := false) -> void:
	for shell: Array in SHELLS:
		_shell(shell[0], shell[1], Build.hue("stone"), 0.0)
	if split:
		for i in SPLIT.size():
			_shell(0.4, 0.3, SPLIT[i], (i - 1) * 0.055)
	for glow: Array in GLOWS:
		var pool := OmniLight3D.new()
		pool.light_color = Build.hue("stone")
		pool.omni_range = glow[2]
		pool.light_volumetric_fog_energy = 0.4
		add_child(pool)
		_pools.append(pool)


func _shell(wide: float, core: float, hue: Color, turn: float) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = wide
	cone.bottom_radius = 0.16 * wide
	cone.height = 1.0
	cone.radial_segments = 20
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	var paint := ShaderMaterial.new()
	paint.shader = GAZE
	paint.set_shader_parameter("core", core)
	paint.set_shader_parameter("hue", hue)
	_paints.append(paint)
	_turns.append(turn)
	_skins.append(Build.add(self, cone, paint))


func aim(from: Vector3, to: Vector3, half: float, power: float) -> void:
	for i in _skins.size():
		var gap := (to - from).rotated(Vector3.UP, _turns[i])
		var y := gap.normalized()
		var x := y.cross(Vector3.UP).normalized()
		_skins[i].transform = Transform3D(Basis(x * half, y * gap.length(), x.cross(y) * half), from + gap * 0.5)
		_paints[i].set_shader_parameter("power", power * (1.0 if _turns[i] == 0.0 else 0.75))
		_paints[i].set_shader_parameter("long_", gap.length())
	for i in _pools.size():
		_pools[i].position = from.lerp(to, GLOWS[i][0]) + Vector3.UP * 1.6 * GLOWS[i][0]
		_pools[i].light_energy = GLOWS[i][1] * power
