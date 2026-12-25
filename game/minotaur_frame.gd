extends "res://rig.gd"

const Build = preload("res://build.gd")
const Hide = preload("res://hide.gd")
const Limb = preload("res://limb.gd")
const Grip = preload("res://grip.gd")
const Particles = preload("res://particles.gd")
const HIPS := Vector3(0, 7.0, -1.7)
const WAIST := Vector3(0, 8.2, -1.2)
const RIBS := Vector3(0, 10.2, 0.0)
const NECK := Vector3(0, 12.6, 2.2)
const NAPE := Vector3(0, 11.8, 4.0)
const NOD := 0.4538
const HEAD_SIZE := 1.24
const JAW := Vector3(0, -0.65, 0.5)
const RING := Vector3(0, -0.72, 4.72)
const FACE := Vector3(0, 0.0, 2.4)
const BROW := Vector3(0, 1.9, 0.4)
const NOSTRIL := Vector3(0.74, -0.3, 4.9)
const HORN := Vector3(1.5, 1.2, 0.0)
const TIP := Vector3(4.7, 1.8, 0.0)
const EAR := Vector3(1.5, 0.7, -0.4)
const SHOULDER := Vector3(5.0, 12.0, 0.9)
const ELBOW := Vector3(7.9, 8.5, -0.2)
const WRIST := Vector3(7.7, 4.6, 2.4)
const PALM := 1.35
const FINGERS := [-0.98, -0.33, 0.33, 0.98]
const CHAIN := [Vector2(0.72, 0.1), Vector2(0.6, 0.98), Vector2(-0.42, 1.04), Vector2(-0.82, 0.3)]
const OPEN := [0.35, 1.4, 0.95]
const STONE := Vector3(-1.4, 0.95, 0.0)
const STONE_WIDE := 2.05
const HIP := Vector3(2.5, 7.1, -1.5)
const KNEE := Vector3(3.9, 5.1, 1.7)
const HOCK := Vector3(3.6, 3.1, -2.4)
const HOOF := Vector3(3.7, 0.9, -0.7)
const STANCE := Vector3(3.7, 0, -0.1)
const TOE := Vector3(0, 0, 1.0)
const LONG := 11.0
const CLOTH := {front = Vector3(0, 7.0, 0.6), rear = Vector3(0, 6.6, -3.6)}
const TAIL := [["taila", Vector3(0, 7.2, -3.6)], ["tailb", Vector3(0, 5.8, -5.4)], ["tailc", Vector3(0, 3.6, -6.0)]]
const REACH := 9.2
const SNAP := 4.6
const SPLINTERS := 6
const HEEL_STEPS := 40
const HEEL := 0.028
const LEAST := 3.3
const KNEE_OUT := 0.3
const WRIST_TURN := 0.9
const WRIST_SPIN := 0.12
const TWIST_MOST := 1.5
const CAP_SHARE := 0.55


class Hand:
	var side := 1.0
	var pos := Vector3.ZERO
	var was := Vector3.ZERO
	var speed := Vector3.ZERO
	var goal := Vector3.ZERO
	var gain := 1.0
	var driven := false
	var from := Vector3.ZERO
	var grip: Grip
	var thumb: Array = []
	var face := Vector3.ZERO
	var grain := Vector3.ZERO
	var held := 0.0
	var digits: Array = []
	var open := 0.0
	var open_to := 0.0
	var haft := Vector3.ZERO
	var limb: Limb
	var way := Vector3.DOWN
	var palm := Transform3D.IDENTITY


class Foot:
	var side := 1.0
	var pos := Vector3.ZERO
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var step := 1
	var frames := 1
	var lift := 0.0
	var yaw := 0.0
	var yaw_from := 0.0
	var tilt := 0.0
	var mark := Vector3.INF
	var hold := 0
	var high := 1.1
	var toe := 0.0
	var heel := 0.0
	var wide := 0.0
	var limb: Limb
	var hock := Vector3.ZERO


