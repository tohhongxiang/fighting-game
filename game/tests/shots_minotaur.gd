extends SceneTree

const Bot = preload("res://tests/bot.gd")

const PLANS := {
	cleave = [Vector3(1, 0, 5), [10, 34, 46, 52, 55, 58, 70, 88, 100, 112]], whirl = [Vector3(1, 0, 1), [12, 34, 44, 50, 54, 58, 62, 66, 70, 74, 80, 86, 92, 98, 104, 110, 118, 130]],
	charge = [Vector3(2, 0, 11), [12, 34, 60, 76, 82, 90, 98, 106, 120, 140]], pin = [Vector3(-12.0, 0, 4), [30, 60, 76, 84, 92, 96, 104, 130, 180, 250, 270, 290]],
	gore = [Vector3(1, 0, -2), [10, 28, 36, 39, 42, 46, 52, 62, 80]], throw = [Vector3(3, 0, 8), [16, 40, 56, 62, 72, 82, 92, 104, 112, 124]],
	stomp = [Vector3(1, 0, -3), [12, 30, 42, 46, 48, 56, 70, 84, 96]], hurl = [Vector3(-2, 0, 8), [24, 40, 46, 50, 52, 54, 56, 59, 64, 76, 86, 98]],
	swat = [Vector3(4.5, 0, -14), [10, 24, 32, 35, 38, 44, 56, 70]], smash = [Vector3(0, 0, 0), [20, 36, 46, 56, 66, 76, 96, 106, 130]],
	roar = [Vector3(0, 0, 8), [10, 24, 34, 48, 60, 70, 80, 95, 120]],
	despair = [Vector3(2, 0, 8), [10, 30, 50, 66, 76, 86, 96, 101, 104, 110, 118, 126, 140, 154, 164, 180]],
	rush = [Vector3(-3, 0, 12), [12, 30, 44, 50, 56, 60, 64, 68, 72, 80, 92, 110, 126, 134, 142, 156, 180, 200]],
	flurry = [Vector3(1, 0, 6), [10, 24, 32, 36, 40, 50, 58, 62, 66, 82, 86, 90, 108, 134, 158, 162, 170]],
	leap = [Vector3(2, 0, 10), [10, 30, 36, 40, 46, 52, 55, 58, 62, 72, 84, 100, 116, 122, 128, 132, 136, 150]],
	gasp = [Vector3(1, 0, 0), [6, 18, 30, 46, 62, 78, 90]], reel = [Vector3(2, 0, 4), [6, 14, 30, 50, 80, 96, 110]],
}

const CLOSE := {loin = Vector3(4, 5, 13), rump = Vector3(-5, 5, -14), flank = Vector3(13, 5, 1)}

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
	main.travel(main.stage_of("minotaur"))
	_fresh(Vector3(3, 0, 6))
	if PLANS.has(scene):
		var plan: Array = PLANS[scene]
		_fresh(plan[0])
		await _hold(100)
		var m: Node3D = main.titan
		if scene == "pin":
			m.frame.at = Vector3(-4.0, 0, -14.0)
			m._snap_still()
			for foot in m.frame.feet:
				foot.pos = m.frame.stance(foot)
			main.arena.walls.clear()
			main.player.position = Vector3(-11.8, 0, -8.8)
			await _hold(20)
		if OS.get_environment("FURY"):
			m.health = 900.0
			m._enraged = true
			m._fury = true
		if scene in ["rush", "flurry", "leap", "gasp"]:
			m._enraged = true
			m._dire = true
			m._dread = 1.0
			m._break_axe()
		if scene == "despair":
			m.health = 540.0
			m._enraged = true
		if scene == "smash":
			m.take("axe", 999.0, 0.0, false)
			await _hold(60)
		_aside()
		main.arena.clear_floor(m.center(), float(OS.get_environment("BARE")))
		if scene == "reel":
			m._start_reel(100)
		else:
			m._attack = Callable(m, "_" + ("charge" if scene == "pin" else scene))
		m._t = 0
		m._runs = 0
		m._begun = 0
		for i in range(1, plan[1][-1] + 1):
			await _hold(1)
			if scene == "pin" and i == 62:
				main.player.position = Vector3(-9, 0, 2)
			if i in plan[1]:
				await _snap()
	else:
		await call("_" + scene)
	quit()


