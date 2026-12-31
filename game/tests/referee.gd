extends RefCounted

const Build = preload("res://build.gd")
const Bot = preload("res://tests/bot.gd")

const LIMITS := {
	"in a building": 0.5, "in the road": 0.35, "in an object": 0.6, "in his own body": 0.8,
	"jumps": 0.9, "shakes": 4.0, "spins": 40.0, "stretches": 1.06, "foot slides": 0.8,
	"elbow bends backward": 45.0, "elbow folds too far": 150.0, "arm behind the back": 65.0,
	"elbow points the wrong way": 80.0, "elbow in his chest": 0.8, "wrist comes off": 0.35, "wrist breaks": 60.0,
	"knee points away from the foot": 75.0, "knee folds too far": 155.0, "ankle breaks": 60.0,
	"neck twists": 85.0, "waist twists": 80.0,
	"hero in his body": 0.5, "hero in a wall": 0.3, "hero in an object": 0.4, "hero leaves the arena": 0.05,
	"hero off the screen": 0.97, "hero hidden by a building": 30.0,
	"the camera is blocked": 0.5, "strike misses its circle": 1.5, "hit without a warning": 0.5, "he does nothing": 480.0, "not a number": 0.5,
}
const WORLD := 1
const PARTS := 2
const SPACING := 400.0
const SLAB := 2.5
const WIDE := 6.0
const SPACE_EVERY := 4
const WARNING_MIN := 12
const WARNING_MEMORY := 20
const SETTLE := 60
const LENS := 1.5
const SHAKE := 0.25
const FIST_ON_ROAD := 2.2
const DASH := 3.0
const SLOW_HURTS := ["Burns", "Poison"]
const TRENCH := 1.7
const ELBOW := 1.6
const SIDEWAYS := 0.75

var main: Node3D
var limits := LIMITS
var found := {}
var seen := {}
var step := 0

var _solids := {}
var _bodies := []
var _past := {}
var _slide := {}
var _shaken := {}
var _warned := -WARNING_MEMORY
var _weight := 1
var _health := 0
var _hidden := 0
var _bored := 0
var _resting := {}
var _awake := 0
var _lens := SphereShape3D.new()
var _capsule := CapsuleShape3D.new()
var _elbow := SphereShape3D.new()
var _query := PhysicsShapeQueryParameters3D.new()


func _init(game: Node3D) -> void:
	main = game
	_lens.radius = LENS
	_capsule.radius = 0.35
	_capsule.height = 1.8
	_elbow.radius = ELBOW
	for mesh: MeshInstance3D in main.street.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		if box.size.y > 6.0 and minf(box.size.x, box.size.z) > 2.0 and mesh.mesh is ArrayMesh and not main.street._furniture.is_ancestor_of(mesh):
			_add_body([_hull(mesh.mesh.get_faces(), mesh.global_transform)], Transform3D.IDENTITY, WORLD)
	anatomy()
	_things()


func start() -> void:
	step = 0
	found = {}
	_past = {}
	_slide = {}
	_shaken = {}
	_warned = -WARNING_MEMORY
	_health = main.player.health
	_hidden = 0
	_bored = 0
	_awake = 0
	_resting = {}


func watch() -> void:
	step += 1
	_check_damage()
	if main.freeze > 0 and main.phase == main.Phase.FIGHT:
		return
	_awake += 1
	var body := anatomy()
	for part: Dictionary in body:
		if not part.pose.is_finite():
			_note("not a number", part.limb, 1.0, Vector3.ZERO, part.title)
			return
	if step % SPACE_EVERY == 0:
		_weight = SPACE_EVERY
		_check_space(body)
		if step > SETTLE:
			_check_camera(body)
		_weight = 1
	_check_motion(body)
	_check_strikes()
	if main.titan.fallen == 0:
		_check_angles()
		_check_elbows(body)
	if main.phase == main.Phase.FIGHT and main.titan.health > 0.0:
		_check_hero(body)
		_check_flow()


func action() -> String:
	var t: Node3D = main.titan
	if t.fallen > 0:
		return "fall"
	if t.health <= 0.0:
		return "doomed"
	if t.kneel > 0:
		return "kneel"
	if t._attack.is_valid():
		return String(t._attack.get_method()).trim_prefix("_")
	return "walk"


