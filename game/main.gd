extends Node3D

const Particles = preload("res://particles.gd")
const Build = preload("res://build.gd")
const Player = preload("res://player.gd")
const Street = preload("res://street.gd")
const Arena = preload("res://arena.gd")
const Cinema = preload("res://cinema.gd")
const Hazards = preload("res://hazards.gd")
const Hud = preload("res://hud.gd")
const Sfx = preload("res://sfx.gd")
const Eye = preload("res://camera.gd")
const IMPACT = preload("res://shaders/impact.gdshader")
const BLOOD = preload("res://shaders/blood.gdshader")
const GRADE = preload("res://shaders/grade.gdshader")
const FILM = preload("res://shaders/film.gdshader")
const Lean = preload("res://lean.gd")

const STAGES := [
	{title = "Talos", note = "Bronze guardian of Crete", voice = "horn", won = "Talos has fallen", save = "talos_open", back = 1.0, gaze = 0.4, overhead = 14.0, ground = PLAZA, boss = preload("res://titan.gd"), place = preload("res://street.gd"), props = preload("res://arena.gd"), cinema = preload("res://cinema.gd")},
	{title = "Hydra", note = "Nine heads in the drowned suburb", won = "The Hydra has fallen", save = "hydra_open", back = 1.0, gaze = 0.06, overhead = 40.0, ground = BANK, boss = preload("res://hydra.gd"), place = preload("res://suburb.gd"), props = preload("res://yard.gd"), cinema = preload("res://beheading.gd")},
	{title = "Minotaur", note = "Asterion, loose in the museum", won = "Asterion has fallen", save = "minotaur_open", back = 1.0, overhead = 24.0, ground = HALL, boss = preload("res://minotaur.gd"), place = preload("res://museum.gd"), props = preload("res://gallery.gd"), cinema = preload("res://labyrinth.gd")},
	{title = "Medusa", note = "Gorgon among the glass towers", won = "Medusa is stone", save = "medusa_open", back = 1.0, ground = TERRACE, boss = preload("res://medusa.gd"), place = preload("res://towers.gd"), props = preload("res://terrace.gd"), cinema = preload("res://mirror.gd")},
]
const CROSSING: PackedVector2Array = [Vector2(-14, -40), Vector2(14, -40), Vector2(14, -26.5), Vector2(17.5, -24.4), Vector2(20.6, -21.8), Vector2(23.4, -18.8), Vector2(25.7, -15.5), Vector2(27.6, -11.8), Vector2(28.9, -8), Vector2(43, -8), Vector2(43, 8), Vector2(28.9, 8), Vector2(27.6, 11.8), Vector2(25.7, 15.5), Vector2(23.4, 18.8), Vector2(20.6, 21.8), Vector2(17.5, 24.4), Vector2(14, 26.5), Vector2(14, 30), Vector2(-14, 30), Vector2(-14, 26.5), Vector2(-17.5, 24.4), Vector2(-20.6, 21.8), Vector2(-23.4, 18.8), Vector2(-25.7, 15.5), Vector2(-27.6, 11.8), Vector2(-28.9, 8), Vector2(-43, 8), Vector2(-43, -8), Vector2(-28.9, -8), Vector2(-27.6, -11.8), Vector2(-25.7, -15.5), Vector2(-23.4, -18.8), Vector2(-20.6, -21.8), Vector2(-17.5, -24.4), Vector2(-14, -26.5)]
const PLAZA: PackedVector2Array = [Vector2(-17.4, -40), Vector2(17.4, -40), Vector2(17.4, -34.6), Vector2(26.4, -27.6), Vector2(26.4, -11.8), Vector2(43, -11.8), Vector2(43, 11.8), Vector2(43, 15.4), Vector2(36.3, 30), Vector2(-36.3, 30), Vector2(-43, 15.4), Vector2(-43, 11.8), Vector2(-43, -11.8), Vector2(-26.4, -11.8), Vector2(-26.4, -27.6), Vector2(-17.4, -34.6)]
const HALL: PackedVector2Array = [Vector2(-16, -23), Vector2(16, -23), Vector2(30, -9), Vector2(30, 9), Vector2(16, 23), Vector2(-16, 23), Vector2(-30, 9), Vector2(-30, -9)]
const BANK: PackedVector2Array = [Vector2(-21.2, -15.1), Vector2(-20, -11.8), Vector2(-18.2, -8.7), Vector2(-16, -5.9), Vector2(-13.3, -3.5), Vector2(-10.3, -1.6), Vector2(-7, -0.2), Vector2(-3.6, 0.7), Vector2(0, 1), Vector2(3.6, 0.7), Vector2(7, -0.2), Vector2(10.3, -1.6), Vector2(13.3, -3.5), Vector2(16, -5.9), Vector2(18.2, -8.7), Vector2(20, -11.8), Vector2(21.2, -15.1), Vector2(36.7, -14.9), Vector2(35.4, -7.5), Vector2(33.3, -0.5), Vector2(30.3, 6), Vector2(26.5, 11.7), Vector2(22.1, 16.7), Vector2(17.1, 20.7), Vector2(11.6, 23.6), Vector2(5.9, 25.4), Vector2(0, 26), Vector2(-5.9, 25.4), Vector2(-11.6, 23.6), Vector2(-17.1, 20.7), Vector2(-22.1, 16.7), Vector2(-26.5, 11.7), Vector2(-30.3, 6), Vector2(-33.3, -0.5), Vector2(-35.4, -7.5), Vector2(-36.7, -14.9)]
const TERRACE: PackedVector2Array = preload("res://towers.gd").MOON
const BEST_PATH := "user://best.cfg"
const BULLET_DAMAGE := 15.0
const BULLET_PUSH := 6.0
const SWORD_PUSH := 0.18
const INK_GAP := 240
const INK_DEEP := 9
const INK_FADE := 7
const STING_FADE := 0.035
const SWORD_HIGH := 2.6
const SWORD_STRETCH := 1.4
const AIMED := 13.0
const AIMED_NEAR := 2.0
const BOULDER_REACH := 2.0
const SHOVE := 0.7
const STUMP_REACH := 1.8
const HIT_DEEP := 1.1
const HIT_FAR := 2.6
const BLAST_HIGH := 14.0
const MARK := Vector3(3.0, 0, 13.0)
const VAULT_FRAMES := 30
const DRAW_FRAMES := 70
const HINT_FRAMES := 300
const WARM_FRAMES := 6
const FADES := ["marble.gdshader", "edge.gdshader", "boulder.gdshader", "boulder_line.gdshader", "leaf.gdshader", "bark.gdshader", "stone.gdshader"]
const KEYS := {
	left = [KEY_A, KEY_LEFT], right = [KEY_D, KEY_RIGHT], up = [KEY_W, KEY_UP], down = [KEY_S, KEY_DOWN],
	roll = [KEY_SPACE], pause = [KEY_ESCAPE], effects = [KEY_V], ward = [KEY_G], melee = [], shoot = [],
}
const PADS := {
	roll = [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_A], melee = [JOY_BUTTON_RIGHT_SHOULDER], pause = [JOY_BUTTON_START], effects = [JOY_BUTTON_Y],
}

const CAST := ["_round", "hazards", "player", "arena", "titan", "outline"]

enum Phase { START, FIGHT, PAUSED, LOST, WON }

var phase := Phase.START
var frame := 0
var best := 0
var new_best := false
var broken := 0
var cause := ""
var freeze := 0
var hit_shake := 0.0
var full_effects := true
var warded := false
var ward_used := false
var on_gamepad := false
var manual := false
var tracing := false
var areas := []
var marked := {}
var eyed := {}
var marked_hit := 0.0
var hit_at := Vector3.ZERO
var kicked := 0.0
var player: Player
var titan: Node3D
var stage: Dictionary = STAGES[0]
var hazards: Hazards
var sfx: Sfx
var street: Street
var arena: Arena
var outline: PackedVector2Array
var area: Rect2

