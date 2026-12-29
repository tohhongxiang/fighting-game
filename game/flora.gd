extends RefCounted

const Build = preload("res://build.gd")
const Particles = preload("res://particles.gd")
const Lean = preload("res://lean.gd")
const Growth = preload("res://growth.gd")
const LEAF = preload("res://shaders/leaf.gdshader")
const TURF = preload("res://shaders/turf.gdshader")
const BARK = preload("res://shaders/bark.gdshader")
const ATLAS = preload("res://assets/flora/leaves.png")
const GRID := 4.0
const RAW := 11.0
const SHED := {amount = 60, life = 2.0, leaf = true, colors = [Color.WHITE, Color.WHITE], size = [0.35, 0.8], grow = [1.0, 1.0, 0.0], speed = [2.0, 8.0], spread = 85.0, drag = [2.0, 5.0], pull = -5.0, ball = 2.6, churn = 4.0, spin = 260.0}
const VARIANTS := 5
const DRIFT := {amount = 34, life = 9.0, leaf = true, colors = [Color.WHITE, Color.WHITE], size = [0.16, 0.34], grow = [0.0, 1.0, 0.0], speed = [0.2, 0.9], spread = 180.0, pull = -0.32, churn = 1.4, spin = 110.0}
const OLIVE := [Color("37432b"), Color("97a674"), Color("a59a5c")]
const LEAVES := {
	oak = {cell = 0, form = "fan", size = Vector2(1.55, 1.55), hue = OLIVE},
	willow = {cell = 1, form = "hang", size = Vector2(0.95, 3.8), hue = [Color("35422a"), Color("a3ae76"), Color("bdb06a")], flex = 0.8, soft = 0.6},
	banyan = {cell = 2, form = "fan", size = Vector2(1.6, 1.6), hue = [Color("1f3024"), Color("7d9270"), Color("8f8d57")], gloss = 0.6},
	pine = {cell = 3, form = "fan", size = Vector2(1.7, 1.7), hue = [Color("1e2c27"), Color("67806c"), Color("7f8258")], flex = 0.12},
	grass = {cell = 4, form = "star", size = Vector2(0.95, 0.62), hue = [Color("39452a"), Color("a0a873"), Color("b7a86e")], soft = 0.9, flex = 0.3},
	turf = {cell = 4, form = "star", size = Vector2(0.8, 0.42), hue = [Color("333f27"), Color("8f9c6b"), Color("aea06a")], soft = 0.9, flex = 0.16, shader = TURF},
	reeds = {cell = 5, form = "star", size = Vector2(1.3, 2.9), hue = [Color("3d472f"), Color("a8ad80"), Color("b9a674")], soft = 0.6, flex = 0.35},
	fern = {cell = 6, form = "frond", size = Vector2(0.62, 1.15), hue = [Color("26371f"), Color("83996a"), Color("9a9156")], soft = 0.5, flex = 0.14},
	ivy = {cell = 7, form = "wall", size = Vector2(1.25, 1.25), hue = [Color("22301e"), Color("788d60"), Color("8f6a4a")], soft = 0.55, flex = 0.05, gloss = 0.5},
	lily = {cell = 8, form = "flat", size = Vector2(1.7, 1.7), hue = [Color("34492c"), Color("9db47c"), Color("a88b62")], soft = 1.0, flex = 0.0, gloss = 0.8},
	duckweed = {cell = 9, form = "flat", size = Vector2(2.6, 2.6), hue = [Color("4b5f30"), Color("a9ba74"), Color("b5b070")], soft = 1.0, flex = 0.0},
	beard = {cell = 10, form = "hang", size = Vector2(0.8, 2.6), hue = [Color("4d5747"), Color("a7b09a"), Color("9a9c80")], soft = 0.6, flex = 0.7},
	bush = {cell = 11, form = "fan", size = Vector2(0.85, 0.85), hue = [Color("26321f"), Color("83946a"), Color("9d925a")], flex = 0.08},
	bloom = {cell = 12, form = "flat", size = Vector2(0.62, 0.62), hue = [Color("8d7f8c"), Color("f0e6ea"), Color("e6d2dc")], soft = 0.4, flex = 0.0, wood = Color("f2dfe6")},
	twigs = {cell = 13, form = "fan", size = Vector2(1.5, 1.5), hue = OLIVE, flex = 0.15},
	vine = {cell = 14, form = "hang", size = Vector2(0.85, 3.2), hue = [Color("22301e"), Color("80946a"), Color("97895a")], soft = 0.5, flex = 0.35, gloss = 0.4},
	litter = {cell = 15, form = "flat", size = Vector2(1.5, 1.5), hue = [Color("3c3226"), Color("9c8a64"), Color("a87a48")], soft = 1.0, flex = 0.0},
}
const WOODS := {
	oak = [Color("40362d"), Color("a0927f"), 0.35], willow = [Color("3a332a"), Color("948a74"), 0.45], banyan = [Color("48423a"), Color("aaa294"), 0.5],
	mangrove = [Color("3b302a"), Color("9a8877"), 0.35], cypress = [Color("46362d"), Color("9a8068"), 0.1], pine = [Color("41312a"), Color("9d7f68"), 0.2], dead = [Color("4c4a47"), Color("bdb8ae"), 0.3],
}
const SPECIES := {
	oak = {leaf = "oak", trunk = 3.0, wide = 0.52, levels = 3, forks = [4, 3, 3], spread = 0.72, shrink = 0.72, lift = 0.1, knot = 0.16, cards = 10, roots = 6, reach = 1.5, deep = 0.4},
	willow = {leaf = "willow", trunk = 3.4, wide = 0.6, levels = 3, forks = [4, 3, 3], spread = 0.85, shrink = 0.68, lift = 0.02, knot = 0.2, cards = 8, roots = 5, reach = 1.6, deep = 4.0},
	banyan = {leaf = "banyan", trunk = 2.4, wide = 0.85, levels = 3, forks = [5, 3, 3], spread = 1.0, shrink = 0.78, lift = 0.07, knot = 0.2, cards = 9, roots = 9, reach = 2.0, deep = 4.0, props = 14, beard = 14},
	mangrove = {leaf = "banyan", trunk = 2.6, wide = 0.42, levels = 3, forks = [3, 3, 3], spread = 0.75, shrink = 0.76, lift = 0.08, knot = 0.28, cards = 10, stilts = 11, reach = 2.6, deep = 4.0, beard = 6},
	pine = {leaf = "pine", trunk = 9.6, wide = 0.42, levels = 1, whorls = 9, spread = 1.35, lift = 0.05, knot = 0.12, cards = 15, roots = 5, reach = 1.0, deep = 0.4},
	cypress = {leaf = "pine", trunk = 9.0, wide = 0.26, levels = 0, spire = 330, knot = 0.02, cards = 0, roots = 0, reach = 0.6, deep = 0.3},
	dead = {leaf = "twigs", trunk = 3.6, wide = 0.55, levels = 4, forks = [3, 2, 2, 2], spread = 0.72, shrink = 0.76, lift = 0.05, knot = 0.34, cards = 2, roots = 7, reach = 1.7, deep = 4.0, beard = 12},
}

