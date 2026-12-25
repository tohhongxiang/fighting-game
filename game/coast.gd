extends RefCounted

const HUB := Vector3(0, 0, -21.0)
const RADIUS := 22.0
const WATER := -0.4


static func at(spot: Vector3) -> float:
	return Vector2(spot.x, maxf(spot.z - HUB.z, 0.0)).length() - RADIUS


static func out(spot: Vector3) -> Vector3:
	return Vector3(spot.x, 0, maxf(spot.z - HUB.z, 0.0)).normalized()


static func point(angle: float, away: float) -> Vector3:
	return HUB + Vector3(sin(angle), 0, cos(angle)) * (RADIUS + away)


static func angle(spot: Vector3) -> float:
	return atan2(spot.x, spot.z - HUB.z)


static func cross(from: Vector3, to: Vector3) -> Vector3:
	var part := Geometry2D.segment_intersects_circle(Vector2(from.x, from.z), Vector2(to.x, to.z), Vector2(HUB.x, HUB.z), RADIUS)
	return from.lerp(to, maxf(part, 0.0)) if at(from) < 0.0 else from
