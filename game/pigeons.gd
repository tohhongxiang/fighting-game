extends Node3D

const Build = preload("res://build.gd")
const PERCHES := [Vector3(-6.6, 9.4, 0.6), Vector3(-5.2, 9.7, -0.3), Vector3(5.6, 9.6, 0.4), Vector3(7.0, 9.2, -0.2), Vector3(0.4, 14.2, 0.9)]
const TINTS := [Color("8d929c"), Color("6f7480"), Color("b9b4ab"), Color("7c808a"), Color("a0a4ad")]
const AWAY := 110

var _birds: Array[Node3D] = []
var _gone := -1
var _clock := 0


func _ready() -> void:
	for i in PERCHES.size():
		var bird := Node3D.new()
		var coat := Build.paint(TINTS[i], false, Build.INK, 0.03)
		var dark := Build.paint(TINTS[i].darkened(0.45), false, Build.INK, 0.03)
		Build.add(bird, Build.ball(0.24), coat).scale = Vector3(0.85, 0.85, 1.5)
		Build.add(bird, Build.ball(0.13), dark, Vector3(0, 0.26, 0.28))
		Build.add(bird, Build.box(Vector3(0.18, 0.04, 0.34)), dark, Vector3(0, 0.02, -0.46))
		for side: float in [-1.0, 1.0]:
			var wing := Node3D.new()
			wing.position = Vector3(0.12 * side, 0.1, 0)
			Build.add(wing, Build.box(Vector3(0.62, 0.03, 0.3)), dark, Vector3(0.3 * side, 0, 0))
			bird.add_child(wing)
		add_child(bird)
		_birds.append(bird)


func perch(chest: Transform3D) -> void:
	_clock += 1
	for i in _birds.size():
		_birds[i].position = chest * PERCHES[i] + Vector3.UP * 0.22
		var look := 0.7 * sin(i * 2.3) + 0.5 * signf(sin(_clock * 0.021 + i * 1.9))
		_birds[i].rotation = Vector3(0.12 * maxf(sin(_clock * 0.05 + i * 1.3), 0.0), lerp_angle(_birds[i].rotation.y, look, 0.12), 0)
		_flap(i, 1.35)


func scatter() -> void:
	_gone = 0


func fly() -> bool:
	if _gone < 0:
		return true
	_gone += 1
	for i in _birds.size():
		var t := maxi(_gone - i * 4, 0)
		var out := Vector3(signf(PERCHES[i].x) * (0.3 + 0.05 * i), 0.0, 0.16 - 0.06 * i)
		if t > 0:
			_birds[i].position += out * minf(t / 16.0, 1.0) + Vector3.UP * (0.2 * minf(t / 8.0, 1.0) + 0.05 * sin(t * 0.5))
			_birds[i].rotation = Vector3(-0.3, atan2(out.x, out.z), 0.15 * sin(t * 0.3))
			_flap(i, 0.9 * sin(t * 1.15 + i))
	return _gone < AWAY


func _flap(i: int, lift: float) -> void:
	_birds[i].get_child(3).rotation.z = lift
	_birds[i].get_child(4).rotation.z = -lift