var arrow: Node3D
var struck := false
var cinema: Cinema

var _camera: Eye
var _grade: ColorRect
var _film: ColorRect
var _drain := 0.0
var _wet := 0.0
var _clock := 0
var _ink: ColorRect
var _ink_left := 0
var _ink_last := -INK_GAP
var _sting := 0.0
var _blood: ColorRect
var _slow := 0
var _wait := 0
var _round: Node3D
var loaded := STAGES.size()
var kindled := 0.0
var _streets := {}
var _fresh := {}
var _untouched := false
var _vault := 0
var rite: RefCounted
var caption := ""
var said := 0
var _said_from := 1
var _leap := [Vector3.ZERO, Vector3.ZERO]
var _insets := {}


func _ready() -> void:
	_bind_keys()
	get_window().min_size = Vector2i(1280, 720)
	if not manual:
		get_window().mode = Window.MODE_FULLSCREEN
	_camera = Eye.new()
	_camera.main = self
	add_child(_camera)
	sfx = Sfx.new()
	add_child(sfx)
	_present(0)
	_grade = _screen(GRADE)
	_grade.visible = true
	Lean.fit(get_window())
	get_window().size_changed.connect(Lean.fit.bind(get_window()))
	_film = _screen(FILM)
	_ink = _screen(IMPACT)
	_blood = _screen(BLOOD)
	var hud := Hud.new()
	hud.main = self
	add_child(hud)
	if not manual:
		await _warm()
	if OS.is_debug_build() and not manual:
		var lab: CanvasLayer = load("res://lab/lab.gd").new()
		lab.name = "Lab"
		lab.main = self
		add_child(lab)


func _screen(shader: Shader) -> ColorRect:
	var sheet := ColorRect.new()
	sheet.material = ShaderMaterial.new()
	sheet.material.shader = shader
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.visible = false
	add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return sheet


func travel(index: int) -> void:
	if _round:
		if not _untouched:
			restart()
		remove_child(_round)
		_fresh[stage.title] = CAST.map(get)
		_round = null
	_untouched = false
	if street:
		remove_child(street)
	stage = STAGES[index]
	if not _streets.has(stage.title):
		_streets[stage.title] = stage.place.new()
		_streets[stage.title].main = self
	street = _streets[stage.title]
	add_child(street)
	var file := ConfigFile.new()
	file.load(BEST_PATH)
	best = file.get_value(stage.save, "best_frames", 0)
	if not _fresh.has(stage.title):
		restart()
		return
	for i in CAST.size():
		set(CAST[i], _fresh[stage.title][i])
	_fresh.erase(stage.title)
	open_ground(outline)
	add_child(_round)
	player.visible = true
	_begin()


func _warm() -> void:
	loaded = 0
	var sparks := Node3D.new()
	sparks.position = Vector3(0, 0, -9)
	_camera.add_child(sparks)
	var kinds := _sparks()
	for node in kinds:
		node.visible = false
		sparks.add_child(node)
	for i in kinds.size():
		kinds[i].visible = true
		kindled = (i + 1.0) / kinds.size()
		if i % 3 == 0:
			await get_tree().process_frame
	for i in STAGES.size():
		loaded = i
		await _drawn()
		_present((i + 1) % STAGES.size())
		titan.idle()
		_camera.tick()
	await _drawn()
	sparks.free()
	loaded = STAGES.size()


func _sparks() -> Array[Node]:
	var kinds: Array[Node] = []
	for title: String in Particles.LOOKS:
		kinds.append(Particles.make(title))
	var slash := MeshInstance3D.new()
	slash.mesh = Build.ball(0.01)
	slash.material_override = Build.paint(Color.WHITE, true)
	slash.material_override.no_depth_test = true
	kinds.append(slash)
	for file in ResourceLoader.list_directory("res://shaders"):
		var shader := load("res://shaders/" + file) as Shader if file.ends_with(".gdshader") else null
		if shader and shader.get_mode() == Shader.MODE_SPATIAL:
			for faded: float in [0.0, 0.5] if file in FADES else [0.0]:
				var ball := MeshInstance3D.new()
				ball.mesh = Build.ball(0.01)
				ball.material_override = Build.shade(shader)
				ball.transparency = faded
				kinds.append(ball)
		elif shader and shader.get_mode() == Shader.MODE_CANVAS_ITEM:
			var dot := ColorRect.new()
			dot.material = Build.shade(shader)
			dot.size = Vector2.ONE
			kinds.append(dot)
	return kinds


func _drawn() -> void:
	for i in WARM_FRAMES:
		await get_tree().process_frame
	while get_tree().get_node_count_in_group("bake"):
		await get_tree().process_frame


func _present(index: int) -> void:
	travel(index)
	player.visible = false
	_untouched = true
	_camera.title = 1.0
	phase = Phase.START


func stage_of(boss: String) -> int:
	return maxi(STAGES.find_custom(func(s: Dictionary) -> bool: return s.title.to_lower() == boss), 0)


func next_stage() -> int:
	return (STAGES.find(stage) + 1) % STAGES.size()


func restart(rng_seed := 0) -> void:
	var old := _round
	if old:
		remove_child(old)
	_untouched = false
	_round = Node3D.new()
	add_child(_round)
	open_ground(stage.ground)
	hazards = Hazards.new()
	hazards.main = self
	_round.add_child(hazards)
	player = Player.new()
	player.main = self
	player.position = Vector3(0, 0, 8)
	_round.add_child(player)
	arena = stage.props.new()
	arena.main = self
	_round.add_child(arena)
	titan = stage.boss.new()
	titan.main = self
	if rng_seed:
		titan.rng.seed = rng_seed
	_round.add_child(titan)
	for actor: Node3D in [player, titan]:
		for mesh: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
			mesh.layers = Build.WORLD | Build.ACTORS
	street.furnish()
	Lean.trim(self)
	if old:
		old.free()
	_begin()


func _begin() -> void:
	frame = 0
	freeze = 0
	broken = 0
	cause = ""
	new_best = false
	ward_used = false
	marked = {}
	eyed = {}
	_sting = 0.0
	hit_shake = 0.0
	_ink_last = _clock - INK_GAP
	_wet = 0.0
	cinema = stage.cinema.new(self)
	arrow = null
	struck = false
	_vault = 0
	rite = null
	said = 0
	_camera.reset()
	mood(0.0)
	_slow = 0
	Engine.time_scale = 1.0
	phase = Phase.FIGHT


func _physics_process(_delta: float) -> void:
	if not manual and loaded == STAGES.size():
		step(_read_input())
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN if phase == Phase.FIGHT and not manual else Input.MOUSE_MODE_VISIBLE


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and phase == Phase.FIGHT and not manual:
		phase = Phase.PAUSED
	if what == NOTIFICATION_PREDELETE:
		for node: Node in _streets.values() + _fresh.values().map(func(cast: Array) -> Node: return cast[0]):
			if node.get_parent() == null:
				node.free()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		on_gamepad = true
	elif event is InputEventMouse or event is InputEventKey:
		on_gamepad = false


