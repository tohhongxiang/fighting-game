extends SceneTree

const Bot = preload("res://tests/bot.gd")

var main: Node3D


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	var plans := {
		slam = [[6, 26, 44, 54, 59, 70], func() -> Callable: return main.titan._slam.bind(main.titan.hands[1])],
		sweep = [[10, 34, 50, 60, 74, 92], func() -> Callable: return main.titan._sweep.bind(main.titan.hands[0])],
		stomp = [[8, 26, 46, 57, 62, 74], func() -> Callable: return main.titan._stomp],
		volley = [[10, 26, 38, 49, 62, 80], func() -> Callable: return main.titan._volley],
		leap = [[10, 30, 40, 52, 97, 112], func() -> Callable: return main.titan._leap],
		back = [[10, 40, 58, 86, 100, 114], func() -> Callable: return main.titan._sweep.bind(main.titan.hands[1])],
		hurl = [[20, 32, 56, 72, 90, 110], func() -> Callable: return main.titan._hurl.bind(main.titan.hands[1])],
		rage = [[10, 28, 38, 60, 92, 110], func() -> Callable: return main.titan._roar],
		graze = [[4, 14, 24, 50, 80, 120], func() -> Callable: return Callable()],
		heavy = [[70, 81, 86, 106, 112, 120], func() -> Callable: return Callable()],
	}
	var asked := OS.get_cmdline_user_args()
	for title: String in plans:
		if asked.size() > 1 and not title in asked:
			continue
		main.restart(11)
		main.player.position = Vector3(3, 0, 6)
		main.titan._last = "volley"
		main.titan._pause = 1 << 30
		for i in 200:
			main.step(Bot.idle())
			main.player.health = 5
		main.titan._attack = plans[title][1].call()
		main.titan._t = 0
		if title in ["back", "rage"]:
			main.titan.health = 600.0
			main.titan._fury = true
			main.titan._enraged = true
		if title == "graze":
			main.titan.graze(1.0)
		var shot := 0
		if title == "heavy":
			main.player.position = main.titan.feet[0].pos + Vector3(1.5, 0, 7.0)
		for i in range(1, 125):
			var input := Bot.idle()
			input.aim = main.titan.feet[0].pos
			if title == "heavy":
				input.melee = i == 1
				input.melee_held = i < 74
			main.step(input)
			main.player.health = 5
			await physics_frame
			if i in plans[title][0]:
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%s_%d.png" % [asked[0], title, shot])
				shot += 1
	if asked.size() == 1:
		await _states(asked[0])
	quit()


func _states(folder: String) -> void:
	main.restart(11)
	main.phase = main.Phase.START
	main.player.visible = false
	main._title = 1.0
	await _hold(40, folder + "/start.png")
	main.restart(11)
	main._title = 0.0
	await _hold(100, "")
	main.titan.take("foot", 0.0, 100.0, false)
	main.player.position = main.titan.feet[0].pos + Vector3(2, 0, 4)
	main.player.health = 1
	await _hold(50, folder + "/kneel.png")
	main.phase = main.Phase.PAUSED
	await _hold(40, folder + "/paused.png")
	main.phase = main.Phase.FIGHT
	main.titan.health = 1.0
	main.titan.take("body", 50.0, 0.0, false)
	await _hold(90, folder + "/doomed.png")
	main.titan.shot_down()
	await _hold(70, folder + "/slain.png")
	await _hold(100, folder + "/won.png")
	main.restart(11)
	main.phase = main.Phase.LOST
	main.cause = "Sweep of the right fist"
	await _hold(40, folder + "/lost.png")


func _hold(frames: int, path: String) -> void:
	for i in frames:
		main.step(Bot.idle())
		main.titan._pause = 1 << 30
		await physics_frame
	if path != "":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path)
