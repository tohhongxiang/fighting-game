extends Node3D

const FAR := AABB(Vector3(-60, -40, -60), Vector3(120, 80, 120))

var _rig: Skeleton3D
var _rest: Array[Transform3D] = []
var _was: Array[Transform3D] = []
var _now: Array[Transform3D] = []
var _bent := 0


func _load(path: String) -> void:
	var body: Node3D = load(path).instantiate()
	add_child(body)
	_rig = body.find_children("*", "Skeleton3D", true, false)[0]
	for mesh: MeshInstance3D in _rig.find_children("*", "MeshInstance3D", false, false):
		mesh.custom_aabb = FAR
	for i in _rig.get_bone_count():
		_rest.append(_rig.get_bone_global_rest(i))


func _begin_pose() -> void:
	_was = _now
	_now = _now.duplicate()
	_now.resize(_rest.size())


func _end_pose() -> void:
	if _was.is_empty():
		_was = _now
	_bent = Engine.get_physics_frames()


func _move(title: String, move: Transform3D) -> void:
	var i := _rig.find_bone(title)
	_now[i] = move * _rest[i]


func _process(_delta: float) -> void:
	if _now.is_empty():
		return
	var part := _share()
	for i in _now.size():
		_rig.set_bone_global_pose(i, _was[i].interpolate_with(_now[i], part))


func _share() -> float:
	return Engine.get_physics_interpolation_fraction() if is_physics_interpolated_and_enabled() and Engine.get_physics_frames() == _bent else 1.0


static func about(at: Vector3, turn: Basis) -> Transform3D:
	return Transform3D(turn, at) * Transform3D(Basis.IDENTITY, -at)
