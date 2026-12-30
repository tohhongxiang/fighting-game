extends RefCounted

const STEP := 0.05

var chains: Array = []
var hinge := Vector3.RIGHT
var wide: Array = []
var shut: Array = []
var turns: Array = []

var _held: Array = []


func _init(fingers: Array, axis: Vector3, open: Array, fist := [0.0, 0.0, 0.0]) -> void:
	chains = fingers
	hinge = axis
	wide = open
	shut = fist
	for chain: Array in chains:
		turns.append(fist.duplicate())
		_held.append(open.duplicate())


func wrap(center: Vector3, radius: float) -> void:
	for f in chains.size():
		var turn: Array = wide.duplicate()
		for i in 3:
			while turn[i] > 0.0 and _gap(chains[f], turn, i, center) > radius:
				turn[i] -= STEP
		_held[f] = turn


func close(open: float, held: float, gain: float) -> void:
	for f in chains.size():
		for i in 3:
			turns[f][i] = lerpf(turns[f][i], lerpf(lerpf(shut[i], wide[i], open), _held[f][i], held), gain)


func bone(f: int, i: int) -> Transform3D:
	return _bend(chains[f], turns[f], i)


func _bend(chain: Array, turn: Array, last: int) -> Transform3D:
	var at := Transform3D.IDENTITY
	for i in last + 1:
		at = at * Transform3D(Basis(hinge, -turn[i]), chain[i]) * Transform3D(Basis.IDENTITY, -(chain[i] as Vector3))
	return at


func _gap(chain: Array, turn: Array, i: int, center: Vector3) -> float:
	var at := _bend(chain, turn, i)
	return Geometry3D.get_closest_point_to_segment(center, at * (chain[i] as Vector3), at * (chain[i + 1] as Vector3)).distance_to(center)


static func aim(chain: Array, goals: Array) -> Array:
	var first := _swing(chain[0], chain[1], goals[0])
	var joint: Vector3 = first * (chain[1] as Vector3)
	var tip: Vector3 = first * (chain[2] as Vector3)
	return [first, _swing(joint, tip, goals[1]) * first]


static func _swing(root: Vector3, end: Vector3, goal: Vector3) -> Transform3D:
	return Transform3D(Basis(Quaternion((end - root).normalized(), (goal - root).normalized())), root) * Transform3D(Basis.IDENTITY, -root)
