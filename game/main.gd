extends Node3D

const Build = preload("res://build.gd")
const Player = preload("res://player.gd")
const Titan = preload("res://titan.gd")
const Hazards = preload("res://hazards.gd")
const Hud = preload("res://hud.gd")
const Sfx = preload("res://sfx.gd")
const Street = preload("res://street.gd")
const Eye = preload("res://camera.gd")
const Cinema = preload("res://cinema.gd")
const Arena = preload("res://arena.gd")
const IMPACT = preload("res://shaders/impact.gdshader")
const GRADE = preload("res://shaders/grade.gdshader")

const STREET := Rect2(-16, -22, 32, 35)
const PLAZA := Rect2(-30, -7, 60, 20)
const BEST_PATH := "user://best.cfg"
const BULLET_DAMAGE := 6.0
const BULLET_PUSH := 4.0
const SWORD_PUSH := 0.18
const INK_GAP := 26
const BOULDER_REACH := 2.0
const MARK := Vector3(3.0, 0, 13.0)
const DRAW_FRAMES := 70
const HINT_FRAMES := 300
const KEYS := {
	left = [KEY_A, KEY_LEFT], right = [KEY_D, KEY_RIGHT], up = [KEY_W, KEY_UP], down = [KEY_S, KEY_DOWN],
	roll = [KEY_SPACE], pause = [KEY_ESCAPE], effects = [KEY_V], melee = [], shoot = [],
}
const PADS := {
	roll = [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_A], melee = [JOY_BUTTON_RIGHT_SHOULDER], pause = [JOY_BUTTON_START], effects = [JOY_BUTTON_Y],
}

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
var on_gamepad := false
var manual := false
var marked := {}
var player: Player
var titan: Titan
var hazards: Hazards
var sfx: Sfx
var street: Street
var arena: Arena

var arrow: Node3D
var cinema: Cinema

var _camera: Eye
var _grade: ColorRect
var _drain := 0.0
var _clock := 0
var _ink: ColorRect
var _ink_left := 0
var _ink_last := -100
var _slow := 0
var _wait := 0
var _round: Node3D


func _ready() -> void:
	_bind_keys()
	get_window().min_size = Vector2i(1280, 720)
	street = Street.new()
	street.main = self
	add_child(street)
	_camera = Eye.new()
	_camera.main = self
	add_child(_camera)
	sfx = Sfx.new()
	add_child(sfx)
	var file := ConfigFile.new()
	if file.load(BEST_PATH) == OK:
		best = file.get_value("talos_ichor", "best_frames", 0)
	restart()
	player.visible = false
	phase = Phase.START
	_grade = _screen(GRADE)
	_ink = _screen(IMPACT)
	var hud := Hud.new()
	hud.main = self
	add_child(hud)


func _screen(shader: Shader) -> ColorRect:
	var sheet := ColorRect.new()
	sheet.material = ShaderMaterial.new()
	sheet.material.shader = shader
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.visible = false
	add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return sheet


func restart(rng_seed := 0) -> void:
	if _round:
		_round.free()
	_round = Node3D.new()
	add_child(_round)
	hazards = Hazards.new()
	hazards.main = self
	_round.add_child(hazards)
	player = Player.new()
	player.main = self
	player.position = Vector3(0, 0, 8)
	_round.add_child(player)
	arena = Arena.new()
	arena.main = self
	_round.add_child(arena)
	titan = Titan.new()
	titan.main = self
	if rng_seed:
		titan.rng.seed = rng_seed
	_round.add_child(titan)
	for actor: Node3D in [player, titan]:
		for mesh: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
			mesh.layers = 3
	street.furnish()
	frame = 0
	freeze = 0
	broken = 0
	cause = ""
	new_best = false
	marked = {}
	hit_shake = 0.0
	cinema = Cinema.new(self)
	arrow = null
	_camera.reset()
	_slow = 0
	Engine.time_scale = 1.0
	phase = Phase.FIGHT


