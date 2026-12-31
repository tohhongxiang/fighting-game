extends Node3D

const Build = preload("res://build.gd")
const PIT = preload("res://shaders/pit.gdshader")
const FOLDER := "res://assets/fx/marks/"
const KINDS := {crack = ["crack_a", "crack_b"], split = ["split"], gouge = ["gouge"], claw = ["claw"], scorch = ["scorch"], rut = ["rut"]}
const LONG := ["split", "gouge", "claw", "rut"]
const TALL := 1.3
const BIG := 2.2
const MOST := [24, 20]
const FADING := 5
const GLOWS := 16
const COOL := 150.0
const PITS := 12
const WOUNDS := 14
const HEAL := 420
const FRESH := 300
const PIT_LEAST := 1.7
const CHIPS := 340
const SLABS := 220
const FALL := 0.022
const LOOSE := 180
const NEAR := 8.0
const SMALL := 0.8
const SWEEP := 30
const LAND := {
	Talos = {tint = Color("857d74"), dust = Color("b3a591"), chip = Color("b9ae9e"), shore = -INF, boulder = {tint = Color("c2b7a7"), paving = Color("a09b93"), earth = Color("7d6751")}},
	Hydra = {tint = Color("716f66"), dust = Color("8f8a70"), shore = -6.0, boulder = {tint = Color("928f84"), paving = Color("6f7174"), earth = Color("4f4a38")}},
	Minotaur = {tint = Color("c0b39e"), dust = Color("cfc4b2"), chip = Color("f4dfc2"), shore = -INF, polished = true, share = 0.5, boulder = {tint = Color("e6d8c0"), paving = Color("ece0cc"), earth = Color("9a8a74"), marble = 1.0}},
	Medusa = {tint = Color("b4b1a6"), dust = Color("aeaba2"), shore = -INF},
}

static var _shard: Mesh
static var _pictures := {}

var main: Node3D
var land: Dictionary

var _marks := [[], []]
var _next := [0, 0]
var _glows: Array[Dictionary] = []
var _glow := 0
var _pits: Array[Dictionary] = []
var _pit := 0
var _ruts := {}
var _clock := 0
var _wounds: Array[Dictionary] = []
var _wound := 0
var _body := {born = -FRESH, frames = [], skins = []}
var _bits: Array[Dictionary] = []


func _ready() -> void:
	land = LAND[main.stage.title]
	for mesh: GeometryInstance3D in main.street.find_children("*", "GeometryInstance3D", true, false):
		if mesh.layers & Build.WORLD:
			mesh.layers |= Build.EARTH
	var stones := Build.parts("res://assets/city/street_bits.glb")
	var share: float = land.get("share", 1.0)
	_bits = [_heap(stones.Rock0.get_child(0).mesh, int(CHIPS * share)), _heap(_slab(), int(SLABS * share))]
	for title: String in stones:
		stones[title].free()
	for kind: String in KINDS:
		for title: String in KINDS[kind]:
			var warm := _decal()
			warm.visible = false
			warm.texture_albedo = _picture(title)
			warm.texture_normal = _picture(title + "_n")
			warm.texture_emission = _picture(title + "_e")


func tick() -> void:
	_clock += 1
	for group: Array in _marks:
		for mark: Dictionary in group:
			if _clock <= mark.born + mark.grow + 1 or _clock > mark.dying - 90:
				_age(mark)
	for glow in _glows:
		if not glow.node.visible:
			continue
		var u: float = (_clock - glow.born) / COOL
		glow.node.visible = u < 1.0
		if u < 1.0:
			glow.node.emission_energy = 3.2 * pow(1.0 - u, 1.6)
			glow.node.modulate = glow.heat.lerp(glow.heat * glow.heat, u)
	for pit in _pits:
		if _clock > pit.born + COOL + 1 and pit.dying == 0:
			continue
		var cold: float = clampf((_clock - pit.born) / COOL, 0.0, 1.0)
		pit.paint.set_shader_parameter("heat", 2.2 * pow(1.0 - cold, 1.6))
		if pit.dying > 0:
			pit.dying -= 1
			pit.paint.set_shader_parameter("left", pit.dying / 60.0)
	for heap in _bits:
		_fall(heap)
		for i in range(_clock % SWEEP, heap.chips.size(), SWEEP):
			_settle(heap, heap.chips[i])
	for wound in _wounds:
		var age: int = _clock - wound.born
		wound.node.visible = age < HEAL and is_instance_valid(wound.host)
		if wound.node.visible:
			wound.node.global_transform = _stand(wound) * wound.at
			wound.node.emission_energy = 6.0 * pow(maxf(1.0 - age / 90.0, 0.0), 1.5)
			wound.node.modulate.a = minf((HEAL - age) / 60.0, 1.0)