func step(input: Dictionary) -> void:
	_clock += 1
	marked_hit = maxf(marked_hit - 0.09, 0.0)
	kicked = maxf(kicked - 0.09, 0.0)
	if input.effects:
		full_effects = not full_effects
	if input.get("ward", false) and OS.is_debug_build():
		warded = not warded
		sfx.play("select")
	_tick_ink()
	if _slow > 0:
		_slow -= 1
		if _slow == 0:
			Engine.time_scale = 1.0
	match phase:
		Phase.START:
			titan.idle()
			if input.pause and not on_gamepad:
				get_tree().quit()
			if input.get("pick", 0) != 0:
				_present(posmod(STAGES.find(stage) + input.pick, STAGES.size()))
				sfx.play("select")
			if input.roll:
				_untouched = false
				phase = Phase.FIGHT
				sfx.play("select")
				sfx.music(true)
				titan.greet()
		Phase.PAUSED:
			if input.pause:
				phase = Phase.FIGHT
		Phase.FIGHT:
			if input.pause:
				phase = Phase.PAUSED
			else:
				_step_fight(input)
		Phase.LOST, Phase.WON:
			_wait -= 1
			if phase == Phase.LOST:
				titan.loom()
			else:
				titan.tick()
			hazards.tick()
			arena.tick()
			player.idle()
			if input.pause and _wait <= 0:
				_present(STAGES.find(stage))
				sfx.play("select")
			elif _wait <= 0 and input.roll:
				if phase == Phase.WON and next_stage() > 0:
					travel(next_stage())
					titan.greet()
				else:
					restart()
				sfx.play("select")
				sfx.music(true)
	_drain = move_toward(_drain, 1.0 if phase == Phase.LOST else 0.0, 0.03 if phase == Phase.LOST else 1.0)
	_wet = maxf(_wet - 0.015, 0.0)
	_sting = maxf(_sting - STING_FADE, 0.0)
	_blood.visible = _sting > 0.0
	_blood.material.set_shader_parameter("power", _sting * _sting * (1.0 if full_effects else 0.4))
	_grade.visible = _wet > 0.0 or _drain > 0.0
	_film.visible = not _grade.visible
	_grade.material.set_shader_parameter("wet", _wet)
	_grade.material.set_shader_parameter("drain", _drain)
	_camera.tick()
	RenderingServer.global_shader_parameter_set("hero_at", player.position + Vector3.UP * 0.9)


func _step_fight(input: Dictionary) -> void:
	var watching: bool = _camera.shot.is_valid() and titan.health > 0.0
	if not watching:
		player.press(input)
	elif input.roll:
		curtain()
	if titan.fallen == 0 and not watching:
		frame += 1
	if freeze > 0:
		freeze -= 1
		_shake_struck()
		return
	marked = lock(player.position, Build.flat(input.aim - player.position), input.aim)
	eyed = _eyed(input.aim)
	if titan.health <= 0.0:
		_step_finale(input)
	elif watching:
		player.idle()
		player.facing = Build.flat(titan.center() - player.position).normalized()
	else:
		player.tick(input)
	titan.tick()
	hazards.tick()
	arena.tick()
	if player.state == Player.State.DEAD:
		phase = Phase.LOST
		_wait = 12
	elif titan.fallen >= titan.FALL_FRAMES:
		_win()


func _step_finale(input: Dictionary) -> void:
	cinema.clock += 1
	said = maxi(said - 1, 0)
	if rite:
		if rite.tick():
			rite = null
		return
	if _vault > 0 and _vault < VAULT_FRAMES * 2:
		_vault += 1
		var u := float(_vault) / VAULT_FRAMES
		if titan.doomed():
			player.vault(_leap[0], titan.weak_spot(), u)
			_leap[1] = player.position
			if _vault >= VAULT_FRAMES:
				titan.shot_down()
		else:
			player.land(_leap[1], clamp_to_street(_leap[0] + Vector3(4.5, 0, 0), 1.0), u - 1.0)
		return
	var mark := last_mark() if titan.doomed() else player.position
	player.take_aim(titan.weak_spot(), mark, titan.fallen < titan.TOPPLE)
	if titan.doomed() and not struck:
		var armed := cinema.clock >= DRAW_FRAMES and player.position.distance_to(mark) < 1.0
		if armed and hazards.count("sight") == 0:
			arena.clear_path(Build.flat(titan.weak_spot()), player.position)
			if titan.aims():
				hazards.sight()
		if cinema.clock >= DRAW_FRAMES and cinema.clock % 52 == 0:
			sfx.play("heart")
			_camera.zoom = -1.2
		if armed and (input.shoot or input.melee):
			struck = true
			titan.execute()
	elif titan.fallen > 60 and input.roll:
		_win()


func say(words: String, frames: int) -> void:
	caption = words
	said = frames
	_said_from = frames


func spoken() -> float:
	return minf(minf(said, _said_from - said) / 16.0, 1.0)


func last_mark() -> Vector3:
	return clamp_to_street(Build.flat(titan.weak_spot()) + MARK)


func stalled() -> bool:
	return titan.doomed() and not struck and cinema.clock > DRAW_FRAMES + HINT_FRAMES


func loose() -> void:
	var from := player.muzzle()
	arrow = hazards.arrow(from, titan.weak_spot())
	hazards.flash(from, 6.0, Color("ffd9a0"), Hazards.FLARE, 6)
	hazards.wave(from, 3.0, Build.ICHOR)
	jolt(0.5)
	sfx.play("gun")
	sfx.play("arrow")
	_camera.shot = cinema.flight


func vault() -> void:
	_vault = 1
	_leap[0] = player.position
	sfx.play("dash")
	sfx.play("swing_heavy")
	_camera.shot = cinema.flight


func _win() -> void:
	phase = Phase.WON
	_wait = 30
	if not ward_used and (best == 0 or frame < best):
		best = frame
		new_best = true
		if not manual:
			var file := ConfigFile.new()
			file.load(BEST_PATH)
			file.set_value(stage.save, "best_frames", best)
			file.save(BEST_PATH)


func keep_inside(pos: Vector3, own := 0.0) -> Vector3:
	var blocks: Array = titan.solids().map(func(p: Vector3) -> Array: return [p, titan.BLOCK])
	blocks.append_array(arena.blocks())
	blocks.append_array(street.blocks())
	blocks.append_array(hazards.thorns())
	for stone: Node3D in hazards.boulders():
		blocks.append([Build.flat(stone.position), BOULDER_REACH])
	for block: Array in blocks:
		var away := Build.flat(pos - block[0])
		if away.length() < block[1]:
			pos = pos.move_toward(block[0] + (away.normalized() if away.length() > 0.01 else Vector3.BACK) * block[1], SHOVE + own)
	return clamp_to_street(pos)


func clamp_to_street(pos: Vector3, inset := 0.0) -> Vector3:
	var at := Vector2(pos.x, pos.z)
	var best := Vector2.INF
	for edge in _inside(inset):
		if Geometry2D.is_point_in_polygon(at, edge):
			return Build.flat(pos)
		for i in edge.size():
			var spot := Geometry2D.get_closest_point_to_segment(at, edge[i - 1], edge[i])
			if spot.distance_squared_to(at) < best.distance_squared_to(at):
				best = spot
	return Vector3(best.x, 0, best.y)


func open_ground(shape: PackedVector2Array) -> void:
	outline = shape
	_insets.clear()
	area = Rect2(shape[0], Vector2.ZERO)
	for spot in shape:
		area = area.expand(spot)


func _inside(inset: float) -> Array[PackedVector2Array]:
	if not _insets.has(inset):
		_insets[inset] = Geometry2D.offset_polygon(outline, -inset, Geometry2D.JOIN_MITER)
	return _insets[inset]


func _prey() -> Array:
	var stones := hazards.boulders().map(func(s: Node3D) -> Dictionary: return {part = "boulder", pos = s.position, radius = BOULDER_REACH})
	var open: Array = titan.stumps().map(func(s: Node3D) -> Dictionary: return {part = "stump", pos = Build.flat(s.pos), radius = STUMP_REACH}) if player.burning() else []
	return titan.targets() + stones + open + hazards.incoming()