func _physics_process(_delta: float) -> void:
	if not manual:
		step(_read_input())
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if phase == Phase.FIGHT and not manual else Input.MOUSE_MODE_VISIBLE


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and phase == Phase.FIGHT and not manual:
		phase = Phase.PAUSED


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		on_gamepad = true
	elif event is InputEventMouse or event is InputEventKey:
		on_gamepad = false


func step(input: Dictionary) -> void:
	_clock += 1
	if input.effects:
		full_effects = not full_effects
	_tick_ink()
	if _slow > 0:
		_slow -= 1
		if _slow == 0:
			Engine.time_scale = 1.0
	match phase:
		Phase.START:
			titan.idle()
			if input.roll:
				phase = Phase.FIGHT
				sfx.play("select")
				sfx.music(true)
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
			if _wait <= 0 and input.roll:
				restart()
				sfx.play("select")
				sfx.music(true)
	_drain = move_toward(_drain, 1.0 if phase == Phase.LOST else 0.0, 0.03 if phase == Phase.LOST else 1.0)
	_grade.visible = _drain > 0.0
	_grade.material.set_shader_parameter("drain", _drain)
	_camera.tick()


func _step_fight(input: Dictionary) -> void:
	player.press(input)
	if titan.fallen == 0:
		frame += 1
	if freeze > 0:
		freeze -= 1
		_shake_struck()
		return
	marked = lock(player.position, Build.flat(input.aim - player.position))
	if titan.health <= 0.0:
		_step_finale(input)
	else:
		player.tick(input)
	titan.tick()
	hazards.tick()
	arena.tick()
	if player.state == Player.State.DEAD:
		phase = Phase.LOST
		_wait = 12
	elif titan.fallen >= Titan.FALL_FRAMES:
		_win()


func _step_finale(input: Dictionary) -> void:
	cinema.clock += 1
	var mark := last_mark() if titan.fallen < Titan.TOPPLE else player.position
	player.take_aim(titan.ankle(), mark, titan.fallen < Titan.TOPPLE)
	if titan.doomed() and arrow == null:
		var armed := cinema.clock >= DRAW_FRAMES and player.position.distance_to(mark) < 1.0
		if armed and hazards.count("sight") == 0:
			arena.clear_path(Build.flat(titan.ankle()), player.position)
			hazards.sight()
		if cinema.clock >= DRAW_FRAMES and cinema.clock % 52 == 0:
			sfx.play("heart")
			_camera.zoom = -1.2
		if armed and (input.shoot or input.melee):
			_loose()
	elif titan.fallen == Titan.TOPPLE:
		_camera.shot = cinema.topple
	elif titan.fallen > 60 and input.roll:
		titan.fallen = Titan.FALL_FRAMES


func last_mark() -> Vector3:
	return clamp_to_street(Build.flat(titan.ankle()) + MARK)


func stalled() -> bool:
	return titan.doomed() and arrow == null and cinema.clock > DRAW_FRAMES + HINT_FRAMES


func _loose() -> void:
	var from := player.position + Vector3.UP * 1.7 + player.facing * 1.4
	arrow = hazards.arrow(from, titan.ankle())
	hazards.flash(from, 6.0, Color("ffd9a0"), Hazards.FLARE, 6)
	hazards.wave(from, 3.0, Build.ICHOR)
	jolt(0.5)
	sfx.play("shot")
	sfx.play("arrow")
	_camera.shot = cinema.flight


func _win() -> void:
	phase = Phase.WON
	_wait = 30
	if best == 0 or frame < best:
		best = frame
		new_best = true
		if not manual:
			var file := ConfigFile.new()
			file.set_value("talos_ichor", "best_frames", best)
			file.save(BEST_PATH)


