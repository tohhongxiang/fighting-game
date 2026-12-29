extends Node3D

const Build = preload("res://build.gd")
const Flora = preload("res://flora.gd")
const BITS := "res://assets/city/clutter.glb"
const Lean = preload("res://lean.gd")
const ROCKS := "res://assets/city/street_bits.glb"
const ART := "res://assets/city/decals/%s.png"
const STOREY := 0.7
const LOW := 0.2
const BAY := 0.4
const UNIT := 6.6
const CHUNK := 26.0
const HALF := {B = 0.8, C = 0.6, D = 0.8, E = 1.0, F = 1.0, G = 1.0, H = 1.0}
const ROOF := ["Unit", "Vent", "Vent", "Mast", "Dish", "Duct", "Vent", "Hut", "Unit"]
const SMALL := ["Kerb", "Vent", "Cone", "Bag", "Dish"]
const SHOPS := ["kafe", "books", "repair"]
const PAINTED := ["poster", "poster", "soot"]
const MURALS := [["bull", Vector3(-32.4, 3.9, -13.5), 5.4], ["run", Vector3(32.6, 3.6, -13.5), 5.8], ["eye", Vector3(-34.6, 9.2, -13.5), 3.6]]
const CLOTHS := [Color("3f7078"), Color("b9a06a"), Color("cfc6b2"), Color("5e6f86")]
const WRECKS := [["car_sedan", Vector3(-5.0, 0, -47.0), 0.9], ["car_taxi", Vector3(4.5, 0, -50.0), -0.5], ["car_hatchback", Vector3(-9.5, 0, -55.0), 2.6], ["car_stationwagon", Vector3(8.5, 0, -57.0), 0.3], ["car_sedan", Vector3(0.5, 0, -62.0), 1.7], ["car_police", Vector3(-5.0, 0, -69.0), -0.8], ["car_taxi", Vector3(7.0, 0, -72.0), 2.9], ["car_sedan", Vector3(52.0, 0, 2.0), 1.2], ["car_hatchback", Vector3(-51.0, 0, -3.0), 1.9]]
const HEAPS := [[Vector3(-11.0, 0, -46.0), 4.0], [Vector3(11.0, 0, -47.0), 4.5], [Vector3(-3.0, 0, -54.0), 3.5], [Vector3(12.0, 0, -65.0), 6.0], [Vector3(-12.0, 0, -73.0), 6.5], [Vector3(57.0, 0, -4.0), 5.0], [Vector3(-58.0, 0, 3.0), 5.0], [Vector3(3.0, 0, -82.0), 8.0], [Vector3(-10.0, 0, -88.0), 9.0], [Vector3(12.0, 0, -90.0), 9.0]]
const BOARDS := [-23.0, 22.0]
const BOARD_Z := -39.5
const TREES := [[Vector3(-16.4, 0, -50.0), 9.0], [Vector3(16.4, 0, -54.0), 8.5], [Vector3(-16.4, 0, -62.0), 10.0], [Vector3(16.4, 0, -68.0), 9.5], [Vector3(-56.0, 0, -10.4), 9.0], [Vector3(57.0, 0, -10.4), 9.5]]
const WIRES := [[-46.0, 14.5], [-54.0, 12.8], [-66.0, 15.5], [-78.0, 13.4]]

var street: Node3D
var lots: Array[Dictionary] = []

var _rows := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 21
	for lot in lots:
		_facade(lot)
		_roof(lot)
	_road()
	_edges()
	_green()
	_plant()


static func plane(kind: String, x: float) -> float:
	if kind == "F":
		return 0.4 if absf(x) < 0.21 else 0.6
	return 0.4 if kind in "GH" and x > 0.19 else 0.6


static func top(kind: String, x: float) -> float:
	if kind == "H":
		return 2.95 if x < 0.2 else 2.25
	return 1.55 if kind == "B" else 2.25


func _on(lot: Dictionary, x: float, y: float, out := 0.0) -> Transform3D:
	var place: Transform3D = lot.node.transform
	var turn := place.basis.orthonormalized()
	return Transform3D(turn, place * Vector3(x, y, plane(lot.kind, x)) + turn.z * out)


