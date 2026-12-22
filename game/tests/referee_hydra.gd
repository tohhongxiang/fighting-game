extends "res://tests/referee.gd"

const Neck = preload("res://neck.gd")
const EVERY := 2
const JAW := 1.9
const THICK := 1.2
const TAPER := 9.0

var _bit := {}


func _init(game: Node3D) -> void:
	limits = LIMITS.merged({"neck bends too far": 62.0, "neck leaves the body": 0.6, "head breaks from the neck": 100.0, "in his own body": 0.9})
	super(game)


func action() -> String:
	return "kneel" if main.titan.kneel > 0 else super()


func _held(_thing: Dictionary) -> bool:
	return false


func anatomy() -> Array[Dictionary]:
	var t: Node3D = main.titan
	var body: Array[Dictionary] = []
	for head: Node3D in t.heads:
		if head.neck.joints.is_empty() or t._depth > 1.0 or head.pos.y < 0.0:
			continue
		var name := "%s %d" % [head.kind, head.id]
		if head.skull.visible and head.life == t.Life.WHOLE:
			body.append(_part(name + " skull", "head", name, 0.8 * head.size, 3.3 * head.size, head.skull.global_transform * Vector3(0, 0.2, 0.85), head, head.skull.global_basis.orthonormalized() * Basis(Vector3.RIGHT, PI / 2.0)))
		for i in range(0, Neck.COUNT, EVERY):
			var middle: Vector3 = (head.neck.joints[i] + head.neck.joints[i + 1]) * 0.5
			if middle.y > -1.0:
				body.append(_part("%s link %d" % [name, i], "neck", name, _girth(i, head.size) * 0.92, Neck.LINK, middle, head, _turn(head.neck, i)))
	return body


func _part(title: String, limb: String, owner: String, radius: float, long: float, at: Vector3, head: Node3D, turn: Basis) -> Dictionary:
	return {title = title, limb = limb, parent = owner, lane = head.lane, solid = _tube(radius, long), pose = Transform3D(turn, at), grips = false, sole = false, shore = at.z < main.titan.SHORE - 0.5}


func _girth(i: int, size: float) -> float:
	return size * lerpf(Neck.SLIM, THICK, smoothstep(0.0, TAPER, i))


func _turn(neck: RefCounted, i: int) -> Basis:
	var y: Vector3 = (neck.joints[i] - neck.joints[i + 1]).normalized()
	return Basis(y.cross(neck.backs[i]), y, neck.backs[i]).orthonormalized()


func _gap(joints: PackedVector3Array, root: Vector3) -> float:
	var near := INF
	for i in Neck.COUNT:
		near = minf(near, Geometry3D.get_closest_point_to_segment(root, joints[i], joints[i + 1]).distance_to(root))
	return near


func _tube(radius: float, long: float) -> Dictionary:
	var key := "tube %.2f %.2f" % [radius, long]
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
	if a.parent == b.parent:
		return true
	return _hidden_in_body(a.pose.origin) or _hidden_in_body(b.pose.origin)


func _hidden_in_body(at: Vector3) -> bool:
	return ((at - main.titan.center() - Vector3(0, 1.0, 1.5)) / Vector3(12.0, 7.5, 8.5)).length() < 1.0


func _lowest(part: Dictionary) -> Vector3:
	return Vector3(0, INF, 0) if part.shore else super(part)


func _check_motion(body: Array[Dictionary]) -> void:
	var here := body.map(func(part: Dictionary) -> String: return part.title)
	for title: String in _past.keys():
		if title not in here:
			_past.erase(title)
	super(body)


func _check_strikes() -> void:
	for head: Node3D in main.titan.heads:
		var lands: bool = head.resting and not _bit.get(head.id, false)
		_bit[head.id] = head.resting
		if lands and head.numb == 0 and (action() in ["strike", "chain"] or head.hunt >= 0):
			_measure_strike("head", head.pos, head.size * JAW, head.title())


func _check_angles() -> void:
	for head: Node3D in main.titan.heads:
		if main.titan._depth > 1.0 or head.pos.y < 0.0:
			continue
		var name: String = "%s %d" % [head.kind, head.id]
		var joints: PackedVector3Array = head.neck.joints
		var worst := 0.0
		var at: Vector3 = joints[0]
		for i in Neck.COUNT - 1:
			if joints[i + 2].y < 0.0 or _hidden_in_body(joints[i + 1]):
				break
			var bend := rad_to_deg((joints[i] - joints[i + 1]).angle_to(joints[i + 1] - joints[i + 2]))
			if bend > worst:
				worst = bend
				at = joints[i + 1]
		_note("neck bends too far", "neck", worst, at, name)
		_note("neck leaves the body", "neck", _gap(joints, main.titan._root(head)), main.titan._root(head), name)
		_note("head breaks from the neck", "head", rad_to_deg(head.look.angle_to(joints[0] - joints[1])), joints[0], name)