func _eyed(at: Vector3) -> Dictionary:
	for target: Dictionary in titan.targets():
		if target.part != "body" and target.pos.is_equal_approx(at):
			return target
	return {}


func _sword_finds(target: Dictionary, from: Vector3, aimed: bool) -> bool:
	return target.pos.y - target.radius <= SWORD_HIGH + (SWORD_STRETCH if aimed else 0.0) and Build.flat(target.pos - from).length() - target.radius <= player.lunge()


func lock(from: Vector3, way: Vector3, at := Vector3.INF) -> Dictionary:
	var best_score := INF
	var found := {}
	var cone := 0.1 if on_gamepad or _eyed(at).is_empty() else 0.9
	for target: Dictionary in _prey():
		var aimed: bool = target.pos.distance_to(at) < AIMED_NEAR
		if not _sword_finds(target, from, aimed):
			continue
		var urgent: bool = target.part in ["stump", "incoming"]
		var gap := Build.flat(target.pos - from)
		var far: float = gap.length() - target.radius
		var turn := gap.normalized().dot(way.normalized()) if way.length() > 0.2 else 1.0
		if far > 1.5 and not aimed and turn < (0.1 if urgent else cone):
			continue
		var score := far * 0.4 - turn * 9.0 - ((12.0 if titan.kneel > 0 or titan.reeling() else 3.0) if target.part == "plug" else 14.0 if urgent else 0.0) - (AIMED if aimed else 0.0)
		if score < best_score:
			best_score = score
			found = target
	return found


func follow(from: Vector3, prey: Dictionary) -> Dictionary:
	var found := {}
	for target: Dictionary in _prey():
		if not prey.is_empty() and target.part == prey.part and _sword_finds(target, from, true) and (found.is_empty() or target.pos.distance_to(prey.pos) < found.pos.distance_to(prey.pos)):
			found = target
	return found


func trace(shape: Array) -> void:
	if tracing:
		areas.append(shape)


func hit_circle(center: Vector3, radius: float, title: String, fire := true, element := "") -> void:
	if title != "":
		hit_point(center, radius + Player.RADIUS, title, element)
	street.crush(center, radius)
	hazards.crush(center, radius)
	if fire:
		arena.light_near(center, radius * 0.5)


func hit_point(center: Vector3, radius: float, title: String, element := "") -> bool:
	trace(["disc", center, radius - Player.RADIUS])
	return Build.flat(player.position - center).length() < radius and _hurt(center, title, element)


func hit_box(center: Vector3, half: Vector2, title: String, element := "") -> void:
	var gap := player.position - center
	trace(["lane", center - Vector3(half.x, 0, 0), center + Vector3(half.x, 0, 0), half.y])
	if absf(gap.x) < half.x + Player.RADIUS and absf(gap.z) < half.y + Player.RADIUS:
		_hurt(center, title, element)


func hit_box_turned(center: Vector3, way: Vector3, half: Vector2, title: String) -> void:
	var gap := Build.flat(player.position - center)
	trace(["lane", center - way * half.y, center + way * half.y, half.x])
	if absf(gap.dot(way)) < half.y + Player.RADIUS and gap.slide(way).length() < half.x + Player.RADIUS:
		_hurt(center, title)


func hit_lane(from: Vector3, to: Vector3, half: float, title: String, element := "") -> void:
	trace(["pill", from, to, half])
	if near_line(player.position, Build.flat(from), Build.flat(to), half + Player.RADIUS):
		_hurt(Geometry3D.get_closest_point_to_segment(player.position, Build.flat(from), Build.flat(to)), title, element)


func burn(at: Vector3, radius: float, light := true) -> void:
	titan.sear(at, radius)
	if light:
		arena.light_near(at, radius * 0.4)
	hazards.react("fire", at, radius)


func touch(element: String, at: Vector3, radius: float, light := true) -> void:
	if element == "fire":
		burn(at, radius, light)
	elif element != "":
		hazards.react(element, at, radius)


func plunge(at: Vector3, tall: float, power: float) -> void:
	hazards.geyser(at, tall)
	street.ripple(at, power * 1.6)
	if full_effects:
		_wet = maxf(_wet, power * 0.5)


func breathe(at: Vector3, radius: float) -> void:
	if Build.flat(player.position - at).length() < radius and player.choke():
		_hurt(at, "Poison gas", "poison")


func wither(title: String, element: String) -> void:
	if player.health > 1 and titan.health > 0.0:
		player.health -= toll(1)
		cause = title
		_sting = maxf(_sting, 0.6)
		jolt(0.3)
		hazards.spray("bloom", player.position + Vector3.UP * 1.4, 0.3, Build.hue(element))
		sfx.play("hurt")


func toll(harm: int) -> int:
	ward_used = ward_used or warded and harm > 0
	return 0 if warded else harm


func splat(at: Vector3, element: String, wide: float, life := 300) -> void:
	jolt(0.25)
	hazards.spray("water", at, 0.9, Build.hue(element))
	hazards.wave(at + Vector3.UP * 0.2, wide * 1.3, Build.hue(element))
	hazards.leave(element, at, wide, life)
	sfx.play("splash")
	hit_circle(at, wide, "Acid spit" if element == "acid" else "Poison cloud", false, element)


func strike_bolt(from: Vector3, at: Vector3, radius: float) -> void:
	jolt(0.5, Vector3.DOWN * 0.5)
	hazards.bolt(from, at)
	hazards.crater(at, radius * 0.6, Build.hue("lightning") * 2.0)
	hazards.scar("scorch", at, Vector3.BACK, radius, Build.hue("lightning"))
	hazards.spray("grit", at, 0.7)
	hazards.flash(at + Vector3.UP, 9.0, Build.hue("lightning"), Hazards.FLARE, 8)
	hazards.spray("sparks", at, 1.6, Build.hue("lightning"))
	hazards.wave(at + Vector3.UP * 0.3, radius * 1.4, Build.hue("lightning"))
	sfx.play("zap")
	hit_circle(at, radius, "Lightning", false, "lightning")
	touch("lightning", at, radius)


func electrify(at: Vector3, radius: float) -> void:
	hazards.spray("sparks", at, 1.4, Build.hue("lightning"))
	sfx.play("zap")
	_strike_heads(at, radius, 45.0, 40.0)


func gas_blast(at: Vector3, radius: float) -> void:
	crash(at, radius, "Gas blast", 0.9, true, "fire")
	hazards.spray("bloom", at + Vector3.UP, 1.3, Build.hue("poison"))
	hazards.blast(at, radius)
	sfx.play("wreck")
	burn(at, radius)
	_strike_heads(at, radius, 60.0, 0.0 if titan._last == "prism" else 35.0)


func _strike_heads(at: Vector3, radius: float, damage: float, push: float, stuns := true) -> void:
	for target in titan.targets():
		if target.part != "body" and target.pos.y < BLAST_HIGH and Build.flat(target.pos - at).length() < radius + target.radius:
			titan.take(target.part, damage, push, false)
			if stuns:
				titan.numb(target.part)


func seared(at: Vector3, share: float) -> void:
	freeze = maxi(freeze, 12)
	jolt(0.7)
	_camera.zoom = -5.0
	hazards.spray("bloom", at, 1.0 + 0.4 * share, Build.DANGER)
	hazards.spray("meteor", at, 1.8)
	hazards.spray("steam", at, 1.2)
	hazards.flash(at, 11.0, Build.DANGER, Hazards.FLARE, 12)
	hazards.wave(at, 9.0, Build.ACT)
	ink(at, 4)
	sfx.play("steam")
	sfx.play("cry")


