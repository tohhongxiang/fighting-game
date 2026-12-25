extends "res://boss.gd"

const Particles = preload("res://particles.gd")
const Keres = preload("res://keres.gd")
const Limb = preload("res://limb.gd")
const Grip = preload("res://grip.gd")

const MAX_HEALTH := 2800.0
const FIST_HEALTH := 150.0
const MAX_STAGGER := 100.0
const HIP := 11.6
const WALL_GAP := 11.0
const ARM := [6.6, 7.0]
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
const PITCH := {flight = 11, arch = 1.0, glint = 20, size = 0.92, full = 1.25, lock = 24, hard = true}
const WHIP := 7
const LOAD := 4
const SLANT := 0.2
const OUTWARD := 0.9
const HEAVE_ROOM := 5.0
const THROW_LEAST := 15.0
const THROW_ASIDE := 0.9
const STONE_SIZE := 3.8
const FOLLOW := 22
const LET_GO := 11.5
const PITCH_REST := 34
const STRIDE := 6.0
const KNEE_LIFT := 5.0
const KNEE_AHEAD := 3.2
const REACH_AHEAD := 15.0
const CROWDED := 3.0
const SIDE_ROOM := 3.5
const SHOULDER_SLIDE := 1.7
const HIP_JOINT := Vector3(2.2, -0.6, 0)
const RANGE_X := 9.5
const LAND_X := 12.5
const PLAZA_X := 25.0
const CORNER := Vector2(-5.5, -3.0)
const CHEST_ROOM := 9.5
const FIST_ROOM := 2.0
const FIST_LOW := 2.3
const CAR_REACH := 5.0
const RAISE_ROOM := 10.0
const ELBOW_ROOM := 2.2
const FOLD_REACH := 6.0
const HAND_START := 0.8
const LIMP_START := 0.25
const ARM_THICK := 2.0
const LEG_THICK := 2.1
const CHEST_THICK := 4.1
const HEAD_THICK := 2.8
const LEAN_START := 0.3
const LEAN_FAR := 6.0
const HIP_LOW := 6.5
const LEAN_BACK := 2.5
const HEAD_TURN := 0.2
const JOINT_ROOM := 4.0
const PERCH := Vector3(13.0, 7.0, 0)
const WALL_HEIGHT := 14.5
const GRIP_SIDE := 5.0
const KNEE_FLOOR := 1.9
const KNEE_SPREAD := 1.2
const FROG_SPREAD := 1.6
const ANKLE_UP := 0.8
const HEEL_MAX := 1.2
const TOE_PIVOT := Vector3(0, 0, 2.6 * FOOT_BULK)
const ELBOW_SPREAD := 1.75
const WIND := 0.75
const FIST_UP := Vector3(0, 1, 0.3)
const GRIP_HITS := 3
const NUMB_FRAMES := 480
const COLD_FRAMES := 420
const RANGE_Z := Vector2(-36, 1)
const STRIDE_FRAMES := 21
const LIMP_STRIDE := 30
const FURY_STRIDE := 18
const FURY_SLAM := 5.7
const SLAM_RADIUS := 4.9
const SWEEP_HALF := 2.7
const LEAP_RADIUS := 8.4
const BARRAGE_RADIUS := 4.0
const STOMP_RADIUS := 5.8
const TAKEOFF_RADIUS := 4.4
const DROP_RADIUS := 1.5
const STRIKE_FRAMES := 6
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
const CALM := ["_roar", "_reel", "_recoil", "_hurl"]
const LURED := 8.0
const COLUMN_ROOM := 3.4
const BODY_ROOM := 10.0
const FALL_ROOM := 11.0
const BRUSH_EVERY := 3
const DRAIN := 0.2
const RAKE_HALF := 1.9
const RAKE_TIME := 13
const WALL := 15.5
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
	var roll := Vector3.UP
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
	var hoist := 0.0
	var hold := STONE
	var face := Vector3.ZERO
	var aim := Vector3.ZERO
	var dig := Vector3.ZERO

	func out() -> bool:
		return health <= 0.0 or numb > 0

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
	var leg: Limb
	var yaw := 0.0
	var stand := Transform3D.IDENTITY
	var sole: Node3D
	var heel := 0.0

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
var _heat := 0.0
var _glare := Build.paint(Color(1.0, 0.95, 0.8, 0.42), true)
var _foot_heat := 0.0
var _drop := 0.0
var _foot_blaze: StandardMaterial3D
var _gather: GPUParticles3D
var _smoke: Array[GPUParticles3D] = []
var _torso: Node3D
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
var _wind := 0.0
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
	_head = parts.Head
	_furnace = parts.Furnace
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
	hand.hoist = lerpf(hand.hoist, hand.held, 0.1)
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
	return Transform3D(turn, hand.fist.transform * (hand.hold.at as Vector3))


func _bulky(at: Vector3) -> Vector3:
	return HEART + (at - HEART) * BULK


func furious() -> bool:
	return health <= MAX_HEALTH * 0.5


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
		list.append({part = "foot", pos = foot.pos + Vector3(0, 1.4 + foot.lift, 0.4), radius = 2.4})
	list.append({part = "body", pos = _torso.transform * Vector3(0, 4.6, 0.6), radius = 4.2})
	list.append({part = "body", pos = _torso.transform * (NECK + Vector3(0, 1.9, 0.3)), radius = 2.4})
	return list


func clinging() -> bool:
	return _grip > 0


func quench() -> void:
	if health <= 0.0:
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
	if health <= 0.0 or kneel > 0 or _rise > 0.0:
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
		var flung := _torso.transform * Vector3(11.0 * hand.side, 9.0, 1.0)
		var hung := _body + Basis(Vector3.UP, _yaw) * Vector3(9.8 * hand.side, 2.2 + 0.3 * sin(t * 0.2 + hand.side), 6.0)
		hand.pos = hand.pos.lerp(flung.lerp(hung, hurt), 0.04 + 0.1 * minf(t / 14.0, 1.0))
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
	_clock += 1
	_lean_to = Vector3(0.42 + 0.02 * sin(_clock * 0.03), 0.1 * sin(_clock * 0.013), 0)
	for hand in hands:
		_send_home(hand)
	_settle()


