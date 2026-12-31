extends "res://rig.gd"

const Hide = preload("res://hide.gd")
const Neck = preload("res://neck.gd")
const Paw = preload("res://hydra_paw.gd")
const Spine = preload("res://spine.gd")
const WAIST := Vector3(0, 1.6, -4.4)
const RIBS := Vector3(0, 3.4, -2.2)
const HIPS := Vector3(0, 0.6, -9.5)
const TAIL_SIZE := 1.5
const TAIL_POINTS := 41
const SWING := Vector2(26.0, 9.0)

var paws: Array[Paw] = [Paw.new(-1.0), Paw.new(1.0)]
var chest := Transform3D.IDENTITY

var _hide := Hide.new("trunk")
var _tail: Spine
var _tail_line := Neck.new()
var _swing := Vector3.ZERO
var _swung := Vector3.ZERO


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for paw in paws:
		paw.free_limb()


func build(parts: Dictionary) -> void:
	_load("res://assets/hydra/body.glb")
	_hide.wear(_rig)
	_hide.crack(_rig, {chest = 6.0, upper_l = 4.0, upper_r = 4.0})
	for paw in paws:
		add_child(paw.lamp)
	_tail = _hide.string(self, parts.Tail, TAIL_SIZE)


func hold(at: Vector3, sunk: float, lean: Vector3, breath: float, turn: float) -> void:
	var half := Basis.from_euler(lean * 0.5)
	var body := Transform3D(Basis(Vector3.UP, turn + lean.y * 0.3), at + Vector3.DOWN * sunk)
	var spine := body * about(WAIST, half)
	chest = spine * about(RIBS, half.scaled_local(Vector3.ONE * (1.0 + breath)))
	_begin_pose()
	_move("hips", body)
	_move("spine", spine)
	_move("chest", chest)


func collar(title: String, at: Vector3, way: Vector3, out: Vector3) -> void:
	_move(title, about(chest * at, Basis(Quaternion((chest.basis * way).normalized(), out.normalized()))) * chest)


func pose(at: Vector3, sunk: float, clock: int, life: float, looks: Dictionary, lean := Vector3.ZERO, turn := 0.0) -> void:
	for title: String in looks:
		_hide.tell(title, looks[title])
	for paw in paws:
		var bones := paw.bones(chest)
		paw.lamp.position = paw.pos + Vector3.UP * 0.5 + paw.ahead() * 3.0
		paw.lamp.light_energy = 7.0 * paw.heat
		paw.lamp.visible = paw.heat > 0.0
		for title: String in bones:
			_move(title + ("_l" if paw.side < 0.0 else "_r"), bones[title])
	_hide.wound(_rig, {hand_l = 1.0 - paws[0].health / Paw.HEALTH, hand_r = 1.0 - paws[1].health / Paw.HEALTH})
	_end_pose()
	_swung += (Vector3(lean.y * -SWING.x, lean.x * SWING.y, 0) * life - _swing) * 0.02 - _swung * 0.15
	_swing += _swung
	_pose_tail(at, sunk, clock, life, turn)


func _pose_tail(at: Vector3, sunk: float, clock: int, life: float, turn: float) -> void:
	var side := lerpf(-1.0, 1.0, smoothstep(0.35, -0.35, turn))
	var facing := Basis(Vector3.UP, turn)
	var line := PackedVector3Array()
	for i in TAIL_POINTS:
		var u := i / (TAIL_POINTS - 1.0)
		var wave := sin(u * 9.0 - clock * 0.035) * life
		var loop := Vector3(side * (15.5 - 12.0 * u + 1.5 * wave * (1.0 - u)), 5.2 * absf(sin(u * 6.6 + 0.9)) * (1.15 - 0.35 * u) - 1.4 + 0.5 * wave, -5.0 - 8.0 * sin(u * PI) - 1.2 * wave)
		loop += _swing * pow(1.0 - u, 1.5)
		line.append(at + facing * loop.lerp(HIPS, smoothstep(0.72, 1.0, u)) + Vector3.DOWN * sunk)
	_tail_line.follow(line, Vector3.UP, (line[0] - line[1]).normalized())
	_tail.bend(_tail_line)
	if clock % (12 if _swung.length() > 0.12 else 45) == 0 and life > 0.0 and sunk < 1.0:
		for i in range(1, _tail_line.joints.size()):
			if _tail_line.joints[i].y * _tail_line.joints[i - 1].y < 0.0:
				get_parent().main.street.ripple(_tail_line.joints[i], 0.14 + 0.5 * _swung.length())
				return
