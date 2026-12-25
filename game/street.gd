extends Node3D

const Build = preload("res://build.gd")
const Clutter = preload("res://clutter.gd")
const Shrub = preload("res://flora.gd")
const Heaven = preload("res://sky.gd")
const GROUND = preload("res://shaders/ground.gdshader")
const KIT = preload("res://shaders/kit.gdshader")
const ROLES := {streetlight = 2, trafficlight_A = 3, bench = 4}
const CARS := {car_sedan = Color("8aa6b2"), car_taxi = Color("bd9c52"), car_hatchback = Color("8a9f86"), car_police = Color("66798a"), car_stationwagon = Color("a89a80")}

const CITY := "res://assets/city/"
const FRONT := 28.0
const ALLEY := 19.0
const NARROW := -34.0
const WIDE := -27.0
const TOWER_Z := -20.2
const LAMP_HEAD := Vector3(-0.19, 0.84, 0.0)
const BLOCK := 6.6
const CORNER_Z := -13.0
const LEDGE := Vector3(2.6, 32.5, 13.0)
const HOUSES := ["building_D", "building_F", "building_H", "building_G", "building_C", "building_E", "building_B"]
const FAR := 44.6
const MOUTH := 15.0
const RAIL := 2.0
const LOW := 0.6
const SQUARE := [["streetlight", Vector3(16.0, 0, -27.8), 5.4], ["bush", Vector3(19.2, 0, -28.2), 9.0], ["bench", Vector3(22.4, 0, -24.4), 5.2], ["streetlight", Vector3(25.4, 0, -19.2), 5.4], ["bush", Vector3(25.8, 0, -23.0), 8.0], ["firehydrant", Vector3(27.0, 0, -16.2), 4.6], ["streetlight", Vector3(15.5, 0, -34.0), 5.4], ["trash_A", Vector3(17.2, 0, -37.0), 5.0], ["dumpster", Vector3(17.2, 0, -42.0), 4.4], ["trafficlight_A", Vector3(15.2, 0, -44.0), 6.0], ["streetlight", Vector3(15.5, 0, -49.0), 5.4], ["box_A", Vector3(17.6, 0, -52.0), 5.4], ["bush", Vector3(17.2, 0, -57.0), 5.0], ["bush", Vector3(31.4, 0, -10.6), 8.0], ["streetlight", Vector3(35.0, 0, -9.3), 5.4], ["bench", Vector3(39.0, 0, -9.8), 5.2], ["trafficlight_A", Vector3(46.0, 0, -9.0), 6.0], ["streetlight", Vector3(53.0, 0, -9.3), 5.4], ["streetlight", Vector3(34.0, 0, 9.6), 5.4], ["bench", Vector3(38.0, 0, 9.8), 5.2], ["bush", Vector3(31.0, 0, 11.6), 9.0], ["bench", Vector3(28.4, 0, 15.6), 5.2], ["bush", Vector3(26.8, 0, 19.4), 8.0], ["bush", Vector3(32.0, 0, 17.0), 9.0], ["bush", Vector3(22.0, 0, 24.4), 8.0], ["bench", Vector3(18.6, 0, 26.2), 5.2], ["bush", Vector3(16.4, 0, 30.0), 9.0], ["bush", Vector3(27.0, 0, 26.0), 9.0]]

static var _railing: Mesh

var main: Node3D
var props: Array[Dictionary] = []
var roofs: Array[Vector3] = []
var walls := {}
var lots: Array[Dictionary] = []
var sky: Heaven

var _paint: StandardMaterial3D
var _furniture: Node3D
var _wall := ShaderMaterial.new()
var _kits := {}
var _sun: DirectionalLight3D
var _env: Environment
var _ground: ShaderMaterial


func _ready() -> void:
	_paint = Build.paint(Color.WHITE)
	_paint.albedo_texture = load(CITY + "citybits_texture.png")
	_wall.shader = preload("res://shaders/masonry.gdshader")
	_wall.set_shader_parameter("palette", _paint.albedo_texture)
	_light()
	_build()


