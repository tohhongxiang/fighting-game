extends SceneTree
const Bot = preload("res://tests/bot.gd")
func _initialize() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var main: Node3D = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	if OS.get_environment("HYDRA"):
		main.travel(1)
	main.restart(1)
	main.titan.health = 900.0
	var bot := Bot.new()
	var gpu := []
	for i in 900:
		main.step(bot.think(main))
		main.player.health = 5
		await process_frame
		if i > 60: gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	gpu.sort()
	print("GPU ms median %.2f p99 %.2f max %.2f" % [gpu[gpu.size()/2], gpu[int(gpu.size()*.99)], gpu[-1]])
	quit()