func keep_inside(pos: Vector3) -> Vector3:
	var blocks: Array = titan.solids().map(func(p: Vector3) -> Array: return [p, Titan.BLOCK])
	blocks.append_array(arena.blocks())
	for stone: Node3D in hazards.boulders():
		blocks.append([Build.flat(stone.position), BOULDER_REACH])
	for block: Array in blocks:
		var away := Build.flat(pos - block[0])
		if away.length() < block[1]:
			pos = block[0] + (away.normalized() if away.length() > 0.01 else Vector3.BACK) * block[1]
	return clamp_to_street(pos)


func clamp_to_street(pos: Vector3, inset := 0.0) -> Vector3:
	var best := Vector3.INF
	for part: Rect2 in [STREET, PLAZA]:
		var area := part.grow(-inset)
		var spot := Vector3(clampf(pos.x, area.position.x, area.end.x), 0, clampf(pos.z, area.position.y, area.end.y))
		if best == Vector3.INF or spot.distance_to(Build.flat(pos)) < best.distance_to(Build.flat(pos)):
			best = spot
	return best


func lock(from: Vector3, way: Vector3) -> Dictionary:
	var best_score := INF
	var found := {}
	var stones := hazards.boulders().map(func(s: Node3D) -> Dictionary: return {part = "boulder", pos = s.position, radius = BOULDER_REACH})
	for target: Dictionary in titan.targets() + stones:
		var gap := Build.flat(target.pos - from)
		var far: float = gap.length() - target.radius
		if target.pos.y - target.radius > 2.6 or far > player.lunge():
			continue
		var turn := gap.normalized().dot(way.normalized()) if way.length() > 0.2 else 1.0
		if turn < 0.1 and far > 1.5:
			continue
		var score := far - turn * 5.0 - ((12.0 if titan.kneel > 0 else 3.0) if target.part == "plug" else 0.0)
		if score < best_score:
			best_score = score
			found = target
	return found


func hit_circle(center: Vector3, radius: float, title: String, fire := true) -> void:
	if title != "":
		hit_point(center, radius + Player.RADIUS, title)
	street.crush(center, radius)
	hazards.crush(center, radius)
	if fire:
		arena.light_near(center, radius)
	arena.shake(center, radius)


func hit_point(center: Vector3, radius: float, title: String) -> bool:
	return Build.flat(player.position - center).length() < radius and _hurt(center, title)


func hit_box(center: Vector3, half: Vector2, title: String) -> void:
	var gap := player.position - center
	if absf(gap.x) < half.x + Player.RADIUS and absf(gap.z) < half.y + Player.RADIUS:
		_hurt(center, title)


func hit_ring(center: Vector3, radius: float, half: float, title: String) -> void:
	if absf(Build.flat(player.position - center).length() - radius) < half:
		_hurt(center, title)


func strike(from: Vector3, way: Vector3, reach: float, damage: float, pause: int, heavy: bool, power := 0.0, tilt := 0.0) -> bool:
	var contact := Vector3.ZERO
	for target in titan.targets():
		if target.pos.y - target.radius > 2.6 or not _in_reach(target.pos, target.radius, from, way, reach):
			continue
		titan.take(target.part, damage, damage * SWORD_PUSH * (1.6 if heavy else 1.0), heavy)
		titan.flinch(target.part, way, 1.0 + power if heavy else damage / 24.0)
		player.load_bullet()
		contact = target.pos.move_toward(from + Vector3.UP * 1.5, target.radius)
	var moved := arena.strike(_in_reach.bind(from, way, reach), way, 1.0 + power if heavy else 0.0)
	contact = moved if moved != Vector3.ZERO else contact
	for stone: Node3D in hazards.stones():
		if stone.position.y < 10.0 and _in_reach(stone.position, BOULDER_REACH, from, way, reach):
			contact = stone.position
			hazards.return_boulder(stone, power if heavy else 0.0)
	if contact == Vector3.ZERO:
		return false
	freeze = maxi(freeze, pause)
	if heavy:
		_heavy_hit(contact + way * 1.4 + Vector3.UP * 1.2, way, power)
		return true
	var last := damage > 12.0
	hit_shake = 0.45 if last else 0.26
	jolt(0.55 if last else 0.36, way * (1.3 if last else 0.8) + Vector3.DOWN * (0.6 if last else 0.0))
	_camera.zoom = -4.0 if last else -2.0
	hazards.cut(contact, tilt, 10.0 if last else 7.0)
	hazards.spray("sparks", contact, 1.7 if last else 1.2, Color("ffd9a0"), way + Vector3.UP * 0.5)
	hazards.spray("chips", contact, 1.3 if last else 0.9, Titan.BRONZE, -way + Vector3.UP)
	hazards.flash(contact, 6.0 if last else 3.6)
	if last:
		hazards.wave(contact, 5.0, Color("ff8a9a"))
		hazards.spray("dust_ring", from, 0.7)
		ink(contact, 3)
	sfx.play("smash" if last else "cut")
	return true