func take(part: String, damage: float, push: float, heavy: bool) -> void:
	if health <= 0.0 or main.player.health <= 0:
		return
	var share := 1.0
	if heavy or part != "body":
		_lit[part] = 4
	_lean_speed += Vector3(-0.0012, 0.0009 * signf(rng.randf() - 0.5), 0.0006) * damage
	match part:
		"body":
			share = 0.5
		"foot":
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
	if health <= 0.0:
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
		hand.pos = hand.pos.lerp(ankle() + (Vector3(2.4, 0.4, 0.6) if hand.side > 0 else Vector3(-4.5, -0.6, 2.4)) + _tremble(0.12), 0.16)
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
	plug_open = maxi(plug_open - 1, 0)
	_cold = maxi(_cold - 1, 0)
	_heat = move_toward(_heat, 0.0, 0.03)
	_foot_heat = move_toward(_foot_heat, 0.0, 0.05)
	for hand in hands:
		hand.heat = move_toward(hand.heat, 0.0, 0.05)
		hand.numb = maxi(hand.numb - 1, 0)
		if not lagging() or not _attack.is_valid():
			hand.goal = Vector3.INF
			hand.scrape = false
	var facing := clampf(_bearing(main.player.position), -0.95, 0.95)
	var limp := feet[0].lift < 0.1 and bleed > 0
	_stand = lagging() and _attack.is_valid()
	if not _stand:
		_lean_to = Vector3(0.42 + (0.18 if bleed > 0 else 0.0), facing * 0.9, -facing * 0.15 - (0.16 if limp else 0.0))
		_shift_to = Vector3.ZERO
		_sink_to = 1.5 if limp else 0.0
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
	_lean_speed = (_lean_speed * 0.8 + (_lean_to - _lean) * 0.045).limit_length(0.2)
	_lean += _lean_speed
	_shift = _shift.lerp(_shift_to, 0.12) + _shove * 0.35
	_shove *= 0.65
	_sink = lerpf(_sink, _sink_to, 0.13)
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
	if _attack.call(_t):
		_attack = Callable()
		_pause = 4 if _fury else 30 if bleed > 0 else 18
	_t += 1


func _choose() -> void:
	_fury = furious() and (bleed == 0 and _cold == 0 or not _enraged)
	_t = 0
	if _last == "" or (_fury and not _enraged):
		_last = "roar"
		_attack = _roar
		return
	var ready := _ready_hands()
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
	var opening := _last == "roar"
	options.erase(_last)
	if opening and options.has("hurl"):
		_last = "perch" if _fury else "hurl"
	elif away < 8.0 and options.has("stomp") and rng.randf() < 0.25:
		_last = "stomp"
	elif away > 20.0 and options.has("leap") and rng.randf() < 0.6:
		_last = "leap"
	else:
		_last = options.keys()[rng.randi() % options.size()]
	_attack = options[_last]


func _roar(t: int) -> bool:
	_stand = true
	_lean_to = Vector3(0.75, 0, 0) if t < 24 else Vector3(0.0, 0.12 * sin(t * 0.9), 0.05 * sin(t * 1.3))
	_shift_to = Vector3(0, -2.4, 0)
	_heat = 1.0
	if _fury:
		_reach_out = clampf((t - 18) * 0.7, 0.0, 60.0)
		_gather.emitting = t < 20
	for hand in hands:
		var out := _torso.transform * Vector3(11.5 * hand.side, 6.5 if t >= 24 else 1.0, 4.0)
		hand.pos = hand.pos.lerp(out, 0.16)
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
	var radius := FURY_SLAM if _fury else SLAM_RADIUS
	if t == 0:
		_aim = main.clamp_to_street(main.player.position + main.player.velocity * 16.0, BLOCK)
		main.hazards.warn_circle(_aim, radius, tell)
	if _fury and t == tell and not hand.out():
		main.hazards.ring(_aim, 18)
	return _punch(hand, t, tell, 40 if _fury else 66, _aim, "Slam of the " + hand.title(), radius)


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
			_aims.append(main.clamp_to_street(main.player.position + main.player.velocity * 12.0, BLOCK))
			if not hand.out():
				main.hazards.warn_circle(_aims[i], BARRAGE_RADIUS, tell)
		if _punch(hand, own, tell, 60 if i == hits - 1 else 6, _aims[i], "Barrage", BARRAGE_RADIUS) and i == hits - 1 and own > tell:
			return true
	return false


func _double(t: int) -> bool:
	var tell := 48
	if t == 0:
		var middle: Vector3 = main.clamp_to_street(main.player.position, BLOCK)
		middle.x = clampf(middle.x, _body.x - 7.0, _body.x + 7.0)
		_aims = [main.clamp_to_street(middle + Vector3(-5.7, 0, 0), BLOCK), main.clamp_to_street(middle + Vector3(5.7, 0, 0), BLOCK)]
		for spot in _aims:
			main.hazards.warn_circle(spot, SLAM_RADIUS, tell)
	var done := true
	for i in 2:
		done = _punch(hands[i], t, tell, 60, _aims[i], "Double slam") and done
	return done