func _aside() -> void:
	var view := OS.get_environment("VIEW")
	if view == "":
		return
	if OS.get_environment("GHOST"):
		for mesh: MeshInstance3D in main.titan.frame.find_children("*", "MeshInstance3D", true, false):
			mesh.transparency = 0.0 if mesh in main.titan.frame.aprons else 0.82
		main.hazards.visible = false
	main._camera.shot = func() -> Dictionary:
		var at: Vector3 = main.titan.center()
		if CLOSE.has(view):
			var base: Transform3D = main.titan.frame.base()
			return {from = (base * CLOSE[view]).max(Vector3(-99, 0.6, -99)), to = base * Vector3(0, 4.8, 0), fov = 46.0}
		var from: Vector3 = {side = Vector3(30, 9, 4), front = Vector3(4, 8, 30), low = Vector3(12, 3, 24), back = Vector3(-16, 14, -24)}[view]
		return {from = at + from, to = at + Vector3(0, 7.5, 2), fov = 46.0}
	main._camera.cine = 1.0


func _fresh(at: Vector3) -> void:
	main.restart(11)
	main._camera.title = 0.0
	main.titan._last = "roar"
	main.titan._pause = 1 << 30
	main.player.position = at


func _look(views: Array) -> void:
	for view: Array in views:
		main._camera.shot = func() -> Dictionary: return {from = main.titan.center() + view[0], to = main.titan.center() + view[1], fov = view[2]}
		main._camera.cine = 1.0
		await _hold(8)
		await _snap()


func _body() -> void:
	await _hold(100)
	await _look([[Vector3(4, 9, 26), Vector3(0, 8, 0), 46.0], [Vector3(24, 9, 6), Vector3(0, 8, 0), 46.0], [Vector3(-18, 13, 18), Vector3(0, 8, 0), 46.0], [Vector3(3, 9.5, 17), Vector3(0, 9.5, 6), 40.0], [Vector3(14, 6, 15), Vector3(7, 4, 5), 46.0], [Vector3(-12, 13, -22), Vector3(0, 8, 0), 46.0]])


func _stand() -> void:
	for spot: Vector3 in [Vector3(0, 0, 8), Vector3(-19, 0, -2), Vector3(19, 0, 12), Vector3(4, 0, -4), Vector3(-12, 0, 11), Vector3(0, 0, -17)]:
		main.player.position = spot
		await _hold(130)
		await _snap()


func _walk() -> void:
	main.arena.clear_floor(main.titan.center(), 60.0)
	main.player.position = Vector3(20, 0, 12)
	_aside()
	for i in 18:
		await _hold(6)
		await _snap()


func _place() -> void:
	await _hold(30)
	for spot: Vector3 in [Vector3(0, 0, 14), Vector3(-22, 0, 6), Vector3(22, 0, -8)]:
		main.player.position = spot
		await _hold(90)
		await _snap()
	main.titan.health = 900.0
	main.titan._pause = 0
	for wait: int in [50, 50, 40, 60]:
		await _hold(wait)
		main.titan._pause = 1 << 30
		await _snap()


func _hall() -> void:
	await _hold(100)
	main.get_children().filter(func(n: Node) -> bool: return n is CanvasLayer or n is Control).map(func(n: Node) -> void: n.visible = false)
	for view: Array in [[Vector3(5, 3.2, 15), Vector3(0, 1, -10), 50.0], [Vector3(20.5, 5.5, 2.5), Vector3(15, 3.2, -6), 50.0], [Vector3(-11.5, 3.6, 8.5), Vector3(-15, 1.6, 1), 50.0], [Vector3(18, 5.5, -4), Vector3(33, 3.5, -15), 55.0], [Vector3(13.6, 5.0, 3.6), Vector3(11, 2.8, -2), 50.0], [Vector3(-6, 3, 14), Vector3(2, 29, -12), 70.0], [Vector3(0, 9, 2), Vector3(0, 10, -34), 65.0], [Vector3(14, 7, -8), Vector3(-37, 8, -16), 60.0], [Vector3(0, 40, 22), Vector3(0, 0, -1), 45.0], [Vector3(4, 11, -22), Vector3(-2, 8, 40), 60.0], [Vector3(-14, 15, -6), Vector3(-22, 19, -17), 60.0], [Vector3(0, 22, 40), Vector3(0, 0, -19.3), 45.0]]:
		main._camera.shot = func() -> Dictionary: return {from = view[0], to = view[1], fov = view[2]}
		main.titan.visible = view[0].y < 3.5 and view[0].x > 0.0 or view[0].y > 20.0
		main._camera.cine = 1.0
		await _hold(6)
		await _snap()


