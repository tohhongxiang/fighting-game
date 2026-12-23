extends "res://cinema.gd"

const ROOM := 3.5

var _turn := 0.0
var _scream := 0


func scream() -> Dictionary:
	_scream += 1
	var hero: Vector3 = main.player.position
	var king: Node3D = main.titan.crown()
	var u := smoothstep(0.0, 1.0, clampf(_scream / 105.0, 0.0, 1.0))
	return {from = hero + Vector3(lerpf(2.6, 1.7, u), lerpf(1.3, 1.9, u), lerpf(6.4, 5.0, u)), to = Vector3(king.pos.x * 0.5, lerpf(5.0, 10.0, u), -9.0), fov = lerpf(66.0, 68.0, u)}


func aim() -> Dictionary:
	var hero: Vector3 = main.last_mark()
	var head: Vector3 = main.titan.weak_spot()
	var back := Build.flat(hero - head).normalized()
	var u := smoothstep(0.0, 1.0, clampf(clock / 260.0, 0.0, 1.0))
	return {from = hero + back * lerpf(8.0, 5.8, u) - back.cross(Vector3.UP) * lerpf(5.0, 3.6, u) + Vector3.UP * lerpf(5.0, 3.6, u), to = hero.lerp(head, 0.45) + Vector3.UP * 1.6, fov = lerpf(58.0, 52.0, u)}


func flight() -> Dictionary:
	var hero: Vector3 = main.player.position
	var head: Vector3 = main.titan.weak_spot()
	return {from = head + _back() * 9.0 + _back().cross(Vector3.UP) * 11.0 + Vector3.UP * 3.0, to = hero.lerp(head, 0.45) + Vector3.UP * 1.6, fov = 54.0}


func defeat(at: Vector3) -> Dictionary:
	var u := smoothstep(0.0, 170.0, main.titan.fallen)
	return {from = Vector3(at.x * 0.6 + lerpf(9.0, 3.0, u), lerpf(1.8, 7.5, u), at.z + lerpf(15.0, 26.0, u)), to = Vector3(at.x * 0.6, lerpf(3.4, 5.5, u), -7.0), fov = lerpf(60.0, 56.0, u)}


func death() -> Dictionary:
	var scene := super()
	if clock == 1:
		_turn = _free_turn(scene.from)
	scene.from = _swing(scene.from, _turn)
	return scene


func _swing(from: Vector3, turn: float) -> Vector3:
	var hero: Vector3 = main.player.position
	return hero + (from - hero).rotated(Vector3.UP, turn)


func _free_turn(from: Vector3) -> float:
	var best := 0.0
	var most := -INF
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8, 2.5]:
		var at := _swing(from, turn)
		var room: float = main.street.SIDE - absf(at.x)
		for head: Node3D in main.titan.heads:
			for spot: Vector3 in Array(head.neck.joints) + [head.pos, head.pos + head.look * 2.0 * head.size]:
				room = minf(room, spot.distance_to(at) - head.size)
		if room > ROOM:
			return turn
		if room > most:
			most = room
			best = turn
	return best
