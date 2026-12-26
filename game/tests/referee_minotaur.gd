extends "res://tests/referee.gd"

const Frame = preload("res://minotaur_frame.gd")
const TUBES := {
	hips = [Vector3(0, 7.0, -1.7), Vector3(0, 8.6, -0.8), 2.4], chest = [Vector3(0, 10.6, 0.4), Vector3(0, 12.6, 0.4), 2.9],
	head = [Vector3(0, 0.1, 0.4), Vector3(0, -0.3, 4.0), 1.2], horn = [Vector3(2.6, 1.5, -0.2), Frame.HORN_TIP, 0.3],
}
const LIMB_SIZES := {upper = 1.35, fore = 1.35, hand = 0.95, thigh = 1.45, shin = 0.85, shank = 0.55}
const BLADE := 3.4

var _landed := {}
var _outward := {}


func _init(game: Node3D) -> void:
	limits = LIMITS.merged({"knee folds too far": 166.0, "head breaks from the neck": 75.0, "palm faces outward": 45.0, "in his own body": 0.9})
	super(game)


func _held(_thing: Dictionary) -> bool:
	return false


func _things() -> Array:
	var flying: Array = main.arena.cars.filter(func(c: Dictionary) -> bool: return c.drop > 0)
	for car: Dictionary in flying:
		car.node.visible = false
	var list := super()
	for car: Dictionary in flying:
		car.node.visible = true
	for wall: Dictionary in main.arena.walls:
		if wall.node.position.y > -0.5:
			list.append({solid = _solid(wall.kind, wall.node), pose = _rigid(wall.node.global_transform)})
	return list


func anatomy() -> Array[Dictionary]:
	var t: Node3D = main.titan
	var f: Node3D = t.frame
	var hot: bool = t._doing(["_charge", "_stuck", "_gore", "_rush"])
	var body: Array[Dictionary] = [
		_tube_of("hips", "torso", "torso", f.hips, TUBES.hips, false), _tube_of("chest", "torso", "torso", f.chest, TUBES.chest, false),
		_tube_of("head", "head", "torso", f.head * f._face, TUBES.head, hot),
	]
	for i in 2:
		var side := i * 2.0 - 1.0
		var name := "left " if i == 0 else "right "
		if f.horned[i]:
			var row: Array = TUBES.horn
			body.append(_tube_of(name + "horn", "head", "torso", f.head * f._face, [row[0] * Vector3(side, 1, 1), row[1] * Vector3(side, 1, 1), row[2]], hot))
		var hand: RefCounted = f.hands[i]
		var foot: RefCounted = f.feet[i]
		var elbow: Vector3 = hand.limb.lower.transform.origin
		var wrist: Vector3 = hand.pos - hand.way * Frame.PALM
		body.append(_link(name + "upper arm", "arm", name + "arm", hand.limb.upper.transform.origin, elbow, LIMB_SIZES.upper, hand.limb.upper.transform.basis.x))
		body.append(_link(name + "forearm", "arm", name + "arm", elbow, wrist, LIMB_SIZES.fore, hand.limb.lower.transform.basis.x))
		body.append(_link(name + "hand", "arm", name + "arm", hand.pos - hand.way * 0.6, hand.pos + hand.way * 0.6, LIMB_SIZES.hand, hand.limb.lower.transform.basis.x))
		var knee: Vector3 = foot.limb.lower.transform.origin
		var hoof: Vector3 = foot.pos + Vector3.UP * (foot.lift + 0.6)
		body.append(_link(name + "thigh", "leg", name + "leg", foot.limb.upper.transform.origin, knee, LIMB_SIZES.thigh, foot.limb.upper.transform.basis.x))
		body.append(_link(name + "shin", "leg", name + "leg", knee, foot.hock, LIMB_SIZES.shin, foot.limb.lower.transform.basis.x))
		body.append(_link(name + "shank", "leg", name + "leg", foot.hock, hoof, LIMB_SIZES.shank, Vector3(cos(foot.yaw), 0, -sin(foot.yaw))))
	if not t._loose:
		var y: Vector3 = f.axe.transform.basis.y
		body.append(_link("axe", "axe", "right arm", t._blade - y * (2.0 if t._short else 7.0), t._blade, 0.45, f.axe.transform.basis.z))
	if t._shaft:
		body.append(_link("shaft", "axe", "left arm", t.frame.hands[0].pos + t._point * 1.2, t.frame.hands[0].pos + t._point * 3.4, 0.35, f.chest.basis.x))
	return body


func _tube_of(title: String, limb: String, owner: String, pose: Transform3D, row: Array, grips: bool) -> Dictionary:
	var part := _link(title, limb, owner, pose * (row[0] as Vector3), pose * (row[1] as Vector3), row[2], pose.basis.x)
	part.grips = grips
	return part


func _link(title: String, limb: String, owner: String, a: Vector3, b: Vector3, radius: float, across: Vector3) -> Dictionary:
	var y := (b - a).normalized()
	var x := across.slide(y).normalized()
	var turn := Basis(x, y, x.cross(y))
	var grips: bool = main.titan._doing(["_charge", "_stuck", "_gore", "_rush"]) and limb in ["head", "arm"]
	return {title = title, limb = limb, parent = owner, solid = _rod(radius, a.distance_to(b)), pose = Transform3D(turn, (a + b) * 0.5), grips = grips, sole = false}