static var _woods := {}
static var _cards := {}
static var _paints := {}
static var _barks := {}
static var _shrubs := {}


static func tree(species: String, seed_: int, tall := RAW) -> Node3D:
	var parts := _grow(species, seed_)
	var node := Node3D.new()
	Build.add(node, parts.wood, bark(species)).name = "TreeSkin"
	var crown := _instances(parts.crown, SPECIES[species].leaf)
	crown.name = "TreeLeaves"
	node.add_child(crown)
	if parts.has("beard"):
		var beard := _instances(parts.beard, "beard")
		beard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(beard)
	for part: Node3D in node.get_children():
		part.scale = Vector3.ONE * tall / RAW
	return node


static func outlined(species: String, seed_: int, tall := RAW) -> Node3D:
	var node := tree(species, seed_, tall)
	var line := Build.add(node, _shell(_grow(species, seed_).wood), Build.paint(Build.INK, true))
	line.name = "TreeLine"
	line.scale = Vector3.ONE * tall / RAW
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func bush(seed_: int, size := 1.8, kind := "bush") -> Node3D:
	var node := Node3D.new()
	if kind == "fern":
		node.add_child(_instances(_shrub("fern", seed_), "fern"))
		node.scale = Vector3.ONE * size
		return node
	node.add_child(_instances(_shrub("bush", seed_), "bush"))
	if kind == "bloom":
		node.add_child(_instances(_shrub("bloom", seed_), "bloom"))
	node.scale = Vector3.ONE * size / 1.8
	node.rotation.y = seed_ * 2.4
	return node