var at := Vector3.ZERO
var yaw := 0.0
var sink := 0.0
var slide := Vector3.ZERO
var tilt := Vector3.ZERO
var lean := Vector3.ZERO
var look := Vector3.ZERO
var jaw := 0.0
var swing := Vector2.ZERO
var ears := Vector2.ZERO
var hands: Array[Hand] = [Hand.new(), Hand.new()]
var feet: Array[Foot] = [Foot.new(), Foot.new()]
var horned := [true, true]
var kneeling := 0.0
var chest := Transform3D.IDENTITY
var hips := Transform3D.IDENTITY
var head := Transform3D.IDENTITY
var axe: Node3D
var ring: Node3D
var hide_ := Hide.new("minotaur")
var steel := Hide.new("labrys")
var gold := Hide.new("labrys")
var puffs: Array[GPUParticles3D] = []
var eyes: Array[OmniLight3D] = []

var _face := Transform3D(Basis(Vector3.RIGHT, NOD).scaled_local(Vector3.ONE * HEAD_SIZE), NAPE)
var _laid := {}
var _trunk := {}
var _faced := 0.0


func _exit_tree() -> void:
	for part: RefCounted in hands + feet:
		part.limb.upper.free()
		part.limb.lower.free()


func build() -> void:
	_load("res://assets/minotaur/body.glb")
	hide_.wear(_rig)
	hide_.crack(_rig, {chest = 4.6, cap_l = 3.6, cap_r = 3.6})
	var kit := {}
	var scene: Node = load("res://assets/minotaur/kit.glb").instantiate()
	for part in scene.get_children():
		scene.remove_child(part)
		part.owner = null
		for mesh in part.get_children():
			mesh.owner = null
		kit[String(part.name)] = part
	scene.free()
	axe = kit.Axe
	ring = kit.Ring
	steel.wear(axe)
	gold.wear(ring)
	steel.tell("dread", 0.0)
	gold.tell("dread", 0.0)
	add_child(axe)
	add_child(ring)
	kit.Horn.free()
	for i in 2:
		var side := i * 2.0 - 1.0
		hands[i].side = side
		_give_fingers(hands[i])
		feet[i].side = side
		hands[i].limb = _limb(_own(SHOULDER, side), _own(ELBOW, side), _own(WRIST, side), "arm%d" % i)
		feet[i].limb = _limb(_own(HIP, side), _own(KNEE, side), _own(HOCK, side), "leg%d" % i)
		var puff := Particles.make("steam", 0.45)
		puff.amount = 14
		add_child(puff)
		puffs.append(puff)
		var eye := OmniLight3D.new()
		eye.light_color = Hide.LOOKS.minotaur.glow
		eye.omni_range = 4.0
		add_child(eye)
		eyes.append(eye)


func _limb(a: Vector3, b: Vector3, c: Vector3, title: String) -> Limb:
	var over := (c - a).cross(b - a).normalized()
	_laid[title] = [_bone(a, b, over).affine_inverse(), _bone(b, c, over).affine_inverse()]
	return Limb.new(Node3D.new(), Node3D.new(), [a.distance_to(b), b.distance_to(c)])


static func _bone(a: Vector3, b: Vector3, over: Vector3) -> Transform3D:
	var y := (b - a).normalized()
	return Transform3D(Basis(over, y, over.cross(y)), a)


static func _own(spot: Vector3, side: float) -> Vector3:
	return spot * Vector3(side, 1, 1)


func base() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), at)


func way() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))


func stance(foot: Foot) -> Vector3:
	return base() * _own(STANCE, foot.side)


func on_head(spot: Vector3) -> Vector3:
	return head * (_face * spot)


func shoulder(hand: Hand) -> Vector3:
	return chest * _own(SHOULDER, hand.side)


func trunk() -> void:
	hips = base() * Transform3D(Basis.IDENTITY, slide + Vector3.DOWN * sink) * about(HIPS, Basis.from_euler(tilt))
	var spine := hips * about(WAIST, Basis.from_euler(lean * 0.45))
	chest = spine * about(RIBS, Basis.from_euler(lean * 0.55))
	var neck := chest * about(NECK, Basis.from_euler(look * 0.45))
	head = neck * about(NAPE, Basis.from_euler(look * 0.55))
	_trunk = {hips = hips, spine = spine, chest = chest, neck = neck, head = head}


