extends SceneTree

const Bot = preload("res://tests/bot.gd")
const Build = preload("res://build.gd")
const SIDE := Vector3(-5.4, 1.4, 1.8)
const FRONT := Vector3(-2.6, 1.6, 5.2)
const BACK := Vector3(2.6, 3.4, -5.4)
const SLOW := 0.25
const ACTS := [
	["idle", "Ready stance", FRONT, 110], ["run", "Run, turn, stop", SIDE, 190], ["roll", "Roll into the run", SIDE, 100], ["halt", "Roll into the ready stance", SIDE, 100],
	["combo", "Three-hit combo", SIDE, 105], ["combo", "Three-hit combo", FRONT, 105], ["heavy", "Charge and heavy strike", SIDE, 150],
	["gun", "Aim and shoot", FRONT, 80], ["rungun", "Run and shoot", SIDE, 110], ["hurt", "Hit", FRONT, 60],
]

var main: Node3D
var eye := Camera3D.new()
var words := Label.new()


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	eye.fov = 34.0
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	main.add_child(eye)
	words.add_theme_font_override("font", preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf"))
	words.add_theme_font_size_override("font_size", 40)
	words.add_theme_constant_override("outline_size", 12)
	words.add_theme_color_override("font_outline_color", Color("0e0b1a"))
	words.position = Vector2(48, 190)
	main.add_child(words)
	var only := OS.get_environment("ONLY").split(" ", false)
	for act: Array in ACTS.filter(func(a: Array) -> bool: return only.is_empty() or a[0] in only):
		for pace: float in [1.0, SLOW]:
			await _close(act[0], act[1], act[2], act[3], pace)
	for stage in 2 if only.is_empty() else 0:
		main.travel(stage)
		for near: bool in [false, true]:
			await _fight(near)
		await _duel()
	quit()


func _fresh(close: bool, at: Vector3) -> void:
	main.restart(11)
	main._camera.title = 0.0
	main.titan._last = "rake"
	main.titan._pause = 1 << 30
	main.player.position = at
	_cast(not close)
	if close:
		eye.make_current()
	else:
		main._camera.make_current()


func _cast(shown: bool) -> void:
	main.titan.visible = shown
	main.arena.visible = shown


func _pace(speed: float) -> void:
	Engine.time_scale = speed
	Engine.physics_ticks_per_second = roundi(60.0 * speed)


func _hud(shown: bool) -> void:
	for node: Node in main.get_children():
		if node is Control and node != words and node.get_script():
			node.visible = shown


func _step(input: Dictionary) -> void:
	main.on_gamepad = true
	main.step(input)
	main.player.health = 5
	main.player.visible = main.player.visible or eye.current
	await physics_frame


func _close(title: String, label: String, view: Vector3, frames: int, pace: float) -> void:
	words.text = label + ("" if pace == 1.0 else ", slow motion")
	var aside := title in ["run", "rungun"]
	_fresh(true, Vector3(-9, 0, 9) if aside else Vector3(0, 0, -10 if title in ["roll", "halt"] else -2))
	_hud(false)
	main.player.facing = Vector3.RIGHT if aside else Vector3.BACK
	for i in 40:
		main.step(Bot.idle())
	var way: Vector3 = main.player.facing
	var turn := Basis(Vector3.UP, atan2(way.x, way.z))
	var spot: Vector3 = main.player.position + Vector3.UP * 1.2
	_pace(pace)
	for i in frames if pace == 1.0 else mini(frames, 100):
		var input := Bot.idle()
		input.aim = main.player.position + way * 30.0
		match title:
			"run":
				input.move = Vector2.RIGHT if i < 60 else Vector2(0.2, 1) if i < 85 else Vector2.LEFT if i < 140 else Vector2.ZERO
			"roll", "halt":
				input.move = Vector2.DOWN if i < (90 if title == "roll" else 40) else Vector2.ZERO
				input.roll = i == 25
			"combo":
				input.melee = i % 5 == 1 and i < 24
			"heavy":
				input.melee = i == 2
				input.melee_held = i >= 2 and i < (84 if pace == 1.0 else 40)
			"gun", "rungun":
				input.move = Vector2.RIGHT if title == "rungun" else Vector2.ZERO
				input.aim = main.player.position + (Vector3(18, 3, 9) if title == "rungun" else Vector3(0, 3, 24))
				input.shoot = i % 26 == 10
				main.player.ammo = 6
		if title == "hurt" and i == 10:
			main.player.safe = 0
			main.hit_point(main.player.position + way, 3.0, "test")
		main.player._mark.scale = Vector3.ONE * 0.001
		await _step(input)
		_pace(pace)
		spot = spot.lerp(main.player.position * Vector3(1, 0.5, 1) + Vector3.UP * 1.2, 0.2)
		eye.look_at_from_position(spot + turn * view, spot)
	_pace(1.0)


func _fight(near: bool) -> void:
	words.text = main.stage.title + (", close camera" if near else "")
	_fresh(near, Vector3(2, 0, 5))
	_cast(true)
	_hud(not near)
	main.titan._pause = 40
	var bot := Bot.new()
	bot.rng.seed = 3 if near else 5
	var spot: Vector3 = main.player.position
	for i in 900:
		await _step(bot.think(main))
		if near:
			spot = spot.lerp(main.player.position, 0.14)
			_chase(spot)


func _chase(spot: Vector3) -> void:
	var way := Build.flat(main.titan.center() - spot).normalized()
	eye.look_at_from_position(spot - way * 6.6 + way.cross(Vector3.UP) * 2.6 + Vector3.UP * 3.2, spot + way * 2.0 + Vector3.UP * 1.7)


func _duel() -> void:
	_fresh(true, Vector3(4, 0, 9))
	_cast(true)
	_hud(false)
	if "heads" in main.titan:
		main.titan._solo_gap = 1 << 30
	for i in 60:
		main.step(Bot.idle())
	main.titan.take("body", 0.0, 400.0, false)
	for i in 70:
		main.step(Bot.idle())
	var spot: Vector3 = main.player.position
	for i in 330:
		var goal: Dictionary = main.titan.targets().filter(func(t: Dictionary) -> bool: return t.pos.y - t.radius < 2.6).front()
		var slow := i > 185 and i < 235
		words.text = "%s, run, combo and full charge%s" % [main.stage.title, ", slow motion" if slow else ""]
		var gap := Build.flat(goal.pos - main.player.position)
		var input := Bot.idle()
		input.aim = goal.pos
		if gap.length() > goal.radius + 3.0 and i < 70:
			input.move = Vector2(gap.x, gap.z).normalized()
		input.melee = i in [70, 76, 82, 88, 94] or i == 135
		input.melee_held = i >= 135 and i < 188
		main.titan.kneel = maxi(main.titan.kneel, 60) if i < 180 else main.titan.kneel
		await _step(input)
		_pace(SLOW if slow else 1.0)
		spot = spot.lerp(main.player.position, 0.14)
		_chase(spot)
	_pace(1.0)
