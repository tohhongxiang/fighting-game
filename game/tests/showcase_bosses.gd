extends "res://tests/showcase.gd"

const COUNTERS := {
	Talos = "He falls under a water tower", Hydra = "A burning blade seals the stump",
	Minotaur = "His horns stick in the pillar", Medusa = "The glass sends her gaze back",
}

var bot := Bot.new()


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	main.add_child(eye)
	words.add_theme_font_override("font", preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf"))
	words.add_theme_font_size_override("font_size", 40)
	words.add_theme_constant_override("outline_size", 12)
	words.add_theme_color_override("font_outline_color", Color("0e0b1a"))
	words.position = Vector2(48, 190)
	main.add_child(words)
	var only := OS.get_environment("ONLY").split(" ", false)
	for i in main.STAGES.size():
		if only.is_empty() or String(main.STAGES[i].title).to_lower() in only:
			await _reel(i)
	quit()


func _reel(index: int) -> void:
	words.text = ""
	main._present(index)
	main._camera.title = 1.0
	main._camera.make_current()
	await _wait(100)
	var press := Bot.idle()
	press.roll = true
	main.player.visible = true
	await _step(press)
	await _wait(20)
	while main._camera.shot.is_valid():
		await _step(Bot.idle())
	if OS.get_environment("SHORT"):
		if main.stage.title == "Medusa":
			await _strike_with_the_tail()
		elif main.stage.title != "Hydra":
			await _throw_slowly(Vector3(3, 0, 7), 1.0)
			await _throw_slowly(Vector3(-13, 0, 6), 1.0)
			await _throw_slowly()
		return
	bot.rng.seed = 5
	await _fight_on(840)
	if main.stage.title in ["Talos", "Minotaur"]:
		await _throw_slowly()
	await _counter()
	words.text = ""
	main.titan.health = minf(main.titan.health, main.titan.MAX_HEALTH * 0.49)
	main.titan._pause = mini(main.titan._pause, 20)
	if "_solo_gap" in main.titan:
		main.titan._solo_gap = 60
	await _fight_on(840)
	await _ending()


func _wait(frames: int) -> void:
	for i in frames:
		await _step(Bot.idle())


func _fight_on(frames: int) -> void:
	for i in frames:
		main.titan.health = maxf(main.titan.health, main.titan.MAX_HEALTH * 0.12)
		await _step(bot.think(main))


func _strike_with_the_tail() -> void:
	main.restart(11)
	var her: Node3D = main.titan
	her._last = "roar"
	her._pause = 1 << 30
	her._hair_pause = 1 << 30
	main.player.position = Vector3(-2, 0, 8)
	for title: String in ["sweep", "slam", "constrict"]:
		words.text = "The tail follows her"
		for goal: Vector3 in [Vector3(13, 0, -6), Vector3(-6, 0, -8)]:
			her._attack = her._prowl.bind("scream")
			her._t = 0
			her._goal = goal
			her._landed = 0
			await _wait(70)
			her._stop()
		words.text = "It strikes from where it lies: " + title
		her._attack = Callable(her, "_" + title)
		her._t = 0
		for i in 170:
			main.player.health = 5
			await _step(Bot.idle())


func _throw_slowly(hero := Vector3(3, 0, 7), pace := 0.35) -> void:
	main.restart(11)
	var him: Node3D = main.titan
	him._last = "roar"
	him._pause = 1 << 30
	main.player.position = hero
	for i in 150:
		main.step(Bot.idle())
	words.text = "The throw" if pace == 1.0 else "The throw, slow motion"
	him._attack = him._hurl.bind([him.hands[1]]) if main.stage.title == "Talos" else him._hurl
	him._t = 0
	if main.stage.title == "Minotaur":
		him._runs = 5
	for i in 130:
		_pace(pace)
		await _step(Bot.idle())
	_pace(1.0)


func _counter() -> void:
	var title: String = main.stage.title
	main.restart(11)
	main.titan._last = "roar"
	main.titan._pause = 1 << 30
	words.text = COUNTERS[title]
	var him: Node3D = main.titan
	match title:
		"Talos":
			main.player.position = Vector3(6, 0, 2)
			await _wait(50)
			for i in 40:
				var input := Bot.idle()
				input.aim = main.arena.towers[0].pos
				input.shoot = i % 12 == 0 and main.arena.towers.size() == 4
				await _step(input)
				if main.arena.towers.size() < 4:
					break
		"Hydra":
			him._solo_gap = 1 << 30
			main.player.position = Vector3(8, 0, 4)
			await _wait(40)
			him.take(him.heads[4].title(), 999.0, 0.0, false)
		"Minotaur":
			him.frame.at = Vector3(-4.0, 0, -14.0)
			him._snap_still()
			for foot in him.frame.feet:
				foot.pos = him.frame.stance(foot)
			main.player.position = Vector3(-11.8, 0, -8.8)
			await _wait(40)
			him._attack = him._charge
			him._t = 0
			for i in 120:
				if him._doing(["_stuck"]):
					break
				var input := Bot.idle()
				input.move = Vector2(0.2, 1.0) if i > 46 and i < 90 else Vector2.ZERO
				input.roll = i == 47
				await _step(input)
		"Medusa":
			him._hair_pause = 1 << 30
			main.player.position = Vector3(-14.4, 0, 6.6)
			await _wait(60)
			him._attack = him._stare
			him._t = 0
			for i in 120:
				if him.kneel > 0:
					break
				await _step(Bot.idle())
	for i in 260:
		if title != "Talos" and him.kneel == 0 and not him._attack.is_valid() and him.stumps().is_empty():
			break
		await _step(bot.think(main))
	await _wait(30)


func _ending() -> void:
	main.titan._enraged = true
	main.titan.health = 1.0
	main.titan.take("body", 50.0, 0.0, false)
	await _wait(150)
	var strike := Bot.idle()
	strike.melee = true
	while main.titan.doomed():
		await _step(strike)
	while main.phase != main.Phase.WON:
		await _step(Bot.idle())
	await _wait(110)