func limbs(clock: int, alive: float) -> void:
	_begin_pose()
	for part: RefCounted in hands + feet:
		part.limb.turn_to(part.limb.heading().rotated(Vector3.UP, yaw - _faced))
	_faced = yaw
	for title: String in _trunk:
		_move(title, _trunk[title])
	_move("jaw", head * about(_face * JAW, Basis(Vector3.RIGHT, jaw)))
	for i in 2:
		var side := i * 2.0 - 1.0
		var tail_ := "_l" if i == 0 else "_r"
		var horn_ := about(_face * _own(HORN, side), Basis.IDENTITY if horned[i] else Basis.IDENTITY.scaled(Vector3.ONE * 0.001))
		_move("horn" + tail_, head * horn_)
		var flick: float = ears[i]
		_move("ear" + tail_, head * about(_face * _own(EAR, side), Basis.from_euler(Vector3(0.25 * flick, 0.5 * flick * side, 0.35 * flick * side))))
		puffs[i].position = on_head(_own(NOSTRIL, side))
		eyes[i].position = on_head(Vector3(1.3 * side, 0.55, 2.3))
	_pose_legs()
	_pose_arms()
	for title: String in CLOTH:
		var out := 1.0 if title == "front" else -1.0
		var give := clampf(swing.x + tilt.x + 0.05 * sin(clock * 0.05), -1.3, 1.3)
		_move(title, hips * about(CLOTH[title], Basis.from_euler(Vector3(-maxf(give * out, -0.12) * out, 0, swing.y))))
	var last := hips
	for i in TAIL.size():
		var wave := sin(clock * 0.045 - i * 0.9) * alive
		last = last * about(TAIL[i][1], Basis.from_euler(Vector3(-0.5 * swing.x - 0.12 * wave, 0, 0.22 * wave * (i + 1) - swing.y)))
		_move(TAIL[i][0], last)
	ring.transform = Transform3D(head.basis * _face.basis, on_head(RING)) * Transform3D(Basis(Vector3.RIGHT, -NOD - (look.x + lean.x + tilt.x) * 0.8 + swing.x * 0.5), Vector3.ZERO)
	_end_pose()


func _pose_legs() -> void:
	for i in 2:
		var foot := feet[i]
		var turn := Basis(Vector3.UP, foot.yaw)
		var under := foot.pos + Vector3.UP * foot.lift
		var flat := lerpf(0.0, 1.0, kneeling)
		var sole := Transform3D(turn, under) * about(TOE, Basis(Vector3.RIGHT, foot.tilt + 1.75 * flat)) * Transform3D(Basis.IDENTITY, -_own(STANCE, foot.side))
		var joint := sole * _own(HOOF, foot.side)
		var hip := hips * _own(HIP, foot.side)
		var shank := _own(HOCK - HOOF, foot.side)
		var most: float = (foot.limb.sizes[0] + foot.limb.sizes[1]) * 0.97
		var angle := foot.tilt * 0.8 + 2.1 * flat
		var hock := joint + turn * Basis(Vector3.RIGHT, angle) * shank
		for k in HEEL_STEPS:
			if hock.distance_to(hip) <= most or flat > 0.3:
				break
			angle += HEEL
			hock = joint + turn * Basis(Vector3.RIGHT, angle) * shank
		for k in HEEL_STEPS:
			if hock.distance_to(hip) >= LEAST or flat > 0.3:
				break
			angle -= HEEL
			hock = joint + turn * Basis(Vector3.RIGHT, angle) * shank
		foot.hock = hock
		var bow := (hock - hip).normalized().cross(Vector3.RIGHT.rotated(Vector3.UP, lerp_angle(yaw, foot.yaw, 0.5) + KNEE_OUT * foot.side)) + way() * 0.3
		var pole := bow.lerp(base().basis * Vector3(0.14 * foot.side, -0.05, 1.0), flat)
		foot.limb.pose(hip, hock, pole, Vector3.RIGHT, PI, 0.9)
		var mark := "_l" if i == 0 else "_r"
		_move("thigh" + mark, foot.limb.upper.transform * _laid["leg%d" % i][0])
		_move("shin" + mark, foot.limb.lower.transform * _laid["leg%d" % i][1])
		_move("shank" + mark, Transform3D(turn * Basis(Vector3.RIGHT, angle), joint) * Transform3D(Basis.IDENTITY, -_own(HOOF, foot.side)))
		_move("hoof" + mark, sole)


