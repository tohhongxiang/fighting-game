extends SceneTree

const Bot = preload("res://tests/bot.gd")
const MOODS := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)]

var main: Node3D
var folder := ""
var scene := ""
var shot := 0
var blend := Vector2.ZERO
var _titled := false


func _initialize() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	for node: Node in main.get_children():
		if node is Control and not node is ColorRect:
			node.visible = false
	folder = OS.get_cmdline_user_args()[0]
	scene = OS.get_cmdline_user_args()[1]
	var words := scene.split("_")
	main.travel(main.stage_of(words[0]))
	await call("_" + (words[1] if words.size() > 1 else "moods"))
	quit()


func _fresh(at: Vector3) -> void:
	main.restart(11)
	main._camera.title = 0.0
	main.player.position = at
	main.phase = main.Phase.START


func _moods() -> void:
	_fresh(Vector3(3, 0, 7))
	for turn: Vector2 in MOODS:
		blend = turn
		await _hold(100)
		await _snap()
	for turn: Vector2 in MOODS:
		blend = turn
		_cast(main.player.position + Vector3(-2.2, 1.6, 5.0), main.titan.center() + Vector3(0, 8, 0), 62.0)
		await _hold(50)
		await _snap()
	main._camera.shot = Callable()


func _film() -> void:
	_title()
	_titled = true
	await _hold(100)
	_titled = false
	await _snap()
	_fresh(Vector3(3, 0, 7))
	for spot: Vector3 in [Vector3(0, 0, 12), Vector3(-16, 0, 4), Vector3(18, 0, 10), Vector3(0, 0, -3)]:
		main.player.position = spot
		await _hold(120)
		await _snap()
	_cast(main.titan.center() + Vector3(13, 4, 24), main.titan.center() + Vector3(0, 9, 0), 50.0)
	await _hold(50)
	await _snap()


func _sky() -> void:
	_fresh(Vector3(3, 0, 7))
	main.titan.visible = false
	main._camera.attributes.dof_blur_far_enabled = false
	main._camera.attributes.dof_blur_near_enabled = false
	for turn: Vector2 in MOODS:
		blend = turn
		for view: Array in [[Vector3(0, 3, 16), Vector3(0, 14, -30)], [Vector3(0, 3, 0), Vector3(24, 18, 30)]]:
			_cast(view[0], view[1], 75.0)
			await _hold(50)
			await _snap()


func _fight() -> void:
	main.restart(7)
	main._camera.title = 0.0
	blend = Vector2(1, 1) if OS.get_environment("CALM") == "" else Vector2.ZERO
	var bot := Bot.new()
	bot.rng.seed = 7
	for i in range(1, 1081):
		main.step(bot.think(main))
		main.player.health = 5
		main.mood(blend.x, blend.y)
		await physics_frame
		if i > 240 and i % 70 == 0:
			await _snap()


func _over() -> void:
	_fresh(Vector3(0, 0, -17))
	for turn: Vector2 in MOODS:
		blend = turn
		await _hold(120)
		await _snap()


func _blend() -> void:
	_fresh(Vector3(3, 0, 7))
	for i in 12:
		blend = Vector2(clampf(i / 5.0, 0.0, 1.0), clampf((i - 6) / 5.0, 0.0, 1.0))
		await _hold(30)
		await _snap()


func _bounce() -> void:
	_fresh(Vector3(3, 0, 7))
	var env: Environment = main.street._env
	for turn: bool in [false, true]:
		env.sdfgi_enabled = turn
		env.ssil_enabled = turn
		for view: int in 2:
			if view == 1:
				_cast(Vector3(4, 5, 14), Vector3(-20, 5, -6), 60.0)
			await _hold(80)
			await _snap()
		main._camera.shot = Callable()


func _smooth() -> void:
	_fresh(Vector3(3, 0, 7))
	await _hold(60)
	var last := -1.0
	var worst := 0.0
	for i in 361:
		blend = Vector2(clampf(i / 120.0, 0.0, 1.0), clampf((i - 180) / 120.0, 0.0, 1.0))
		await _hold(1)
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		image.resize(8, 8, Image.INTERPOLATE_TRILINEAR)
		var sum := 0.0
		for n in 64:
			sum += image.get_pixel(n % 8, n / 8).get_luminance() / 64.0
		if last >= 0.0:
			worst = maxf(worst, absf(sum - last))
		last = sum
	print("GPU smooth %s worst step in one frame %.4f" % [scene, worst])


func _warm() -> void:
	for i in 60:
		if i == 0:
			main.travel(main.STAGES.find(main.stage))
			main.phase = main.Phase.START
		await _hold(1)
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		image.resize(8, 8, Image.INTERPOLATE_TRILINEAR)
		var sum := 0.0
		for n in 64:
			sum += image.get_pixel(n % 8, n / 8).get_luminance() / 64.0
		print("GPU warm %d %.3f" % [i, sum])


func _cost() -> void:
	_fresh(Vector3(3, 0, 7))
	await _hold(60)
	var env: Environment = main.street._env
	var sun: DirectionalLight3D = main.street._sun
	var eye: CameraAttributesPractical = main._camera.attributes
	await _spend("all")
	for turn: Array in [[env, "sdfgi_enabled", false], [env, "ssil_enabled", false], [env, "ssao_enabled", false], [env, "volumetric_fog_enabled", false], [env, "glow_enabled", false], [env, "background_mode", Environment.BG_COLOR], [sun, "shadow_enabled", false], [sun, "light_angular_distance", 0.0], [main.street.sky.lid, "visible", false], [eye, "dof_blur_amount", 0.0], [main._grade, "visible", false]]:
		var old: Variant = turn[0].get(turn[1])
		var gaps := []
		var spent := {}
		for round in 8:
			var on := round % 2 == 0
			turn[0].set(turn[1], old if on else turn[2])
			await process_frame
			await process_frame
			await process_frame
			await process_frame
			var times := []
			for i in 24:
				await process_frame
				times.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
			times.sort()
			spent[on] = times[6]
			if not on:
				gaps.append(spent[true] - spent[false])
		turn[0].set(turn[1], old)
		gaps.sort()
		print("GPU cost of %s %.2f ms" % [turn[1], gaps[1]])


func _spend(words: String) -> void:
	var spent := []
	for i in 120:
		await process_frame
		spent.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	spent.sort()
	print("GPU %s %s %.2f ms" % [scene, words, spent[60]])


func _title() -> void:
	main._present(main.STAGES.find(main.stage))
	main._camera.title = 1.0


func _cast(from: Vector3, to: Vector3, wide: float) -> void:
	main._camera.shot = func() -> Dictionary: return {from = from, to = to, fov = wide}
	main._camera.cine = 1.0


func _hold(frames: int) -> void:
	for i in frames:
		if not _titled:
			main._camera.title = 0.0
		main.step(Bot.idle())
		main.mood(blend.x, blend.y)
		await physics_frame


func _snap() -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%d.png" % [folder, scene, shot])
	await _spend(str(shot))
	shot += 1
