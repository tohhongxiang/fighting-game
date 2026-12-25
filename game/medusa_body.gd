extends "res://boss.gd"

const Rig = preload("res://medusa_rig.gd")
const Hand = preload("res://medusa_hand.gd")
const Asp = preload("res://medusa_asp.gd")
const Slither = preload("res://slither.gd")
const Whip = preload("res://whip.gd")
const Gaze = preload("res://gaze.gd")
const MAX_HEALTH := 2150.0
const MAX_STAGGER := 150.0
const KNEEL_FRAMES := 210
const REEL_FRAMES := 185
const RISE_FRAMES := 30
const FALL_FRAMES := 330
const TOPPLE := 46
const STILL := 250
const CRACK := 206
const SOFT_FLASH := 0.5
const LAST_WORD := "Reflect"
const BLOCK := 2.2
const TINT := Color("3f9a55")
const BLOOD := Color("ffd36a")
const BAR := [[Color("a8e08a"), Color("2f7d45")], [Color("ffe9a8"), Color("d79a1e")]]
const GLINT_FRAMES := 16
const HOME := Vector3(0, 0, -7.5)
const CROWN_HEALTH := 330.0
const BLADE_HEALTH := 300.0
const ASP_HEALTH := 85.0
const PETRIFIED := 3
const MAIM_STAGGER := 45.0
const LIVE := ["warning", "gaze", "shard"]
const HAIR_LIVE := ["stray", "venom"]
const LINKS := Rig.LINKS
const LINK := Rig.LINK
const TWIST := 1.0
const ARM_FROM := 11
const BEND := 3
const ROOTED := 5.0
const HUMP := Vector2(1.5, 0.7)
const STIR := 0.55
const LIMP_LEAST := 0.05
const LIMP_MOST := 50
const LIMP_DRAG := 0.6
const SHIFT_MOST := 3.0
const AIR := 0.01
const BRACE := 0.022
const SETTLED := 0.16
const FOLLOW := 0.34
const INERTIA := 0.2
const HEAVE := 0.02
const HEAVE_DAMP := 0.24
const GLIDE := 0.14
const CARRY := 0.3
const THROWN := 26
const BREATH := 1.7
const FRONT := 0.6
const PALM_ROOM := 1.1
const CHIN := Vector3(0, 12.6, 0.8)
const CHIN_LEAST := 1.5
const CRUST_GAP := 3.4
const CRUST_LIFE := 420
const VEIL_RATE := 0.06
const VEIL_LONG := 16.0
const VEIL_WIDE := 0.5

static var CRUST := Build.stone(Color("a7abad"))

const RUB := 0.12
const TURNED := 1.65
const MUSING := -7.0
const IDOL := 4.4
const PLINTH := 4.6
const FACE_FRONT := 0.12
const LOW := 2.6
const COIL_WIDE := 9.0
const COIL_GAP := 0.74
const DAZED_LIFT := -3.7
const ASP_HOME := [
	Vector3(0, 6.1, 3.6), Vector3(-2.3, 6.0, 3.1), Vector3(2.3, 6.0, 3.1), Vector3(-4.3, 5.2, 2.6), Vector3(4.3, 5.2, 2.6),
	Vector3(-5.6, 3.5, 2.2), Vector3(5.6, 3.5, 2.2), Vector3(-3.0, 7.0, 0.8), Vector3(3.0, 7.0, 0.8), Vector3(-5.0, 1.4, 1.8), Vector3(5.0, 1.4, 1.8),
]

var crown_health := CROWN_HEALTH
var blade_health := BLADE_HEALTH
var hair_health := ASP_HEALTH

var _rig := Rig.new()
var _body := HOME
var _forth := 0.0
var _forth_to := 0.0
var _side_to := INF
var _lift := 0.0
var _lift_to := 0.0
var _rise := 0.0
var _surge := 0.0
var _glide := 0.0
var _pace := Vector3.ZERO
var _spot := HOME * Vector3(1, 0, 1)
var _vigor := 1.0
var _led := false
var _sway := Vector3.ZERO
var _crest := Vector3.ZERO
var _thrown := 0
var _dire := false
var _dread := 0.0
var _bleed := 0.0
var _crusted := HOME
var _lean := Vector3.ZERO
var _lean_to := Vector3.ZERO
var _look := Vector3.BACK
var _look_to := Vector3.BACK
var _jaw := 0.15
var _jaw_to := 0.15
var _heat := 0.0
var _hair_heat := 0.0
var _gleam := 1.0
var _power := 0.0
var _stone := 0.0
var _slain := false
var _yaw_goal := PackedFloat32Array()
var _pitch_goal := PackedFloat32Array()
var _hair := Callable()
var _hair_t := 0
var _hair_pause := 130
var _shoved := -1
var _shove := 0.0
var _last_gaze := 0
var _greeting := false
var _idol: Node3D
var _bowed := false
var _beat := 0.0
var _slither := Slither.new()
var _loose := false
var _lies := 0.0
var _pivot := ARM_FROM
var _whip := Whip.new()
var _cast := {}
var _film: Array[PackedVector3Array] = []
var _frame := 0
var _pulse := 0.0
var _stir := 0.0
var _laid := PackedVector3Array()
var _seat := Vector3.ZERO
var _limp := 0
var _striking := false
var _drag := AIR
var _rub := RUB
var _base := 0.0
var _halo: MeshInstance3D
var _veil := 0.0