func _put(title: String, at: Transform3D, size := Vector3.ONE) -> void:
	var key := "%s %d %d" % [title, signf(at.origin.x), floori(at.origin.z / CHUNK)]
	if not _rows.has(key):
		_rows[key] = {title = title, list = []}
	_rows[key].list.append(at.scaled_local(size))


func _facade(lot: Dictionary) -> void:
	if lot.tall != 1.0:
		return
	var wide: float = HALF[lot.kind]
	var bay := 0.0 if lot.kind in "BD" else 0.2
	var grown: float = lot.size / UNIT
	var ladder := _rng.randf() < 0.45
	var column := bay + BAY * _rng.randi_range(-1, 0)
	for i in range(-3, 3):
		var x := bay + BAY * (i + 0.5)
		if absf(x) > wide - 0.1:
			continue
		for floor_ in range(1, 4):
			var y := LOW + STOREY * floor_
			if y + 0.4 > top(lot.kind, x):
				continue
			var covered := ladder and absf(x - column) < 0.3
			if covered and x > column and plane(lot.kind, x) == plane(lot.kind, x - BAY):
				_put("Escape", _on(lot, column, y + 0.01), Vector3.ONE * grown)
			elif not covered and _rng.randf() < 0.2:
				_put("AirCon", _on(lot, x, y + 0.05).translated(Vector3.DOWN * 1.05), Vector3.ONE * 1.25)
	for side: float in [-1.0, 1.0]:
		if _rng.randf() < 0.7:
			var x := (wide - 0.035) * side
			var tall: float = top(lot.kind, x) * lot.size - 0.4
			var count := roundi(tall / 4.62 / grown)
			for i in count:
				_put("Drain", _on(lot, x, 0.1).translated(Vector3.UP * tall * i / count), Vector3(grown, tall / 4.62 / count, grown))
	if not lot.near:
		return
	var dice := _rng.randf()
	if dice < 0.45:
		_sign(SHOPS[_rng.randi() % SHOPS.size()], _on(lot, {F = -0.6, G = -0.2, H = -0.2}.get(lot.kind, bay), 0.775, 0.16), Vector2(4.4, 1.1))
	if not ladder and (dice > 0.6 or lot.kind == "G"):
		var flank := _on(lot, 0.17 if lot.kind == "G" else -wide + 0.17, 1.42, 0.85)
		for turn: float in [PI / 2.0, -PI / 2.0]:
			_sign(["hotel", "nyx"][int(dice * 40.0) % 2], flank.rotated_local(Vector3.UP, turn).translated_local(Vector3(0, 0, 0.09)), Vector2(1.05, 4.2))
	elif not ladder and dice > 0.3:
		_banner(_on(lot, bay + (BAY if lot.kind != "C" else 0.0), 1.5, 0.22), CLOTHS[_rng.randi() % CLOTHS.size()])
	if _rng.randf() < 0.75:
		_decal(PAINTED[_rng.randi() % PAINTED.size()], _on(lot, bay + BAY * _rng.randi_range(-1, 1), 0.36), Vector2(1.35, 1.35))


func _roof(lot: Dictionary) -> void:
	var wide: float = HALF[lot.kind]
	var busy: bool = street.roofs.any(func(at: Vector3) -> bool: return Build.flat(at - lot.node.position).length() < 6.0) or BOARDS.any(func(x: float) -> bool: return Vector2(lot.node.position.x - x, lot.node.position.z - BOARD_Z).length() < 9.0)
	for i in range(-1, 2):
		if busy or _rng.randf() < 0.2:
			continue
		var x := wide * 0.62 * i + _rng.randf_range(-0.06, 0.06)
		var at := _on(lot, x, top(lot.kind, x)).translated_local(Vector3(0, 0, -lot.size * _rng.randf_range(0.35, 0.75)))
		_put(ROOF[_rng.randi() % ROOF.size()], at.rotated_local(Vector3.UP, (_rng.randi() % 4) * PI / 2.0 + _rng.randf_range(-0.08, 0.08)), Vector3.ONE * _rng.randf_range(1.0, 1.3))


