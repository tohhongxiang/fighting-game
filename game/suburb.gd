extends "res://street.gd"

const Particles = preload("res://particles.gd")
const Flora = preload("res://flora.gd")
const Thicket = preload("res://thicket.gd")
const Reflection = preload("res://reflection.gd")
const Ripples = preload("res://ripples.gd")
const Coast = preload("res://coast.gd")
const POOL := Rect2(-48.0, -46.5, 96.0, 48.0)
const POOL_CELLS := Vector2i(640, 320)
const POND := Vector2(190, 130)
const BED := -9.0
const HULL := [[Vector3(0, 0, 1.5), 3.4, 9.0], [Vector3(0, 0, -4.0), 3.8, 6.0], [Vector3(0, 0, -9.0), 2.8, 5.0]]
const NECK_WIDE := 1.35
const TAIL_WIDE := 1.1
const RING_PACE := 5.0 / 60.0
const SURF := 0.6
const UNDER := 14.0
const FOAM := 150
const HAZE_BOX := Vector3(44, 0.6, 22)
const FALL := Vector2(3.4, 5.4)
const GLOOM := 0.42
const HOLE := Vector3(0, 7.4, -4.0)
const HOLE_SIZE := 2.9
const SOUTH := 1.6
const SIDE := 39.0
const KERB := 18
const RIM := Vector2(37.0, 47.0)
const HEDGE := 26
const TIDE := 1.5
const TAGS := {
	Tank = [["hazard", Vector3(0, 1.45, 0.9), 0.0, 0.72], ["hazard", Vector3(0, 1.45, -0.9), PI, 0.72], ["number", Vector3(1.0, 1.5, 0.85), 0.0, 0.62], ["number", Vector3(-1.0, 1.5, -0.85), PI, 0.62], ["rust", Vector3(-0.85, 1.55, 0.85), 0.0, 0.34], ["rust", Vector3(0.7, 1.6, -0.85), PI, 0.3]],
	Pole = [["hazard", Vector3(0, 10.25, 2.0), 0.0, 0.8], ["rust", Vector3(-0.62, 10.7, 1.8), -0.8, 0.32], ["rust", Vector3(0.7, 10.6, 1.75), 0.9, 0.26]],
	Chimney = [["soot", Vector3(0, 2.9, 1.15), 0.0, 2.6], ["soot", Vector3(0, 7.4, 1.0), 0.0, 2.2], ["eye", Vector3(1.0, 5.4, 0), PI / 2.0, 1.3]],
}
const DROWNED := [["building_D", Vector3(-31, -5.0, -36), 9.0, 0.5], ["building_G", Vector3(32, -6.0, -38), 9.5, -0.4], ["building_H", Vector3(-10, -7.5, -56), 10.0, 0.2], ["building_C", Vector3(16, -6.5, -52), 10.0, -0.3], ["building_F", Vector3(0, -3.0, -78), 13.0, 0.0], ["building_E", Vector3(-30, -3.0, -76), 13.0, 0.3], ["building_B", Vector3(32, -3.0, -80), 14.0, -0.2]]
const GROWTH := [["bush", 8.0], ["bench", 5.0], ["bush", 9.0], ["streetlight", 5.4], ["trash_A", 5.0], ["bush", 7.5]]

var _plants: Dictionary
var _pond: ShaderMaterial
var _ripples := Ripples.new(POOL, POOL_CELLS, Vector4(1, 1, 1, 0))
var _surf: Array[Vector2] = []
var _drench := 0.0
var _drip := Particles.make("drip")
var _falls: Array[ShaderMaterial] = []
var _clock := 0
var _last := Vector3.INF
var _moved := 0.0
var _wash := Particles.make("wash")
var _pour := Particles.make("pour")


