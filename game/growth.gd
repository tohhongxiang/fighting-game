extends RefCounted

var rng: RandomNumberGenerator
var plan: Dictionary
var points := PackedVector3Array()
var normals := PackedVector3Array()
var uvs := PackedVector2Array()
var girths := PackedVector2Array()
var shades := PackedColorArray()
var order := PackedInt32Array()
var twigs: Array[Vector3] = []
var ways: Array[Vector3] = []
var knees: Array[Vector3] = []


func _init(plan_: Dictionary, rng_: RandomNumberGenerator) -> void:
	plan = plan_
	rng = rng_
	var foot := Vector3.UP * (1.6 if plan.has("stilts") else 0.0)
	_limb(foot, Vector3(rng.randfn(0.0, 0.06), 1, rng.randfn(0.0, 0.06)).normalized(), plan.trunk, plan.wide, 0)
	for i: int in plan.get("roots", 0):
		var out := _around(i, plan.roots)
		var far: float = plan.reach * rng.randf_range(0.75, 1.1)
		var low: float = -plan.deep
		_tube([out * plan.wide * 0.3 + Vector3.UP * (1.1 + plan.wide), out * (plan.wide * 0.9) + Vector3.UP * 0.55, out * far * 0.75 + Vector3.UP * 0.12, out * far + Vector3.UP * minf(-0.3, low * 0.4), out * far * 1.08 + Vector3.UP * low], plan.wide * 0.5, plan.wide * 0.16, 6)
	if not plan.has("roots") or plan.roots == 0 or plan.deep > 1.0:
		_tube([Vector3.UP * (foot.y + 0.2), Vector3.UP * -plan.deep], plan.wide * (0.6 if plan.has("stilts") else 0.98), plan.wide * (0.3 if plan.has("stilts") else 1.1), 9)
	for i: int in plan.get("stilts", 0):
		var out := _around(i, plan.stilts)
		var far: float = plan.reach * rng.randf_range(0.6, 1.15)
		var top := rng.randf_range(1.5, 3.4)
		_tube([Vector3.UP * top, out * far * 0.35 + Vector3.UP * (top + 0.05), out * far * 0.75 + Vector3.UP * top * 0.55, out * far + Vector3.UP * -0.4, out * far * 1.1 + Vector3.UP * -plan.deep], plan.wide * 0.4, plan.wide * 0.22, 6)
	for i in mini(plan.get("props", 0), knees.size()):
		var from: Vector3 = knees[(i * 5) % knees.size()]
		var drift := Vector3(rng.randfn(0.0, 0.25), 0, rng.randfn(0.0, 0.25))
		_tube([from, from * Vector3(1, 0.6, 1) + drift, from * Vector3(1, 0.2, 1) + drift * 0.5, from * Vector3(1, 0, 1) + Vector3.DOWN * plan.deep], 0.07, 0.13, 5)
	for i: int in plan.get("spire", 0):
		var high := rng.randf_range(0.05, 1.0)
		var out := _around(i, 7)
		twigs.append(out * (0.95 * pow(1.0 - high, 0.62) * minf(1.0, 0.35 + high * 5.0)) + Vector3.UP * (0.5 + high * (plan.trunk + 0.2)))
		ways.append((out * 0.55 + Vector3.UP).normalized())


func _around(i: int, count: int) -> Vector3:
	return Vector3.BACK.rotated(Vector3.UP, TAU * (i + rng.randf_range(-0.3, 0.3)) / count)