func _road() -> void:
	for car: Array in WRECKS:
		var node: Node3D = street.useful(car[0], car[1] + Vector3.DOWN * 0.25, 5.2)
		node.rotation = Vector3(0.05 * sin(car[2] * 5.0), car[2], 0.09 * cos(car[2] * 9.0))
		for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = Build.shade(street.KIT, {palette = street._paint.albedo_texture, role = 1, wreck = true, body = street.CARS[car[0]] * 0.6})
		add_child(node)
	for heap: Array in HEAPS:
		for i in int(heap[1] * 9.0):
			var far: float = sqrt(_rng.randf()) * heap[1]
			var a := _rng.randf() * TAU
			var size: float = lerpf(2.6, 0.35, far / heap[1]) * _rng.randf_range(0.5, 1.25)
			var at: Vector3 = heap[0] + Vector3(cos(a) * far, (heap[1] - far) * 0.16 - 0.2, sin(a) * far)
			_put("Rock%d" % (1 + _rng.randi() % 2), Transform3D(Basis.from_euler(Vector3(_rng.randf(), _rng.randf(), _rng.randf()) * TAU), at), Vector3(1.0, 0.8, 1.0) * size)
	for wire: Array in WIRES:
		for k in 2:
			_put("Wire", Transform3D(Basis(Vector3.UP, 0.05 * k), Vector3(0, wire[1] + 0.35 * k, wire[0] - 0.5 * k)), Vector3(1.0, 1.0 + 0.3 * k, 1.0))
	for side: float in [-1.0, 1.0]:
		var stop := Transform3D(Basis.IDENTITY, Vector3(43.5 * side, 0, -10.6))
		_put("Shelter", stop)
		_glaze(stop)


func _edges() -> void:
	for side: float in [-1.0, 1.0]:
		for i in 27:
			for row: Array in [[Vector3(14.0 * side, 0, -41.0 - i * 2.0), 0.0], [Vector3((44.0 + i * 2.0) * side, 0, -8.0), PI / 2.0], [Vector3((44.0 + i * 2.0) * side, 0, 8.0), PI / 2.0]]:
				_put("Kerb", Transform3D(Basis.from_euler(Vector3(0.0, row[1], _rng.randf_range(-0.03, 0.03))), row[0] + Vector3.DOWN * _rng.randf_range(0.02, 0.05)))
		for i in 26:
			var z := -14.5 - i * 1.9
			var x: float = (street.front(z) - _rng.randf_range(0.5, 0.95)) * side
			if _rng.randf() < 0.35:
				continue
			_put(["Bag", "Bag", "Crate", "Bag", "Crate"][i % 5], Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(x, 0, z)), Vector3.ONE * _rng.randf_range(0.85, 1.35))
		for i in 6:
			_put("Cone", Transform3D(Basis(Vector3.UP, i), Vector3((2.0 + i * 2.1) * side, -0.02, -43.2 - 0.4 * sin(i * 3.0))), Vector3.ONE * 1.5)
	for at: Transform3D in street.edge(2.0):
		_put("Kerb", Transform3D(at.basis * Basis(Vector3.BACK, _rng.randf_range(-0.03, 0.03)), at.origin + Vector3.DOWN * _rng.randf_range(0.02, 0.05)))
		for i in 2:
			_put("Rock%d" % (1 + i), at.translated_local(Vector3(0.25 + absf(_rng.randfn(0.0, 0.5)), 0.01, _rng.randf_range(-1.0, 1.0))).orthonormalized(), Vector3.ONE * _rng.randf_range(0.08, 0.3))
	for row: Array in MURALS:
		add_child(stick(row[0], Transform3D(Basis.IDENTITY, row[1]), Vector2.ONE * row[2], Build.WALLS, 2.0))
	for x: float in BOARDS:
		var stand := Transform3D(Basis(Vector3.UP, -0.35 * signf(x)), Vector3(x, _height(x), BOARD_Z))
		_put("Frame", stand)
		_sign("board", stand.translated_local(Vector3(0, 2.65, 0.14)), Vector2(6.3, 3.2))


