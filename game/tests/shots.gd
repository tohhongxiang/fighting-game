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
		rake = [[14, 46, 66, 76, 82, 96, 118, 124], func() -> Callable: return main.titan._rake],
		leap = [[10, 30, 40, 52, 97, 112], func() -> Callable: return main.titan._leap],
		back = [[10, 40, 58, 86, 100, 114], func() -> Callable: return main.titan._sweep.bind(main.titan.hands[1])],
		hurl = [[22, 30, 38, 44, 50, 56, 62, 66, 69, 72, 76, 80, 86, 92, 104], func() -> Callable: return main.titan._hurl.bind([main.titan.hands[1]])],
		rage = [[10, 28, 38, 60, 92, 110], func() -> Callable: return main.titan._roar],
		perch = [[14, 44, 60, 80, 120, 160, 184, 192, 200, 212, 214, 226], func() -> Callable: return main.titan._perch.bind(main.titan.hands[1])],
		tower = [[4, 20, 34, 41, 48, 70], func() -> Callable: return Callable()],
		column = [[2, 14, 24, 31, 36, 60], func() -> Callable: return Callable()],
		carslam = [[30, 50, 59, 61, 70, 100], func() -> Callable: return main.titan._slam.bind(main.titan.hands[0])],
		graze = [[4, 14, 24, 50, 80, 120], func() -> Callable: return Callable()],
		despair = [[6, 24, 50, 72, 84, 96, 104, 108, 116, 130, 150, 170, 190, 202], func() -> Callable: return main.titan._despair],
		quake = [[8, 30, 48, 56, 60, 63, 66, 70, 76, 84, 100, 120], func() -> Callable: return main.titan._quake],
		charge = [[8, 24, 40, 48, 52, 56, 60, 64, 68, 72, 80, 100], func() -> Callable: return main.titan._charge],
		gasp = [[6, 20, 50, 80, 100, 110], func() -> Callable: return main.titan._gasp],
		heavy = [[70, 81, 86, 106, 112, 120], func() -> Callable: return Callable()],
	}
	var asked := OS.get_cmdline_user_args()
	for title: String in plans:
		if asked.size() > 1 and not title in asked:
			continue
		main.restart(11)
		main.player.position = Vector3(3, 0, 6)
		main.titan._last = "rake"
		main.titan._pause = 1 << 30
		for i in 200:
			main.step(Bot.idle())
			main.player.health = 5
		main.titan._attack = plans[title][1].call()
		main.titan._t = 0
		if title in ["back", "rage"]:
			main.titan.health = 1200.0
			main.titan._fury = true
			main.titan._enraged = true
		if title in ["despair", "quake", "charge", "gasp"]:
			main.titan.health = 650.0
			main.titan._dire = title != "despair"
			main.titan._dread = float(main.titan._dire)
			main.titan._fury = main.titan._dire
			main.titan._enraged = true
			main.player.position = Vector3(-16, 0, 6) if title == "charge" else main.player.position
		if title == "graze":
			main.titan.graze(1.0)
		var shot := 0
		if title == "heavy":
			main.player.position = main.titan.feet[0].pos + Vector3(1.5, 0, 7.0)
		if title == "tower":
			main.titan.health = 1200.0
			main.titan._enraged = true
			main.arena.shot(main.arena.towers[0].pos + Vector3.ONE, main.arena.towers[0].pos)
		if title == "column":
			main.player.position = main.arena.columns[0].pos + Vector3(-3, 0, 3)
			main.arena.strike(main._in_reach.bind(main.player.position, Vector3(1, 0, -0.4).normalized(), 4.0), Vector3(1, 0, -0.4).normalized(), 2.0)
		if title == "carslam":
			main.player.position = main.arena.cars[0].pos + Vector3(2.4, 0, 0)
		for i in range(1, 235 if title in ["perch", "despair"] else 125):
			var input := Bot.idle()
			input.aim = main.titan.feet[0].pos
			if title == "heavy":
				input.melee = i == 1
				input.melee_held = i < 74
			main.step(input)
			main.player.health = 5
			await physics_frame
			if i in plans[title][0]:
				await _snap("%s/%s_%d.png" % [asked[0], title, shot])
				shot += 1
	if asked.size() == 1:
		await _states(asked[0])
	for title: String in ["finale", "death", "combo", "angles", "climb", "legs", "fall", "fallside", "fallleft", "shoot", "place", "rebuff", "stones", "intro", "skip"]:
		if title in asked:
			await call("_" + title, asked[0])
	quit()


func _states(folder: String) -> void:
	main.restart(11)
	main.phase = main.Phase.START
	main.player.visible = false
	main._camera.title = 1.0
	await _hold(40, folder + "/start.png")
	main.restart(11)
	main._camera.title = 0.0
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
		await _snap(path)