func _heavy_hit(contact: Vector3, way: Vector3, power: float) -> void:
	hit_shake = 0.3 + 0.35 * power
	jolt(0.75 + 0.25 * power, way * (1.3 + power))
	_camera.zoom = -5.0 - 4.0 * power
	hazards.spray("bloom", contact, 0.8 + 0.5 * power, Color("ffd9a0"))
	hazards.spray("bloom", contact, 0.6 + 0.4 * power, Color("ff3a58"))
	hazards.spray("chips", contact, 1.4 + 0.6 * power, Titan.BRONZE, -way + Vector3.UP)
	hazards.spray("embers", contact, 1.0 + 0.5 * power)
	hazards.wave(contact, 5.0 + 4.0 * power)
	sfx.play("heavy")
	ink(contact, 5 + int(3.0 * power))


func ground_slam(at: Vector3, way: Vector3, power: float) -> void:
	freeze = maxi(freeze, 7 + int(6.0 * power))
	ink(at, 5 + int(3.0 * power))
	_camera.zoom = minf(_camera.zoom, -3.0 - 3.0 * power)
	for turn: float in [-0.9, 0.0, 0.9]:
		hazards.fissure(at, way.rotated(Vector3.UP, turn), power)
	jolt(0.35 + 0.3 * power, Vector3.DOWN * (0.5 + power))
	hazards.crater(at, 2.0 + 2.4 * power, Build.GASH)
	hazards.spray("dust_ring", at, 0.8 + 0.9 * power)
	hazards.spray("debris", at, 0.6 + 0.5 * power)
	hazards.wave(at + Vector3.UP * 0.3, 3.0 + 3.5 * power, Color("ff8a9a"))
	street.crush(at, 1.6 + power)
	sfx.play("ground")


func charged(at: Vector3) -> void:
	jolt(0.18)
	hazards.flash(at, 5.0, Color("ff8a9a"))
	hazards.wave(player.position + Vector3.UP * 0.4, 3.2, Color("ff5a70"))
	hazards.spray("embers", at, 0.6, Color("ff6a80"))
	sfx.play("charged")


func glint(at: Vector3) -> void:
	hazards.flash(at, 11.0, Color("ffe9b0"), Hazards.STAR, 12)
	hazards.flash(at, 7.0, Build.DANGER, Hazards.FLARE, 14)
	jolt(0.1)
	sfx.play("glint")


func shoot(from: Vector3, to: Vector3) -> void:
	hazards.bullet(from, to)
	hazards.flash(from, 2.6, Color("ffd9a0"), Hazards.FLARE, 4)
	hazards.spray("step_dust", from, 0.6)
	hazards.spray("casing", from, 1.0, Color.WHITE, Vector3.UP + player.facing.cross(Vector3.UP))
	jolt(0.14, Build.flat(from - to).normalized() * 0.3)
	sfx.play("shot")