func _init() -> void:
	health = MAX_HEALTH


func _ready() -> void:
	add_child(_rig)
	_rig.build()
	_yaw_goal.resize(LINKS)
	_pitch_goal.resize(LINKS)
	_rig.hold(_body, 0.0, _lean, _lean, 0.0)
	_coil_up()
	_rig.yaws = _yaw_goal.duplicate()
	_rig.pitches = _pitch_goal.duplicate()
	for hand in _rig.hands:
		hand.pos = _guard(hand)
		hand.was = hand.pos
	_rig.pose(_look, _jaw, 0.0, _looks())
	for asp in _rig.asps:
		asp.pos = _nest(asp)
		asp.was = asp.pos
	_halo = Build.add(self, Build.hoop(0.9, 1.0), Build.paint(Color(Build.ACT, 0.9), true))
	_halo.visible = false
	_loose = true
	_pose()
	_loose = false
	_lie_down()


func furious() -> bool:
	return health <= MAX_HEALTH * 0.5


func desperate() -> bool:
	return health > 0.0 and health <= MAX_HEALTH * 0.25


func doomed() -> bool:
	return health <= 0.0 and not _slain


func center() -> Vector3:
	return _body


func weak_spot() -> Vector3:
	return _rig.face(Rig.BROW)


func eyes() -> Vector3:
	return _rig.face(Rig.EYES)


func greet() -> void:
	_greeting = true
	_muse()
	_pause = 6
	_last = ""
	main._camera.shot = main.cinema.wake


func execute() -> void:
	_last_gaze = 1
	main._camera.shot = main.cinema.flight
	main.sfx.play("stoke")


func snakes() -> Array[Asp]:
	return _rig.asps.filter(func(a: Asp) -> bool: return not a.stone)


func gauges() -> Array:
	return [["Snakes: %d" % snakes().size(), snakes().size() / float(Rig.HAIR.size())], ["Gaze", crown_health / CROWN_HEALTH]]


func targets() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if _slain:
		return []
	if doomed():
		return [{part = "plug", pos = weak_spot(), radius = 2.4}]
	var down := kneel > RISE_FRAMES
	if down:
		list.append({part = "plug", pos = weak_spot(), radius = 2.7})
	elif crown_health > 0.0:
		list.append({part = "crown", pos = weak_spot(), radius = 3.0 if _bowed else 1.7})
	if blade_health > 0.0:
		list.append({part = "blade", pos = _rig.blade.position, radius = 1.6})
	for hand in _rig.hands:
		if hand.able():
			list.append({part = hand.title(), pos = hand.palm(), radius = 1.5})
	if not snakes().is_empty() and not _bowed:
		list.append({part = "hair", pos = _rig.face(Vector3(0, 4.9, 0.6)), radius = 2.0})
	list.append({part = "body", pos = _rig.chest * Vector3(0, 8.8, 0.4), radius = 2.8})
	var near := _near_coil()
	list.append({part = "tail", pos = _rig.tail.joints[near], radius = Rig.girth(near) + 0.2})
	return list


func _near_coil() -> int:
	var best := LINKS - 3
	var least := INF
	for i in range(2, LINKS - 1):
		var gap: float = _rig.tail.joints[i].distance_to(main.player.position)
		if gap < least:
			least = gap
			best = i
	return best


func solids() -> Array[Vector3]:
	var list: Array[Vector3] = []
	var rolling: bool = main.player.state == main.player.State.ROLL and not _slain
	for i in range(1, LINKS + 1):
		var joint := Build.flat(_rig.tail.joints[i])
		var inner := joint.distance_to(_body) < COIL_WIDE
		if _rig.tail.joints[i].y > LOW + 0.4 or rolling and not inner or _striking and LINKS - i > _pivot:
			continue
		list.append(joint)
		list.append(joint.lerp(Build.flat(_rig.tail.joints[i - 1]), 0.5))
		if inner:
			list.append(joint.lerp(_body, 0.5))
	list.append(_body)
	for hand in _rig.hands:
		if hand.palm().y < 2.0:
			list.append(Build.flat(hand.palm()))
	for spot: Vector3 in [_rig.chest * Vector3(0, 7.0, 0), _rig.chest * Vector3(0, 9.5, 0), _rig.face(Vector3(0, 1.5, 0))]:
		if spot.y < 5.0:
			list.append(Build.flat(spot))
	list.sort_custom(func(one: Vector3, two: Vector3) -> bool: return one.distance_squared_to(_body) < two.distance_squared_to(_body))
	list.append(_body)
	return list


func ankle() -> Vector3:
	return weak_spot()


func bait() -> Array:
	return [_body]


func _doing(names: Array) -> bool:
	return _attack.is_valid() and String(_attack.get_method()) in names