func _finale(folder: String) -> void:
	main.restart(11)
	main._camera.title = 0.0
	await _hold(120, "")
	main.player.position = Vector3(6, 0, 4)
	main.titan._enraged = true
	main.titan.health = 1.0
	main.titan.take("body", 50.0, 0.0, false)
	for i in 6:
		await _hold([40, 40, 100, 60, 40, 160][i], "%s/finale_%d.png" % [folder, i])
	var input := Bot.idle()
	input.shoot = true
	main.step(input)
	for i in 14:
		await _hold([20, 30, 22, 9, 24, 30, 40, 50, 50, 30, 14, 14, 30, 60][i], "%s/finale_%d.png" % [folder, i + 6])


func _fallside(folder: String) -> void:
	await _fall(folder, "fallside")


func _fallleft(folder: String) -> void:
	await _fall(folder, "fallleft", Vector3(-17, 0, -3))


func _fall(folder: String, title := "fall", at := Vector3(0, 0, -14)) -> void:
	main.restart(11)
	main._camera.title = 0.0
	await _hold(120, "")
	main.titan._body = at
	for foot: RefCounted in main.titan.feet:
		foot.pos = main.titan._stance(foot, at)
	main.player.position = at + Vector3(6, 0, 16)
	await _hold(1, "")
	main.titan._enraged = true
	main.titan.health = 1.0
	main.titan.take("body", 50.0, 0.0, false)
	await _hold(250, "")
	var input := Bot.idle()
	input.shoot = true
	main.step(input)
	while main.titan.fallen == 0:
		await _hold(1, "")
	if title == "fallside":
		main._camera.shot = func() -> Dictionary: return {from = Vector3(16.5, 9, main.titan._torso.position.z + 24), to = main.titan._torso.position, fov = 62.0}
	for i in 29:
		while main.titan.fallen < i * 17:
			await _hold(1, "")
		await _snap("%s/%s_%d.png" % [folder, title, i])


func _death(folder: String) -> void:
	main.restart(11)
	main._camera.title = 0.0
	await _hold(150, "")
	main.player.position = Vector3(3, 0, 5)
	await _hold(40, "")
	main.player.health = 1
	main.hit_point(main.player.position + Vector3(0, 0, -1), 3.0, "Sweep of the right fist")
	for i in 6:
		await _hold([3, 9, 20, 30, 40, 80][i], "%s/death_%d.png" % [folder, i])


func _combo(folder: String) -> void:
	main.restart(11)
	main._camera.title = 0.0
	await _hold(150, "")
	main.player.position = main.titan.feet[0].pos + Vector3(1.5, 0, 5.0)
	var shot := 0
	for i in range(1, 80):
		var input := Bot.idle()
		input.aim = main.titan.feet[0].pos
		input.melee = i % 5 == 1
		main.step(input)
		await physics_frame
		if i % 4 == 0 and shot < 18:
			await _snap("%s/combo_%d.png" % [folder, shot])
			shot += 1


func _place(folder: String) -> void:
	main.restart(11)
	main._camera.title = 0.0
	var shot := 0
	for spot: Vector3 in [Vector3(0, 0, 10), Vector3(-42, 0, 6), Vector3(42, 0, -6), Vector3(12, 0, -38), Vector3(-12, 0, 29), Vector3(22, 0, 19), Vector3(-19, 0, -21), Vector3(0, 0, -10)]:
		main.player.position = spot
		await _hold(170, "%s/place_%d.png" % [folder, shot])
		shot += 1


func _rebuff(folder: String) -> void:
	main.restart(11)
	main._camera.title = 0.0
	main.player.position = Vector3(8, 0, 4)
	await _hold(120, "")
	main.titan._attack = main.titan._sweep.bind(main.titan.hands[1])
	main.titan._t = 0
	var shot := 0
	for i in range(1, 220):
		main.step(Bot.idle())
		main.titan._pause = 1 << 30
		await physics_frame
		if i in [40, 60, 66, 70, 80, 90, 104, 120, 140, 160, 180, 215]:
			await _snap("%s/rebuff_%d.png" % [folder, shot])
			shot += 1


func _intro(folder: String) -> void:
	main.restart(11)
	main.phase = main.Phase.START
	main._camera.title = 1.0
	for i in 40:
		main.step(Bot.idle())
		await physics_frame
	await _snap("%s/intro_0.png" % folder)
	var input := Bot.idle()
	input.roll = true
	main.step(input)
	var shot := 1
	for i in range(1, 460):
		main.step(Bot.idle())
		await physics_frame
		if i % 19 == 0:
			await _snap("%s/intro_%d.png" % [folder, shot])
			shot += 1


func _skip(folder: String) -> void:
	var shot := 0
	for wait: int in [30, 120, 150, 190, 300]:
		main.restart(11)
		main.phase = main.Phase.START
		for i in 20:
			main.step(Bot.idle())
		var input := Bot.idle()
		input.roll = true
		main.step(input)
		await _hold(wait, "")
		main.step(input)
		await _hold(4, "%s/skip_%d.png" % [folder, shot])
		await _hold(40, "%s/skip_%d.png" % [folder, shot + 1])
		shot += 2


