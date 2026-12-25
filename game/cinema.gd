extends RefCounted

const Build = preload("res://build.gd")

const WAKE: Array[Array] = [[0, Vector3(-3.0, 13.0, 21.0), 0.0, 52.0], [60, Vector3(-3.4, 9.0, 8.0), 0.3, 50.0], [100, Vector3(-3.6, 5.0, -5.0), 1.0, 42.0], [156, Vector3(-4.6, 1.6, 9.0), 0.42, 62.0], [204, Vector3(-4.2, 1.4, 8.4), 0.45, 64.0], [250, Vector3(-3.0, 1.5, 7.4), 0.5, 64.0], [350, Vector3(-2.7, 1.6, 7.0), 0.5, 62.0]]

var main: Node3D
var clock := 0


func _init(owner: Node3D) -> void:
	main = owner


func _back() -> Vector3:
	return Build.flat(main.player.position - main.titan.weak_spot()).normalized()


func wake() -> Dictionary:
	var titan: Node3D = main.titan
	var t: float = titan._t
	var hero: Vector3 = main.player.position
	var place := WAKE[0]
	for i in range(1, WAKE.size()):
		var u := smoothstep(WAKE[i - 1][0], WAKE[i][0], t)
		if u > 0.0:
			place = [0.0, (WAKE[i - 1][1] as Vector3).lerp(WAKE[i][1], u), lerpf(WAKE[i - 1][2], WAKE[i][2], u), lerpf(WAKE[i - 1][3], WAKE[i][3], u)]
	var face: Vector3 = titan._torso.transform * (titan.NECK + Vector3(0, 1.4, 1.0))
	return {from = hero + place[1], to = Vector3(face.x * 0.6, lerpf(2.0, face.y, place[2]), face.z), fov = place[3]}


func aim() -> Dictionary:
	var ankle: Vector3 = main.titan.weak_spot()
	var hero: Vector3 = main.last_mark()
	var back := Build.flat(hero - ankle).normalized()
	var u := smoothstep(0.0, 1.0, clampf(clock / 260.0, 0.0, 1.0))
	var side := back.cross(Vector3.UP)
	return {from = hero + back * lerpf(8.0, 5.6, u) - side * lerpf(3.4, 2.5, u) + Vector3.UP * lerpf(3.0, 1.7, u), to = ankle + Vector3.UP * lerpf(5.0, 3.4, u), fov = lerpf(60.0, 50.0, u)}


func despair() -> Dictionary:
	var titan: Node3D = main.titan
	var t: float = titan._t
	var near := smoothstep(0.0, titan.DESPAIR.rip, t)
	var wide := smoothstep(titan.DESPAIR.rip - 2.0, titan.DESPAIR.rip + 26.0, t)
	var side := 1.0 if _open(titan.center() + Vector3(8, 0, 16)) > _open(titan.center() + Vector3(-8, 0, 16)) else -1.0
	var from := Vector3(lerpf(6.0, 8.5, near) * side, lerpf(5.0, 4.0, near), lerpf(22.0, 14.5, near)).lerp(Vector3(5.0 * side, 4.5, 29.0), wide)
	return {from = titan.center() + from, to = titan._torso.transform * Vector3(0, lerpf(5.0, 4.0, wide), 2.0), fov = lerpf(56.0, 62.0, wide)}


func _open(at: Vector3) -> float:
	return main.arena.columns.reduce(func(near: float, column: Dictionary) -> float: return minf(near, column.pos.distance_to(at)), 44.0 - absf(at.x))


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