func _punch(hand: Hand, t: int, tell: int, rest: int, spot: Vector3, title: String, radius := SLAM_RADIUS) -> bool:
	if hand.out():
		hand.resting = false
		return true
	var raised := int(tell * 0.5)
	_stand = _stand or t >= raised
	var strike := tell - STRIKE_FRAMES
	var down := spot + Vector3(0, FIST_LOW, 0)
	var turn := clampf(_bearing(spot), -0.8, 0.8)
	var lunge := clampf(spot.z - _body.z - 11.0, -2.0, 7.0)
	var drift := clampf((spot.x - _body.x) * 0.3, -4.0, 4.0)
	hand.resting = t > tell and t < tell + rest
	if t < strike:
		if t == 1:
			main.sfx.play("groan")
		var hold := clampf(float(t - raised) / (strike - raised), 0.0, 1.0)
		hand.heat = maxf(hand.heat, clampf(float(t) / strike, 0.0, 1.0))
		_lean_to = Vector3(0.12 - 0.08 * hold, turn + (0.45 + 0.15 * hold) * hand.side, 0.24 * hand.side)
		_shift_to = Vector3(-1.6 * hand.side, -1.6 + 1.8 * hold, -2.5 - 0.8 * hold)
		var up := _body + Vector3(10.5 * hand.side, 15.5 + 0.8 * hold, -1.0 - 2.0 * hold)
		up += _escape(up, RAISE_ROOM)
		hand.pos = hand.pos.lerp(up, 0.17) + _tremble(0.16 * hold)
		var other := hands[0 if hand.side > 0 else 1]
		if other.health > 0.0 and not other.resting and other.heat < 0.1:
			other.pos = other.pos.lerp(_torso.transform * Vector3(5.0 * other.side, 2.5, 9.5), 0.12)
		if t == tell - GLINT_FRAMES:
			main.glint(hand.pos)
	elif t < tell:
		if t == strike:
			hand.from = hand.pos
			_lean_speed += Vector3(0.2, 0, 0)
			main.sfx.play("swing_heavy")
		_lean_to = Vector3(1.0, turn, -0.1 * hand.side)
		_shift_to = Vector3(drift, -2.4, lunge)
		_shift = _shift.lerp(_shift_to, 0.18)
		hand.goal = down
		hand.pos = hand.from.lerp(down, pow((t - strike + 1.0) / (STRIKE_FRAMES + 1.0), 2.3))
	elif t == tell:
		hand.goal = down
		hand.pos = down
		_lean_to = Vector3(1.0, turn, 0)
		_shift_to = Vector3(drift, -2.2, lunge)
		if main.arena.burst(spot, radius * 0.6):
			numb(hand.title())
		main.crash(spot, radius, title, 0.75)
		if _hits_column(spot, radius * 0.45):
			return false
	elif t < tell + rest:
		_lean_to = Vector3(0.9 + 0.02 * sin(t * 0.8), turn, 0)
		_shift_to = Vector3(drift, -1.8, lunge)
	else:
		_send_home(hand)
		return t >= tell + rest + 12
	return false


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
		tell = 38
		side = -side
		last = true
	_stand = true
	if t == 0:
		_aim = Vector3(0, 0, clampf(main.player.position.z, main.STREET.position.y + SWEEP_HALF, main.STREET.end.y - SWEEP_HALF))
		var room: float = main.street.front(_aim.z) - FIST_ROOM - WALL
		_aim.x = clampf(_body.x, -room, room)
		main.hazards.warn_lane(_aim, SWEEP_HALF, -side, tell)
		main.sfx.play("groan")
	var start := _aim + Vector3((WALL if side == hand.side else 12.5) * side, FIST_LOW, 0)
	var stop := _aim + Vector3((-12.5 if side == hand.side else -WALL) * side, FIST_LOW, 0)
	var rest := tell + across + (40 if _fury else 58)
	var lunge := clampf(_aim.z - _body.z - 10.0, -2.0, 7.0)
	hand.resting = last and t > tell + across and t < rest
	hand.scrape = t > tell / 2 and t <= tell + across
	if t < tell:
		var hold := clampf((t - tell * 0.5) / (tell * 0.5), 0.0, 1.0)
		hand.heat = maxf(hand.heat, float(t) / tell)
		_lean_to = Vector3(0.7, (0.85 + 0.15 * hold) * side, 0.22 * side)
		_shift_to = Vector3((3.0 + 2.0 * hold) * side, -2.0, lunge - 1.5)
		hand.pos = hand.pos.lerp(start + Vector3(0, 0, -3.0 * (1.0 - hold)), 0.13) + _tremble(0.14 * hold)
		if t == tell / 2:
			main.sfx.play("scrape")
		if t == tell - GLINT_FRAMES:
			main.glint(hand.pos)
	elif t <= tell + across:
		var part := pow(float(t - tell) / across, 1.7)
		_lean_to = Vector3(0.95, lerpf(0.8, -0.8, part) * side, 0)
		_shift_to = Vector3(lerpf(4.5, -4.5, part) * side, -2.4, lunge)
		hand.pos = start.lerp(stop, part)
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
		if t == tell + across:
			main.crash(Build.flat(hand.pos), 1.6, "Sweep of the " + hand.title(), 0.5)
	elif t < rest:
		_lean_to = Vector3(0.85 + 0.03 * sin(t * 0.7), -0.7 * side, 0.02 * sin(t * 0.5))
		_shift_to = Vector3(-4.5 * side, -2.0, lunge)
	else:
		_send_home(hand)
		return t >= rest + 14
	return false


func _hurl(t: int, fists: Array) -> bool:
	if fists.all(func(h: Hand) -> bool: return h.out()):
		main.hazards.clear(["warning"])
		return true
	var tell := 68 if _fury else 75
	var gap := tell - int(PITCH.flight) + FOLLOW + 2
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
	if t < DIG:
		hand.face = Vector3(0.15 * way, -1.0, 0.4)
		hand.open = smoothstep(2.0, 10.0, t)
		hand.heat = maxf(hand.heat, 0.7 * float(t) / DIG)
		if t < REAR:
			_lean_to = Vector3(-0.3, 0.6 * way, 0.25 * way)
			_shift = _shift.lerp(Vector3(0.6 * way, 0.9, -2.2), 0.1)
			_shift_to = _shift
			hand.pos = hand.pos.lerp(_torso.transform * Vector3(9.6 * way, 15.0, -1.0), 0.3)
			hand.from = hand.pos
			return
		if t == REAR:
			_lean_speed += Vector3(0.2, -0.1 * way, 0)
			main.sfx.play("swing_heavy")
		_lean_to = Vector3(0.95, -0.25 * way, -0.3 * way)
		_shift = _shift.lerp(Vector3(2.8 * way, -2.5, 1.6), 0.25)
		_shift_to = _shift
		var over := _torso.transform * Vector3(9.5 * way, 9.0, 11.5)
		over += _escape(over, HEAVE_ROOM)
		hand.pos = hand.from.bezier_interpolate(over, over, hand.dig, pow(float(t - REAR + 1) / (DIG - REAR + 1), 1.8))
		hand.goal = hand.pos
		return
	if t == DIG:
		if not hand.prey.is_empty() and Build.flat(hand.prey.pos - hand.dig).length() > DIG_RADIUS:
			hand.prey = {}
		var car: Node3D = main.arena.take_car(hand.prey)
		main.gouge(Build.flat(hand.dig), DIG_RADIUS - 0.3, "Ground slam")
		_seize(hand, WRECK if car else STONE)
		hand.held = 1.0
		main.hazards.boulder(_mark(hand), tell - DIG, hand, car, 0.0 if car else STONE_SIZE, grasp.bind(hand), _mark.bind(hand), PITCH)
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
		hand.from = hand.pos
	_pitch(hand, t, tell - int(PITCH.flight))


func _mark(hand: Hand) -> Vector3:
	hand.aim = main.clamp_to_street(main.player.position + main.player.velocity * 10.0, 1.9)
	return hand.aim