func bullet_hit(from: Vector3, to: Vector3) -> bool:
	if arena.shot(from, to):
		hazards.spray("sparks", to, 0.6, Color("ffd9a0"), from - to)
		return true
	for target in titan.targets():
		if near_line(target.pos, from, to, target.radius):
			titan.take(target.part, BULLET_DAMAGE, BULLET_PUSH, false)
			hazards.spray("sparks", to, 0.6, Color("ffd9a0"), from - to)
			hazards.flash(to, 2.6)
			return true
	return false


func jolt(power: float, way := Vector3.ZERO) -> void:
	_camera.jolt(power, way)


func ink(at: Vector3, frames: int) -> void:
	if not full_effects or _clock - _ink_last < INK_GAP:
		return
	_ink_last = _clock
	_ink_left = frames
	var spot := _camera.unproject_position(at) / Vector2(get_viewport().get_visible_rect().size)
	_ink.material.set_shader_parameter("center", spot)
	_ink.material.set_shader_parameter("seed", randf())
	_ink.material.set_shader_parameter("inverted", frames > 3)
	_ink.material.set_shader_parameter("aspect", get_viewport().get_visible_rect().size.aspect())


func crash(at: Vector3, radius: float, title: String, power: float, fire := true) -> void:
	jolt(power, Vector3.DOWN * power * 1.6)
	hazards.crater(at, radius)
	hazards.spray("dust_ring", at, radius * 0.45)
	hazards.spray("plume", at, radius * 0.27)
	hazards.spray("debris", at, radius * 0.26)
	hazards.spray("embers", at, radius * 0.27)
	hazards.rocks(at, int(radius * 1.6), 0.3, 1.0)
	hazards.wave(at + Vector3.UP * 0.4, radius * 1.9)
	sfx.play("slam")
	hit_circle(at, radius, title, fire)
	if player.position.distance_to(at) < radius * 2.2:
		freeze = maxi(freeze, 3)


func landing(at: Vector3, radius: float, title: String) -> void:
	crash(at, radius, title, 1.0)
	hazards.spray("dust_ring", at, radius * 0.75)
	hazards.rocks(at, 12, 0.45, 1.5)
	sfx.play("land")
	_camera.zoom = 3.5
	freeze = maxi(freeze, 5)
	ink(at, 3)
	if title != "":
		hazards.ring(at)


func tear(at: Vector3) -> void:
	jolt(0.45)
	hazards.rocks(at, 12, 0.3, 1.2)
	hazards.spray("drag_dust", at, 2.2)
	hazards.spray("debris", at, 0.7)
	sfx.play("crumble")
	sfx.play("rock")


func ankle_struck(at: Vector3, power: float) -> void:
	freeze = maxi(freeze, 12)
	hit_shake = 0.5
	jolt(0.9)
	_camera.zoom = -6.0
	hazards.rocks(at, 14, 0.4, 1.2)
	hazards.spray("chips", at, 1.8, Titan.BRONZE)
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
	hazards.spray("dust_ring", at, 1.1)
	hazards.spray("debris", at, 0.4)
	sfx.play("step")
	if ankle and titan.bleed > 0:
		hazards.crater(at, 1.9, Build.MOLTEN)
		hazards.spray("ichor", at, 0.8)
	if hazards.crush(at, 2.2) and ankle:
		titan.graze(0.0)
	hit_point(at, 2.3 + Player.RADIUS, "Trampled")
	street.crush(at, 2.2)
	arena.shake(at, 1.2)
	arena.burst(at, 1.4)


func ignite(at: Vector3) -> void:
	jolt(0.6, Vector3.BACK * 0.8)
	_camera.zoom = 2.5
	hazards.flash(at, 15.0, Build.DANGER, Hazards.FLARE, 10)
	hazards.spray("bloom", at, 1.1, Build.DANGER)