func regrown(at: Vector3) -> void:
	freeze = maxi(freeze, 7)
	jolt(0.9)
	hazards.spray("ichor", at, 2.2, titan.BLOOD)
	hazards.wave(at, 9.0, titan.TINT)
	hazards.flash(at, 9.0, titan.BLOOD, Hazards.FLARE, 12)
	sfx.play("erupt")
	sfx.play("cry")


func hit_ring(center: Vector3, radius: float, half: float, title: String, element := "") -> void:
	trace(["disc", center, radius - half])
	trace(["disc", center, radius + half])
	if absf(Build.flat(player.position - center).length() - radius) < half:
		_hurt(center, title, element)


func strike(from: Vector3, way: Vector3, reach: float, damage: float, pause: int, heavy: bool, power := 0.0, tilt := 0.0, prey := {}) -> bool:
	var contact := Vector3.ZERO
	var landed := false
	for target in titan.targets():
		var aimed: bool = not prey.is_empty() and target.part == prey.part
		if target.pos.y - target.radius > SWORD_HIGH + (SWORD_STRETCH if aimed else 0.0) or not _in_reach(target.pos, target.radius, from, way, reach):
			continue
		titan.take(target.part, damage, damage * SWORD_PUSH * (1.6 if heavy else 1.0), heavy)
		titan.flinch(target.part, way, 1.0 + power if heavy else damage / 24.0)
		player.load_bullet()
		var spot: Vector3 = target.pos.move_toward(from + Vector3.UP * 1.5, target.radius)
		contact = spot if aimed or not landed else contact
		landed = landed or aimed
		hazards.scars.wound(spot, way, _camera.basis * Vector3.RIGHT.rotated(Vector3.BACK, tilt), Vector2(1.0, 4.2) * (1.4 + 0.5 * power if heavy else 1.0))
	var moved := arena.strike(_in_reach.bind(from, way, reach), way, 1.0 + power if heavy else 0.0)
	contact = moved if moved != Vector3.ZERO and not landed else contact
	for stone: Node3D in hazards.stones():
		var spot := hazards.strike_spot(stone)
		if spot != Vector3.INF and _in_reach(spot, BOULDER_REACH, from, way, reach):
			contact = spot
			hazards.return_boulder(stone, power if heavy else 0.0)
	if heavy and power >= 1.0:
		for stump: Node3D in titan.stumps():
			if _in_reach(stump.pos, STUMP_REACH, from, way, reach):
				contact = stump.pos
				burn(stump.pos, 1.0, false)
	if contact == Vector3.ZERO:
		return false
	player.shake_off()
	freeze = maxi(freeze, pause)
	if heavy:
		_heavy_hit(contact + way * 1.4 + Vector3.UP * 1.2, way, power)
		return true
	var last := damage > 12.0
	hit_shake = 0.45 if last else 0.26
	jolt(0.55 if last else 0.36, way * (1.3 if last else 0.8) + Vector3.DOWN * (0.6 if last else 0.0))
	_camera.zoom = -4.0 if last else -2.0
	contact += way * maxf(HIT_DEEP, HIT_FAR - way.dot(contact - from))
	hazards.cut(contact, tilt, 4.8 if last else 3.4)
	hazards.spray("sparks", contact, 1.7 if last else 1.2, Color("ffd9a0"), way + Vector3.UP * 0.5)
	hazards.spray("chips", contact, 1.3 if last else 0.9, titan.TINT, -way + Vector3.UP)
	hazards.spray("grit", contact, 0.8 if last else 0.5, titan.TINT, -way + Vector3.UP)
	hazards.flash(contact, 2.5 if last else 1.6, Color("ff9fb0"))
	if last:
		hazards.wave(contact, 5.0, Color("ff8a9a"))
		hazards.spray("dust_ring", from, 0.7)
	sfx.play("smash" if last else "cut")
	return true


func _heavy_hit(contact: Vector3, way: Vector3, power: float) -> void:
	hit_shake = 0.3 + 0.35 * power
	jolt(0.75 + 0.25 * power, way * (1.3 + power))
	_camera.zoom = -5.0 - 4.0 * power
	hazards.spray("bloom", contact, 0.7 + 0.4 * power, Color("ff9a5a"))
	hazards.spray("sparks", contact, 1.0 + 0.7 * power, Color("ffd9a0"), way + Vector3.UP * 0.6)
	hazards.spray("chips", contact, 1.4 + 0.6 * power, titan.TINT, -way + Vector3.UP)
	hazards.spray("embers", contact, 0.5 + 0.3 * power)
	hazards.wave(contact, 5.0 + 4.0 * power)
	sfx.play("heavy")
	ink(contact, 5 + int(3.0 * power), way)


func ground_slam(at: Vector3, way: Vector3, power: float) -> void:
	freeze = maxi(freeze, 7 + int(6.0 * power))
	ink(at, 5 + int(3.0 * power), way)
	_camera.zoom = minf(_camera.zoom, -3.0 - 3.0 * power)
	for turn: float in [-0.9, 0.0, 0.9]:
		hazards.fissure(at, way.rotated(Vector3.UP, turn), power)
	jolt(0.35 + 0.3 * power, Vector3.DOWN * (0.5 + power))
	hazards.crater(at, 2.0 + 2.4 * power, Hazards.EMBER * 0.2)
	hazards.impact(at, 0.7 + 0.6 * power, way * 0.6 + Vector3.UP)
	hazards.wave(at + Vector3.UP * 0.3, 3.0 + 3.5 * power, Color("ff8a9a"))
	street.crush(at, 1.6 + power)
	sfx.play("ground")


func charged(at: Vector3) -> void:
	jolt(0.18)
	hazards.flash(at, 5.0, Color("ff8a9a"))
	hazards.wave(player.position + Vector3.UP * 0.4, 3.2, Color("ff5a70"))
	hazards.spray("embers", at, 0.6, Color("ff6a80"))
	sfx.play("charged")


func glint(at: Vector3, size := 11.0) -> void:
	hazards.flash(at, size, Color("ffe9b0"), Hazards.STAR, 12)
	hazards.flash(at, size * 0.64, Build.DANGER, Hazards.FLARE, 14)
	jolt(0.1)
	sfx.play("glint")


func shoot(from: Vector3, to: Vector3) -> void:
	hazards.bullet(from, to)
	var way := (to - from).normalized()
	hazards.flash(from + way * 0.6, 5.0, Color("ffe2b0"), Hazards.STAR, 5)
	hazards.flash(from + way * 0.4, 3.4, Color("ff9a40"), Hazards.FLARE, 6)
	hazards.spray("sparks", from, 0.7, Color("ffd9a0"), way)
	hazards.spray("step_dust", from + way * 0.5, 1.1, Color.WHITE, way)
	hazards.spray("casing", from, 1.0, Color.WHITE, Vector3.UP + player.facing.cross(Vector3.UP))
	player.gust(from, 0.12)
	kicked = 1.0
	jolt(0.3, Build.flat(-way).normalized() * 0.8)
	_camera.zoom = minf(_camera.zoom, -1.6)
	sfx.play("gun")


func bullet_hit(from: Vector3, to: Vector3) -> bool:
	var way := (to - from).normalized()
	if arena.shot(from, to):
		_bullet_lands(to, way)
		return true
	for target in titan.targets():
		if near_line(target.pos, from, to, target.radius):
			titan.take(target.part, BULLET_DAMAGE, BULLET_PUSH, false)
			titan.flinch(target.part, Build.flat(way).normalized(), 0.45)
			hazards.scars.wound(target.pos - way * target.radius * 0.8, way, Vector3.UP, Vector2.ONE * 1.7)
			_bullet_lands(Geometry3D.get_closest_point_to_segment(target.pos, from, to) - way * target.radius * 0.8, way)
			return true
	return false