func _pitch(hand: Hand, t: int, release: int) -> void:
	var whip := release - WHIP
	var loaded := whip - LOAD
	var lead := feet[int(hand.side < 0.0)]
	var glove := hands[int(hand.side < 0.0)]
	var way := hand.side
	var at := func(x: float, y: float, z: float) -> Vector3: return _torso.transform * Vector3(x * way, y, z)
	var shoulder: Vector3 = at.call(SHOULDER.x, SHOULDER.y, SHOULDER.z)
	hand.heat = maxf(hand.heat, clampf(float(t - RIP) / (release - RIP), 0.6, 1.0) * float(t < release))
	_stride(lead, t, whip)
	if t < whip:
		var u := clampf(float(t - RIP + 1) / (loaded - RIP), 0.0, 1.0)
		var stretch := maxf(float(t - loaded) / LOAD, 0.0)
		_lean_to = Vector3(-0.32, 0.75 * way, 0.2 * way)
		_shift = _shift.lerp(Vector3(-0.6 * way, 0.2 - 1.2 * u, -3.4 - 0.8 * stretch), 0.16)
		_shift_to = _shift
		hand.pos = Limb.heave(hand.from, at.call(10.5, 2.0, 5.0), at.call(13.0, 9.0, -3.2 - 1.4 * stretch), u) + _tremble(0.2 * stretch)
		hand.pos += _escape(hand.pos, HEAVE_ROOM)
		hand.goal = hand.pos
		hand.face = Limb.palm(_torso.basis.x, hand.pos - shoulder)
		hand.arm.bend((hand.pos - shoulder).cross(-_torso.basis.x), 0.3)
		_help(glove, at.call(-3.0, 7.0, 11.5))
		if t == whip - 1:
			hand.from = _torso.transform.affine_inverse() * hand.pos
	elif t <= release + FOLLOW:
		if t == whip:
			_lean_speed += Vector3(0.2, -0.2 * way, 0)
			main.sfx.play("swing_heavy")
		var after := t - release
		var u := pow(float(t - whip + 1) / (WHIP + 1), 2.0) if after <= 0 else Limb.follow(after, FOLLOW)
		var plan := Limb.arc(shoulder, hand.aim + Vector3.UP * (1.0 + PITCH.arch), Build.flat(_torso.basis.z).normalized(), _torso.basis.x * way, LET_GO, SLANT)
		var next := Limb.pitch(plan, _torso.transform * hand.from, at.call(8.6, 3.2, 7.8), LET_GO, u)
		_lean_to = Vector3(0.8 if after <= 0 else 0.95, -0.7 * way - 0.15 * way * smoothstep(0.0, 8.0, after), 0.3 * way)
		_shift = _shift.lerp(Vector3(-0.8 * way, -2.2, 3.8), 0.24)
		_shift_to = _shift
		hand.face = Limb.palm(plan.basis.z, next - shoulder)
		hand.pos = Vector3(next.x, maxf(next.y, FIST_LOW), next.z)
		hand.goal = hand.pos
		hand.arm.bend(plan.basis.z.lerp(_torso.basis.x, smoothstep(2.0, 10.0, after)).cross(hand.pos - shoulder).normalized() + _torso.basis.x * way * OUTWARD * smoothstep(0.0, 4.0, after), 0.5)
		if after <= 0:
			_help(glove, at.call(-5.4, 1.6, 1.0))
		if t == release:
			hand.held = 0.0
			main.jolt(0.3, Build.flat(hand.aim - hand.pos).normalized())
			main.hazards.spray("drag_dust", lead.pos, 2.4, Color.WHITE, Vector3.BACK + Vector3.UP * 0.5)
	else:
		_let_go(hand)
		hand.goal = Vector3.INF
		_lean_to = Vector3(0.6, -0.75 * way * (1.0 - smoothstep(16.0, 40.0, t - release)), 0.18 * way)
		_shift_to = Vector3(-0.8 * way, -1.4, 3.0)
		hand.pos = hand.pos.lerp(at.call(8.6, 3.2, 7.8), 0.26)
	_lean_to.y += _yaw


func _help(glove: Hand, at: Vector3) -> void:
	if not glove.out() and glove.held == 0.0:
		glove.pos = glove.pos.lerp(at, 0.2)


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
	for hand in hands:
		hand.pos = hand.pos.lerp(_torso.transform * Vector3(10.5 * hand.side, 2.0 if t < tell else 0.0, 3.0), 0.12)
	if t < strike:
		var hold := clampf((t - tell * 0.45) / (strike - tell * 0.45), 0.0, 1.0)
		_foot_heat = maxf(_foot_heat, float(t) / strike)
		foot.lift = lerpf(foot.lift, 5.0 + 0.6 * hold, 0.11)
		foot.pos = foot.pos.lerp(foot.to, 0.08) + _tremble(0.12 * hold) * Vector3(1, 0, 1)
		_lean_to = Vector3(0.12, 0.3, -0.34)
		_shift_to = Vector3(2.8, -0.4, -2.2)
		if t == tell - GLINT_FRAMES:
			main.glint(foot.pos + Vector3(0, foot.lift + 0.8, 1.5))
	elif t < tell:
		if t == strike:
			main.sfx.play("swing_heavy")
		foot.pos = foot.pos.lerp(foot.to, 0.5)
		foot.lift = 5.6 * (1.0 - pow((t - strike + 1.0) / (STRIKE_FRAMES + 1.0), 2))
	elif t == tell:
		foot.pos = foot.to
		foot.lift = 0.0
		plug_open = PLUG_FRAMES
		_lean_speed += Vector3(0.12, 0, 0.05)
		var grazed: bool = main.hazards.crush(foot.pos, STOMP_RADIUS)
		main.crash(foot.pos, STOMP_RADIUS, "Stomp", 0.9)
		main.hazards.ring(foot.pos)
		if _fury:
			main.hazards.ring(foot.pos, 34)
		if grazed:
			graze(0.5)
		elif _hits_column(foot.pos, 2.0):
			return false
	else:
		_lean_to = Vector3(0.6, 0, -0.12)
		_shift_to = Vector3(-1.0, -0.5, 1.5)
	return t >= tell + (78 if _fury else 112)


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
		_sink_to = 5.6
		_lean_to = Vector3(0.85, 0, 0)
		_foot_heat = maxf(_foot_heat, float(t) / crouch)
		for hand in hands:
			hand.pos = hand.pos.lerp(_torso.transform * Vector3(9.5 * hand.side, 0.5, -6.0), 0.14) + _tremble(0.14 * hold)
		if t == crouch - GLINT_FRAMES:
			main.glint(_torso.transform * (NECK + Vector3(0, 2.0, 3.0)))
		if t % 8 == 0:
			main.hazards.spray("step_dust", _body + Vector3(randf_range(-6, 6), 0, 3), 2.0)
	elif t < land:
		var u := float(t - crouch + 1) / (land - crouch)
		if t == crouch:
			main.crash(_leap_from, TAKEOFF_RADIUS, "Leap", 0.5)
		_rise = maxf(4.0 * u * (1.0 - u) * 30.0, 0.01)
		_body = _leap_from.lerp(_aim, u)
		_lean_to = Vector3(-0.2 if u < 0.5 else 0.5, 0, 0)
		_carry_feet()
		for hand in hands:
			hand.pos = hand.pos.lerp(_torso.transform * Vector3(8.5 * hand.side, 11.0, 2.0), 0.25)
	else:
		return _crash_down(t - land)
	return false


