extends "res://tests/showcase_bosses.gd"

const ATTACKS := [
	["slam", "Slam", 130, Vector3(2, 0, 8), false], ["barrage", "Barrage", 190, Vector3(-3, 0, 8), false],
	["sweep", "Sweep", 140, Vector3(2, 0, 6), false], ["stomp", "Stomp", 110, Vector3(-2, 0, 5), false],
	["leap", "Leap", 160, Vector3(8, 0, 6), false], ["hurl", "Throw", 120, Vector3(3, 0, 10), false],
	["quake", "Quake", 150, Vector3(1, 0, 8), true], ["charge", "Shoulder charge", 130, Vector3(-16, 0, 6), true],
]
const PACE := 0.35


func _reel(index: int) -> void:
	if main.STAGES[index].title != "Talos":
		return
	main._camera.make_current()
	for row: Array in ATTACKS:
		for pace: float in [1.0, PACE]:
			_stage(row[3], row[4])
			words.text = row[1] if pace == 1.0 else row[1] + ", slow motion"
			var him: Node3D = main.titan
			him._attack = Callable(him, "_" + row[0]).bindv({slam = [him.hands[1]], sweep = [him.hands[1]], barrage = [him._ready_hands()], hurl = [[him.hands[1]]]}.get(row[0], []))
			him._t = 0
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
	main.titan._last = "rake"
	main.titan._pause = 10
	bot.rng.seed = 5
	for i in 1500:
		main.player.health = 5
		main.titan.health = maxf(main.titan.health, main.titan.MAX_HEALTH * 0.08)
		await _step(bot.think(main))


func _stage(hero: Vector3, dire: bool) -> void:
	main.restart(11)
	main._camera.title = 0.0
	var him: Node3D = main.titan
	him._last = "roar"
	him._pause = 1 << 30
	if dire:
		him.health = him.MAX_HEALTH * 0.24
		him._dire = true
		him._dread = 1.0
		him._fury = true
		him._enraged = true
	main.player.position = hero
	for column: Dictionary in main.arena.columns:
		column.node.visible = false
	main.arena.columns.clear()
	for i in 150:
		main.step(Bot.idle())
		main.player.position = hero