func _bullet_lands(at: Vector3, way: Vector3) -> void:
	freeze = maxi(freeze, 3)
	hit_shake = maxf(hit_shake, 0.16)
	marked_hit = 1.0
	hit_at = at
	hazards.flash(at, 5.0, Color("ffe2b0"))
	hazards.spray("sparks", at, 1.5, Color("ffd9a0"), -way)
	hazards.spray("chips", at, 1.1, titan.TINT, Vector3.UP - way)
	hazards.wave(at, 2.6, Color("ffd9a0"))
	sfx.play("thud")


func jolt(power: float, way := Vector3.ZERO) -> void:
	_camera.jolt(power, way)


func ink(at: Vector3, frames: int, way := Vector3.ZERO, blood := false) -> void:
	if not full_effects or (frames < INK_DEEP and _clock - _ink_last < INK_GAP) or hazards.beaming() and not blood:
		return
	_ink_last = _clock
	_ink.material.set_shader_parameter("blood", float(blood))
	_ink_left = frames + INK_FADE
	var size := Vector2(get_viewport().get_visible_rect().size)
	var spot := _camera.unproject_position(at)
	_ink.material.set_shader_parameter("center", spot / size)
	_ink.material.set_shader_parameter("way", (_camera.unproject_position(at + way.normalized()) - spot) if way != Vector3.ZERO else Vector2.ZERO)
	_ink.material.set_shader_parameter("seed", randf())
	_ink.material.set_shader_parameter("aspect", size.aspect())


func crash(at: Vector3, radius: float, title: String, power: float, fire := true, element := "") -> void:
	jolt(power, Vector3.DOWN * power * 1.6)
	player.gust(at, 0.35 * power)
	hazards.crater(at, radius)
	hazards.impact(at, radius * 0.28, Vector3.UP, Build.hue(element) if element != "" else Color.BLACK)
	hazards.spray("cinders", at, 0.2 * radius)
	sfx.play("slam")
	hit_circle(at, radius, title, fire, element)
	if player.position.distance_to(at) < radius * 2.2:
		freeze = maxi(freeze, 2 + int(4.0 * power))


func landing(at: Vector3, radius: float, title: String, rings := true) -> void:
	crash(at, radius, title, 1.0)
	hazards.rocks(at, 12, 0.4, 1.4)
	hazards.tremor(at, radius * 2.6, 40)
	sfx.play("land")
	_camera.zoom = 3.5
	freeze = maxi(freeze, 5)
	if title != "":
		if rings:
			hazards.ring(at)
		arena.restock(1)


func bombard(at: Vector3, radius: float, way: Vector3, title: String) -> void:
	crash(at, radius, title, 0.8)
	way = Build.flat(way).normalized()
	for turn: float in [-0.6, 0.0, 0.6]:
		hazards.fissure(at + way.rotated(Vector3.UP, turn) * radius * 0.6, way.rotated(Vector3.UP, turn), 0.25 if turn else 0.5)
	hazards.spray("bloom", at + Vector3.UP, 0.8, Color("ffe2b0"))
	hazards.rocks(at, 6, 0.38, 1.4, Color.WHITE, way * 0.9)
	hazards.flash(at + Vector3.UP * 1.5, 16.0, Color("ffe2b0"), Hazards.STAR, 6)
	street.crush(at, radius)
	sfx.play("land")
	sfx.play("ground")
	_camera.zoom = -4.0
	freeze = maxi(freeze, 7)


func gouge(at: Vector3, radius: float, title: String) -> void:
	crash(at, radius, title, 0.6, false)
	hazards.rocks(at, 8, 0.4, 1.0)
	sfx.play("ground")
	_camera.zoom = -2.5
	freeze = maxi(freeze, 5)


func strain(at: Vector3, power: float) -> void:
	jolt(0.06 + 0.1 * power)
	hazards.rocks(at, 3, 0.14 + 0.14 * power, 0.7)
	hazards.spray("step_dust", at, 1.5 + power)
	sfx.play("crumble")


func tear(at: Vector3) -> void:
	jolt(0.4, Vector3.UP * 0.6)
	hazards.rocks(at, 18, 0.45, 1.3)
	hazards.hole(at, 3.6, func() -> bool: return false)
	hazards.spray("drag_dust", at, 2.2)
	hazards.spray("plume", at, 1.0)
	hazards.spray("debris", at, 1.1)
	freeze = maxi(freeze, 4)
	sfx.play("crumble")
	sfx.play("rock")


func ankle_struck(at: Vector3, power: float) -> void:
	freeze = maxi(freeze, 12)
	hit_shake = 0.5
	jolt(0.9)
	_camera.zoom = -6.0
	hazards.rocks(at, 14, 0.4, 1.2)
	hazards.spray("chips", at, 1.8, titan.TINT)
	hazards.flash(at, 8.0)
	ink(at, 5)
	sfx.play("shatter")
	titan.graze(power)


func bled(at: Vector3) -> void:
	hazards.spray("ichor", at, 1.6)
	hazards.crater(at, 2.6, Build.MOLTEN)
	hazards.wave(at, 6.0, Build.ICHOR)
	sfx.play("scrape")
	sfx.play("wail")


func footfall(at: Vector3, ankle: bool) -> void:
	jolt(0.3, Vector3.DOWN * 0.4)
	hazards.impact(at, 0.55)
	hazards.scar("crack", at, Vector3.BACK, 2.1)
	sfx.play("step")
	if ankle and titan.bleed > 0:
		hazards.crater(at, 1.9, Build.MOLTEN)
		hazards.spray("ichor", at, 0.8)
	if hazards.crush(at, 2.2) and ankle:
		titan.graze(0.0)
	hit_point(at, 2.3 + Player.RADIUS, "Trampled")
	street.crush(at, 2.2)
	arena.shake(at, 1.2)
	arena.nudge(at, 2.0)


func ignite(at: Vector3, hue := Build.DANGER) -> void:
	jolt(0.6, Vector3.BACK * 0.8)
	_camera.zoom = 2.5
	hazards.flash(at, 15.0, hue, Hazards.FLARE, 10)
	hazards.spray("bloom", at, 1.1, hue)


func scorch(at: Vector3, title := "Furnace beam", half := 1.6, element := "") -> void:
	jolt(0.16)
	if _clock % 3 == 0:
		hazards.spray("sparks", at, 1.1, Build.hue(element))
		hazards.rocks(at, 1, 0.3, 0.7)
	street.crush(at, 1.6)
	if title != "":
		hit_point(at, half + Player.RADIUS, title, element)


func beam_blocked(at: Vector3) -> bool:
	if arena.shake(at, 1.2) or arena.light_near(at, 1.2):
		return true
	return hazards.crush(at, 1.4)


func erupt(at: Vector3) -> void:
	jolt(0.32, Vector3.DOWN * 0.5)
	hazards.spray("soot", at, 0.7)
	hazards.spray("embers", at, 1.1)
	hazards.spray("ichor", at, 1.0)
	hazards.rocks(at, 4, 0.34, 0.9)
	hazards.scar("scorch", at, Vector3.BACK, 2.3, Build.DANGER)
	hazards.flash(at + Vector3.UP, 5.0, Build.DANGER, Hazards.FLARE, 8)
	sfx.play("erupt")
	hit_circle(at, 1.7, "Molten trench")


func roar(at: Vector3) -> void:
	sfx.play(stage.get("voice", "roar"))
	jolt(0.8)
	player.gust(titan.center(), 0.6)
	_camera.zoom = -5.0
	for size: float in [14.0, 24.0]:
		hazards.wave(at, size)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			hazards.spray("veil", titan.center() + Vector3(side * (5.0 + 3.0 * i), 0.4, 1.0 - i), 0.9, Color.WHITE, Vector3(side, 0.12, 0.1))


