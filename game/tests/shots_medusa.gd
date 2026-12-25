extends SceneTree

const Bot = preload("res://tests/bot.gd")
const Build = preload("res://build.gd")

var main: Node3D
var folder := ""
var scene := ""
var shot := 0


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	folder = OS.get_cmdline_user_args()[0]
	scene = OS.get_cmdline_user_args()[1]
	main.travel(main.stage_of("medusa"))
	_fresh(Vector3(3, 0, 7))
	var m: Node3D = main.titan
	var plans := {
		stare = [[14, 40, 54, 66, 84, 110, 150, 190, 230], m._stare], fan = [[14, 34, 48, 57, 64, 72, 90, 120], m._fan],
		sweep = [[14, 34, 54, 66, 76, 84, 92, 100, 112], m._sweep], slam = [[14, 34, 48, 52, 55, 58, 62, 80], m._slam],
		constrict = [[14, 34, 54, 70, 84, 93, 97, 101, 120], m._constrict], claw = [[14, 30, 40, 44, 54, 68, 74, 84, 104], m._claw],
		scream = [[14, 28, 34, 44, 60, 80, 90, 110, 140], m._scream], lunge = [[14, 34, 50, 56, 60, 64, 66, 68, 72, 80, 110, 130], m._lunge],
		roar = [[14, 26, 32, 40, 60, 78], m._roar],
		despair = [[4, 16, 30, 48, 66, 80, 86, 90, 98, 112, 130, 150], m._despair], pant = [[20, 50, 90], m._pant],
		crack = [[20, 36, 44, 50, 54, 57, 64, 80, 88, 92, 95, 110, 118, 126, 130, 134], m._crack], glare = [[14, 34, 46, 60, 80, 100, 130, 160, 178, 200], m._glare],
		pounce = [[12, 26, 38, 42, 45, 48, 50, 53, 60, 70, 90], m._pounce],
		volley = [[14, 28, 40, 60, 80, 110, 140, 170], m._volley], lash = [[14, 30, 40, 44, 47, 60, 70, 80, 100], m._lash], drip = [[14, 28, 40, 60, 74, 90], m._drip],
	}
	if not plans.has(scene):
		await call("_" + scene)
		quit()
		return
	if scene in ["claw"]:
		main.player.position = Vector3(3, 0, 1)
	await _hold(100)
	if scene in ["sweep", "slam", "constrict", "crack"]:
		for goal: Vector3 in [Vector3(13, 0, -6), Vector3(-5, 0, -8)]:
			m._attack = m._prowl.bind("scream")
			m._t = 0
			m._goal = goal
			m._landed = 0
			await _hold(70)
			m._stop()
	if OS.get_environment("FURY"):
		m.health = 900.0
		m._enraged = true
		m._fury = true
		m._power = 1.0
	if OS.get_environment("DIRE") or scene in ["pant", "crack", "glare", "pounce", "despair"]:
		m.health = 500.0
		m._enraged = true
		m._fury = true
		m._power = 1.0
		m._dire = scene != "despair"
		m._dread = float(m._dire)
	if scene in ["volley", "lash", "drip"]:
		m._hair = plans[scene][1]
		m._hair_t = 0
	else:
		m._attack = plans[scene][1]
		m._t = 0
	var marks: Array = plans[scene][0]
	var view := OS.get_environment("VIEW")
	for i in range(1, marks[-1] + 1):
		if view:
			main._camera.shot = func() -> Dictionary: return {from = {side = Vector3(27, 12, 4), front = Vector3(m.center().x, 9, 20), top = Vector3(0, 44, 3)}[view], to = Vector3(m.center().x * 0.6, 5, -4), fov = 58.0}
			main._camera.cine = 1.0
		await _hold(1)
		if i in marks:
			await _snap()
	quit()


func _fresh(at: Vector3) -> void:
	main.restart(11)
	main._camera.title = 0.0
	main.titan._last = "roar"
	main.titan._pause = 1 << 30
	main.titan._hair_pause = 1 << 30
	main.player.position = at