func _wings() -> void:
	await _hold(60)
	var over := func() -> Dictionary: return {from = Vector3(0, 74, 30), to = Vector3(0, 0, -3), fov = 50.0}
	main._camera.shot = over
	main._camera.cine = 1.0
	main.titan.visible = false
	await _hold(8)
	await _snap()
	main.arena.open_all(1)
	await _hold(80)
	await _snap()
	main.titan.visible = true
	main._camera.shot = Callable()
	main._camera.cine = 0.0
	for spot: Vector3 in [Vector3(-24, 0, -14), Vector3(24, 0, -14), Vector3(24, 0, 14), Vector3(-24, 0, 14), Vector3(38, 0, 3), Vector3(-38, 0, -3), Vector3(3, 0, -32), Vector3(-4, 0, 29)]:
		main.player.position = spot
		await _hold(110)
		await _snap()


func _break() -> void:
	_aside()
	var goal: Vector3 = {east = Vector3(23, 0, 0), west = Vector3(-23, 0, 0), north = Vector3(0, 0, -17), south = Vector3(0, 0, 19)}[OS.get_environment("WING")]
	main.titan.frame.at = -goal * 0.4
	main.titan.frame.yaw = atan2(goal.x, goal.z)
	for foot in main.titan.frame.feet:
		foot.pos = main.titan.frame.stance(foot)
	main.arena.walls.map(func(w: Dictionary) -> void: w.node.position.y = -9.0)
	main.player.position = goal
	await _hold(30)
	main.titan._attack = main.titan._charge
	main.titan._t = 0
	for i in 170:
		await _hold(1)
		if i == 44:
			main.player.position += Vector3(goal.z, 0, goal.x).normalized() * 7.0
		if i > 40 and i % 6 == 0:
			await _snap()


func _dressing() -> void:
	await _hold(100)
	main.get_children().filter(func(n: Node) -> bool: return n is CanvasLayer or n is Control).map(func(n: Node) -> void: n.visible = false)
	main.titan.visible = false
	for view: Array in [[Vector3(-6.4, 5.2, -19.6), Vector3(-6.4, 2.2, -25.4), 45.0], [Vector3(-20.5, 5.5, -19.5), Vector3(-24.4, 2.6, -26.2), 50.0], [Vector3(4.5, 5.0, -18.5), Vector3(-0.3, 3.0, -26.2), 50.0], [Vector3(-14.9, 2.6, 6.0), Vector3(-15.0, 1.7, 1.2), 50.0], [Vector3(-24.0, 9.0, -8.0), Vector3(-37.0, 14.0, -4.0), 60.0], [Vector3(-18.5, 6.0, -23.0), Vector3(-18.0, 4.6, -44.0), 60.0], [Vector3(-6.5, 3.2, 1.0), Vector3(-11.5, 3.0, -1.8), 45.0], [Vector3(24.0, 6.0, 15.0), Vector3(31.0, 3.0, 8.0), 55.0], [Vector3(-24.5, 6.0, -4.0), Vector3(-31.5, 5.0, -6.0), 60.0], [Vector3(3.0, 1.2, 8.0), Vector3(-2.0, 0.0, -10.0), 60.0], [Vector3(26.0, 5.0, -20.0), Vector3(30.8, 3.0, -27.0), 55.0], [Vector3(-13.0, 17.0, -4.0), Vector3(-22.0, 18.5, -14.0), 55.0]]:
		main._camera.shot = func() -> Dictionary: return {from = view[0], to = view[1], fov = view[2]}
		main._camera.cine = 1.0
		await _hold(8)
		await _snap()