func scorch(at: Vector3) -> void:
	jolt(0.16)
	hazards.spray("sparks", at, 1.5, Build.DANGER)
	hazards.rocks(at, 1, 0.3, 0.7)
	street.crush(at, 1.6)
	hit_point(at, Titan.RAKE_HALF + Player.RADIUS, "Furnace beam")


func beam_blocked(at: Vector3) -> bool:
	if arena.shake(at, 1.2) or arena.light_near(at, 1.2):
		return true
	return hazards.crush(at, 1.4)


func erupt(at: Vector3) -> void:
	jolt(0.32, Vector3.DOWN * 0.5)
	hazards.spray("plume", at, 0.75)
	hazards.spray("embers", at, 1.1)
	hazards.spray("ichor", at, 1.0)
	hazards.rocks(at, 3, 0.34, 0.9)
	hazards.flash(at + Vector3.UP, 5.0, Build.DANGER, Hazards.FLARE, 8)
	sfx.play("erupt")
	hit_circle(at, 1.7, "Molten trench")


func roar(at: Vector3) -> void:
	sfx.play("roar")
	jolt(0.8)
	_camera.zoom = -5.0
	for size: float in [14.0, 24.0]:
		hazards.wave(at, size)
	hazards.spray("dust_ring", titan.center(), 3.2)


func felled(at: Vector3) -> void:
	freeze = maxi(freeze, 10)
	jolt(0.9, Vector3.DOWN)
	_camera.zoom = -5.0
	hazards.spray("dust_ring", at, 2.6)
	hazards.spray("plume", at, 1.4)
	sfx.play("land")
	ink(at, 3)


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
	_burst(at, Titan.BRONZE)
	hazards.rocks(at, 18, 0.42, 1.3, Titan.BRONZE)
	hazards.spray("chips", at, 2.4, Titan.BRONZE)
	hazards.spray("embers", at, 2.2)
	sfx.play("shatter")


func surge(at: Vector3) -> void:
	hazards.spray("bloom", at, 1.6, Build.ICHOR)
	hazards.flash(at, 16.0, Build.ICHOR, Hazards.FLARE, 16)
	hazards.wave(at, 34.0, Build.ICHOR)
	freeze = maxi(freeze, 8)
	ink(at, 5)
	sfx.play("land")
	sfx.music(true, 1.14)


func last_stand(at: Vector3) -> void:
	_burst(at, Build.ACT)
	_camera.shot = cinema.aim
	var mark := Build.flat(at) + MARK
	arena.clear_path(Build.flat(at), mark + MARK * 0.7)
	sfx.play("shatter")
	sfx.play("last")
	sfx.music(false)


func slain(at: Vector3) -> void:
	freeze = 30
	hit_shake = 0.5
	_camera.cut(cinema.drain)
	jolt(1.0)
	ink(at, 9)
	hazards.spray("bloom", at, 2.0, Build.ICHOR)
	hazards.flash(at, 14.0, Build.ICHOR, Hazards.FLARE, 20)
	hazards.crater(at, 8.0, Build.MOLTEN)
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


func _hurt(from: Vector3, title: String) -> bool:
	if titan.health <= 0.0 or not player.hurt(from):
		return false
	cause = title
	if player.state == Player.State.DEAD:
		_die()
		return true
	freeze = maxi(freeze, 11)
	jolt(0.85, Build.flat(player.position - from).normalized() * 1.4)
	hazards.spray("bloom", player.position + Vector3.UP * 1.4, 0.45, Color("ff3a58"))
	hazards.spray("scarves", player.position + Vector3.UP, 1.4)
	sfx.play("hurt")
	ink(player.position + Vector3.UP * 1.4, 3)
	return true


func _die() -> void:
	freeze = 0
	hazards.clear_all()
	_camera.cut(cinema.death)
	jolt(1.0)
	ink(player.position + Vector3.UP * 1.5, 9)
	hazards.spray("bloom", player.position + Vector3.UP * 1.4, 1.0, Color("ff3a58"))
	hazards.spray("scarves", player.position + Vector3.UP, 2.6)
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