func _build() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(210, 190)
	sheet.subdivide_width = 209
	sheet.subdivide_depth = 189
	_ground = ShaderMaterial.new()
	_ground.shader = GROUND
	Build.add(self, sheet, _ground, Vector3(0, 0, -45))
	var town := RandomNumberGenerator.new()
	town.seed = 7
	for side: float in [-1.0, 1.0]:
		_ledge(Vector3(side * FRONT, 0, TOWER_Z), side)
		_raise("building_E", Vector3(side * FRONT, 0, TOWER_Z), Vector3(-side, 0, 0), BLOCK, 2.5)
		var corner := Vector3(side * (FRONT + ALLEY) * 0.5, 0, (NARROW + WIDE) * 0.5)
		var slant := Vector3(-side * (WIDE - NARROW), 0, FRONT - ALLEY).normalized()
		var low := _raise("building_B", corner, slant, BLOCK, 1.0, true)
		roofs.append(corner - slant * 2.8 + Vector3.UP * low.y)
		_row(town, Vector3(side * ALLEY, 0, NARROW - 1.0), Vector3.FORWARD, Vector3(-side, 0, 0), 62.0, BLOCK, true)
		_row(town, Vector3(side * (ALLEY + 11.0), 0, NARROW - 12.0), Vector3.FORWARD, Vector3(-side, 0, 0), 60.0, BLOCK * 1.55)
		var first := lots.size()
		_row(town, Vector3(side * 38.6, 0, CORNER_Z), Vector3(side, 0, 0), Vector3.BACK, 50.0, BLOCK, true)
		var house: Dictionary = lots[first]
		roofs.append(Vector3(house.node.position.x, (Clutter.top(house.kind, 0.0) - 0.1) * house.size, CORNER_Z - 2.8))
		_row(town, Vector3(side * 40.0, 0, CORNER_Z - 12.0), Vector3(side, 0, 0), Vector3.BACK, 50.0, BLOCK * 1.5)
		_row(town, Vector3(side * 45.0, 0, 13.0), Vector3(side, 0, 0), Vector3.FORWARD, 44.0, BLOCK, true)
		_row(town, Vector3(side * 44.6, 0, 15.0), Vector3(-side * 0.42, 0, 0.91), Vector3(-side * 0.91, 0, -0.42), 24.0, BLOCK, true)
	for i in 9:
		var tower := _piece(HOUSES[i % HOUSES.size()] + "_withoutBase", Vector3(-52 + i * 13, -1, -112), BLOCK * (1.5 + 0.35 * (i % 3)), _wall)
		tower.scale.y *= 2.2
		add_child(tower)
	var dressing := Clutter.new()
	dressing.street = self
	dressing.lots = lots
	add_child(dressing)


func _row(town: RandomNumberGenerator, from: Vector3, along: Vector3, way: Vector3, long: float, size: float, near := false) -> void:
	var gone := 0.0
	while gone < long:
		var kind: String = HOUSES[town.randi() % HOUSES.size()]
		var big := size * town.randf_range(0.94, 1.12)
		var wide: float = Clutter.HALF[kind[9]] * big
		_raise(kind, from + along * (gone + wide), way, big, 1.0 if near else [1.0, 1.2, 2.6, 3.8][town.randi() % 4], near)
		gone += wide * 2.0 + 0.35


func _raise(kind: String, at: Vector3, way: Vector3, size: float, tall: float, near := false) -> Vector2:
	var node := _piece(kind + "_withoutBase", Vector3.ZERO, size, _wall)
	var box: AABB = node.find_children("*", "MeshInstance3D", true, false)[0].get_aabb()
	node.scale.y *= tall
	node.rotation.y = atan2(way.x, way.z)
	node.position = at - way * box.end.z * size + Vector3.DOWN * 0.1 * size
	add_child(node)
	lots.append({node = node, kind = kind[9], size = size, tall = tall, near = near})
	return Vector2(box.size.x * size + 0.35, (box.end.y * tall - 0.1) * size)