func scream(at: Vector3) -> void:
	roar(at)
	_camera.zoom = 9.0
	hazards.flash(at, 13.0, Build.DANGER, Hazards.FLARE, 14)
	for side: float in [-1.0, 1.0]:
		hazards.spray("step_dust", player.position + Vector3(side * 1.6, 0.2, 0.4), 1.8, Color.WHITE, Vector3(side, 0.15, 0.5))
	sfx.play("cry")
	sfx.play("wail")


func curtain() -> void:
	_camera.leave()


func felled(at: Vector3) -> void:
	freeze = maxi(freeze, 10)
	jolt(0.9, Vector3.DOWN)
	_camera.zoom = -5.0
	hazards.spray("dust_ring", at, 2.6)
	hazards.spray("plume", at, 1.4)
	sfx.play("land")


func perfect_dodge() -> void:
	freeze = maxi(freeze, 7)
	_camera.zoom = -3.0
	hazards.spray("bloom", player.position + Vector3.UP, 0.4, Build.ACT)
	hazards.wave(player.position + Vector3.UP * 0.6, 4.5, Build.ACT)
	sfx.play("perfect")
	_slow_down(9)


func finisher(at: Vector3) -> void:
	player.health = mini(player.health + 1, Player.MAX_HEALTH)
	_burst(at, Build.ACT)
	sfx.play("finisher")


func part_broken(at: Vector3) -> void:
	broken += 1
	_burst(at, titan.TINT)
	hazards.rocks(at, 18, 0.42, 1.3, titan.TINT)
	hazards.spray("chips", at, 2.4, titan.TINT)
	hazards.spray("embers", at, 2.2)
	sfx.play("shatter")


func surge(at: Vector3) -> void:
	hazards.spray("bloom", at, 1.6, titan.BLOOD)
	hazards.flash(at, 16.0, titan.BLOOD, Hazards.FLARE, 16)
	hazards.wave(at, 34.0, titan.BLOOD)
	freeze = maxi(freeze, 8)
	ink(at, INK_DEEP)
	arena.restock(9)
	sfx.play("land")
	sfx.music(true, 1.14)


func mood(fury: float, dread := 0.0) -> void:
	street.mood(fury, dread)
	RenderingServer.global_shader_parameter_set("boss_dire", dread)
	hazards.ash(dread)


func despair(at: Vector3) -> void:
	hazards.spray("bloom", at, 2.2, titan.BLOOD)
	hazards.flash(at, 16.0, titan.BLOOD, Hazards.FLARE, 26)
	var foot := Build.flat(at)
	hazards.wave(at, 30.0, titan.BLOOD)
	hazards.tremor(foot, 46.0, 110, titan.BLOOD)
	hazards.warp(foot, 26.0)
	hazards.scar("crack", foot, Vector3.BACK, 7.0, titan.BLOOD)
	for i in 6:
		var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 6.0 + randf() * 0.6)
		hazards.scar("split", foot + way * 9.0, way, 5.0, titan.BLOOD)
	freeze = maxi(freeze, 14)
	jolt(1.0)
	_camera.zoom = -6.0
	ink(at, 9)
	sfx.play(stage.get("voice", "roar"))
	sfx.play("toll")
	sfx.music(true, 1.3)


func last_stand(at: Vector3) -> void:
	_burst(at, Build.ACT)
	_camera.shot = cinema.aim
	var mark := Build.flat(at) + MARK
	arena.clear_path(Build.flat(at), mark + MARK * 0.7)
	arena.drop_columns(Build.flat(at), mark + MARK)
	sfx.play("shatter")
	sfx.play("last")
	sfx.music(false)


func slain(at: Vector3) -> void:
	freeze = 30
	hit_shake = 0.5
	_camera.cut(cinema.defeat.bind(at))
	jolt(1.0)
	ink(at, 9)
	hazards.spray("bloom", at, 2.0, titan.BLOOD)
	hazards.flash(at, 14.0, titan.BLOOD, Hazards.FLARE, 20)
	hazards.crater(at, 8.0, titan.BLOOD * 2.0)
	sfx.play("toll")


func _burst(at: Vector3, color: Color) -> void:
	freeze = maxi(freeze, 18)
	hit_shake = 0.6
	jolt(1.0, Vector3.BACK * 1.4)
	_camera.zoom = -7.0
	hazards.spray("bloom", at, 1.6, color)
	hazards.flash(at, 9.0, color.lightened(0.5), Hazards.STAR, 10)
	hazards.wave(at, 10.0, color)
	ink(at, 6)
	_slow_down(10)


func _slow_down(steps: int) -> void:
	if not manual:
		_slow = steps
		Engine.time_scale = 0.35


func _hurt(from: Vector3, title: String, element := "") -> bool:
	if titan.health <= 0.0 or _camera.shot.is_valid() or not player.hurt(from, element):
		return false
	cause = title
	if player.state == Player.State.DEAD:
		_die()
		return true
	var away := Build.flat(player.position - from).normalized()
	freeze = maxi(freeze, 14 if player.state == Player.State.HURT else 6)
	if player.state == Player.State.HURT:
		_sting = 1.0
		ink(player.position + Vector3.UP * 1.2, INK_DEEP, away, true)
		_camera.zoom = minf(_camera.zoom, -5.0)
	jolt(0.85, away * 1.4)
	hazards.spray("bloom", player.position + Vector3.UP * 1.4, 0.45, Color("ff3a58") if element == "" else Build.hue(element))
	hazards.spray("scarves", player.position + Vector3.UP, 1.4)
	sfx.play("hurt")
	sfx.play("thud")
	return true


func _die() -> void:
	freeze = 0
	hazards.clear_all()
	for thing: Dictionary in arena.near(arena.columns + arena.cars, player.position + Build.flat(player.position - titan.center()).normalized() * 6.0, 5.0):
		thing.node.visible = false
	_camera.cut(cinema.death)
	jolt(1.0)
	ink(player.position + Vector3.UP * 1.5, 9)
	hazards.spray("bloom", player.position + Vector3.UP * 1.4, 1.0, Color("ff3a58"))
	hazards.spray("dust_ring", player.position, 1.2)
	player.drop_blade()
	sfx.music(false)
	sfx.play("hurt")
	sfx.play("fallen")
	_slow_down(70)


func _in_reach(at: Vector3, radius: float, from: Vector3, way: Vector3, reach: float) -> bool:
	var gap := Build.flat(at - from)
	return gap.length() < reach + radius and (gap.length() < radius or gap.normalized().dot(way) > -0.1)


func near_line(at: Vector3, from: Vector3, to: Vector3, radius: float) -> bool:
	return Geometry3D.get_closest_point_to_segment(at, from, to).distance_to(at) < radius


func wreck(at: Vector3, node: Node3D, radius: float, title: String, own := false) -> void:
	hazards.toss(node, Vector3(randf_range(-0.1, 0.1), 0.62, -0.1), Vector3(0.16, 0.05, 0.11))
	crash(at, radius, title, 0.9)
	hazards.spray("bloom", at + Vector3.UP, 1.4, Build.DANGER)
	hazards.blast(at, radius)
	sfx.play("wreck")
	burn(at, radius)
	_strike_heads(at, radius, 85.0 if own else 25.0, 30.0 if own else 10.0, own)
	if own:
		titan.rattled(at, radius)


