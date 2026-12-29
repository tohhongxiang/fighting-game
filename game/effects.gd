extends Node3D

const Build = preload("res://build.gd")
const Particles = preload("res://particles.gd")
const Scars = preload("res://scars.gd")
const ZONE = preload("res://shaders/zone.gdshader")
const STAR = preload("res://assets/fx/star_08.png")
const FLARE = preload("res://assets/fx/flare_01.png")
const SHOCK = preload("res://shaders/shock.gdshader")
const HAZE = preload("res://shaders/haze.gdshader")
const FLASH = preload("res://shaders/flash.gdshader")
const Cap = preload("res://cap.gd")
const Lean = preload("res://lean.gd")
const FALL := 0.022
const FLASH_KNEE := 6.0
const VAST := 9.0
const SCRATCH_FRAMES := 900
const HALO := 0.5
const LAST := 5
const SIGNAL := 12
const TOGETHER := 6
const EASE := 0.15
const EMBER := Color(1.0, 0.45, 0.05)
const DUSTY := ["dust_ring", "roll", "plume", "step_dust", "drag_dust", "pall", "veil"]
const GRITTY := ["debris", "grit"]
const FILLER := ["grit", "step_dust", "veil", "pall", "froth", "mist"]
const BUSY := 70
const BIG := 0.8
const HOLES := 24
const CLODS := 7
const SLOWED := ["warning", "rock", "boulder"]

static var CLOD := Build.stone(Color("6f665b"))

var main: Node3D
var scars: Scars
var _items: Array[Dictionary] = []
var _holes: Array[Dictionary] = []
var _rocks: Array[Mesh] = []
var _rock_paint: Material
var _card := QuadMesh.new()
var _ash: GPUParticles3D


func _ready() -> void:
	_rock_paint = Build.stone(Color("9a948d"))
	var bits := Build.parts("res://assets/city/street_bits.glb")
	for title in ["Rock0", "Rock1", "Rock2"]:
		_rocks.append(bits[title].get_child(0).mesh)
	for title: String in bits:
		bits[title].free()
	scars = Scars.new()
	scars.main = main
	add_child(scars)
	if not Lean.on() and RenderingServer.get_rendering_device() and main._camera.compositor == null:
		main._camera.compositor = Compositor.new()
		main._camera.compositor.compositor_effects = [Cap.new()] as Array[CompositorEffect]


func tick() -> void:
	scars.tick()
	for item: Dictionary in _items.duplicate():
		if not is_instance_valid(item.node) or item.node.is_queued_for_deletion():
			_items.erase(item)
			continue
		if item.kind in SLOWED and main.titan.lagging():
			continue
		for i in 2 if item.kind in SLOWED and main.titan.hasty() else 1:
			item.t += 1
			if item.step.call(item.t, item.node):
				item.node.queue_free()
				_items.erase(item)
				break
	_rank()


func _rank() -> void:
	var marks := _items.filter(func(i: Dictionary) -> bool: return i.kind != "step").map(func(i: Dictionary) -> Variant: return i.node).filter(func(n: Variant) -> bool: return is_instance_valid(n) and n.get_meta("left", 0) > 0)
	var next: int = marks.reduce(func(least: int, n: Node3D) -> int: return mini(least, n.get_meta("left")), 1 << 20)
	for mark: Node3D in marks:
		var later := move_toward(mark.get_meta("later", 0.0), float(mark.get_meta("left") > next + TOGETHER), EASE)
		mark.set_meta("later", later)
		mark.get_meta("paint").set_shader_parameter("later", later)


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
	if title in FILLER and count("spray") > BUSY:
		return
	if tint == Color.WHITE and title in DUSTY:
		tint = scars.land.dust
	elif tint == Color.WHITE and title in GRITTY:
		tint = scars.land.tint
	var node := Particles.make(title, size, tint)
	node.one_shot = true
	node.explosiveness = 0.96
	node.position = pos
	node.quaternion = Quaternion(Vector3.UP, way.normalized()) if way.normalized().dot(Vector3.UP) > -0.99 else Quaternion(Vector3.RIGHT, PI)
	node.emitting = true
	var frames := int(node.lifetime * 60.0) + 12
	_track("spray", node, func(t: int, _node: Node3D) -> bool: return t >= frames)