static func potted(seed_: int, size := 1.8, kind := "bush") -> Node3D:
	var node := Node3D.new()
	var plant := tree("cypress", seed_, size) if kind == "cypress" else bush(seed_, size, kind)
	plant.position.y = 0.72
	node.add_child(plant)
	var pot := CylinderMesh.new()
	pot.top_radius = 0.62
	pot.bottom_radius = 0.42
	pot.height = 0.8
	pot.radial_segments = 20
	Build.add(node, pot, Build.stone(Color("a39d92")), Vector3.UP * 0.4)
	Build.add(node, Build.hoop(0.54, 0.7), Build.stone(Color("b5afa3")), Vector3.UP * 0.8)
	return node


static func scatter(parent: Node, kind: String, area: Rect2, count: int, seed_: int, size := 1.0) -> MultiMeshInstance3D:
	var rng := _dice(seed_)
	var spots: Array[Transform3D] = []
	for i in count:
		var at := area.position + Vector2(rng.randf(), rng.randf()) * area.size
		spots.append(Transform3D(_turned(rng, 0.12 if LEAVES[kind].form != "flat" else 0.0).scaled(Vector3.ONE * size * rng.randf_range(0.65, 1.25)), Vector3(at.x, 0.0, at.y)))
	return plant(parent, kind, spots, seed_)


static func plant(parent: Node, kind: String, spots: Array[Transform3D], seed_: int) -> MultiMeshInstance3D:
	var rng := _dice(seed_)
	var shades := PackedFloat32Array()
	for spot in spots:
		shades.append(rng.randf_range(0.65, 1.0))
	var node := _instances(_many(kind, spots, shades, rng), kind)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


static func ivy(parent: Node, wall: Transform3D, size: Vector2, seed_: int, hang := false) -> void:
	var rng := _dice(seed_)
	var leaves: Array[Transform3D] = []
	var vines: Array[Transform3D] = []
	for i in maxi(2, int(size.x / 1.5)):
		var at := Vector2(rng.randf() * size.x, size.y if hang else 0.0)
		var way := Vector2(0, -1.0 if hang else 1.0)
		var left := size.y * rng.randf_range(0.35, 1.0)
		while left > 0.0 and at.x > -0.3 and at.x < size.x + 0.3 and at.y > -0.3 and at.y < size.y + 0.3:
			way = (way + Vector2(rng.randf_range(-0.55, 0.55), (-0.1 if hang else 0.1))).normalized()
			at += way * 0.42
			left -= 0.42
			for k in 2:
				var spot := at + Vector2(rng.randfn(0.0, 0.35), rng.randfn(0.0, 0.25))
				var basis := Basis(Vector3.BACK, rng.randf_range(-0.9, 0.9)) * Basis(Vector3.RIGHT, rng.randf_range(-0.45, 0.1))
				leaves.append(wall * Transform3D(basis.scaled(Vector3.ONE * rng.randf_range(0.55, 1.1) * (0.6 + 0.4 * clampf(left, 0.0, 1.0))), Vector3(spot.x, spot.y, rng.randf_range(0.05, 0.22))))
			if hang and rng.randf() < 0.12:
				vines.append(wall * Transform3D(Basis().scaled(Vector3(1, rng.randf_range(0.5, 1.1), 1)), Vector3(at.x, at.y, 0.25)))
	plant(parent, "ivy", leaves, seed_)
	if not vines.is_empty():
		plant(parent, "vine", vines, seed_)


static func shed(look := SHED) -> GPUParticles3D:
	var node := GPUParticles3D.new()
	node.amount = look.amount
	node.lifetime = look.life
	node.process_material = Particles._motion(look, 1.0, Color.WHITE)
	node.draw_pass_1 = _card("bush")
	node.material_override = paint("bush")
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func drift(half: Vector3) -> GPUParticles3D:
	var node := shed(DRIFT)
	node.preprocess = DRIFT.life
	node.process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	node.process_material.emission_box_extents = half
	node.visibility_aabb = AABB(half * -1.5, half * 3.0)
	return node


static func paint(kind: String) -> ShaderMaterial:
	if not _paints.has(kind):
		var look: Dictionary = LEAVES[kind]
		var m := ShaderMaterial.new()
		m.shader = look.get("shader", LEAF)
		m.set_shader_parameter("atlas", ATLAS)
		for i in 3:
			m.set_shader_parameter(["dark", "pale", "aged"][i], look.hue[i])
		m.set_shader_parameter("wood", look.get("wood", Color("54463a")))
		m.set_shader_parameter("soft", look.get("soft", 0.75))
		m.set_shader_parameter("flex", look.get("flex", 0.3))
		m.set_shader_parameter("gloss", look.get("gloss", 0.3))
		m.set_shader_parameter("upright", not look.form in ["hang", "wall"])
		_paints[kind] = m
	return _paints[kind]


