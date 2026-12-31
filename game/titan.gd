extends "res://boss.gd"

const Particles = preload("res://particles.gd")
const Keres = preload("res://keres.gd")
const Limb = preload("res://limb.gd")
const Shoulder = preload("res://shoulder.gd")
const Grip = preload("res://grip.gd")
const Plinth = preload("res://plinth.gd")
const Pigeons = preload("res://pigeons.gd")

const MAX_HEALTH := 2800.0
const FIST_HEALTH := 150.0
const MAX_STAGGER := 100.0
const HIP := 11.6
const WALL_GAP := 11.0
const ARM := [6.6, 8.3]
const BULK := 1.05
const ARM_BULK := 1.1
const HAND_BULK := 1.17
const FOOT_BULK := 1.1
const HEART := Vector3(0, -1.5, -0.5)
const LEG := [6.4, 6.6]
const SHOULDER := Vector3(5.9, 6.1, 0.1)
const NECK := Vector3(0, 8.1, 0.8)
const FURNACE := Vector3(0, 3.95, 2.75)
const FINGERS := [[-1.17, 1.0, 0.0], [-0.39, 1.1, 0.14], [0.39, 1.04, 0.08], [1.17, 0.86, -0.1]]
const THUMB := [Vector3(-1.6, -0.2, -0.7), Vector3(-1.4, -0.75, 0.75), Vector3(-0.2, -0.95, 1.4)]
const OPEN := [0.25, 1.35, 1.35]
const STONE := {at = Vector3(0, -1.72, 1.15), wide = 2.1, thumb = [Vector3(-2.05, -1.8, 0.9), Vector3(-0.8, -3.3, 2.3)]}
const WRECK := {at = Vector3(0, -1.5, 1.0), wide = 1.5, thumb = [Vector3(-1.75, -1.6, 0.7), Vector3(-0.6, -2.8, 1.8)]}
const SPREAD_THUMB := [Vector3(-2.6, -0.9, 0.6), Vector3(-2.9, -1.4, 2.2)]
const REAR := 12
const DIG := 20
const RIP := 36
const DIG_RADIUS := 3.2
const PITCH := {flight = 8, arch = 0.4, glint = 20, size = 0.92, full = 1.25, lock = 24, hard = true}
const WHIP := 13
const LOAD := 4
const PITCH_SPEED := 3.4
const HAND_SPEED := 2.75
const ELBOW_TUCK := 1.5
const SLANT := 0.4
const HEAVE_ROOM := 5.0
const SWING_ROOM := 6.0
const THROW_LEAST := 15.0
const THROW_ASIDE := 0.9
const STONE_SIZE := 3.8
const FOLLOW := 22
const SWING := 1.7
const LET_GO := 11.5
const PITCH_REST := 34
const STRIDE := 6.0
const KNEE_LIFT := 5.0
const KNEE_AHEAD := 3.2
const REACH_AHEAD := 15.0
const CROWDED := 3.0
const SIDE_ROOM := 3.5
const SHOULDER_SLIDE := 1.7
const SHOULDER_ROOM := 4.6
const KNEE_ROOM := 4.0
const DOUBLE_NEAR := 10.0
const DOUBLE_TELL := 54
const HIP_JOINT := Vector3(2.2, -0.6, 0)
const RIM := 5.5
const LAND_RIM := 3.5
const SIDE_FAR := 29.0
const SPAN := 13.9
const REAR_ARM := 10.0
const LAND_SPAN := 10.9
const CORNER := Vector2(-9.5, -5.0)
const RING := 19.0
const CHEST_ROOM := 9.5
const FIST_ROOM := 2.0
const FREE_ROOM := 3.2
const FIST_LOW := 2.3
const CAR_REACH := 5.0
const ELBOW_LOW := 2.6
const BOW_TURN := 0.4
const SWUNG := 0.7
const CARRY := 0.7
const COLUMN_NEAR := 26.0
const HAND_START := 0.8
const TURN_BACK := 0.2
const LIMP_START := 0.25
const ARM_THICK := 2.0
const LEG_THICK := 2.1
const CHEST_THICK := 4.1
const CHEST := [[Vector3(-5.9, -5.0, -0.1), Vector3(-5.9, 0.2, -0.1), 4.3], [Vector3(-5.9, 2.0, 0.7), Vector3(-5.9, 6.5, 0.7), 3.3]]
const LEAN_START := 0.3
const WAIST := 1.0
const PIVOT_AT := 0.75
const PIVOT_FRAMES := 30
const STEP_LEAST := 14
const HUNT_FAR := 13.0
const HUNT_STEP := 9.0
const HUNT_LEAST := 5.0
const BODY_PULL := 0.05
const BODY_DRAG := 0.26
const FACE_MOST := 1.2
const TURN_MOST := 0.045
const TURN_GAIN := 0.0025
const LEAN_FAR := 6.0
const HIP_LOW := 6.5
const CROUCH_LOW := 6.8
const LEAN_BACK := 2.5
const HEAD_TURN := 0.2
const JOINT_ROOM := 4.0
const PERCH_HIGH := 7.0
const WALL_HEIGHT := 14.5
const GRIP_SIDE := 5.0
const KNEE_FLOOR := 1.9
const KNEE_SPREAD := 1.2
const FROG_SPREAD := 1.6
const ANKLE_UP := 0.8
const HEEL_MAX := 1.2
const TOE_PIVOT := Vector3(0, 0, 2.6 * FOOT_BULK)
const PALM := 0.8
const PALM_IN := -1.2
const PALM_DOWN := 1.75
const REACH := 14.4
const GRIP_HITS := 3
const NUMB_FRAMES := 480
const COLD_FRAMES := 420
const RANGE_Z := Vector2(-52, 11)
const STRIDE_FRAMES := 21
const LIMP_STRIDE := 30
const FURY_STRIDE := 18
const DIRE_STRIDE := 14
const FURY_SLAM := 5.7
const SLAM_RADIUS := 4.9
const SWEEP_HALF := 2.7
const LEAP_RADIUS := 8.4
const LOW_LEAP := 9.0
const BARRAGE_RADIUS := 4.0
const STOMP_RADIUS := 5.8
const TAKEOFF_RADIUS := 4.4
const DROP_RADIUS := 1.5
const STRIKE_FRAMES := 8
const PUNCH_FAR := 22.0
const PUNCH_NEAR := 5.5
const UNDER_HIM := 1.0
const SMASH_FRAMES := 11
const ARMS_BACK := Vector3(10.2, -5.0, -4.0)
const SCOOP := Vector3(0.05, -0.45, 11.5)
const OVERHEAD := Vector3(0.02, 1.85, 14.3)
const COCKED := Vector3(0.75, 1.15, 7.8)
const GLINT_FRAMES := 16
const CHIMNEYS := [Vector3(2.1, 8.8, -2.9), Vector3(-2.1, 8.8, -2.9)]
const BLOCK := 2.4
const FOOT_SPOTS: Array[Vector3] = [Vector3(0, 0, -0.6), Vector3(0, 0, 1.9)]
const KNEEL_FRAMES := 230
const RISE_FRAMES := 20
const PLUG_FRAMES := 120
const BUCKLE := 170
const KNEES := 212
const TOPPLE := 300
const THUD := 368
const FALL_FRAMES := 480
const REEL_STEP := 9.0
const TOE_ROLL := 2.1
const KNEE_Z := 9.5
const KNEE_SLIDE := 3.0
const SHIN_BACK := 12.5
const HERO_GAP := 33.0
const LIE_ROOM := 1.5
const LIE_LINES := [[Vector3.ZERO, Vector3(0, 0, 24)], [Vector3(12, 0, 8), Vector3(8.5, 0, 28)], [Vector3(-10, 0, 8), Vector3(-14, 0, 17)]]
const LIE_SPOTS: Array[Vector3] = [Vector3(3.5, 0, -6), Vector3(10.0, 0, 13), Vector3(7.5, 0, 19), Vector3(9.0, 0, 29)]
const BLEED_FRAMES := 330
const REEL_FRAMES := 74
const RECOIL_FRAMES := 105
const SOAKED_FRAMES := 170
const HARD_KNOCK := 1.2
const CALM := ["_wake", "_roar", "_reel", "_recoil", "_hurl", "_gasp", "_despair", "_pivot"]
const LURED := 8.0
const COLUMN_ROOM := 3.4
const BODY_ROOM := 10.0
const FALL_ROOM := 11.0
const BRUSH_EVERY := 3
const DRAIN := 0.2
const RAKE_HALF := 1.9
const RAKE_TIME := 13
const WALL := 15.5
const HASTE := 6
const HURRY := 0.3
const CHAIN := 6
const GASP_FRAMES := 95
const GOBS := 3
const GOB_WIDE := 2.6
const GOB_TELL := 40
const QUAKE_RADIUS := 6.4
const QUAKE_LONG := 26.0
const QUAKE_HALF := 1.8
const QUAKE_TURNS := [-1.25, 0.0, 1.25]
const QUAKE_REST := 130
const QUAKE_HOLD := 88
const QUAKE_HIT := 66
const QUAKE_SPIKES := 18
const QUAKE_FIRE := 58
const QUAKE_TELL := 42
const QUAKE_BLAZE := 3.2
const STUCK := 46
const FREED := 30
const SUNK := 1.3
const LIMP := 0.62
const CHARGE_TELL := 48
const CHARGE_HALF := 4.8
const CHARGE_LEAST := 11.0
const CHARGE_NEAR := 5.0
const CHARGE_CHEST := Vector3(0, 5.0, 1.5)
const CHARGE_TURN := 1.2
const CHARGE_AHEAD := 4.0
const CHARGE_LOW := 11.0
const CHARGE_SPEED := 1.5
const CHARGE_RUN := 0.58
const CHARGE_BUILD := 1.7
const CATCH := 15
const CATCH_FAR := 4.5
const DESPAIR := {still = 34, grab = 74, rip = 104, end = 200}
const WAKE := {spark = 74, stir = 92, off = 128, down = 164, plant = 202, bow = 250, horn = 266, shut = 346, end = 410}
const STRIDES := [[1, 134, 164, Vector3(4.6, 0, -15.0), 1.2], [0, 170, 202, Vector3(-4.3, 0, -5.0), 3.4], [1, 208, 230, Vector3(4.3, 0, -8.8), 1.8]]
const TALL_SINK := -2.3
const WOKEN := Vector3(0, 0, -7.0)
const LIVE := ["warning", "step", "ring", "beam", "trench", "fire", "rend", "splat", "glob", "spikes"]
const LAST_WORD := "Shoot"
const BLOOD := Build.ICHOR
const TINT := Color("a8622a")
const BAR := [[Color("f2b56b"), Color("8a4a1c")], [Color("fff3b8"), Color("ffae1a")]]

class Hand:
	var side: float
	var pos: Vector3
	var was: Vector3
	var speed := Vector3.ZERO
	var goal := Vector3.INF
	var trail: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var from: Vector3
	var health := FIST_HEALTH
	var resting := false
	var numb := 0
	var prey := {}
	var smoke: GPUParticles3D
	var heat := 0.0
	var roll := PALM
	var root := Transform3D.IDENTITY
	var cocked := Vector3.ZERO
	var blow := []
	var bow := Vector3.DOWN
	var last := Vector3.BACK
	var scrape := false
	var blaze: StandardMaterial3D
	var embers: GPUParticles3D
	var streams: Array[GPUParticles3D] = []
	var glow: OmniLight3D
	var arm: Limb
	var fist: Node3D
	var digits := {}
	var grip: Grip
	var open := 0.0
	var held := 0.0
	var hold := STONE
	var face := Vector3.ZERO
	var aim := Vector3.ZERO
	var dig := Vector3.ZERO
	var flight := 8
	var power := 2.0

	func out() -> bool:
		return health <= 0.0 or numb > 0

	func bring(at: Vector3, gain: float) -> void:
		var own := root.affine_inverse()
		pos = root * Shoulder.between(own * pos, own * at, gain)

	func reach(pose: Vector3, gain: float) -> void:
		bring(root * Shoulder.point(pose), gain)

	func cock() -> void:
		cocked = Shoulder.coords(root.affine_inverse() * pos)

	func strike(at: Vector3, part: float) -> void:
		pos = swing(at, part)
		blow = [at, part, pos]

	func follow() -> void:
		if not blow.is_empty():
			var at := swing(blow[0], blow[1])
			pos += at - blow[2]
			blow[2] = at

	func swing(at: Vector3, part: float) -> Vector3:
		var own := root.affine_inverse() * at
		var pose := cocked.lerp(Shoulder.coords(own), part)
		pose.z = lerpf(cocked.z, own.length(), pow(part, 0.8))
		return root * Shoulder.point(pose)

	func title() -> String:
		return "left fist" if side < 0 else "right fist"

class Foot:
	var side: float
	var pos: Vector3
	var from: Vector3
	var to: Vector3
	var lift := 0.0
	var step := -1
	var stride := STRIDE_FRAMES
	var high := 2.9
	var tip := 0.0
	var brakes := false
	var leg: Limb
	var yaw := 0.0
	var stand := Transform3D.IDENTITY
	var sole: Node3D
	var heel := 0.0

	func title() -> String:
		return "left foot" if side < 0 else "right foot"

var hands: Array[Hand] = []
var feet: Array[Foot] = []
var plug_open := 0
var bleed := 0

var _aim := Vector3.ZERO
var _aims: Array[Vector3] = []
var _shot := false
var _reach_out := 60.0
var _power := 0.0
var _weak := 0.0
var _vapor: GPUParticles3D
var _body := Vector3(0, 0, -14)
var _leap_from := Vector3.ZERO
var _stand := false
var _rise := 0.0
var _sink := 0.0
var _sink_to := 0.0
var _lean := Vector3(0.42, 0, 0)
var _lean_to := Vector3.ZERO
var _lean_speed := Vector3.ZERO
var _shift := Vector3.ZERO
var _shift_to := Vector3.ZERO
var _shift_speed := Vector3.ZERO
var _sink_speed := 0.0
var _drive := 1.0
var _turn := 0.0
var _gait := 0.0
var _led := false
var _nod := 0.0
var _plan := Transform3D.IDENTITY
var _heat := 0.0
var _glare := Build.paint(Color(1.0, 0.8, 0.5, 0.09), true)
var _foot_heat := 0.0
var _drop := 0.0
var _foot_blaze: StandardMaterial3D
var _gather: GPUParticles3D
var _smoke: Array[GPUParticles3D] = []
var _torso: Node3D
var _grate: Node3D
var _dire := false
var _dread := 0.0
var _haste := false
var _chain := 0
var _fresh := false
var _strode := false
var _lungs := 0.0
var _run := {}
var _still := 0.0
var _spark := 1.0
var _vein := Vector2(1.0, 1.0)
var _pigeons: Pigeons
var _head: Node3D
var _furnace: Node3D
var _ichor := ShaderMaterial.new()
var _bronze := ShaderMaterial.new()
var _keres: Keres
var _gush: GPUParticles3D
var _aura: GPUParticles3D
var _plug: Node3D
var _plug_halo: MeshInstance3D
var _gash := Node3D.new()
var _yaw := 0.0
var _cold := 0
var _grip := 0
var _on_wall := 0.0
var _shove := Vector3.ZERO
var _strain := Vector3.ZERO
var _strain_speed := Vector3.ZERO
var _grave := Transform3D.IDENTITY
var _hips := Vector3.ZERO
var _tilt := Vector3.ZERO
var _wall := Vector3.ZERO
var _crouch := 0.0
var _grip_hand: Hand
var _grip_halo: MeshInstance3D
var _char := Build.paint(Color(0.03, 0.02, 0.03, 0.72), true)


func _init() -> void:
	health = MAX_HEALTH


func _ready() -> void:
	var parts := Build.parts("res://assets/talos/talos.glb")
	_bronze.shader = preload("res://shaders/bronze.gdshader")
	_ichor.shader = preload("res://shaders/ichor.gdshader")
	for title: String in parts:
		if parts[title].has_node(title + "Vein"):
			parts[title].get_node(title + "Vein").material_override = _ichor
		if parts[title].has_node(title + "Skin"):
			parts[title].get_node(title + "Skin").material_override = _bronze
	_torso = parts.Torso
	_torso.get_node("TorsoSkin").set_instance_shader_parameter("hearth", FURNACE)
	_torso.get_node("TorsoSkin").set_instance_shader_parameter("core", Vector4(FURNACE.x, FURNACE.y, FURNACE.z, 4.4))
	parts.UpperArm.get_node("UpperArmSkin").set_instance_shader_parameter("core", Vector4(0, 0, 2.4, 3.4))
	parts.Grate.get_node("GrateSkin").set_instance_shader_parameter("hearth", Vector3.ZERO)
	_head = parts.Head
	_furnace = parts.Furnace
	_grate = parts.Grate
	add_child(_torso)
	for mesh: MeshInstance3D in _torso.get_children():
		mesh.position = _bulky(mesh.position)
		mesh.scale = Vector3.ONE * BULK
	for piece: Array in [[_head, NECK], [_furnace, FURNACE], [parts.Grate, FURNACE + Vector3(0, 0, 0.2)]]:
		_torso.add_child(piece[0])
		piece[0].position = _bulky(piece[1])
		piece[0].scale = Vector3.ONE * BULK
	for side: float in [-1.0, 1.0]:
		var hand := Hand.new()
		hand.side = side
		hand.arm = Limb.new(_copy(parts.UpperArm), _copy(parts.Forearm), ARM, ARM_BULK)
		hand.fist = _copy(parts.Fist)
		_give_fingers(hand, parts)
		hand.blaze = _make_blaze()
		hand.embers = _stream("gather", hand.fist, Vector3.ZERO, 4.2, Color("ffb050"))
		hand.streams = [_stream("drag_dust", hand.fist, Vector3(0, -1.0, 0), 1.7), _stream("drag_sparks", hand.fist, Vector3(0, -1.2, 0), 1.2)]
		hand.smoke = _stream("chimney", hand.fist, Vector3.ZERO, 1.3)
		hand.glow = OmniLight3D.new()
		hand.glow.light_color = Build.DANGER
		hand.glow.omni_range = 13.0
		hand.fist.add_child(hand.glow)
		hands.append(hand)
		var foot := Foot.new()
		foot.side = side
		foot.pos = _stance(foot, _body)
		foot.leg = Limb.new(_copy(parts.Thigh), _copy(parts.Shin), LEG)
		foot.sole = _copy(parts.Foot)
		feet.append(foot)
	_foot_blaze = _make_blaze()
	_gather = _stream("gather", _torso, FURNACE + Vector3(0, 0, 0.6), 5.0, Color("ffb050"))
	for spot: Vector3 in CHIMNEYS:
		var smoke := _stream("chimney", _torso, spot, 1.0)
		smoke.emitting = true
		_smoke.append(smoke)
	for used: String in parts:
		if used in ["UpperArm", "Forearm", "Fist", "Thigh", "Shin", "Foot"] or used.begins_with("Digit"):
			parts[used].free()
	_plug = parts.Plug
	add_child(_plug)
	_plug_halo = Build.add(_plug, Build.ball(1.2), Build.paint(Color(Build.ACT, 0.28), true), Vector3(0, 0, 0.3))
	_grip_halo = Build.add(self, Build.hoop(2.7, 3.1), Build.paint(Color(Build.ACT, 0.95), true), Vector3.ZERO, Vector3(PI / 2.0, 0, 0))
	_grip_halo.material_override.no_depth_test = true
	_gush = _stream("ichor", _gash, Vector3.ZERO, 1.25)
	add_child(_gash)
	var gold := Build.paint(Build.MOLTEN * 1.3, true)
	for i in 9:
		var tear := PrismMesh.new()
		tear.size = Vector3(0.42, 1.1 + 0.9 * absf(sin(i * 2.7)), 0.12)
		var out := Basis(Vector3.BACK, TAU * i / 9.0)
		Build.add(_gash, tear, gold, out * Vector3(0, tear.size.y * 0.42, 0)).basis = out
	var shine := OmniLight3D.new()
	shine.light_color = Build.ICHOR
	shine.light_energy = 5.0
	shine.omni_range = 9.0
	shine.position = Vector3(0, 0.5, 1.6)
	_gash.add_child(shine)
	_aura = _stream("embers", _torso, Vector3(0, 5.0, 1.0), 1.7, Build.ICHOR)
	_vapor = _stream("steam", _torso, Vector3(0, 5.0, 1.5), 2.2)
	_keres = Keres.new()
	add_child(_keres)
	_pose()
	for hand in hands:
		hand.pos = _hand_home(hand)
		hand.was = hand.pos
	_pose()