func _look(views: Array) -> void:
	await _hold(60)
	for view: Array in views:
		main._camera.shot = func() -> Dictionary: return {from = view[0], to = view[1], fov = view[2]}
		main._camera.cine = 1.0
		await _hold(8)
		await _snap()


func _body() -> void:
	await _look([[Vector3(0, 13, 14), Vector3(0, 9, -8), 50.0], [Vector3(6, 14, 4), Vector3(0, 14, -6), 50.0], [Vector3(20, 12, 4), Vector3(0, 7, -8), 50.0], [Vector3(-16, 16, -26), Vector3(0, 7, -8), 50.0], [Vector3(0, 40, -7), Vector3(0, 3, -8), 50.0], [Vector3(-8, 5, 4), Vector3(-5, 5, -5), 60.0]])


func _place() -> void:
	await _hold(60)
	await _snap()
	main.player.position = Vector3(-19, 0, 9)
	await _hold(90)
	await _snap()
	main.player.position = Vector3(19, 0, -3)
	await _hold(90)
	await _snap()
	await _look([[Vector3(0, 13, 24), Vector3(-7, 9, -30), 60.0], [Vector3(12, 4, 14), Vector3(28, 9, -12), 60.0], [Vector3(-10, 3, 12), Vector3(-26, 6, -8), 60.0]])


func _glass() -> void:
	main.player.position = Vector3(-14.4, 0, 6.6)
	await _look([[Vector3(-17, 3.2, 12), Vector3(-12.6, 2.9, 0), 55.0], [Vector3(-10.6, 2.6, -2.5), Vector3(-13.8, 2.4, 5), 55.0], [Vector3(-13.8, 2.6, 8.4), Vector3(-13.3, 2.8, 2), 60.0], [Vector3(-19, 5.5, 7), Vector3(-12.5, 0.6, 5), 55.0], [Vector3(-3, 3.4, 17.8), Vector3(-5, 3.0, 0), 55.0]])
	var panel: Dictionary = main.arena.panels[0]
	main._camera.shot = func() -> Dictionary: return {from = Vector3(-15.5, 3.2, 10.5), to = Vector3(-13.2, 2.7, 3), fov = 55.0}
	for wear: float in [14.0, 30.0]:
		main.arena.burden(panel, wear - panel.wear)
		await _hold(20)
		await _snap()
	main.arena.shatter(panel)
	for i in 6:
		await _hold([1, 3, 5, 8, 12, 20][i])
		await _snap()


func _prism() -> void:
	main.player.position = Vector3(-14.9, 0, 7.4)
	await _hold(90)
	var panel: Dictionary = main.arena.panels[0]
	main._camera.shot = func() -> Dictionary: return {from = Vector3(-20.5, 7.0, 13.5), to = Vector3(-12.6, 2.2, 1.5), fov = 62.0}
	main._camera.cine = 1.0
	var beam: Node3D = main.titan._beam()
	for i in 46:
		if is_instance_valid(beam) and panel in main.arena.panels:
			main.titan._shine(beam, Build.flat(main.titan._rig.head.origin), Build.flat(panel.pos - main.titan._rig.head.origin).normalized(), 1.3, 1.0)
		await _hold(1)
		if i in [3, 6, 9, 12, 14, 16, 20, 26, 36]:
			await _snap()


func _moods() -> void:
	await _hold(60)
	for mood: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)]:
		for view: Array in [[], [Vector3(-9, 3.4, 13), Vector3(4, 6, -20), 60.0], [Vector3(-6, 16, 4), Vector3(-14, 8, -60), 60.0]]:
			main._camera.shot = Callable() if view.is_empty() else func() -> Dictionary: return {from = view[0], to = view[1], fov = view[2]}
			main._camera.cine = 0.0 if view.is_empty() else 1.0
			await _hold(4)
			for i in 40:
				main.street.mood(mood.x, mood.y)
				RenderingServer.global_shader_parameter_set("boss_dire", mood.y)
				await process_frame
			await _snap()


