extends RefCounted

const FOLLOW := 0.2

var upper: Node3D
var lower: Node3D
var sizes: Array

var _bend := Vector3.ZERO


func _init(top: Node3D, bottom: Node3D, lengths: Array) -> void:
	upper = top
	lower = bottom
	sizes = lengths


func missing(from: Vector3, to: Vector3) -> Vector3:
	var gap := to - from
	return gap.normalized() * maxf(gap.length() - (sizes[0] + sizes[1]) * 0.985, 0.0)


func pose(from: Vector3, to: Vector3, pole: Vector3, floor_height := -INF) -> void:
	var span := to - from
	var far := maxf(span.length(), 0.5)
	var slack := maxf(1.0, far / (sizes[0] + sizes[1]) * 1.001)
	var a: float = sizes[0] * slack
	var b: float = sizes[1] * slack
	var way := span / far
	var want := (pole - way * pole.dot(way)).normalized()
	var turned := _bend.lerp(want, FOLLOW)
	turned -= way * turned.dot(way)
	_bend = turned.normalized() if _bend != Vector3.ZERO and turned.length() > 0.15 else want
	var along := clampf((a * a + far * far - b * b) / (2.0 * far), -a, a)
	var bulge := sqrt(maxf(a * a - along * along, 0.0))
	var joint := from + way * along + _bend * bulge
	for i in 60:
		if joint.y >= floor_height:
			break
		_bend = (_bend + (Vector3.UP - way * way.y) * 0.04).normalized()
		joint = from + way * along + _bend * bulge
	_lay(upper, from, joint, sizes[0])
	_lay(lower, joint, to, sizes[1])


func _lay(part: Node3D, from: Vector3, to: Vector3, size: float) -> void:
	var up := to - from
	var y := up.normalized()
	var x := y.cross(_bend).normalized()
	part.transform = Transform3D(Basis(x, y * up.length() / size, x.cross(y)), from)