func _give_fingers(hand: Hand, parts: Dictionary) -> void:
	var chains := FINGERS.map(func(row: Array) -> Array:
		var root := Vector3(row[0], 0.62, 0.4 + row[2])
		var joint := Vector3(row[0], 0.66, root.z + 0.98 * row[1])
		var end := Vector3(row[0], 0.66 - 1.22 * row[1], joint.z + 0.06)
		return [root, joint, end, end + Vector3(0, -0.04, -1.12 * row[1])])
	hand.grip = Grip.new(chains, Vector3.RIGHT, OPEN)
	for title: String in parts:
		if title.begins_with("Digit"):
			hand.digits[title] = parts[title].duplicate()
			hand.fist.add_child(hand.digits[title])


func _seize(hand: Hand, hold: Dictionary) -> void:
	hand.hold = hold
	hand.grip.wrap(hold.at, hold.wide)


func _close_fingers(hand: Hand) -> void:
	hand.grip.close(hand.open, hand.held, 0.3)
	for f in FINGERS.size():
		for i in 3:
			hand.digits["Digit%d%d" % [f, i]].transform = hand.grip.bone(f, i)
	var out := Grip.aim(THUMB, SPREAD_THUMB)
	var round_ := Grip.aim(THUMB, hand.hold.thumb)
	for i in 2:
		var goal := Transform3D.IDENTITY.interpolate_with(out[i], hand.open).interpolate_with(round_[i], hand.held)
		var digit: Node3D = hand.digits["Digit4%d" % i]
		digit.transform = digit.transform.interpolate_with(goal, 0.3)


func grasp(hand: Hand) -> Transform3D:
	var turn := hand.fist.transform.basis.orthonormalized()
	turn.x *= hand.side
	return Transform3D(turn, position + hand.fist.transform * (hand.hold.at as Vector3))


func _bulky(at: Vector3) -> Vector3:
	return HEART + (at - HEART) * BULK


func furious() -> bool:
	return health <= MAX_HEALTH * 0.5


func desperate() -> bool:
	return health > 0.0 and health <= MAX_HEALTH * 0.25


func hasty() -> bool:
	return _haste


func _slow() -> bool:
	return _rise <= 0.0 and _drive <= 1.0 and hands.all(func(h: Hand) -> bool: return h.goal == Vector3.INF and not h.scrape)


func _doing(title: String) -> bool:
	return _attack.is_valid() and _attack.get_method() == title


func _rest(calm: int, fury: int) -> int:
	return calm if not _fury else int(fury * HURRY) if _dire and _chain > 0 else fury


func gauges() -> Array:
	return [["Left fist", hands[0].health / FIST_HEALTH], ["Right fist", hands[1].health / FIST_HEALTH]]


func doomed() -> bool:
	return health <= 0.0 and not _shot


func center() -> Vector3:
	return _body


func targets() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if _shot:
		return []
	if doomed():
		return [{part = "plug", pos = ankle(), radius = 2.0}]
	if plug_open > 0:
		list.append({part = "plug", pos = ankle(), radius = 1.3})
	if clinging():
		return [{part = "grip", pos = _grip_hand.pos, radius = 2.8}]
	for hand in hands:
		if hand.health > 0.0:
			list.append({part = hand.title(), pos = hand.pos, radius = 2.4})
	for foot in feet:
		list.append({part = foot.title(), pos = foot.pos + Vector3(0, 1.4 + foot.lift, 0.4), radius = 2.4})
	list.append({part = "body", pos = _torso.transform * Vector3(0, 4.6, 0.6), radius = 4.2})
	list.append({part = "body", pos = _torso.transform * (NECK + Vector3(0, 1.9, 0.3)), radius = 2.4})
	return list


func clinging() -> bool:
	return _grip > 0


func rears() -> bool:
	return _t > 4 and (_doing("_double") and _t < DOUBLE_TELL - 4 or _doing("_quake") and _t < QUAKE_HIT - 4)


func quench() -> void:
	if health <= 0.0 or _doing("_despair"):
		return
	_cold = COLD_FRAMES
	main.drenched(_torso.transform * FURNACE)
	take("water", 90.0, 0.0, false)
	if health > 0.0 and kneel < SOAKED_FRAMES:
		_start_kneel(SOAKED_FRAMES)


func rattled(at: Vector3, radius: float) -> void:
	if feet.any(func(f: Foot) -> bool: return Build.flat(f.pos - at).length() < radius + HARD_KNOCK):
		rebuff(at)


func bait() -> Array:
	return feet.map(func(f: Foot) -> Vector3: return f.pos)


func rebuff(at: Vector3) -> void:
	if health <= 0.0 or kneel > 0 or _rise > 0.0 or _doing("_despair"):
		return
	take("body", 60.0, 34.0, false)
	if health <= 0.0 or kneel > 0:
		return
	var way := Build.flat(_body - at).normalized()
	_stop()
	main.hazards.clear(["warning", "step"])
	_attack = _recoil.bind(way)
	_t = 0
	plug_open = maxi(plug_open, RECOIL_FRAMES)
	_lean_speed += Vector3(-0.2, 0.1 * signf(at.x - _body.x), 0)


func _hits_column(at: Vector3, radius: float) -> bool:
	if not main.arena.shake(at, radius):
		return false
	main.rebuffed(at, Build.flat(_body - at).normalized())
	rebuff(at)
	return true


func _recoil(t: int, way: Vector3) -> bool:
	_stand = true
	var hurt := smoothstep(14.0, 34.0, t)
	for foot in feet:
		foot.lift = move_toward(foot.lift, 0.0, 0.75)
	_sink_to = lerpf(-0.5, 1.4, hurt)
	_lean_to = Vector3(lerpf(-0.42, 0.6, hurt) + 0.03 * sin(t * 0.25), 0.16 * sin(t * 0.16) * (1.0 - t / float(RECOIL_FRAMES)), 0.12 * sin(t * 0.21))
	_shift_to = way * lerpf(3.0, 0.8, hurt)
	for hand in hands:
		var flung := _torso.transform * Vector3(16.5 * hand.side, 12.5, 1.5)
		var hung := _body + Basis(Vector3.UP, _yaw) * Vector3(9.8 * hand.side, 2.2 + 0.3 * sin(t * 0.2 + hand.side), 6.0)
		hand.bring(flung.lerp(hung, hurt), 0.04 + 0.1 * minf(t / 14.0, 1.0))
	if t == 26:
		main.sfx.play("groan")
	return t >= RECOIL_FRAMES


func numb(part: String) -> void:
	for hand in hands:
		if hand.title() != part or hand.out():
			continue
		hand.numb = NUMB_FRAMES
		_lean_speed += Vector3(-0.1, 0.1 * hand.side, 0)
		if hand in _attack.get_bound_arguments() or _attack.get_bound_arguments().any(func(a: Variant) -> bool: return a is Array and hand in a):
			main.hazards.clear(["warning"])
			for stone: Node3D in main.hazards.stones():
				if not stone.get_meta("state").rest and not stone.get_meta("state").get("flying", false):
					main.hazards.shatter(stone)
			_stop()
			_pause = 40


func solids() -> Array[Vector3]:
	var list: Array[Vector3] = []
	for foot in feet:
		if foot.lift < 1.5 and foot.step < 0:
			for spot in FOOT_SPOTS:
				list.append(foot.pos + Basis(Vector3.UP, foot.yaw) * spot)
	for hand in hands:
		if hand.resting and hand.health > 0.0:
			list.append(Build.flat(hand.pos))
	return list


func flinch(part: String, way: Vector3, force: float) -> void:
	_lean_speed += Vector3(-0.085, 0.05 * signf(way.x), 0.03) * force
	_shove += way * 0.7 * force
	for hand in hands:
		if hand.title() == part:
			var kick := (way * 1.3 + Vector3(0, 0.8, 0)) * force
			hand.pos += kick
			hand.speed += kick


func loom() -> void:
	_clock += 1
	_stand = true
	_heat = 1.0
	_stop()
	_sink_to = 0.0
	_lean_to = Vector3(0.5 + 0.03 * sin(_clock * 0.04), 0.0, 0.0)
	_shift_to = Vector3.ZERO
	if _rise > 0.0:
		_tick_drop()
	for foot in feet:
		foot.lift = move_toward(foot.lift, 0.0, 0.2) if _rise <= 0.0 else foot.lift
	for hand in hands:
		hand.heat = move_toward(hand.heat, 0.0, 0.02)
		_send_home(hand)
	_settle()


func idle() -> void:
	if _still == 0.0:
		_mount()
	_clock += 1
	_settle()


func _mount() -> void:
	_still = 1.0
	_spark = 0.0
	_vein.y = 0.0
	_body = Plinth.AT
	_rise = Plinth.TALL
	_yaw = 0.0
	_lean = Vector3(0.04, 0, 0)
	_lean_to = _lean
	_sink = TALL_SINK
	_sink_to = _sink
	for foot in feet:
		foot.pos = Plinth.AT + Vector3(3.2 * foot.side, Plinth.TALL, 0.4 - 0.7 * foot.side)
		foot.step = -1
		foot.yaw = 0.0
	main.arena.plinth.stand(true)
	_pigeons = Pigeons.new()
	add_child(_pigeons)
	for i in 40:
		_pose()
	for hand in hands:
		hand.pos = _statue_hand(hand)
		hand.was = hand.pos


func _statue_hand(hand: Hand) -> Vector3:
	return _torso.transform * Vector3(7.7 * hand.side, -6.0, 0.6)


func greet() -> void:
	if _still == 0.0:
		_mount()
	_last = "roar"
	_attack = _wake
	_t = 0
	main.sfx.music(false)
	main.sfx.play("hum")
	main._camera.shot = main.cinema.wake


func _wake(t: int) -> bool:
	_stand = true
	if main._camera._leaving and t < WAKE.shut + 4:
		_woken()
		main._camera.reset()
		return true
	var bow := smoothstep(WAKE.plant + 4, WAKE.bow, t) * (1.0 - smoothstep(WAKE.shut + 4, WAKE.end - 24, t))
	var blow := smoothstep(WAKE.horn, WAKE.horn + 10, t) * (1.0 - smoothstep(WAKE.shut - 16, WAKE.shut, t))
	var stir := smoothstep(WAKE.stir, WAKE.stir + 22, t)
	_vein.y = smoothstep(4.0, WAKE.spark, t)
	_spark = smoothstep(WAKE.spark, WAKE.spark + 26, t) * (1.0 if t > WAKE.spark + 20 or t % 7 < 4 else 0.35)
	_still = maxf(1.0 - 0.45 * stir - 0.55 * smoothstep(WAKE.off, WAKE.bow, t), 0.01)
	_heat = maxf(0.5 * _spark * float(t < WAKE.off), 1.7 * blow)
	if t == WAKE.spark:
		main.sfx.play("stoke")
		main.sfx.play("heart")
	elif t == WAKE.stir:
		_pigeons.scatter()
		main.sfx.play("scrape")
		main.sfx.play("crumble")
		main.jolt(0.2)
	if t in [WAKE.stir, WAKE.stir + 9, WAKE.stir + 20, WAKE.off + 6]:
		for spot: Vector3 in [SHOULDER, SHOULDER * Vector3(-1, 1, 1), NECK, Vector3(0, 0.5, 1.5)]:
			main.hazards.spray("drag_dust", _torso.transform * spot, 1.2, Color("b9b39b"))
			main.hazards.spray("grit", _torso.transform * spot, 0.7, Color("7f9484"))
	_drive = 1.0
	_sink_to = lerpf(TALL_SINK * (1.0 - smoothstep(WAKE.stir, WAKE.off, t)), 2.6, bow) + (1.6 * smoothstep(WAKE.off - 12, WAKE.off + 6, t) * float(t < WAKE.down))
	_lean_to = Vector3(lerpf(lerpf(0.04, -0.1, stir), 0.3, smoothstep(WAKE.off, WAKE.down, t)), 0.12 * sin(t * 0.09) * stir * (1.0 - bow), 0.05 * stir * float(t < WAKE.off)).lerp(Vector3(1.08 - 0.1 * blow + 0.012 * sin(t * 1.1) * blow, 0.0, 0.03 * sin(t * 0.9) * blow), bow)
	_shift_to = Vector3(0, -2.0, 2.6) * bow
	if t > WAKE.shut:
		_lean_to.x = lerpf(_lean_to.x, 0.42, smoothstep(WAKE.shut + 10, WAKE.end - 28, t))
	_walk_down(t)
	for hand in hands:
		var post := _statue_hand(hand)
		var swing := _torso.transform * Vector3(9.4 * hand.side, -3.0, 2.6 + 3.0 * hand.side * sin(t * 0.09))
		var road := _body + Vector3(10.0, FIST_LOW, 9.5) if hand.side > 0.0 else feet[0].leg.lower.transform.origin + Vector3(-1.4, 1.7, 1.6)
		var spot := post.lerp(swing, smoothstep(WAKE.off, WAKE.down, t)).lerp(road, bow)
		hand.bring(spot, 0.22 if t > WAKE.off else 0.5)
		hand.pos += _tremble(0.05 * blow)
		hand.resting = hand.side > 0.0 and t > WAKE.bow and t < WAKE.shut
	if t == WAKE.bow - 6:
		main.hazards.impact(_body + Vector3(10.0, 0, 9.5), 0.8)
		main.jolt(0.35, Vector3.DOWN * 0.4)
		main.sfx.play("step")
	if t in [WAKE.horn - 8, WAKE.shut - 2]:
		main.sfx.play("scrape")
	if t == WAKE.horn:
		main.sfx.play("horn")
		main.jolt(0.45, Vector3.BACK * 0.5)
		main._camera.zoom = 5.0
		main.hazards.flash(furnace(), 15.0, Build.DANGER, main.hazards.FLARE, 22)
		_lean_speed += Vector3(-0.05, 0, 0)
	if blow > 0.0 and t % 9 == 0:
		var way: Vector3 = (main.player.position - furnace()).normalized()
		main.hazards.wave(Build.flat(furnace()) + Vector3.UP * 0.5, 26.0, Color("8a7a66"))
		main.hazards.spray("steam", furnace(), 2.4, Color.WHITE, way)
		main.hazards.spray("embers", furnace(), 1.0, Color.WHITE, way)
		main.hazards.spray("step_dust", main.player.position + Vector3(randf_range(-3, 3), 0.2, -0.5), 1.6, Color.WHITE, Vector3(0, 0.3, 1.0))
		main.player.gust(furnace(), 0.5)
		main.jolt(0.2)
	if t == WAKE.shut:
		main.sfx.play("smash")
		_sink_speed += 0.2
	elif t == WAKE.shut + 12:
		main.sfx.play("groan")
	elif t == WAKE.shut + 4:
		main.curtain()
		main.sfx.music(true)
	if t < WAKE.end:
		return false
	_woken()
	return true


func _walk_down(t: int) -> void:
	var lead := smoothstep(WAKE.off, WAKE.down, t)
	_body = Plinth.AT.lerp(Vector3(0, 0, -19.5), pow(lead, 1.4)).lerp(WOKEN, smoothstep(WAKE.down, WAKE.plant + 14, t))
	_rise = maxf(Plinth.TALL * (1.0 - pow(clampf(float(t - WAKE.off) / (WAKE.down - WAKE.off), 0.0, 1.0), 2.2)), 0.0)
	for row: Array in STRIDES:
		var foot := feet[row[0]]
		if t == row[1]:
			foot.from = foot.pos
		if t <= row[1] or t > row[2]:
			continue
		var u: float = float(t - row[1]) / (row[2] - row[1])
		foot.pos = foot.from.lerp(row[3], smoothstep(0.0, 0.94, u))
		foot.pos.y = foot.from.y * (1.0 - pow(u, 3.0))
		foot.lift = row[4] * sin(PI * minf(u * 1.05, 1.0))
		foot.tip = 0.5 * (1.0 - smoothstep(0.1, 0.4, u))
		if t < row[2]:
			continue
		foot.lift = 0.0
		foot.tip = 0.0
		var heavy := t < WAKE.bow - 30
		_sink_speed += 0.5 if heavy else 0.1
		_lean_speed += Vector3(0.05, 0, -0.02 * foot.side) if heavy else Vector3.ZERO
		main.hazards.crater(foot.pos, 4.6 if heavy else 2.4)
		main.hazards.impact(foot.pos, 1.3 if heavy else 0.6)
		main.jolt(0.7 if heavy else 0.3, Vector3.DOWN * 0.8)
		main.sfx.play("land" if heavy else "step")
		main.street.crush(foot.pos, 3.0)
		if row == STRIDES[0]:
			main.arena.plinth.fall_apart(Vector3.FORWARD)
			main.sfx.play("wreck")
			main.hazards.tremor(foot.pos, 40.0, 60)
			for side: float in [-1.0, 1.0]:
				for i in 3:
					main.hazards.spray("chips", Vector3(27.0 * side, 6.0 + 5.0 * i, -16.0 - 4.0 * i), 1.6, Color("cfe0e6"), Vector3(-side, 0.2, 0.2))
					main.hazards.spray("veil", Vector3(27.0 * side, 0.6, -14.0 - 5.0 * i), 1.2)
			main.sfx.play("shatter")


