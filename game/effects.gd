extends Node3D

const Build = preload("res://build.gd")
const Particles = preload("res://particles.gd")
const ZONE = preload("res://shaders/zone.gdshader")
const STAR = preload("res://assets/fx/star_08.png")
const FLARE = preload("res://assets/fx/flare_01.png")
const FALL := 0.022
const FLASH_KNEE := 6.0
const VAST := 6.0
const SCRATCH_FRAMES := 900
const SLOWED := ["warning", "rock", "boulder"]

static var CLOD := Build.stone(Color("6f665b"))

var main: Node3D
var _items: Array[Dictionary] = []
var _rocks: Array[Mesh] = []
var _rock_paint: Material


func _ready() -> void:
	_rock_paint = Build.stone(Color("9a948d"))
	var bits := Build.parts("res://assets/city/street_bits.glb")
	for title in ["Rock0", "Rock1", "Rock2"]:
		_rocks.append(bits[title].get_child(0).mesh)
	for title: String in bits:
		bits[title].free()


func tick() -> void:
	for item: Dictionary in _items.duplicate():
		if not is_instance_valid(item.node) or item.node.is_queued_for_deletion():
			_items.erase(item)
			continue
		if item.kind in SLOWED and main.titan.lagging():
			continue
		item.t += 1
		if item.step.call(item.t, item.node):
			item.node.queue_free()
			_items.erase(item)


func clear(kinds: Array) -> void:
	for item in _items.filter(func(i: Dictionary) -> bool: return i.kind in kinds):
		if is_instance_valid(item.node):
			item.node.queue_free()
		_items.erase(item)


func drop(nodes: Array) -> void:
	for item in _items.filter(func(i: Dictionary) -> bool: return is_instance_valid(i.node) and i.node in nodes):
		item.node.queue_free()
		_items.erase(item)


func count(kind: String) -> int:
	return _items.filter(func(i: Dictionary) -> bool: return i.kind == kind).size()


func spray(title: String, pos: Vector3, size := 1.0, tint := Color.WHITE, way := Vector3.UP) -> void:
	var node := Particles.make(title, size, tint)
	node.one_shot = true
	node.explosiveness = 0.96
	node.position = pos
	node.quaternion = Quaternion(Vector3.UP, way.normalized()) if way.normalized().dot(Vector3.UP) > -0.99 else Quaternion(Vector3.RIGHT, PI)
	node.emitting = true
	var frames := int(node.lifetime * 60.0) + 12
	_track("bit", node, func(t: int, _node: Node3D) -> bool: return t >= frames)


func flash(pos: Vector3, size: float, color := Color.WHITE, picture: Texture2D = STAR, frames := 7) -> void:
	size = minf(size, FLASH_KNEE + (size - FLASH_KNEE) * 0.4)
	var paint := Build.paint(Color(color * 1.3, 0.99), true)
	paint.albedo_texture = picture
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	paint.no_depth_test = true
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var node := Build.add(self, quad, paint, pos)
	_track("bit", node, func(t: int, star: Node3D) -> bool:
		star.scale = Vector3.ONE * (0.6 + 0.55 * t / frames)
		paint.albedo_color.a = 1.0 - float(t) / frames
		return t >= frames)


func cut(pos: Vector3, tilt: float, size: float) -> void:
	var white := Build.paint(Color(1.7, 1.6, 1.55), true)
	white.no_depth_test = true
	var red := Build.paint(Color(2.6, 0.12, 0.35), true)
	red.no_depth_test = true
	red.render_priority = -1
	var blade := PrismMesh.new()
	blade.size = Vector3(1.0, 0.5, 0.01)
	var node := Node3D.new()
	node.transform = Transform3D(main._camera.basis * Basis(Vector3.BACK, tilt), pos)
	for side: float in [0.0, PI]:
		Build.add(node, blade, red, Vector3(0, 0.25 if side == 0.0 else -0.25, 0), Vector3(0, 0, side)).scale = Vector3(1.12, 1.0, 1.0)
		Build.add(node, blade, white, Vector3(0, 0.12 if side == 0.0 else -0.12, 0.02), Vector3(0, 0, side)).scale = Vector3(1.0, 0.5, 1.0)
	_track("bit", node, func(t: int, line: Node3D) -> bool:
		var u := t / 11.0
		var across: Basis = main._camera.basis * Basis(Vector3.BACK, tilt)
		line.basis = across.scaled_local(Vector3(size * (0.55 + 0.45 * sqrt(u)), maxf(1.0 * (1.0 - u), 0.01), 1.0))
		return t >= 11)


