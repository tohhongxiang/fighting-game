extends Node3D

const Hide = preload("res://hide.gd")
const Neck = preload("res://neck.gd")
const Paw = preload("res://hydra_paw.gd")
const Spine = preload("res://spine.gd")
const WAIST := Vector3(0, 1.6, -4.4)
const RIBS := Vector3(0, 3.4, -2.2)
const HIPS := Vector3(0, 0.6, -9.5)
const TAIL_SIZE := 1.5
const TAIL_POINTS := 41

var paws: Array[Paw] = [Paw.new(-1.0), Paw.new(1.0)]
var chest := Transform3D.IDENTITY

var _hide := Hide.new("trunk")
var _tail: Spine
var _tail_line := Neck.new()
var _rig: Skeleton3D
var _rest: Array[Transform3D] = []
var _was: Array[Transform3D] = []
var _now: Array[Transform3D] = []
var _bent := 0


func _exit_tree() -> void:
	for paw in paws:
		paw.free_limb()


func build(parts: Dictionary) -> void:
	var body: Node3D = load("res://assets/hydra/body.glb").instantiate()
	add_child(body)
	_rig = body.find_children("*", "Skeleton3D", true, false)[0]
	_hide.wear(_rig)
	for mesh: MeshInstance3D in _rig.find_children("*", "MeshInstance3D", false, false):
		mesh.custom_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 80, 120))
	for i in _rig.get_bone_count():
		_rest.append(_rig.get_bone_global_rest(i))
	for paw in paws:
		add_child(paw.lamp)
	_tail = _hide.string(self, parts.Tail, TAIL_SIZE)


func hold(at: Vector3, sunk: float, lean: Vector3, breath: float) -> void:
	var half := Basis.from_euler(lean * 0.5)
	var body := Transform3D(Basis(Vector3.UP, lean.y * 0.3), at + Vector3.DOWN * sunk)
	var spine := body * _about(WAIST, half)
	chest = spine * _about(RIBS, half.scaled_local(Vector3.ONE * (1.0 + breath)))
	_was = _now
	_now = _now.duplicate()
	_now.resize(_rest.size())
	_move("hips", body)
	_move("spine", spine)
	_move("chest", chest)


func collar(title: String, at: Vector3, way: Vector3, out: Vector3) -> void:
	_move(title, _about(chest * at, Basis(Quaternion((chest.basis * way).normalized(), out.normalized()))) * chest)


func pose(at: Vector3, sunk: float, clock: int, life: float, looks: Dictionary) -> void:
	for title: String in looks:
		_hide.tell(title, looks[title])
	for paw in paws:
		var bones := paw.bones(chest)
		paw.lamp.position = paw.pos + Vector3(0, 0.5, 3.0)
		paw.lamp.light_energy = 7.0 * paw.heat
		for title: String in bones:
			_move(title + ("_l" if paw.side < 0.0 else "_r"), bones[title])
	if _was.is_empty():
		_was = _now
	_bent = Engine.get_physics_frames()
	_pose_tail(at, sunk, clock, life)


func _move(title: String, move: Transform3D) -> void:
	var i := _rig.find_bone(title)
	_now[i] = move * _rest[i]


func _process(_delta: float) -> void:
	if _now.is_empty():
		return
	var part := Engine.get_physics_interpolation_fraction() if is_physics_interpolated_and_enabled() and Engine.get_physics_frames() == _bent else 1.0
	for i in _now.size():
		_rig.set_bone_global_pose(i, _was[i].interpolate_with(_now[i], part))


static func _about(at: Vector3, turn: Basis) -> Transform3D:
	return Transform3D(turn, at) * Transform3D(Basis.IDENTITY, -at)


func _pose_tail(at: Vector3, sunk: float, clock: int, life: float) -> void:
	var side := 1.0 if at.x < 0.0 else -1.0
	var line := PackedVector3Array()
	for i in TAIL_POINTS:
		var u := i / (TAIL_POINTS - 1.0)
		var wave := sin(u * 9.0 - clock * 0.035) * life
		var loop := Vector3(side * (15.5 - 12.0 * u + 1.5 * wave * (1.0 - u)), 5.2 * absf(sin(u * 6.6 + 0.9)) * (1.15 - 0.35 * u) - 1.4 + 0.5 * wave, -5.0 - 8.0 * sin(u * PI) - 1.2 * wave)
		line.append(at + loop.lerp(HIPS, smoothstep(0.72, 1.0, u)) + Vector3.DOWN * sunk)
	_tail_line.follow(line, Vector3.UP, (line[0] - line[1]).normalized())
	_tail.bend(_tail_line)
	if clock % 45 == 0 and life > 0.0 and sunk < 1.0:
		for i in range(1, _tail_line.joints.size()):
			if _tail_line.joints[i].y * _tail_line.joints[i - 1].y < 0.0:
				get_parent().main.street.ripple(_tail_line.joints[i], 0.14)
				return