func _crash_down(t: int) -> bool:
	if t == 0:
		_rise = 0.0
		_lean_speed += Vector3(0.12, 0, 0)
		plug_open = PLUG_FRAMES
		main.landing(_body, LEAP_RADIUS, "Leap")
		if _fury:
			main.hazards.ring(_body, 34)
		if _hits_column(_body, LEAP_RADIUS * 0.6):
			return false
	var held := t < (52 if _fury else 70)
	for foot in feet:
		foot.lift = move_toward(foot.lift, 0.0, 0.75)
	_sink_to = 3.8 if held else 0.0
	_lean_to = Vector3(0.8 + 0.05 * sin(t * 0.35), 0.05 * sin(t * 0.21), 0) if held else Vector3(0.42, 0, 0)
	for hand in hands:
		if held:
			hand.pos = hand.pos.lerp(_body + Vector3(9.0 * hand.side, FIST_LOW, 5.5), 0.3)
			hand.resting = hand.health > 0.0 and t > 6
		else:
			hand.resting = false
			_send_home(hand)
	return t >= (66 if _fury else 88)


func _within(at: Vector3, street := RANGE_X) -> Vector3:
	var z := clampf(at.z, RANGE_Z.x, RANGE_Z.y)
	var wide := _widen(street, PLAZA_X, z)
	return Vector3(clampf(at.x, -wide, wide), 0, z)


func _widen(street: float, plaza: float, z: float) -> float:
	return lerpf(street, plaza, smoothstep(CORNER.x, CORNER.y, z))


func _landing_spot() -> Vector3:
	return _within(main.player.position - Vector3(0, 0, 1.5), LAND_X)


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
	var below := Vector3(PERCH.x * side, 0, _wall.z)
	var ledge: Vector3 = _wall + out * (main.street.LEDGE.x - 0.3) + Vector3.UP * (main.street.LEDGE.y - WALL_HEIGHT + 0.6)
	if t < jump:
		_sink_to = 5.6
		_lean_to = Vector3(0.75, 0.5 * side, 0)
		_foot_heat = maxf(_foot_heat, float(t) / jump)
		for hand in hands:
			hand.pos = hand.pos.lerp(_torso.transform * Vector3(9.0 * hand.side, 1.0, -5.0), 0.14)
	elif t < grab:
		var u := float(t - jump + 1) / (grab - jump)
		if t == jump:
			main.crash(_leap_from, TAKEOFF_RADIUS, "Leap", 0.5)
		_body = _leap_from.lerp(below, u)
		_rise = maxf(PERCH.y * u + 26.0 * u * (1.0 - u), 0.01)
		_lean_to = Vector3(0.1, 0.8 * side, 0)
		_carry_feet()
		_on_wall = clampf((u - 0.3) / 0.7, 0.0, 1.0)
		_crouch = -2.0
		grip.pos = grip.pos.lerp(ledge, 0.1 + 0.9 * _on_wall * _on_wall)
		free.pos = free.pos.lerp(_torso.transform * Vector3(12.0 * free.side, 4.0, 3.0), 0.3)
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
		_rise = PERCH.y
		_crouch = lerpf(_crouch, lerpf(0.3 * sin(t * 0.09), 2.0, coil), 0.14)
		_carry_feet()
		grip.pos = ledge
		free.heat = maxf(free.heat, hold)
		var spot := Vector3(10.5 * free.side, 1.5, 4.0) if hold <= 0.0 else Vector3(10.0 * free.side, 13.0, -1.5 - 2.0 * coil)
		free.pos = free.pos.lerp(_torso.transform * spot, 0.16) + _tremble(0.12 * hold)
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
			main.cling(ledge, out)
			main.sfx.play("roar")
		if t == land - GLINT_FRAMES:
			main.glint(free.pos)
		_on_wall = maxf(1.0 - u * 2.2, 0.0)
		_crouch = move_toward(_crouch, -6.0, 0.7)
		_body = Vector3(lerpf(below.x, _aim.x, smoothstep(0.6, 1.0, u)), 0, lerpf(below.z, _aim.z, u))
		_rise = maxf(lerpf(PERCH.y, 0.0, u * u) + 22.0 * u * (1.0 - u), 0.01)
		_lean_to = Vector3(0.2 if u < 0.5 else 0.9, 0, 0)
		_yaw = lerpf(_yaw, 0.0, 0.1)
		_carry_feet()
		for hand in hands:
			hand.pos = hand.pos.lerp(_torso.transform * Vector3(6.0 * hand.side, 12.0, 4.0), 0.25)
	else:
		return _crash_down(t - land)
	return false


func _off_wall() -> Vector3:
	return Vector3(-signf(_wall.x), 0, 0)


func _wall_torso() -> Transform3D:
	var root := _wall + _off_wall() * (WALL_GAP - _crouch) + Vector3.DOWN * maxf(_crouch, 0.0)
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
	var start := 26 if _fury else 38
	var rakes := 4 if _fury else 3
	for hand in hands:
		hand.pos = hand.pos.lerp(_torso.transform * Vector3(10.5 * hand.side, 0.5, -2.5), 0.12)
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
		return t >= start + gap * rakes + (26 if _fury else 44)
	if k == 0:
		var way: Vector3 = Build.flat(main.player.position + main.player.velocity * 10.0 - _body).normalized()
		var far: float = Build.flat(main.player.position - _body).length() + 8.0
		_aims = [_body + way * 6.5, _body + way * far]
		main.hazards.warn_rake(_aims[0], _aims[1], RAKE_HALF, tell)
	var part := clampf(float(k - tell) / RAKE_TIME, 0.0, 1.0)
	_lean_to = Vector3(lerpf(0.75, 0.12, part), clampf(_bearing(_aims[1]), -0.95, 0.95), 0)
	_shift_to = Vector3(0, -2.2, -3.0 if k >= tell else -1.0)
	if k == tell - GLINT_FRAMES:
		main.glint(_torso.transform * (FURNACE + Vector3(0, 0, 1.0)))
	if k == tell:
		_lean_speed += Vector3(-0.14, 0, 0)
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
		main.crash(_body, DROP_RADIUS, "Leap", 0.9)


