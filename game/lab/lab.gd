extends CanvasLayer

const Acts = preload("res://lab/acts.gd")
const View = preload("res://lab/view.gd")
const Marks = preload("res://lab/marks.gd")
const Dock = preload("res://lab/panel.gd")
const Hud = preload("res://hud.gd")
const Bot = preload("res://tests/bot.gd")
const SEED := 11
const SHARES := [1.0, 0.49, 0.24]
const REACH := 900
const QUIET := 45
const CURTAIN := 200
const LONGEST := 1800
const LIVE := ["play", "bot"]
const ONCE := ["intro", "roar", "despair", "death"]
const HINT := 3000

var main: Node3D
var acts := Acts.new()
var view := View.new()
var marks := Marks.new()
var dock := Dock.new()
var active := false
var attack := ""
var who := "still"
var roams := false
var endless := true
var loop := true
var paused := false
var speed := 1.0
var music := false
var shown := {boss = true, hero = true, arena = true, effects = true, hud = false}
var at := 0
var beats: Array[Dictionary] = []
var hits := {}
var want := -1
var broken: Array = []
var hint := Label.new()

var _bot: RefCounted
var _first := {}
var _quiet := 0
var _over_now := false
var _roamed := false
var _grows := false
var _hid := 0
var _deeds := []
var _owed := 0.0
var _held := {}


func _ready() -> void:
	layer = 10
	acts.main = main
	view.main = main
	marks.main = main
	dock.lab = self
	main.add_child.call_deferred(view)
	add_child(marks)
	add_child(dock)
	add_child(hint)
	hint.position = Vector2(24, 20)
	hint.text = "H  show the panels"
	hint.add_theme_font_override("font", Dock.STRONG)
	hint.add_theme_font_size_override("font_size", 24)
	hint.add_theme_constant_override("outline_size", 8)
	visible = false
	var asked := OS.get_cmdline_user_args()
	if "lab" in asked:
		_asked.call_deferred(asked.slice(asked.find("lab") + 1))


func _asked(words: PackedStringArray) -> void:
	open()
	if words.size() > 0:
		travel(main.stage_of(words[0].to_lower()))
	if words.size() > 1:
		pick(words[1].to_lower())


func open() -> void:
	active = true
	visible = true
	main.manual = true
	main.tracing = true
	main.warded = false
	dock.visible = true
	broken = []
	attack = ""
	who = "still"
	roams = false
	view.use("game")
	dock.refresh()
	run()


func close() -> void:
	active = false
	visible = false
	paused = false
	speed = 1.0
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	view.use("game")
	for key: String in shown:
		shown[key] = true
	_show()
	shown.hud = false
	main.manual = false
	main.tracing = false
	main.areas.clear()
	main.sfx.music(false)
	main._present(main.STAGES.find(main.stage))


func travel(index: int) -> void:
	main.travel(index)
	attack = ""
	broken = []
	if not who in LIVE:
		who = "still"
	if view.mode != "game":
		view.use("boss" if view.mode == "spot" else view.mode)
	dock.refresh()
	run()


func pick(id: String) -> void:
	var row := acts.entry(id)
	if row.is_empty():
		return
	attack = id
	acts.level = clampi(acts.level, row[3].x, row[3].y)
	for part: String in acts.mend(id, broken):
		broken.erase(part)
		dock.tell("%s: whole again, this attack needs it" % part)
	if not who in LIVE:
		who = "still"
		if view.mode in ["hero", "spot"]:
			view.use("game")
	run()


func perform(id: String) -> void:
	who = id
	if Acts.HERO.has(id):
		attack = ""
		roams = false
		if view.mode != "hero":
			view.use("hero")
	run()


func reach(level: int) -> void:
	acts.level = level
	var row := acts.entry(attack)
	if row and clampi(level, row[3].x, row[3].y) != level:
		attack = ""
	run()


func show_only(key: String) -> void:
	shown[key] = not shown[key]
	if key == "arena":
		run()
	elif key == "hud" and shown.hud:
		dock.tell("Press H to see the whole fight display")


func turn(side: int) -> void:
	acts.side = side
	run()


func let(loose: bool) -> void:
	roams = loose
	if loose:
		attack = ""
	_fork()


func guard(on: bool) -> void:
	endless = on
	_fork()


func smash(part: Array) -> void:
	if part[1] in broken:
		broken.erase(part[1])
		run()
	else:
		broken.append(part[1])
		deed(["break", part[0], part[2] if part.size() > 2 else 0])


func deed(order: Array) -> void:
	_quiet = 0
	_fork()
	_deeds.append(order)
	paused = false


