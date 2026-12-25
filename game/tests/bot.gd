extends RefCounted

const Build = preload("res://build.gd")
const Player = preload("res://player.gd")
const Gorgon = preload("res://tests/sense_medusa.gd")
const Bull = preload("res://tests/sense_minotaur.gd")
const VAST := 20.0

var skill := 1.0
var rng := RandomNumberGenerator.new()


static func idle() -> Dictionary:
	return {move = Vector2.ZERO, aim = Vector3(0, 0, -10), roll = false, melee = false, melee_held = false, shoot = false, shoot_held = false, pause = false, effects = false}


func think(main: Node3D) -> Dictionary:
	var input := idle()
	if main.titan.targets().is_empty():
		return input
	var me: Vector3 = main.player.position
	var goal: Dictionary = _goal(main)
	input.aim = goal.pos
	if main.titan.doomed():
		input.shoot = main.cinema.clock % 10 == 0
		return input
	var lure: Variant = Bull.lure(main) if main.stage.title == "Minotaur" and main.frame / 900 % 2 == 0 else null
	if lure != null and main.hazards.count("splat") == 0:
		var to: Vector3 = Build.flat(lure - me)
		input.move = Vector2(to.x, to.z).limit_length(1.0)
		return input
	var gap: Vector3 = Build.flat(goal.pos - me)
	var way := Vector3.ZERO
	if gap.length() > goal.reach:
		way = gap.normalized()
	elif goal.sword:
		input.melee = main.frame % 6 == 0
		input.melee_held = main.titan.kneel > 0 and goal.part == "plug" or goal.part == "stump"
	if not goal.sword or gap.length() > 8.0:
		input.shoot_held = true
	var escape: Vector3 = _escape(main, me, input)
	if escape != Vector3.ZERO:
		way = escape
		if main.player.state == Player.State.SWING:
			input.roll = true
		var next := me + way * 1.5
		if main.clamp_to_street(next).distance_to(next) > 0.8:
			way = -way if main.clamp_to_street(me - way * 1.5).distance_to(me - way * 1.5) < 0.8 else Vector3.BACK
	input.move = Vector2(way.x, way.z)
	return input


func _goal(main: Node3D) -> Dictionary:
	var best := {}
	var stump: Variant = _bait(main)
	if stump != null:
		return {pos = stump, part = "bait", reach = 1.0, sword = false}
	if not main.titan.stumps().is_empty():
		return {pos = main.titan.stumps()[0].pos, part = "stump", reach = 5.0, sword = true}
	var worth := {"grip": 9, "plug": 5, "left fist": 3, "right fist": 3, "left foot": 1, "right foot": 1, "body": 0, "blade": 2, "left hand": 2, "right hand": 2}
	for target in main.titan.targets():
		var low: bool = target.pos.y - target.radius < 2.6
		var fist: bool = target.part.ends_with("fist")
		var value: float = worth.get(target.part, 3) if low or target.part == "grip" else 0
		if fist or target.part in ["left foot", "right foot", "axe", "horns", "head", "hooves", "leg"]:
			value -= Build.flat(target.pos - main.player.position).length() * 0.12
		if fist and not low:
			value = -1
		if best.is_empty() or value > best.value:
			best = {pos = target.pos, part = target.part, value = value, sword = low, reach = target.radius + 4.0 if low else 30.0}
	return best


func _bait(main: Node3D) -> Variant:
	if not "heads" in main.titan or main.titan.stumps().is_empty():
		return null
	var fiery: Array = main.titan.heads.filter(func(h: Node3D) -> bool: return h.deed.is_valid() and h.deed.get_method() == "_breath")
	if fiery.is_empty():
		return null
	var from: Vector3 = fiery[0].pos
	var stump: Vector3 = main.titan.stumps()[0].pos
	if main.hazards.count("breath") > 0 or main.hazards.count("stray") > 0:
		return main.player.position
	return main.clamp_to_street(stump + Build.flat(stump - from.lerp(main.titan.center(), 0.5)).normalized() * 4.0)


