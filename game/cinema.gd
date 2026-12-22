extends RefCounted

const Build = preload("res://build.gd")

var main: Node3D
var clock := 0


func _init(owner: Node3D) -> void:
	main = owner


func _back() -> Vector3:
	return Build.flat(main.player.position - main.titan.weak_spot()).normalized()


func aim() -> Dictionary:
	var ankle: Vector3 = main.titan.weak_spot()
	var hero: Vector3 = main.last_mark()
	var back := Build.flat(hero - ankle).normalized()
	var u := smoothstep(0.0, 1.0, clampf(clock / 260.0, 0.0, 1.0))
	var side := back.cross(Vector3.UP)
	return {from = hero + back * lerpf(8.0, 5.6, u) - side * lerpf(3.4, 2.5, u) + Vector3.UP * lerpf(3.0, 1.7, u), to = ankle + Vector3.UP * lerpf(5.0, 3.4, u), fov = lerpf(60.0, 50.0, u)}


func flight() -> Dictionary:
	var arrow: Vector3 = main.arrow.position
	var side := _back().cross(Vector3.UP)
	return {from = arrow + _back() * 4.2 + side * 2.6 + Vector3.UP * 0.8, to = main.titan.weak_spot() + Vector3.UP * 0.9, fov = 50.0}


func defeat(ankle: Vector3) -> Dictionary:
	var titan: Node3D = main.titan
	var u := smoothstep(0.0, 150.0, titan.fallen)
	var rise := smoothstep(titan.THUD - 20.0, titan.FALL_FRAMES, titan.fallen)
	var back := Build.flat(main.player.position - ankle).normalized()
	var side := back.cross(Vector3.UP) * (0.5 if ankle.x < -6.0 else 1.0)
	var away := lerpf(lerpf(10.0, 17.0, u), 33.0, rise)
	var height := lerpf(lerpf(0.9, 2.2, u), 7.5, rise)
	var chest: Vector3 = titan._torso.position + titan._torso.basis.y * 5.0
	var high: Vector3 = titan.center() + Vector3.UP * 12.0
	return {from = ankle + back * away + side * lerpf(4.5, 7.0, u) + Vector3.UP * height, to = chest.lerp(high, 0.3 * (1.0 - rise)), fov = lerpf(66.0, 58.0, u)}


func death() -> Dictionary:
	clock += 1
	var u := 1.0 - pow(1.0 - clampf(clock / 150.0, 0.0, 1.0), 2)
	var hero: Vector3 = main.player.position
	var away := Build.flat(hero - main.titan.center()).normalized()
	return {from = hero + away * lerpf(5.6, 8.2, u) + away.cross(Vector3.UP) * lerpf(2.8, 1.8, u) + Vector3.UP * lerpf(1.1, 3.3, u), to = hero.lerp(main.titan.center(), 0.3) + Vector3.UP * lerpf(4.0, 1.3, u), fov = lerpf(60.0, 58.0, u)}
