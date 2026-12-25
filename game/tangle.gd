extends RefCounted

const Head = preload("res://hydra_head.gd")
const Neck = preload("res://neck.gd")
const TURNS := 3
const MOST := 5.0
const BOW := 0.2
const SKULL_THICK := 0.95
const SIDE := 0.35


static func part(heads: Array[Head], blocks: Array, side_of: Callable, across: Vector3) -> void:
	var skulls := {}
	for head in heads:
		if head.has_skull():
			skulls[head] = [head.pos + head.look * 1.2 * head.size, head.nape(), SKULL_THICK * head.size]
	var knots: Array[PackedVector3Array] = []
	var moved: Array[PackedVector3Array] = []
	for head in heads:
		var line := PackedVector3Array()
		for i: int in Neck.KNOTS:
			line.append(head.neck.curve[i])
		knots.append(line)
		moved.append(line.duplicate())
	for turn in TURNS:
		for i in heads.size():
			for k in range(i + 1, heads.size()):
				_part_two(heads[i], heads[k], moved[i], moved[k], across * SIDE * side_of.call(heads[i], heads[k]))
			for block: Array in blocks:
				_push_off(heads[i], moved[i], block)
			for other: Head in skulls:
				if other != heads[i]:
					_push_off(heads[i], moved[i], skulls[other])
	for i in heads.size():
		var push := PackedVector3Array()
		for n in Neck.KNOTS.size():
			push.append((moved[i][n] - knots[i][n]).limit_length(minf(MOST, BOW * heads[i].neck.curve[0].distance_to(heads[i].neck.curve[-1]))) * (1.0 - heads[i].flat))
		heads[i].neck.move_aside(push)


static func _part_two(a: Head, b: Head, one: PackedVector3Array, two: PackedVector3Array, aside: Vector3) -> void:
	var a_moves := 1.0 - a.flat
	var b_moves := 1.0 - b.flat
	if a_moves + b_moves < 0.05:
		return
	for i in one.size() - 1:
		for k in two.size() - 1:
			var room := a.girth(i) + b.girth(k)
			var reach := room + 0.5 * (one[i].distance_to(one[i + 1]) + two[k].distance_to(two[k + 1]))
			if (one[i] + one[i + 1] - two[k] - two[k + 1]).length_squared() >= 4.0 * reach * reach:
				continue
			var near := Geometry3D.get_closest_points_between_segments(one[i], one[i + 1], two[k], two[k + 1])
			var gap := near[0] - near[1]
			var far := gap.length()
			if far >= room:
				continue
			var push := (gap / maxf(far, 0.01) + aside).normalized() * (room - far) / (a_moves + b_moves)
			for end in 2:
				one[i + end] += push * a_moves * Neck.GIVE[i + end]
				two[k + end] -= push * b_moves * Neck.GIVE[k + end]


static func _push_off(head: Head, line: PackedVector3Array, block: Array) -> void:
	for i in line.size() - 1:
		var near := Geometry3D.get_closest_points_between_segments(line[i], line[i + 1], block[0], block[1])
		var gap := near[0] - near[1]
		var short: float = head.girth(i) + block[2] - gap.length()
		if short > 0.0:
			for end in 2:
				line[i + end] += gap.normalized() * short * Neck.GIVE[i + end]