func wound(at: Vector3, way: Vector3, along: Vector3, size: Vector2) -> void:
	if _clock - _body.born >= FRESH:
		_body = {born = _clock, frames = main.titan.find_children("*", "Skeleton3D", true, false), skins = main.titan.find_children("*", "MeshInstance3D", true, false)}
		for mesh: MeshInstance3D in _body.skins:
			mesh.layers |= Build.FLESH
	var near := {}
	var best := INF
	for frame: Skeleton3D in _body.frames.filter(is_instance_valid):
		for i in frame.get_bone_count():
			var far := (frame.global_transform * frame.get_bone_global_pose(i)).origin.distance_squared_to(at)
			if far < best:
				best = far
				near = {host = frame, bone = i}
	for mesh: MeshInstance3D in _body.skins.filter(is_instance_valid):
		var far := (mesh.global_transform * mesh.get_aabb().get_center()).distance_squared_to(at)
		if far < best and mesh.is_visible_in_tree() and not mesh.get_parent() is Skeleton3D:
			best = far
			near = {host = mesh, bone = -1}
	if near.is_empty():
		return
	if _wounds.size() < WOUNDS:
		var node := _decal()
		node.cull_mask = Build.FLESH
		node.normal_fade = 0.0
		node.top_level = true
		_wounds.append({node = node})
	var cut: Dictionary = _wounds[_wound % _wounds.size()]
	_wound = (_wound + 1) % WOUNDS
	var title := "split" if size.y > size.x * 2.0 else "crack_a"
	cut.node.texture_albedo = _picture(title)
	cut.node.texture_normal = _picture(title + "_n")
	cut.node.texture_emission = _picture(title + "_e")
	cut.node.size = Vector3(size.x, 2.4, size.y)
	cut.node.modulate = main.titan.BLOOD
	var up := -way.normalized()
	var side := along.slide(up).normalized()
	cut.merge(near, true)
	cut.merge({born = _clock, at = _stand(cut).affine_inverse() * Transform3D(Basis(up.cross(side), up, side), at)}, true)


func fracture(host: Node3D, at: Transform3D, size: Vector3) -> void:
	var node := _decal()
	node.reparent(host, false)
	node.cull_mask = Build.WORLD
	node.texture_albedo = _picture("crack_a")
	node.texture_normal = _picture("crack_a_n")
	node.normal_fade = 0.0
	node.size = size
	node.transform = host.transform.affine_inverse() * at


func _stand(wound: Dictionary) -> Transform3D:
	var pose: Transform3D = wound.host.global_transform
	return pose if wound.bone < 0 else pose * wound.host.get_bone_global_pose(wound.bone)


func ground(at: Vector3) -> bool:
	return at.z > land.shore


func brand(kind: String, at: Vector3, basis_: Basis, size: Vector2, heat := Color.BLACK, grow := 5) -> Dictionary:
	var group := int(maxf(size.x, size.y) < BIG * 2.0)
	var pool: Array = _marks[group]
	var mark: Dictionary
	if pool.size() < MOST[group]:
		mark = {node = _decal()}
		pool.append(mark)
	else:
		mark = pool[_next[group]]
	_next[group] = (_next[group] + 1) % MOST[group]
	if pool.size() == MOST[group]:
		var old: Dictionary = pool[(_next[group] + FADING) % MOST[group]]
		old.dying = mini(old.dying, _clock + 90)
	var title: String = KINDS[kind].pick_random()
	var node: Decal = mark.node
	node.texture_albedo = _picture(title)
	node.texture_normal = _picture(title + "_n")
	node.texture_orm = _picture("dull")
	node.modulate = Color(land.tint * randf_range(0.9, 1.1), 1.0) if kind != "scorch" else Color.WHITE
	node.transform = Transform3D(basis_, at)
	mark.merge({born = _clock, grow = grow, size = size, dying = 1 << 30, glow = {}}, true)
	if heat != Color.BLACK:
		mark.glow = _light(title, node.transform, heat)
	_age(mark)
	return mark