func flash(pos: Vector3, size: float, color := Color.WHITE, picture: Texture2D = STAR, frames := 7) -> void:
	size = minf(size, FLASH_KNEE + (size - FLASH_KNEE) * 0.4)
	var tint := Color(color * 1.3, 1.0)
	var paint := Build.shade(FLASH, {picture = picture, tint = tint.srgb_to_linear()})
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var node := Build.add(self, quad, paint, pos)
	_track("bit", node, func(t: int, star: Node3D) -> bool:
		star.scale = Vector3.ONE * (0.6 + 0.55 * t / frames)
		paint.set_shader_parameter("tint", Color(tint.srgb_to_linear(), 1.0 - float(t) / frames))
		return t >= frames)


func cut(pos: Vector3, tilt: float, size: float) -> void:
	var white := Build.paint(Color(1.6, 0.8, 0.9), true)
	white.no_depth_test = true
	var red := Build.paint(Color(2.0, 0.1, 0.3), true)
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


func wave(pos: Vector3, radius: float, color := Color.WHITE, life := 0, thick := 1.0) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = SHOCK
	paint.set_shader_parameter("tint", Vector3(color.r, color.g, color.b))
	var bend := 1.5 if life else 3.0
	life = life if life else 16 + int(radius * 0.6)
	paint.set_shader_parameter("thick", thick)
	var node := Scars.ghost(Build.add(self, _sheet(2.0), paint, pos))
	_track("bit", node, func(t: int, ring: Node3D) -> bool:
		var size := maxf(radius * (1.0 - pow(1.0 - float(t) / life, bend)), 0.1)
		ring.scale = Vector3(size, 1.0, size)
		paint.set_shader_parameter("radius", size)
		paint.set_shader_parameter("age", float(t) / life)
		return t >= life)


func tremor(at: Vector3, radius: float, life: int, color := Color.WHITE) -> void:
	wave(at + Vector3.UP * 0.3, radius, color if color != Color.WHITE else scars.land.dust, life, 1.0 + life * 0.03)
	var state := {last = 0.0}
	_track("bit", Node3D.new(), func(t: int, _node: Node3D) -> bool:
		var far := radius * (1.0 - pow(1.0 - float(t) / life, 1.5)) * 0.92
		if t % 3 == 0:
			scars.lift(at, state.last, far, 0.16 * (1.0 - float(t) / life) + 0.05)
			state.last = far
		for i in 1 + life / 40 if t % 2 == 0 else 0:
			var spot := at + Vector3.BACK.rotated(Vector3.UP, randf() * TAU) * far
			if main.clamp_to_street(spot).distance_to(spot) < 2.0 and spot.distance_to(main.player.position) > 5.0:
				spray("veil", spot, 0.7 + life * 0.005)
				spray("grit", spot, 0.5)
		return t >= life)


func warp(pos: Vector3, radius: float) -> void:
	var paint := _haze(true)
	var node := Scars.ghost(Build.add(self, _sheet(2.0), paint, Build.flat(pos) + Vector3.UP * 0.8))
	_track("bit", node, func(t: int, ring: Node3D) -> bool:
		var u := t / 20.0
		var size := maxf(radius * (1.0 - pow(1.0 - u, 2)), 0.1)
		ring.scale = Vector3(size, 1.0, size)
		paint.set_shader_parameter("power", 1.0 - u)
		return t >= 20)


func _haze(ring: bool) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = HAZE
	paint.render_priority = -8
	paint.set_shader_parameter("ring", ring)
	return paint


func _crowd(amount: int, paint: Material, mesh: Mesh = _card) -> MultiMeshInstance3D:
	var crowd := MultiMesh.new()
	crowd.transform_format = MultiMesh.TRANSFORM_3D
	crowd.mesh = mesh
	crowd.instance_count = amount
	for i in amount:
		crowd.set_instance_transform(i, Transform3D.IDENTITY)
	var node := MultiMeshInstance3D.new()
	node.multimesh = crowd
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return node


func _sheet(side: float) -> PlaneMesh:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE * side
	return sheet


func rocks(pos: Vector3, amount: int, speed: float, size := 0.6, color := Color.WHITE, way := Vector3.ZERO) -> void:
	scars.chips(pos, amount, speed, size, color, way)