func _build() -> void:
	_sheet(preload("res://shaders/mud.gdshader"), Vector2(150, 110), Vector3(0, 0, 9.0), Vector2i(150, 110))
	Bake.lay(get_child(-1), Rect2(-75, -46, 150, 110), Rect2(-41.447, -16.536, 82.895, 55.0))
	_pond = _sheet(preload("res://shaders/pond.gdshader"), POND, Vector3(0, 0.02, SOUTH - POND.y * 0.5), Vector2i(260, 150))
	_pond.set_shader_parameter("pool", Vector4(POOL.position.x, POOL.position.y, POOL.size.x, POOL.size.y))
	_float(_pond, POND)
	_sheet(preload("res://shaders/bed.gdshader"), POND, Vector3(0, 0, SOUTH - POND.y * 0.5), Vector2i(150, 90))
	var haze := Particles.make("haze")
	haze.process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	haze.process_material.emission_box_extents = HAZE_BOX
	haze.position = Vector3(0, 1.0, Coast.HUB.z - HAZE_BOX.z)
	haze.preprocess = haze.lifetime
	haze.visibility_aabb = AABB(-HAZE_BOX * 1.6 - Vector3.ONE * 9.0, HAZE_BOX * 3.2 + Vector3.ONE * 18.0)
	add_child(haze)
	_bank_wall()
	for spray: GPUParticles3D in [_wash, _pour, _drip]:
		spray.emitting = false
		add_child(spray)
	_plants = Build.parts("res://assets/hydra/suburb.glb")
	for title: String in _plants:
		Build.cast(_plants[title], Build.ACT * 0.25 if title in ["Tank", "Pole", "Chimney"] else Color.BLACK)
	for i in 2:
		_plants["Tree%d" % i] = Flora.outlined("oak", i + 1)
	_letter()
	_wall.set_shader_parameter("tide", TIDE)
	for i in KERB:
		var turn := (i - (KERB - 1) * 0.5) * 3.75 / Coast.RADIUS
		var stone := _bring("Quay%d" % (i % 3), Coast.point(turn, Coast.WATER - 0.12 + 0.05 * sin(i * 5.0)) + Vector3.UP * (0.19 + 0.04 * sin(i * 2.3)))
		stone.rotation = Vector3(0.04 * sin(i * 3.1), turn + 0.03 * sin(i * 7.0), 0.025 * cos(i * 4.0))
	var town := RandomNumberGenerator.new()
	town.seed = 12
	for side: float in [-1.0, 1.0]:
		for row: Array in [[SIDE, 7.4, 13.0, -32.0], [SIDE + 13.0, 11.0, 26.0, -44.0]]:
			var z: float = row[2]
			while z > row[3]:
				z -= _house(HOUSES[town.randi() % HOUSES.size()], side, row[0], z, row[1] * town.randf_range(0.94, 1.1), 1.0).x
	for side: float in [-1.0, 1.0]:
		_breach(Vector3(SIDE * side, HOLE.y, HOLE.z), side)
	for spot: Array in DROWNED:
		var house := _piece(spot[0] + "_withoutBase", spot[1], spot[2], _wall)
		house.rotation = Vector3(0.05 * sin(spot[1].x), spot[3], 0.07 * cos(spot[1].z))
		add_child(house)
		Thicket.drape(self, house, int(spot[1].z))
	Thicket.grow(self)
	Thicket.wreck(self)


func hole(side: float) -> Vector3:
	return Vector3(SIDE * side, HOLE.y, HOLE.z)


func wall(side: float) -> Vector3:
	return Vector3(side, -0.02, 0)


static func rim(turn: float, away := 0.0) -> Vector3:
	return Coast.HUB + Vector3(sin(turn) * (RIM.x + away), 0, cos(turn) * (RIM.y + away))


func _bank_wall() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		var a := Coast.point(PI * (i / 48.0 - 0.5), Coast.WATER + 0.15)
		var b := Coast.point(PI * ((i + 1) / 48.0 - 0.5), Coast.WATER + 0.15)
		var deep := Vector3.DOWN * 5.0
		for spot: Vector3 in [a, b, b + deep, a, b + deep, a + deep]:
			tool.set_normal(-Coast.out(spot))
			tool.add_vertex(spot)
	Build.add(self, tool.commit(), Build.stone(Color("6d756f")))


func _letter() -> void:
	for title: String in TAGS:
		_plants[title].get_node(title + "Skin").layers = Build.WORLD | Build.PROPS
		for tag: Array in TAGS[title]:
			_plants[title].add_child(Clutter.stick(tag[0], Transform3D(Basis(Vector3.UP, tag[2]), tag[1]), Vector2.ONE * tag[3], Build.PROPS))