func graze(power: float) -> void:
	if _doing(["_despair"]):
		return
	take("body", 150.0 + 60.0 * power, 60.0, false)
	if health > 0.0 and kneel == 0:
		_petrify(1)
		_start_kneel(100)


func quench() -> void:
	if health > 0.0:
		take("body", 160.0, 0.0, false)
		_start_kneel(maxi(kneel, 140))


func flinch(part: String, way: Vector3, force: float) -> void:
	if part in ["crown", "plug", "hair", "body"]:
		_sway += Vector3(-0.016 * force, 0.016 * way.x * force, 0)
	for hand in _rig.hands:
		if hand.title() == part and not hand.driven:
			hand.speed += (way * 0.35 + Vector3(0, 0.25, 0)) * force


func take(part: String, damage: float, push: float, heavy: bool) -> void:
	if health <= 0.0 or main.player.health <= 0 or _doing(["_despair"]):
		return
	_lit[part] = 4
	var share := 1.0
	match part:
		"body":
			share = 0.9
		"plug":
			share = 1.3
			if heavy:
				share = 3.0
				kneel = mini(kneel, RISE_FRAMES + 6)
				main.finisher(weak_spot())
		"crown":
			crown_health -= damage
			if crown_health <= 0.0:
				_break(_rig.crown, ["stare", "fan", "glare"])
		"blade":
			blade_health -= damage
			if blade_health <= 0.0:
				_break(_rig.blade, ["sweep", "slam", "crack"])
		"hair":
			hair_health -= damage
			if hair_health <= 0.0:
				hair_health += ASP_HEALTH
				_petrify(1)
	for hand in _rig.hands:
		if hand.title() == part and hand.able():
			hand.health -= damage
			if not hand.able():
				main.part_broken(hand.pos)
				_interrupt("claw")
				if not _rig.hands.any(func(h: Hand) -> bool: return h.able()):
					_interrupt("pounce")
	health = maxf(health - damage * share, 0.0)
	if health <= 0.0:
		_fall()
	elif kneel == 0:
		if _shoved != _clock:
			_shove = 0.0
		_shoved = _clock
		stagger += maxf(push - _shove, 0.0)
		_shove = maxf(_shove, push)
		if stagger >= MAX_STAGGER:
			_start_kneel(KNEEL_FRAMES)


func _break(part: Node3D, titles: Array) -> void:
	main.part_broken(part.global_position + part.global_basis * Rig.BROW * float(part == _rig.crown))
	var loose := part.duplicate()
	main.hazards.add_child(loose)
	loose.global_transform = part.global_transform
	for mesh: MeshInstance3D in loose.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = mesh.material_override.duplicate()
	main.hazards.toss(loose, Vector3(rng.randf_range(-0.16, 0.16), 0.5, 0.16), Vector3(0.13, 0.07, 0.1), 110)
	part.visible = false
	stagger += MAIM_STAGGER
	titles.map(_interrupt)


func _interrupt(title: String) -> void:
	if _attack.is_valid() and _attack.get_method() == "_" + title:
		main.hazards.clear(LIVE)
		_stop()
		_pause = 40


func _petrify(count: int) -> void:
	var alive := snakes()
	for i in mini(count, alive.size()):
		var asp: Asp = alive[(i * 5 + _clock) % alive.size()]
		if asp.stone:
			asp = snakes()[0]
		asp.stone = true
		asp.busy = false
		asp.driven = false
		main.hazards.spray("chips", asp.pos, 1.2, Color("9a9c9e"))
		main.hazards.spray("dust_ring", asp.pos, 0.5)
	main.sfx.play("frost")
	if snakes().is_empty():
		main.part_broken(weak_spot() + Vector3.UP * 2.0)
		_hush()


func reflected(at: Vector3) -> void:
	if _doing(["_despair"]):
		return
	main.hazards.clear(LIVE)
	main.rebuffed(at, Vector3.FORWARD)
	main.hazards.flash(eyes(), 14.0, Build.hue("stone"), main.hazards.FLARE, 14)
	main.hazards.wave(eyes(), 9.0, Build.ACT)
	var burst := _dire
	take("body", 200.0 if burst else 120.0, 0.0, false)
	if health > 0.0:
		_petrify(PETRIFIED)
		_start_kneel(REEL_FRAMES + (50 if burst else 0))
		_thrown = THROWN
		_sway.x = -0.12
		_surge = -0.3


func _start_kneel(frames: int) -> void:
	if _doing(["_despair"]):
		return
	stagger = 0.0
	kneel = frames
	_greeting = false
	_gleam = 1.0
	_stop()
	_hush()
	_pause = 30
	main.hazards.clear(LIVE)
	main.felled(Build.flat(_body + Vector3(0, 0, 7)))


func _hush() -> void:
	main.hazards.clear(HAIR_LIVE)
	_calm()


func _calm() -> void:
	_hair = Callable()
	_hair_pause = 60
	for asp in _rig.asps:
		asp.busy = false
		asp.driven = false


