extends RefCounted

const LINK := 2.0
const COUNT := 20
const STEPS := 24
const EASE := 14
const SLIM := 0.74
const THICK := 1.2
const TAPER := 9.0

var links: Array[Node3D] = []
var joints: Array[Vector3] = []
var short := 0.0


func _init(owner: Node3D, kinds: Array[Node3D]) -> void:
	for i in COUNT:
		var node: Node3D = kinds[i % 2].duplicate()
		owner.add_child(node)
		links.append(node)


func free_links() -> void:
	for node in links:
		node.queue_free()


func girth(i: int, size: float) -> float:
	return size * lerpf(SLIM, THICK, smoothstep(0.0, TAPER, i))


func lay(root: Vector3, rise: Vector3, nape: Vector3, way: Vector3, up: Vector3, size: float, flat: float) -> void:
	var far := root.distance_to(nape)
	var from := root + rise * lerpf(clampf(far * 0.55, 6.0, 13.0), far * 0.33, flat)
	var to := nape - way * lerpf(clampf(far * 0.45, 5.0, 11.0), far * 0.33, flat)
	var curve := PackedVector3Array()
	for i in STEPS + 1:
		curve.append(nape.bezier_interpolate(to, from, root, float(i) / STEPS))
	for pass_ in EASE:
		var rough := curve.duplicate()
		for i in range(1, STEPS):
			curve[i] = (rough[i - 1] + rough[i] * 2.0 + rough[i + 1]) * 0.25
	var down := -rise
	for i in COUNT:
		down = (down + Vector3.DOWN).normalized()
		curve.append(curve[-1] + down * LINK)
	joints = [nape]
	var last := nape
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
		if i == STEPS:
			short = joints[-1].distance_to(root) if joints.size() > COUNT else 0.0
	var back := up
	var before := way
	for i in COUNT:
		var y := (joints[i] - joints[i + 1]).normalized()
		back = (Quaternion(before, y) * back).slide(y).normalized()
		before = y
		var wide := girth(i, size)
		links[i].transform = Transform3D(Basis(y.cross(back) * wide, y, back * wide), joints[i + 1])
