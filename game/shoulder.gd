extends RefCounted

const AHEAD := Vector3(0.355, -0.203, 0.912)
const ELBOW_OUT := 0.25
const ELBOW_ASIDE := Vector3(0, -2.4, -0.4)
const OUT := 1.75
const IN := 1.2
const UP := 1.95
const DOWN := 2.05
const NEAREST := 7.6
const STRAIGHT := 13.0
const CLEAR := 1.9
const CLEAR_STEPS := 4
const ASIDE := 0.4

static var _frame := Basis.looking_at(AHEAD, Vector3.UP, true)


static func coords(at: Vector3) -> Vector3:
	var own := _frame.inverse() * at.normalized()
	var swing := Vector2(own.x, own.y).normalized() * acos(clampf(own.z, -1.0, 1.0))
	return Vector3(swing.x, swing.y, at.length())


static func point(pose: Vector3) -> Vector3:
	var swing := Vector2(pose.x, pose.y)
	var side := swing.normalized() * sin(swing.length())
	return _frame * Vector3(side.x, side.y, cos(swing.length())) * pose.z


static func between(from: Vector3, to: Vector3, part: float) -> Vector3:
	return point(coords(from).lerp(coords(to), part))


static func elbow(at: Vector3) -> Vector3:
	var dir := at.normalized()
	var way := Vector3(ELBOW_OUT, -dir.z, dir.y) + ELBOW_ASIDE * pow(maxf(dir.x, 0.0), 2.0)
	return way.slide(dir).normalized()


static func inside(at: Vector3, reach: float) -> Vector3:
	var pose := coords(at)
	var over := maxf(Vector2(pose.x / (OUT if pose.x > 0.0 else IN), pose.y / (UP if pose.y > 0.0 else DOWN)).length(), 1.0)
	var least := lerpf(NEAREST, STRAIGHT, smoothstep(1.25, 1.9, -pose.y))
	return point(Vector3(pose.x / over, pose.y / over, clampf(pose.z, least, reach)))


static func clear(at: Vector3, arm: RefCounted, parts: Array) -> Vector3:
	for i in CLEAR_STEPS:
		var joint: Vector3 = arm.joint(Vector3.ZERO, at, elbow(at))
		var deep := 0.0
		var way := Vector3.ZERO
		for part: Array in parts:
			var near := Geometry3D.get_closest_points_between_segments(joint, at, part[0], part[1])
			var gap := near[0] - near[1]
			if part[2] + CLEAR - gap.length() > deep:
				deep = part[2] + CLEAR - gap.length()
				way = (gap.normalized() + Vector3.RIGHT * ASIDE).normalized()
		at += way * deep
	return at