func pit(at: Vector3, radius: float, heat: Color, out := Vector3.UP) -> void:
	var hole: Dictionary
	if _pits.size() < PITS:
		var paint := ShaderMaterial.new()
		paint.shader = PIT
		paint.render_priority = -4
		paint.set_shader_parameter("tint", land.tint)
		var node := ghost(Build.add(self, BoxMesh.new(), paint))
		hole = {node = node, paint = paint}
		_pits.append(hole)
	else:
		hole = _pits[_pit]
	_pit = (_pit + 1) % PITS
	if _pits.size() == PITS and _pits[_pit].dying == 0:
		_pits[_pit].dying = 60
	hole.merge({born = _clock, dying = 0, radius = radius}, true)
	hole.node.transform = Transform3D(_facing(out, randf() * TAU), at)
	hole.node.mesh.size = Vector3(radius * 2.0, TALL, radius * 2.0)
	hole.paint.set_shader_parameter("radius", radius)
	hole.paint.set_shader_parameter("sheet", _picture("pit" if radius < 3.6 else "pit_wide"))
	hole.paint.set_shader_parameter("deep", 0.28 + 0.1 * radius)
	hole.paint.set_shader_parameter("ember", Vector3(heat.r, heat.g, heat.b) / maxf(1.0, maxf(heat.r, maxf(heat.g, heat.b))))
	hole.paint.set_shader_parameter("left", 1.0)
	hole.paint.set_shader_parameter("seed", randf() * 40.0)


func rim(at: Vector3, radius: float) -> void:
	for i in int(radius * 4.0):
		var a := TAU * i / int(radius * 4.0) + randf() * 0.4
		var out := Vector3(cos(a), 0, sin(a))
		var lean := Basis(Vector3(out.z, 0, -out.x), -randf_range(0.2, 0.75)) * Basis(Vector3.UP, randf() * TAU)
		var slab := _drop(1, at + out * radius * randf_range(0.74, 1.0), lean, randf_range(0.5, 1.25) * clampf(radius / 3.2, 0.5, 1.2), _chip())
		slab.merge({born = _clock, rim = true}, true)


func chips(at: Vector3, amount: int, speed: float, size: float, color: Color, way := Vector3.ZERO, brief := false) -> void:
	for i in ceili(amount * land.get("share", 1.0)):
		var heap := int(color == Color.WHITE and randf() < 0.4)
		var push := (Vector3(randf_range(-1, 1), randf_range(0.7, 1.9), randf_range(-1, 1)) + way) * speed
		var chip := _drop(heap, at + Vector3(push.x, 0.1, push.z) * 8.0 if brief else at + Vector3(push.x, 0.4, push.z) * 2.0, Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU), randf_range(0.35, 1.0) * size, _chip() if color == Color.WHITE else color)
		chip.brief = brief
		_throw(chip, push)


func _chip() -> Color:
	return land.get("chip", land.tint)


func kick(at: Vector3, radius: float, speed: float) -> void:
	for heap in _bits:
		for chip: Dictionary in heap.chips:
			var gap := Build.flat(chip.at - at)
			if chip.still and chip.born < _clock and gap.length() < radius:
				_throw(chip, (gap.normalized() * randf_range(0.4, 1.2) + Vector3.UP * randf_range(0.7, 1.6)) * speed)


func lift(at: Vector3, from: float, to: float, speed: float) -> void:
	for heap in _bits:
		for chip: Dictionary in heap.chips:
			var far := Build.flat(chip.at - at).length()
			if chip.still and far >= from and far < to:
				_throw(chip, Build.flat(chip.at - at).normalized() * speed * 0.4 + Vector3.UP * speed * randf_range(0.8, 1.6))


