extends RefCounted

const Build = preload("res://build.gd")


static func escape(main: Node3D, me: Vector3, input: Dictionary, quick: bool) -> Vector3:
	var titan: Node3D = main.titan
	for item: Dictionary in main.hazards._items:
		if item.kind == "venom" and quick:
			var gap: Vector3 = me + Vector3.UP - item.node.position
			if gap.length() < 5.0:
				input.roll = gap.length() < 3.4
				return Build.flat(gap).cross(Vector3.UP).normalized()
		elif item.kind == "gaze" and item.node.has_meta("line"):
			var line: Array = item.node.get_meta("line")
			var along := Build.flat(line[1] - line[0]).normalized()
			var off := Build.flat(me - line[0]).slide(along)
			if off.length() > 7.0 or _hidden(main, line[0], me):
				continue
			var side := along.cross(Vector3.UP) * (1.0 if off.dot(along.cross(Vector3.UP)) > 0.0 else -1.0)
			var next := me + side * 3.0
			if main.clamp_to_street(next).distance_to(next) > 1.0:
				input.roll = quick and off.length() < 3.5
				side = -side
			return side
	var attack: String = titan._attack.get_method() if titan._attack.is_valid() else ""
	if attack in ["_stare", "_fan"] and titan._clock / 600 % 2 == 0:
		for panel: Dictionary in main.arena.panels:
			var spot: Vector3 = panel.pos + Build.flat(panel.pos - titan.eyes()).normalized() * 2.0
			if panel.drop == 0 and spot.distance_to(me) < 13.0:
				return (spot - me).normalized() if spot.distance_to(me) > 0.7 else Vector3(0.01, 0, 0)
	if attack == "_sweep" and quick:
		for i in range(1, 9):
			var a := Build.flat(titan._rig.tail.joints[i])
			var b := Build.flat(titan._rig.tail.joints[i + 1])
			var near := Geometry3D.get_closest_point_to_segment(me, a, b)
			if near.distance_to(me) < 4.2:
				input.roll = near.distance_to(me) < 3.6
				return (near - me).normalized() if near.distance_to(me) > 0.1 else Vector3.LEFT
	return Vector3.ZERO


static func _hidden(main: Node3D, from: Vector3, me: Vector3) -> bool:
	return not main.arena.glass_between(from, me).is_empty()
