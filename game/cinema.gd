extends RefCounted

const Build = preload("res://build.gd")

var main: Node3D
var clock := 0


func _init(owner: Node3D) -> void:
	main = owner


func _back() -> Vector3:
	return Build.flat(main.player.position - main.titan.ankle()).normalized()


func aim() -> Dictionary:
	var ankle: Vector3 = main.titan.ankle()
	var hero: Vector3 = main.last_mark()
	var back := Build.flat(hero - ankle).normalized()
	var u := smoothstep(0.0, 1.0, clampf(clock / 260.0, 0.0, 1.0))
	var side := back.cross(Vector3.UP)
	return {from = hero + back * lerpf(8.0, 5.6, u) - side * lerpf(3.4, 2.5, u) + Vector3.UP * lerpf(3.0, 1.7, u), to = ankle + Vector3.UP * lerpf(5.0, 3.4, u), fov = lerpf(60.0, 50.0, u)}


func flight() -> Dictionary:
	var arrow: Vector3 = main.arrow.position
	var side := _back().cross(Vector3.UP)
	return {from = arrow + _back() * 4.2 + side * 2.6 + Vector3.UP * 0.8, to = main.titan.ankle() + Vector3.UP * 0.9, fov = 50.0}


func drain() -> Dictionary:
	var u := clampf(main.titan.fallen / float(main.titan.TOPPLE), 0.0, 1.0)
	var ankle: Vector3 = main.titan.ankle()
	var side := _back().cross(Vector3.UP)
	return {from = ankle + _back() * lerpf(8.0, 15.0, u) + side * lerpf(4.5, 7.0, u) + Vector3.UP * lerpf(0.9, 2.2, u), to = main.titan.center() + Vector3.UP * lerpf(5.0, 13.0, smoothstep(0.0, 0.6, u)), fov = 58.0}


func topple() -> Dictionary:
	var u := clampf((main.titan.fallen - main.titan.TOPPLE) / 200.0, 0.0, 1.0)
	var hero: Vector3 = main.player.position
	var back := Build.flat(hero - main.titan.center()).normalized()
	var side := back.cross(Vector3.UP)
	var fall: Vector3 = main.titan._prone.basis.z
	var away := -signf(side.dot(fall))
	return {from = hero + back * lerpf(12.0, 15.0, u) + side * away * 9.0 + Vector3.UP * lerpf(5.0, 7.5, u), to = main.titan.center() + fall * 5.0 + Vector3.UP * lerpf(9.0, 3.0, smoothstep(0.0, 0.5, u)), fov = 56.0}


func death() -> Dictionary:
	clock += 1
	var u := 1.0 - pow(1.0 - clampf(clock / 150.0, 0.0, 1.0), 2)
	var hero: Vector3 = main.player.position
	var away := Build.flat(hero - main.titan.center()).normalized()
	return {from = hero + away * lerpf(5.6, 8.2, u) + away.cross(Vector3.UP) * lerpf(2.8, 1.8, u) + Vector3.UP * lerpf(1.1, 3.3, u), to = hero.lerp(main.titan.center(), 0.3) + Vector3.UP * lerpf(4.0, 1.3, u), fov = lerpf(60.0, 58.0, u)}
