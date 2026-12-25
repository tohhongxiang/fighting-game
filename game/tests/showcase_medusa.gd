extends "res://tests/showcase_bosses.gd"

const HERS := [
	["sweep", "The tail is a whip: mass, wave, crack", 150], ["slam", "The loop runs to the tip", 110], ["constrict", "It crawls around the hero and closes", 130],
	["lunge", "Coils load, then the body shoots forward", 120], ["claw", "Shoulder first, then the rake", 150], ["stare", "She braces against her own gaze", 160], ["scream", "The scream bends her", 150],
]
const HER_LAST := [["crack", "Three cracks walk toward the hero", 170], ["glare", "The gaze burns while she slithers", 200], ["pounce", "The pounce", 110], ["pant", "Then she is spent", 80]]
const SLOWED := ["sweep", "slam", "lunge", "crack", "pounce"]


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
	main._present(main.stage_of("medusa"))
	main._camera.make_current()
	for act: Array in HERS:
		await _act(act, false)
	await _last_stand()
	for act: Array in HER_LAST:
		await _act(act, true)
	words.text = "Her last quarter, a bot plays"
	main.restart(5)
	main.titan.health = main.titan.MAX_HEALTH * 0.24
	bot.rng.seed = 5
	for i in 1500:
		main.player.health = 5
		main.titan.health = maxf(main.titan.health, main.titan.MAX_HEALTH * 0.12)
		await _step(bot.think(main))
	quit()


func _set_out(dire: bool) -> void:
	main.restart(11)
	main._camera.title = 0.0
	var her: Node3D = main.titan
	her._last = "roar"
	her._pause = 1 << 30
	her._hair_pause = 1 << 30
	if dire:
		her.health = 500.0
		her._enraged = true
		her._fury = true
		her._dire = true
		her._power = 1.0
		her._dread = 1.0
	main.player.position = Vector3(-2, 0, 8)
	for goal: Vector3 in [Vector3(13, 0, -6), Vector3(-5, 0, -8)]:
		her._attack = her._prowl.bind("scream")
		her._t = 0
		her._goal = goal
		her._landed = 0
		for i in 70:
			main.step(Bot.idle())
		her._stop()


func _act(act: Array, dire: bool) -> void:
	for pace: float in [1.0, 0.3] if act[0] in SLOWED else [1.0]:
		_set_out(dire)
		words.text = act[1] if pace == 1.0 else act[1] + ", slow"
		await _wait(20)
		main.titan._attack = Callable(main.titan, "_" + act[0])
		main.titan._t = 0
		for i: int in act[2]:
			_pace(pace if i > 30 else 1.0)
			main.player.health = 5
			await _step(Bot.idle())
		_pace(1.0)


func _last_stand() -> void:
	_set_out(false)
	words.text = ""
	main.titan.health = main.titan.MAX_HEALTH * 0.24
	main.titan._enraged = true
	main.titan._pause = 1
	for i in 380:
		main.player.health = 5
		await _step(Bot.idle())
