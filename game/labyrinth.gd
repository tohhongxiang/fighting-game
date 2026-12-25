extends "res://cinema.gd"

const HALL := 24.0
const SIDE := Vector3(-11.0, 2.2, 17.0)

var _named := 0
var _opened := Transform3D.IDENTITY


func awaken() -> Dictionary:
	var him: Node3D = main.titan
	var hero: Vector3 = main.player.position
	var t: float = him._t
	var base: Transform3D = him.frame.base()
	if _opened == Transform3D.IDENTITY:
		_opened = main._camera.transform if main._camera.title > 0.5 else Transform3D(Basis.IDENTITY, base * SIDE)
	var u := smoothstep(0.0, him.WAKE.strain, t)
	var turn := smoothstep(him.WAKE.fall - 4.0, him.WAKE.level, t)
	var near := smoothstep(him.WAKE.hush, him.WAKE.roar + 10.0, t)
	var back := smoothstep(him.WAKE.free - 6.0, him.WAKE.free + 10.0, t)
	var from := _opened.origin.lerp(base * SIDE.lerp(SIDE + Vector3(-2.0, 1.4, 5.0), back), u).lerp(hero + Vector3(lerpf(-3.4, -2.4, near), lerpf(1.5, 1.2, near), lerpf(5.4, 4.0, near)), turn)
	var to := (_opened * Vector3(0, 0, -SIDE.length())).lerp(base * Vector3(0.6, 4.4, 5.5).lerp(Vector3(3.6, 5.8, 3.0), back), u).lerp(him.ankle(), turn)
	return {from = from, to = to, fov = lerpf(52.0, 46.0, near)}


func despair() -> Dictionary:
	var him: Node3D = main.titan
	var base: Transform3D = him.frame.base()
	var t: float = him._t
	var up := smoothstep(58.0, 96.0, t)
	var back := smoothstep(100.0, 124.0, t)
	var from := Vector3(13.5, 3.0, 15.5).lerp(Vector3(6.5, 2.2, 20.0), up).lerp(Vector3(-2.0, 3.0, 25.0), back)
	var eye := base * (from + Vector3(-0.012 * t, 0, -0.012 * t))
	return {from = Vector3(clampf(eye.x, -HALL, HALL), eye.y, clampf(eye.z, -18.0, 21.0)), to = base * Vector3(0.4, 4.2, 5.0).lerp(Vector3(1.6, 9.6, 3.0), up), fov = lerpf(46.0, 56.0, back)}


func aim() -> Dictionary:
	var hero: Vector3 = main.last_mark()
	var head: Vector3 = main.titan.weak_spot()
	var back := Build.flat(hero - head).normalized()
	var u := smoothstep(0.0, 1.0, clampf(clock / 260.0, 0.0, 1.0))
	return {from = hero + back * lerpf(8.0, 5.8, u) - back.cross(Vector3.UP) * lerpf(5.0, 3.6, u) + Vector3.UP * lerpf(4.2, 3.0, u), to = hero.lerp(head, 0.5) + Vector3.UP * 3.2, fov = lerpf(60.0, 54.0, u)}


func flight() -> Dictionary:
	var hero: Vector3 = main.player.position
	var head: Vector3 = main.titan.weak_spot()
	return {from = head + _back() * 10.0 + _back().cross(Vector3.UP) * 11.0 + Vector3.UP * 3.4, to = hero.lerp(head, 0.45) + Vector3.UP * 2.6, fov = 56.0}


func defeat(_at: Vector3) -> Dictionary:
	var u := smoothstep(40.0, 210.0, main.titan.fallen)
	var spot := Build.flat(main.titan.center())
	return {from = spot + Vector3(lerpf(13.0, 11.0, u), lerpf(4.0, 7.0, u), lerpf(15.0, 34.0, u)), to = spot + Vector3(0.6, lerpf(9.0, 2.2, u), lerpf(3.0, 7.0, u)), fov = lerpf(54.0, 48.0, u)}


func call_() -> Dictionary:
	_named += 1
	var hero: Vector3 = main.player.position
	var face: Vector3 = main.titan.ankle()
	var back := Build.flat(hero - face).normalized()
	var u := smoothstep(0.0, 1.0, clampf(_named / 220.0, 0.0, 1.0))
	return {from = hero + back * lerpf(5.4, 3.6, u) - back.cross(Vector3.UP) * lerpf(2.6, 1.8, u) + Vector3.UP * lerpf(2.0, 1.7, u), to = hero.lerp(face, 0.8) + Vector3.UP * lerpf(1.8, 2.6, u), fov = lerpf(50.0, 42.0, u)}


func lance() -> Dictionary:
	var hero: Vector3 = main.player.position
	var heart: Vector3 = main.titan.heart()
	var way: Vector3 = main.titan.frame.way()
	var middle := hero.lerp(heart, 0.5)
	var from := Vector3(middle.x, 0, middle.z) + way.cross(Vector3.UP) * -17.0 + way * 9.0 + Vector3.UP * 3.4
	var beyond := from.x - clampf(from.x, -HALL, HALL)
	return {from = from + Vector3(-beyond, 0, absf(beyond)), to = middle.lerp(heart, 0.2) + Vector3.UP * 1.2, fov = 58.0}