static func bark(species: String) -> ShaderMaterial:
	if not _barks.has(species):
		var m := ShaderMaterial.new()
		m.shader = BARK
		m.set_shader_parameter("dark", WOODS[species][0])
		m.set_shader_parameter("pale", WOODS[species][1])
		m.set_shader_parameter("mossy", WOODS[species][2])
		m.set_shader_parameter("drowned", 1.0 if SPECIES[species].deep > 1.0 else 0.0)
		_barks[species] = m
	return _barks[species]


static func _dice(seed_: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 7919 + 13
	return rng


static func _turned(rng: RandomNumberGenerator, tilt: float) -> Basis:
	return Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-tilt, tilt))


static func _instances(crowd: MultiMesh, kind: String) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = crowd
	node.material_override = paint(kind)
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return node


static func _many(kind: String, spots: Array[Transform3D], shades: PackedFloat32Array, rng: RandomNumberGenerator) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = _card(kind)
	if Lean.on() and spots.size() > Lean.CROWN.get(LEAVES[kind].form, INF):
		spots = Lean.thin(spots)
		shades = PackedFloat32Array(range(spots.size()).map(func(i: int) -> float: return shades[i * 2]))
	many.instance_count = spots.size()
	var buffer := PackedFloat32Array()
	buffer.resize(spots.size() * 16)
	for i in spots.size():
		var b := spots[i].basis
		var o := spots[i].origin
		var row := [b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z, rng.randf(), shades[i], rng.randf(), 0.0]
		for k in 16:
			buffer[i * 16 + k] = row[k]
	many.buffer = buffer
	return many


static func _shrub(kind: String, seed_: int) -> MultiMesh:
	var key := "%s %d" % [kind, posmod(seed_, VARIANTS)]
	if _shrubs.has(key):
		return _shrubs[key]
	var rng := _dice(posmod(seed_, VARIANTS))
	var spots: Array[Transform3D] = []
	var shades := PackedFloat32Array()
	for i: int in {bush = 90, bloom = 26, fern = 3}[kind]:
		var turn := i * 2.4 + rng.randf()
		var high := rng.randf_range(0.05, 1.0)
		var out := Vector3(cos(turn) * sqrt(1.0 - high * high), high, sin(turn) * sqrt(1.0 - high * high))
		var far := 1.0 if kind == "bloom" else rng.randf_range(0.3, 0.8)
		var lump := 1.0 + 0.22 * sin(turn * 3.0 + high * 4.0)
		if kind == "fern":
			spots.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * rng.randf_range(0.6, 1.0)), Vector3(cos(turn), 0, sin(turn)) * 0.12 * i))
			shades.append(1.0)
			continue
		spots.append(Transform3D(_toward(out, rng).scaled(Vector3.ONE * rng.randf_range(0.8, 1.3)), Vector3(out.x * 1.05, out.y * 1.15 + 0.12, out.z * 1.05) * far * lump))
		shades.append(clampf(far * 0.75 + high * 0.45, 0.2, 1.0))
	_shrubs[key] = _many(kind, spots, shades, rng)
	return _shrubs[key]


static func _toward(way: Vector3, rng: RandomNumberGenerator) -> Basis:
	var y := way.normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.BACK).normalized().rotated(y, rng.randf() * TAU)
	return Basis(x, y, x.cross(y))


