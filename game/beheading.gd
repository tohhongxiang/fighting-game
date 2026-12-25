extends "res://cinema.gd"

const Coast = preload("res://coast.gd")
const ROOM := 3.5
const ASIDE := 0.6
const NEAR := Vector3(3.4, 1.5, 5.4)
const FAR := Vector3(1.6, 2.3, 9.0)
const CLEAR := 11.5
const BED := 4.0
const AHEAD := 4.0
const FREE := 1.6
const TURNS := 12
const SKULL := 1.7
const SIDES := [-1.0, 1.0, 0.0, -2.6, 2.6, -4.2, 4.2, -5.6, 5.6, -7.0, 7.0]

var _turn := 0.0


func hunger() -> Dictionary:
	var titan: Node3D = main.titan
	var t: float = titan._t if titan._attack.is_valid() else 0.0
	var hero: Vector3 = main.player.position
	var wide := smoothstep(titan.CLAIM - 10.0, titan.BURST + 14.0, t)
	var low := smoothstep(titan.TURN + 4.0, titan.STRIKE - 12.0, t)
	var from := hero + Vector3(2.4, 1.6, 6.0).lerp(Vector3(-0.6, 2.0, 9.5), wide).lerp(Vector3(1.6, 1.7, 11.0), low)
	var to: Vector3 = titan._frame * Vector3(0.5, 3.8, -10.0).lerp(Vector3(1.0, 9.2, -11.0), wide).lerp(Vector3(0.2, 9.0, -6.0), low)
	return {from = from, to = to, fov = lerpf(lerpf(48.0, 64.0, wide), 70.0, low)}


func despair() -> Dictionary:
	var hero: Vector3 = main.player.position
	var king: Node3D = main.titan.crown()
	var u := smoothstep(70.0, 126.0, main.titan._t)
	if main.titan._t < 2:
		_turn = _free_side(hero)
	return {from = _behind(hero) + _facing() * (NEAR.lerp(FAR, u) * Vector3(_turn, 1, 1)), to = _stage_at(hero, king) + Vector3.UP * lerpf(2.2, 9.6, u), fov = lerpf(58.0, 74.0, u)}


func _behind(hero: Vector3) -> Vector3:
	return Coast.point(clampf(Coast.angle(hero), -ASIDE, ASIDE), maxf(Coast.at(hero), CLEAR))


func _facing(most := ASIDE) -> Basis:
	return Basis(Vector3.UP, clampf(main.titan._turn, -most, most))


func _stage_at(hero: Vector3, king: Node3D) -> Vector3:
	var frame: Transform3D = main.titan._frame
	return frame * Vector3(lerpf((hero * frame).x, (king.pos * frame).x, 0.6), 0, -8.0)


func _free_side(hero: Vector3) -> float:
	var best := 0.0
	var most := -INF
	var goal := _stage_at(hero, main.titan.crown())
	for side: float in SIDES:
		var near := Build.flat(_behind(hero) + _facing() * (NEAR * Vector3(side, 1, 1)))
		var far := Build.flat(_behind(hero) + _facing() * (FAR * Vector3(side, 1, 1)))
		var room := minf(main.street.SIDE - maxf(absf(near.x), absf(far.x)), _room([[near, far], [near, near.move_toward(goal, AHEAD)], [far, far.move_toward(goal, AHEAD)]]))
		var worth := 10.0 * minf(room, FREE) + minf(room, _room([[hero, near], [hero, far]])) - 0.5 * absf(side)
		if worth > most:
			most = worth
			best = side
	return best


func _room(lines: Array) -> float:
	var room := INF
	for thing: Dictionary in main.arena.columns + main.arena.cars:
		if not thing.node.visible:
			continue
		for line: Array in lines:
			room = minf(room, Build.flat(Geometry3D.get_closest_point_to_segment(thing.pos, line[0], line[1]) - thing.pos).length() - thing.size)
	for head: Node3D in main.titan.whole():
		var bed: Vector3 = main.titan._shored(main.titan._bank(head), 0, main.titan._strand() + BED)
		for line: Array in lines:
			room = minf(room, Geometry3D.get_closest_point_to_segment(bed, line[0], line[1]).distance_to(bed) - 2.0 * head.size)
	return room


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
	return {from = Build.flat(at) + _facing(0.35) * Vector3(lerpf(9.0, 3.0, u), lerpf(1.8, 7.5, u), lerpf(13.0, 24.0, u)), to = main.titan._frame * Vector3(0, lerpf(3.4, 5.5, u), -9.0), fov = lerpf(60.0, 56.0, u)}


func death() -> Dictionary:
	if clock == 0:
		clock = 149
		var last := super().from as Vector3
		clock = 0
		_turn = _free_turn(super().from, last)
	var scene := super()
	scene.from = _swing(scene.from, _turn)
	scene.to = _swing(scene.to, _turn * 0.6)
	return scene


func _swing(from: Vector3, turn: float) -> Vector3:
	var hero: Vector3 = main.player.position
	return hero + (from - hero).rotated(Vector3.UP, turn)


func _free_turn(first: Vector3, last: Vector3) -> float:
	var hero: Vector3 = main.player.position + Vector3.UP
	var best := 0.0
	var most := -INF
	for i in TURNS:
		var turn := wrapf(TAU * i / TURNS, -PI, PI)
		var near := _swing(first, turn)
		var far := _swing(last, turn)
		var room := minf(main.street.SIDE - maxf(absf(near.x), absf(far.x)), _room([[hero, near], [hero, far]]))
		for head: Node3D in main.titan.heads:
			var home: Vector3 = main.titan.perch(head)
			for spot: Vector3 in [home, home + (hero - home).normalized() * 2.0 * head.size, home.lerp(main.titan._root(head), 0.4)]:
				for eye: Vector3 in [near, far]:
					room = minf(room, Geometry3D.get_closest_point_to_segment(spot, hero, eye).distance_to(spot) - SKULL * head.size)
		var worth := minf(room, ROOM) - 0.4 * absf(turn)
		if worth > most:
			most = worth
			best = turn
	return best