func _pose_arms() -> void:
	var down := (WRIST - ELBOW).normalized()
	var along := down.cross(Vector3.RIGHT).normalized()
	for i in 2:
		var hand := hands[i]
		var side := hand.side
		var top := shoulder(hand)
		top += (hand.pos - top).normalized() * clampf((hand.pos - top).length() - REACH, 0.0, 1.2)
		var elbow: Vector3 = hand.limb.lower.transform.origin
		if elbow == Vector3.ZERO:
			elbow = chest * _own(ELBOW, side)
		var fore := (hand.pos - elbow).normalized()
		var haft := hand.haft if hand.haft != Vector3.ZERO else (chest.basis.orthonormalized() * Vector3(-0.25 * side, 0.2, 1.0)).slide(fore).normalized()
		if hand.haft == Vector3.ZERO:
			if hand.face != Vector3.ZERO:
				haft = fore.cross(-hand.face).normalized() * side
			var kept := hand.grain.slide(fore).normalized()
			hand.grain = haft if kept == Vector3.ZERO else kept.rotated(fore, clampf(kept.signed_angle_to(haft, fore) * 0.25, -WRIST_SPIN, WRIST_SPIN))
			haft = hand.grain
		else:
			hand.grain = haft
		var held := fore.slide(haft).normalized()
		if held.dot(fore) < cos(WRIST_TURN):
			held = fore.slerp(held, clampf(WRIST_TURN / maxf(fore.angle_to(held), 0.01), 0.0, 1.0)).normalized()
			haft = haft.slide(held).normalized()
		hand.way = hand.way.slerp(held, 0.4).normalized() if hand.way.dot(held) > -0.95 else held
		haft = haft.slide(hand.way).normalized()
		var rest_down := _own(down, side)
		var rest_out := Vector3(side, 0, 0)
		var out := haft.cross(hand.way) * side
		var turn := Basis(out, haft, hand.way) * Basis(rest_out, along, rest_down).inverse()
		var grip := _own(WRIST, side) + rest_down * PALM
		var palm := Transform3D(turn, hand.pos) * Transform3D(Basis.IDENTITY, -grip)
		var wrist := palm * _own(WRIST, side)
		var hinge := _untwist(hand, wrist - top, chest.basis * Vector3(1.0 * side, -0.3, -0.4))
		hand.limb.turn_to(_untwist(hand, wrist - top, hand.limb.heading()))
		hand.limb.pose(top, wrist, hinge, Vector3.RIGHT, PI)
		var mark := "_l" if i == 0 else "_r"
		_move("upper" + mark, hand.limb.upper.transform * _laid["arm%d" % i][0])
		_move("cap" + mark, chest * about(_own(SHOULDER, side), Basis(Quaternion.IDENTITY.slerp(_swung(hand, wrist - top), CAP_SHARE))))
		_move("fore" + mark, hand.limb.lower.transform * _laid["arm%d" % i][1])
		_move("hand" + mark, palm)
		hand.palm = palm
		_close_fingers(hand, mark)


func _swung(hand: Hand, reach: Vector3) -> Quaternion:
	return Quaternion(_own(WRIST - SHOULDER, hand.side).normalized(), chest.basis.orthonormalized().inverse() * reach.normalized())


func _untwist(hand: Hand, reach: Vector3, pole: Vector3) -> Vector3:
	var axis := reach.normalized()
	var plain := (chest.basis.orthonormalized() * (_swung(hand, reach) * _own(ELBOW - SHOULDER, hand.side))).slide(axis).normalized()
	if pole.slide(axis).length() < 0.05:
		return plain
	return plain.rotated(axis, clampf(plain.signed_angle_to(pole.slide(axis), axis), -TWIST_MOST, TWIST_MOST))