func toss(node: Node3D, way: Vector3, spin: Vector3, frames := 70, low := 0.15) -> void:
	if node.get_parent() != self:
		node.reparent(self)
	var full := node.scale
	var state := {way = way, spin = spin}
	_track("bit", node, func(t: int, prop: Node3D) -> bool:
		state.way.y -= FALL
		prop.position += state.way
		prop.rotation += state.spin
		if prop.position.y < low and state.way.y < 0.0:
			prop.position.y = low
			state.spin *= 0.6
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
	scars.pit(pos, radius, EMBER * 0.05, out)
	scars.brand("crack", pos, Scars._facing(out, randf() * TAU), Vector2.ONE * radius * 4.0)
	rocks(pos, int(radius * 2.0), 0.2, 0.9, Color.WHITE, out)


func crater(pos: Vector3, radius: float, ember := EMBER) -> Node3D:
	var node := Node3D.new()
	node.position = Build.flat(pos)
	node.set_meta("half", Vector2.ONE * radius * 1.15)
	node.set_meta("lane", false)
	_track("bit", node, func(t: int, _node: Node3D) -> bool: return t >= 260)
	if not scars.ground(pos):
		return node
	var hot := ember != EMBER
	scars.brand("crack", node.position, Scars._facing(Vector3.UP, randf() * TAU), Vector2.ONE * radius * 3.8, ember if hot else Color.BLACK)
	if radius >= Scars.PIT_LEAST:
		scars.pit(node.position, radius, ember if hot else ember * 0.05)
		scars.rim(node.position, radius)
	return node


func scratch(at: Vector3, way: Vector3, long: float, wide := 3.0) -> void:
	scar("claw", at, way, long * 0.5, Color.BLACK, wide)
	spray("step_dust", at, 1.6)
	rocks(at, 3, 0.2, 0.5, Color.WHITE, Build.flat(way).normalized())


func hole(at: Vector3, size: float, held: Callable) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/hole.gdshader")
	paint.set_shader_parameter("seed", randf() * 50.0)
	paint.set_shader_parameter("size", size)
	paint.set_shader_parameter("tint", scars.land.tint)
	paint.render_priority = -3
	var sheet := BoxMesh.new()
	sheet.size = Vector3(size, 0.8, size) * 2.0
	var node := Node3D.new()
	Scars.ghost(Build.add(node, sheet, paint))
	node.position = Build.flat(at)
	var clods := Scars.ghost(_crowd(CLODS, CLOD, _rocks.pick_random()))
	for i in CLODS:
		var a := TAU * (i + randf() * 0.6) / CLODS
		clods.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(randf() * TAU, a, 0.4)).scaled_local(Vector3.ONE * size * randf_range(0.12, 0.27)), Vector3(cos(a), 0.0, sin(a)) * size * randf_range(0.66, 0.86)))
	node.add_child(clods)
	scars.brand("crack", node.position, Scars._facing(Vector3.UP, randf() * TAU), Vector2.ONE * size * 3.4)
	rocks(at, 3, 0.16, 0.45)
	spray("step_dust", at, 1.2)
	var state := {left = SCRATCH_FRAMES, held = true}
	_holes = _holes.filter(func(h: Dictionary) -> bool: return h.left > 0)
	_holes.append(state)
	var open := _holes.filter(func(h: Dictionary) -> bool: return h.left > 90)
	for old: Dictionary in open.filter(func(h: Dictionary) -> bool: return not h.held).slice(0, maxi(open.size() - HOLES, 0)):
		old.left = 90
	_track("bit", node, func(_t: int, _node: Node3D) -> bool:
		state.held = state.held and held.call()
		state.left -= int(not state.held)
		paint.set_shader_parameter("left", clampf(state.left / 90.0, 0.0, 1.0))
		node.scale.y = clampf(state.left / 90.0, 0.05, 1.0)
		return state.left <= 0)


func fissure(at: Vector3, way: Vector3, power: float) -> void:
	var steps := 3 + int(5.0 * power)
	var long := 1.0 + 1.6 * steps
	var turn := Scars._facing(Vector3.UP, atan2(way.x, way.z))
	scars.brand("split", Build.flat(at) + way * long * 0.5, turn, Vector2(1.7 + 1.5 * power, long), EMBER * 0.2, steps * 3)
	_track("bit", Node3D.new(), func(t: int, _node: Node3D) -> bool:
		if t % 3 != 1:
			return false
		var i := t / 3
		var spot := at + way * (1.0 + 1.6 * i) + way.cross(Vector3.UP) * randf_range(-0.6, 0.6)
		spray("grit", spot, 0.45 + 0.35 * power)
		spray("cinders", spot, 0.5 + 0.3 * power)
		spray("step_dust", spot, 1.4 + power)
		rocks(spot, 3, 0.24, 0.8)
		main.jolt(0.12 + 0.12 * power)
		if i < steps - 1:
			return false
		spray("debris", spot, 0.5 + 0.5 * power)
		main.sfx.play("rock")
		return true)