func anatomy() -> Array[Dictionary]:
	var t: Node3D = main.titan
	var rows := [["torso", "torso", t._torso, ""], ["head", "head", t._head, "torso"]]
	for hand: RefCounted in t.hands:
		var side := "left " if hand.side < 0 else "right "
		rows.append_array([[side + "upper arm", "arm", hand.arm.upper, "torso"], [side + "forearm", "arm", hand.arm.lower, side + "upper arm"], [side + "fist", "arm", hand.fist, side + "forearm"]])
	for foot: RefCounted in t.feet:
		var side := "left " if foot.side < 0 else "right "
		rows.append_array([[side + "thigh", "leg", foot.leg.upper, "torso"], [side + "shin", "leg", foot.leg.lower, side + "thigh"], [side + "foot", "leg", foot.sole, side + "shin"]])
	var body: Array[Dictionary] = []
	for row: Array in rows:
		var node: Node3D = row[2]
		if node.visible:
			body.append({
				title = row[0], limb = row[1], parent = row[3], solid = _solid(row[0], node), pose = _rigid(node.global_transform),
				grips = t.clinging() and node == t._grip_hand.fist, sole = t.fallen == 0 and t.feet.any(func(foot: RefCounted) -> bool: return foot.sole == node),
			})
	return body


func _held(thing: Dictionary) -> bool:
	return main.titan.hands.any(func(h: RefCounted) -> bool: return h.prey == thing)


func _things() -> Array:
	var loose: Array = (main.arena.cars + main.arena.columns).filter(func(thing: Dictionary) -> bool: return thing.node.visible and not _held(thing))
	return loose.map(func(thing: Dictionary) -> Dictionary:
		return {solid = _solid(thing.kind, thing.node), pose = _rigid(thing.node.global_transform)})


func _check_space(body: Array[Dictionary]) -> void:
	var things := _things()
	for part in body:
		var wall := _overlap(part.solid, part.pose, WORLD)
		if not part.grips:
			_note("in a building", part.limb, wall.depth, wall.at, part.title)
		var low := _lowest(part)
		_note("in the road", part.limb, -low.y, low, part.title)
		for thing: Dictionary in things:
			var hit := _between(part, thing)
			_note("in an object", part.limb, hit.depth, hit.at, part.title)
	for i in body.size():
		for k in range(i + 1, body.size()):
			var a: Dictionary = body[i]
			var b: Dictionary = body[k]
			if _joined(a, b):
				continue
			var hit := _between(b, a)
			_note("in his own body", b.limb + " in " + a.limb, hit.depth, hit.at, b.title + " in " + a.title)


func _joined(a: Dictionary, b: Dictionary) -> bool:
	return a.parent == b.title or b.parent == a.title or a.parent == b.parent and a.parent != ""


func _check_motion(body: Array[Dictionary]) -> void:
	for part in body:
		var past: Array = _past.get(part.title, [])
		var here: Vector3 = part.pose * part.solid.middle
		part.last = part.pose if past.is_empty() else past[-1].pose
		past.append({at = here, pose = part.pose, turn = part.pose.basis.get_rotation_quaternion()})
		if past.size() > 4:
			past.pop_front()
		_past[part.title] = past
		if past.size() == 4 and step > SETTLE:
			var speeds := range(3).map(func(i: int) -> float: return past[i].at.distance_to(past[i + 1].at))
			var burst: float = speeds[1] - maxf(speeds[0], speeds[2])
			var flicker: float = minf(speeds[1], speeds[2]) - past[1].at.distance_to(past[3].at)
			_note("jumps", part.limb, maxf(burst, flicker), here, part.title)
			var kicks := range(2).map(func(i: int) -> Vector3: return past[i + 2].at - past[i + 1].at * 2.0 + past[i].at)
			var turned: bool = kicks[0].dot(kicks[1]) < 0.0 and minf(kicks[0].length(), kicks[1].length()) > SHAKE
			_shaken[part.title] = _shaken.get(part.title, 0.0) + 1.0 if turned else maxf(_shaken.get(part.title, 0.0) - 0.5, 0.0)
			_note("shakes", part.limb, _shaken[part.title], here, part.title)
			_note("spins", part.limb, rad_to_deg(past[2].turn.angle_to(past[3].turn)), here, part.title)
		if part.sole:
			var low := _lowest(part)
			var before: Vector3 = part.last * (part.pose.affine_inverse() * low)
			_slide[part.title] = _slide.get(part.title, 0.0) + Build.flat(low - before).length() if maxf(low.y, before.y) < 0.1 and not _rushes() else 0.0
			_note("foot slides", part.limb, _slide[part.title], here, part.title)


func _rushes() -> bool:
	var t: Node3D = main.titan
	return action() == "charge" and t._t > t.CHARGE_TELL and t._t <= t.CHARGE_TELL + t._run.rush + t._run.slide