func _fall() -> void:
	_stop()
	_hush()
	kneel = 0
	main.hazards.clear_all()
	main.last_stand(_body + Vector3(0, 0, 9.0))
	main.arena.clear_glass()
	main.street.crush(Vector3(_body.x + 2.0, 0, 20.0), 11.0)


func shot_down() -> void:
	_slain = true
	main.slain(weak_spot())


func _stop() -> void:
	_attack = Callable()
	_let_loose()
	for hand in _rig.hands:
		hand.release()


func loom() -> void:
	_clock += 1
	_stop()
	_hush()
	_rest()
	_jaw_to = 0.35 + 0.2 * sin(_clock * 0.06)
	_settle()


func idle() -> void:
	_clock += 1
	_rest()
	if main.phase == main.Phase.START:
		_muse()
	_settle()


func _muse() -> void:
	var ahead := Rig.way(TURNED, 0.0)
	if not _idol:
		_idol = Node3D.new()
		add_child(_idol)
		_idol.position = HOME + Vector3(0, PLINTH, MUSING) + ahead * 8.2
		_idol.rotation.y = TURNED + PI
		var drum := Build.add(_idol, Build.box(Vector3(4.6, PLINTH, 4.6)), Build.stone(Color("8f9396")), Vector3(0, -0.4 * IDOL - PLINTH * 0.5, 0))
		drum.rotation.y = PI / 4.0
		for title: String in ["Warrior", "WarriorHead"]:
			var part: Node3D = main.street.bit(title)
			part.name = title
			part.scale = Vector3.ONE * IDOL
			main.street.stony(part, Color("a9adb0"), 1.0)
			_idol.add_child(part)
	_rig.facing = TURNED
	_gleam = 0.0
	_forth_to = MUSING
	_lift_to = -1.2 + 0.25 * sin(_beat * 0.03)
	_lean_to = Vector3(0.34 + 0.03 * sin(_beat * 0.026), 0.12, 0.06)
	var face := _idol_face()
	_look_to = (face - _rig.head.origin).normalized()
	_look = _look_to if _look.dot(ahead) < 0.0 else _look
	_jaw_to = 0.06
	_caress(face, 0.7 * sin(_beat * 0.045), 0.35)
	_rig.hands[0].goal = _rig.chest * Vector3(-5.6, 1.8, 1.5)
	for asp in snakes():
		asp.look = asp.look.slerp((face + Vector3.UP * 2.0 - asp.pos).normalized(), 0.2).normalized()


func _idol_face() -> Vector3:
	return _idol.position + Vector3.UP * 1.78 * IDOL if _idol else _rig.head.origin


func _caress(face: Vector3, stroke: float, curl: float) -> void:
	var hand: Hand = _rig.hands[1]
	var turn := Basis(Vector3.UP, TURNED)
	var fingers := (turn * Vector3(-0.25, 0.45, 0.85)).normalized()
	var back := (turn * Vector3(1.0, 0.1, 0.2)).slide(fingers).normalized()
	hand.grip = Basis(back.cross(fingers), back, fingers)
	hand.hook_to = 1.0
	hand.gain = 2.0
	hand.curl_to = curl
	hand.goal = face + back * 1.25 - fingers * 2.7 + Vector3.UP * stroke


func _behead() -> void:
	var head: Node3D = _idol.get_node_or_null("WarriorHead")
	if head:
		head.free()
		main.hazards.rocks(_idol_face(), 14, 0.12, 0.9, Color("a9aaa8"))
		main.hazards.spray("chips", _idol_face(), 1.4, Color("a9aaa8"))
		main.hazards.spray("plume", _idol_face(), 0.7)
		main.sfx.play("rock")


func _topple_idol() -> void:
	main.hazards.rocks(_idol.position + Vector3.UP * 3.0, 16, 0.2, 1.4, Color("a9aaa8"))
	main.hazards.spray("dust_ring", Build.flat(_idol.position), 1.6)
	main.sfx.play("crumble")
	_idol.queue_free()
	_idol = null


func _guard(hand: Hand) -> Vector3:
	var beat := _beat * 0.033 + hand.side
	return _rig.chest * Vector3((8.0 + 0.5 * sin(beat * 0.7)) * hand.side, 6.2 + 0.7 * sin(beat), 5.0 + 0.6 * cos(beat * 0.8))


func _nest(asp: Asp) -> Vector3:
	var beat := _beat * (0.034 + 0.005 * (asp.id % 4)) + asp.id * 2.1
	if _bowed or kneel > RISE_FRAMES:
		var out: float = ASP_HOME[asp.id].x if asp.id > 0 else 1.2
		return Vector3(_rig.head.origin.x + out * 0.9 + 3.4 * signf(out), 0.9 + 0.15 * sin(beat), _rig.head.origin.z + 1.6 - 0.45 * absf(out))
	var spot: Vector3 = ASP_HOME[asp.id] - Vector3(0, 0, 6.0 * maxf(_lean.x - 0.2, 0.0))
	return _rig.head * ((spot + Vector3(0.55 * sin(beat), 0.4 * sin(beat * 1.3), 0.5 * cos(beat * 0.9))) * Rig.HEAD)