func _woken() -> void:
	_still = 0.0
	_spark = 1.0
	_vein.y = 1.0
	_rise = 0.0
	_body = WOKEN
	_grate.rotation.x = 0.0
	main.arena.plinth.stand(false)
	main.sfx.stop("horn")
	main.sfx.stop("hum")
	main.sfx.music(true)
	if _pigeons:
		_pigeons.queue_free()
		_pigeons = null
	for foot in feet:
		foot.pos = _stance(foot, _body) if foot.pos.distance_to(_stance(foot, _body)) > 2.0 else Build.flat(foot.pos)
		foot.lift = 0.0
		foot.tip = 0.0
		foot.step = -1
	for hand in hands:
		hand.resting = false
	if _t < WAKE.end:
		_lean = Vector3(0.42, 0, 0)
		_sink = 0.0
		_shift = Vector3.ZERO
		_lean_speed = Vector3.ZERO
		_sink_speed = 0.0
		_shift_speed = Vector3.ZERO
		_pose()
		for hand in hands:
			hand.pos = _hand_home(hand)
			hand.was = hand.pos
			hand.speed = Vector3.ZERO


func take(part: String, damage: float, push: float, heavy: bool) -> void:
	if health <= 0.0 or main.player.health <= 0 or _doing("_despair"):
		return
	var share := 1.0
	if heavy or part != "body":
		_lit[part] = 4
	_lean_speed += Vector3(-0.0012, 0.0009 * signf(rng.randf() - 0.5), 0.0006) * damage
	match part:
		"body":
			share = 0.5
		"left foot", "right foot":
			share = 0.3
		"grip":
			_grip -= 1
			if _grip <= 0:
				_start_kneel()
		"plug":
			share = 1.2
			if heavy:
				_wound()
			if kneel > 0 and heavy:
				share = 3.0
				kneel = mini(kneel, 30)
				plug_open = mini(plug_open, 30)
				main.finisher(ankle())
		"left fist", "right fist":
			share = 0.5
			var hand := hands[0 if part == "left fist" else 1]
			hand.health -= damage
			if hand.health <= 0.0:
				_break_hand(hand)
	health = maxf(health - damage * share, 0.0)
	if health <= 0.0:
		_fall()
	elif kneel == 0:
		stagger += push
		if stagger >= MAX_STAGGER:
			_start_kneel()


func graze(power: float) -> void:
	if health <= 0.0 or _doing("_despair"):
		return
	plug_open = maxi(plug_open, PLUG_FRAMES)
	_wound()
	take("plug", 30.0 + 40.0 * power, 25.0 + 25.0 * power, false)


func shot_down() -> void:
	_shot = true
	main.slain(ankle())


func lagging() -> bool:
	return (bleed > 0 or _cold > 0) and _clock % 3 == 0


func _wound() -> void:
	bleed = BLEED_FRAMES
	main.bled(ankle())
	if kneel == 0 and _rise <= 0.0:
		_stop()
		main.hazards.clear(["warning", "step"])
		_attack = _reel
		_t = 0


func _reel(t: int) -> bool:
	_stand = true
	_sink_to = 3.6
	_lean_to = Vector3(0.87 + 0.05 * sin(t * 0.3), -0.3, 0.15)
	_shift_to = Vector3(-0.8, 0, 0.65)
	for foot in feet:
		foot.lift = move_toward(foot.lift, 0.0, 0.75)
	for hand in hands:
		hand.bring(ankle() + (Vector3(2.4, 0.4, 0.6) if hand.side > 0 else Vector3(-4.5, -0.6, 2.4)) + _tremble(0.12), 0.16)
	if t == 4:
		main.sfx.play("last")
	return t >= REEL_FRAMES


func reeling() -> bool:
	return _attack.is_valid() and _attack.get_method() in ["_reel", "_recoil"]


func _bearing(at: Vector3) -> float:
	return atan2(at.x - _body.x, maxf(at.z - _body.z, 3.0))


func tick() -> void:
	if fallen >= FALL_FRAMES:
		return
	_clock += 1
	if bleed > 0:
		bleed -= 1
		take("ichor", DRAIN, 0.0, false)
	_tick_lit()
	_haste = _dire and bleed == 0 and _cold == 0 and _clock % HASTE == 0 and _slow() and _attack.is_valid() and not _attack.get_method() in CALM
	_dread = move_toward(_dread, float(_dire and health > 0.0), 0.02)
	plug_open = maxi(plug_open - 1, 0)
	_cold = maxi(_cold - 1, 0)
	if not lagging() or not _attack.is_valid():
		_drive = 1.0
		for foot in feet:
			foot.tip = 0.0
	_heat = move_toward(_heat, 0.0, 0.03)
	_foot_heat = move_toward(_foot_heat, 0.0, 0.05)
	for hand in hands:
		hand.heat = move_toward(hand.heat, 0.0, 0.05)
		hand.numb = maxi(hand.numb - 1, 0)
		if not lagging() or not _attack.is_valid():
			hand.goal = Vector3.INF
			hand.scrape = false
			hand.blow = []
	var facing := clampf(_bearing(main.player.position), -0.95, 0.95)
	var limp := feet[0].lift < 0.1 and bleed > 0
	_stand = lagging() and _attack.is_valid()
	if not _stand:
		var sway := sin(_clock * 0.026)
		_lean_to = Vector3(0.42 + (0.18 if bleed > 0 else 0.16 * _dread), clampf(facing * 0.9, _yaw - 0.8, _yaw + 0.8), -facing * 0.15 - (0.16 if limp else 0.03 * sway))
		_shift_to = Vector3(0.6 * sway, 0, 0)
		_sink_to = 1.5 if limp else 1.3 * _dread
		for foot in feet:
			foot.tip = 0.0
	if doomed():
		_tick_doomed()
	elif health <= 0.0:
		_tick_fall()
	elif kneel > 0:
		_tick_kneel()
	else:
		stagger = maxf(stagger - 0.04, 0.0)
		_tick_attack()
	if _rise <= 0.0:
		if fallen < BUCKLE:
			_tick_feet()
	elif not _attack.is_valid():
		_tick_drop()
	_settle()


func _settle() -> void:
	if fallen == 0 and _rise <= 0.0 and _on_wall <= 0.0:
		_lean_to.y = clampf(_lean_to.y, _yaw - WAIST, _yaw + WAIST)
	_lean_speed = (_lean_speed * (1.0 - 0.2 * _drive) + (_lean_to - _lean) * 0.045 * _drive * _drive).limit_length(0.2)
	_lean += _lean_speed
	_shift_speed = _shift_speed * (1.0 - BODY_DRAG * _drive) + (_shift_to - _shift) * BODY_PULL * _drive * _drive
	_shift += _shift_speed + _shove * 0.35
	_shove *= 0.65
	_sink_speed = _sink_speed * (1.0 - BODY_DRAG * _drive) + (_sink_to - _sink) * BODY_PULL * _drive * _drive
	_sink += _sink_speed
	_nod *= 0.88
	_vein.x = move_toward(_vein.x, 0.0 if health <= 0.0 and fallen > 0 else lerpf(0.35, 1.0, health / MAX_HEALTH), 0.012)
	main.street.vein(_vein.x, _vein.y)
	if _pigeons:
		if _attack.is_valid() and not _pigeons.fly():
			_pigeons.queue_free()
			_pigeons = null
		elif _t < WAKE.stir:
			_pigeons.perch(_torso.transform)
	if _clock % BRUSH_EVERY == 0 and health > 0.0:
		_brush_columns()
	if not _attack.is_valid():
		_on_wall = maxf(_on_wall - 0.09, 0.0)
	_pose()


func _tick_attack() -> void:
	if _stand:
		return
	if not _attack.is_valid():
		for hand in hands:
			_send_home(hand)
		_pause -= 0 if lagging() else 1
		if _pause <= 0:
			_choose()
		return
	for i in 2 if _haste else 1:
		if not _attack.is_valid():
			return
		if _attack.call(_t):
			_attack = Callable()
			_pause = 1 if _dire and _fury else 4 if _fury else 30 if bleed > 0 else 18
		_t += 1
		if i == 0 and not _slow():
			_haste = false
			return


func _tail(calm: int) -> int:
	return 3 if _dire and _fury and _chain > 0 else calm


func _choose() -> void:
	_fury = furious() and (bleed == 0 and _cold == 0 or not _enraged)
	_t = 0
	if desperate() and not _dire and _last != "":
		_last = "despair"
		_attack = _despair
		return
	if _last == "" or (_fury and not _enraged):
		_last = "roar"
		_attack = _roar
		return
	var gap := Build.flat(main.player.position - _body).length()
	var hunts := _dire and _fury and _last != "despair"
	_strode = not _strode and hunts and _hunt_spot().distance_to(_body) > HUNT_LEAST
	if _strode or absf(_facing() - _yaw) > PIVOT_AT + (0.25 if _dire else 0.45):
		_attack = _pivot
		return
	var ready := _ready_hands()
	if hunts:
		_fresh = false
		_chain -= 1
		if _chain < 0:
			_chain = CHAIN
			_last = "gasp"
			_attack = _gasp
			return
	var away: float = absf(main.player.position.z - _body.z)
	var options := {stomp = _stomp, rake = _rake, leap = _leap}
	if not ready.is_empty():
		var near: Hand = ready[0]
		for hand: Hand in ready:
			if hand.side * (main.player.position.x - _body.x) > near.side * (main.player.position.x - _body.x):
				near = hand
		options.slam = _slam.bind(near)
		options.barrage = _barrage.bind(ready)
		options.sweep = _sweep.bind(ready[rng.randi() % ready.size()])
		if Build.flat(main.player.position - _body).length() > THROW_LEAST and absf(_bearing(main.player.position)) < THROW_ASIDE:
			options.hurl = _hurl.bind([near] + ready.filter(func(h: Hand) -> bool: return _fury and h != near))
		options.perch = _perch.bind(near)
	if ready.size() == 2 and _fury:
		options.double = _double
	if Build.flat(main.player.position - _body).length() > PUNCH_FAR or main.player.position.z < _body.z + UNDER_HIM:
		for title: String in ["slam", "barrage", "double"]:
			options.erase(title)
	if _dire and _fury:
		options.erase("perch")
		if not ready.is_empty():
			options.quake = _quake
		if _charge_end() != _body:
			options.charge = _charge
	var opening := _last == "roar"
	if _last == "despair":
		_last = "quake" if options.has("quake") else "stomp"
		_attack = options[_last]
		return
	options.erase(_last)
	if opening and options.has("hurl"):
		_last = "perch" if _fury else "hurl"
	elif options.has("charge") and rng.randf() < (0.75 if gap > HUNT_FAR else 0.35):
		_last = "charge"
	elif away < 8.0 and not hunts and options.has("stomp") and rng.randf() < 0.25:
		_last = "stomp"
	elif (away > 20.0 or hunts) and options.has("leap") and rng.randf() < 0.7:
		_last = "leap"
	else:
		_last = options.keys()[rng.randi() % options.size()]
	_attack = options[_last]


func _facing() -> float:
	return clampf(_bearing(main.player.position), -0.85, 0.85)


func _pivot(t: int) -> bool:
	_stand = true
	_yaw = lerp_angle(_yaw, _facing(), 0.14)
	_drive = 1.2
	if t == 0:
		_aim = _hunt_spot() if _dire else _body
	_lean_to = Vector3(0.5, _yaw, 0.1 * signf(_facing() - _yaw))
	_shift_to = Vector3.ZERO
	_sink_to = 0.8
	for i in 2:
		if t == i * PIVOT_FRAMES / 2:
			_take_step(feet[i], _stance(feet[i], _aim), STEP_LEAST, 2.2)
	for hand in hands:
		_send_home(hand)
	return t >= PIVOT_FRAMES - 6


func _hunt_spot() -> Vector3:
	var gap: Vector3 = main.player.position + Vector3.FORWARD * CROWDED * 3.0 - _body
	return _within(_round_columns(_body + Build.flat(gap).limit_length(HUNT_STEP)))


func _gasp(t: int) -> bool:
	_stand = true
	var heave := sin(t * 0.15)
	if t == 0:
		plug_open = GASP_FRAMES
		_lean_speed += Vector3(0.12, 0.03, 0.05)
		_sink_speed += 0.6
		main.sfx.play("groan")
		main.sfx.play("steam")
	var up := smoothstep(GASP_FRAMES - 22, GASP_FRAMES, t)
	_sink_to = lerpf(3.2 + 0.35 * heave, 1.0, up)
	_lean_to = Vector3(lerpf(0.92 + 0.07 * heave, 0.5, up), _yaw, 0.1 * (1.0 - up))
	_shift_to = Vector3.ZERO
	_nod = 0.22 * (1.0 - up)
	for hand in hands:
		hand.resting = hand.health > 0.0 and t > 10 and t < GASP_FRAMES - 22
		var knee := feet[int(hand.side > 0.0)].leg.lower.transform.origin + Basis(Vector3.UP, _yaw) * Vector3(1.6 * hand.side, 1.6, 2.4)
		var road := _body + Basis(Vector3.UP, _yaw) * Vector3(10.0 * hand.side, FIST_LOW, 7.0)
		if up > 0.0:
			_send_home(hand)
		else:
			hand.bring(road if hand.side > 0.0 else knee, 0.14)
		if hand.side > 0.0 and t == 10:
			main.hazards.impact(road, 0.5)
	return t >= GASP_FRAMES


func _despair(t: int) -> bool:
	_stand = true
	var turned := Basis(Vector3.UP, _yaw)
	var ready := hands.filter(func(h: Hand) -> bool: return h.health > 0.0)
	for foot in feet:
		foot.lift = move_toward(foot.lift, 0.0, 0.75)
		foot.tip = 0.0
	_shift_to = Vector3.ZERO
	if t == 0:
		main.hazards.clear(LIVE)
		for foot in feet:
			foot.step = -1
		bleed = 0
		_cold = 0
		_lean_speed += Vector3(0.12, 0.04, 0.05)
		_sink_speed += 0.5
		main.felled(ankle())
		main.sfx.play("groan")
		main._camera.shot = main.cinema.despair
	if t < DESPAIR.grab:
		var heave := sin(t * 0.13) * smoothstep(20.0, 40.0, t)
		_enraged = _enraged and t < 6
		_sink_to = 3.8 - 0.25 * heave
		_lean_to = Vector3(0.98 + 0.05 * heave, _yaw, 0.1)
		_nod = 0.3
		for hand in ready:
			hand.bring(_body + turned * Vector3(10.2 * hand.side, FIST_LOW, 7.4), 0.16)
		if t in [9, 15]:
			main.hazards.impact(_body + turned * Vector3(-10.2 if t == 9 else 10.2, 0, 7.4), 0.7)
			main.jolt(0.3)
			main.sfx.play("step")
		if t in [DESPAIR.still, DESPAIR.still + 24]:
			main.sfx.play("heart")
			main.hazards.spray("ichor", ankle(), 1.2)
		return false
	if t < DESPAIR.rip:
		var pull := smoothstep(DESPAIR.grab, DESPAIR.rip, t)
		_heat = pull
		_sink_to = lerpf(4.0, 2.4, pull)
		_lean_to = Vector3(lerpf(0.9, 0.35, pull), _yaw + 0.05 * sin(t * 1.3) * pull, 0.04 * sin(t * 1.7) * pull)
		_gather.emitting = true
		for hand in ready:
			hand.bring(_torso.transform * (FURNACE + Vector3(2.0 * hand.side, 0.2, 2.6 + 1.0 * pull)), 0.2)
			hand.pos += _tremble(0.12 * pull)
		if t == DESPAIR.grab + 12:
			main.sfx.play("scrape")
			main.sfx.play("stoke")
		return false
	var burst := t - int(DESPAIR.rip)
	if burst == 0:
		_dire = true
		_enraged = true
		_fury = true
		_chain = CHAIN
		_fresh = true
		_gather.emitting = false
		_lean_speed += Vector3(-0.2, 0, 0)
		_sink_speed -= 0.7
		main.despair(furnace())
		_grate.reparent(main.hazards)
		main.hazards.keep(_grate, Vector3(0.24, 0.55, 0.34), Vector3(0.21, 0.07, 0.13), 0.5)
		main.hazards.shimmer(_torso, 9.0, FURNACE + Vector3(0, 1.0, 2.0))
	elif burst == 26:
		main.roar(_torso.transform * NECK)
	var calm := smoothstep(DESPAIR.end - 26, DESPAIR.end, t)
	_heat = 1.6
	_sink_to = lerpf(-0.6, 1.2, calm)
	_lean_to = Vector3(lerpf(-0.3, 0.6, calm), _yaw + 0.09 * sin(burst * 0.8) * (1.0 - calm), 0.05 * sin(burst * 1.1) * (1.0 - calm))
	for hand in ready:
		hand.heat = 0.7 * (1.0 - calm)
		var wide := Vector3(15.0 * hand.side, 11.0, 2.0) + Vector3(0, 0.7 * sin(burst * 0.7 + hand.side), 0)
		hand.bring(_torso.transform * wide.lerp(Vector3(8.0 * hand.side, 0.0, 7.0), calm), 0.24)
	if t == DESPAIR.end - 55 and main._camera.shot.is_valid():
		main.curtain()
	return t >= DESPAIR.end


func _quake(t: int) -> bool:
	if t == 0:
		_run = {fists = _ready_hands(), rows = []}
	var fists: Array = _run.fists.filter(func(h: Hand) -> bool: return not h.out())
	if fists.is_empty():
		main.hazards.clear(["warning"])
		return true
	var tell := QUAKE_HIT
	var after := t - tell
	var rest := QUAKE_REST if _fresh else QUAKE_HOLD
	if t == 0:
		var gap := Build.flat(main.player.position - _body)
		gap.z = maxf(gap.z, PUNCH_NEAR + 0.4 * absf(gap.x))
		_aim = main.clamp_to_street(_body + gap.normalized() * clampf(gap.length(), 12.0, 16.0), RIM)
		_aims.clear()
		main.hazards.warn_circle(_aim, QUAKE_RADIUS, tell)
		for turn: float in QUAKE_TURNS:
			var out := gap.normalized().rotated(Vector3.UP, turn)
			_aims.append(_aim + out * QUAKE_LONG)
			main.hazards.warn_rake(_aim + out * QUAKE_RADIUS * 0.8, _aims[-1], QUAKE_HALF, tell + 2, "warning", 16)
		main.sfx.play("groan")
		main.sfx.play("stoke")
	var across := Basis(Vector3.UP, clampf(_bearing(_aim), -FACE_MOST, FACE_MOST)).x * (3.8 if fists.size() == 2 else 0.0)
	_sledge(t, tell, rest, fists, [_aim - across, _aim + across])
	if t in [14, 32]:
		var foot := feet[int(t == 32)]
		_take_step(foot, _stance(foot, _body - Basis(Vector3.UP, _yaw).z), 16, 1.2)
	if after == 0:
		plug_open = maxi(plug_open, rest)
		main.landing(_aim, QUAKE_RADIUS, "Quake", false)
		for end in _aims:
			_run.rows.append(main.hazards.spikes(_quake_root(end), end, QUAKE_HALF, QUAKE_SPIKES, "Quake"))
		_hits_column(_aim, QUAKE_RADIUS * 0.4)
	elif after > 0 and after < rest:
		_stoke_quake(after, fists)
	return after >= rest + _tail(12)


