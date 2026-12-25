extends "res://tests/showcase_bosses.gd"

const ATTACKS := [
	["cleave", "Cleave", 178, Vector3(1, 0, 6), false], ["whirl", "Whirl", 142, Vector3(2, 0, 3), false],
	["throw", "Axe throw and catch", 150, Vector3(2, 0, 8), false], ["charge", "Charge and brake", 130, Vector3(-3, 0, 11), false],
	["stomp", "Stomp", 76, Vector3(2, 0, 0), false], ["gore", "Gore", 84, Vector3(1, 0, 0), false],
	["swat", "Backhand", 70, Vector3(4, 0, -14), false], ["hurl", "Slab throw", 100, Vector3(3, 0, 8), false],
	["rush", "Bull rush", 250, Vector3(-3, 0, 12), true], ["flurry", "Broken axe and shaft", 180, Vector3(1, 0, 6), true],
	["leap", "Leap", 176, Vector3(2, 0, 10), true],
]
const PACE := 0.35


func _reel(index: int) -> void:
	if main.STAGES[index].title != "Minotaur":
		return
	main._present(index)
	main._camera.make_current()
	for row: Array in ATTACKS:
		for pace: float in [1.0, PACE]:
			_stage(row[3], row[4])
			words.text = row[1] if pace == 1.0 else row[1] + ", slow motion"
			var him: Node3D = main.titan
			him._attack = Callable(him, "_" + row[0])
			him._t = 0
			him._runs = 5 if row[0] == "hurl" else 0
			him._begun = 0
			_pace(pace)
			for i in row[2]:
				main.player.health = 5
				await _step(Bot.idle())
			_pace(1.0)
	main.restart(11)
	main._camera.title = 0.0
	main.player.position = Vector3(2, 0, 8)
	words.text = "A quarter of his health is left"
	main.titan.health = main.titan.MAX_HEALTH * 0.24
	main.titan._enraged = true
	main.titan._last = "stomp"
	main.titan._pause = 10
	bot.rng.seed = 5
	for i in 1700:
		main.player.health = 5
		main.titan.health = maxf(main.titan.health, main.titan.MAX_HEALTH * 0.08)
		await _step(bot.think(main))


func _stage(hero: Vector3, dire: bool) -> void:
	main.restart(11)
	main._camera.title = 0.0
	var him: Node3D = main.titan
	him._last = "roar"
	him._pause = 1 << 30
	main.player.position = hero
	if dire:
		him._fury = true
		him._enraged = true
		him._dire = true
		him._dread = 1.0
		him._break_axe()
	main.arena.clear_floor(him.center(), 60.0)
	main.arena.columns.clear()
	for i in 150:
		main.step(Bot.idle())
		main.player.position = hero