static func _spot(at: Vector3) -> Vector3:
	var down := (WRIST - ELBOW).normalized()
	return WRIST + down * (PALM + at.y) + Vector3.RIGHT * at.x + down.cross(Vector3.RIGHT).normalized() * at.z


func _give_fingers(hand: Hand) -> void:
	var chains := FINGERS.map(func(along: float) -> Array: return CHAIN.map(func(at: Vector2) -> Vector3: return _spot(Vector3(at.x, at.y, along))))
	hand.grip = Grip.new(chains, -(WRIST - ELBOW).normalized().cross(Vector3.RIGHT).normalized(), OPEN)
	hand.grip.wrap(_spot(STONE), STONE_WIDE)
	var thumb := [_spot(Vector3(0.3, -0.5, 0.95)), _spot(Vector3(-0.6, -0.35, 0.95)), _spot(Vector3(-1.05, 0.35, 0.4))]
	hand.thumb = [Grip.aim(thumb, [_spot(Vector3(-0.1, 0.2, 2.2)), _spot(Vector3(-0.7, 0.9, 3.4))]), Grip.aim(thumb, [_spot(Vector3(-0.7, 0.3, 1.9)), _spot(Vector3(-2.0, 1.3, 1.9))])]


func _close_fingers(hand: Hand, mark: String) -> void:
	hand.grip.close(hand.open, hand.held, 0.35)
	var flip := Transform3D(Basis.from_scale(Vector3(hand.side, 1, 1)))
	for f in FINGERS.size():
		for i in 3:
			_move("digit%d%d%s" % [f, i, mark], hand.palm * flip * hand.grip.bone(f, i) * flip)
	for i in 2:
		var turn := Transform3D.IDENTITY.interpolate_with(hand.thumb[0][i], hand.open).interpolate_with(hand.thumb[1][i], hand.held)
		_move("digit4%d%s" % [i, mark], hand.palm * flip * turn * flip)


func grasp(hand: Hand) -> Transform3D:
	return Transform3D(hand.palm.basis.orthonormalized(), hand.palm * _own(_spot(STONE), hand.side))


func break_axe() -> Node3D:
	var whole: MeshInstance3D = axe.get_child(0)
	var shaft := Node3D.new()
	var rest := MeshInstance3D.new()
	rest.mesh = _cut(whole.mesh, false)
	rest.material_override = whole.material_override
	rest.layers = whole.layers
	shaft.add_child(rest)
	whole.mesh = _cut(whole.mesh, true)
	for part: Node3D in [axe, shaft]:
		for i in SPLINTERS:
			var a := TAU * i / SPLINTERS
			var spike := CylinderMesh.new()
			spike.top_radius = 0.0
			spike.bottom_radius = 0.2
			spike.height = 0.9 + 0.5 * (i % 3)
			spike.radial_segments = 4
			var up := 1.0 if part == shaft else -1.0
			Build.add(part, spike, Build.paint(Color("8a6a48")), Vector3(cos(a) * 0.24, SNAP + up * spike.height * 0.4, sin(a) * 0.24), Vector3(0.12 * sin(a), 0, PI * float(up < 0.0) - 0.12 * cos(a))).layers = Build.WORLD | Build.ACTORS
	add_child(shaft)
	return shaft


static func _cut(mesh: Mesh, upper: bool) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var spots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var all := PackedInt32Array(arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] else range(spots.size()))
	var kept := PackedInt32Array()
	for i in range(0, all.size(), 3):
		if (spots[all[i]].y + spots[all[i + 1]].y + spots[all[i + 2]].y > SNAP * 3.0) == upper:
			kept.append_array(all.slice(i, i + 3))
	arrays[Mesh.ARRAY_INDEX] = kept
	var half := ArrayMesh.new()
	half.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, mesh.surface_get_format(0) & (0xfff << Mesh.ARRAY_FORMAT_CUSTOM_BASE))
	return half


func lay_axe(blade: Vector3, grip: Vector3, normal: Vector3) -> void:
	var y := (blade - grip).normalized()
	var z := normal.slide(y).normalized()
	axe.transform = Transform3D(Basis(y.cross(z), y, z), blade - y * LONG)