func _rest() -> void:
	_forth_to = _forth
	_side_to = INF
	_lift_to = 0.4 * sin(_beat * 0.03) - 0.7 * _dread
	_vigor = 1.0
	_striking = false
	_lean_to = Vector3(0.14 + 0.05 * sin(_beat * 0.026) + 0.22 * _dread, 0.05 * sin(_beat * 0.013), 0.07 * sin(_beat * 0.019))
	_look_to = _toward(main.player.position + Vector3.UP * 1.5)
	_jaw_to = 0.08 + 0.3 * pow(maxf(sin(_beat * 0.021), 0.0), 4.0)
	_heat = move_toward(_heat, 0.0, 0.05)
	_hair_heat = move_toward(_hair_heat, 0.0, 0.05)
	_rig.facing = lerpf(_rig.facing, 0.0, FACE_FRONT) if absf(_rig.facing) > 0.001 else 0.0
	for hand in _rig.hands:
		hand.driven = false
		hand.hook_to = 0.0
		if hand.busy:
			continue
		hand.gain = 1.0
		hand.goal = _guard(hand)
		hand.curl_to = 0.25 + 0.2 * sin(_beat * 0.05 + hand.side)
		hand.tilt_to = -0.35
		if not hand.able():
			hand.goal = _rig.chest * Vector3(6.6 * hand.side, 3.6, 1.5)
			hand.curl_to = 0.8
			hand.tilt_to = 1.0
	for asp in _rig.asps:
		asp.driven = false
		asp.curls = false
		if asp.busy:
			continue
		asp.gain = 1.0
		asp.swell_to = 1.0
		asp.goal = _nest(asp)
		asp.look = asp.look.slerp(_asp_look(asp, main.player.position), 0.1).normalized()
		asp.jaw = lerpf(asp.jaw, 0.18 + 0.5 * pow(maxf(sin(_beat * 0.05 + asp.id * 1.9), 0.0), 6.0), 0.3)
	_bowed = false


func _asp_look(asp: Asp, at: Vector3) -> Vector3:
	var way := (at - asp.pos).normalized()
	if _bowed or kneel > RISE_FRAMES:
		return Vector3(ASP_HOME[asp.id].x * 0.2 + 0.2, -0.1, 0.8).normalized()
	var out := Vector3(ASP_HOME[asp.id].x * 0.09, 0.25, 0.6)
	return (way + out).normalized()


func _toward(at: Vector3) -> Vector3:
	var way := (at - _rig.head.origin).normalized()
	way.z = maxf(way.z, 0.3)
	way.y = clampf(way.y, -0.42, 0.4)
	return way.normalized()


func _let_loose() -> void:
	if _loose:
		return
	_cast = {}
	_film.clear()
	_drag = LIMP_DRAG
	_rub = LIMP_DRAG
	_limp = LIMP_MOST
	if _whip.fastest < LIMP_LEAST:
		_lie_down()


func _lie_down() -> void:
	if not _loose:
		_loose = true
		_limp = 0
		_stir = 0.0
		_slither.begin(_rig.tail.joints, _rig.pitches)


func _grab_tail(pivot: int) -> void:
	_loose = false
	_limp = 0
	_pivot = pivot if pivot >= 0 else ARM_FROM
	_seat = _rig.root()
	_drag = AIR
	_rub = RUB
	_whip.begin(_rig.tail.joints)
	_laid = _whip.line.duplicate()
	_lies = _rig.yaws[_pivot]
	_yaw_goal = _rig.yaws.duplicate()
	_pitch_goal = _rig.pitches.duplicate()
	_cast = {}
	_film.clear()


func _coil_up() -> void:
	var yaw := -0.35
	for i in LINKS:
		var wide := _wide(i)
		_yaw_goal[i] = yaw + 0.14 * sin(i * 0.9 - _beat * 0.03) * (i / float(LINKS))
		yaw += TWIST * LINK / wide
		_pitch_goal[i] = -0.95 if i == 0 else -0.35 if i == 1 else 0.0
	for i in 4:
		_pitch_goal[LINKS - 4 + i] = 0.35 + 0.28 * i + 0.06 * sin(_beat * 0.09 + i)


static func _wide(i: int) -> float:
	return sqrt(9.0 + 2.0 * COIL_GAP * LINK * i)


func _reach(yaw: float, pivot := _pivot, lies := _lies) -> PackedVector3Array:
	var path := _rig.tail.joints.slice(LINKS - pivot)
	path.reverse()
	var last: float = _rig.yaws[pivot - 1]
	for i in range(pivot, LINKS):
		last += clampf(wrapf(lerpf(lies, yaw, smoothstep(-1.0, BEND, i - pivot)) - last, -PI, PI), -Whip.FOLD, Whip.FOLD)
		var way := Vector3.BACK.rotated(Vector3.UP, last)
		path.append(Vector3(path[i].x, Whip.thick(i + 1), path[i].z) + way * LINK)
	return path