func nudge(steps: int) -> void:
	paused = true
	if steps < 0 and not can_rewind():
		return
	_grows = true
	want = clampi((want if want >= 0 else at) + steps, 0, 1 << 30)


func seek(to: int) -> void:
	paused = true
	_grows = false
	want = to


func length() -> int:
	return maxi(beats.size(), at)


func can_rewind() -> bool:
	return at <= beats.size()


func run() -> void:
	beats.clear()
	hits.clear()
	_deeds.clear()
	_first = {attack = attack, roams = roams, broken = broken.duplicate()}
	want = -1
	paused = false
	_bot = Bot.new()
	_bot.rng.seed = SEED
	_mute(true)
	_fresh()
	_mute(false)
	_tidy()


func _fork() -> void:
	if not can_rewind():
		return
	beats.resize(at)
	for key: int in hits.keys():
		if key >= at:
			hits.erase(key)


func _fresh() -> void:
	var row := acts.entry(_first.attack)
	var spot: Vector3 = row[2] if row else Vector3(-5, 0, 9) if Acts.HERO.has(who) else Vector3(3, 0, 10)
	seed(SEED)
	at = 0
	_quiet = 0
	_over_now = false
	_roamed = false
	marks.forget()
	acts.share = 1.0
	main._clock = 0
	acts.calm_street()
	main.restart(SEED)
	if not shown.arena:
		acts.empty()
	main.player.position = spot
	if _first.attack == "intro":
		main.player.position = Vector3(0, 0, 8)
		main.phase = main.Phase.START
		main._camera.title = 1.0
		main.titan._pause = 20
		for i in 20:
			main.step(Bot.idle())
		return
	main._camera.title = 0.0
	main.titan._last = "roar"
	main.titan._enraged = acts.level == 2 and not "walls" in main.arena
	for stage in range(2 if main.titan._enraged else 1, acts.level + 1):
		_reach(stage)
	acts.wound(_first.broken, _settle.bind(spot))
	acts.settle(_settle.bind(spot))
	if not shown.arena:
		acts.empty()
	for i in 60:
		_settle(spot)
	if "walls" in main.arena:
		main.arena._clock = 0
	main.player.safe = 0
	main.player.ills.clear()
	main.player.facing = Vector3.BACK if Acts.HERO.has(who) else Vector3.FORWARD
	main.areas.clear()
	marks.forget()


func _reach(stage: int) -> void:
	acts.share = SHARES[stage]
	main.titan.health = main.titan.MAX_HEALTH * acts.share
	main.titan._pause = 0
	for i in REACH:
		acts.hold(true)
		main.player.safe = 2
		main.step(Bot.idle())
		_lock()
		if (main.titan._enraged if stage == 1 else main.titan._dire) and not main.titan._attack.is_valid():
			break
	main._camera.reset()


func _settle(spot: Vector3) -> void:
	acts.hold()
	main.player.position = spot
	main.player.safe = 2
	main.step(Bot.idle())
	_lock()


func _lock() -> void:
	if main.titan.health > 0.0:
		main.titan.health = main.titan.MAX_HEALTH * acts.share
	if main.player.health > 0:
		main.player.health = main.Player.MAX_HEALTH
		main.player.ammo = main.Player.MAX_AMMO


func _advance() -> void:
	if at < beats.size() and _deeds:
		_fork()
	var fresh := at >= beats.size()
	var beat := {input = _live() if who in LIVE else {}, deeds = _deeds.duplicate(), roams = roams, endless = endless} if fresh else beats[at]
	if fresh:
		_deeds.clear()
		if at == beats.size() and at < LONGEST:
			beats.append(beat)
	seed(SEED + at)
	if not beat.roams:
		acts.hold()
	elif not _roamed:
		acts.release()
	_roamed = beat.roams
	if not shown.arena:
		acts.empty()
	if at == 0:
		acts.start(_first.attack)
	for order: Array in beat.deeds:
		acts.act(order)
		if fresh and acts.spot != Vector3.INF and who != "play" and not view.mode in ["map", "fly"]:
			view.visit(acts.spot)
	var before: int = main.player.health
	var input: Dictionary = beat.input if beat.input else acts.hero(who, at)
	input.roll = input.roll and main.phase == main.Phase.FIGHT
	main.step(input)
	marks.note(main.areas)
	if main.player.health < before:
		hits[at] = main.cause
	if beat.endless:
		_lock()
	if view.mode != "game":
		main._ink_left = 0
	at += 1
	_quiet = 0 if acts.busy() and main.phase == main.Phase.FIGHT else _quiet + 1