func _carry_feet() -> void:
	for foot in feet:
		foot.pos = foot.pos.lerp(_stance(foot, _body), 0.3)
		foot.yaw = lerp_angle(foot.yaw, _yaw, 0.2)
		foot.lift = lerpf(foot.lift, _rise + 1.5, 0.3)
		foot.step = -1


func _tick_feet() -> void:
	var goal := _body
	if not _stand and kneel == 0 and health > 0.0:
		var ahead: float = main.player.position.z - _body.z
		var z := _body.z
		if ahead > REACH_AHEAD + 2.0:
			z = main.player.position.z - REACH_AHEAD
		elif ahead < CROWDED:
			z = main.player.position.z - CROWDED * 3.0
		var x: float = main.player.position.x * 0.8 if absf(main.player.position.x - _body.x) > SIDE_ROOM else _body.x
		if absf(main.player.position.x) > main.STREET.end.x:
			z = maxf(z, CORNER.y)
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
		foot.pos = foot.from.lerp(foot.to, smoothstep(0.0, 1.0, u))
		foot.lift = 2.9 * sin(PI * minf(u, 1.0))
		foot.yaw = lerp_angle(foot.yaw, _yaw, 0.14)
		_lean_to.z += 0.12 * foot.side
		_lean_to.y += 0.2 * foot.side * sin(PI * u)
		if foot.step >= foot.stride:
			foot.step = -1
			foot.lift = 0.0
			_lean_speed += Vector3(0.012, 0, -0.02 * foot.side)
			main.footfall(foot.pos, foot.side < 0)
			if fallen > 0:
				main.street.crush(foot.pos, 3.0)
				main.arena.clear_path(foot.pos, foot.pos)
	if not _stand:
		_yaw = lerpf(_yaw, clampf(_bearing(main.player.position), -0.85, 0.85) if fallen == 0 else _heading(), 0.04)
	if not moving and not _stand:
		var worst: Foot = feet[0]
		for foot in feet:
			if foot.pos.distance_to(_stance(foot, aim)) > worst.pos.distance_to(_stance(worst, aim)):
				worst = foot
		var gap := _stance(worst, aim) - worst.pos
		if gap.length() > 2.0 or absf(worst.yaw - _yaw) > 0.45:
			worst.from = worst.pos
			worst.to = worst.pos + gap.limit_length(7.5 if fallen == 0 else REEL_STEP)
			worst.to += _escape(worst.to, 5.0)
			for column: Dictionary in main.arena.columns:
				var gap_ := Build.flat(worst.to - column.pos)
				worst.to += gap_.normalized() * maxf(COLUMN_ROOM + column.size - gap_.length(), 0.0)
			worst.step = 0
			worst.stride = FURY_STRIDE if _fury else LIMP_STRIDE if bleed > 0 else STRIDE_FRAMES
			if fallen == 0:
				main.hazards.warn_circle(worst.to, 2.4, worst.stride, "step")
	_body = _body.lerp((feet[0].pos + feet[1].pos) * 0.5, 0.09)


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
	_sink_to = 3.8 if down and _rise <= 0.0 else 0.0
	_lean_to = Vector3(0.85 + 0.03 * sin(_clock * 0.15), 0.1, 0.08) if down else Vector3(0.3, 0, 0)
	for hand in hands:
		hand.resting = down
		if down:
			hand.pos = hand.pos.lerp(_body + Basis(Vector3.UP, _yaw) * Vector3(9.2 * hand.side, FIST_LOW, 5.0), 0.18)
		else:
			_send_home(hand)


func _tick_doomed() -> void:
	_stand = true
	_sink_to = 5.0
	_lean_to = Vector3(0.72 + 0.04 * sin(_clock * 0.07), 0.1 * sin(_clock * 0.03), 0.1)
	var breath := sin(_clock * 0.07)
	hands[0].pos = hands[0].pos.lerp(ankle() + Vector3(-4.2, 0.2, 1.6), 0.06)
	hands[1].pos = hands[1].pos.lerp(main.player.position + Vector3(7.5, 5.0 + 0.4 * breath, -8.0), 0.025) + _tremble(0.03)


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
		var flail := Vector3(10.0 * hand.side, 5.5 + 3.0 * hand.side + 3.0 * sin(fallen * 0.1 + hand.side * 1.3), 4.5)
		hand.pos = hand.pos.lerp(_torso.transform * flail.lerp(Vector3(9.0 * hand.side, -3.0, 5.0), tall), 0.09)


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
	_sink_to = _sink
	_shift_to = _shift
	for foot in feet:
		foot.pos = foot.from.lerp(_grave * Vector3((3.0 + 0.8 * tip) * foot.side, 0, knee - SHIN_BACK), fold)
		foot.yaw = lerp_angle(foot.yaw, _heading(), 0.1)
		foot.heel = TOE_ROLL * fold
		foot.lift = 1.1 * fold
	var limp := Vector3(-8.2, FIST_LOW, knee + 1.5).lerp(Vector3(-10.0, FIST_LOW, 10.5), tip)
	var plea := Vector3(8.2, FIST_LOW, knee + 1.5).lerp(Vector3(4.5, 11.0, knee + 11.0), heave).lerp(Vector3(8.5, FIST_LOW, 28.0), tip)
	hands[0].pos = hands[0].pos.lerp(_grave * limp, 0.02 + 0.16 * fold)
	hands[1].pos = hands[1].pos.lerp(_grave * plea, 0.02 + 0.16 * fold) + _tremble(0.04 * heave)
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
	if _rise > 0.0:
		main.hazards.warn_circle(_body, DROP_RADIUS, ceili(sqrt(_rise / 0.045)), "step")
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
		_let_go(hand)
	if _rise <= 0.0:
		for foot in feet:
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
	return _torso.transform * Vector3(8.0 * hand.side, -5.0, 3.4 + swing)