func _shape(yaw: float, curl: float, tall: Vector2, beat: float) -> PackedVector3Array:
	var ways := PackedVector3Array()
	var count := LINKS - _pivot
	for k in count:
		var u := (k + 1.0) / count
		var turn := lerpf(_lies, yaw, smoothstep(-1.0, BEND, k)) + curl * u * u
		var stir := 0.09 * u * sin(beat * 0.23 - k * 0.85)
		var drop := Whip.thick(_pivot + k + 1) - Whip.thick(_pivot + k) - maxf(_laid[_pivot].y - Whip.thick(_pivot), 0.0) / BEND * float(k < BEND)
		ways.append(Rig.way(turn + stir, asin(clampf(drop / LINK, -0.5, 0.5)) + lerpf(tall.x, tall.y, pow(u, 0.6)) + stir * float(tall.y > 0.5)))
	return ways


func _flex() -> void:
	var shift := _rig.root() - _seat
	var led := PackedVector3Array()
	var front := _pulse * (_pivot + 2.0) - 1.0
	for i in _pivot + 1:
		var spot := _laid[i] + shift * maxf(1.0 - i / ROOTED, 0.0)
		var hump := exp(-pow((i - front) / 1.4, 2.0)) * minf((_pivot - i) * 0.5, 1.0) * float(_pulse > 0.0 and i > 0)
		var along := Build.flat(_laid[i] - _laid[maxi(i - 1, 0)]).normalized()
		spot += (Vector3.UP * HUMP.x + along.cross(Vector3.UP) * HUMP.y) * hump
		led.append(Vector3(spot.x, maxf(spot.y, Whip.thick(i)), spot.z))
	_pulse = 0.0
	if _film.size() > _frame:
		_whip.play(led + _film[_frame].slice(_pivot + 1))
	else:
		if _cast:
			led = _whip.cast(led, _cast.ways, _cast.beat, _cast.plan)
		_whip.step(led, _drag, _rub)
	_rig.read(_whip.line, _pivot)
	_rig.lay(_whip.line)


func _fly(x: float, forth: float) -> void:
	_led = true
	_glide = x - _body.x
	_surge = forth - _forth
	_body.x = x
	_forth = forth


func _settle() -> void:
	_beat += (1.0 - _stone) * lerpf(1.0, BREATH, _dread)
	var aside := _side_to if _side_to != INF else _body.x
	var step := clampf((aside - _body.x) * 0.03, -0.12, 0.12) if kneel == 0 and health > 0.0 else 0.0
	if not _led:
		_glide = lerpf(clampf(_glide, -CARRY, CARRY), step, GLIDE)
		_body.x += _glide
		_surge += (_forth_to - _forth) * HEAVE * _vigor - _surge * HEAVE_DAMP * sqrt(_vigor)
		_forth += _surge
	_led = false
	_body.z = HOME.z + _forth
	_rise += (_lift_to - _lift) * HEAVE * _vigor - _rise * HEAVE_DAMP * sqrt(_vigor)
	_lift += _rise
	var pace := Build.flat(_body) - _spot
	_spot = Build.flat(_body)
	var jerk := (pace - _pace).limit_length(0.12)
	_pace = pace
	_sway += (_lean_to - _lean) * BRACE * _vigor - _sway * SETTLED * sqrt(_vigor) + Vector3(-jerk.z, 0, jerk.x) * INERTIA
	_lean += _sway
	_crest = _crest.lerp(_lean, FOLLOW)
	_look = _look.slerp(_look_to, 0.13).normalized()
	_jaw = lerpf(_jaw, _jaw_to, 0.25)
	if _limp > 0:
		_limp -= 1
		if _limp == 0 or _whip.fastest < LIMP_LEAST or _seat.distance_to(_rig.root()) > SHIFT_MOST:
			_lie_down()
	if _loose:
		_slither.follow(_body, _beat)
		_rig.yaws = _slither.yaws.duplicate()
		_rig.pitches = _slither.pitches.duplicate()
	if health > 0.0:
		_brush()
		_crust()
	_pose()


func _crust() -> void:
	if _dread < 0.5 or _spot.distance_to(_crusted) < CRUST_GAP:
		return
	var way := (_spot - _crusted).normalized()
	_crusted = _spot
	var patch := Node3D.new()
	for i in 7:
		var a := i * 2.4 + _spot.x
		var out := Vector3(cos(a), 0, sin(a)) * (0.6 + 0.34 * i)
		var rock := Build.add(patch, main.hazards._rocks[i % 3], CRUST, out, Vector3(0.6 * cos(a), a, 0.5 * sin(a)))
		rock.scale = Vector3(0.7, 1.3 - 0.13 * i, 0.7)
	patch.position = _spot + Vector3(0, -1.4, 0)
	main.hazards.scar("crack", _spot, way, 3.0)
	main.hazards.spray("chips", _spot, 1.2, Color("9a9c9e"))
	main.hazards._track("bit", patch, func(t: int, node: Node3D) -> bool:
		node.position.y = -1.4 * (1.0 - smoothstep(0.0, 14.0, t)) - 1.4 * smoothstep(CRUST_LIFE - 60.0, CRUST_LIFE, t)
		return t >= CRUST_LIFE)