func _sledge(t: int, tell: int, rest: int, fists: Array, spots: Array) -> void:
	_stand = true
	var strike := tell - SMASH_FRAMES - 1
	var after := t - tell
	var middle: Vector3 = (spots[0] + spots[1]) * 0.5
	var face := clampf(_bearing(middle), -FACE_MOST, FACE_MOST)
	var lunge := clampf(middle.z - _body.z - 11.0, -2.0, 7.0)
	var drift := clampf((middle.x - _body.x) * 0.3, -4.0, 4.0)
	var lift := smoothstep(strike * 0.15, strike * 0.8, t)
	for hand in hands:
		hand.resting = hand in fists and after > 0 and after < rest
		if not hand in fists or after >= rest:
			_send_home(hand)
			continue
		if t < strike:
			hand.heat = maxf(hand.heat, float(t) / strike)
			hand.reach(SCOOP.lerp(OVERHEAD, lift), 0.22)
			hand.pos += _tremble(0.2 * lift)
		elif after <= 0:
			if t == strike:
				hand.cock()
			hand.goal = spots[int(hand.side > 0.0)] + Vector3.UP * FIST_LOW
			hand.strike(hand.goal, pow((t - strike + 1.0) / (tell - strike + 1.0), 2.4))
	if t < strike:
		_sink_to = lerpf(2.8, 1.2, lift)
		_lean_to = Vector3(lerpf(0.6, -0.2, lift), face, 0)
		_shift_to = Vector3(0, 0, -2.6 * lift)
		_yaw = lerp_angle(_yaw, face, 0.1)
		for foot in feet:
			foot.tip = 0.5 * lift * float(foot.step < 0)
		if t == tell - GLINT_FRAMES - 4:
			main.glint((fists[0].pos + fists[-1].pos) * 0.5, 15.0)
	elif after < 0:
		if t == strike:
			_lean_speed += Vector3(0.1, 0, 0)
			main.sfx.play("swing_heavy")
		_drive = 1.7
		_sink_to = lerpf(-0.8, 0.8, smoothstep(strike + 3, tell, t))
		for foot in feet:
			foot.tip = 0.6
		_lean_to = Vector3(1.1, face, 0)
		_shift_to = Vector3(drift, -2.4, lunge)
	elif after == 0:
		_sink_speed += 0.4
		_nod = 0.4
		for foot in feet:
			foot.tip = 0.0
	elif after < rest:
		var push := smoothstep(rest - minf(24.0, rest * 0.5), rest, after)
		_sink_to = lerpf(1.0, 0.3, smoothstep(4.0, 24.0, after))
		_lean_to = Vector3(lerpf(1.08, 0.92, smoothstep(6.0, 26.0, after)) - 0.3 * push + 0.04 * sin(t * 0.14), face, 0)
		_shift_to = Vector3(drift, -2.0, lunge)


func _quake_root(end: Vector3) -> Vector3:
	return _aim + (end - _aim).normalized() * QUAKE_RADIUS * 0.8


func _stoke_quake(after: int, fists: Array) -> void:
	var load_ := smoothstep(QUAKE_FIRE - QUAKE_TELL, QUAKE_FIRE - 4.0, after)
	if after > QUAKE_FIRE:
		return
	_heat = maxf(_heat, 1.5 * load_)
	for hand: Hand in fists:
		hand.heat = maxf(hand.heat, load_)
	if after == QUAKE_FIRE - QUAKE_TELL:
		for end in _aims:
			main.hazards.warn_rake(_quake_root(end), end, QUAKE_BLAZE, QUAKE_TELL, "warning", QUAKE_SPIKES)
		main.sfx.play("stoke")
	elif after > QUAKE_FIRE - 14 and after < QUAKE_FIRE - 3:
		_lean_to.x -= 0.42
		_sink_to -= 1.6
		_shift_to.y += 1.4
	elif after == QUAKE_FIRE - 3:
		_lean_speed += Vector3(0.16, 0, 0)
		_sink_speed += 0.5
		main.sfx.play("swing_heavy")
	elif after == QUAKE_FIRE:
		_sink_speed += 0.4
		_nod = 0.3
		main.jolt(0.6, Vector3.DOWN)
		main.hazards.impact(_aim, 1.0, Vector3.UP, Build.DANGER)
		main.sfx.play("erupt")
		for row: Node3D in _run.rows:
			if is_instance_valid(row):
				main.hazards.kindle(row, QUAKE_BLAZE, QUAKE_SPIKES, "Quake fire")


func _charge_end() -> Vector3:
	var gap := Build.flat(main.player.position - _body)
	if absf(atan2(gap.x, gap.z)) > CHARGE_TURN or gap.length() < CHARGE_NEAR:
		return _body
	for far in range(int(maxf(gap.length() + 6.0 - CATCH_FAR, CHARGE_LEAST)), int(CHARGE_LEAST) - 1, -1):
		var at := _body + gap.normalized() * far
		if at.z <= CHARGE_LOW and at.is_equal_approx(_within(at)):
			return at if main.near_line(main.player.position, _body, at + gap.normalized() * CHARGE_AHEAD, CHARGE_HALF) else _body
	return _body


func _charge(t: int) -> bool:
	_stand = true
	if t == 0:
		_aim = _charge_end()
		if _aim == _body:
			return true
		var gap := Build.flat(_aim - _body)
		_run = {way = gap.normalized(), rush = int(CHARGE_BUILD * CHARGE_RUN * gap.length() / CHARGE_SPEED), slide = int(2.0 * (1.0 - CHARGE_RUN) * gap.length() / CHARGE_SPEED), foot = 0}
		main.hazards.warn_rake(_body, _aim + _run.way * (CHARGE_AHEAD + CHARGE_HALF), CHARGE_HALF, CHARGE_TELL, "warning", _run.rush + _run.slide)
		main.sfx.play("groan")
	var way: Vector3 = _run.way
	var heading := atan2(way.x, way.z)
	var turned := Basis(Vector3.UP, heading)
	var rush: int = CHARGE_TELL + _run.rush
	var halt: int = rush + _run.slide
	var side := 1.0 if way.x <= 0.0 else -1.0
	var lead := hands[int(side > 0.0)]
	var back := hands[int(side < 0.0)]
	_lean_to.y = heading - 0.55 * side
	if t < halt:
		_yaw = lerp_angle(_yaw, heading, 0.14)
	if t < CHARGE_TELL:
		var hold := smoothstep(10.0, CHARGE_TELL - 6.0, t)
		_sink_to = 2.4 * hold
		_lean_to = Vector3(0.7 + 0.2 * hold, heading - 0.2 * side, 0)
		_shift_to = -way * 3.6 * hold
		_foot_heat = maxf(_foot_heat, hold)
		_heat = maxf(_heat, 1.4 * hold)
		for hand in hands:
			var spot := _body + turned * Vector3(8.0 * hand.side, FIST_LOW, 6.0) if hand == lead else _torso.transform * (ARMS_BACK * Vector3(hand.side, 1, 1))
			hand.bring(spot, 0.13)
			hand.pos += _tremble(0.1 * hold)
		for foot in feet:
			foot.tip = 0.7 * hold
		if t in [int(CHARGE_TELL * 0.25), int(CHARGE_TELL * 0.65)] and feet.all(func(f: Foot) -> bool: return f.step < 0):
			_take_step(feet[int(t > CHARGE_TELL * 0.5)], _stance(feet[int(t > CHARGE_TELL * 0.5)], _body - way * 1.5), STEP_LEAST, 2.2)
		if t == CHARGE_TELL - GLINT_FRAMES:
			main.glint(_torso.transform * (NECK + Vector3(0, 1.0, 3.0)))
		return false
	if t >= halt:
		var after := t - halt
		var up := smoothstep(CATCH + 14, CATCH + 40, after)
		if after == 0:
			_leap_from = _body
			_run.last = _within(_body + way * CATCH_FAR)
			_run.foot = int((feet[1].pos - feet[0].pos).dot(way) < 0.0)
			feet[_run.foot].tip = 0.5
			_take_step(feet[_run.foot], _run.last + turned * Vector3(4.3 * feet[_run.foot].side, 0, 4.5), CATCH, 2.4)
		_body = _leap_from.lerp(_run.last, smoothstep(0.0, CATCH, after + 1))
		if after <= CATCH + 8:
			_drive = 1.05
			var chest := Build.flat(_torso.transform * CHARGE_CHEST)
			main.arena.burst(chest, 2.6)
			if _hits_column(chest, 2.6):
				return false
		if after == CATCH:
			_sink_speed += 0.55
			_nod = 0.25
			main.jolt(0.45, Vector3.DOWN * 0.8)
			main.hazards.impact(feet[_run.foot].pos, 0.9, way * 0.4 + Vector3.UP)
			main.sfx.play("land")
		_sink_to = 2.7 * (1.0 - up)
		_lean_to = Vector3(1.12, heading + 0.45 * side, 0.08 * side).lerp(Vector3(0.45, 0, 0), up)
		_shift_to = way * lerpf(3.4, 0.6, up)
		for hand in hands:
			var hang := Vector3(9.0 * hand.side, lerpf(3.0, 4.6, up), 9.5 if hand == lead else 4.5)
			hand.bring(_body + turned * hang, 0.13)
		return t >= halt + CATCH + _rest(44, 44)
	if t == CHARGE_TELL:
		_leap_from = _body
	var ahead := t + 1 - CHARGE_TELL
	var u := pow(minf(float(ahead) / _run.rush, 1.0), CHARGE_BUILD) * CHARGE_RUN
	if t >= rush:
		u = 1.0 - (1.0 - CHARGE_RUN) * pow(1.0 - float(t + 1 - rush) / _run.slide, 2.0)
	_body = _leap_from.lerp(_aim, u)
	var spot := _body + way * CHARGE_AHEAD
	lead.bring(_torso.transform * Vector3(3.5 * lead.side, 2.0, 7.5), 0.25)
	back.bring(_torso.transform * (ARMS_BACK * Vector3(back.side, 1, 1)), 0.2)
	_drive = 1.4
	if t == CHARGE_TELL:
		main.sfx.play("roar")
		main.hazards.impact(feet[1].pos, 1.0, Vector3.UP * 0.5 - way)
	if t < rush:
		_sink_to = 1.0
		_lean_to = Vector3(1.0, heading - 0.5 * side, -0.12 * side)
		_shift_to = way * 1.5
		var foot := feet[_run.foot]
		if feet.all(func(f: Foot) -> bool: return f.step < 0 or f.step > f.stride * 0.6) and foot.step < 0:
			foot.tip = 0.9
			_take_step(foot, _stance(foot, _body + way * minf(8.5, _body.distance_to(_aim))), 9, 3.0)
			_run.foot = 1 - _run.foot
	else:
		if t == rush:
			main.sfx.play("scrape")
			for foot in feet:
				foot.tip = 0.0
		var slid := smoothstep(0.0, 1.0, float(t - rush) / _run.slide)
		_sink_to = lerpf(1.4, 2.4, slid)
		_lean_to = Vector3(lerpf(0.95, 1.1, slid), heading + lerpf(-0.5, 0.45, slid) * side, lerpf(-0.12, 0.08, slid) * side)
		_shift_to = way * lerpf(1.5, 3.4, slid)
		for foot in feet:
			if foot.step < 0:
				foot.pos = foot.pos.lerp(_footing(_stance(foot, _body) + way * 2.0), 0.35)
				foot.yaw = lerp_angle(foot.yaw, _yaw, 0.2)
				main.hazards.grind("foot%d" % int(foot.side), foot.pos, 2.4)
	main.street.crush(spot, CHARGE_HALF)
	main.arena.burst(spot, 2.6)
	main.hit_point(spot, CHARGE_HALF + main.Player.RADIUS, "Shoulder charge")
	main.jolt(0.16)
	if t == halt - 1:
		plug_open = PLUG_FRAMES
		_lean_speed += Vector3(0.14, 0, 0)
		main.hazards.impact(spot, 1.1, way + Vector3.UP * 0.5)
	_hits_column(spot, 2.6)
	return false


func _roar(t: int) -> bool:
	_stand = true
	_lean_to = Vector3(0.75, 0, 0) if t < 24 else Vector3(0.0, 0.12 * sin(t * 0.9), 0.05 * sin(t * 1.3))
	_shift_to = Vector3(0, -2.4, 0)
	_heat = 1.0
	if _fury:
		_reach_out = clampf((t - 18) * 0.7, 0.0, 60.0)
		_gather.emitting = t < 20
	for hand in hands:
		var out := _torso.transform * Vector3(14.5 * hand.side if t >= 24 else 9.5 * hand.side, 8.5 if t >= 24 else -1.0, 3.0)
		hand.bring(out, 0.16)
	if t == 26:
		_enraged = _fury
		main.roar(_torso.transform * NECK)
		if _fury:
			main.surge(_torso.transform * FURNACE)
	if t < (96 if _fury else 78):
		return false
	_reach_out = 60.0
	return true


func _slam(t: int, hand: Hand) -> bool:
	var tell := 40 if _fury else 58
	_led = _led and t > 0
	var radius := FURY_SLAM if _fury else SLAM_RADIUS
	if t == 0:
		_aim = _in_front(main.player.position + main.player.velocity * 16.0)
		main.hazards.warn_circle(_aim, radius, tell)
	if t >= tell / 2 - 3 and t < tell / 2 + 5:
		_step_in(feet[int(hand.side < 0.0)], _aim, tell - 7 - t)
	if _fury and t > tell and not (_dire and _chain > 0):
		return _wrench(hand, t - tell, _aim)
	var done := _punch(hand, t, tell, _rest(66, 40), _aim, "Slam of the " + hand.title(), radius)
	if _fury and t == tell and _doing("_slam"):
		main.hazards.ring(_aim)
	return done


func _wrench(hand: Hand, after: int, spot: Vector3) -> bool:
	if hand.out():
		hand.resting = false
		return true
	var side := hand.side
	var turn := clampf(_bearing(spot), -FACE_MOST, FACE_MOST)
	var pull := pow(clampf((after - 8.0) / (STUCK - 8.0), 0.0, 1.0), 1.6)
	var tug := pull * absf(sin(after * 0.24))
	var rear := feet[int(side > 0.0)]
	_stand = true
	_swing_free(hands[int(side < 0.0)], Vector3(-10.8 * side, -2.5, 4.5), 0.09)
	if rear.step < 0:
		rear.tip = 0.0
		rear.lift = 1.2 * maxf(1.0 - pow(after / 9.0, 2.0), 0.0)
		if after == 9:
			main.hazards.impact(rear.pos, 0.35)
	hand.resting = after < STUCK
	_sink_to = 0.6 * (1.0 - pull)
	_shift_to = Vector3(clampf((spot.x - _body.x) * 0.3, -4.0, 4.0), -2.0 + 1.0 * pull, clampf(spot.z - _body.z - 11.0, -2.0, 7.0) - 1.4 * pull)
	_lean_to = Vector3(lerpf(1.02, 0.62, pull) - 0.12 * tug, turn - 0.28 * side + 0.4 * side * pull, -0.2 * side * (1.0 - pull))
	if after < STUCK:
		hand.bring(spot + Vector3.UP * (SUNK + 0.8 * pull), 0.5)
		hand.pos += _tremble(0.05 + 0.24 * pull)
		hand.goal = hand.pos
		hand.heat = maxf(hand.heat, 0.25 + 0.75 * pull)
		if after == 8:
			main.sfx.play("groan")
		if after >= 10 and after % 7 == 3:
			main.strain(spot, pull)
		if after in [12, 26, 38]:
			main.hazards.scar("crack", spot, Vector3.BACK, 2.6 + 0.07 * after, Build.MOLTEN)
		if after == STUCK - GLINT_FRAMES:
			main.glint(spot + Vector3.UP * 3.0)
		return false
	if after == STUCK:
		main.tear(spot)
		main.hazards.ring(spot)
		main.sfx.play("land")
		_lean_speed += Vector3(-0.2, 0.12 * side, 0.05 * side)
		_sink_speed -= 0.4
	if after < STUCK + 14:
		_lean_to = Vector3(-0.1, turn + 0.5 * side, 0.18 * side)
		hand.bring(_torso.transform * Vector3(10.5 * side, 9.0, 5.5), 0.2)
	else:
		_send_home(hand)
	return after >= STUCK + FREED


func _barrage(t: int, fists: Array) -> bool:
	if fists.all(func(h: Hand) -> bool: return h.out()):
		return true
	var tell := 32 if _fury else 38
	var hits := 5 if _fury else 3
	var gap := (20 if _fury else 26) if fists.size() == 2 else 50
	if t == 0:
		_aims.clear()
	for i in range(hits - 1, -1, -1):
		var own := t - i * gap
		var hand: Hand = fists[i % fists.size()]
		if own < 0 or (own > gap * fists.size() and i < hits - 1):
			continue
		if own == 0:
			_aims.append(_in_front(main.player.position + main.player.velocity * 12.0))
			if not hand.out():
				main.hazards.warn_circle(_aims[i], BARRAGE_RADIUS, tell)
		if _punch(hand, own, tell, _rest(60, 60) if i == hits - 1 else 6, _aims[i], "Barrage", BARRAGE_RADIUS) and i == hits - 1 and own > tell:
			return true
	return false


func _double(t: int) -> bool:
	var tell := DOUBLE_TELL
	var rest := _rest(60, 60)
	if t == 0:
		var middle: Vector3 = main.clamp_to_street(main.player.position, BLOCK)
		middle.x = clampf(middle.x, _body.x - 7.0, _body.x + 7.0)
		middle.z = maxf(middle.z, _body.z + DOUBLE_NEAR)
		_aims = [main.clamp_to_street(middle + Vector3(-5.7, 0, 0), BLOCK), main.clamp_to_street(middle + Vector3(5.7, 0, 0), BLOCK)]
		for spot in _aims:
			main.hazards.warn_circle(spot, SLAM_RADIUS, tell)
		main.sfx.play("groan")
	var fists := _ready_hands()
	if fists.is_empty():
		return true
	_sledge(t, tell, rest, fists, _aims)
	if t == tell:
		for hand: Hand in fists:
			if _doing("_double"):
				_smash(hand, _aims[int(hand.side > 0.0)], SLAM_RADIUS, "Double slam", true)
	return t >= tell + rest + _tail(12)


