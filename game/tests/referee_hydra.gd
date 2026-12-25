extends "res://tests/referee.gd"

const Neck = preload("res://neck.gd")
const Coast = preload("res://coast.gd")
const EVERY := 2
const JAW := 1.9
const THICK := 0.98
const TAPER := 9.0

var _bit := {}


func _init(game: Node3D) -> void:
	limits = LIMITS.merged({"neck bends too far": 62.0, "neck leaves the body": 0.6, "head breaks from the neck": 100.0, "in his own body": 0.9})
	super(game)


func _note(check: String, limb: String, value: float, at: Vector3, part := "") -> void:
	if check != "in a building" or action() != "quarry":
		super(check, limb, value, at, part)


func watch() -> void:
	super()
	if main.freeze > 0 and main.phase == main.Phase.FIGHT:
		var shaken: Vector3 = main.titan.position
		main.titan.position = Vector3.ZERO
		var sinking: Array = main.titan.whole().filter(func(h: Node3D) -> bool: return h.numb > 0).map(func(h: Node3D) -> String: return "%s %d" % [h.kind, h.id])
		_check_motion(anatomy().filter(func(p: Dictionary) -> bool: return p.parent in sinking))
		main.titan.position = shaken


func _check_flow() -> void:
	super()
	if main.titan._solos() > 0:
		_bored = 0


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
	if t._depth < 1.0:
		for paw: RefCounted in t._trunk.paws:
			body.append_array(_arm(paw))
	return body


func _arm(paw: RefCounted) -> Array[Dictionary]:
	var name: String = paw.title()
	var joint: Vector3 = paw.limb.lower.transform.origin
	var row: Array[Dictionary] = []
	for link: Array in [["upper", paw.limb.upper.transform.origin, joint, 1.15, paw.limb.sizes[0]], ["fore", joint, paw.pos, 0.8, paw.limb.sizes[1]], ["hand", paw.pos, paw.pos + paw.ahead() * 2.4, 0.55, 2.4]]:
		var y: Vector3 = (link[2] - link[1]).normalized()
		var turn := Basis(Quaternion(Vector3.UP, y))
		row.append(_part("%s %s" % [name, link[0]], "arm", name, link[3], link[4], (link[1] + link[2]) * 0.5, null, turn))
	return row


func _part(title: String, limb: String, owner: String, radius: float, long: float, at: Vector3, head: Node3D, turn: Basis) -> Dictionary:
	return {title = title, limb = limb, parent = owner, lane = head.lane if head else -1, solid = _tube(radius, long), pose = Transform3D(turn, at), grips = false, sole = false, shore = Coast.at(at) < -0.5}


func _girth(i: int, size: float) -> float:
	return size * lerpf(Neck.SLIM, THICK, smoothstep(1.0, TAPER, i))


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
	return (((at - main.titan.center()) * main.titan._frame.basis - Vector3(0, 3.0, 0.5)) / Vector3(8.5, 7.5, 7.0)).length() < 1.0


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
		if lands and head.numb == 0 and (action() in ["chain", "cascade"] or head.deed.is_valid() and head.deed.get_method() == "_strike"):
			_measure_strike("head", head.pos, head.size * JAW, head.title())
	for paw: RefCounted in main.titan._trunk.paws:
		var lands: bool = paw.resting and not _bit.get(paw.title(), false)
		_bit[paw.title()] = paw.resting
		if lands and action() in ["claw", "rend"]:
			_measure_strike("arm", paw.pos + paw.ahead() * 1.4, 1.3, paw.title())


func _check_angles() -> void:
	for paw: RefCounted in main.titan._trunk.paws:
		if main.titan._depth < 1.0:
			_note("stretches", "arm", paw.limb.lower.transform.basis.y.length(), paw.pos, paw.title())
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