func _brush() -> void:
	for i in range(1, LINKS):
		var joint: Vector3 = _rig.tail.joints[i]
		if joint.y < 3.0:
			main.arena.nudge(joint, Rig.girth(i))
	for hand in _rig.hands:
		if hand.palm().y < 2.5:
			main.arena.nudge(hand.palm(), 1.0)


func _in_front(goal: Vector3) -> Vector3:
	var own := _rig.chest.affine_inverse() * goal
	own.z = maxf(own.z, FRONT)
	goal = _rig.chest * own
	for i in range(3, _rig.tail.joints.size() - 1):
		var near := Geometry3D.get_closest_point_to_segment(goal, _rig.tail.joints[i], _rig.tail.joints[i + 1])
		var out := goal - near
		var room := Rig.girth(i) + PALM_ROOM
		if out.length() < room:
			goal = near + (out + Vector3.UP * 0.2).normalized() * room
	return goal


func _move_hand(hand: Hand) -> void:
	if hand.driven:
		hand.speed = hand.pos - hand.was
	else:
		hand.speed += (_in_front(hand.goal) - hand.pos) * 0.05 * hand.gain - hand.speed * 0.42 * sqrt(hand.gain)
		hand.pos = hand.was + hand.speed
	var root := hand.shoulder(_rig.chest)
	var arm := hand.pos - root
	hand.pos = root + arm.normalized() * clampf(arm.length(), Hand.FOLD, Hand.REACH)
	hand.pos.y = maxf(hand.pos.y, Hand.PALM)
	hand.was = hand.pos
	hand.curl = lerpf(hand.curl, hand.curl_to, 0.2)
	hand.tilt = lerpf(hand.tilt, hand.tilt_to, 0.2)
	hand.hook = lerpf(hand.hook, hand.hook_to, 0.2)


func _looks() -> Dictionary:
	return {heat = _heat, fury = _power, gleam = _gleam, lit = SOFT_FLASH * float(_lit.has("body") or _lit.has("crown") or _lit.has("plug") or _lit.has("tail"))}


func _pose() -> void:
	_power = move_toward(_power, 1.0 if _enraged or health <= 0.0 else 0.0, 0.03)
	_dread = move_toward(_dread, 1.0 if _dire and fallen == 0 else 0.0, 0.012)
	main.mood(_power, _dread)
	var life := 1.0 - _stone
	var low: float = CHIN_LEAST - (_rig.torso(_body, _lift, _lean, _crest) * CHIN).y
	if low > 0.0:
		_lift += low
		_rise = maxf(_rise, 0.0)
		_sway.x = minf(_sway.x, 0.0)
	_rig.hold(_body, _lift, _lean, _crest, (0.012 + 0.014 * _dread) * life * sin(_beat * 0.05))
	for hand in _rig.hands:
		_move_hand(hand)
	for asp in _rig.asps:
		if asp.driven:
			asp.speed = asp.pos - asp.was
		else:
			asp.speed += (asp.goal - asp.pos) * 0.05 * asp.gain - asp.speed * 0.36 * sqrt(asp.gain)
			asp.pos = asp.was + asp.speed
		asp.was = asp.pos
	_bleed = move_toward(_bleed, 1.0, 0.012) if _dire or _bleed > 0.0 else 0.0
	_rig.bleed(_bleed, _dire)
	_rig.pose(_look, _jaw, _stone, _looks())
	for asp in _rig.asps:
		asp.tell("heat", maxf(_heat * 0.5, _hair_heat))
		asp.tell("lit", float(_lit.has("hair")))
	for gem in _rig.crown.find_children("*", "MeshInstance3D", false, false):
		gem.material_override.set_shader_parameter("glow", Build.ACT if _bowed or kneel > RISE_FRAMES else Rig.Hide.LOOKS.gorgon.glow)
	if _loose:
		var line := _rig.coil(_rig.root(), _rig.yaws, _rig.pitches)
		_stir = move_toward(_stir, STIR, 0.006)
		for i in range(1, _slither.joints.size()):
			var aside := (_slither.joints[i] - _slither.joints[i - 1]).cross(Vector3.UP).normalized()
			var spot := _slither.joints[i] + aside * _stir * pow(float(i) / LINKS, 2.0) * sin(_beat * 0.07 - i * 0.8)
			line[i] = Whip.clear(Vector3(spot.x, line[i].y, spot.z), 0.0)
		_rig.lay(line)
	else:
		_flex()
	_veil = move_toward(_veil, float(_hides_hero()), VEIL_RATE)
	_rig.veil(_veil)
	_halo.visible = kneel > RISE_FRAMES or doomed()
	_halo.transform = Transform3D(Basis(Quaternion(Vector3.UP, _look)).scaled(Vector3.ONE * (2.7 + 0.2 * sin(_clock * 0.3))), weak_spot())