func _wreckage() -> void:
	await _hold(60)
	var hall: Node3D = main.arena
	var wall: Dictionary = hall.walls[1]
	main._camera.shot = func() -> Dictionary: return {from = Vector3(2.5, 7.0, -10.5), to = Vector3(15.0, 1.0, -1.0), fov = 52.0}
	main.titan.visible = false
	main._camera.cine = 1.0
	await _hold(6)
	await _snap()
	hall.smash(wall.pos + Vector3(-1, 0, 1.5), 3.0)
	for wait: int in [4, 10, 16]:
		await _hold(wait)
		await _snap()
	hall._topple(hall.columns[1], Vector3(-0.4, 0, 1).normalized(), "")
	for wait: int in [22, 14, 20]:
		await _hold(wait)
		await _snap()
	await _hold(120)
	await _snap()
	main.player.position = Vector3(0, 0, 8)
	hall._lift_wall(Vector3(14, 0, 3), 0.0)
	for wait: int in [40, 10, 10, 60]:
		await _hold(wait)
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
	var close := OS.get_environment("CLOSE")
	for i in 400:
		await _hold(1)
		if close and (i < int(close.get_slice(",", 0)) or i > int(close.get_slice(",", 1))):
			continue
		if close and i % int(close.get_slice(",", 2)) == 0 or not close and i in [6, 20, 34, 48, 58, 68, 80, 92, 104, 116, 126, 134, 139, 143, 147, 151, 156, 164, 174, 184, 194, 206, 214, 232, 250, 258, 264, 270, 280, 292, 304, 316, 330, 350, 390]:
			await _snap()


func _kneel() -> void:
	await _hold(60)
	_aside()
	main.arena.clear_floor(main.titan.center(), float(OS.get_environment("BARE")))
	main.titan.take("body", 0.0, 200.0, false)
	for wait: int in [6, 10, 14, 30, 60, 74, 12, 12, 14, 30]:
		await _hold(wait)
		await _snap()


func _bones() -> void:
	await _hold(60)
	main.arena.shot(main.arena.towers[0].pos + Vector3.ONE, main.arena.towers[0].pos)
	for wait: int in [10, 14, 10, 6, 6, 20, 60]:
		await _hold(wait)
		await _snap()


func _play() -> void:
	main.restart(int(OS.get_environment("SEED")) if OS.get_environment("SEED") else 5)
	main._camera.title = 0.0
	var bot := Bot.new()
	bot.rng.seed = 5
	if OS.get_environment("FURY"):
		main.titan.health = 1000.0
	if OS.get_environment("DREAD"):
		main.titan.health = 560.0
	for i in 24 * 50:
		main.step(bot.think(main))
		main.player.health = 5
		await physics_frame
		if i % 50 == 49:
			await _snap()


func _finale() -> void:
	var at := Vector3(18, 0, 6) if OS.get_environment("EDGE") else Vector3(0, 0, -11)
	main.titan.frame.at = at
	for foot in main.titan.frame.feet:
		foot.pos = main.titan.frame.stance(foot)
	main.player.position = at + Vector3(-4, 0, 9)
	await _hold(40)
	var m: Node3D = main.titan
	m._enraged = true
	if OS.get_environment("DREAD"):
		m._dire = true
		m._dread = 1.0
		m._break_axe()
	m.health = 1.0
	m.take("body", 50.0, 0.0, false)
	for wait: int in [30, 60, 110]:
		await _hold(wait)
		await _snap()
	var input := Bot.idle()
	input.melee = true
	while m.doomed():
		main.step(input)
		await physics_frame
	_aside()
	for i in 21:
		await _hold(18)
		await _snap()
	await _look([[Vector3(0, 9, 32), Vector3(0, 2, 8), 40.0], [Vector3(26, 8, 14), Vector3(0, 2, 6), 40.0], [Vector3(-20, 16, 20), Vector3(0, 2, 6), 46.0], [Vector3(6, 26, 16), Vector3(0, 0, 6), 50.0]])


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