func _in_front(spot: Vector3) -> Vector3:
	return main.clamp_to_street(Vector3(spot.x, 0, maxf(spot.z, _body.z + PUNCH_NEAR)), BLOCK)


func _smash(hand: Hand, spot: Vector3, radius: float, title: String, spills: bool) -> void:
	if main.arena.burst(spot, radius * 0.6):
		numb(hand.title())
	main.crash(spot, radius, title, 0.75)
	if spills:
		_spill(spot)
	_hits_column(spot, radius * 0.45)


func _punch(hand: Hand, t: int, tell: int, rest: int, spot: Vector3, title: String, radius := SLAM_RADIUS) -> bool:
	if hand.out():
		hand.resting = false
		return true
	var side := hand.side
	var heavy := 0.0 if title == "Barrage" else 1.0
	var raised := int(tell * 0.5)
	_stand = _stand or t >= raised
	var strike := tell - (SMASH_FRAMES if heavy else STRIKE_FRAMES)
	var down := spot + Vector3(0, FIST_LOW, 0)
	var turn := clampf(_bearing(spot), -FACE_MOST, FACE_MOST)
	var lunge := clampf(spot.z - _body.z - 11.0, -2.0, 7.0)
	var drift := clampf((spot.x - _body.x) * 0.3, -4.0, 4.0)
	var after := t - tell
	var other := hands[0 if side > 0 else 1]
	var rear := feet[int(side > 0.0)]
	hand.resting = after > 0 and after < rest
	if t < strike:
		if t == 1:
			main.sfx.play("groan")
		var hold := smoothstep(raised, strike, t)
		hand.heat = maxf(hand.heat, clampf(float(t) / strike, 0.0, 1.0))
		_lean_to = Vector3(0.1 - 0.24 * hold * heavy, turn + (0.45 + 0.35 * hold) * side, 0.24 * side)
		_shift_to = Vector3(-1.6 * side, -1.6 + 2.0 * hold, -2.4 - 1.6 * hold * heavy)
		if t > strike - 5:
			_drive = 1.0 + 0.4 * heavy
			_shift_to = Vector3(drift * 0.4, -1.4, lunge * 0.5)
		_sink_to = 2.4 * heavy
		_yaw = lerp_angle(_yaw, turn, 0.08)
		hand.reach(COCKED, 0.17)
		hand.pos += _tremble(0.16 * hold)
		_swing_free(other, Vector3(5.0 * other.side, 2.5 + 2.0 * hold, 9.5), 0.12)
		if t == tell - GLINT_FRAMES:
			main.glint(hand.pos)
	elif t <= tell:
		if t == strike:
			hand.cock()
			_lean_speed += Vector3(0.12 + 0.05 * heavy, -0.05 * side, -0.03 * side)
			main.sfx.play("swing_heavy")
		_drive = 1.6
		_sink_to = 0.0
		_lean_to = Vector3(0.94 + 0.1 * heavy, turn - 0.32 * side, -0.26 * side)
		_shift_to = Vector3(drift, -1.9 - 0.5 * heavy, lunge)
		_swing_free(other, Vector3(10.5 * other.side, -2.0, -1.5 + 2.0 * (1.0 - heavy)), 0.2)
		hand.goal = down
		var u := pow((t - strike + 1.0) / (tell - strike + 1.0), 2.0 + 0.3 * heavy)
		hand.strike(down, u)
		if heavy and rear.step < 0:
			rear.tip = 0.4
			rear.lift = 1.2 * sin(PI * 0.5 * (t - strike) / (tell - strike))
		if t < tell:
			return false
		_lean_speed += Vector3(0.05, 0, -0.03 * side) * (0.5 + 0.5 * heavy)
		_sink_speed += 0.12 + 0.18 * heavy
		_nod = 0.35 * (0.5 + 0.5 * heavy)
		_smash(hand, spot, radius, title, heavy > 0.0 or rest > 6)
	elif after < rest:
		var push := smoothstep(rest - minf(20.0, rest * 0.5), rest, after)
		_lean_to = Vector3(lerpf(1.0, 0.82, smoothstep(5.0, 20.0, after)) - 0.2 * push + 0.03 * sin(t * 0.13), turn - 0.28 * side * (1.0 - push), -0.2 * side * (1.0 - push))
		_shift_to = Vector3(drift, -1.6 - 0.4 * push, lunge)
		_sink_to = lerpf(0.5, 0.0, smoothstep(4.0, 16.0, after))
		_swing_free(other, Vector3(10.8 * other.side, -2.5, 4.5), 0.09)
		if heavy and rear.step < 0:
			rear.tip = 0.0
			rear.lift = 1.2 * maxf(1.0 - pow(after / 9.0, 2.0), 0.0)
			if after == 9:
				main.hazards.impact(rear.pos, 0.35)
		if after == rest - 1 and rest > 20:
			main.hazards.impact(spot, 0.4, Vector3.UP)
	else:
		_send_home(hand)
		return after >= rest + _tail(12)
	return false


func _spill(from: Vector3) -> void:
	if not _dire or not _fury:
		return
	for i in GOBS:
		var ahead: Vector3 = main.player.velocity * 26.0 if i == 0 else Vector3(rng.randf_range(-9.0, 9.0), 0, rng.randf_range(-7.0, 7.0))
		main.hazards.gob(from + Vector3.UP * 2.0, main.clamp_to_street(main.player.position + ahead, 1.0), GOB_TELL + 7 * i, GOB_WIDE)


func _swing_free(other: Hand, at: Vector3, gain: float) -> void:
	if other.health > 0.0 and other.numb == 0 and not other.resting and other.heat < 0.1 and other.held == 0.0:
		var goal := _torso.transform * at
		other.bring(goal + _escape(goal, SWING_ROOM), gain)


func _sweep(t: int, hand: Hand) -> bool:
	if hand.out():
		return true
	var tell := 46 if _fury else 62
	var across := 22 if _fury else 28
	var side := hand.side
	var turn := tell + across + 6
	var last := not _fury
	if _fury and t >= turn:
		t -= turn
		tell = 34 if _dire else 38
		side = -side
		last = true
	_stand = true
	if t == 0:
		_aim = Vector3(0, 0, clampf(main.player.position.z, main.area.position.y + SWEEP_HALF, main.area.end.y - SWEEP_HALF))
		var room: float = main.street.front(_aim.z) - FIST_ROOM - WALL
		_aim.x = clampf(_body.x, -room, room)
		main.hazards.warn_lane(_aim, SWEEP_HALF, -side, tell)
		main.sfx.play("groan")
	var start := _aim + Vector3((WALL if side == hand.side else 12.5) * side, FIST_LOW, 0)
	var stop := _aim + Vector3((-12.5 if side == hand.side else -WALL) * side, FIST_LOW, 0)
	var rest := tell + across + _rest(58, 40)
	var lunge := clampf(_aim.z - _body.z - 10.0, -2.0, 7.0)
	var other := hands[int(hand.side < 0.0)]
	var trail := feet[int(side > 0.0)]
	hand.resting = last and t > tell + across and t < rest
	hand.scrape = t > tell / 2 and t <= tell + across
	if hand.scrape:
		main.hazards.grind(hand.title(), hand.pos, 2.6, Build.DANGER)
	if t < tell:
		var hold := clampf((t - tell * 0.5) / (tell * 0.5), 0.0, 1.0)
		var lead := smoothstep(tell - 7, tell, t)
		hand.heat = maxf(hand.heat, float(t) / tell)
		_drive = 1.0 + 0.5 * lead
		_lean_to = Vector3(0.62 + 0.2 * lead, (0.85 + 0.12 * hold - 0.5 * lead + 0.25 * float(side != hand.side)) * side, 0.24 * side)
		_shift_to = Vector3((3.0 + 2.8 * hold - 4.4 * lead) * side, -2.0, lunge - 1.5)
		_sink_to = 0.4 * hold
		hand.bring(start + Vector3(0, 0, -3.0 * (1.0 - hold)), 0.13)
		hand.pos += _tremble(0.14 * hold)
		_swing_free(other, Vector3(7.0 * other.side, 3.5, 8.5), 0.1)
		if t == tell / 2:
			main.sfx.play("scrape")
		if t == tell - GLINT_FRAMES:
			main.glint(hand.pos)
	elif t <= tell + across:
		var part := pow(float(t - tell) / across, 1.9)
		var ahead := pow(minf(float(t - tell + 5) / across, 1.0), 1.5)
		_drive = 1.5
		_lean_to = Vector3(0.88, lerpf(0.5, -0.9, ahead) * side, -0.16 * side)
		_shift_to = Vector3(lerpf(2.6, -5.4, ahead) * side, -2.2, lunge)
		hand.pos = start.lerp(stop, part)
		_swing_free(other, Vector3(18.0 * other.side, 7.5, 0.5), 0.16)
		main.hit_box(hand.pos, Vector2(2.3, SWEEP_HALF), "Sweep of the " + hand.title())
		if _hits_column(hand.pos, 1.6):
			return false
		if main.arena.burst(hand.pos, 1.6):
			numb(hand.title())
			return true
		if t == tell:
			main.sfx.play("swing_heavy")
			main.sfx.play("scrape")
		if t % 4 == 0:
			main.hazards.rocks(Build.flat(hand.pos), 1, 0.24, 0.9)
			main.street.crush(hand.pos, 3.0)
			main.jolt(0.3)
		if t == tell + across / 2 and trail.step < 0:
			_take_step(trail, trail.pos + Vector3(-1.4 * side, 0, 1.2), 16, 1.8)
		if t == tell + across:
			_lean_speed += Vector3(0.04, -0.09 * side, -0.04 * side)
			_shift_speed.x -= 0.45 * side
			_sink_speed += 0.2
			main.crash(Build.flat(hand.pos), 1.6, "Sweep of the " + hand.title(), 0.5)
			main.hazards.impact(hand.pos, 0.8, Vector3(-side, 0.5, 0))
	elif t < rest:
		var push := smoothstep(rest - minf(18.0, (rest - tell - across) * 0.5), rest, t)
		_lean_to = Vector3(0.82 - 0.25 * push + 0.03 * sin(t * 0.13), (-0.75 + 0.4 * push) * side, 0.03 * sin(t * 0.11))
		_shift_to = Vector3((-4.5 + 2.0 * push) * side, -2.0, lunge)
		_sink_to = 0.4 * (1.0 - push)
		_swing_free(other, Vector3(7.6 * other.side, 0.0, 4.0), 0.08)
	else:
		_send_home(hand)
		return t >= rest + _tail(14)
	return false


func _hurl(t: int, fists: Array) -> bool:
	if fists.all(func(h: Hand) -> bool: return h.out()):
		main.hazards.clear(["warning"])
		return true
	var tell := 68 if _fury else 75
	var gap := tell + FOLLOW - 2
	_stand = t >= REAR
	for i: int in fists.size():
		if t >= i * gap and (t < i * gap + tell + PITCH_REST or i == fists.size() - 1):
			_throw(fists[i], t - i * gap, tell)
	return t >= tell + gap * (fists.size() - 1) + PITCH_REST


func _throw(hand: Hand, t: int, tell: int) -> void:
	var way := hand.side
	if hand.out():
		_let_go(hand)
		var lead := feet[int(way < 0.0)]
		lead.lift = move_toward(lead.lift, 0.0, 0.5)
		return
	if t == 0:
		var close: Array = main.arena.near(main.arena.cars, _body + Vector3(9.0 * way, 0, 6.0), CAR_REACH).filter(func(car: Dictionary) -> bool: return car.fuse < 0 and car.drop == 0 and car.kind != "tanker")
		hand.prey = {} if close.is_empty() else close[0]
		hand.dig = _body + Vector3(9.5 * way, 1.4, 7.0) if hand.prey.is_empty() else hand.prey.pos + Vector3.UP * 1.6
		hand.dig += _escape(hand.dig, HEAVE_ROOM)
		main.hazards.warn_circle(hand.dig, DIG_RADIUS, DIG)
		main.sfx.play("groan")
	if t < RIP:
		_swing_free(hands[int(way < 0.0)], Vector3(-9.5 * way, -3.0, 5.0), 0.12)
	if t < DIG:
		hand.face = Vector3(0.15 * way, -1.0, 0.4)
		hand.open = smoothstep(2.0, 10.0, t)
		hand.heat = maxf(hand.heat, 0.7 * float(t) / DIG)
		if t < REAR:
			_lean_to = Vector3(-0.3, 0.6 * way, 0.25 * way)
			_shift = _shift.lerp(Vector3(0.6 * way, 0.9, -2.2), 0.1)
			_shift_to = _shift
			hand.bring(_torso.transform * Vector3(9.6 * way, 15.0, -1.0), 0.3)
			return
		if t == REAR:
			hand.cock()
			_lean_speed += Vector3(0.2, -0.1 * way, 0)
			main.sfx.play("swing_heavy")
		_lean_to = Vector3(0.95, -0.25 * way, -0.3 * way)
		_shift = _shift.lerp(Vector3(2.8 * way, -2.5, 1.6), 0.25)
		_shift_to = _shift
		hand.strike(hand.dig, pow(float(t - REAR + 1) / (DIG - REAR + 1), 1.8))
		hand.goal = hand.pos
		return
	if t == DIG:
		if not hand.prey.is_empty() and Build.flat(hand.prey.pos - hand.dig).length() > DIG_RADIUS:
			hand.prey = {}
		var car: Node3D = main.arena.take_car(hand.prey)
		main.gouge(Build.flat(hand.dig), DIG_RADIUS - 0.3, "Ground slam")
		_seize(hand, WRECK if car else STONE)
		hand.held = 1.0
		hand.flight = clampi(roundi(sqrt(pow(Build.flat(main.player.position - _body).length() - 5.0, 2.0) + 40.0) / PITCH_SPEED) - 1, 3, 9)
		main.hazards.boulder(_mark(hand), tell - DIG, hand, car, 0.0 if car else STONE_SIZE, grasp.bind(hand), _mark.bind(hand), PITCH.merged({flight = hand.flight}, true))
	if t < RIP:
		var pull := pow(float(t - DIG) / (RIP - DIG), 2.0)
		hand.face = Vector3(0.15 * way, -1.0, 0.4)
		_lean_to = Vector3(0.95 - 0.45 * pull, (-0.25 + 0.3 * pull) * way, (-0.3 + 0.1 * pull) * way)
		_shift_to = Vector3(2.8 * way, -2.5 + 1.2 * pull, 1.6 - 2.4 * pull)
		hand.pos = hand.dig + Vector3(0, 1.1 * pull - 0.3, 0) + _tremble(0.1 + 0.3 * pull)
		hand.goal = hand.pos
		hand.heat = maxf(hand.heat, 0.4 + 0.4 * pull)
		if (t - DIG) % 5 == 4:
			main.strain(Build.flat(hand.dig), pull)
		return
	if t == RIP:
		main.tear(Build.flat(hand.dig))
		_lean_speed += Vector3(-0.2, 0.12 * way, 0.05 * way)
		hand.cock()
	_pitch(hand, t, tell - hand.flight)


func _mark(hand: Hand) -> Vector3:
	hand.aim = main.clamp_to_street(main.player.position + main.player.velocity * 10.0, 1.9)
	return hand.aim


func _pitch(hand: Hand, t: int, release: int) -> void:
	var whip := release - WHIP
	var loaded := whip - LOAD
	var lead := feet[int(hand.side < 0.0)]
	var rear := feet[int(hand.side > 0.0)]
	var glove := hands[int(hand.side < 0.0)]
	var way := hand.side
	var at := func(x: float, y: float, z: float) -> Vector3: return _torso.transform * Vector3(x * way, y, z)
	var shoulder: Vector3 = at.call(SHOULDER.x, SHOULDER.y, SHOULDER.z)
	var far := smoothstep(16.0, 26.0, Build.flat(hand.aim - _body).length())
	hand.heat = maxf(hand.heat, clampf(float(t - RIP) / (release - RIP), 0.6, 1.0) * float(t < release))
	_stride(lead, t, whip)
	if t < whip:
		var u := clampf(float(t - RIP + 1) / (loaded - RIP), 0.0, 1.0)
		var stretch := maxf(float(t - loaded) / LOAD, 0.0)
		_drive = 1.2
		_lean_to = Vector3(-0.34, 0.8 * way, 0.2 * way)
		_shift_to = Vector3(-0.6 * way, 0.2 - 1.2 * u, -3.8) if t < loaded else Vector3(-0.8 * way, -1.6, lerpf(-1.6, 1.0, far))
		hand.strike(at.call(12.6, 13.4, -4.4 - 1.0 * stretch), smoothstep(0.0, 1.0, u))
		hand.pos += _tremble(0.2 * stretch)
		hand.pos += _escape(hand.pos, HEAVE_ROOM)
		hand.goal = hand.pos
		hand.face = Limb.palm(_torso.basis.x, hand.pos - shoulder)
		_help(glove, at.call(-3.0, 7.0, 11.5))
	elif t <= release + FOLLOW:
		if t == whip:
			_lean_speed += Vector3(0.1, -0.12 * way, 0)
			main.sfx.play("swing_heavy")
		var after := t - release
		_drive = 1.7 if after < 0 else 1.1
		var past := smoothstep(0.0, 8.0, after)
		_lean_to = Vector3(lerpf(0.55, 0.8, far) + 0.35 * past, -0.7 * way - 0.3 * way * past, 0.3 * way)
		_shift_to = Vector3(-0.8 * way, -2.2 - 0.6 * past, lerpf(0.4, 3.8, far) + 1.6 * past)
		var next := shoulder + _plan.basis.x.rotated(_plan.basis.z, SWING * (Limb.follow(after + 1, FOLLOW) - 1.0)) * LET_GO
		if after < 0:
			if t == whip:
				var chest := _chest_ahead(_lean_to + Vector3(0, _yaw, 0), _shift_to, -after)
				_plan = Limb.arc(chest * (SHOULDER * Vector3(way, 1, 1)), hand.aim + Vector3.UP * (1.0 + PITCH.arch), Build.flat(chest.basis.z).normalized(), chest.basis.x * way, LET_GO, SLANT, 1.0, 0.3)
				hand.from = hand.pos - shoulder
				hand.power = Limb.whirl_power(_plan, hand.from, LET_GO, HAND_SPEED, WHIP)
			next = shoulder + Limb.whirl(_plan, hand.from, LET_GO, float(t - whip + 1) / WHIP, hand.power, ELBOW_TUCK)
			next += (shoulder + _plan.basis.x * LET_GO + _plan.basis.y * HAND_SPEED * (after + 1) - next) * clampf(1.0 + (after + 1) / 4.0, 0.0, 1.0)
		else:
			next = next.lerp(at.call(10.0, lerpf(8.0, 3.0, smoothstep(6.0, FOLLOW, after)), 10.5), smoothstep(1.0, 9.0, after))
			next.y = maxf(next.y, maxf(lead.leg.lower.transform.origin.y, rear.leg.lower.transform.origin.y) + 4.2)
		hand.face = Limb.palm(_plan.basis.z, next - shoulder)
		hand.pos = Vector3(next.x, maxf(next.y, FIST_LOW), next.z)
		hand.goal = hand.pos
		if after <= 0:
			_help(glove, at.call(-5.4, 1.6, 1.0))
		rear.tip = 0.6 * float(after < 1)
		if after == 0:
			hand.held = 0.0
			_nod = 0.2
			main.jolt(0.3, Build.flat(hand.aim - hand.pos).normalized())
			main.hazards.spray("drag_dust", lead.pos, 2.4, Color.WHITE, Vector3.BACK + Vector3.UP * 0.5)
		elif after == 10 and rear.step < 0:
			_take_step(rear, _stance(rear, _within(lead.pos - _stance(lead, Vector3.ZERO))), 15, 2.4)
	else:
		_let_go(hand)
		hand.goal = Vector3.INF
		_lean_to = Vector3(0.6, -0.75 * way * (1.0 - smoothstep(16.0, 40.0, t - release)), 0.18 * way)
		_shift_to = Vector3(-0.8 * way, -1.4, 3.0)
		hand.bring(at.call(9.6, 0.0, 8.5), 0.1)
	_lean_to.y += _yaw


