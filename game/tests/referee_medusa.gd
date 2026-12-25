extends "res://tests/referee.gd"

const Rig = preload("res://medusa_rig.gd")
const POUNCE_SIDE := 3.0
const TIP_ON_ROAD := 0.6

var _bit := {}
var _frames := {}
var _tip := Vector3.ZERO


func _init(game: Node3D) -> void:
	limits = LIMITS.merged({"in his own body": 0.9, "tail bends too far": 75.0})
	super(game)


func start() -> void:
	super()
	_frames = {}


func watch() -> void:
	if main.titan._striking:
		_tip = main.titan._tail_at(Rig.LINKS)
	super()


func _held(_thing: Dictionary) -> bool:
	return false


func _things() -> Array:
	var list := []
	for panel: Dictionary in main.arena.panels:
		if panel.drop == 0:
			list.append({solid = _tube(0.35, 5.4), pose = Transform3D(Basis(Vector3.UP, panel.node.rotation.y) * Basis(Vector3.BACK, PI / 2.0), panel.node.position + Vector3.UP * 1.6)})
	for stone: Node3D in main.hazards.boulders():
		list.append({solid = _tube(1.1, 2.0), pose = Transform3D(Basis.IDENTITY, Build.flat(stone.position) + Vector3.UP)})
	return list


func action() -> String:
	var body := super()
	return body if body != "walk" or not main.titan._hair.is_valid() else String(main.titan._hair.get_method()).trim_prefix("_")


func _check_flow() -> void:
	super()
	if main.titan._hair.is_valid():
		_bored = 0


func anatomy() -> Array[Dictionary]:
	var t: Node3D = main.titan
	var rig: Node3D = t._rig
	var body: Array[Dictionary] = []
	body.append(_link("torso", "torso", "torso", rig.root(), rig.chest * Vector3(0, 10.2, 0), 1.9, 5.6))
	body.append(_link("skull", "head", "torso", rig.face(Vector3(0, 0.9, 0.3)), rig.face(Vector3(0, 2.9, 0.1)), 1.5, 2.4))
	for hand: RefCounted in rig.hands:
		var name: String = hand.title()
		var joint: Vector3 = hand.limb.lower.transform.origin
		body.append(_link(name + " upper", "arm", name, hand.shoulder(rig.chest).lerp(joint, 0.3), joint, 0.75, 3.2))
		body.append(_link(name + " fore", "arm", name, joint, hand.pos, 0.6, 4.6))
		body.append(_link(name + " palm", "arm", name, hand.pos, hand.palm() + (hand.palm() - hand.pos) * 0.5, 0.45, 2.4))
	for i in range(1, Rig.LINKS - 1):
		body.append(_link("tail %d" % i, "tail", "tail", rig.tail.joints[i], rig.tail.joints[i + 1], Rig.girth(i) * 0.85, Rig.LINK))
	return body


func _link(title: String, limb: String, owner: String, a: Vector3, b: Vector3, radius: float, long: float) -> Dictionary:
	var y := (b - a).normalized()
	var turn: Basis = _frames.get(title, Basis(Quaternion(Vector3.UP, y)))
	turn = (Basis(Quaternion(turn.y.normalized(), y)) * turn).orthonormalized()
	_frames[title] = turn
	return {title = title, limb = limb, parent = owner, solid = _tube(radius, long), pose = Transform3D(turn, (a + b) * 0.5), grips = false, sole = false}


func _tube(radius: float, long: float) -> Dictionary:
	var key := "tube %.2f %.1f" % [radius, long]
	if _solids.has(key):
		return _solids[key]
	var points := PackedVector3Array()
	for i in 10:
		for y: float in [-0.5, 0.5]:
			points.append(Vector3(cos(TAU * i / 10.0) * radius, y * long, sin(TAU * i / 10.0) * radius))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var home := Vector3(SPACING * (_solids.size() + 1), 0, 0)
	var solid := {shapes = [shape], points = points, middle = Vector3.ZERO, reach = Vector2(radius, long * 0.5).length(), home = home}
	_add_body(solid.shapes, Transform3D(Basis.IDENTITY, home), PARTS)
	_solids[key] = solid
	return solid


func _joined(a: Dictionary, b: Dictionary) -> bool:
	if a.limb == "tail" and b.limb == "tail":
		return absi(int(a.title.get_slice(" ", 1)) - int(b.title.get_slice(" ", 1))) < 4
	if a.parent == b.parent:
		return true
	return [a, b].any(func(p: Dictionary) -> bool: return p.limb == "tail" and int(p.title.get_slice(" ", 1)) > Rig.LINKS - 5) and [a, b].any(func(p: Dictionary) -> bool: return p.limb == "torso")


func _check_strikes() -> void:
	for hand: RefCounted in main.titan._rig.hands:
		var lands: bool = hand.resting and not _bit.get(hand.title(), false)
		_bit[hand.title()] = hand.resting
		if lands and action() in ["claw", "pounce"]:
			_measure_strike("arm", hand.palm() - Vector3(POUNCE_SIDE * hand.side * float(action() == "pounce"), 0, 0), 1.3, hand.title())
	var landed: bool = _bit.get("tail", false) and not main.titan._striking
	_bit.tail = main.titan._striking
	if landed and action() in ["slam", "crack"] and main.stage.ground[0].grow(-1.0).has_point(Vector2(_tip.x, _tip.z)):
		_measure_strike("tail", _tip, TIP_ON_ROAD, "tail tip")


func _check_angles() -> void:
	var rig: Node3D = main.titan._rig
	for hand: RefCounted in rig.hands:
		_note("stretches", "arm", hand.limb.lower.transform.basis.y.length(), hand.pos, hand.title())
		if not hand.able():
			continue
		var top: Vector3 = hand.limb.upper.transform.basis.y.normalized()
		var low: Vector3 = hand.limb.lower.transform.basis.y.normalized()
		var joint: Vector3 = hand.limb.lower.transform.origin
		_note("elbow folds too far", "arm", rad_to_deg(top.angle_to(low)), joint, hand.title())
		_note("arm behind the back", "arm", rad_to_deg(asin(clampf(-top.dot(rig.chest.basis.z.normalized()), -1.0, 1.0))), joint, hand.title())
	_note("neck twists", "head", rad_to_deg(rig.head.basis.z.angle_to(rig.chest.basis.z)), rig.head.origin)
	for i in range(1, Rig.LINKS - 1):
		var bend := rad_to_deg((rig.tail.joints[i] - rig.tail.joints[i + 1]).angle_to(rig.tail.joints[i - 1] - rig.tail.joints[i]))
		_note("tail bends too far", "tail", bend, rig.tail.joints[i], "tail %d" % i)


func _check_hero(body: Array[Dictionary]) -> void:
	super(body.filter(func(p: Dictionary) -> bool: return p.limb != "tail") if main.player.state == main.player.State.ROLL else body)


func _covers(item: Dictionary, at: Vector3) -> bool:
	if item.kind == "venom":
		return item.node.position.distance_to(at) < 6.0
	if item.kind == "gaze" and item.node.has_meta("line"):
		var line: Array = item.node.get_meta("line")
		return Geometry3D.get_closest_point_to_segment(at, line[0], line[1]).distance_to(at) < DASH + 1.6
	if item.node.has_meta("swathe"):
		return item.node.holds(at) or item.node.holds(at.move_toward(item.node.position, DASH))
	return super(item, at)