func rut(who: String, at: Vector3, wide: float, heat: Color) -> bool:
	at = Build.flat(at)
	var run: Dictionary = _ruts.get(who, {})
	if run.is_empty() or _clock - run.seen > 3:
		_ruts[who] = {seen = _clock, from = at, last = at, mark = {}}
		return false
	run.seen = _clock
	var gap := at - Vector3(run.from)
	var step := at - Vector3(run.last)
	if step.length() < 0.15:
		return false
	if not run.mark.is_empty() and (run.mark.born != run.born or gap.length() > wide * 5.0 or gap.normalized().dot(step.normalized()) < 0.94):
		run.merge({from = run.last, mark = {}}, true)
		gap = step
	run.last = at
	var turn := _facing(Vector3.UP, atan2(gap.x, gap.z))
	var middle: Vector3 = run.from + gap * 0.5
	var size := Vector2(wide * 2.1, gap.length() + wide * 1.4)
	if run.mark.is_empty():
		run.mark = brand("rut", middle, turn, size, heat, 0)
		run.born = _clock
	else:
		run.mark.size = size
		run.mark.node.transform = Transform3D(turn, middle)
		run.mark.node.size = Vector3(size.x, TALL, size.y)
		if run.mark.glow.get("born", -1) == run.born:
			run.mark.glow.node.transform = run.mark.node.transform
			run.mark.glow.node.size = run.mark.node.size
	return true


func _age(mark: Dictionary) -> void:
	var age: int = _clock - mark.born
	if age <= mark.grow + 1:
		var u := minf((age + 1.0) / (mark.grow + 1.0), 1.0)
		mark.node.size = Vector3(mark.size.x, TALL, mark.size.y) * Vector3(lerpf(0.5, 1.0, u), 1.0, lerpf(0.35, 1.0, u))
		if not mark.glow.is_empty():
			mark.glow.node.size = mark.node.size
	mark.node.modulate.a = clampf((mark.dying - _clock) / 90.0, 0.0, 1.0)


func _light(title: String, at: Transform3D, heat: Color) -> Dictionary:
	if _glows.size() < GLOWS:
		_glows.append({node = _decal()})
	var glow: Dictionary = _glows[_glow % _glows.size()]
	_glow = (_glow + 1) % GLOWS
	glow.node.texture_emission = _picture(title + "_e")
	glow.node.transform = at
	glow.node.visible = true
	glow.merge({born = _clock, heat = heat / maxf(maxf(heat.r, heat.g), maxf(heat.b, 1.0))}, true)
	return glow


func _decal() -> Decal:
	var node := Decal.new()
	node.cull_mask = Build.EARTH | (Build.WATER if land.has("polished") else 0)
	node.normal_fade = 0.25
	node.upper_fade = 0.2
	node.lower_fade = 0.2
	add_child(node)
	return node


static func ghost(node: GeometryInstance3D) -> GeometryInstance3D:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func _picture(title: String) -> Texture2D:
	if not _pictures.has(title):
		_pictures[title] = load(FOLDER + title + ".png")
	return _pictures[title]


static func _facing(out: Vector3, turn: float) -> Basis:
	return Basis(Quaternion(Vector3.UP, out)) * Basis(Vector3.UP, turn)


func _heap(mesh: Mesh, amount: int) -> Dictionary:
	var crowd := MultiMesh.new()
	crowd.transform_format = MultiMesh.TRANSFORM_3D
	crowd.use_colors = true
	crowd.mesh = mesh
	crowd.instance_count = amount
	crowd.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = crowd
	node.material_override = ShaderMaterial.new()
	node.material_override.shader = preload("res://shaders/rubble.gdshader")
	node.custom_aabb = AABB(Vector3(-60, -4, -60), Vector3(120, 60, 120))
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(node)
	return {crowd = crowd, chips = [], next = 0, most = amount, flying = []}