func _chest_ahead(lean: Vector3, shift: Vector3, left: int) -> Transform3D:
	var near := pow(0.9, left)
	var part := pow(0.8, left)
	var mean := (feet[0].pos + feet[1].pos) * 0.5
	var turn := lean.lerp(_lean, part)
	return Transform3D(Basis(Vector3.UP, turn.y) * Basis(Vector3.RIGHT, turn.x) * Basis(Vector3.BACK, turn.z), mean.lerp(_body, near) + shift.lerp(_shift, part) + Vector3.UP * (HIP - _sink) + _strain)


func _help(glove: Hand, at: Vector3) -> void:
	if not glove.out() and glove.held == 0.0:
		glove.bring(at, 0.2)


func _stride(foot: Foot, t: int, plant: int) -> void:
	if t == RIP:
		foot.step = -1
		foot.from = foot.pos
		foot.to = _stance(foot, _body) + Basis(Vector3.UP, clampf(_bearing(main.player.position), -0.85, 0.85)) * Vector3(-0.9 * foot.side, 0, clampf(main.player.position.distance_to(_body) - 13.0, 2.0, STRIDE))
		foot.to += _escape(foot.to, 5.0)
		for column: Dictionary in main.arena.columns:
			var gap := Build.flat(foot.to - column.pos)
			foot.to += gap.normalized() * maxf(COLUMN_ROOM + column.size - gap.length(), 0.0)
		main.hazards.warn_circle(foot.to, 2.4, plant - RIP)
	if t > plant:
		return
	var s := float(t - RIP) / (plant - RIP)
	var up := smoothstep(0.0, 0.45, s)
	var out := pow(smoothstep(0.3, 1.0, s), 1.5)
	foot.pos = foot.from.lerp(foot.to, out) + Basis(Vector3.UP, _yaw) * Vector3(0, 0, KNEE_AHEAD * up * (1.0 - out))
	foot.yaw = lerp_angle(foot.yaw, _yaw, 0.1)
	foot.lift = KNEE_LIFT * up * (1.0 - pow(out, 2.2))
	if t == plant:
		foot.lift = 0.0
		_lean_speed += Vector3(0.03, 0, 0)
		main.jolt(0.25, Vector3.DOWN * 0.5)
		main.hazards.crater(foot.pos, 2.6)
		main.footfall(foot.pos, foot.side < 0)


func _let_go(hand: Hand) -> void:
	hand.open = 0.0
	hand.held = 0.0
	hand.face = Vector3.ZERO


func _stomp(t: int) -> bool:
	var tell := 42 if _fury else 60
	var strike := tell - STRIKE_FRAMES
	var foot := feet[0]
	_stand = true
	if t == 0:
		foot.step = -1
		foot.from = foot.pos
		var reach: Vector3 = main.player.position - foot.pos
		foot.to = foot.pos + Vector3(clampf(reach.x, -2.0, 4.0), 0, clampf(reach.z, -2.0, 6.0))
		foot.to = main.clamp_to_street(foot.to, 1.5)
		foot.to += _escape(foot.to, 4.0)
		main.hazards.warn_circle(foot.to, STOMP_RADIUS, tell)
		main.sfx.play("groan")
	var loaded := smoothstep(0.0, tell * 0.25, t)
	var after := t - tell
	for hand in hands:
		var spot := Vector3(17.6 * hand.side, 6.5 + 2.5 * hand.side, 2.5) if t < strike else Vector3(9.2 * hand.side, -1.0, 5.0)
		spot = _torso.transform * spot
		hand.bring(spot + _escape(spot, HEAVE_ROOM), 0.12 if t < strike else 0.2)
	if t < strike:
		var hold := smoothstep(tell * 0.45, strike, t)
		_foot_heat = maxf(_foot_heat, float(t) / strike)
		foot.tip = 0.4 * loaded * (1.0 - smoothstep(1.0, 3.0, foot.lift))
		foot.lift = lerpf(foot.lift, (4.5 + 0.7 * hold) * loaded, 0.13)
		foot.pos = foot.pos.lerp(foot.to, 0.08 * smoothstep(0.6, 1.6, foot.lift)) + _tremble(0.12 * hold) * Vector3(1, 0, 1)
		_lean_to = Vector3(0.12 - 0.16 * hold, 0.3 + _yaw * 0.5, -0.2 - 0.18 * loaded)
		_shift_to = Vector3(3.2, 0.0, -1.2 - 1.2 * hold)
		_sink_to = 0.6 * (1.0 - hold)
		foot.high = foot.lift
		foot.leg.bend((_shin(foot) - foot.leg.upper.transform.origin).cross(_pelvis().x), 0.12)
		if t == tell - GLINT_FRAMES:
			main.glint(foot.pos + Vector3(0, foot.lift + 0.8, 1.5))
	elif t < tell:
		if t == strike:
			main.sfx.play("swing_heavy")
			_lean_speed += Vector3(0.1, 0, 0.04)
		_drive = 1.6
		_lean_to = Vector3(0.75, 0.15, 0.1)
		_shift_to = Vector3(-1.4, -1.0, 1.8)
		_sink_to = 0.6
		foot.tip = 0.0
		foot.pos = foot.pos.lerp(foot.to, 0.5)
		foot.lift = foot.high * (1.0 - pow((t - strike + 1.0) / (STRIKE_FRAMES + 1.0), 2.2))
	elif t == tell:
		foot.pos = foot.to
		foot.lift = 0.0
		plug_open = PLUG_FRAMES
		_lean_speed += Vector3(0.12, 0, 0.05)
		_sink_speed += 0.45
		_nod = 0.3
		var grazed: bool = main.hazards.crush(foot.pos, STOMP_RADIUS)
		main.crash(foot.pos, STOMP_RADIUS, "Stomp", 0.9)
		main.hazards.ring(foot.pos)
		_spill(foot.pos)
		if grazed:
			graze(0.5)
		elif _hits_column(foot.pos, 2.0):
			return false
	else:
		_lean_to = Vector3(0.68 - 0.1 * smoothstep(20.0, 50.0, after), 0, -0.12)
		_shift_to = Vector3(-1.4, -0.5, 1.5)
		_sink_to = 0.6 * (1.0 - smoothstep(14.0, 44.0, after))
		if after == 12:
			_sink_speed += 0.22
	return after >= _rest(112, 78)


func _leap(t: int) -> bool:
	var crouch := 32 if _fury else 42
	var land := crouch + (44 if _fury else 54)
	_stand = true
	if t == 0:
		_aim = _landing_spot()
		main.hazards.warn_circle(_aim, LEAP_RADIUS, land)
		_leap_from = Vector3.ZERO
		for foot in feet:
			_leap_from += (foot.to if foot.step >= 0 else foot.pos) * 0.5
		main.hazards.warn_circle(_leap_from, TAKEOFF_RADIUS, crouch)
		main.sfx.play("groan")
	if t < crouch:
		var hold := clampf((t - 14.0) / (crouch - 14.0), 0.0, 1.0)
		_sink_to = 5.0
		_lean_to = Vector3(0.85 + 0.1 * hold, 0, 0)
		_shift_to = Vector3(0, 0, -1.4 * hold)
		for foot in feet:
			foot.tip = 0.25 * hold
		_foot_heat = maxf(_foot_heat, float(t) / crouch)
		for hand in hands:
			hand.bring(_torso.transform * (ARMS_BACK * Vector3(hand.side, 1, 1)), 0.14)
			hand.pos += _tremble(0.14 * hold)
		if t == crouch - GLINT_FRAMES:
			main.glint(_torso.transform * (NECK + Vector3(0, 2.0, 3.0)))
		if t % 8 == 0:
			main.hazards.spray("step_dust", _body + Vector3(randf_range(-6, 6), 0, 3), 2.0)
	elif t < land:
		var u := float(t - crouch + 1) / (land - crouch)
		if t == crouch:
			main.crash(_leap_from, TAKEOFF_RADIUS, "Leap", 0.5)
			_lean_speed += Vector3(-0.08, 0, 0)
			_sink_to = 0.0
		_rise = maxf(4.0 * u * (1.0 - u) * _peak(30.0), 0.01)
		_body = _leap_from.lerp(_aim, u)
		_lean_to = Vector3(-0.2 if u < 0.5 else 0.5, 0, 0)
		_carry_feet(smoothstep(0.55, 1.0, u))
		for hand in hands:
			hand.bring(_torso.transform * Vector3(9.5 * hand.side, 16.0, 1.0), 0.25)
	else:
		return _crash_down(t - land)
	return false


func _peak(high: float) -> float:
	return lerpf(high, LOW_LEAP, main._camera._over)


func _crash_down(t: int) -> bool:
	if t == 0:
		_rise = 0.0
		_lean_speed += Vector3(0.16, 0, 0)
		_sink_speed += 0.5
		_nod = 0.35
		for foot in feet:
			foot.tip = 0.0
		plug_open = PLUG_FRAMES
		main.landing(_body, LEAP_RADIUS, "Leap")
		if _hits_column(_body, LEAP_RADIUS * 0.6):
			return false
	var held := t < _rest(70, 52)
	if t == 13:
		_sink_speed -= 0.35
	elif t == 24:
		_sink_speed += 0.3
		main.hazards.impact(_body + Vector3(0, 0, 4.0), 0.6)
	for foot in feet:
		foot.lift = move_toward(foot.lift, 0.0, 0.75)
	_shift_to = Vector3.ZERO
	_sink_to = lerpf(3.6, 3.0, smoothstep(26.0, 50.0, t)) if held else 0.0
	_lean_to = Vector3(0.86 + 0.04 * sin(t * 0.14), 0.05 * sin(t * 0.09), 0) if held else Vector3(0.42, 0, 0)
	for hand in hands:
		if held:
			hand.bring(_body + Vector3(9.0 * hand.side, FIST_LOW, 5.5), 0.3)
			hand.resting = hand.health > 0.0 and t > 6
		else:
			hand.resting = false
			_send_home(hand)
	return t >= _rest(70, 52) + _tail(16)


func _within(at: Vector3, rim := RIM, span := SPAN) -> Vector3:
	var z := clampf(at.z, RANGE_Z.x, RANGE_Z.y)
	var wide := minf((_aisle(z) if z > main.street.CORNER_Z else main.street.front(z - REAR_ARM)) - span, SIDE_FAR)
	at = Vector3(clampf(at.x, -wide, wide), 0, z)
	return at if z < main.area.position.y + RIM else main.clamp_to_street(at, rim)


func _aisle(z: float) -> float:
	return lerpf(main.street.front(minf(z, main.street.CORNER_Z - 1.0) - JOINT_ROOM), main.street.plaza_front(), smoothstep(CORNER.x, CORNER.y, z))


func _landing_spot() -> Vector3:
	return _within(main.player.position - Vector3(0, 0, 1.5), LAND_RIM, LAND_SPAN)


func _perch(t: int, grip: Hand) -> bool:
	var jump := 30
	var grab := jump + 32
	var pounce := grab + (92 if _fury else 120)
	var land := pounce + 32
	var side := grip.side
	var out := Vector3(-side, 0, 0)
	var free := hands[0 if side > 0 else 1]
	if t < jump and grip.out():
		main.hazards.clear(["warning"])
		return true
	_stand = true
	if t == 0:
		_leap_from = _body
		_grip_hand = grip
		_wall = main.street.walls[side] + Vector3.UP * WALL_HEIGHT
		main.hazards.warn_circle(_leap_from, TAKEOFF_RADIUS, jump)
		main.sfx.play("groan")
	var below := Build.flat(_wall + out * WALL_GAP - _wall_side() * GRIP_SIDE)
	var ledge: Vector3 = _wall + out * (main.street.LEDGE.x - 0.3) + Vector3.UP * (main.street.LEDGE.y - WALL_HEIGHT + 0.6)
	if t < jump:
		_sink_to = 5.0
		_lean_to = Vector3(0.75, 0.5 * side, 0)
		_foot_heat = maxf(_foot_heat, float(t) / jump)
		for hand in hands:
			hand.bring(_torso.transform * (ARMS_BACK * Vector3(hand.side, 1, 1)), 0.14)
	elif t < grab:
		var u := float(t - jump + 1) / (grab - jump)
		if t == jump:
			main.crash(_leap_from, TAKEOFF_RADIUS, "Leap", 0.5)
		_body = _leap_from.lerp(below, u)
		_rise = maxf(PERCH_HIGH * u + _peak(26.0) * u * (1.0 - u), 0.01)
		_lean_to = Vector3(0.1, 0.8 * side, 0)
		_carry_feet()
		_on_wall = clampf((u - 0.3) / 0.7, 0.0, 1.0)
		_crouch = -2.0
		grip.bring(ledge, 0.1 + 0.9 * _on_wall * _on_wall)
		free.bring(_torso.transform * Vector3(12.0 * free.side, 4.0, 3.0), 0.3)
	elif t < pounce:
		if t == grab:
			if grip.out():
				_start_kneel()
				return false
			_grip = GRIP_HITS
			main.cling(ledge, out)
		var coil := smoothstep(pounce - 18.0, pounce - 2.0, float(t))
		var hold := clampf(float(t - grab - 40) / 36.0, 0.0, 1.0)
		_on_wall = 1.0
		_body = below
		_rise = PERCH_HIGH
		_crouch = lerpf(_crouch, lerpf(0.3 * sin(t * 0.09), 2.0, coil), 0.14)
		_carry_feet()
		grip.pos = ledge
		free.heat = maxf(free.heat, hold)
		var spot := Vector3(10.5 * free.side, 1.5, 4.0) if hold <= 0.0 else Vector3(10.0 * free.side, 13.0, -1.5 - 2.0 * coil)
		free.bring(_torso.transform * spot, 0.16)
		free.pos += _tremble(0.12 * hold)
		if (t - grab) % 22 == 0:
			main.hazards.rocks(ledge + Vector3.DOWN, 4, 0.22, 1.0)
			main.sfx.play("crumble")
		if t == land - 64:
			_aim = _landing_spot()
			main.hazards.warn_circle(_aim, LEAP_RADIUS, 64)
	elif t < land:
		var u := float(t - pounce + 1) / (land - pounce)
		if t == pounce:
			_grip = 0
			_leap_from = Build.flat(_torso.position)
			main.cling(ledge, out)
			main.sfx.play("roar")
		if t == land - GLINT_FRAMES:
			main.glint(free.pos)
		_on_wall = maxf(1.0 - u * 2.2, 0.0)
		_body = _leap_from.lerp(_aim, u)
		_rise = maxf(PERCH_HIGH * (1.0 - u) + _peak(40.0) * u * (1.0 - u), 0.01)
		_lean_to = Vector3(0.2 if u < 0.5 else 0.9, 0, 0)
		_yaw = lerpf(_yaw, 0.0, 0.1)
		_carry_feet(smoothstep(0.6, 1.0, u))
		for hand in hands:
			hand.bring(_torso.transform * Vector3(9.0 * hand.side, 16.0, 1.5), 0.25)
	else:
		return _crash_down(t - land)
	return false


func _off_wall() -> Vector3:
	return Vector3(-signf(_wall.x), 0, 0)


func _wall_torso() -> Transform3D:
	var root := _wall + _off_wall() * (WALL_GAP - _crouch) + Vector3.UP * (maxf(_rise - PERCH_HIGH, 0.0) * float(_grip == 0) - maxf(_crouch, 0.0))
	var gaze := Build.flat(main.player.position - root)
	var up := (Vector3.UP + _off_wall() * 0.1).normalized()
	var x := up.cross(gaze.normalized() * 0.6 - _off_wall()).normalized()
	return Transform3D(Basis(x, up, x.cross(up)), root - _wall_side() * GRIP_SIDE)


func _wall_side() -> Vector3:
	return Vector3.UP.cross(-_off_wall()) * _grip_hand.side


func _wall_stand(foot: Foot) -> Transform3D:
	var out := _off_wall()
	var near := -signf(foot.side * _wall.x)
	var toes := Vector3(0, 1.0, 0.35 * near).normalized()
	return Transform3D(Basis(out.cross(toes), out, toes), _wall + Vector3(0, -3.0 - 1.2 * near, 3.4 * near) - _wall_side() * GRIP_SIDE)


func _rake(t: int) -> bool:
	var tell := 28 if _fury else 34
	var gap := tell + RAKE_TIME + 3
	var start := 16 if _dire and _fury else 26 if _fury else 38
	var rakes := 2 if _dire and _fury else 4 if _fury else 3
	for hand in hands:
		hand.bring(_torso.transform * Vector3(12.5 * hand.side, -4.0, -1.5), 0.12)
	_heat = 1.6
	_gather.emitting = t < start + gap * (rakes - 1)
	if t == 2:
		main.sfx.play("stoke")
	if t < start:
		_lean_to = Vector3(0.0, _lean_to.y, 0)
		_shift_to = Vector3(0, -1.8, -2.5)
		return false
	_stand = true
	var i := (t - start) / gap
	var k := (t - start) % gap
	if i >= rakes:
		_lean_to = Vector3(0.7, _lean.y, 0)
		return t >= start + gap * rakes + _rest(44, 26)
	if k == 0:
		var way: Vector3 = Build.flat(main.player.position + main.player.velocity * 10.0 - _body).normalized()
		var far: float = Build.flat(main.player.position - _body).length() + 8.0
		_aims = [_body + way * 6.5, _body + way * far]
		main.hazards.warn_rake(_aims[0], _aims[1], RAKE_HALF, tell)
	var part := clampf(float(k - tell) / RAKE_TIME, 0.0, 1.0)
	_lean_to = Vector3(lerpf(0.75, 0.12, part), clampf(_bearing(_aims[1]), -0.95, 0.95), 0)
	_drive = 1.3 if k >= tell else 1.0
	_shift_to = Vector3(0, -2.2, -4.2 if k >= tell else -0.8) + _tremble(0.35 if k >= tell else 0.0)
	_sink_to = 0.3
	feet[1].tip = 0.0
	if k == tell - GLINT_FRAMES:
		main.glint(_torso.transform * (FURNACE + Vector3(0, 0, 1.0)))
	if k == tell:
		_lean_speed += Vector3(-0.16, 0, 0)
		_shift_speed.z -= 0.6
		main.hazards.beam(_aims[0], _aims[1], RAKE_TIME)
	return false