func edge(step: float) -> Array[Transform3D]:
	var list: Array[Transform3D] = []
	var line: PackedVector2Array = main.stage.ground
	for i in line.size():
		var a := line[i - 1]
		var b := line[i]
		if _mouth(a, b):
			continue
		var many := maxi(roundi(a.distance_to(b) / step), 1)
		for k in many:
			var at := a.lerp(b, (k + 0.5) / many)
			var turn := Basis(Vector3.UP, atan2(b.x - a.x, b.y - a.y)).scaled_local(Vector3(1, 1, a.distance_to(b) / many / step))
			list.append(Transform3D(turn, Vector3(at.x, 0, at.y)))
	return list


func _mouth(a: Vector2, b: Vector2) -> bool:
	return a.distance_to(b) > MOUTH


func vein(power: float, lit: float) -> void:
	_ground.set_shader_parameter("power", power)
	_ground.set_shader_parameter("lit", lit)


func _fence(rows: Array, wide := 9) -> void:
	var bits := Build.parts(CITY + "street_bits.glb")
	Build.cast(bits.Barrier, Color.BLACK, 1.0)
	for z: float in rows:
		var half := wide if z > 0.0 else 5
		for i in range(-half, half + 1):
			var wall: Node3D = bits.Barrier.duplicate()
			wall.position = Vector3(i * 3.9, 0, z)
			wall.rotation.y = 0.05 * sin(i * 4.0 + z)
			wall.scale.y = 0.62 if z > 0.0 else 1.0
			_furniture.add_child(wall)
			props.append({pos = wall.position, node = wall, barrier = true})
	for title: String in bits:
		bits[title].free()


func furnish() -> void:
	if _furniture:
		_furniture.free()
	_furniture = Node3D.new()
	add_child(_furniture)
	props.clear()
	for spot: Array in SQUARE:
		for side: float in [-1.0, 1.0]:
			var at := Vector3(spot[1].x * side, 0.05, spot[1].z)
			_furnish_at(spot[0], at, spot[2], atan2(-at.x, -at.z))
	var iron := Build.shade(preload("res://shaders/cast.gdshader"), {only = 1.0, tint = Color("4a4038")})
	for at in edge(RAIL):
		var node := Build.add(_furniture, _rail(), iron)
		node.transform = at.translated_local(Vector3(-0.55, 0, 0))
		node.scale.y = LOW if at.origin.z > 0.0 else 1.0
		props.append({pos = node.position, node = node})
	_barricade()


func _barricade() -> void:
	var bits := Build.parts(CITY + "street_bits.glb")
	Build.cast(bits.Barrier, Color.BLACK, 1.0)
	var line: PackedVector2Array = main.stage.ground
	for i in line.size():
		var a := Build.level(line[i - 1])
		var b := Build.level(line[i])
		if not _mouth(line[i - 1], line[i]):
			continue
		var many := ceili(a.distance_to(b) / 3.9)
		for k in many + 1:
			var wall: Node3D = bits.Barrier.duplicate()
			wall.position = a.lerp(b, float(k) / many) + (a + b).normalized() * 1.5
			wall.rotation.y = atan2(a.z - b.z, b.x - a.x) + 0.05 * sin(k * 4.0 + a.z)
			wall.scale.y = 0.62 if a.z == b.z and a.z > 0.0 else 1.0
			_furniture.add_child(wall)
			props.append({pos = wall.position, node = wall, barrier = true})
	for title: String in bits:
		bits[title].free()