func _send_home(hand: Hand) -> void:
	if hand.numb > 0:
		var drag := _body + Basis(Vector3.UP, _yaw) * Vector3(9.5 * hand.side, 0, 4.0)
		hand.pos = hand.pos.lerp(Vector3(drag.x, FIST_LOW + _rise, drag.z), 0.09)
		return
	hand.pos = hand.pos.lerp(_hand_home(hand), 0.12)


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
	var breath := sin(_clock * 0.05) * 0.16 * (1.0 - smoothstep(0.0, 60.0, fallen))
	var hips := _body + _shift + Vector3(0, HIP + breath - _sink + _rise, 0)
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
	_wind = lerpf(_wind, _windup(torso) if fallen < BUCKLE else 0.0, 0.12)
	torso.basis = Basis(Vector3.UP, _wind) * torso.basis
	_torso.transform = _balance(torso)
	var gaze: Vector3 = _torso.transform.affine_inverse() * (main.player.position + Vector3(0, 1.5, 0)) - NECK
	if fallen >= THUD:
		_head.rotation = _head.rotation.lerp(Vector3(0.5, 0.75, 0.1), 0.16)
	elif fallen > 0 and fallen < 70:
		_head.rotation = _head.rotation.lerp(Vector3(0.25, 0.15, 0.25), 0.12)
	elif life < 1.0 or fallen > BUCKLE and fallen < KNEES + 24:
		_head.rotation = _head.rotation.lerp(Vector3(0.5, 0.1, 0.1), 0.09)
	else:
		_head.rotation = _head.rotation.lerp(Vector3(clampf(atan2(-gaze.y, maxf(gaze.z, 1.0)), -0.5, 0.45), clampf(atan2(gaze.x, maxf(gaze.z, 1.0)), -0.8, 0.8), 0), HEAD_TURN)
	_furnace.scale = Vector3.ONE * BULK * (1.0 + 0.2 * _heat + 0.03 * sin(_clock * 0.25))
	var strong := _enraged and bleed == 0 and _cold == 0 and health > 0.0
	_power = move_toward(_power, 1.0 if strong or health <= 0.0 else 0.0 if _cold > 0 else 0.3 if _enraged else 0.0, 0.03)
	_ichor.set_shader_parameter("power", _power)
	_weak = move_toward(_weak, 1.0 if health > 0.0 and (bleed > 0 or _cold > 0) else 0.0, 0.04)
	_vapor.emitting = _cold > 0
	_bronze.set_shader_parameter("fury", _power)
	_bronze.set_shader_parameter("weak", _weak)
	main.street.mood(_power)
	_ichor.set_shader_parameter("reach", _reach_out)
	_ichor.set_shader_parameter("heart", ankle() if health <= 0.0 else _torso.transform * FURNACE)
	_head.get_node("HeadGlow").material_override.albedo_color = Color.WHITE * 1.7 * life
	_furnace.get_node("FurnaceGlow").material_override.albedo_color = Color.WHITE * 1.7 * life
	_aura.emitting = strong
	_gush.emitting = bleed > 0 or doomed() or fallen > 0 and fallen < KNEES
	_keres.swarm(ankle(), bleed > 0, doomed())
	_grip_halo.visible = clinging()
	if clinging():
		_grip_halo.position = _grip_hand.pos
		_grip_halo.scale = Vector3.ONE * (1.0 + 0.12 * sin(_clock * 0.3))
	_gash.visible = bleed > 0 or _gush.emitting
	_gash.transform = Transform3D((feet[0].stand.basis * Basis(Vector3.UP, 0.3)).scaled(Vector3.ONE * (1.0 + 0.12 * sin(_clock * 0.2))), feet[0].stand * (Vector3(0.95, 2.35, 1.5) * FOOT_BULK))
	for smoke in _smoke:
		smoke.amount_ratio = 1.0 if strong or _heat > 0.5 else 0.4
	for hand in hands:
		var shoulder := _torso.transform * (SHOULDER * Vector3(hand.side, 1, 1))
		_place_hand(hand, shoulder)
		var late := _late(hand)
		var wrist := _wrist(hand, shoulder) + late
		shoulder += hand.arm.missing(shoulder, wrist).limit_length(SHOULDER_SLIDE)
		var elbow := hand.arm.keep_off(shoulder, wrist, _elbow(hand, (wrist - shoulder).normalized()), _escape.bind(JOINT_ROOM))
		hand.arm.pose(shoulder, wrist, elbow, -_torso.basis.x, ELBOW_SPREAD, KNEE_FLOOR if fallen > TOPPLE else -INF)
		var way := hand.arm.lower.basis.y.normalized()
		var back := -hand.face if hand.face != Vector3.ZERO else FIST_UP
		var like := back - way * way.dot(back)
		hand.roll = ((hand.roll - way * hand.roll.dot(way)).normalized() + like * 0.25).normalized()
		hand.fist.transform = Transform3D(_aim_basis(way, hand.roll) * Basis.from_scale(Vector3(hand.side, 1, 1) * HAND_BULK), hand.pos + late)
		_close_fingers(hand)
		hand.blaze.albedo_color.a = 0.72 * hand.heat * hand.heat
		hand.glow.light_energy = 7.0 * hand.heat * hand.heat
		hand.embers.emitting = hand.heat > 0.25 and not hand.scrape
		for stream in hand.streams:
			stream.emitting = hand.scrape
		hand.smoke.emitting = hand.numb > 0 and hand.health > 0.0
		for part: Node3D in [hand.fist] + hand.digits.values():
			_shine(part, _lit.has(hand.title()), _char if hand.numb > 0 else hand.blaze if hand.heat > 0.02 else null)
	for foot in feet:
		var knee := foot.stand.basis * Vector3(0.3 * foot.side, 0.25, 1.0) + Vector3.UP
		if mix > 0.0:
			var along := (_torso.basis.x * foot.side + _torso.basis.z * 0.6).slide(_off_wall()).normalized()
			var frog := along * 0.7 + Vector3.UP
			knee = knee.lerp(frog, mix)
		if fallen >= BUCKLE:
			knee = _grave.basis * Vector3(0.1 * foot.side, -1.0, 1.0)
		var hip := _torso.position + _hip(foot)
		knee = foot.leg.keep_off(hip, _shin(foot), knee, _escape.bind(JOINT_ROOM))
		foot.leg.pose(hip, _shin(foot), knee, _pelvis().x, lerpf(KNEE_SPREAD, FROG_SPREAD, mix), KNEE_FLOOR)
		var shin := foot.stand.basis.orthonormalized().inverse() * (foot.leg.lower.transform.origin - _shin(foot))
		var tilt := atan2(shin.z, shin.y) - ANKLE_UP if mix == 0.0 else -HEEL_MAX
		if fallen < BUCKLE:
			foot.heel = clampf(foot.heel + tilt * 0.3, 0.0, HEEL_MAX)
		foot.sole.transform = foot.stand.scaled_local(Vector3.ONE * FOOT_BULK)
		_shine(foot.sole, _lit.has("foot"), _foot_blaze if _foot_heat > 0.02 and (foot.side < 0 or _last == "leap") else null)
	_foot_blaze.albedo_color.a = 0.72 * _foot_heat * _foot_heat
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