func _check_strikes() -> void:
	for hand: RefCounted in main.titan.hands:
		var lands: bool = hand.resting and not _resting.get(hand.side, false)
		_resting[hand.side] = hand.resting
		if not lands or not action() in ["slam", "barrage", "double", "quake"]:
			continue
		var down: Array = main.titan.hands.filter(func(h: RefCounted) -> bool: return h.resting) if action() == "quake" else [hand]
		_measure_strike("arm", down.reduce(func(sum: Vector3, h: RefCounted) -> Vector3: return sum + h.fist.position, Vector3.ZERO) / down.size(), FIST_ON_ROAD, hand.title())


func _measure_strike(limb: String, at: Vector3, low: float, title: String) -> void:
	var fresh: Array = main.hazards._items.filter(func(i: Dictionary) -> bool: return i.kind == "bit" and i.t < WARNING_MIN and i.node.has_meta("half"))
	var gaps := fresh.map(func(i: Dictionary) -> float: return Build.flat(i.node.position - at).length() + maxf(at.y - low, 0.0))
	_note("strike misses its circle", limb, 0.0 if gaps.is_empty() else gaps.min(), at, title)


func _check_angles() -> void:
	var t: Node3D = main.titan
	var chest: Basis = t._torso.global_basis.orthonormalized()
	for hand: RefCounted in t.hands:
		if hand.health <= 0.0:
			continue
		var side := "left" if hand.side < 0 else "right"
		var joint: Vector3 = hand.arm.lower.global_position
		var top: Vector3 = hand.arm.upper.global_basis.y
		var low: Vector3 = hand.arm.lower.global_basis.y
		_note("stretches", "arm", maxf(top.length(), low.length()), joint, side)
		top = top.normalized()
		low = low.normalized()
		var flex := rad_to_deg(top.angle_to(low))
		_note("elbow folds too far", "arm", flex, joint, side)
		_note("arm behind the back", "arm", rad_to_deg(asin(clampf(-top.dot(chest.z), -1.0, 1.0))), joint, side)
		if flex > 25.0 and top.dot(chest.y) < 0.3:
			_note("elbow bends backward", "arm", rad_to_deg(asin(clampf(-low.slide(top).normalized().dot(chest.z), -1.0, 1.0))), joint, side)
	var ahead := Vector3.ZERO
	for foot: RefCounted in t.feet:
		var side := "left" if foot.side < 0 else "right"
		var joint: Vector3 = foot.leg.lower.global_position
		var top: Vector3 = foot.leg.upper.global_basis.y
		var low: Vector3 = foot.leg.lower.global_basis.y
		var sole: Basis = foot.sole.global_basis.orthonormalized()
		ahead += sole.z
		_note("stretches", "leg", maxf(top.length(), low.length()), joint, side)
		top = top.normalized()
		low = low.normalized()
		var flex := rad_to_deg(top.angle_to(low))
		_note("knee folds too far", "leg", flex, joint, side)
		_note("ankle breaks", "leg", rad_to_deg((-low).angle_to(sole.y)), foot.sole.global_position, side)
		if flex > 25.0:
			var axis := (top + low).normalized()
			_note("knee points away from the foot", "leg", rad_to_deg((-low.slide(top)).slide(axis).angle_to(sole.z.slide(axis))), joint, side)
	_note("neck twists", "head", rad_to_deg(t._head.global_basis.z.angle_to(chest.z)), t._head.global_position)
	if absf(chest.z.y) < 0.8 and Build.flat(ahead).length() > 0.5:
		_note("waist twists", "torso", rad_to_deg(Build.flat(chest.z).angle_to(Build.flat(ahead))), t._torso.global_position)


func _check_elbows(body: Array[Dictionary]) -> void:
	var t: Node3D = main.titan
	if not "hands" in t or not "_torso" in t:
		return
	var chest: Basis = t._torso.global_basis.orthonormalized()
	for hand: RefCounted in t.hands:
		if hand.health <= 0.0 or t._on_wall > 0.0:
			continue
		var side := "left" if hand.side < 0 else "right"
		var from: Vector3 = hand.arm.upper.global_position
		var joint: Vector3 = hand.arm.lower.global_position
		var low: Vector3 = hand.arm.lower.global_basis.y.normalized()
		var top := (joint - from).normalized()
		var fist: Vector3 = hand.fist.global_position
		var solid := {shapes = [_elbow], reach = ELBOW, middle = Vector3.ZERO}
		_note("elbow in his chest", "arm", _between({solid = solid, pose = Transform3D(Basis.IDENTITY, joint)}, body[0]).depth, joint, side)
		_note("wrist comes off", "arm", (fist - joint).slide(low).length(), fist, side)
		_note("wrist breaks", "arm", rad_to_deg(low.angle_to(hand.fist.global_basis.z)), fist, side)
		if rad_to_deg(top.angle_to(low)) > 25.0 and absf(top.dot(chest.x)) < SIDEWAYS:
			var pitch := atan2(top.dot(chest.z), -top.dot(chest.y))
			var natural := -chest.y * sin(pitch) - chest.z * cos(pitch)
			var axis := (fist - from).normalized()
			_note("elbow points the wrong way", "arm", rad_to_deg((joint - from).slide(axis).angle_to(natural.slide(axis))), joint, side)


