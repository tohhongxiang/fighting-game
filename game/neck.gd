extends RefCounted

const LINK := 2.0
const COUNT := 20
const STEPS := 24
const EASE := 14
const SLIM := 0.6
const THICK := 1.2
const TAPER := 9.0

var joints := PackedVector3Array()
var backs := PackedVector3Array()
var short := 0.0


func girth(i: int, size: float) -> float:
	return size * lerpf(SLIM, THICK, smoothstep(0.0, TAPER, i))


func turn(i: int) -> Basis:
	var y := (joints[i] - joints[i + 1]).normalized()
	return Basis(y.cross(backs[i]), y, backs[i]).orthonormalized()


func lay(root: Vector3, rise: Vector3, nape: Vector3, way: Vector3, up: Vector3, bow: Vector3, flat: float) -> void:
	var far := root.distance_to(nape)
	var from := root + rise * lerpf(clampf(far * 0.55, 6.0, 13.0), far * 0.33, flat) + bow
	var to := nape - way * lerpf(clampf(far * 0.45, 5.0, 11.0), far * 0.33, flat) - bow
	var curve := PackedVector3Array()
	for i in STEPS + 1:
		curve.append(nape.bezier_interpolate(to, from, root, float(i) / STEPS))
	for pass_ in EASE:
		var rough := curve.duplicate()
		for i in range(1, STEPS):
			curve[i] = (rough[i - 1] + rough[i] * 2.0 + rough[i + 1]) * 0.25
	follow(curve, up, way)
	short = joints[-1].distance_to(root) if _length(curve) > COUNT * LINK else 0.0


func follow(path: PackedVector3Array, up: Vector3, way: Vector3) -> void:
	var curve := path.duplicate()
	var down := (path[-1] - path[-2]).normalized()
	for i in COUNT:
		down = (down + Vector3.DOWN).normalized()
		curve.append(curve[-1] + down * LINK)
	joints = PackedVector3Array([curve[0]])
	var last := curve[0]
	var left := LINK
	for i in range(1, curve.size()):
		var next := curve[i]
		var gap := last.distance_to(next)
		while gap >= left and joints.size() <= COUNT:
			last = last.move_toward(next, left)
			joints.append(last)
			gap = last.distance_to(next)
			left = LINK
		left -= gap
		last = next
	backs = PackedVector3Array()
	var back := up
	var before := way
	for i in COUNT:
		var y := (joints[i] - joints[i + 1]).normalized()
		back = (Quaternion(before, y) * back).slide(y).normalized()
		before = y
		backs.append(back)
	backs.append(back)


func _length(curve: PackedVector3Array) -> float:
	var far := 0.0
	for i in range(1, curve.size()):
		far += curve[i].distance_to(curve[i - 1])
	return far
