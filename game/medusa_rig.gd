extends "res://rig.gd"

const Build = preload("res://build.gd")
const Hide = preload("res://hide.gd")
const Neck = preload("res://neck.gd")
const Spine = preload("res://spine.gd")
const Hand = preload("res://medusa_hand.gd")
const Asp = preload("res://medusa_asp.gd")
const WAIST := Vector3(0, 5.0, 0.1)
const RIBS := Vector3(0, 7.6, 0.2)
const NAPE := Vector3(0, 11.0, 0.1)
const PIVOT := Vector3(0, 12.1, 0.45)
const JAW := Vector3(0, 0.85, 0.05)
const HEAD := 1.22
const BROW := Vector3(0, 2.9, 1.75)
const EYES := Vector3(0, 1.98, 1.7)
const LOOK_LEAST := 0.4
const SINK := 0.9
const BARE := 34.0
const VEIL_INK = preload("res://shaders/veil_ink.gdshader")
const LINK := 3.2
const LINKS := 20
const ROOT := Vector3(0, 4.4, -0.2)
const HAIR := [
	[0.0, 3.9, 0.4, 0.0, 1.0, 0.25], [-0.75, 3.75, 0.2, -0.45, 1.0, 0.2], [0.75, 3.75, 0.2, 0.45, 1.0, 0.2], [-1.25, 3.2, 0.0, -1.0, 0.75, 0.1], [1.25, 3.2, 0.0, 1.0, 0.75, 0.1],
	[-1.45, 2.4, -0.4, -1.2, 0.15, 0.0], [1.45, 2.4, -0.4, 1.2, 0.15, 0.0], [-0.5, 3.7, -0.7, -0.3, 1.0, -0.5], [0.5, 3.7, -0.7, 0.3, 1.0, -0.5], [-1.15, 1.7, -0.9, -1.0, -0.5, -0.3], [1.15, 1.7, -0.9, 1.0, -0.5, -0.3],
]

static var VEILED := {Hide.HIDE: _veiled(Hide.HIDE), Hide.NECK: _veiled(Hide.NECK), Hide.HORN: _veiled(Hide.HORN), Hide.NECK_INK: _veiled(Hide.NECK_INK)}

var hands: Array[Hand] = [Hand.new(-1.0), Hand.new(1.0)]
var asps: Array[Asp] = []
var chest := Transform3D.IDENTITY
var head := Transform3D.IDENTITY
var tail := Neck.new()
var yaws := PackedFloat32Array()
var pitches := PackedFloat32Array()
var facing := 0.0
var crown: Node3D
var blade: Node3D

var _parts := {}
var _seat := ROOT
var _skull: Node3D
var _jaw: Node3D
var _spine: Spine
var _hide := Hide.new("gorgon")
var _scales := Hide.new("serpent")
var _glow := OmniLight3D.new()
var _wounds: Array[Node3D] = []
var _socket := Build.shade(preload("res://shaders/socket.gdshader"), {pit = true})
var _ichor := Build.shade(_socket.shader)
var _blind := false


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for hand in hands:
		hand.free_limb()
	for title: String in _parts:
		if is_instance_valid(_parts[title]) and not _parts[title].is_inside_tree():
			_parts[title].free()


