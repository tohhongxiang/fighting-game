extends "res://arena.gd"

const Particles = preload("res://particles.gd")
const Flora = preload("res://flora.gd")
const TANKS := [[Vector3(-27.0, 0, -11.0), 0.9], [Vector3(21.5, 0, -1.0), -0.8], [Vector3(-16.0, 0, 16.0), 0.2], [Vector3(17.0, 0, 16.5), -0.3], [Vector3(6.0, 0, 3.6), 0.3]]
const TREES := [Vector3(-34.0, 0, -6.0), Vector3(34.0, 0, -7.0)]
const CHIMNEYS := [Vector3(-11.5, 0, 9.5), Vector3(12.0, 0, 10.5), Vector3(-27.0, 0, 2.0), Vector3(26.5, 0, 3.0)]
const POLES := [Vector3(-22.8, 0, -13.0), Vector3(22.8, 0, -13.0)]
const PUDDLES := [[Vector3(-6.5, 0, 5.5), 3.4], [Vector3(5.5, 0, 17.0), 3.8], [Vector3(28.5, 0, -11.5), 3.0], [Vector3(-20.0, 0, 11.5), 3.2]]
const TANK_BLAST := 7.0
const TANK_SIZE := 2.2
const TREE_SIZE := 1.9
const TREE_TALL := 13.5
const TREE_SCALE := Vector3.ONE * 1.25
const CHIMNEY_SIZE := 2.75
const CHIMNEY_TALL := 9.5
const CHIMNEY_SCALE := Vector3.ONE * 1.05
const POLE_SIZE := 1.0
const POLE_FALL := 34
const TRANSFORMER := Vector3(0, 10.4, 1.15)
const TRICKLE := 480
const BURN_FRAMES := 230
const SINK_FRAMES := 80
const SPARK_EVERY := 210
const EMBER := Color(1.9, 0.62, 0.06)
const CALM := Color("00a3bd")

var _clock := 0
var _warm := 0.0


func _ready() -> void:
	_from = Vector3(0, -3, -24)
	for spot: Array in PUDDLES:
		main.hazards.patch("water", spot[0], spot[1], 1 << 30)
	for tank: Array in TANKS:
		_spots.append({kind = "tank", pos = tank[0], turn = tank[1], size = TANK_SIZE, blast = TANK_BLAST})
	for i in TREES.size():
		var node := _marked(main.street.tree(i))
		node.get_node("TreeLine").material_override.set_shader_parameter("sway", 1.0)
		_stand("tree", node, TREES[i], TREE_SCALE, i * 1.4, TREE_SIZE, TREE_TALL)
	for at: Vector3 in CHIMNEYS:
		_stand("chimney", _marked(main.street.chimney()), at, CHIMNEY_SCALE, 0.12 * sin(at.x), CHIMNEY_SIZE, CHIMNEY_TALL)
	for at: Vector3 in POLES:
		var node := _marked(main.street.pole())
		node.position = at
		node.rotation.y = signf(at.x) * -1.2
		add_child(node)
		towers.append({pos = at + node.basis * TRANSFORMER, node = node, size = 2.0})
	_fill()


func _vehicle(_kind: String) -> Node3D:
	var node := _marked(main.street.tank())
	node.scale = Vector3.ONE * 0.95
	var torch := Particles.make("flame", 0.55)
	torch.name = "Torch"
	torch.position = Vector3(0, 2.7, 0)
	torch.emitting = false
	node.add_child(torch)
	var ring := Build.add(node, Build.hoop(0.9, 1.0), Build.paint(Color(EMBER, 0.95), true), Vector3.UP * 0.15)
	ring.name = "Ring"
	ring.visible = false
	return node


func blocks() -> Array:
	return super() + towers.map(func(t: Dictionary) -> Array: return [Build.flat(t.node.position), POLE_SIZE])


func tick() -> void:
	super()
	_clock += 1
	Flora.paint("turf").set_shader_parameter("foot", main.player.position)
	if _clock % SPARK_EVERY == 0 and not towers.is_empty():
		main.hazards.spray("sparks", towers[_clock / SPARK_EVERY % towers.size()].pos + Vector3.UP * 1.4, 0.35, Build.hue("lightning"))
	if _clock % TRICKLE == 0 and main.titan.health > 0.0:
		restock(1)
	var wanted: bool = not main.titan.stumps().is_empty() and main.titan.health > 0.0
	_warm = move_toward(_warm, 1.0 if wanted else 0.0, 0.06)
	if _warm == 0.0 and not wanted:
		_glow(CALM if main.titan.health > 0.0 else Color.BLACK)
		return
	_glow(CALM.lerp(EMBER * (1.0 + 0.5 * sin(_clock * 0.25)), _warm))