static func _card(kind: String) -> ArrayMesh:
	if _cards.has(kind):
		return _cards[kind]
	var look: Dictionary = LEAVES[kind]
	var wide: float = look.size.x
	var tall: float = look.size.y
	var corner := Vector2(look.cell % int(GRID), floori(look.cell / GRID)) / GRID
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cut := 2 if Lean.on() else 1
	var sheet := func(across: int, along: int, place: Callable) -> void:
		along /= cut
		for i in across:
			for k in along:
				for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var u := Vector2((i + c.x) / float(across), (k + c.y) / float(along))
					st.set_uv(corner + (Vector2(0.004, 0.004) + Vector2(u.x, 1.0 - u.y) * 0.992) / GRID)
					st.set_color(Color((1.0 - u.y) if look.form == "hang" else u.y, 1.0, 1.0))
					st.add_vertex(place.call(u.x - 0.5, u.y))
	match look.form:
		"fan":
			for turn: float in [0.0, 1.45]:
				var about := Basis(Vector3.UP, turn)
				sheet.call(2, 2, func(x: float, y: float) -> Vector3: return about * Vector3(x * wide, (y - 0.12) * tall, absf(x) * wide * 0.45 + 0.22 * tall * y * y))
		"star":
			for i in 3:
				var about := Basis(Vector3.UP, i * PI / 3.0 + 0.2)
				sheet.call(1, 2, func(x: float, y: float) -> Vector3: return about * Vector3(x * wide, y * tall, 0.12 * wide * y * y))
		"hang":
			for turn: float in [0.0, 1.3]:
				var about := Basis(Vector3.UP, turn)
				sheet.call(1, 4, func(x: float, y: float) -> Vector3: return about * Vector3(x * wide, (y - 1.0) * tall, 0.0))
		"frond":
			for i in 8:
				var about := Basis(Vector3.UP, i * TAU / 8.0 + 0.35 * sin(i * 3.0))
				var rise := 0.55 + 0.18 * sin(i * 5.0)
				sheet.call(2, 4, func(x: float, y: float) -> Vector3: return about * Vector3(x * wide, tall * (rise * y * 1.5 - 0.62 * y * y) - absf(x) * 0.12, tall * 0.95 * y * (0.55 + 0.45 * y)))
		"wall":
			sheet.call(2, 2, func(x: float, y: float) -> Vector3: return Vector3(x * wide, (y - 0.5) * tall, 0.22 * wide * (0.5 - absf(x)) + 0.1 * (1.0 - y)))
		"flat":
			sheet.call(2, 2, func(x: float, y: float) -> Vector3: return Vector3(x * wide, 0.03 + 0.05 * wide * (x * x + (y - 0.5) * (y - 0.5)), (y - 0.5) * tall))
	st.index()
	st.generate_normals()
	_cards[kind] = st.commit()
	return _cards[kind]


static func _shell(wood: ArrayMesh) -> ArrayMesh:
	var arrays := wood.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var girth: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	for i in points.size():
		points[i] += normals[i] * minf(0.055, girth[i].x * 0.4)
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	order.reverse()
	var bare := []
	bare.resize(Mesh.ARRAY_MAX)
	bare[Mesh.ARRAY_VERTEX] = points
	bare[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bare)
	return mesh


static func _grow(species: String, seed_: int) -> Dictionary:
	var key := "%s %d" % [species, seed_]
	if _woods.has(key):
		return _woods[key]
	var plan: Dictionary = SPECIES[species]
	var rng := _dice(seed_)
	var growth := Growth.new(plan, rng)
	var parts := growth.done(RAW)
	var spots: Array[Transform3D] = []
	var shades := PackedFloat32Array()
	for i in growth.twigs.size():
		var at := growth.twigs[i]
		var out: Vector3 = (at - parts.heart) / parts.far
		var basis: Basis
		if LEAVES[plan.leaf].form == "hang":
			basis = Basis(Vector3.UP, atan2(out.x, out.z) + rng.randf_range(-0.6, 0.6)).scaled(Vector3(1, rng.randf_range(0.6, 1.15) * clampf(at.y / 5.5, 0.4, 1.25), 1))
		elif plan.has("spire"):
			basis = _toward(growth.ways[i], rng).scaled(Vector3.ONE * lerpf(1.0, 0.5, at.y / RAW))
		else:
			basis = _toward(growth.ways[i] * 0.7 + out.normalized(), rng).scaled(Vector3.ONE * rng.randf_range(0.75, 1.2))
		spots.append(Transform3D(basis, at))
		shades.append(rng.randf_range(0.6, 1.0) if plan.has("spire") else clampf(out.length() * 0.85 + out.y * 0.3, 0.12, 1.0))
	parts.crown = _many(plan.leaf, spots, shades, rng)
	if plan.has("beard"):
		var beards: Array[Transform3D] = []
		var even := PackedFloat32Array()
		for i: int in mini(plan.beard, growth.knees.size()):
			beards.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.1, rng.randf_range(0.5, 1.2), 1.1)), growth.knees[(i * 7 + 2) % growth.knees.size()]))
			even.append(0.85)
		parts.beard = _many("beard", beards, even, rng)
	_woods[key] = parts
	return parts
