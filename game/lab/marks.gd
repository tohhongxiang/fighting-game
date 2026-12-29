extends Control

const Build = preload("res://build.gd")
const FONT = preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const HIT := Color("ffcf5a")
const HERO := Color("5fe0ff")
const SOLID := Color("ff6a5a")
const HURT := Color("ff2f45")
const EDGE := Color("b6f36a")
const ARC := 40
const STAYS := 12

var main: Node3D
var zones := false
var plan := false
var harm := false

var _areas: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	visible = zones or plan or harm
	queue_redraw()


func note(areas: Array) -> void:
	for area in _areas:
		area.age += 1
	_areas = _areas.filter(func(a: Dictionary) -> bool: return a.age < STAYS)
	for shape: Array in areas:
		_areas.append({shape = shape, age = 0})
	areas.clear()


func forget() -> void:
	_areas.clear()


func _draw() -> void:
	var eye := get_viewport().get_camera_3d()
	if not eye:
		return
	if harm:
		for area in _areas:
			_area(eye, area.shape, Color(HURT, 1.0 - float(area.age) / STAYS))
	if zones:
		for target: Dictionary in main.titan.targets():
			for tilt: Basis in [Basis.IDENTITY, Basis(Vector3.RIGHT, PI / 2.0), eye.global_basis * Basis(Vector3.RIGHT, PI / 2.0)]:
				_ring(eye, target.pos, target.radius, HIT, tilt)
			_name(eye, target.pos, target.part, HIT)
		_ring(eye, main.player.position + Vector3.UP * 0.05, main.Player.RADIUS, HERO)
		_name(eye, main.player.position + Vector3.UP * 2.3, "hero", HERO)
	if plan:
		for spot: Vector3 in main.titan.solids():
			_ring(eye, Build.flat(spot) + Vector3.UP * 0.1, main.titan.BLOCK, SOLID)
		for block: Array in main.arena.blocks():
			_ring(eye, block[0] + Vector3.UP * 0.1, block[1], SOLID)
		var line: PackedVector2Array = main.outline
		for i in line.size():
			_line(eye, Vector3(line[i - 1].x, 0.1, line[i - 1].y), Vector3(line[i].x, 0.1, line[i].y), EDGE)


func _area(eye: Camera3D, shape: Array, color: Color) -> void:
	var up := Vector3.UP * 0.15
	if shape[0] == "disc":
		_ring(eye, Build.flat(shape[1]) + up, shape[2], color)
		return
	var from := Build.flat(shape[1]) + up
	var to := Build.flat(shape[2]) + up
	var side: Vector3 = (to - from).normalized().cross(Vector3.UP) * shape[3]
	_line(eye, from + side, to + side, color)
	_line(eye, from - side, to - side, color)
	if shape[0] == "pill":
		_ring(eye, from, shape[3], color)
		_ring(eye, to, shape[3], color)
	else:
		_line(eye, from + side, from - side, color)
		_line(eye, to + side, to - side, color)


func _ring(eye: Camera3D, at: Vector3, radius: float, color: Color, tilt := Basis.IDENTITY) -> void:
	for i in ARC:
		var a := TAU * i / ARC
		var b := TAU * (i + 1) / ARC
		_line(eye, at + tilt * Vector3(cos(a), 0, sin(a)) * radius, at + tilt * Vector3(cos(b), 0, sin(b)) * radius, color)


func _line(eye: Camera3D, from: Vector3, to: Vector3, color: Color) -> void:
	if not eye.is_position_behind(from) and not eye.is_position_behind(to):
		draw_line(eye.unproject_position(from), eye.unproject_position(to), color, 2.5 if color.r == HURT.r and color.b == HURT.b else 1.5, true)


func _name(eye: Camera3D, at: Vector3, words: String, color: Color) -> void:
	if eye.is_position_behind(at):
		return
	var spot := eye.unproject_position(at) - Vector2(FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x / 2.0, -6)
	draw_string_outline(FONT, spot, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color("0e0b1a"))
	draw_string(FONT, spot, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, color)