func column_falls(from: Vector3, way: Vector3, tall: float, title: String, lit: bool) -> void:
	for i in 3:
		var at := from + way * tall * (0.25 + 0.3 * i)
		crash(at, 2.6, title, 0.5)
		if lit:
			hazards.fire(at, 2.2, 200)
		hazards.rocks(at, 5, 0.3, 1.1)
	sfx.play("erupt")
	var push := 55.0
	for target in titan.targets():
		if target.part != "body" and target.pos.y < tall and near_line(Build.flat(target.pos), from, from + way * tall, target.radius + 1.6):
			titan.take(target.part, 90.0, push, false)
			titan.numb(target.part)
			push = 15.0
			freeze = maxi(freeze, 12)


func rebuffed(at: Vector3, way: Vector3) -> void:
	freeze = maxi(freeze, 16)
	hit_shake = 0.5
	jolt(0.8, way)
	_camera.zoom = -5.0
	ink(at, 6)
	hazards.rocks(at, 22, 0.4, 1.5)
	hazards.spray("dust_ring", at, 1.9)
	hazards.spray("debris", at, 1.5)
	hazards.spray("bloom", at, 0.9, Build.ACT)
	hazards.wave(at, 9.0, Build.ACT)
	sfx.play("wreck")
	sfx.play("shatter")


func shock(at: Vector3) -> void:
	plunge(at, 8.0, 1.0)
	hazards.flash(at + Vector3.UP * 2.0, 16.0, Build.hue("lightning"), Hazards.FLARE, 14)
	for i in 6:
		var spot: Vector3 = titan.center() + Vector3(cos(i * 1.05) * 9.0, 0, sin(i * 1.05) * 5.0 + 2.0)
		hazards.bolt(at + Vector3.UP * 2.0, spot)
		hazards.spray("sparks", spot, 1.8, Build.hue("lightning"))
		street.ripple(spot, 0.8)
	hazards.wave(titan.center() + Vector3.UP, 22.0, Build.hue("lightning"))
	jolt(0.8)
	freeze = maxi(freeze, 16)
	ink(at, 6)
	sfx.play("zap")
	sfx.play("wreck")
	titan.quench()


func splash(at: Vector3, radius: float) -> void:
	crash(at, radius, "", 0.9, false)
	for i in 6:
		hazards.spray("water", at + Vector3(cos(i * 1.05), 0.4, sin(i * 1.05)) * 3.0, 1.7, Color.WHITE, Vector3(cos(i * 1.05), 1.4, sin(i * 1.05)))
		hazards.puddle(at + Vector3(cos(i * 1.05), 0, sin(i * 1.05)) * (radius * (0.35 + 0.25 * (i % 2))), 2.6 + 0.9 * (i % 3), 1500)
	hazards.geyser(at, 5.0)
	hazards.spray("steam", at, 3.0)
	hazards.flash(at + Vector3.UP * 2.0, 12.0, Color("bfeaff"), Hazards.FLARE, 10)
	hazards.wave(at + Vector3.UP * 0.3, 13.0, Color("bfeaff"))
	sfx.play("steam")
	if Build.flat(titan.center() - at).length() < radius + 6.0:
		titan.quench()


func drenched(at: Vector3) -> void:
	freeze = maxi(freeze, 14)
	_camera.zoom = -6.0
	ink(at, 5)
	hazards.spray("steam", at, 3.0)
	hazards.spray("steam", at + Vector3.UP * 6.0, 2.4)
	sfx.play("steam")


func cling(at: Vector3, out: Vector3) -> void:
	tear(at)
	for foot in titan.feet:
		hazards.dent(foot.stand.origin, out, 3.2)
	jolt(0.8)
	hazards.rocks(at + Vector3.DOWN * 8.0, 14, 0.35, 1.4)
	hazards.spray("dust_ring", at + Vector3.DOWN * 6.0, 2.4)
	sfx.play("land")
	sfx.play("scrape")


func _shake_struck() -> void:
	hit_shake = hit_shake * 0.9 if freeze > 0 else 0.0
	titan.position = Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)) * hit_shake * 0.5 if full_effects else Vector3.ZERO
	hazards.shake_held()
	titan.slump()
	if full_effects:
		player.rattle(hit_shake * 0.1)


func _tick_ink() -> void:
	_ink_left = maxi(_ink_left - 1, 0)
	if _ink:
		_ink.visible = _ink_left > 0
		_ink.material.set_shader_parameter("power", minf(float(_ink_left) / INK_FADE, 1.0))
		if _ink.visible:
			_ink.material.set_shader_parameter("hero", _camera.unproject_position(player.position + Vector3.UP) / get_viewport().get_visible_rect().size)


func _read_input() -> Dictionary:
	var move := Input.get_vector("left", "right", "up", "down")
	return {
		move = move, pick = int(Input.is_action_just_pressed("right")) - int(Input.is_action_just_pressed("left")), aim = _pad_aim(move) if on_gamepad else _mouse_aim(),
		roll = Input.is_action_just_pressed("roll"), melee = Input.is_action_just_pressed("melee"),
		melee_held = Input.is_action_pressed("melee"), shoot = Input.is_action_just_pressed("shoot"),
		shoot_held = Input.is_action_pressed("shoot"),
		pause = Input.is_action_just_pressed("pause"), effects = Input.is_action_just_pressed("effects"), ward = Input.is_action_just_pressed("ward"),
	}


func _mouse_aim() -> Vector3:
	var mouse := get_viewport().get_mouse_position()
	var from := _camera.project_ray_origin(mouse)
	var way := _camera.project_ray_normal(mouse)
	var nearest := INF
	var aim := player.position + player.facing * 6.0
	var ground: Variant = Plane(Vector3.UP, 1.2).intersects_ray(from, way)
	if ground != null:
		aim = ground
	for target: Dictionary in _aimable():
		var hit := Geometry3D.segment_intersects_sphere(from, from + way * 140.0, target.pos, target.radius)
		if hit.size() > 0 and from.distance_to(hit[0]) < nearest:
			nearest = from.distance_to(hit[0])
			aim = target.pos
	return aim


func _aimable() -> Array:
	return titan.targets() + arena.towers.map(func(t: Dictionary) -> Dictionary: return {pos = t.pos, radius = t.size})


func _pad_aim(move: Vector2) -> Vector3:
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	var way := player.facing
	if stick.length() > 0.35:
		way = Vector3(stick.x, 0, stick.y).normalized()
	elif move.length() > 0.35:
		way = Vector3(move.x, 0, move.y).normalized()
	var aim := player.position + way * 10.0 + Vector3.UP * 1.2
	var closest := 0.85
	for target: Dictionary in _aimable():
		var fit := Build.flat(target.pos - player.position).normalized().dot(way)
		if fit > closest:
			closest = fit
			aim = target.pos
	return aim


func _bind_keys() -> void:
	for action: String in KEYS:
		InputMap.add_action(action, 0.35)
		for key: Key in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
		for button: JoyButton in PADS.get(action, []):
			var event := InputEventJoypadButton.new()
			event.button_index = button
			InputMap.action_add_event(action, event)
	for click: Array in [["melee", MOUSE_BUTTON_LEFT], ["shoot", MOUSE_BUTTON_RIGHT]]:
		var event := InputEventMouseButton.new()
		event.button_index = click[1]
		InputMap.action_add_event(click[0], event)
	for axis: Array in [["left", JOY_AXIS_LEFT_X, -1.0], ["right", JOY_AXIS_LEFT_X, 1.0], ["up", JOY_AXIS_LEFT_Y, -1.0], ["down", JOY_AXIS_LEFT_Y, 1.0], ["shoot", JOY_AXIS_TRIGGER_RIGHT, 1.0]]:
		var event := InputEventJoypadMotion.new()
		event.axis = axis[1]
		event.axis_value = axis[2]
		InputMap.action_add_event(axis[0], event)
