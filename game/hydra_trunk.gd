extends Node3D

const Hide = preload("res://hide.gd")
const Neck = preload("res://neck.gd")
const Spine = preload("res://spine.gd")
const STRIDE := 1.7
const STEP_FRAMES := 22
const PAW := Vector3(10.7, 0.4, 8.5)
const TAIL_SIZE := 1.5
const TAIL_POINTS := 41

class Arm:
	var node: Node3D
	var side := 1.0
	var x := 0.0
	var from := 0.0
	var to := 0.0
	var step := STEP_FRAMES

var main: Node3D
var body: Node3D

var _hide := Hide.new("trunk")
var _arms: Array[Arm] = []
var _tail: Spine
var _tail_line := Neck.new()


func build(parts: Dictionary) -> void:
	body = parts.Body
	add_child(body)
	_hide.wear(body)
	for side: float in [-1.0, 1.0]:
		var arm := Arm.new()
		arm.side = side
		arm.node = parts.Arm.duplicate()
		add_child(arm.node)
		_hide.wear(arm.node)
		_arms.append(arm)
	_tail = _hide.string(self, parts.Tail, TAIL_SIZE)


func pose(at: Vector3, sunk: float, clock: int, life: float, looks: Dictionary) -> void:
	for title: String in looks:
		_hide.tell(title, looks[title])
	body.position = at + Vector3(0, 0.55 * life * sin(clock * 0.03) - sunk, 0)
	_pose_tail(at, sunk, clock, life)
	for arm in _arms:
		_pose_arm(arm, at, sunk, life)


func _pose_tail(at: Vector3, sunk: float, clock: int, life: float) -> void:
	var side := 1.0 if at.x < 0.0 else -1.0
	var line := PackedVector3Array()
	for i in TAIL_POINTS:
		var u := i / (TAIL_POINTS - 1.0)
		var wave := sin(u * 9.0 - clock * 0.035) * life
		line.append(at + Vector3(side * (15.5 - 12.0 * u + 1.5 * wave * (1.0 - u)), 5.2 * absf(sin(u * 6.6 + 0.9)) * (1.15 - 0.35 * u) - 1.4 + 0.5 * wave - sunk, -5.0 - 8.0 * sin(u * PI) - 1.2 * wave))
	_tail_line.follow(line, Vector3.UP, (line[0] - line[1]).normalized())
	_tail.bend(_tail_line)


func _pose_arm(arm: Arm, at: Vector3, sunk: float, life: float) -> void:
	if arm.step >= STEP_FRAMES and absf(at.x - arm.x) > STRIDE and sunk < 1.0 and life == 1.0:
		arm.step = 0
		arm.from = arm.x
		arm.to = at.x + signf(at.x - arm.x) * STRIDE * 0.7
	if sunk > 2.0:
		arm.x = at.x
		arm.step = STEP_FRAMES
	if arm.step < STEP_FRAMES:
		arm.step += 1
		arm.x = lerpf(arm.from, arm.to, smoothstep(0.0, 1.0, arm.step / float(STEP_FRAMES)))
		if arm.step == STEP_FRAMES:
			main.jolt(0.12)
			main.hazards.spray("step_dust", Vector3(arm.x + PAW.x * arm.side, PAW.y, at.z + PAW.z), 2.0)
	var lift := sin(PI * arm.step / float(STEP_FRAMES))
	arm.node.transform = Transform3D(Basis(Vector3.RIGHT, -0.16 * lift) * Basis.from_scale(Vector3(arm.side, 1, 1)), Vector3(arm.x, 0.9 * lift - sunk, at.z))
