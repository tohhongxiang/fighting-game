extends MeshInstance3D

var _now: Array = []
var _was: Array = []
var _bent := 0


func _init(part: Node3D) -> void:
	var source := part.get_child(0) as MeshInstance3D
	mesh = source.mesh
	name = source.name
	custom_aabb = AABB(Vector3(-80, -40, -80), Vector3(160, 100, 160))


func bend(neck: RefCounted) -> void:
	_was = [neck.joints, neck.backs] if _now.is_empty() else _now
	_now = [neck.joints, neck.backs]
	for paint: ShaderMaterial in [material_override, material_override.next_pass]:
		paint.set_shader_parameter("root", neck.length)
	_bent = Engine.get_physics_frames()


func _process(_delta: float) -> void:
	if _now.is_empty():
		return
	var part := Engine.get_physics_interpolation_fraction() if is_physics_interpolated_and_enabled() and Engine.get_physics_frames() == _bent else 1.0
	for i in 2:
		var mixed := PackedVector3Array()
		for k: int in _now[i].size():
			mixed.append(_was[i][k].lerp(_now[i][k], part))
		for paint: ShaderMaterial in [material_override, material_override.next_pass]:
			paint.set_shader_parameter(["spine", "backs"][i], mixed)
