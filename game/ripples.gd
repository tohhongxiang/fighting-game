extends RefCounted

const MANY := 64
const PUSH := 0.3
const ENTER := 0.12
const BEAT := 24.0
const BEATS := 3.0
const RINGING := 0.16
const SKIN := 0.4
const SPLASH := 22

var area: Rect2

var _maps: Array[DrawableTexture2D] = []
var _cells: Vector2i
var _paint := ShaderMaterial.new()
var _bodies := {}
var _fed := {}
var _marks: Array[Vector4] = []
var _froths: Array[Vector4] = []
var _pulses: Array[Dictionary] = []
var _aloft := {}


func _init(place: Rect2, cells: Vector2i, open: Vector4) -> void:
	area = place
	_cells = cells
	if DisplayServer.get_name() == "headless":
		return
	_paint.shader = preload("res://shaders/ripple.gdshader")
	_paint.set_shader_parameter("size", area.size)
	_paint.set_shader_parameter("open", open)
	for i in 2:
		var map := DrawableTexture2D.new()
		map.setup(cells.x, cells.y, DrawableTexture2D.DRAWABLE_FORMAT_RGBAH, Color(0, 0, 0, 1), false)
		_maps.append(map)


func wade(key: Variant, at: Vector3, radius: float) -> void:
	_fed[key] = Vector3(at.x, at.z, radius)


func drop(at: Vector3, strength: float, radius := 1.6, foam := SPLASH) -> void:
	_pulses.append({at = Vector2(at.x, at.z), power = strength, wide = radius, foam = foam, t = 0})


func caught(items: Array[Dictionary]) -> Array[Node3D]:
	var aloft := {}
	var wet: Array[Node3D] = []
	for item: Dictionary in items:
		if not is_instance_valid(item.node) or not item.node.visible or not area.has_point(Vector2(item.node.position.x, item.node.position.z)):
			continue
		if item.node.position.y > SKIN:
			aloft[item.node] = true
		elif _aloft.has(item.node):
			wet.append(item.node)
	_aloft = aloft
	return wet


func tick(paints: Array) -> void:
	_marks.clear()
	_froths.clear()
	for pulse: Dictionary in _pulses.duplicate():
		pulse.t += 1
		if pulse.t < pulse.foam:
			_froth(pulse.at, pulse.wide * (0.8 + 0.07 * minf(pulse.t, SPLASH)), clampf(absf(pulse.power) * 0.22, 0.0, 0.2))
		var u := minf(pulse.t / (BEAT * BEATS), 1.0)
		_mark(pulse.at, pulse.wide, pulse.power * RINGING * cos(TAU * pulse.t / BEAT) * (1.0 - u) * (1.0 - u))
		if pulse.t >= maxf(pulse.foam, BEAT * BEATS):
			_pulses.erase(pulse)
	for key: Variant in _bodies.keys():
		if not _fed.has(key):
			_fed[key] = Vector3(_bodies[key].x, _bodies[key].y, 0.0)
	for key: Variant in _fed:
		_move(key, _fed[key])
	_fed.clear()
	if not _maps.is_empty():
		_send("marks", _marks)
		_send("froths", _froths)
		_maps[1].blit_rect(Rect2i(Vector2i.ZERO, _cells), _maps[0], Color.WHITE, 0, _paint)
		_maps.reverse()
		for paint: ShaderMaterial in paints:
			paint.set_shader_parameter("ripples", _maps[0])


func _send(title: String, list: Array[Vector4]) -> void:
	var full := PackedVector4Array(list)
	full.resize(MANY)
	_paint.set_shader_parameter(title, full)
	_paint.set_shader_parameter("many_" + title, mini(list.size(), MANY))


func _move(key: Variant, to: Vector3) -> void:
	var was: Vector3 = _bodies.get(key, Vector3(to.x, to.y, 0.0))
	to.z = move_toward(was.z, to.z, ENTER)
	if to.z <= 0.0:
		_bodies.erase(key)
		return
	_bodies[key] = to
	var pace := Vector2(was.x, was.y).distance_to(Vector2(to.x, to.y))
	if pace > to.z * 2.0:
		return
	if pace > 0.002 or was.z != to.z:
		_mark(Vector2(was.x, was.y), was.z * 1.5, PUSH * minf(was.z, 1.0))
		_mark(Vector2(to.x, to.y), to.z * 1.5, -PUSH * minf(to.z, 1.0))
	_froth(Vector2(to.x, to.y), to.z * 1.25 + 0.35, 0.004 + clampf(pace * 0.16 + absf(was.z - to.z) * 0.12, 0.0, 0.06))


func _mark(at: Vector2, radius: float, tall: float) -> void:
	if radius > 0.0 and area.grow(radius).has_point(at):
		at -= area.position
		_marks.append(Vector4(at.x, at.y, radius, tall))


func _froth(at: Vector2, radius: float, much: float) -> void:
	if area.grow(radius).has_point(at):
		at -= area.position
		_froths.append(Vector4(at.x, at.y, radius, much))
