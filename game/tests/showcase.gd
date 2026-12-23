extends SceneTree

const Bot = preload("res://tests/bot.gd")
const Build = preload("res://build.gd")
const SIDE := Vector3(-5.6, 1.5, 1.6)
const FRONT := Vector3(-3.4, 1.7, 5.0)

var main: Node3D
var eye := Camera3D.new()
var words := Label.new()


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	eye.fov = 36.0
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	main.add_child(eye)
	words.add_theme_font_override("font", preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf"))
	words.add_theme_font_size_override("font_size", 40)
	words.add_theme_constant_override("outline_size", 12)
	words.add_theme_color_override("font_outline_color", Color("0e0b1a"))
	words.position = Vector2(48, 190)
	main.add_child(words)
	for title: String in ["idle", "run", "roll", "combo", "combo_front", "heavy", "gun"]:
		await _close(title)
	for title: String in ["fight", "column", "tanker", "tower"]:
		await _talos(title)
	for title: String in ["heads", "chimney", "seal", "pole"]:
		await _hydra(title)
	quit()


func _fresh(at: Vector3, close: bool) -> void:
	main.restart(11)
	main._camera.title = 0.0
	main.titan._last = "rake"
	main.titan._pause = 1 << 30
	main.player.position = at
	main.titan.visible = not close
	main.arena.visible = not close
	for node: Node in main.get_children():
		if node is Control and node != words and node.get_script():
			node.visible = not close
	if close:
		eye.make_current()
	else:
		main._camera.make_current()


func _step(input: Dictionary) -> void:
	main.step(input)
	main.player.health = 5
	await physics_frame


func _close(title: String) -> void:
	words.text = {idle = "Idle", run = "Run, turn, stop", roll = "Roll", combo = "Three-hit combo", combo_front = "Three-hit combo, front", heavy = "Charge, burning blade, heavy strike", gun = "Pistol, standing and running"}[title]
	_fresh(Vector3(-8, 0, 9) if title in ["run", "gun"] else Vector3(0, 0, -12 if title == "roll" else -2), true)
	main.player.facing = Vector3.RIGHT if title in ["run", "gun"] else Vector3.BACK
	for i in 40:
		main.step(Bot.idle())
	var way: Vector3 = main.player.facing
	var turn := Basis(Vector3.UP, atan2(way.x, way.z))
	var view := FRONT if title in ["idle", "combo_front"] else SIDE
	var spot: Vector3 = main.player.position + Vector3.UP * 1.2
	for i in {idle = 110, run = 190, roll = 130, combo = 190, combo_front = 190, heavy = 150, gun = 190}[title]:
		var input := Bot.idle()
		input.aim = main.player.position + way * 30.0
		match title:
			"run":
				input.move = Vector2.RIGHT if i < 70 else Vector2(0.2, 1) if i < 95 else Vector2.LEFT if i < 150 else Vector2.ZERO
			"roll":
				input.move = Vector2.DOWN if i < 95 else Vector2.ZERO
				input.roll = i in [30, 72]
			"combo", "combo_front":
				input.melee = i % 5 == 1 and i % 95 < 44
			"heavy":
				input.melee = i == 5
				input.melee_held = i >= 5 and i < 84
			"gun":
				input.move = Vector2.RIGHT if i > 75 else Vector2.ZERO
				input.aim = main.player.position + Vector3(24, 3, 5 if i > 75 else 0)
				input.shoot = i % 26 == 10
				main.player.ammo = 6
		main.player._mark.scale = Vector3.ONE * 0.001
		await _step(input)
		spot = spot.lerp(main.player.position * Vector3(1, 0.5, 1) + Vector3.UP * 1.2, 0.2)
		eye.look_at_from_position(spot + turn * view, spot)


func _talos(title: String) -> void:
	words.text = {fight = "", column = "His sweep hits a column", tanker = "A struck tanker flies to his foot", tower = "A shot brings the water tower down on him"}[title]
	_fresh({fight = Vector3(2, 0, 4), column = Vector3(8, 0, 4), tanker = Vector3(-6, 0, 10), tower = Vector3(6, 0, 6)}[title], false)
	var bot := Bot.new()
	bot.rng.seed = 3
	if title == "fight":
		main.titan._pause = 30
	for i in 90 if title != "fight" else 0:
		main.step(Bot.idle())
	if title == "column":
		main.titan._attack = main.titan._sweep.bind(main.titan.hands[1])
		main.titan._t = 0
	var truck: Dictionary = main.arena.cars.filter(func(c: Dictionary) -> bool: return c.kind == "tanker")[0]
	if title == "tanker":
		truck.pos = Vector3(-6, 0, 5)
		truck.node.position = truck.pos
	for i in {fight = 720, column = 220, tanker = 200, tower = 230}[title]:
		var input := Bot.idle()
		input.aim = main.titan.feet[0].pos
		match title:
			"fight":
				input = bot.think(main)
			"tanker":
				input.melee = i == 30
				input.aim = truck.pos
			"tower":
				input.shoot = i == 30
				input.aim = main.arena.towers[0].pos if main.arena.towers.size() == 4 else main.titan.center()
		await _step(input)


func _hydra(title: String) -> void:
	words.text = {heads = "Each head attacks on its own timer", chimney = "A bite into a chimney stuns the head", seal = "Cut a head, then burn the stump with a full charge", pole = "A power pole in the pond stuns all of her"}[title]
	if main.stage.title != "Hydra":
		main.travel(1)
	_fresh(Vector3(0, 0, 6), false)
	var hydra: Node3D = main.titan
	hydra._solo_gap = 1 << 30
	for i in 60:
		main.step(Bot.idle())
	var bot := Bot.new()
	bot.rng.seed = 5
	var stump: Node3D = hydra.heads[3]
	if title == "heads":
		hydra._pause = 100
		hydra._solo_gap = 0
	elif title == "chimney":
		main.arena.clear_path(Vector3(-20, 0, 12), Vector3(20, 0, 12))
		main.player.position = main.arena.columns.filter(func(c: Dictionary) -> bool: return c.kind == "chimney")[1].pos + Vector3(0, 0, 3.4)
		hydra._begin(hydra.heads[4], hydra._strike)
	elif title == "seal":
		main.player.position = Vector3(6, 0, 7)
		hydra._begin(stump, hydra._strike)
	elif title == "pole":
		main.player.position = Vector3(16, 0, 6)
	for i in {heads = 900, chimney = 180, seal = 330, pole = 240}[title]:
		var input := Bot.idle()
		input.aim = stump.pos
		match title:
			"heads":
				input = bot.think(main)
			"seal":
				if i == 66:
					hydra.take(stump.title(), 999.0, 0.0, false)
				input.melee = i == 100
				input.melee_held = i >= 100 and i < 190
			"pole":
				input.shoot = i == 30
				input.aim = main.arena.towers[1].pos if main.arena.towers.size() == 2 else hydra.center()
		await _step(input)
