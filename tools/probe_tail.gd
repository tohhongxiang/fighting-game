extends SceneTree
const Bot = preload("res://tests/bot.gd")
func _initialize() -> void:
	var main: Node3D = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	var a := OS.get_cmdline_user_args()
	main.travel(main.stage_of("medusa"))
	main.restart(11)
	main._camera.title = 0.0
	var her: Node3D = main.titan
	her._last = "roar"
	her._pause = 1 << 30
	her._hair_pause = 1 << 30
	main.player.position = Vector3(-2, 0, 8)
	for goal: Vector3 in [Vector3(13, 0, -6), Vector3(-5, 0, -8)]:
		her._attack = her._prowl.bind("scream")
		her._t = 0
		her._goal = goal
		her._landed = 0
		for i in 70:
			main.step(Bot.idle())
		her._stop()
	her._attack = Callable(her, "_" + a[1])
	her._t = 0
	var n := 0
	for i in 170:
		main.player.health = 5
		main.step(Bot.idle())
		if i % int(a[3]) == 0 and i >= int(a[4]) and n < 16:
			if a[2] == "top":
				main._camera.shot = func() -> Dictionary: return {from = Vector3(0, 46, 14), to = Vector3(0, 0, 1), fov = 52.0}
				main._camera.cine = 1.0
				main._camera.tick()
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(a[0] + "/p_%02d.png" % n)
			n += 1
	quit()