func scar(kind: String, at: Vector3, way := Vector3.BACK, size := 3.0, heat := Color.BLACK, wide := 0.0) -> void:
	if not scars.ground(at):
		return
	var long: bool = kind in Scars.LONG
	var turn := atan2(way.x, way.z) if long else randf() * TAU
	if wide == 0.0:
		wide = size if long else size * 2.0
	scars.brand(kind, Build.flat(at), Scars._facing(Vector3.UP, turn), Vector2(wide, size * 2.0), heat)


func impact(at: Vector3, power: float, way := Vector3.UP, heat := Color.BLACK) -> void:
	var push := Build.flat(way) * 0.7
	scars.kick(at, 4.5 * power, 0.12 + 0.1 * power)
	rocks(at, int(8.0 * power), 0.2 + 0.1 * power, 0.5 + 0.3 * power, Color.WHITE, push)
	if power >= BIG:
		spray("roll", at + Vector3.UP * 0.4, 3.6 * power)
		scars.chips(at, 5 + int(3.0 * power), 0.14 + 0.07 * power, 1.3 + 0.9 * power, Color.WHITE, push * 0.5, true)
	else:
		spray("dust_ring", at, 0.5 + 0.9 * power)
	spray("grit", at, 0.9 * power, Color.WHITE, way + Vector3.UP)
	wave(at + Vector3.UP * 0.35, 5.5 * power, scars.land.dust.lightened(0.4))
	if power < 0.5:
		return
	spray("plume", at, 0.25 + 0.6 * power, Color.WHITE, way + Vector3.UP * 1.5)
	spray("debris", at, 0.8 * power, Color.WHITE, way + Vector3.UP)
	spray("sparks", at, 1.1 * power, Color("ffd9a0"), way + Vector3.UP)
	spray("pall", at, power)
	warp(at, 7.0 * power)
	if heat != Color.BLACK:
		spray("embers", at, 0.6 * power, heat.lightened(0.3))


func grind(who: String, at: Vector3, wide := 1.0, heat := Color.BLACK) -> void:
	if not scars.ground(at) or not scars.rut(who, at, wide, heat):
		return
	spray("sparks", at, 0.5 + 0.35 * wide, Color("ffd9a0"))
	spray("step_dust", at, 0.9 + 0.6 * wide)
	rocks(at, 1, 0.16 + 0.05 * wide, 0.3 + 0.2 * wide)


func shimmer(parent: Node3D, size: float, at := Vector3.ZERO) -> Node3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	return Scars.ghost(Build.add(parent, quad, _haze(false), at))


func ash(power: float) -> void:
	if power <= 0.02 and _ash == null:
		return
	if _ash == null:
		_ash = Particles.make("ash", 1.0, main.titan.BLOOD.lerp(Color.WHITE, 0.4))
		_ash.position = Vector3(0, 3.0, 0)
		add_child(_ash)
	_ash.amount_ratio = power


func _zone(pos: Vector3, half: Vector2, lane: bool, element := "") -> Node3D:
	var node := Node3D.new()
	node.position = Build.flat(pos)
	var paint := ShaderMaterial.new()
	paint.shader = ZONE
	var vast := minf(half.x, half.y) > VAST
	paint.render_priority = 2 if vast else 3
	paint.set_shader_parameter("half_size", half)
	paint.set_shader_parameter("lane", lane)
	if element != "":
		paint.set_shader_parameter("hue", Build.hue(element))
		paint.set_shader_parameter("bleach", 0.08)
	paint.set_shader_parameter("fill", 0.0)
	paint.set_shader_parameter("vast", vast)
	var sheet := BoxMesh.new()
	sheet.size = _volume(half)
	Scars.ghost(Build.add(node, sheet, paint))
	node.set_meta("paint", paint)
	node.set_meta("half", half)
	node.set_meta("lane", lane)
	return node


func _volume(half: Vector2) -> Vector3:
	return Vector3(half.x + HALO, 0.8, half.y + HALO) * 2.0


func _track(kind: String, node: Node3D, step: Callable) -> void:
	if not node.is_inside_tree():
		add_child(node)
	_items.append({kind = kind, node = node, t = 0, step = step})
