extends Node3D

const Build = preload("res://build.gd")
const Particles = preload("res://particles.gd")

var main: Node3D
var rng := RandomNumberGenerator.new()
var health := 0.0
var stagger := 0.0
var kneel := 0
var fallen := 0

var _attack := Callable()
var _t := 0
var _pause := 20
var _fury := false
var _enraged := false
var _last := ""
var _clock := 0
var _lit := {}
var _glare := Build.paint(Color(1.0, 0.95, 0.8, 0.42), true)


func clinging() -> bool:
	return false


func reeling() -> bool:
	return false


func lagging() -> bool:
	return false


func aims() -> bool:
	return false


func quench() -> void:
	pass


func numb(_part: String) -> void:
	pass


func sear(_at: Vector3, _radius: float) -> void:
	pass


func _tick_lit() -> void:
	for part: String in _lit.keys():
		_lit[part] -= 1
		if _lit[part] <= 0:
			_lit.erase(part)


func _tremble(size: float) -> Vector3:
	return Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * size


func _make_blaze() -> StandardMaterial3D:
	return Build.paint(Color(2.4, 0.9, 0.15, 0.99), true)


func _stream(title: String, parent: Node3D, spot: Vector3, size: float, tint := Color.WHITE) -> GPUParticles3D:
	var node := Particles.make(title, size, tint)
	node.emitting = false
	node.position = spot
	parent.add_child(node)
	return node


func _shine(part: Node3D, lit: bool, blaze: Material = null) -> void:
	for mesh in part.get_children():
		if mesh is MeshInstance3D:
			mesh.material_overlay = null if mesh.name.ends_with("Line") else (_glare if lit else blaze)