func furnace() -> Vector3:
	return _torso.transform * (FURNACE + Vector3(0, 0, 0.5))


func _tick_drop() -> void:
	_drop += 0.09
	_rise = maxf(_rise - _drop, 0.0)
	_carry_feet()
	if _rise <= 0.0:
		_drop = 0.0
		for foot in feet:
			foot.lift = 0.0
		main.crash(_body, DROP_RADIUS, "", 0.9)


func _carry_feet(reach := 0.0) -> void:
	for foot in feet:
		foot.pos = foot.pos.lerp(_stance(foot, _body), 0.3)
		foot.yaw = lerp_angle(foot.yaw, _yaw, 0.2)
		foot.lift = lerpf(foot.lift, _rise + 1.5 * (1.0 - reach), 0.3 + 0.7 * reach)
		foot.step = -1


func _tick_feet() -> void:
	var goal := _body
	if not _stand and kneel == 0 and health > 0.0:
		var ahead: float = main.player.position.z - _body.z
		var z := _body.z
		if ahead > REACH_AHEAD + 2.0 or ahead < CROWDED:
			z = clampf(-sqrt(maxf(RING * RING - _body.x * _body.x, 0.0)), main.player.position.z - REACH_AHEAD, main.player.position.z - CROWDED * 3.0)
		var x: float = main.player.position.x * 0.8 if absf(main.player.position.x - _body.x) > SIDE_ROOM else _body.x
		if absf(main.player.position.x) > SIDE_FAR:
			z = clampf(z, CORNER.y, 0.0)
		goal = _within(Vector3(x, 0, z))
	var aim := _within(_body + (goal - _body).limit_length(6.0)) if fallen == 0 else _grave.origin
	if fallen == 0:
		aim = _within(_round_columns(aim))
	var moving := false
	for foot in feet:
		if foot.step < 0:
			if not _attack.is_valid():
				foot.lift = move_toward(foot.lift, 0.0, 2.5)
			continue
		moving = true
		foot.step += 1
		var u := float(foot.step) / foot.stride
		foot.pos = foot.from.lerp(foot.to, smoothstep(0.1, 0.96, u))
		foot.lift = foot.high * (sin(PI * 0.9 * u) if u < 0.55 else 1.0 - pow((u - 0.55) / 0.45, 2.2))
		foot.tip = 0.6 * (1.0 - smoothstep(0.1, 0.4, u))
		foot.yaw = lerp_angle(foot.yaw, _yaw, 0.14)
		_lean_to += Vector3(-0.1 if foot.brakes else 0.09 * _gait, 0.2 * foot.side * sin(PI * u), 0.12 * foot.side)
		_shift_to += _pelvis().x * -0.9 * foot.side * sin(PI * u)
		if foot.step >= foot.stride:
			foot.step = -1
			foot.lift = 0.0
			_lean_speed += Vector3(0.03 if foot.brakes else 0.012, 0, -0.02 * foot.side)
			_sink_speed += 0.05 * foot.high
			main.footfall(foot.pos, foot.side < 0)
			if _dire and foot.side < 0.0 and fallen == 0:
				main.hazards.scar("scorch", foot.pos, Vector3.BACK, 2.0, Build.MOLTEN)
			if foot.brakes:
				main.hazards.impact(foot.pos, 0.5, Build.flat(foot.to - foot.from).normalized() + Vector3.UP * 0.4)
			if fallen > 0:
				main.street.crush(foot.pos, 3.0)
				main.arena.clear_path(foot.pos, foot.pos)
	_turn *= 0.8
	if not _stand:
		var goal_yaw := _facing() if fallen == 0 else _heading()
		_turn = move_toward(_turn / 0.8, clampf((goal_yaw - _yaw) * 0.06, -TURN_MOST, TURN_MOST), TURN_GAIN)
	_yaw += _turn
	_gait = move_toward(_gait, 0.0, 0.0 if moving else 0.03)
	if not moving and not _stand:
		var worst: Foot = feet[0]
		for foot in feet:
			if foot.pos.distance_to(_stance(foot, aim)) > worst.pos.distance_to(_stance(worst, aim)):
				worst = foot
		var gap := _stance(worst, aim) - worst.pos
		if gap.length() > 2.0 or absf(worst.yaw - _yaw) > 0.45:
			var far := lerpf(5.5, 9.0 if _dire else 7.5, _gait) if fallen == 0 else REEL_STEP
			var pace := DIRE_STRIDE if _dire and bleed == 0 else FURY_STRIDE if _fury else LIMP_STRIDE if bleed > 0 else STRIDE_FRAMES
			_take_step(worst, worst.pos + gap.limit_length(far), int(pace * lerpf(1.2, 1.0, _gait)))
			worst.brakes = _gait > 0.6 and gap.length() < far
			_gait = minf(_gait + 0.34, 1.0)
	_body = _body.lerp((feet[0].pos + feet[1].pos) * 0.5, 0.09)


func _take_step(foot: Foot, to: Vector3, frames: int, high := 2.9) -> void:
	foot.from = foot.pos
	foot.to = _footing(to)
	foot.step = 0
	foot.stride = frames
	foot.high = high
	foot.brakes = false
	if fallen == 0:
		main.hazards.warn_circle(foot.to, 2.4, frames, "step")


func _footing(at: Vector3) -> Vector3:
	at += _escape(at, 5.0)
	for column: Dictionary in main.arena.columns:
		var gap := Build.flat(at - column.pos)
		at += gap.normalized() * maxf(COLUMN_ROOM + column.size - gap.length(), 0.0)
	return at


func _step_in(foot: Foot, to: Vector3, frames: int) -> void:
	if _led or frames < STEP_LEAST or feet.any(func(f: Foot) -> bool: return f.step >= 0):
		return
	_led = true
	var gap := Build.flat(to - _body)
	var goal := _within(_body + gap.normalized() * clampf(gap.length() - 13.0, -4.0, 4.0))
	_take_step(foot, foot.pos + goal - _body, frames, 2.9)


func _round_columns(at: Vector3) -> Vector3:
	for column: Dictionary in main.arena.columns:
		var gap := Build.flat(at - column.pos)
		if gap.length() < BODY_ROOM:
			at = column.pos + gap.normalized() * BODY_ROOM
	return at


func _brush_columns() -> void:
	if _rise > 0.0:
		return
	var busy := _attack.is_valid() and not _attack.get_method() in CALM
	var parts := [[_torso.position, _torso.transform * (NECK * 0.7), CHEST_THICK - 1.0]]
	for foot in feet:
		parts.append([foot.leg.lower.transform.origin, foot.stand.origin, LEG_THICK - 1.2])
		if foot.pos.y + foot.lift < 2.0:
			main.arena.nudge(foot.pos, 1.8)
	for hand in hands:
		if busy and hand.health > 0.0:
			parts.append([hand.arm.lower.transform.origin, hand.pos, ARM_THICK - 1.2])
		if hand.pos.y < 3.5 and hand.health > 0.0 and not hand.prey in main.arena.cars:
			main.arena.nudge(hand.pos, 1.2)
	for part: Array in parts:
		for column: Dictionary in main.arena.touched(part[0], part[1], part[2]):
			if not busy:
				main.arena.shake(column.pos, 0.1)
			elif Build.flat(column.pos - main.player.position).length() < LURED:
				_hits_column(column.pos, 0.1)
				return


func _tick_kneel() -> void:
	kneel -= 1
	var down := kneel > RISE_FRAMES
	_stand = true
	_shift_to = Vector3.ZERO
	_sink_to = 3.5 if down and _rise <= 0.0 else 0.0
	_lean_to = Vector3(0.85 + 0.03 * sin(_clock * 0.15), 0.1, 0.08) if down else Vector3(0.3, 0, 0)
	for hand in hands:
		hand.resting = down
		if down:
			hand.bring(_body + Basis(Vector3.UP, _yaw) * Vector3(10.8 * hand.side, FIST_LOW, 5.5), 0.18)
		else:
			_send_home(hand)


func _tick_doomed() -> void:
	_stand = true
	_sink_to = 5.0
	_lean_to = Vector3(0.72 + 0.04 * sin(_clock * 0.07), 0.1 * sin(_clock * 0.03), 0.1)
	var breath := sin(_clock * 0.07)
	hands[0].bring(ankle() + Vector3(-4.2, 0.2, 1.6), 0.06)
	hands[1].bring(main.player.position + Vector3(7.5, 5.0 + 0.4 * breath, -8.0), 0.025)
	hands[1].pos += _tremble(0.03)


func _tick_fall() -> void:
	fallen += 1
	if fallen == 1:
		_grave = _lying_spot()
		main.arena.drop_columns(_body, _body, FALL_ROOM)
		for line: Array in LIE_LINES:
			main.arena.drop_columns(_grave * line[0], _grave * line[1])
	_reach_out = lerpf(34.0, 0.0, minf(fallen / float(TOPPLE - 30), 1.0))
	if fallen >= BUCKLE:
		_collapse()
		return
	_stand = fallen < 12 or fallen > BUCKLE - 24
	var tall := smoothstep(90.0, BUCKLE - 10.0, fallen)
	var sway := sin(fallen * 0.085)
	_sink_to = lerpf(1.5, -2.0, tall)
	_shift_to = _grave.basis * Vector3(0, 0, lerpf(-2.0, 0.0, tall))
	_lean_to = Vector3(lerpf(-0.3, -0.12, tall), _heading() + 0.12 * sway, 0.14 * sway * (1.0 - 0.6 * tall))
	for hand in hands:
		var flail := Vector3(13.0 * hand.side, 8.5 + 3.0 * hand.side + 3.0 * sin(fallen * 0.1 + hand.side * 1.3), 4.5)
		hand.bring(_torso.transform * flail.lerp(Vector3(9.0 * hand.side, -3.0, 5.0), tall), 0.09)


func _collapse() -> void:
	if fallen == BUCKLE:
		_hips = _grave.affine_inverse() * (_body + _shift + Vector3(0, HIP - _sink, 0))
		_tilt = _lean
		for foot in feet:
			foot.from = foot.pos
		main.sfx.play("groan")
	var fold := pow(clampf((fallen - BUCKLE) / float(KNEES - BUCKLE), 0.0, 1.0), 2.0)
	var held := maxf(fallen - KNEES, 0.0)
	var tip := pow(clampf((fallen - TOPPLE) / float(THUD - TOPPLE), 0.0, 1.0), 2.4)
	var bounce := maxf(fallen - THUD, 0.0)
	var jolted := held / 11.0 * exp(1.0 - held / 11.0)
	var heave := smoothstep(26.0, 66.0, held) * (1.0 - tip)
	var knee := KNEE_Z - KNEE_SLIDE * tip
	var thigh := lerpf(-0.5 - 0.16 * jolted + 0.14 * heave, 1.31, tip)
	var kneeling := Vector3(0, KNEE_FLOOR - HIP_JOINT.y + LEG[0] * cos(thigh), knee + LEG[0] * sin(thigh))
	var hips := _hips.lerp(kneeling, fold)
	var pitch := lerpf(0.22 + 0.5 * jolted - 0.16 * heave, 1.47, pow(tip, 0.8)) - 0.06 * exp(-bounce / 8.0) * sin(bounce * 0.45)
	_yaw = lerp_angle(_yaw, _heading(), 0.1)
	_sink = HIP - hips.y
	_shift = _grave * Vector3(hips.x, 0, hips.z) - _body
	_lean = Vector3(lerpf(_tilt.x, pitch, fold), lerp_angle(_tilt.y, _heading(), fold), lerpf(_tilt.z, 0.05 - 0.1 * heave + 0.1 * tip, fold))
	_lean_to = _lean
	_lean_speed = Vector3.ZERO
	_sink_speed = 0.0
	_shift_speed = Vector3.ZERO
	_sink_to = _sink
	_shift_to = _shift
	for foot in feet:
		foot.pos = foot.from.lerp(_grave * Vector3((3.0 + 0.8 * tip) * foot.side, 0, knee - SHIN_BACK), fold)
		foot.yaw = lerp_angle(foot.yaw, _heading(), 0.1)
		foot.heel = TOE_ROLL * fold
		foot.lift = 1.1 * fold
	var limp := Vector3(-8.2, FIST_LOW, knee + 1.5).lerp(Vector3(-10.0, FIST_LOW, 10.5), tip)
	var plea := Vector3(8.2, FIST_LOW, knee + 1.5).lerp(Vector3(4.5, 11.0, knee + 11.0), heave).lerp(Vector3(8.5, FIST_LOW, 28.0), tip)
	hands[0].bring(_grave * limp, 0.02 + 0.16 * fold)
	hands[1].bring(_grave * plea, 0.02 + 0.16 * fold)
	hands[1].pos += _tremble(0.04 * heave)
	hands[0].open = LIMP * smoothstep(TOPPLE, THUD, fallen)
	hands[1].open = smoothstep(KNEES + 16.0, KNEES + 56.0, fallen) * lerpf(1.0, LIMP, tip)
	if fallen == KNEES:
		main.arena.clear_path(_grave * Vector3(-9, 0, knee), _grave * Vector3(9, 0, knee))
		_strike_road(knee, 6.0, 0.9)
		main.sfx.play("land")
	elif fallen == TOPPLE:
		main.sfx.play("last")
	elif fallen == THUD:
		for line: Array in LIE_LINES:
			main.arena.clear_path(_grave * line[0], _grave * line[1])
		main.landing(_grave * Vector3(0, 0, 17), 8.0, "")
		main.street.crush(_grave * Vector3(0, 0, 14), 13.0)
	elif fallen == THUD + 7:
		_strike_road(24.0, 4.0, 0.5)


func _strike_road(ahead: float, radius: float, power: float) -> void:
	var at := _grave * Vector3(0, 0, ahead)
	main.crash(at, radius, "", power, false)
	main.street.crush(at, radius + 3.0)
	main.hazards.spray("dust_ring", at, radius)


func _heading() -> float:
	return _grave.basis.get_euler().y


func _lying_spot() -> Transform3D:
	var hero: Vector3 = main.player.position
	var best := INF
	var spot := Transform3D(Basis(Vector3.UP, _yaw), _body)
	for x in range(-6, 7, 2):
		for z in range(-3, -61, -2):
			var at := Vector3(x, 0, z)
			var gap := hero - at
			var way := Basis(Vector3.UP, atan2(gap.x, gap.z))
			var cost := at.distance_to(_body)
			if gap.z > 0.0 and gap.length() > HERO_GAP and cost < best and _lies_free(Transform3D(way, at)):
				best = cost
				spot = Transform3D(way, at)
	return spot


func _lies_free(lying: Transform3D) -> bool:
	return LIE_SPOTS.all(func(part: Vector3) -> bool:
		return [-1.0, 1.0].all(func(side: float) -> bool:
			var at := lying * (part * Vector3(side, 1, 1))
			return absf(at.x) < main.street.front(at.z) - LIE_ROOM))


func _start_kneel(frames := KNEEL_FRAMES) -> void:
	stagger = 0.0
	_grip = 0
	kneel = frames
	plug_open = frames - RISE_FRAMES
	_stop()
	_pause = 30
	_lean_speed += Vector3(0.1, 0.05, 0.05)
	main.hazards.clear(["warning", "step"])
	main.felled(ankle())


func _fall() -> void:
	_stop()
	kneel = 0
	bleed = 0
	plug_open = 0
	main.hazards.clear_all()
	main.last_stand(ankle())


func _stop() -> void:
	_attack = Callable()
	_grip = 0
	_gather.emitting = false
	_reach_out = 60.0
	for hand in hands:
		hand.goal = Vector3.INF
		hand.resting = false
		hand.scrape = false
		hand.blow = []
		_let_go(hand)
	for foot in feet:
		foot.tip = 0.0
		if _rise <= 0.0:
			foot.step = -1


func _break_hand(hand: Hand) -> void:
	hand.resting = false
	hand.scrape = false
	hand.heat = 0.0
	_let_go(hand)
	hand.fist.visible = false
	_lean_speed += Vector3(-0.12, 0.12 * hand.side, 0)
	if hand in _attack.get_bound_arguments():
		main.hazards.clear(["warning"])
	main.part_broken(hand.pos)


func _ready_hands() -> Array:
	return hands.filter(func(h: Hand) -> bool: return not h.out())


func _hand_home(hand: Hand) -> Vector3:
	var swing := sin(_clock * 0.045 + hand.side) * 0.5 + feet[0 if hand.side > 0 else 1].lift * 0.9
	return _torso.transform * Vector3(8.3 * hand.side, -5.0, 3.4 + swing)


func _send_home(hand: Hand) -> void:
	if hand.numb > 0:
		var drag := _body + Basis(Vector3.UP, _yaw) * Vector3(9.5 * hand.side, 0, 4.0)
		hand.bring(Vector3(drag.x, FIST_LOW + _rise, drag.z), 0.09)
		return
	hand.bring(_hand_home(hand), 0.12)


func _stance(foot: Foot, body: Vector3) -> Vector3:
	if fallen > 0:
		return body + _grave.basis * Vector3(3.4 * foot.side, 0, -0.6 * foot.side)
	return body + Basis(Vector3.UP, _yaw) * Vector3(4.3 * foot.side, 0, 2.0 if foot.side < 0 else -1.8)


func weak_spot() -> Vector3:
	return ankle()


func aims() -> bool:
	return true


func execute() -> void:
	main.loose()


func ankle() -> Vector3:
	return feet[0].stand * (Vector3(0.95, 2.35, 1.15) * FOOT_BULK)


func _copy(part: Node3D) -> Node3D:
	var node: Node3D = part.duplicate()
	add_child(node)
	return node