func blade(node: Node3D, from: Transform3D, to: Vector3) -> void:
	_track("bit", node, func(t: int, sword: Node3D) -> bool:
		var u := minf(t / 34.0, 1.0)
		var stuck := Basis(Vector3.RIGHT, PI + 0.35)
		sword.transform = Transform3D((stuck * Basis(Vector3.RIGHT, (1.0 - u) * 15.0)).scaled_local(from.basis.get_scale()), from.origin.lerp(to, u) + Vector3.UP * 14.0 * u * (1.0 - u))
		if t == 34:
			spray("dust_ring", Build.flat(to), 0.6)
			spray("sparks", to, 0.7)
			main.sfx.play("cut")
		return false)


func wave(pos: Vector3, radius: float, color := Color.WHITE) -> void:
	var paint := Build.paint(Color(color, 0.9), true)
	var node := Build.add(self, Build.hoop(0.9, 1.0), paint, pos)
	_track("bit", node, func(t: int, ring: Node3D) -> bool:
		var size := radius * (1.0 - pow(1.0 - t / 16.0, 3))
		ring.scale = Vector3(size, 0.6, size)
		paint.albedo_color.a = 0.9 * (1.0 - t / 16.0)
		return t >= 16)


func rocks(pos: Vector3, amount: int, speed: float, size := 0.6, color := Color.WHITE) -> void:
	var paint := _rock_paint if color == Color.WHITE else Build.paint(color)
	for i in amount:
		var way := Vector3(randf_range(-1, 1), randf_range(0.7, 1.9), randf_range(-1, 1)) * speed
		var spin := Vector3(randf(), randf(), randf()) * 0.4
		var node := Build.add(self, _rocks.pick_random(), paint, pos + Vector3(way.x, 0.4, way.z) * 2.0, spin * TAU)
		node.scale = Vector3.ONE * randf_range(0.35, 1.0) * size
		toss(node, way, spin, 95)


func toss(node: Node3D, way: Vector3, spin: Vector3, frames := 70) -> void:
	if node.get_parent() != self:
		node.reparent(self)
	var full := node.scale
	var state := {way = way}
	_track("bit", node, func(t: int, prop: Node3D) -> bool:
		state.way.y -= FALL
		prop.position += state.way
		prop.rotation += spin
		if prop.position.y < 0.15 and state.way.y < 0.0:
			prop.position.y = 0.15
			state.way *= Vector3(0.5, -0.35, 0.5)
		prop.scale = full * clampf((frames - t) / 18.0, 0.05, 1.0)
		return t >= frames)


func keep(node: Node3D, way: Vector3, spin: Vector3, low: float) -> void:
	var state := {way = way, spin = spin}
	_track("bit", node, func(_t: int, prop: Node3D) -> bool:
		if state.way == Vector3.ZERO:
			return false
		state.way.y -= FALL
		prop.position += state.way
		prop.rotation += state.spin
		if prop.position.y < low and state.way.y < 0.0:
			prop.position.y = low
			spray("dust_ring", Build.flat(prop.position), 0.7)
			main.sfx.play("rock")
			state.spin *= 0.4
			state.way = state.way * Vector3(0.5, -0.4, 0.5) if absf(state.way.y) > 0.12 else Vector3.ZERO
		return false)


func dent(pos: Vector3, out: Vector3, radius: float) -> void:
	var node := crater(pos, radius)
	node.remove_meta("half")
	node.transform = Transform3D(Basis(Quaternion(Vector3.UP, out)), pos + out * 0.12)


func crater(pos: Vector3, radius: float, ember := Color(1.0, 0.45, 0.05)) -> Node3D:
	var node := _zone(pos, Vector2(radius, radius) * 1.15, false)
	var slabs: Array[MeshInstance3D] = []
	for i in int(radius * 3.2):
		var a := TAU * i / int(radius * 3.2) + randf() * 0.3
		var slab := Build.add(node, _rocks.pick_random(), _rock_paint, Vector3(cos(a), 0, sin(a)) * radius * randf_range(0.62, 0.95), Vector3(randf_range(-0.6, 0.6), -a, 0.5))
		slab.scale = Vector3(randf_range(0.9, 1.7), 0.6, randf_range(0.7, 1.3)) * clampf(radius / 3.0, 0.45, 1.0)
		slabs.append(slab)
	var paint: ShaderMaterial = node.get_meta("paint")
	paint.set_shader_parameter("cooled", 0.01)
	paint.set_shader_parameter("ember_color", Vector3(ember.r, ember.g, ember.b))
	_track("bit", node, func(t: int, _node: Node3D) -> bool:
		paint.set_shader_parameter("cooled", clampf(t / 260.0, 0.01, 1.0))
		for slab in slabs:
			slab.position.y = -0.5 * maxf(t - 200, 0) / 60.0
		return t >= 260)
	return node