static func _rail() -> Mesh:
	if _railing:
		return _railing
	var tool := SurfaceTool.new()
	var post := CylinderMesh.new()
	post.top_radius = 0.11
	post.bottom_radius = 0.16
	post.height = 1.0
	post.radial_segments = 7
	post.rings = 1
	tool.append_from(post, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
	tool.append_from(Build.ball(0.19), 0, Transform3D(Basis.IDENTITY, Vector3(0, 1.08, 0)))
	for high: float in [0.42, 0.84]:
		tool.append_from(Build.box(Vector3(0.07, 0.09, 1.0)), 0, Transform3D(Basis.IDENTITY, Vector3(0, high, 0.5)))
		tool.append_from(Build.box(Vector3(0.07, 0.09, 1.0)), 0, Transform3D(Basis.IDENTITY, Vector3(0, high, -0.5)))
	_railing = tool.commit()
	return _railing


func _furnish_at(kind: String, at: Vector3, size: float, turn: float) -> void:
	var node := Shrub.potted(props.size(), size * 0.2) if kind == "bush" else _piece(kind, at, size)
	node.position = at
	node.rotation.y = turn
	if kind == "streetlight":
		var lamp := OmniLight3D.new()
		lamp.position = LAMP_HEAD
		lamp.light_color = Color("ffc27a")
		lamp.light_energy = 2.4
		lamp.omni_range = 9.0
		lamp.light_volumetric_fog_energy = 0.6
		node.add_child(lamp)
	_furniture.add_child(node)
	props.append({pos = at, node = node})


func mood(fury: float, dread := 0.0) -> void:
	sky.blend(fury, dread)


func stir(_at: Vector3, _sunk: float) -> void:
	pass


func brim(_at: Vector3, wide: float) -> float:
	return wide


func ripple(_at: Vector3, _strength: float) -> void:
	pass


func crush(center: Vector3, radius: float) -> void:
	for prop: Dictionary in props.duplicate():
		var away: Vector3 = Build.flat(prop.pos - center)
		if away.length() > radius + 1.0 or prop.has("barrier") and main.titan.fallen == 0:
			continue
		props.erase(prop)
		var way: Vector3 = away.normalized() * randf_range(0.12, 0.3) + Vector3.UP * randf_range(0.3, 0.55)
		var spin := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.25
		main.hazards.toss(prop.node, way, spin)


func useful(kind: String, spot: Vector3, size: float) -> Node3D:
	var node := _piece(kind, spot, size)
	var skin := Build.shade(KIT, {palette = _paint.albedo_texture, role = 1, siren = kind == "car_police", body = CARS.get(kind, Color("8c9aa0")), react = Build.ACT * 0.25})
	skin.next_pass = Build.cue(Color("00a3bd"), 0.012)
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = skin
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return node


func _house(kind: String, side: float, front: float, z: float, size: float, tall: float) -> Vector2:
	return _raise(kind, Vector3(side * front, 0, z - Clutter.HALF[kind[9]] * size), Vector3(-side, 0, 0), size, tall)


func front(z: float) -> float:
	return plaza_front() if z >= CORNER_Z else lerpf(ALLEY, FRONT, clampf((z - NARROW) / (WIDE - NARROW), 0.0, 1.0))


func plaza_front() -> float:
	return FAR


func _ledge(foot: Vector3, side: float) -> void:
	walls[side] = foot
	var skin := Build.stone(Color("a39a8a"))
	skin.next_pass = Build.paint(Color.WHITE, false, Build.INK, 0.06).next_pass
	for part: Array in [[0.55, 1.0], [-0.35, 0.72]]:
		Build.add(self, Build.box(Vector3(LEDGE.x * part[1], 0.9, LEDGE.z)), skin, foot + Vector3(-side * LEDGE.x * part[1] * 0.5, LEDGE.y + part[0], 0))


func _piece(kind: String, spot: Vector3, size: float, paint: Material = _paint) -> Node3D:
	var node: Node3D = load(CITY + kind + ".gltf").instantiate()
	node.position = spot
	node.scale = Vector3.ONE * size
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _kit(kind) if paint == _paint else paint
		if paint == _wall:
			mesh.layers = Build.WORLD | Build.WALLS
			mesh.set_instance_shader_parameter("bay", 0.0 if kind[9] in "BD" else 0.2)
	return node


func _kit(kind: String) -> ShaderMaterial:
	var role: int = ROLES.get(kind, 0)
	if not _kits.has(role):
		_kits[role] = Build.shade(KIT, {palette = _paint.albedo_texture, role = role})
	return _kits[role]


func _light() -> void:
	sky = Heaven.new(main.stage.title)
	add_child(sky)
	_env = sky.env
	_sun = sky.sun