func wreck(at: Vector3, node: Node3D, radius: float, title: String) -> void:
	hazards.toss(node, Vector3(randf_range(-0.1, 0.1), 0.62, -0.1), Vector3(0.16, 0.05, 0.11))
	crash(at, radius, title, 0.9)
	hazards.spray("bloom", at + Vector3.UP, 1.4, Build.DANGER)
	hazards.spray("meteor", at + Vector3.UP, 2.6)
	hazards.spray("embers", at + Vector3.UP, 2.0)
	hazards.flash(at + Vector3.UP * 1.5, 19.0, Build.DANGER, Hazards.FLARE, 12)
	sfx.play("wreck")
	for target in titan.targets():
		if target.part != "body" and target.pos.distance_to(at) < radius + target.radius:
			titan.take(target.part, 60.0, 35.0, false)
			titan.numb(target.part)


func column_falls(from: Vector3, way: Vector3, tall: float) -> void:
	for i in 3:
		crash(from + way * (2.4 + 3.4 * i), 2.0, "Falling column", 0.6)
		hazards.rocks(from + way * (2.4 + 3.4 * i), 5, 0.3, 1.1)
	sfx.play("erupt")
	for target in titan.targets():
		if target.part != "body" and target.pos.y < 6.0 and near_line(Build.flat(target.pos), from, from + way * tall, target.radius + 1.6):
			titan.take(target.part, 70.0, 55.0, false)
			freeze = maxi(freeze, 12)
			ink(target.pos, 4)


func splash(at: Vector3, radius: float) -> void:
	crash(at, radius, "Water tower", 0.9, false)
	for i in 6:
		hazards.spray("water", at + Vector3(cos(i * 1.05), 0.4, sin(i * 1.05)) * 3.0, 1.7, Color.WHITE, Vector3(cos(i * 1.05), 1.4, sin(i * 1.05)))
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
	titan.position = Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)) * hit_shake if full_effects else Vector3.ZERO
	if full_effects:
		player.rattle(hit_shake * 0.2)


func _tick_ink() -> void:
	_ink_left = maxi(_ink_left - 1, 0)
	if _ink:
		_ink.visible = _ink_left > 0
		if _ink_left == 3:
			_ink.material.set_shader_parameter("inverted", false)


func _read_input() -> Dictionary:
	var move := Input.get_vector("left", "right", "up", "down")
	return {
		move = move, aim = _pad_aim(move) if on_gamepad else _mouse_aim(),
		roll = Input.is_action_just_pressed("roll"), melee = Input.is_action_just_pressed("melee"),
		melee_held = Input.is_action_pressed("melee"), shoot = Input.is_action_just_pressed("shoot"),
		shoot_held = Input.is_action_pressed("shoot"),
		pause = Input.is_action_just_pressed("pause"), effects = Input.is_action_just_pressed("effects"),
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
	for target: Dictionary in titan.targets() + arena.towers.map(func(t: Dictionary) -> Dictionary: return {pos = t.pos, radius = Arena.TOWER_SIZE}):
		var hit := Geometry3D.segment_intersects_sphere(from, from + way * 140.0, target.pos, target.radius)
		if hit.size() > 0 and from.distance_to(hit[0]) < nearest:
			nearest = from.distance_to(hit[0])
			aim = target.pos
	return aim


func _pad_aim(move: Vector2) -> Vector3:
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	var way := player.facing
	if stick.length() > 0.35:
		way = Vector3(stick.x, 0, stick.y).normalized()
	elif move.length() > 0.35:
		way = Vector3(move.x, 0, move.y).normalized()
	var aim := player.position + way * 10.0 + Vector3.UP * 1.2
	var closest := 0.85
	for target in titan.targets():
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