func build() -> void:
	_load("res://assets/medusa/body.glb")
	_hide.wear(_rig)
	_hide.crack(_rig, {chest = 4.8, upper_l = 3.4, upper_r = 3.4})
	_parts = Build.parts("res://assets/medusa/parts.glb")
	_skull = _worn("Head", self, _hide)
	_jaw = _worn("Jaw", _skull, _hide)
	crown = _worn("Crown", _skull, _hide)
	_wounds = [_worn("Torn", _skull, _hide)]
	for mesh: MeshInstance3D in _wounds[0].get_children():
		mesh.material_override.set_shader_parameter("meat", Color("300709"))
		mesh.material_override.set_shader_parameter("glow", Color("3c0a05"))
	for title: String in ["Pits", "Tears"]:
		var node: Node3D = _parts[title]
		_skull.add_child(node)
		_wounds.append(node)
		for mesh: MeshInstance3D in node.get_children():
			mesh.material_override = _socket if title == "Pits" else _ichor
			mesh.layers = Build.WORLD | Build.ACTORS
	bleed(0.0, false)
	blade = _worn("Blade", self, _scales)
	_spine = _scales.string(self, _parts.Tail, 1.0)
	_spine.material_override.next_pass.set_shader_parameter("bare", BARE)
	tail.length = 100.0
	yaws.resize(LINKS)
	pitches.resize(LINKS)
	_glow.light_color = Color("ffbe2e")
	_glow.omni_range = 14.0
	_glow.position = Vector3(0, 1.9, 3.2)
	_skull.add_child(_glow)
	for i in HAIR.size():
		var asp := Asp.new()
		var row: Array = HAIR[i]
		asp.id = i
		asp.root = Vector3(row[0], row[1] - 0.25, row[2]) * HEAD
		asp.way = Vector3(row[3], row[4], row[5]).normalized()
		add_child(asp)
		asp.build(_parts)
		asps.append(asp)
	for paint in _paints():
		paint.shader = VEILED.get(paint.shader, paint.shader)
		if paint.next_pass is BaseMaterial3D:
			paint.next_pass = Build.shade(VEIL_INK, {width = paint.next_pass.grow_amount})
		elif paint.next_pass:
			paint.next_pass.shader = VEILED[paint.next_pass.shader]


func _worn(title: String, parent: Node3D, hide: Hide) -> Node3D:
	var node: Node3D = _parts[title]
	parent.add_child(node)
	hide.wear(node, false, Hide.INK if parent == self and title == "Blade" else Hide.INK / HEAD)
	return node


func torso(at: Vector3, lift: float, lean: Vector3, crest: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, facing + lean.y * 0.4), at + Vector3.UP * lift) * about(WAIST, Basis.from_euler(lean * 0.5)) * about(RIBS, Basis.from_euler(crest * 0.5))


func hold(at: Vector3, lift: float, lean: Vector3, crest: Vector3, breath: float) -> void:
	var body := Transform3D(Basis(Vector3.UP, facing + lean.y * 0.4), at + Vector3.UP * lift)
	var spine := body * about(WAIST, Basis.from_euler(lean * 0.5))
	_seat = body * ROOT
	chest = spine * about(RIBS, Basis.from_euler(crest * 0.5).scaled_local(Vector3.ONE * (1.0 + breath)))
	_begin_pose()
	_move("hips", body)
	_move("spine", spine)
	_move("chest", chest)


func pose(look: Vector3, jaw: float, stone: float, looks: Dictionary) -> void:
	for title: String in looks:
		_hide.tell(title, looks[title])
		_scales.tell(title, looks[title])
	_hide.tell("stone", stone)
	_scales.tell("stone", stone * 1.6)
	var ahead := chest.basis.orthonormalized()
	var own := ahead.inverse() * look
	var turn := Vector3(clampf(-atan2(own.y, maxf(own.z, LOOK_LEAST)), -1.2, 0.7), clampf(atan2(own.x, maxf(own.z, LOOK_LEAST)), -1.0, 1.0), 0)
	var neck := chest * about(NAPE, Basis.from_euler(turn * 0.45))
	_move("neck", neck)
	head = Transform3D(ahead * Basis.from_euler(turn), neck * PIVOT)
	_skull.transform = Transform3D(head.basis * HEAD, head.origin)
	_jaw.transform = Transform3D(Basis(Vector3.RIGHT, jaw), JAW) * Transform3D(Basis.IDENTITY, -JAW)
	_glow.light_energy = 7.0 * looks.heat * looks.heat * randf_range(0.6, 1.1) if _blind else (0.6 + 7.0 * looks.heat * looks.heat) * looks.gleam
	for paint: ShaderMaterial in [_socket, _ichor]:
		paint.set_shader_parameter("heat", looks.heat)
		paint.set_shader_parameter("stone", stone)
	for hand in hands:
		hand.yaw = facing
		var bones := hand.bones(chest)
		for title: String in bones:
			_move(title + ("_l" if hand.side < 0.0 else "_r"), bones[title])
	_hide.wound(_rig, {hand_l = 1.0 - hands[0].health / Hand.HEALTH, hand_r = 1.0 - hands[1].health / Hand.HEALTH})
	_end_pose()
	for asp in asps:
		for title: String in looks:
			asp.tell(title, looks[title])
		asp.pose(head, clampf(stone * 3.0 - 1.6, 0.0, 1.4))