func _place_hand(hand: Hand, shoulder: Vector3) -> void:
	var driven := hand.goal != Vector3.INF or hand.scrape
	if not (driven or hand.resting and kneel == 0 or _hangs(hand)):
		hand.pos += _escape(hand.arm.lower.transform.origin, ELBOW_ROOM) + _off_body(hand) * 0.75
		var short := hand.arm.missing(shoulder, _wrist(hand, shoulder))
		hand.pos -= short - short.limit_length(SHOULDER_SLIDE)
		hand.pos.y = maxf(hand.pos.y, FIST_LOW)
	var room: float = main.street.front(hand.pos.z) - FIST_ROOM
	hand.pos.x = clampf(hand.pos.x, -room, room)
	hand.speed = hand.pos - hand.was if driven else _start_slowly(hand.pos - hand.was, hand.speed, HAND_START if fallen == 0 else LIMP_START)
	hand.pos = hand.was + hand.speed
	var near := hand.pos - shoulder
	if near.length() < FOLD_REACH:
		hand.pos = shoulder + (near if near.length() > 0.1 else _torso.basis.z).normalized() * FOLD_REACH
	hand.was = hand.pos


func _start_slowly(step: Vector3, speed: Vector3, gain: float) -> Vector3:
	return step.limit_length(maxf(speed.dot(step.normalized()), 0.0) + gain)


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
				var short := hand.arm.missing(shoulder, hand.goal if hand.goal != Vector3.INF else _wrist(hand, shoulder))
				torso.origin += (short - short.limit_length(SHOULDER_SLIDE)) * 0.6
		for foot in feet:
			torso.origin += foot.leg.missing(torso.origin + _hip(foot), _shin(foot))
	var chest := _widen(main.street.FRONT, main.street.plaza_front(), torso.origin.z + LEAN_BACK) - CHEST_ROOM
	torso.origin.x = clampf(torso.origin.x, -chest, chest)
	var pull := (torso.origin - rest).limit_length(LEAN_FAR)
	pull.y = maxf(pull.y, minf(HIP_LOW - rest.y, 0.0))
	_strain_speed = _start_slowly((pull - _strain) * (1.0 if fallen == 0 else 0.15), _strain_speed, LEAN_START)
	_strain += _strain_speed
	torso.origin = rest + _strain
	return torso


func _off_body(hand: Hand) -> Vector3:
	var push := Vector3.ZERO
	var elbow := hand.arm.lower.transform.origin
	var parts := [[_torso.position, _torso.transform * (NECK * 0.8), CHEST_THICK], [_torso.transform * NECK, _head.global_transform * Vector3(0, 3.5, 0), HEAD_THICK]]
	for foot in feet:
		var knee := foot.leg.lower.transform.origin
		parts.append_array([[foot.leg.upper.transform.origin, knee, LEG_THICK], [knee, foot.stand.origin, LEG_THICK]])
	for column: Dictionary in main.arena.columns:
		parts.append([column.pos, column.pos + Vector3.UP * main.arena.COLUMN_TALL, main.arena.COLUMN_SIZE])
	for part: Array in parts:
		var near := Geometry3D.get_closest_points_between_segments(elbow, hand.pos + push, part[0], part[1])
		var gap := near[0] - near[1]
		var deep: float = part[2] + ARM_THICK - gap.length()
		if deep > 0.0:
			push += (gap.normalized() + _torso.basis.x * hand.side * 0.5).normalized() * deep
	return push


func _escape(joint: Vector3, room: float) -> Vector3:
	var out: float = absf(joint.x) + room - main.street.plaza_front()
	if out > 0.0:
		return Vector3(-signf(joint.x) * out, 0, 0)
	var deep: float = absf(joint.x) + room - main.street.FRONT
	var back: float = main.street.CORNER_Z + room - joint.z
	if deep <= 0.0 or back <= 0.0:
		return Vector3.ZERO
	return Vector3(-signf(joint.x) * deep, 0, 0) if deep < back else Vector3(0, 0, back)


func _windup(chest: Transform3D) -> float:
	var turn := 0.0
	for hand in hands:
		if hand.health <= 0.0:
			continue
		var reach := chest.affine_inverse() * hand.pos - SHOULDER * Vector3(hand.side, 1, 1)
		turn += hand.side * WIND * clampf(-reach.z / maxf(reach.length(), 0.1) - 0.2, 0.0, 1.0)
	return turn


func _hangs(hand: Hand) -> bool:
	return hand == _grip_hand and _on_wall > 0.5


func _wrist(hand: Hand, shoulder: Vector3) -> Vector3:
	var way := (shoulder - hand.pos).normalized() + Vector3(0, 0.0 if _hangs(hand) else 0.35, 0)
	return hand.pos + way.normalized().lerp(Vector3.DOWN, hand.hoist).normalized() * 1.3


func _hip(foot: Foot) -> Vector3:
	return _pelvis() * (HIP_JOINT * Vector3(foot.side, 1, 1))


func _pelvis() -> Basis:
	var ground := Basis(Vector3.UP, lerp_angle(_yaw, _lean.y, 0.4))
	if _on_wall <= 0.0:
		return ground
	return ground.slerp(Basis.looking_at(_off_wall(), Vector3.UP + _off_wall() * 0.3), smoothstep(0.0, 1.0, _on_wall))


func _shin(foot: Foot) -> Vector3:
	return foot.stand * Vector3(0, 2.1, -0.3)


func _elbow(hand: Hand, way: Vector3) -> Vector3:
	if _hangs(hand):
		return _off_wall() + Vector3.DOWN * 0.3
	if _on_wall > 0.5:
		return _torso.basis * Vector3(hand.side, 0.3, -0.7)
	var turn := Basis(Vector3.UP, _lean.y)
	var out := turn * Vector3(hand.side, 0, 0)
	if fallen > TOPPLE:
		return out + Vector3.UP * lerpf(0.2, -1.5, smoothstep(THUD - 20.0, THUD, fallen))
	var crossed := smoothstep(-0.1, 0.7, -way.dot(out))
	var raised := smoothstep(0.1, 0.8, way.y)
	var low := smoothstep(-0.5, -0.8, way.y) * float(fallen == 0)
	var bent := out * lerpf(1.0, 0.45, crossed) + turn * Vector3(0, 0, -0.55 + 0.5 * raised) + Vector3.UP * (0.45 + 0.5 * crossed - 0.9 * raised)
	return bent.lerp(out * 0.45 + turn * Vector3(0, 0, -0.9), low * (0.5 if _attack.is_valid() else 1.0)).lerp(out * 0.6 + Vector3.DOWN - turn.z * 0.3, hand.hoist)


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
			mesh.material_overlay = null if mesh.name.ends_with("Line") else (_glare if lit else blaze)