func _hides_hero() -> bool:
	var hero: Vector3 = main.player.position + Vector3.UP * 0.9
	var way: Vector3 = (main._camera.position - hero).normalized()
	var from := hero + way * 0.4
	var to := hero + way * VEIL_LONG
	var bars := [[_rig.root(), _rig.chest * Vector3(0, 10.2, 0), 2.6], [_rig.face(Vector3.ZERO), _rig.face(Vector3(0, 2.9, 0.1)), 2.2]]
	for i in LINKS:
		bars.append([_rig.tail.joints[i], _rig.tail.joints[i + 1], Rig.girth(i)])
	for hand in _rig.hands:
		var joint: Vector3 = hand.limb.lower.transform.origin
		bars.append_array([[hand.shoulder(_rig.chest), joint, 1.0], [joint, hand.pos, 0.9], [hand.pos, hand.palm(), 1.2]])
	for asp in _rig.asps:
		bars.append([_rig.head * asp.root, asp.pos, 0.6 * asp.swell])
	return bars.any(func(bar: Array) -> bool:
		var near := Geometry3D.get_closest_points_between_segments(from, to, bar[0], bar[1])
		return near[0].distance_to(near[1]) < bar[2] + VEIL_WIDE)


func _tick_kneel() -> void:
	kneel -= 1
	if _thrown > 0:
		_thrown -= 1
		_vigor = 1.6
		_lift_to = 1.2
		_lean_to = Vector3(-0.62, 0.25, 0.12)
		_look_to = Vector3(0.2, 0.5, 1.0).normalized()
		_jaw_to = 1.0
		for hand in _rig.hands:
			hand.goal = _rig.chest * Vector3(8.4 * hand.side, 12.5, 2.4)
			hand.gain = 1.8
			hand.tilt_to = -1.3
	elif kneel > RISE_FRAMES:
		_slump(0.12 * sin(_clock * 0.09))


func _slump(sway: float) -> void:
	_forth_to = _forth
	_lift_to = DAZED_LIFT
	_lean_to = Vector3(1.75, clampf(-_body.x * 0.02, -0.2, 0.2), 0.05 * sway)
	_look_to = Vector3(0.2 * sway, -0.1, 1.0).normalized()
	_jaw_to = 0.4 + 0.1 * sway
	for hand in _rig.hands:
		hand.goal = _body + Vector3(6.6 * hand.side, Hand.PALM, 7.4)
		hand.gain = 1.7
		hand.tilt_to = 0.05
		hand.curl_to = 0.1


func _tick_doomed() -> void:
	_slump(0.6 * sin(_clock * 0.05))
	_lean_to.x = 1.15
	_look_to = (_toward(main.player.position + Vector3.UP * 3.0) + Vector3(0, 0.15, 0)).normalized()
	_heat = 0.35 + 0.25 * sin(_clock * 0.12)
	if _last_gaze > 0:
		_last_gaze += 1
		_heat = 1.0
		_look_to = (main.player.position + Vector3.UP - _rig.head.origin).normalized()
		_jaw_to = 0.6
		if _last_gaze == 16:
			main.arena.mirror_beam(eyes, func() -> Vector3: return main.player.muzzle(), 34)
			main.sfx.play("beam")
		if _last_gaze == 50:
			shot_down()


func _tick_fall() -> void:
	fallen += 1
	_forth_to = _forth
	var rise := smoothstep(0.0, 70.0, fallen)
	_lift_to = lerpf(DAZED_LIFT, -0.4, rise)
	_lean_to = Vector3(lerpf(1.3, 0.55, rise), 0.12, -0.08)
	_look_to = (main.player.position + Vector3(0, 2.0, 0) - _rig.head.origin).normalized()
	_look_to.y = maxf(_look_to.y, -0.3)
	_jaw_to = 0.62
	_heat = 1.0 - rise
	_gleam = 1.0 - smoothstep(110.0, 170.0, fallen)
	var near: Hand = _rig.hands[int(main.player.position.x > _body.x)]
	for hand in _rig.hands:
		hand.gain = 0.8
		if hand == near:
			hand.goal = _rig.chest * Vector3(3.5 * hand.side, 9.8, 9.0)
			hand.curl_to = 0.35
			hand.tilt_to = -0.7
		else:
			hand.goal = _rig.chest * Vector3(6.0 * hand.side, 12.0, 3.5)
			hand.curl_to = 0.7
			hand.tilt_to = -1.2
	_stone = smoothstep(10.0, 190.0, fallen) if fallen < STILL else 1.0
	if fallen % 26 == 0 and fallen < 190:
		main.sfx.play("frost")
		main.hazards.spray("dust_ring", _body + Vector3(rng.randf_range(-6, 6), 0.3, 5), 1.1)
	if fallen == CRACK:
		main.sfx.play("shatter")
		main.jolt(0.8, Vector3.DOWN)
		main.freeze = maxi(main.freeze, 10)
		main.hazards.spray("chips", weak_spot(), 2.4, Color("a9aaa8"))
		main.hazards.rocks(weak_spot(), 14, 0.2, 0.9, Color("a9aaa8"))
		main.hazards.spray("dust_ring", _body + Vector3(0, 0.4, 4), 3.0)
		main.hazards.wave(weak_spot(), 12.0, Color("d8dad8"))
		main.sfx.play("fallen")