func bleed(run: float, blind: bool) -> void:
	_blind = blind
	_skull.get_node("HeadEyes").visible = not blind
	_wounds[0].visible = blind
	_wounds[1].visible = blind
	_wounds[2].visible = run > 0.0
	_ichor.set_shader_parameter("run", run)


func veil(power: float) -> void:
	for paint in _paints():
		paint.set_shader_parameter("veil", power)
		if paint.next_pass:
			paint.next_pass.set_shader_parameter("veil", power)


func _paints() -> Array[ShaderMaterial]:
	var list := _hide.paints + _scales.paints
	for asp in asps:
		list += asp._hide.paints
	return list


static func _veiled(shader: Shader) -> Shader:
	var cut := Shader.new()
	cut.code = shader.code.replace("render_mode", "#define VEIL\nrender_mode").replace('#include "', '#include "res://shaders/')
	return cut


func root() -> Vector3:
	return _seat


func face(at: Vector3) -> Vector3:
	return head * (at * HEAD)


static func way(yaw: float, pitch: float) -> Vector3:
	return Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))


static func girth(i: float) -> float:
	return 0.34 + 2.0 * smoothstep(0.0, 33.0, i * 2.0)


func read(path: PackedVector3Array, first: int) -> void:
	for i in range(first, LINKS):
		var gap := path[i + 1] - path[i]
		var yaw := atan2(gap.x, gap.z)
		yaws[i] = yaw if i == 0 else yaws[i - 1] + wrapf(yaw - yaws[i - 1], -PI, PI)
		pitches[i] = asin(clampf(gap.y / maxf(gap.length(), 0.01), -1.0, 1.0))


func coil(from: Vector3, yaw: PackedFloat32Array, pitch: PackedFloat32Array) -> PackedVector3Array:
	var line := PackedVector3Array([from])
	for i in LINKS:
		var next := line[i] + way(yaw[i], pitch[i]) * LINK
		if pitch[i] < 0.02:
			next.y = minf(next.y, line[i].y - SINK)
		next.y = maxf(next.y, girth(LINKS - i - 1) * 0.8)
		line.append(next)
	return line


func drag(from: Vector3) -> void:
	lay(coil(from, yaws, pitches))


func lay(path: PackedVector3Array) -> void:
	var line := path.duplicate()
	line.reverse()
	tail.joints = line
	var backs := PackedVector3Array()
	backs.resize(LINKS + 1)
	var back := -chest.basis.z
	for i in range(LINKS - 1, -1, -1):
		var y := (line[i] - line[i + 1]).normalized()
		back = (back * 0.5 + Vector3.UP * 0.5 * (1.0 - absf(y.y) * 0.9)).slide(y).normalized()
		backs[i] = back
	backs[LINKS] = backs[LINKS - 1]
	tail.backs = backs
	_spine.bend(tail)
	var tip := (line[0] - line[1]).normalized()
	blade.transform = Transform3D(Basis(tip.cross(backs[0]).normalized(), tip, backs[0]) * Basis(Vector3.RIGHT, PI), line[0] - tip * 0.6)