func _check_camera(body: Array[Dictionary]) -> void:
	var eye: Transform3D = main._camera.transform
	var at := eye * Vector3(0, 0, -2.0 * LENS)
	var lens := {solid = {shapes = [_lens], reach = LENS, middle = Vector3.ZERO}, pose = Transform3D(Basis.IDENTITY, at)}
	var depth: float = _overlap(lens.solid, lens.pose, WORLD).depth
	for thing: Dictionary in _things() + body:
		depth = maxf(depth, _between(lens, thing).depth)
	_note("the camera is blocked", "camera", depth, at)


func _check_hero(body: Array[Dictionary]) -> void:
	var at: Vector3 = main.player.position
	var hero := {solid = {shapes = [_capsule], reach = 1.0, middle = Vector3.ZERO}, pose = Transform3D(Basis.IDENTITY, at + Vector3.UP)}
	_note("hero in a wall", "hero", _overlap(hero.solid, hero.pose, WORLD).depth, at)
	for part in body:
		_note("hero in his body", part.limb, _between(hero, part).depth, at, part.title)
	for thing: Dictionary in _things():
		_note("hero in an object", "hero", _between(hero, thing).depth, at)
	_note("hero leaves the arena", "hero", at.distance_to(main.clamp_to_street(at)), at)
	if step < SETTLE or main._camera.shot.is_valid():
		return
	var seen_at: Vector3 = main._camera.transform.affine_inverse() * (at + Vector3.UP)
	var half := -seen_at.z * tan(deg_to_rad(main._camera.fov * 0.5))
	_note("hero off the screen", "hero", maxf(absf(seen_at.y), absf(seen_at.x) * 9.0 / 16.0) / maxf(half, 0.01), at)
	var ray := PhysicsRayQueryParameters3D.create(main._camera.position, at + Vector3.UP, WORLD)
	_hidden = 0 if main.get_world_3d().direct_space_state.intersect_ray(ray).is_empty() else _hidden + 1
	_note("hero hidden by a building", "hero", _hidden, at)


func _check_damage() -> void:
	var at: Vector3 = main.player.position
	for item: Dictionary in main.hazards._items:
		if is_instance_valid(item.node) and item.t >= WARNING_MIN and _covers(item, at):
			_warned = _awake
	if main.player.health < _health:
		_note("hit without a warning", main.cause, 0.0 if main.cause in SLOW_HURTS or _awake - _warned <= WARNING_MEMORY else 1.0, at)
		var title: String = "hit: " + main.cause
		seen[title] = seen.get(title, 0) + 1
	_health = main.player.health


func _covers(item: Dictionary, at: Vector3) -> bool:
	if item.kind == "ring":
		return item.node.visible and Build.flat(at - item.node.position).length() < item.node.get_meta("radius") + 4.0
	if item.kind == "pool":
		var state: Dictionary = item.node.get_meta("state")
		return (state.kind in ["acid", "gas"] or state.live > 0) and Build.flat(at - item.node.position).length() < state.wide + DASH
	if item.kind == "tide":
		return absf(main.hazards.tide_gap(item.node, at)) < 5.0
	if item.kind == "sweep":
		return Bot.near_ray(main, at) < 2.0 * DASH
	if item.kind == "trench":
		return Build.flat(at - item.node.position).length() < TRENCH + DASH
	if item.kind == "bit" or not item.node.has_meta("half"):
		return false
	var half: Vector2 = item.node.get_meta("half") + Vector2.ONE * DASH
	var local := Build.flat(main.hazards.lane_at(item.node, at))
	return absf(local.x) < half.x and absf(local.z) < half.y if item.node.get_meta("lane") else local.length() < half.x


func _check_flow() -> void:
	var now := action()
	_bored = _bored + 1 if now == "walk" else 0
	_note("he does nothing", "titan", _bored, main.titan.center())
	var t: Node3D = main.titan
	if t._attack.is_valid() and t._t == 1:
		var title: String = now + (" (fury)" if t._fury else "")
		seen[title] = seen.get(title, 0) + 1


