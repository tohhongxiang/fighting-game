extends Node3D

const Build = preload("res://build.gd")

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


func clinging() -> bool:
	return false


func rears() -> bool:
	return false


func reeling() -> bool:
	return false


func lagging() -> bool:
	return false


func aims() -> bool:
	return false


func desperate() -> bool:
	return false


func hasty() -> bool:
	return false


func greet() -> void:
	pass


func quench() -> void:
	pass


func slump() -> void:
	pass


func rattled(_at: Vector3, _radius: float) -> void:
	pass


func stumps() -> Array:
	return []


func bait() -> Array:
	return []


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