func scratch(at: Vector3, way: Vector3, long: float, wide := 3.0) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/scratch.gdshader")
	paint.set_shader_parameter("seed", randf() * 50.0)
	paint.render_priority = -1
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(wide, long)
	var node := Build.add(self, sheet, paint, Build.flat(at) + Vector3.UP * (0.03 + randf() * 0.015), Vector3(0, atan2(way.x, way.z), 0))
	spray("step_dust", at, 1.6)
	_track("bit", node, func(t: int, _node: Node3D) -> bool:
		paint.set_shader_parameter("left", clampf((SCRATCH_FRAMES - t) / 90.0, 0.0, 1.0))
		return t >= SCRATCH_FRAMES)


func hole(at: Vector3, size: float, held: Callable) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/hole.gdshader")
	paint.set_shader_parameter("seed", randf() * 50.0)
	paint.render_priority = 1
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE * size * 2.0
	var node := Node3D.new()
	Build.add(node, sheet, paint)
	node.position = Build.flat(at) + Vector3.UP * (0.045 + randf() * 0.015)
	for i in 7:
		var a := TAU * (i + randf() * 0.6) / 7.0
		var clod := Build.add(node, _rocks.pick_random(), CLOD, Vector3(cos(a), 0.0, sin(a)) * size * randf_range(0.66, 0.86), Vector3(randf() * TAU, a, 0.4))
		clod.scale = Vector3.ONE * size * randf_range(0.12, 0.27)
	rocks(at, 3, 0.16, 0.45)
	spray("step_dust", at, 1.2)
	var state := {left = SCRATCH_FRAMES, held = true}
	_track("bit", node, func(_t: int, _node: Node3D) -> bool:
		state.held = state.held and held.call()
		state.left -= int(not state.held)
		paint.set_shader_parameter("left", clampf(state.left / 90.0, 0.0, 1.0))
		node.scale.y = clampf(state.left / 90.0, 0.05, 1.0)
		return state.left <= 0)


func fissure(at: Vector3, way: Vector3, power: float) -> void:
	var steps := 3 + int(5.0 * power)
	_track("bit", Node3D.new(), func(t: int, _node: Node3D) -> bool:
		if t % 3 != 1:
			return false
		var i := t / 3
		var spot := at + way * (1.0 + 1.6 * i) + way.cross(Vector3.UP) * randf_range(-0.6, 0.6)
		crater(spot, 1.0 + 0.7 * power, Build.GASH)
		spray("plume", spot, 0.25 + 0.25 * power)
		spray("embers", spot, 0.7, Color("ff5a78"))
		rocks(spot, 2, 0.24, 0.8)
		main.jolt(0.12 + 0.12 * power)
		if i < steps - 1:
			return false
		spray("debris", spot, 0.5 + 0.5 * power)
		main.sfx.play("rock")
		return true)


func _zone(pos: Vector3, half: Vector2, lane: bool, element := "") -> Node3D:
	var node := Node3D.new()
	node.position = Build.flat(pos) + Vector3(0, 0.06 + randf() * 0.02, 0)
	var paint := ShaderMaterial.new()
	paint.shader = ZONE
	paint.set_shader_parameter("half_size", half)
	paint.set_shader_parameter("lane", lane)
	if element != "":
		paint.set_shader_parameter("hue", Build.hue(element))
		paint.set_shader_parameter("bleach", 0.08)
	paint.set_shader_parameter("fill", 0.0)
	paint.set_shader_parameter("veil", 0.42 if lane and half.y > VAST else 1.0)
	var sheet := PlaneMesh.new()
	sheet.size = half * 2.0
	Build.add(node, sheet, paint)
	node.set_meta("paint", paint)
	node.set_meta("half", half)
	node.set_meta("lane", lane)
	return node


func _track(kind: String, node: Node3D, step: Callable) -> void:
	if not node.is_inside_tree():
		add_child(node)
	_items.append({kind = kind, node = node, t = 0, step = step})