func _detail() -> void:
	await _look([[Vector3(5, 6, 14), Vector3(5, 0, 7), 50.0], [Vector3(-12, 3.4, 13), Vector3(-8, 1.2, 8), 50.0], [Vector3(-19, 2.6, -8), Vector3(-22, 1.4, -15), 50.0], [Vector3(17, 5, 4), Vector3(30, 11, -8), 55.0], [Vector3(-14, 15, 6), Vector3(-25, 14, -2), 45.0], [Vector3(18, 3.4, 17), Vector3(29, 2, 6), 55.0], [Vector3(0, 5, 0), Vector3(3, 1, -24), 60.0], [Vector3(-6, 17, -2), Vector3(-12, 14, -60), 60.0], [Vector3(22, 3, -4), Vector3(14, 1.2, -13), 55.0]])


func _root() -> void:
	main.player.position = Vector3(-19, 0, -2)
	await _hold(120)
	await _look([[Vector3(-14, 9, 5), Vector3(-6, 3, -7), 40.0], [Vector3(-7, 16, 3), Vector3(-6, 2, -7), 40.0]])


func _stand() -> void:
	for spot: Vector3 in [Vector3(0, 0, 8), Vector3(-19, 0, -2), Vector3(19, 0, 12), Vector3(4, 0, -1), Vector3(-12, 0, 11), Vector3(12, 0, 4)]:
		main.player.position = spot
		await _hold(90)
		await _snap()


func _reflect() -> void:
	main.player.position = Vector3(-14.4, 0, 6.6)
	await _hold(90)
	main.titan._attack = main.titan._stare
	main.titan._t = 0
	for wait: int in [40, 22, 4, 4, 3, 3, 8, 14, 30, 50, 60, 40]:
		await _hold(wait)
		await _snap()


func _kneel() -> void:
	await _hold(60)
	main.titan.take("body", 0.0, 200.0, false)
	for wait: int in [6, 14, 40, 60, 80, 40]:
		await _hold(wait)
		await _snap()
	main.titan.take("body", 0.0, 200.0, false)
	await _hold(50)
	for view: Array in [[Vector3(8, 6, 14), Vector3(0, 3, 0)], [Vector3(-14, 7, 3), Vector3(0, 3, -2)], [Vector3(2, 3, 11), Vector3(0, 3, 0)]]:
		main._camera.shot = func() -> Dictionary: return {from = view[0], to = view[1], fov = 50.0}
		main._camera.cine = 1.0
		await _hold(4)
		await _snap()


func _intro() -> void:
	main.phase = main.Phase.START
	main.player.visible = false
	main._camera.title = 1.0
	await _hold(30)
	await _snap()
	var input := Bot.idle()
	input.roll = true
	main.step(input)
	main.player.visible = true
	for wait: int in [14, 14, 12, 10, 8, 8, 10, 16, 14, 16, 30]:
		await _hold(wait)
		await _snap()


func _finale() -> void:
	await _hold(60)
	var m: Node3D = main.titan
	m._enraged = true
	m.health = 1.0
	m.take("body", 50.0, 0.0, false)
	for wait: int in [30, 60, 100]:
		await _hold(wait)
		await _snap()
	var input := Bot.idle()
	input.melee = true
	main.step(input)
	for i in 20:
		await _hold([12, 12, 14, 10][i] if i < 4 else 24)
		await _snap()


func _parts() -> void:
	await _hold(40)
	for part: String in ["crown", "blade", "left hand", "hair"]:
		main.titan.take(part, 340.0, 0.0, false)
		await _hold(20)
		await _snap()
	await _hold(120)
	await _snap()


func _play() -> void:
	main.restart(int(OS.get_environment("SEED")) if OS.get_environment("SEED") else 5)
	main._camera.title = 0.0
	var bot := Bot.new()
	bot.rng.seed = 5
	if OS.get_environment("FURY"):
		main.titan.health = 820.0
	if OS.get_environment("DIRE"):
		main.titan.health = 536.0
	for i in 24 * 50:
		main.step(bot.think(main))
		main.player.health = 5
		await physics_frame
		if i % 50 == 49:
			await _snap()


func _hold(frames: int) -> void:
	for i in frames:
		main.step(Bot.idle())
		main.player.health = 5
		await physics_frame


func _snap() -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%d.png" % [folder, scene, shot])
	shot += 1