func _stones(folder: String) -> void:
	if OS.get_environment("STAGE"):
		main.travel(main.stage_of(OS.get_environment("STAGE")))
	main.restart(11)
	main._camera.title = 0.0
	seed(int(OS.get_environment("SEED")) if OS.get_environment("SEED") else 3)
	main.player.position = Vector3(0, 0, 13)
	main.arena.drop_columns(Vector3(0, 0, -20), Vector3(0, 0, 20), 60.0)
	await _hold(150, "")
	var list := []
	for i in 3:
		var stone: Node3D = main.hazards.Boulder.new(main.hazards.scars.land)
		main.hazards.add_child(stone)
		stone.scale = main.hazards.FULL
		stone.position = Vector3(-6.0 + 6.0 * i, 1.4, 5.0)
		stone.rotation = Vector3(0.5 * (i - 1), 1.9 * i, 0.3)
		list.append(stone)
	await _hold(20, folder + "/stones_play.png")
	for stone: Node3D in list:
		stone.answer(0.03)
	await _hold(2, folder + "/stones_play_answer.png")
	var shot := 0
	for view: Array in [[Vector3(0, 4.0, 17.0), Vector3(0, 1.2, 5), 42.0], [Vector3(-6, 5.5, 10.0), Vector3(-6, 1.3, 5), 42.0], [Vector3(1.5, 3.6, 10.0), Vector3(0, 1.3, 5), 45.0], [Vector3(6.0, 2.2, 8.6), Vector3(5.6, 1.4, 5), 40.0]]:
		main._camera.cut(func() -> Dictionary: return {from = view[0], to = view[1], fov = view[2]})
		await _hold(30, "%s/stones_%d.png" % [folder, shot])
		shot += 1
	main._camera.cut(func() -> Dictionary: return {from = Vector3(1.5, 4.0, 13.0), to = Vector3(0, 1.6, 5), fov = 45.0})
	await _hold(20, "")
	for stone: Node3D in list:
		stone.set_meta("state", {aimed = false})
		main.hazards.shatter(stone)
	for i in 6:
		await _hold([2, 2, 3, 6, 14, 50][i], "%s/stones_%d.png" % [folder, shot])
		shot += 1


func _shoot(folder: String) -> void:
	main.restart(11)
	main._camera.title = 0.0
	await _hold(150, "")
	main.player.position = Vector3(4, 0, 9)
	await _hold(20, "")
	main.player.ammo = 5
	var shot := 0
	for i in range(1, 34):
		var input := Bot.idle()
		input.aim = main.titan._torso.transform * Vector3(0, 4.6, 0.6)
		input.shoot = i == 2
		input.shoot_held = i < 26
		main.step(input)
		main.titan._pause = 1 << 30
		await physics_frame
		if i in [2, 3, 4, 5, 6, 8, 10, 14, 22]:
			await _snap("%s/shoot_%d.png" % [folder, shot])
			shot += 1


func _angles(folder: String) -> void:
	var shot := 0
	for spot: Vector3 in [Vector3(27, 0, 5), Vector3(-27, 0, 10), Vector3(14, 0, -18), Vector3(-14, 0, 12), Vector3(3, 0, -4), Vector3(26, 0, -5)]:
		main.restart(11)
		main._camera.title = 0.0
		main.arena.cars.clear()
		main.titan._last = "rake"
		main.player.position = spot
		await _hold(260, "%s/angles_%d.png" % [folder, shot])
		main.titan._attack = main.titan._slam.bind(main.titan.hands[1 if spot.x > 0 else 0])
		main.titan._t = 0
		await _hold(40, "%s/angles_%d.png" % [folder, shot + 1])
		await _hold(26, "%s/angles_%d.png" % [folder, shot + 2])
		shot += 3


func _legs(folder: String) -> void:
	main.restart(11)
	main._camera.title = 0.0
	main.titan._last = "rake"
	main._camera.shot = func() -> Dictionary: return {from = main.titan.center() + Vector3(7, 7, 24), to = main.titan.center() + Vector3(0, 7, 0), fov = 56.0}
	for i in 9:
		main.player.position = Vector3([-12.0, 14.0, 0.0][i / 3], 0, [6.0, 8.0, 10.0][i / 3])
		await _hold([80, 14, 14][i % 3], "%s/legs_%d.png" % [folder, i])


func _climb(folder: String) -> void:
	for side in 2:
		main.restart(11)
		main._camera.title = 0.0
		main.player.position = Vector3(2, 0, 2)
		await _hold(90, "")
		main.titan._attack = main.titan._perch.bind(main.titan.hands[side])
		main.titan._t = 0
		main._camera.shot = func() -> Dictionary: return {from = main.titan._torso.position + Vector3(-10.0 * [-1.0, 1.0][side], 5, 30), to = main.titan._torso.position + Vector3(0, 6, 0), fov = 66.0}
		for i in 9:
			await _hold([44, 12, 8, 24, 30, 30, 32, 6, 8][i], "%s/climb_%d.png" % [folder, i + side * 9])


func _snap(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