func _limb(from: Vector3, way: Vector3, long: float, wide: float, level: int) -> void:
	var steps := clampi(int(long / 0.45), 3, 12)
	var path: Array[Vector3] = [from]
	var bends: Array[Vector3] = [way]
	for i in steps:
		way = (way + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * plan.knot * (0.35 if level == 0 else 1.0) + Vector3.UP * plan.get("lift", 0.0) * minf(level, 1)).normalized()
		path.append(path[-1] + way * long / steps)
		bends.append(way)
	var last: bool = level == plan.levels
	var thin := 0.12 if plan.has("whorls") or plan.has("spire") else 0.25 if last else 0.62
	_tube(path, wide, wide * thin, [11, 8, 6, 4, 3][mini(level, 4)], level == 0)
	if level > 0 and level < 3:
		knees.append(path[steps - 1])
	if last:
		for i: int in plan.cards:
			var k := int(lerpf(steps * 0.25, steps, (i + 1.0) / plan.cards))
			twigs.append(path[k] + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.22)
			ways.append((bends[k] + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.55).normalized())
		return
	if plan.has("whorls"):
		for i: int in plan.whorls * 5:
			var up: float = 0.32 + 0.68 * float(i) / (plan.whorls * 5)
			var out: Vector3 = (_around(i % 5, 5).rotated(Vector3.UP, i * 0.37) + Vector3.UP * (0.12 + 0.5 * up * up)).normalized()
			_limb(path[int(up * steps)].lerp(path[mini(int(up * steps) + 1, steps)], fmod(up * steps, 1.0)), out, 3.3 * pow(1.08 - up, 0.75) * rng.randf_range(0.75, 1.1), wide * 0.24, level + 1)
		return
	var forks: int = plan.forks[level]
	var side := way.cross(Vector3.RIGHT if absf(way.x) < 0.8 else Vector3.BACK).normalized()
	var spin := rng.randf() * TAU
	for i in forks:
		var about := side.rotated(way, spin + TAU * i / forks + rng.randf_range(-0.35, 0.35))
		var open: float = plan.spread * rng.randf_range(0.6, 1.25) * (0.35 if i == 0 and level > 0 else 1.0)
		_limb(path[-1] if i > 0 or level > 0 else path[steps - 1], way.rotated(about, open), (plan.trunk if level == 0 else long) * plan.shrink * rng.randf_range(0.8, 1.15), wide * thin * (0.95 if i == 0 else 0.75), level + 1)


func _tube(path: Array, wide: float, thin: float, sides: int, flared := false) -> void:
	var first := points.size()
	var ran := 0.0
	var side := Vector3.RIGHT
	for i in path.size():
		var way: Vector3 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		side = (side - way * side.dot(way)).normalized() if absf(side.dot(way)) < 0.98 else way.cross(Vector3.BACK).normalized()
		var other := way.cross(side)
		if i > 0:
			ran += path[i].distance_to(path[i - 1])
		var u := i / (path.size() - 1.0)
		for k in sides + 1:
			var a := TAU * k / sides
			var out := side * cos(a) + other * sin(a)
			var r := lerpf(wide, thin, u) * (1.0 + 0.07 * sin(a * 3.0 + ran * 1.4))
			if flared:
				r *= 1.0 + exp(-ran * 1.7) * (0.35 + 0.3 * cos(a * 5.0))
			points.append(path[i] + out * r)
			normals.append(out)
			uvs.append(Vector2(float(k) / sides, ran))
			girths.append(Vector2(lerpf(wide, thin, u), 0))
			shades.append(Color(lerpf(0.55, 1.0, clampf(path[i].y * 0.6, 0.0, 1.0)), u, 0))
	for i in path.size() - 1:
		for k in sides:
			var a := first + i * (sides + 1) + k
			var b := a + sides + 1
			order.append_array([a, b, a + 1, a + 1, b, b + 1])


func done(tall: float) -> Dictionary:
	var top := 0.0
	var heart := Vector3.ZERO
	for at in twigs:
		top = maxf(top, at.y + 0.5)
		heart += at / twigs.size()
	var size := tall / top
	for i in points.size():
		points[i].y *= size if points[i].y > 0.0 else 1.0
	var far := 0.1
	heart.y *= size
	for at: Array[Vector3] in [twigs, knees]:
		for i in at.size():
			at[i].y *= size
	for at in twigs:
		far = maxf(far, at.distance_to(heart))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = girths
	arrays[Mesh.ARRAY_COLOR] = shades
	arrays[Mesh.ARRAY_INDEX] = order
	var wood := ArrayMesh.new()
	wood.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return {wood = wood, heart = heart + Vector3.DOWN * far * 0.35, far = far}