static func near_ray(main: Node3D, me: Vector3) -> float:
	var king: Node3D = main.titan.crown()
	return Build.flat(me - Geometry3D.get_closest_point_to_segment(me, Build.flat(main.titan._muzzle(king)), Build.flat(main.titan._reach(king)))).length()


func _escape(main: Node3D, me: Vector3, input: Dictionary) -> Vector3:
	if main.stage.title == "Medusa":
		var sensed := Gorgon.escape(main, me, input, rng.randf() < skill)
		if sensed != Vector3.ZERO:
			return sensed
	for item: Dictionary in main.hazards._items:
		if item.node.has_meta("swathe") or item.node.has_meta("half") and not item.node.get_meta("lane") and item.node.get_meta("half").x > VAST:
			continue
		var gap: Vector3 = Build.flat(me - item.node.position)
		if item.kind == "ring" and item.node.visible:
			var radius: float = item.node.get_meta("radius")
			if absf(gap.length() - radius) < 1.6 and gap.length() > radius - 0.4:
				input.roll = rng.randf() < skill
				return -gap.normalized()
		elif item.kind == "pool":
			var state: Dictionary = item.node.get_meta("state")
			if (state.kind in ["acid", "gas"] or state.live > 0) and gap.length() < state.wide + 0.6 and rng.randf() < skill:
				return gap.normalized() if gap.length() > 0.1 else Vector3.BACK
		elif item.kind == "tide" and absf(main.hazards.tide_gap(item.node, me) - 1.5) < 2.0:
			input.roll = rng.randf() < skill
			return -main.hazards.Coast.out(me)
		elif item.kind == "sweep" and near_ray(main, me) < 3.0:
			input.roll = rng.randf() < skill
			return Vector3.LEFT if main.titan.crown().look.x > 0.0 else Vector3.RIGHT
		elif item.kind == "trench" and gap.length() < 2.8:
			return gap.normalized() if gap.length() > 0.1 else Vector3.BACK
		elif item.node.has_meta("rake"):
			var along: Vector3 = item.node.get_meta("rake")
			var off := gap - along * gap.dot(along)
			if off.length() < maxf(2.9, item.node.get_meta("half").y + 0.8) and rng.randf() < skill:
				return off.normalized() if off.length() > 0.1 else along.cross(Vector3.UP)
		elif item.kind in ["warning", "step", "rock", "blast", "topple", "stray", "splat", "fire"]:
			if rng.randf() > skill:
				continue
			var half: Vector2 = item.node.get_meta("half")
			if item.node.has_meta("bend"):
				var off: float = main.hazards.lane_at(item.node, me).z
				if not item.node.get_meta("outward") and absf(off) < half.y + 0.8:
					input.roll = main.titan.heads.any(func(h: Node3D) -> bool: return h.pos.y < 3.4 and h.pos.distance_to(me) < 5.0)
					return main.hazards.Coast.out(me) * (1.0 if off > 0.0 and main.hazards.Coast.at(me) < 16.0 or main.hazards.Coast.at(me) < 2.0 else -1.0)
			elif item.node.get_meta("lane"):
				if absf(gap.z) < half.y + 0.8:
					input.roll = main.titan.get("hands" if "hands" in main.titan else "heads").any(func(h) -> bool: return h.pos.y < 3.4 and h.pos.distance_to(me) < 5.0)
					return Vector3(0, 0, 1.0 if gap.z > 0.0 and me.z < 12.0 or me.z < -20.0 else -1.0)
			elif gap.length() < half.x + 0.9:
				input.roll = gap.length() < half.x - (2.5 if item.node.get_meta("paint").get_shader_parameter("fill") < 0.55 else 0.0)
				return gap.normalized() if gap.length() > 0.1 else Vector3.BACK
	return Vector3.ZERO
