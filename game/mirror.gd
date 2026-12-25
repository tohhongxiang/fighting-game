extends "res://cinema.gd"

const GAZE := 1.6

var _mourn := 0


func wake() -> Dictionary:
	var her: Node3D = main.titan
	var t: float = her._t if her._attack.is_valid() else 0.0
	var hero: Vector3 = main.player.position
	var face: Vector3 = her.eyes()
	if t >= her.TURNS.x and t < her.GLIDES.x and not main.arena.panels.is_empty():
		var pane: Node3D = main.arena.panels[0].node
		var middle := pane.position + Vector3.UP * 2.9
		var twin := Vector3.UP * GAZE + face - 2.0 * pane.basis.z * (face - middle).dot(pane.basis.z)
		var u: float = (t - her.TURNS.x) / (her.GLIDES.x - her.TURNS.x)
		return {from = middle - (twin - middle).normalized() * lerpf(5.2, 4.2, u), to = middle, fov = lerpf(28.0, 21.0, u), deep = true}
	if t < her.TURNS.x:
		var u := smoothstep(0.0, 120.0, t)
		return {from = hero + Vector3(lerpf(-6.5, 0.5, u), lerpf(2.4, 2.0, u), lerpf(6.0, 2.5, u)), to = her._idol_face().lerp(face, 0.5) + Vector3.UP * 0.4, fov = lerpf(46.0, 38.0, u)}
	var near: float = smoothstep(her.GLIDES.x, her.GLIDES.y + 30.0, t)
	return {from = hero + Vector3(lerpf(2.2, 1.3, near), lerpf(1.7, 1.2, near), lerpf(4.6, 5.0, near)), to = Vector3(face.x * 0.8, face.y - lerpf(3.0, 0.6, near), face.z), fov = lerpf(50.0, 56.0, near)}


func despair() -> Dictionary:
	var hero: Vector3 = main.player.position
	var face: Vector3 = main.titan.eyes()
	_mourn += 1
	var t := float(_mourn)
	var near := smoothstep(0.0, 1.0, clampf(t / 30.0, 0.0, 1.0)) * (1.0 - smoothstep(128.0, 152.0, t))
	var far := hero + Vector3(2.2, 2.0, 7.0)
	var close := face + Vector3(4.5 * signf(hero.x - face.x + 0.01), -1.0, 11.0)
	return {from = far.lerp(close, near), to = face.lerp(Vector3(face.x * 0.7, 11.5, face.z), 1.0 - near), fov = lerpf(64.0, 46.0, near)}


func aim() -> Dictionary:
	var hero: Vector3 = main.last_mark()
	var face: Vector3 = main.titan.weak_spot()
	var back := Build.flat(hero - face).normalized()
	var u := smoothstep(0.0, 1.0, clampf(clock / 240.0, 0.0, 1.0))
	return {from = hero + back * lerpf(7.6, 5.4, u) - back.cross(Vector3.UP) * lerpf(4.4, 3.0, u) + Vector3.UP * lerpf(4.0, 2.6, u), to = hero.lerp(face, 0.6) + Vector3.UP * 2.2, fov = lerpf(58.0, 52.0, u)}


func flight() -> Dictionary:
	var hero: Vector3 = main.player.position
	var face: Vector3 = main.titan.weak_spot()
	var back := Build.flat(hero - face).normalized()
	return {from = hero + back * 3.4 + back.cross(Vector3.UP) * 3.2 + Vector3.UP * 1.6, to = hero.lerp(face, 0.5) + Vector3.UP * 1.4, fov = 58.0}


func defeat(_at: Vector3) -> Dictionary:
	var u := smoothstep(0.0, 210.0, main.titan.fallen)
	var body: Vector3 = main.titan.center()
	var side := -1.0 if body.x > 0.0 else 1.0
	return {from = body + Vector3(side * lerpf(9.0, 5.0, u), lerpf(3.0, 5.0, u), lerpf(20.0, 38.0, u)), to = body + Vector3(0, lerpf(7.5, 8.8, u), 1.0), fov = lerpf(56.0, 54.0, u)}