func _note(check: String, limb: String, value: float, at: Vector3, part := "") -> void:
	if value <= limits[check]:
		return
	var key := "%s | %s | %s" % [check, limb, action()]
	if not found.has(key):
		found[key] = {value = -INF, frames = 0, last = 0}
	var row: Dictionary = found[key]
	if row.last != step:
		row.frames += _weight
		row.last = step
	if value > row.value:
		row.merge({value = value, step = step, part = part, at = [at.x, at.y, at.z]}, true)


func _rigid(pose: Transform3D) -> Transform3D:
	var turn := pose.basis
	if turn.determinant() < 0.0:
		turn.x = -turn.x
	return Transform3D(turn.orthonormalized(), pose.origin)


func _lowest(part: Dictionary) -> Vector3:
	var low := Vector3(0, INF, 0)
	if (part.pose * part.solid.middle).y > part.solid.reach + 1.0:
		return low
	for point: Vector3 in part.solid.points:
		var at: Vector3 = part.pose * point
		if at.y < low.y:
			low = at
	return low


func _solid(title: String, node: Node3D) -> Dictionary:
	if _solids.has(title):
		return _solids[title]
	var shapes: Array[ConvexPolygonShape3D] = []
	var points := PackedVector3Array()
	var undo := _rigid(node.global_transform).affine_inverse()
	var meshes: Array = node.get_children().filter(func(c: Node) -> bool: return c is MeshInstance3D and c.name.ends_with("Skin"))
	if meshes.is_empty() or title.ends_with("fist"):
		meshes = node.find_children("*Skin", "MeshInstance3D", true, false)
	if meshes.is_empty():
		meshes = node.find_children("*", "MeshInstance3D", true, false)
	for mesh: MeshInstance3D in meshes:
		var place := undo * mesh.global_transform
		var layers := {}
		var faces := mesh.mesh.get_faces()
		var wide := mesh.get_aabb().size.x > WIDE
		for i in range(0, faces.size(), 3):
			var layer := floori((faces[i].y + faces[i + 1].y + faces[i + 2].y) / 3.0 / SLAB) if wide else 0
			if not layers.has(layer):
				layers[layer] = PackedVector3Array()
			layers[layer].append_array(faces.slice(i, i + 3))
		for layer: PackedVector3Array in layers.values():
			var hull := _hull(layer, place)
			shapes.append(hull)
			points.append_array(hull.points)
	var box := AABB(points[0], Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	var home := Vector3(SPACING * (_solids.size() + 1), 0, 0)
	var solid := {shapes = shapes, points = points, middle = box.get_center(), reach = 0.0, home = home}
	for point in points:
		solid.reach = maxf(solid.reach, point.distance_to(solid.middle))
	_add_body(shapes, Transform3D(Basis.IDENTITY, home), PARTS)
	_solids[title] = solid
	return solid


func _hull(faces: PackedVector3Array, place: Transform3D) -> ConvexPolygonShape3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = place * faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh.create_convex_shape(true, true)


func _add_body(shapes: Array, place: Transform3D, layer: int) -> void:
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_space(body, main.get_world_3d().space)
	for shape: Shape3D in shapes:
		PhysicsServer3D.body_add_shape(body, shape.get_rid())
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM, place)
	PhysicsServer3D.body_set_collision_layer(body, layer)
	_bodies.append([body, shapes])


func _between(a: Dictionary, b: Dictionary) -> Dictionary:
	if (a.pose * a.solid.middle).distance_to(b.pose * b.solid.middle) > a.solid.reach + b.solid.reach:
		return {depth = 0.0, at = Vector3.ZERO}
	var home := Transform3D(Basis.IDENTITY, b.solid.home)
	var hit := _overlap(a.solid, home * b.pose.affine_inverse() * a.pose, PARTS)
	hit.at = b.pose * (hit.at - b.solid.home)
	return hit


func _overlap(solid: Dictionary, pose: Transform3D, layer: int) -> Dictionary:
	var worst := {depth = 0.0, at = pose.origin}
	_query.collision_mask = layer
	_query.transform = pose
	for shape: Shape3D in solid.shapes:
		_query.shape = shape
		var pairs: Array[Vector3] = main.get_world_3d().direct_space_state.collide_shape(_query, 32)
		for i in range(0, pairs.size(), 2):
			var depth := pairs[i].distance_to(pairs[i + 1])
			if depth > worst.depth:
				worst = {depth = depth, at = pairs[i]}
	return worst