func _over() -> bool:
	if main.phase in [main.Phase.LOST, main.Phase.WON]:
		return _quiet > CURTAIN
	if Acts.HERO.has(who):
		return who != "death" and at >= Acts.HERO[who][1]
	return attack != "" and not roams and _quiet > QUIET


func _finish() -> void:
	var fights: bool = who in LIVE and main.phase == main.Phase.FIGHT
	if not loop:
		paused = not fights
	elif fights and not attack in ONCE:
		_quiet = 0
		if at >= beats.size():
			_deeds.append(["start", attack])
	elif who in LIVE:
		run()
	else:
		replay()


func _live() -> Dictionary:
	if who == "bot":
		return _bot.think(main)
	var input: Dictionary = main._read_input()
	input.merge({pause = false, effects = false, ward = false, pick = 0}, true)
	if view.mode == "game":
		if get_viewport().gui_get_hovered_control():
			input.merge({melee = false, melee_held = false, shoot = false, shoot_held = false}, true)
		return input
	for pair: Array in [["melee", KEY_J], ["shoot", KEY_K]]:
		var down := Input.is_physical_key_pressed(pair[1])
		input[pair[0]] = down and not _held.get(pair[0], false)
		input[pair[0] + "_held"] = down
		_held[pair[0]] = down
	input.move = Vector2.ZERO if view.mode == "fly" else input.move.rotated(-view.angle.x)
	input.aim = main._pad_aim(input.move)
	return input


func _physics_process(_delta: float) -> void:
	if not active:
		return
	if want >= 0:
		_travel_to(want)
	elif not paused:
		_advance()
		var was := _over_now
		_over_now = _over()
		if _over_now and not was:
			_finish()


func _travel_to(to: int) -> void:
	want = -1
	if to == at + 1:
		_advance()
		_owed += 1.0 / 60.0
		return
	if not _grows:
		to = mini(to, beats.size())
	_mute(true)
	if to < at:
		_fresh()
	while at < to:
		_advance()
	_mute(false)
	_tidy()


func _mute(on: bool) -> void:
	if not on:
		for title: String in main.sfx._players:
			main.sfx.stop(title)
	AudioServer.set_bus_mute(0, on)


func _tidy() -> void:
	for item: Dictionary in main.hazards._items:
		if item.kind == "spray" and is_instance_valid(item.node):
			item.node.request_particles_process(item.t / 60.0)
	main.reset_physics_interpolation()
	_owed += 1.0 / 60.0


func _process(_delta: float) -> void:
	if not active:
		return
	hint.visible = not dock.visible and Time.get_ticks_msec() - _hid < HINT
	view.framed = dock.visible
	Engine.time_scale = speed if not paused else clampf(_owed * Engine.get_frames_per_second(), 0.0, 1.0)
	Engine.physics_ticks_per_second = 60 if paused else roundi(60.0 * speed)
	_owed = 0.0
	_show()
	if main.sfx._music.playing != music:
		main.sfx.music(music)


func _show() -> void:
	main.titan.visible = shown.boss
	main.arena.visible = shown.arena
	main.hazards.visible = shown.effects
	main.player.visible = shown.hero and main.phase != main.Phase.START
	for node: Node in main.get_children():
		if node is Hud:
			node.visible = shown.hud


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	var key: Key = event.physical_keycode
	if key in [KEY_L, KEY_F1] and not event.echo:
		if active:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
	if not active:
		return
	match key:
		KEY_PERIOD:
			nudge(1)
		KEY_COMMA:
			nudge(-1)
	if event.echo:
		return
	match key:
		KEY_P:
			paused = not paused
		KEY_R:
			replay()
		KEY_H:
			hide_panels(dock.visible)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7:
			view.use(View.MODES.keys()[key - KEY_1])


func replay() -> void:
	paused = false
	if can_rewind():
		want = 0
	else:
		run()


func hide_panels(on: bool) -> void:
	dock.visible = not on
	_hid = Time.get_ticks_msec()


func photo() -> void:
	var was := dock.visible
	dock.visible = false
	hint.modulate.a = 0.0
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://").path_join("../.work/lab").simplify_path()
	DirAccess.make_dir_recursive_absolute(folder)
	var file := "%s/%s_%s_phase%d_f%03d_%s_%s.png" % [folder, main.stage.title.to_lower(), attack if attack else who, acts.level + 1, at, view.mode, Time.get_time_string_from_system().replace(":", "")]
	get_viewport().get_texture().get_image().save_png(file)
	dock.visible = was
	hint.modulate.a = 1.0
	DisplayServer.clipboard_set(file)
	dock.tell("Saved, path copied: " + file)