func _green() -> void:
	for i in TREES.size():
		var tree := Flora.tree("oak", i + 3, TREES[i][1])
		tree.position = TREES[i][0]
		add_child(tree)
	for side: float in [-1.0, 1.0]:
		Flora.scatter(self, "litter", Rect2(minf(15.0 * side, 27.0 * side), -30.0, 12.0, 16.0), 130, 4 + int(side), 0.7)
		Flora.scatter(self, "litter", Rect2(minf(29.0 * side, 43.0 * side), -12.0, 14.0, 24.0), 110, 8 + int(side), 0.7)
		Flora.scatter(self, "grass", Rect2(16.4 * side - 2.2, -92.0, 4.4, 50.0), 600, 12 + int(side), 0.7)
		Flora.scatter(self, "grass", Rect2(minf(31.0 * side, 43.0 * side), 13.0, 12.0, 20.0), 700, 31 + int(side), 0.7)
	Flora.scatter(self, "grass", Rect2(-13.0, -94.0, 26.0, 50.0), 450, 17, 0.6)


func _height(x: float) -> float:
	var best := 10.0
	for lot in lots:
		if signf(lot.node.position.x) == signf(x) and absf(lot.node.position.z - BOARD_Z) < 6.0 and absf(lot.node.position.x - x) < 7.0:
			best = maxf(best, lot.node.transform.origin.y + top(lot.kind, 0.0) * lot.size * lot.tall)
	return best


func _plant() -> void:
	var cast := Build.shade(preload("res://shaders/cast.gdshader"))
	var stone := Build.shade(cast.shader, {only = 7.0, tint = Color("a39c90")})
	var bits := Build.parts(BITS)
	bits.merge(Build.parts(ROCKS))
	for row: Dictionary in _rows.values():
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = bits[row.title].get_child(0).mesh
		many.instance_count = row.list.size()
		for i in row.list.size():
			many.set_instance_transform(i, row.list[i])
			many.set_instance_custom_data(i, Color(0, _rng.randf(), 0, 0))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = stone if row.title.begins_with("Rock") else cast
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if row.title in SMALL:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		if Lean.on():
			Lean.slim(node)
	for title: String in bits:
		bits[title].free()


func _sign(title: String, at: Transform3D, size: Vector2) -> void:
	var sheet := QuadMesh.new()
	sheet.size = size
	var node := Build.add(self, sheet, Build.shade(preload("res://shaders/sign.gdshader"), {picture = load(ART % ("sign_" + title)), power = 0.35 if title == "board" else 1.7}))
	node.transform = at


func _banner(at: Transform3D, color: Color) -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(1.5, 5.0)
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.center_offset = Vector3(0, -2.5, 0)
	sheet.subdivide_width = 5
	sheet.subdivide_depth = 14
	var node := Build.add(self, sheet, Build.shade(preload("res://shaders/banner.gdshader"), {tint = color, seed = _rng.randf() * 9.0}))
	node.transform = at


func _glaze(at: Transform3D) -> void:
	var pane := Build.paint(Color(0.62, 0.78, 0.8, 0.22))
	pane.roughness = 0.06
	pane.metallic_specular = 0.8
	pane.cull_mode = BaseMaterial3D.CULL_DISABLED
	for sheet: Array in [[Vector3(4.4, 2.1, 0.03), Vector3(0, 1.45, -0.7)], [Vector3(0.03, 2.1, 1.3), Vector3(-2.2, 1.45, -0.05)], [Vector3(0.03, 2.1, 1.3), Vector3(2.2, 1.45, -0.05)]]:
		var node := Build.add(self, Build.box(sheet[0]), pane)
		node.transform = at.translated_local(sheet[1])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _decal(title: String, at: Transform3D, size: Vector2) -> void:
	add_child(stick(title, at, size, Build.WALLS))


static func stick(title: String, at: Transform3D, size: Vector2, layer: int, deep := 0.8) -> Decal:
	var mark := Decal.new()
	mark.texture_albedo = load(ART % title)
	var pic := Vector2(mark.texture_albedo.get_size())
	mark.size = Vector3(size.x, deep, size.x * pic.y / pic.x)
	mark.cull_mask = layer
	mark.normal_fade = 0.4
	mark.transform = at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	return mark