func _pose() -> void:
	var life := 1.0 - smoothstep(TOPPLE - 50.0, TOPPLE - 12.0, fallen)
	_lungs += lerpf(0.05, 0.11, _dread)
	var breath := sin(_lungs) * lerpf(0.16, 0.34, _dread) * (1.0 - _still) * (1.0 - smoothstep(0.0, 60.0, fallen))
	var hips := _body + _shift + Vector3(0, HIP + breath - _sink + _rise, 0)
	if fallen == 0:
		hips.y = maxf(hips.y, CROUCH_LOW + _rise)
	hips.x += (feet[1].lift - feet[0].lift) * 0.25 if _rise <= 0.0 else 0.0
	var mix := smoothstep(0.0, 1.0, _on_wall)
	var torso := Transform3D(Basis(Vector3.UP, _lean.y) * Basis(Vector3.RIGHT, _lean.x) * Basis(Vector3.BACK, _lean.z), hips)
	for foot in feet:
		foot.stand = Transform3D(Basis(Vector3.UP, foot.yaw) * Basis(Vector3.RIGHT, clampf(foot.lift * 0.06, 0.0, 0.4)), foot.pos + Vector3(0, foot.lift, 0))
		if mix > 0.0:
			foot.stand = foot.stand.interpolate_with(_wall_stand(foot), mix)
		var lift := Basis(Vector3.RIGHT, foot.heel)
		foot.stand = foot.stand * Transform3D(lift, TOE_PIVOT - lift * TOE_PIVOT)
	if mix > 0.0:
		torso = torso.interpolate_with(_wall_torso(), mix)
	_torso.transform = _balance(torso)
	var gaze: Vector3 = _torso.transform.affine_inverse() * (main.player.position + Vector3(0, 1.5, 0)) - NECK
	if _still > 0.5:
		_head.rotation = _head.rotation.lerp(Vector3(0.06, 0, 0), 0.1)
	elif fallen >= THUD:
		_head.rotation = _head.rotation.lerp(Vector3(0.5, 0.75, 0.1), 0.16)
	elif fallen > 0 and fallen < 70:
		_head.rotation = _head.rotation.lerp(Vector3(0.25, 0.15, 0.25), 0.12)
	elif life < 1.0 or fallen > BUCKLE and fallen < KNEES + 24:
		_head.rotation = _head.rotation.lerp(Vector3(0.5, 0.1, 0.1), 0.09)
	else:
		_head.rotation = _head.rotation.lerp(Vector3(clampf(atan2(-gaze.y, maxf(gaze.z, 1.0)), -0.5, 0.45) + _nod, clampf(atan2(gaze.x, maxf(gaze.z, 1.0)), -0.8, 0.8), 0), HEAD_TURN)
	_furnace.scale = Vector3.ONE * BULK * (1.0 + 0.2 * _heat + 0.16 * _dread + 0.03 * sin(_clock * 0.25))
	var strong := _enraged and bleed == 0 and _cold == 0 and health > 0.0
	_power = move_toward(_power, 1.0 if strong or health <= 0.0 else 0.0 if _cold > 0 else 0.3 if _enraged else 0.0, 0.03)
	_ichor.set_shader_parameter("power", _power)
	_weak = move_toward(_weak, 1.0 if health > 0.0 and (bleed > 0 or _cold > 0) else 0.0, 1.0 / 60.0)
	_vapor.emitting = _cold > 0
	_bronze.set_shader_parameter("fury", _power)
	_bronze.set_shader_parameter("weak", _weak)
	_bronze.set_shader_parameter("still", smoothstep(0.0, 1.0, _still))
	_grate.rotation.x = lerpf(_grate.rotation.x, 1.15 * float(_doing("_wake") and _t > WAKE.horn - 8 and _t < WAKE.shut), 0.3)
	if bleed > 0 or _cold > 0:
		_bronze.set_shader_parameter("wound", ankle() if bleed > 0 else _torso.transform * FURNACE)
	main.mood(_power, _dread)
	_ichor.set_shader_parameter("reach", _reach_out * float(_still < 0.9))
	for paint: ShaderMaterial in [_ichor, _bronze]:
		paint.set_shader_parameter("heart", ankle() if health <= 0.0 else _torso.transform * FURNACE)
		paint.set_shader_parameter("span", 2.0 if health <= 0.0 else 4.0)
	_head.get_node("HeadGlow").material_override.albedo_color = Color.WHITE * maxf(1.7 * life * _spark, 0.03)
	_furnace.get_node("FurnaceGlow").material_override.albedo_color = Color.WHITE * maxf(1.7 * life * _spark, 0.03)
	_aura.emitting = strong
	_gush.visible = _still < 0.5
	_gush.amount_ratio = 1.0 if bleed > 0 or health <= 0.0 else 0.4
	_gush.emitting = bleed > 0 or _doing("_despair") or _dire or doomed() or fallen > 0 and fallen < KNEES
	var waits := _dire and health > 0.0 and bleed == 0
	_keres.swarm(_body + Vector3(0, 11.0 + _rise, 0) if waits else ankle(), bleed > 0, doomed(), waits)
	_grip_halo.visible = clinging()
	if clinging():
		_grip_halo.position = _grip_hand.pos
		_grip_halo.scale = Vector3.ONE * (1.0 + 0.12 * sin(_clock * 0.3))
	_gash.visible = bleed > 0 or doomed() or fallen > 0 and fallen < KNEES or _doing("_despair")
	_gash.transform = Transform3D((feet[0].stand.basis * Basis(Vector3.UP, 0.3)).scaled(Vector3.ONE * (1.0 + 0.12 * sin(_clock * 0.2))), feet[0].stand * (Vector3(0.95, 2.35, 1.5) * FOOT_BULK))
	for smoke in _smoke:
		smoke.emitting = _spark > 0.5
		smoke.amount_ratio = 1.0 if strong or _heat > 0.5 else 0.4
	for hand in hands:
		_lay_arm(hand)
		_close_fingers(hand)
		hand.blaze.albedo_color.a = 0.45 * hand.heat * hand.heat
		hand.glow.light_energy = 7.0 * hand.heat * hand.heat
		hand.glow.visible = hand.heat > 0.0
		hand.embers.emitting = hand.heat > 0.25 and not hand.scrape
		for stream in hand.streams:
			stream.emitting = hand.scrape
		hand.smoke.emitting = hand.numb > 0 and hand.health > 0.0
		for skin: Node in [hand.fist.get_node("FistSkin"), hand.arm.lower.get_node("ForearmSkin")]:
			skin.set_instance_shader_parameter("hurt", smoothstep(0.75, 0.0, hand.health / FIST_HEALTH))
		for part: Node3D in [hand.fist] + hand.digits.values():
			_shine(part, _lit.has(hand.title()), _char if hand.numb > 0 else hand.blaze if hand.heat > 0.02 else null)
	for foot in feet:
		var knee := _knee(foot)
		if mix > 0.0:
			var along := (_torso.basis.x * foot.side + _torso.basis.z * 0.6).slide(_off_wall()).normalized()
			var frog := along * 0.7 + Vector3.UP
			knee = knee.lerp(frog, mix)
		if fallen >= BUCKLE:
			knee = _grave.basis * Vector3(0.1 * foot.side, -1.0, 1.0)
		var hip := _torso.position + _hip(foot)
		knee = foot.leg.keep_off(hip, _shin(foot), knee, _free_knee.bind(hands[int(foot.side > 0.0)]))
		foot.leg.pose(hip, _shin(foot), knee, _pelvis().x, lerpf(KNEE_SPREAD, FROG_SPREAD, mix), KNEE_FLOOR)
		var shin := foot.stand.basis.orthonormalized().inverse() * (foot.leg.lower.transform.origin - _shin(foot))
		var tilt := maxf(atan2(shin.z, shin.y) - ANKLE_UP, foot.tip - foot.heel if foot.tip > 0.0 else -INF) if mix == 0.0 else -HEEL_MAX
		if fallen < BUCKLE:
			foot.heel = clampf(foot.heel + tilt * 0.3, 0.0, HEEL_MAX)
		foot.sole.transform = foot.stand.scaled_local(Vector3.ONE * FOOT_BULK)
		_shine(foot.sole, _lit.has(foot.title()), _foot_blaze if _foot_heat > 0.02 and (foot.side < 0 or _last == "leap") else null)
	_foot_blaze.albedo_color.a = 0.45 * _foot_heat * _foot_heat
	_shine(_torso, _lit.has("body"))
	_plug.position = ankle()
	_plug.visible = plug_open > 0 or doomed()
	_plug_halo.scale = Vector3.ONE * (1.0 + 0.2 * sin(_clock * 0.35))


func _late(hand: Hand) -> Vector3:
	if bleed == 0 and _cold == 0 or hand.goal != Vector3.INF:
		hand.trail = [hand.pos, hand.pos]
	var mean := (hand.pos + hand.trail[0] + hand.trail[1]) / 3.0
	hand.trail = [hand.pos, hand.trail[0]]
	return mean - hand.pos


func _lay_arm(hand: Hand) -> void:
	var root := Transform3D(_torso.basis * Basis.from_scale(Vector3(hand.side, 1, 1)), _torso.transform * (SHOULDER * Vector3(hand.side, 1, 1)))
	if hand.goal == Vector3.INF and not hand.scrape and not hand.resting and not _hangs(hand) and fallen == 0:
		var carried := (root * hand.root.affine_inverse() * hand.pos - hand.pos) * CARRY
		hand.pos += carried
		hand.was += carried
	hand.root = root
	_place_hand(hand)
	var at := hand.pos + _late(hand)
	var shoulder := hand.root.origin + hand.arm.missing(hand.root.origin, at).limit_length(SHOULDER_SLIDE)
	var reach := (hand.root.basis.inverse() * (at - shoulder)).normalized()
	var bow := (hand.root.basis.inverse() * hand.arm.keep_off(shoulder, at, _elbow(hand), _free_elbow)).slide(reach).normalized()
	hand.bow = (Quaternion(hand.last, reach) * hand.bow).slide(reach).normalized()
	hand.last = reach
	hand.bow = hand.bow.slerp(bow, minf(BOW_TURN / maxf(hand.bow.angle_to(bow), 0.001), 1.0)).normalized()
	hand.arm.lay(shoulder, at, hand.root.basis * hand.bow, KNEE_FLOOR if fallen > TOPPLE else -INF)
	var way := hand.arm.lower.basis.y.normalized()
	var ridge := -hand.arm.heading().slide(way).normalized()
	var out := ridge.cross(way) * hand.side
	var turn := PALM
	if hand.face != Vector3.ZERO:
		turn = clampf(wrapf(atan2(-hand.face.dot(ridge), -hand.face.dot(out)), -PI * 0.75, PI * 1.25), PALM_IN, PALM_DOWN)
	hand.roll = lerpf(hand.roll, turn, 0.25)
	hand.fist.transform = Transform3D(_aim_basis(way, out * cos(hand.roll) + ridge * sin(hand.roll)) * Basis.from_scale(Vector3(hand.side, 1, 1) * HAND_BULK), at)


func _place_hand(hand: Hand) -> void:
	var driven := hand.goal != Vector3.INF or hand.scrape or hand.resting and kneel == 0 and fallen == 0
	hand.follow()
	if _hangs(hand):
		hand.speed = hand.pos - hand.was
		hand.was = hand.pos
		return
	if not driven:
		if fallen == 0:
			hand.pos = hand.pos.lerp(_reachable(hand, INF, _obstacles(hand)), 0.5)
		hand.pos = _reachable(hand, REACH + (SHOULDER_SLIDE if hand.numb > 0 else 0.0), CHEST)
	hand.speed = hand.pos - hand.was if driven else _start_slowly(hand.pos - hand.was, hand.speed, HAND_START if fallen == 0 else LIMP_START)
	hand.pos = hand.was + hand.speed
	if fallen == 0 and (not driven or not hand.blow.is_empty() and hand.blow[1] < SWUNG):
		hand.pos += _escape(hand.arm.joint(hand.root.origin, hand.pos, _elbow(hand)), FREE_ROOM)
	hand.pos = _reachable(hand, REACH + SHOULDER_SLIDE, CHEST)
	hand.pos += _escape(hand.pos, FIST_ROOM)
	hand.pos.y = maxf(hand.pos.y, FIST_LOW)
	hand.was = hand.pos


func _reachable(hand: Hand, far: float, parts: Array) -> Vector3:
	return hand.root * Shoulder.inside(Shoulder.clear(hand.root.affine_inverse() * hand.pos, hand.arm, parts), far)


func _start_slowly(step: Vector3, speed: Vector3, gain: float) -> Vector3:
	var along := speed.dot(step.normalized())
	return step.limit_length(maxf(along, 0.0) + gain * (TURN_BACK if along < 0.0 else 1.0))


func _balance(torso: Transform3D) -> Transform3D:
	if fallen >= BUCKLE:
		_strain *= 0.9
		torso.origin += _strain
		return torso
	var rest := torso.origin
	for i in 4:
		for hand in hands:
			if hand.health > 0.0:
				var shoulder := torso * (SHOULDER * Vector3(hand.side, 1, 1))
				var short := hand.arm.missing(shoulder, hand.goal if hand.goal != Vector3.INF else hand.pos)
				torso.origin += (short - short.limit_length(SHOULDER_SLIDE)) * 0.6
		for foot in feet:
			torso.origin += _over_knee(torso, foot)
			torso.origin += foot.leg.missing(torso.origin + _hip(foot), _shin(foot))
	var chest := _aisle(torso.origin.z + LEAN_BACK) - CHEST_ROOM
	torso.origin.x = clampf(torso.origin.x, -chest, chest)
	var pull := (torso.origin - rest).limit_length(LEAN_FAR)
	pull.y = maxf(pull.y, minf(HIP_LOW - rest.y, 0.0))
	_strain_speed = _start_slowly((pull - _strain) * (1.0 if fallen == 0 else 0.15), _strain_speed, LEAN_START)
	_strain += _strain_speed
	torso.origin = rest + _strain
	return torso


func _over_knee(torso: Transform3D, foot: Foot) -> Vector3:
	if _on_wall > 0.0:
		return Vector3.ZERO
	var hip := torso.origin + _hip(foot)
	var knee := foot.leg.joint(hip, _shin(foot), _knee(foot))
	var shoulder := torso * (SHOULDER * Vector3(foot.side, 1, 1))
	var deep := 0.0
	for bone: Array in [[hip, knee], [knee, _shin(foot)]]:
		deep = maxf(deep, SHOULDER_ROOM - shoulder.distance_to(Geometry3D.get_closest_point_to_segment(shoulder, bone[0], bone[1])))
	return Vector3.UP * deep * 0.5


func _knee(foot: Foot) -> Vector3:
	return foot.stand.basis * Vector3(0.3 * foot.side, 0.25, 1.0) + Vector3.UP


func _obstacles(hand: Hand) -> Array:
	var parts := []
	for foot in feet:
		var knee := foot.leg.lower.transform.origin
		parts.append_array([[foot.leg.upper.transform.origin, knee, LEG_THICK], [knee, foot.stand.origin, LEG_THICK]])
	for column: Dictionary in main.arena.columns:
		if column.pos.distance_to(_body) < COLUMN_NEAR:
			parts.append([column.pos, column.pos + Vector3.UP * main.arena.COLUMN_TALL, main.arena.COLUMN_SIZE])
	var own := hand.root.affine_inverse()
	return parts.map(func(part: Array) -> Array: return [own * part[0], own * part[1], part[2]])


func _escape(joint: Vector3, room: float) -> Vector3:
	var out: float = absf(joint.x) + room - main.street.plaza_front()
	if out > 0.0:
		return Vector3(-signf(joint.x) * out, 0, 0)
	var deep: float = absf(joint.x) + room - minf(main.street.front(joint.z), main.street.front(joint.z - room))
	var back: float = main.street.CORNER_Z + room - joint.z
	if deep <= 0.0 or back <= 0.0:
		return Vector3.ZERO
	return Vector3(-signf(joint.x) * deep, 0, 0) if deep < back else Vector3(0, 0, back)


func _hangs(hand: Hand) -> bool:
	return hand == _grip_hand and _on_wall > 0.5 and kneel == 0


func _hip(foot: Foot) -> Vector3:
	return _pelvis() * (HIP_JOINT * Vector3(foot.side, 1, 1))


func _pelvis() -> Basis:
	var ground := Basis(Vector3.UP, lerp_angle(_yaw, _lean.y, 0.4))
	if _on_wall <= 0.0:
		return ground
	return ground.slerp(Basis.looking_at(_off_wall(), Vector3.UP + _off_wall() * 0.3), smoothstep(0.0, 1.0, _on_wall))


func _shin(foot: Foot) -> Vector3:
	return foot.stand * Vector3(0, 2.1, -0.3)


func _elbow(hand: Hand) -> Vector3:
	var own := hand.root.affine_inverse() * hand.pos
	var way := hand.root.basis * Shoulder.elbow(own) + hand.root.basis.x * smoothstep(7.0, 3.0, hand.pos.y)
	if hand == _grip_hand and _on_wall > 0.0:
		way = way.lerp(_off_wall() + Vector3.DOWN * 0.3, 0.5 * smoothstep(0.0, 0.5, _on_wall))
	if fallen > TOPPLE:
		way = way.lerp(hand.root.basis.x + Vector3.UP * lerpf(0.2, -1.5, smoothstep(THUD - 20.0, THUD, fallen)), smoothstep(TOPPLE, TOPPLE + 20.0, fallen))
	return way


func _free_knee(joint: Vector3, hand: Hand) -> Vector3:
	var push := _escape(joint, JOINT_ROOM)
	if hand.health <= 0.0 or fallen > 0:
		return push
	var elbow := hand.arm.lower.position
	for bone: Array in [[hand.arm.upper.position, elbow], [elbow, hand.pos]]:
		var gap := joint - Geometry3D.get_closest_point_to_segment(joint, bone[0], bone[1])
		push += gap.normalized() * maxf(KNEE_ROOM - gap.length(), 0.0)
	return push


func _free_elbow(joint: Vector3) -> Vector3:
	return _escape(joint, JOINT_ROOM) + Vector3.UP * maxf(ELBOW_LOW - joint.y, 0.0)


func _aim_basis(way: Vector3, up: Vector3) -> Basis:
	var x := up.cross(way).normalized()
	return Basis(x, way.cross(x), way)


func _make_blaze() -> StandardMaterial3D:
	return Build.paint(Color(2.4, 0.9, 0.15, 0.99), true)


func _stream(title: String, parent: Node3D, spot: Vector3, size: float, tint := Color.WHITE) -> GPUParticles3D:
	var node := Particles.make(title, size, tint)
	node.emitting = false
	node.position = spot
	parent.add_child(node)
	return node


func _shine(part: Node3D, lit: bool, blaze: Material = null) -> void:
	for mesh in part.get_children():
		if mesh is MeshInstance3D:
			mesh.material_overlay = null if mesh.name.ends_with("Line") else _glare if lit else blaze if blaze == _char else null
			mesh.set_instance_shader_parameter("heat", (blaze as StandardMaterial3D).albedo_color.a if blaze and blaze != _char else 0.0)
