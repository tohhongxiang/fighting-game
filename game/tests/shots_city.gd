extends SceneTree

const Bot = preload("res://tests/bot.gd")
const VIEWS := {
	wall = [[Vector3(4, 9, -16), Vector3(23.4, 11, -28), 40.0], [Vector3(14, 6, -18), Vector3(23.4, 7, -26), 40.0], [Vector3(-2, 20, 10), Vector3(39, 9, 4), 45.0], [Vector3(-12, 3, -14), Vector3(-23.4, 5, -20), 45.0]],
	floor = [[Vector3(0, 7, 14), Vector3(0, 0, 3), 45.0], [Vector3(-6, 3, 4), Vector3(-10, 0, -4), 45.0], [Vector3(14, 6, -10), Vector3(20, 0, -20), 45.0], [Vector3(24, 6, 16), Vector3(31, 0, 6), 45.0]],
	column = [[Vector3(-6, 4, 14), Vector3(-13, 5.5, 3), 45.0], [Vector3(-9, 2.5, 7.5), Vector3(-13, 1.4, 3), 45.0], [Vector3(-9, 12, 9), Vector3(-13, 10.5, 3), 45.0]],
	tank = [[Vector3(-14, 5, 14), Vector3(-20.5, 1.8, 6.5), 45.0], [Vector3(-29, 4, 9), Vector3(-20.5, 1.8, 6.5), 40.0], [Vector3(-5, 3, 17), Vector3(-9.5, 1, 12), 40.0], [Vector3(7, 4, -11), Vector3(14, 1.5, -15), 45.0]],
	tower = [[Vector3(8, 24, -8), Vector3(26, 21, -17), 40.0], [Vector3(20, 22, 14), Vector3(42, 16, 4), 45.0]],
	far = [[Vector3(0, 5, 10), Vector3(0, 9, -60), 55.0], [Vector3(-8.5, 2.4, 18.5), Vector3(0, 9, -30), 52.0], [Vector3(0, 40, 20), Vector3(0, 0, -40), 60.0]],
	yard = [[Vector3(18, 5, 20), Vector3(34, 2, -4), 50.0], [Vector3(-20, 4, 16), Vector3(-34, 2, 0), 50.0]],
}

var main: Node3D


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	var asked := OS.get_cmdline_user_args()
	for title: String in VIEWS:
		if title in asked:
			await _look(asked[0], title)
	for title: String in ["play", "rock"]:
		if title in asked:
			await call("_" + title, asked[0])
	quit()


func _look(folder: String, title: String) -> void:
	main.restart(11)
	main._camera.title = 0.0
	main.player.position = Vector3(0, 0, 8)
	for i in VIEWS[title].size():
		var view: Array = VIEWS[title][i]
		main._camera.cut(func() -> Dictionary: return {from = view[0], to = view[1], fov = view[2]})
		await _hold(24)
		await _snap("%s/%s_%d.png" % [folder, title, i])
	main._camera.reset()


func _play(folder: String) -> void:
	main.restart(11)
	main._camera.title = 0.0
	var bot := Bot.new()
	bot.rng.seed = 3
	for i in 12 * 90:
		main.step(bot.think(main))
		main.player.health = 5
		await physics_frame
		if i % 90 == 80:
			await _snap("%s/play_%d.png" % [folder, i / 90])


func _rock(folder: String) -> void:
	if OS.get_environment("STAGE"):
		main.travel(main.stage_of(OS.get_environment("STAGE")))
	main.restart(11)
	main._camera.title = 0.0
	main.player.position = Vector3(3, 0, 6)
	await _hold(150)
	main.arena.drop_columns(Vector3(0, 0, -20), Vector3(0, 0, 20), 60.0)
	main.titan._attack = main.titan._hurl if main.stage.title == "Minotaur" else main.titan._hurl.bind([main.titan.hands[1]])
	main.titan._t = 0
	var shot := 0
	var wait := 0
	var frames := {held = [4, 24, 36], flying = [2, 4], landed = [2, 8, 60], burst = [1, 2, 6, 16]}
	var part := "held"
	for i in 260:
		await _hold(1)
		var stones: Array = main.hazards.stones()
		if stones.is_empty() and part != "burst":
			continue
		var next: String = part
		if part != "burst":
			var state: Dictionary = stones[0].get_meta("state")
			next = "landed" if state.rest else "flying" if state.get("flying", false) else "held"
			if part == "landed" and wait > 62:
				main.hazards.shatter(stones[0])
				next = "burst"
		wait = wait + 1 if next == part else 1
		part = next
		if wait in frames[part]:
			if not stones.is_empty():
				var at: Vector3 = stones[0].position
				main._camera.cut(func() -> Dictionary: return {from = Vector3(at.x + 3.0, maxf(at.y + 2.5, 1.0), at.z + 9.0), to = at, fov = 44.0})
				main._camera.tick()
			await _snap("%s/rock_%d.png" % [folder, shot])
			if part in ["held", "flying"]:
				main._camera.reset()
				main._camera.tick()
			shot += 1


func _hold(frames: int) -> void:
	for i in frames:
		main.step(Bot.idle())
		main.titan._pause = 1 << 30
		main.player.health = 5
		await physics_frame


func _snap(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