func _breach(at: Vector3, side: float) -> void:
	_fall(at, side)
	var room := PlaneMesh.new()
	room.size = Vector2.ONE * HOLE_SIZE * 2.6
	room.orientation = PlaneMesh.FACE_Z
	Build.add(self, room, Build.shade(preload("res://shaders/breach.gdshader")), at + Vector3(-0.12 * side, 0, 0), Vector3(0, -side * PI / 2.0, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bits := Build.parts("res://assets/city/street_bits.glb")
	var brick := Build.stone(Color("8b918f"))
	for i in 17:
		var a := TAU * i / 17.0
		var rim := at + Vector3(-0.1 * side, cos(a) * HOLE_SIZE * (1.0 + 0.08 * sin(i * 5.0)), sin(a) * HOLE_SIZE * (1.0 + 0.08 * cos(i * 3.0)))
		var lump := Build.add(self, bits["Rock%d" % (i % 3)].get_child(0).mesh, brick, rim, Vector3(i, i * 2.0, i * 0.7))
		lump.scale = Vector3.ONE * (0.8 + 0.35 * sin(i * 2.7))
	for i in 7:
		var lump := Build.add(self, bits["Rock%d" % (i % 3)].get_child(0).mesh, brick, Vector3(at.x - (0.6 + 0.35 * (i % 3)) * side, 0.15, at.z - 2.4 + 0.8 * i), Vector3(i, i * 1.3, i * 2.0))
		lump.scale = Vector3.ONE * (0.7 + 0.4 * absf(sin(i * 1.9)))
	for title: String in bits:
		bits[title].free()


func _fall(at: Vector3, side: float) -> void:
	var sheet := PlaneMesh.new()
	sheet.size = FALL
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.subdivide_width = 14
	sheet.subdivide_depth = 20
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/cascade.gdshader")
	Reflection.dress(paint)
	_falls.append(paint)
	var node := Build.add(self, sheet, paint, Vector3(at.x - 0.75 * side, FALL.y * 0.5, at.z), Vector3(0, -side * PI / 2.0, 0))
	node.rotation.x = 0.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var foot := PlaneMesh.new()
	foot.size = Vector2.ONE * FALL.x * 1.5
	var foam := paint.duplicate()
	foam.set_shader_parameter("flat_", true)
	_falls.append(foam)
	Build.add(self, foot, foam, Vector3(at.x - 1.1 * side, 0.09, at.z)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for title: String in ["froth", "brume"]:
		var spray := Particles.make(title, 0.6 if title == "froth" else 1.0)
		spray.position = Vector3(at.x - 0.9 * side, 0.2, at.z)
		add_child(spray)


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for title: String in _plants:
		_plants[title].free()


func tree(kind := 0) -> Node3D:
	return _plants["Tree%d" % kind]


func chimney() -> Node3D:
	return _plants.Chimney


func pole() -> Node3D:
	return _plants.Pole


func tank() -> Node3D:
	return _plants.Tank


func stir(at: Vector3, sunk: float) -> void:
	_clock += 1
	var here := Vector3(at.x, -sunk, at.z)
	var speed := here - _last if _last != Vector3.INF else Vector3.ZERO
	if sunk >= UNDER and sunk + speed.y < UNDER and speed.y > -UNDER * 0.5:
		_swallow(Vector3(at.x, 0, at.z))
	_last = here
	var pace := speed.length()
	_moved = lerpf(_moved, clampf(pace * 6.0, 0.0, 1.0), 0.12 if pace * 6.0 > _moved else 0.03)
	_wash.position = Vector3(at.x, 0.1, at.z + 0.5)
	_wash.emitting = _moved > 0.3
	_wash.amount_ratio = clampf(_moved, 0.05, 1.0)
	_pour.position = Vector3(at.x, 6.0 - sunk, at.z)
	_pour.emitting = speed.y > 0.05 and sunk < 9.0
	for i in HULL.size():
		wade("hull%d" % i, at + HULL[i][0], HULL[i][1] * clampf(1.0 - sunk / HULL[i][2], 0.0, 1.0))
	for head in main.titan.heads:
		_cross("neck%d" % head.id, head.neck.joints, NECK_WIDE)
	_cross("tail", main.titan._trunk._tail_line.joints, TAIL_WIDE)
	for paw in main.titan._trunk.paws:
		if paw.pos.y < 0.8:
			wade("paw%d" % paw.side, paw.pos, 1.3)
	_catch()
	_break_surf()
	_drip_from(speed.y, sunk)
	_ripples.tick([_pond])
	for paint: ShaderMaterial in _falls + [_pond]:
		paint.set_shader_parameter("clock", _clock / 60.0)
	_pond.set_shader_parameter("beast", Vector3(at.x, _moved, at.z))
	_pond.set_shader_parameter("sun", _sun.basis.z)
	var haze := _env.fog_light_color.lerp(_sun.light_color, 0.5).srgb_to_linear()
	_pond.set_shader_parameter("haze", Vector3(haze.r, haze.g, haze.b) * GLOOM)


func _swallow(at: Vector3) -> void:
	main.hazards.geyser(at, 6.5, 8.0, 60)
	main.hazards.delay(26, func() -> void: main.hazards.geyser(at, 7.0, 2.4, 44))
	_ripples.drop(at, -1.6, 5.0, FOAM)
	_ripples.drop(at, -0.8, 3.0, FOAM)
	for i in 5:
		ripple(at + Vector3((i - 2) * 5.0, 0, 2.0), 1.2)


func wade(key: Variant, at: Vector3, radius: float) -> void:
	if radius > 0.0 and Coast.at(at) < Coast.WATER + radius:
		_ripples.wade(key, at, radius)


func ripple(at: Vector3, strength: float) -> void:
	_ripples.drop(at, -0.9 * strength, 0.7 + 0.5 * strength)
	if strength > SURF and Coast.at(at) < Coast.WATER:
		_surf.append(Vector2(Coast.angle(at), _clock + (Coast.WATER - Coast.at(at)) / RING_PACE))


func brim(at: Vector3, wide: float) -> float:
	var out := Coast.WATER - Coast.at(at)
	return clampf(out / 1.3, 1.2, wide) if out > 0.0 else wide


func _break_surf() -> void:
	for swell: Vector2 in _surf.duplicate():
		if _clock < swell.y:
			continue
		_surf.erase(swell)
		for i in 5:
			var at := Coast.point(swell.x + (i - 2) * 0.11, -1.0) + Vector3.UP * 1.1
			main.hazards.spray("froth", at, 1.3, Color.WHITE, Coast.out(at) * 0.7 + Vector3.UP * 1.4)
			if i % 4 == 0:
				main.hazards.spray("mist", at, 0.6)


func _drip_from(rising: float, sunk: float) -> void:
	_drench = 1.0 if sunk > 3.0 and rising > 0.02 else maxf(_drench - 0.0025, 0.08)
	_drip.amount_ratio = _drench
	var heads: Array = main.titan.heads.filter(func(h: Node3D) -> bool: return not h.neck.joints.is_empty())
	if heads.is_empty():
		return
	var joints: PackedVector3Array = heads[_clock % heads.size()].neck.joints
	var at := joints[(_clock * 5) % joints.size()]
	_drip.emitting = at.y > 1.0 and Coast.at(at) < Coast.WATER
	_drip.position = at


func _cross(key: String, joints: PackedVector3Array, wide: float) -> void:
	for i in range(1, joints.size()):
		var a := joints[i - 1]
		var b := joints[i]
		if a.y * b.y < 0.0 and minf(Coast.at(a), Coast.at(b)) < Coast.WATER:
			wade("%s %d" % [key, i / 3], a.lerp(b, a.y / (a.y - b.y)), wide)


func _catch() -> void:
	for node in _ripples.caught(main.hazards._items):
		var size := clampf(node.scale.x * 0.4, 0.15, 1.0)
		ripple(node.position, size)
		main.hazards.spray("burst", Vector3(node.position.x, 0.1, node.position.z), size * 0.6)
		node.hide()


func _sheet(shader: Shader, size: Vector2, at: Vector3, cuts := Vector2i.ZERO) -> ShaderMaterial:
	var sheet := PlaneMesh.new()
	sheet.size = size
	cuts /= 2
	sheet.subdivide_width = cuts.x
	sheet.subdivide_depth = cuts.y
	var paint := ShaderMaterial.new()
	paint.shader = shader
	var node := Build.add(self, sheet, paint, at)
	node.extra_cull_margin = 10.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return paint


func _float(paint: ShaderMaterial, size: Vector2) -> void:
	var node: MeshInstance3D = get_child(-1)
	node.layers = Build.WATER
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Reflection.of(main).lay(node, paint, size)


func _bring(title: String, at: Vector3, turn := 0.0) -> Node3D:
	var node: Node3D = _plants[title].duplicate()
	node.position = at
	node.rotation.y = turn
	add_child(node)
	return node


func furnish() -> void:
	if _furniture:
		_furniture.free()
	_furniture = Node3D.new()
	add_child(_furniture)
	props.clear()
	for side: float in [-1.0, 1.0]:
		for i in GROWTH.size():
			var turn := side * (1.42 - 0.13 * i)
			var at := rim(turn, 1.6 + 0.3 * (i % 2)) + Vector3.UP * 0.03
			if GROWTH[i][0] != "bush":
				_furnish_at(GROWTH[i][0], at, GROWTH[i][1], turn + PI)
				continue
			var node := Flora.bush(i * 3 + int(side), GROWTH[i][1] * 0.24)
			node.position = at
			_furniture.add_child(node)
			props.append({pos = at, node = node})
	var bits := Build.parts(CITY + "street_bits.glb")
	Build.cast(bits.Barrier, Color.BLACK, 1.0)
	for i in HEDGE:
		var turn := lerpf(-1.05, 1.05, i / (HEDGE - 1.0))
		var low: Node3D = bits.Barrier.duplicate()
		low.position = rim(turn, 1.4)
		low.rotation.y = atan2(sin(turn) * RIM.y, cos(turn) * RIM.x) + 0.05 * sin(i * 4.0)
		low.scale.y = 0.62
		_furniture.add_child(low)
		props.append({pos = low.position, node = low, barrier = true})
	for title: String in bits:
		bits[title].free()


func front(_z: float) -> float:
	return SIDE


func plaza_front() -> float:
	return SIDE