func _drop(heap: int, at: Vector3, turn: Basis, size: float, color: Color) -> Dictionary:
	var pile: Dictionary = _bits[heap]
	var chip: Dictionary
	if pile.chips.size() < pile.most:
		chip = {i = pile.chips.size()}
		pile.chips.append(chip)
		pile.crowd.visible_instance_count = pile.chips.size()
	else:
		chip = pile.chips[pile.next]
	pile.next = (pile.next + 1) % pile.most
	pile.flying.erase(chip)
	chip.merge({heap = heap, at = at, turn = turn, size = size, still = true, born = 0, rest = _clock, rim = false, sinking = false, brief = false}, true)
	var shade := randf_range(0.75, 1.15)
	pile.crowd.set_instance_color(chip.i, Color(color.r * shade, color.g * shade, color.b * shade).srgb_to_linear())
	_show(pile, chip)
	return chip


func _throw(chip: Dictionary, push: Vector3) -> void:
	chip.merge({way = push, axis = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(), spin = randf_range(0.1, 0.45), still = false}, true)
	_bits[chip.heap].flying.append(chip)


func _settle(heap: Dictionary, chip: Dictionary) -> void:
	if not chip.still or chip.rim or _clock - chip.rest < (SWEEP if chip.brief else LOOSE):
		return
	if chip.brief or (chip.size < SMALL and Build.flat(chip.at - main.player.position).length() < NEAR) or (land.has("share") and not _pits.any(func(p: Dictionary) -> bool: return Build.flat(chip.at - p.node.position).length() < p.radius * 1.6)):
		chip.merge({still = false, sinking = true}, true)
		heap.flying.append(chip)


func _fall(heap: Dictionary) -> void:
	for chip: Dictionary in heap.flying.duplicate():
		if chip.sinking:
			chip.at.y -= 0.012
			if chip.at.y < -maxf(0.7, chip.size * 0.6):
				heap.flying.erase(chip)
			_show(heap, chip)
			continue
		chip.way.y -= FALL
		chip.at += chip.way
		chip.turn = Basis(chip.axis, chip.spin) * chip.turn
		var low: float = 0.1 * chip.size
		if chip.at.y < low and chip.way.y < 0.0 and ground(chip.at):
			chip.at.y = low
			chip.spin *= 0.55
			chip.way = chip.way * Vector3(0.55, -0.34, 0.55) if chip.way.y < -0.12 else Vector3.ZERO
		if chip.way == Vector3.ZERO or chip.at.y < -8.0:
			chip.still = true
			chip.rest = _clock
			var up: Vector3 = chip.turn.y
			chip.turn = Basis(Quaternion(up, Vector3(up.x * 0.15, signf(up.y + 0.001), up.z * 0.15).normalized())) * chip.turn
			heap.flying.erase(chip)
		_show(heap, chip)


func _show(heap: Dictionary, chip: Dictionary) -> void:
	heap.crowd.set_instance_transform(chip.i, Transform3D(chip.turn.scaled(Vector3.ONE * chip.size), chip.at))


static func _slab() -> Mesh:
	if _shard:
		return _shard
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var corners := [Vector2(-0.62, -0.2), Vector2(-0.2, -0.55), Vector2(0.5, -0.42), Vector2(0.66, 0.16), Vector2(0.12, 0.52), Vector2(-0.44, 0.4)]
	for i in corners.size():
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % corners.size()]
		var up := [Vector3(a.x, 0.16, a.y) * Vector3(0.88, 1, 0.88), Vector3(b.x, 0.16, b.y) * Vector3(0.88, 1, 0.88), Vector3(b.x, 0.04, b.y), Vector3(a.x, 0.04, a.y), Vector3(b.x * 0.8, -0.18, b.y * 0.7), Vector3(a.x * 0.8, -0.18, a.y * 0.7)]
		for corner: int in [0, 2, 1, 0, 3, 2, 3, 4, 2, 3, 5, 4]:
			tool.add_vertex(up[corner])
		for spot: Vector3 in [Vector3(0, 0.17, 0), up[0], up[1], Vector3(0, -0.2, 0), up[4], up[5]]:
			tool.add_vertex(spot)
	tool.generate_normals()
	_shard = tool.commit()
	return _shard