func _rod(radius: float, long: float) -> Dictionary:
	long = snappedf(long, 0.25)
	var key := "rod %.2f %.2f" % [radius, long]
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
	for pair: Array in [[a, b], [b, a]]:
		if pair[0].title.ends_with("upper arm") and pair[1].title == "chest" or pair[0].title.ends_with("thigh") and pair[1].title == "hips":
			return true
	if main.titan._clasp > 0.4 and [a, b].any(func(p: Dictionary) -> bool: return p.title == "axe") and [a, b].any(func(p: Dictionary) -> bool: return p.title == "left hand"):
		return true
	return a.limb == "axe" and b.limb == "axe"


func _check_space(body: Array[Dictionary]) -> void:
	var free := body.filter(func(part: Dictionary) -> bool: return not part.grips)
	var held := body.filter(func(part: Dictionary) -> bool: return part.grips)
	super(body if held.is_empty() else free as Array[Dictionary])
	for part: Dictionary in held:
		if part.limb == "head":
			var low := _lowest(part)
			_note("in the road", "head", -low.y, low, part.title)


func _check_motion(body: Array[Dictionary]) -> void:
	var here := body.map(func(part: Dictionary) -> String: return part.title)
	for title: String in _past.keys():
		if title not in here:
			_past.erase(title)
	super(body)
	for foot: RefCounted in main.titan.frame.feet:
		var title := "foot %d" % int(foot.side)
		var flat: bool = foot.lift < 0.05 and foot.step >= foot.frames and main.titan.frame.kneeling < 0.05
		var before: Vector3 = _landed.get(title, foot.pos)
		_slide[title] = _slide.get(title, 0.0) + Build.flat(foot.pos - before).length() if flat and _landed.get(title + " flat", false) else 0.0
		_landed[title + " flat"] = flat
		_landed[title] = foot.pos
		if step < 3 or main.titan._doing(["_charge", "_rush"]) and (main.titan._dazed or main.titan._runs > 0 or main.titan._speed.length() < 0.1):
			_slide[title] = 0.0
		_note("foot slides", "leg", _slide[title], foot.pos, title)


func _check_strikes() -> void:
	var t: Node3D = main.titan
	var hits: bool = action() in ["cleave", "flurry", "leap"] and t._blade_driven and t._blade.y < 1.6 and (action() != "leap" or t._bob > 0.4)
	if hits and not _landed.get("blade", false):
		_measure_strike("axe", t._blade, 1.4, "axe")
	_landed.blade = hits or _landed.get("blade", false) and t._blade.y < 4.0
	for hand: RefCounted in t.frame.hands:
		var low: bool = hand.driven and hand.pos.y < 1.3 and action() in ["smash", "swat"] and t._bare(hand.side)
		if low and not _landed.get(hand.side, false):
			_measure_strike("arm", hand.pos, 1.2, "left" if hand.side < 0.0 else "right")
		_landed[hand.side] = low


func _check_angles() -> void:
	var f: Node3D = main.titan.frame
	var chest: Basis = f.chest.basis.orthonormalized()
	for hand: RefCounted in f.hands:
		var side := "left" if hand.side < 0.0 else "right"
		var top: Vector3 = hand.limb.upper.transform.basis.y
		var low: Vector3 = hand.limb.lower.transform.basis.y
		var joint: Vector3 = hand.limb.lower.transform.origin
		_note("stretches", "arm", maxf(top.length(), low.length()), joint, side)
		_note("elbow folds too far", "arm", rad_to_deg(top.angle_to(low)), joint, side)
		_note("arm behind the back", "arm", rad_to_deg(asin(clampf(-top.normalized().dot(chest.z), -1.0, 1.0))), joint, side)
		_outward[side] = _outward.get(side, 0.0) + 1.0 if (hand.palm.basis.x.normalized() as Vector3).dot(chest.x) < -0.4 else 0.0
		_note("palm faces outward", "arm", _outward[side], hand.pos, side)
	for foot: RefCounted in f.feet:
		var side := "left" if foot.side < 0.0 else "right"
		var top: Vector3 = foot.limb.upper.transform.basis.y
		var low: Vector3 = foot.limb.lower.transform.basis.y
		var joint: Vector3 = foot.limb.lower.transform.origin
		_note("stretches", "leg", maxf(top.length(), low.length()), joint, side)
		_note("knee folds too far", "leg", rad_to_deg(top.angle_to(low)), joint, side)
		var ahead := Build.flat((top.normalized() - low.normalized()))
		if top.angle_to(low) > 0.4 and ahead.length() > 0.3 and f.kneeling < 0.1:
			_note("knee points away from the foot", "leg", rad_to_deg(ahead.angle_to(Vector3(sin(foot.yaw), 0, cos(foot.yaw)))), joint, side)
	_note("head breaks from the neck", "head", rad_to_deg(f.look.length()), f.on_head(Frame.FACE))