func _glow(tint: Color) -> void:
	for thing: Dictionary in cars + columns:
		if thing.kind == "chimney":
			continue
		if thing.get("tint") != tint:
			thing.tint = tint
			var ink: ShaderMaterial = thing.node.find_child("*Line", true, false).material_override
			ink.set_shader_parameter("tint", tint)
			ink.set_shader_parameter("power", DIM if tint == CALM else 1.0)
			if thing.kind == "tank":
				thing.node.get_node("Torch").emitting = tint != CALM
				thing.node.get_node("Ring").visible = tint != CALM
				thing.node.get_node("Ring").scale = Vector3(1, 0.5, 1) * (2.6 + 0.35 * sin(_clock * 0.2))


func light_near(center: Vector3, radius: float) -> bool:
	for tree in near(columns, center, radius + 0.6).filter(func(c: Dictionary) -> bool: return c.kind == "tree"):
		tree.lit = true
		var way := Vector3.FORWARD
		for at: Vector3 in main.titan.bait():
			if Build.flat(at - tree.pos).length() < TREE_TALL:
				way = Build.flat(at - tree.pos).normalized()
		_topple(tree, way, "")
	return super.light_near(center, radius)


func strike(reaches: Callable, way: Vector3, force: float) -> Vector3:
	if main.player.burning():
		for tree: Dictionary in columns:
			if tree.kind == "tree" and reaches.call(tree.pos, tree.size - 0.6):
				tree.lit = true
	var contact := super(reaches, way, force)
	for pole in towers.duplicate():
		var foot := Build.flat(pole.node.position)
		if reaches.call(foot, POLE_SIZE):
			contact = foot + Vector3.UP * 1.5
			if force >= 1.0:
				_drop(pole)
	return contact


func _topple(column: Dictionary, way: Vector3, title: String) -> void:
	if way == Vector3.ZERO:
		way = Build.flat(column.pos - main.titan.center()).normalized()
	super(column, way, title)
	if column.kind != "tree":
		return
	var lit := column.has("lit")
	var standing: Node3D = column.node
	var upright := [standing]
	var log_: Node3D = standing.duplicate()
	log_.find_child("*Line", true, false).free()
	log_.visible = false
	add_child(log_)
	if lit:
		for tree: Node3D in [standing, log_]:
			for high: float in [2.5, 5.0, 7.0, 8.5]:
				var flame := Particles.make("flame", 1.6)
				flame.position = Vector3(0, high, 0)
				tree.add_child(flame)
			var ember := Particles.make("embers", 1.0)
			ember.position = Vector3(0, 7.0, 0)
			tree.add_child(ember)
	else:
		var leaves := Flora.shed()
		leaves.position = Vector3(0, 8.0, 0)
		standing.add_child(leaves)
	var lying := Basis(Vector3.UP.cross(way).normalized(), PI / 2.0) * standing.basis
	main.hazards.track_prop("bit", log_, func(t: int, node: Node3D) -> bool:
		var burnt := clampf(t / float(BURN_FRAMES) * 1.6, 0.0, 1.0) if lit else 0.0
		if t <= TOPPLE_FRAMES:
			if is_instance_valid(upright[0]):
				_char(upright[0], burnt)
			return false
		if not node.visible:
			node.basis = lying
			node.visible = true
			main.hazards.track_prop("bit", _fallen_leaves(node), func(late: int, _leaves: Node3D) -> bool: return late > 130)
		_char(node, burnt)
		var end := BURN_FRAMES if lit else SINK_FRAMES + TOPPLE_FRAMES
		node.position.y = -3.0 * smoothstep(end - SINK_FRAMES, end, t)
		return t >= end)


func _char(tree: Node3D, burnt: float) -> void:
	for part: String in ["TreeSkin", "TreeLeaves"]:
		tree.get_node(part).set_instance_shader_parameter("burn", burnt)


func _fallen_leaves(tree: Node3D) -> Node3D:
	var leaves := Flora.shed()
	leaves.position = tree.to_global(Vector3(0, 8.0, 0)) + Vector3.UP
	leaves.one_shot = true
	leaves.explosiveness = 0.95
	leaves.emitting = true
	add_child(leaves)
	return leaves


func _drop(pole: Dictionary) -> void:
	towers.erase(pole)
	var from: Basis = pole.node.basis
	var foot: Vector3 = pole.node.position
	var way := Build.flat(main.titan.center() + Vector3(0, 0, 3.0) - foot).normalized()
	var axis := Vector3.UP.cross(way).normalized()
	main.hazards.spray("sparks", pole.pos, 2.0, Build.hue("lightning"))
	main.sfx.play("zap")
	main.sfx.play("groan")
	main.hazards.track_prop("falling", pole.node, func(t: int, node: Node3D) -> bool:
		node.basis = Basis(axis, 1.72 * pow(t / float(POLE_FALL), 2.2)) * from
		if t % 6 == 0:
			main.hazards.spray("sparks", node.to_global(TRANSFORMER), 1.2, Build.hue("lightning"))
		if t < POLE_FALL:
			return false
		main.shock(foot + way * 12.0)
		return true)
