extends "res://tests/showcase_bosses.gd"

const VIEWS := {side = [Vector3(27, 9, 8), Vector3(0, 6, -5), 62.0], left = [Vector3(-27, 9, 8), Vector3(0, 6, -5), 62.0]}
const REELS := [["bite", "side", "The bite: coil, strike, drag back", 30, 100], ["slam", "left", "The neck slam", 26, 130], ["breath", "side", "The breath pushes the head back", 40, 110], ["spit", "left", "Each spit kicks the head", 6, 80], ["claw", "side", "The claw rakes the road", 22, 140], ["toss", "side", "The tank leaves with the speed of the claw", 28, 100], ["quarry", "side", "The boulder leaves with the speed of the neck", 60, 160], ["sweep", "left", "The neck sweep", 30, 130], ["dive", "side", "The dive", 0, 190]]
const LAST := [["cascade", "", "The rolling chain", 0, 340], ["thrash", "", "The thrash", 0, 260], ["tempest", "", "The element storm", 0, 200]]


func _reel(index: int) -> void:
	main.travel(index)
	main._camera.title = 0.0
	main._camera.make_current()
	for reel: Array in REELS:
		await _show(reel, false)
	await _stand_up()
	for reel: Array in LAST:
		await _show(reel, true)
	words.text = ""
	main.restart(11)
	main.titan._last = "roar"
	main.titan.health = main.titan.MAX_HEALTH * 0.24
	bot.rng.seed = 5
	await _fight_on(1200)


func _deed(title: String) -> Callable:
	var her: Node3D = main.titan
	match title:
		"bite":
			return her._strike.bind(her.heads[4])
		"breath":
			return her._breath.bind(her.heads[4])
		"spit":
			return her._spit.bind(her.heads[0])
		"claw":
			return her._claw.bind(her._trunk.paws[1])
		"toss":
			return her._toss.bind(her._trunk.paws[1], main.arena.cars[4])
		"quarry":
			return her._quarry.bind(her.heads[4])
		"sweep":
			return her._sweep.bind(her.heads[4])
		"tempest":
			return her._tempest.bind(her.heads[0], her.heads[4])
	return Callable(her, "_" + title)


func _calm(last: bool) -> void:
	main.restart(11)
	var her: Node3D = main.titan
	her._last = "roar"
	her._pause = 1 << 30
	her._solo_gap = 1 << 30
	main.player.position = Vector3(3, 0, 12)
	if last:
		her.health = 600.0
		for title: String in ["_fury", "_enraged", "_dire"]:
			her.set(title, true)
		for title: String in ["_power", "_dread", "_dread_to", "_ashore", "_ashore_to"]:
			her.set(title, 1.0)
		for paw: RefCounted in her._trunk.paws:
			paw.ashore = 1.0
			paw.ashore_to = 1.0
		main.arena.drop_columns(Vector3(-28, 0, 7), Vector3(28, 0, 7), 9.0)
	for i in 150:
		main.step(Bot.idle())


func _show(reel: Array, last: bool) -> void:
	for pace: float in [1.0, 0.35]:
		if last and pace < 1.0:
			return
		_calm(last)
		var her: Node3D = main.titan
		words.text = reel[2] + ("" if pace == 1.0 else ", slow motion")
		if VIEWS.has(reel[1]) and pace < 1.0:
			var view: Array = VIEWS[reel[1]]
			main._camera.shot = func() -> Dictionary: return {from = view[0], to = view[1], fov = view[2]}
			main._camera.cine = 1.0
			for thing: Dictionary in main.arena.columns + main.arena.towers:
				thing.node.visible = false
		var deed := _deed(reel[0])
		if deed.get_method() in ["_strike", "_breath", "_spit"]:
			her._begin(deed.get_bound_arguments()[0], Callable(her, deed.get_method()))
		else:
			her._attack = deed
			her._t = 0
		for i in reel[4]:
			if pace < 1.0 and i < reel[3]:
				main.step(Bot.idle())
				continue
			_pace(pace)
			await _step(bot.think(main) if last else Bot.idle())
		_pace(1.0)


func _stand_up() -> void:
	main.restart(11)
	words.text = "A quarter of her health is left: the last stand"
	main.titan._last = "roar"
	main.titan._pause = 1 << 30
	main.titan._solo_gap = 1 << 30
	await _wait(40)
	main.titan.health = main.titan.MAX_HEALTH * 0.24
	await _wait(260)
