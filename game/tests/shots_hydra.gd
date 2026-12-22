extends SceneTree

const Bot = preload("res://tests/bot.gd")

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
	main.travel(1)
	_fresh(Vector3(3, 0, 6))
	var h: Node3D = main.titan
	var plans := {
		bite = [[8, 24, 36, 42, 45, 60], func() -> Callable: return h._strike.bind(h.heads[3])],
		chain = [[20, 38, 44, 60, 90, 130], func() -> Callable: return h._chain],
		slam = [[10, 34, 52, 56, 60, 90], func() -> Callable: return h._slam],
		breath = [[12, 40, 58, 66, 72, 100], func() -> Callable: return h._breath.bind(h.heads[3])],
		spit = [[14, 30, 48, 62, 76, 110], func() -> Callable: return h._spit.bind(h.heads[1])],
		sweep = [[14, 40, 56, 68, 80, 110], func() -> Callable: return h._sweep.bind(h.heads[4])],
		dive = [[14, 36, 70, 112, 122, 170], func() -> Callable: return h._dive],
		roar = [[12, 26, 32, 44, 60, 74], func() -> Callable: return h._roar],
	}
	if plans.has(scene):
		await _hold(120)
		if OS.get_environment("FURY"):
			h.health = 900.0
			h._enraged = true
			h._fury = true
			h._power = 1.0
		h._attack = plans[scene][1].call()
		h._t = 0
		var marks: Array = plans[scene][0]
		for i in range(1, marks[-1] + 1):
			await _hold(1)
			if i in marks:
				await _snap()
	else:
		await call("_" + scene)
	quit()


func _fresh(at: Vector3) -> void:
	main.restart(11)
	main._camera.title = 0.0
	main.titan._last = "breath"
	main.titan._pause = 1 << 30
	main.titan._side_wait = 1 << 30
	main.player.position = at


func _title() -> void:
	main.phase = main.Phase.START
	main.player.visible = false
	main._camera.title = 1.0
	for i in 3:
		await _hold(40)
		await _snap()


func _stand() -> void:
	for spot: Vector3 in [Vector3(0, 0, 8), Vector3(-19, 0, -2), Vector3(19, 0, 12), Vector3(4, 0, -4), Vector3(-12, 0, 11), Vector3(12, 0, 4)]:
		main.player.position = spot
		await _hold(90)
		await _snap()


func _close() -> void:
	await _hold(60)
	for view: Array in [[Vector3(6, 14, 6), Vector3(0, 13, -9), 50.0], [Vector3(-14, 8, 6), Vector3(-9, 9, -8), 46.0], [Vector3(17, 11, 4), Vector3(9, 11, -8), 46.0], [Vector3(24, 8, -8), Vector3(0, 8, -13), 60.0], [Vector3(0, 5, 4), Vector3(0, 6, -13), 70.0], [Vector3(0, 40, -8), Vector3(0, 5, -13), 60.0]]:
		main._camera.shot = func() -> Dictionary: return {from = view[0], to = view[1], fov = view[2]}
		main._camera.cine = 1.0
		await _hold(8)
		await _snap()


func _play() -> void:
	main.restart(int(OS.get_environment("SEED")) if OS.get_environment("SEED") else 5)
	main._camera.title = 0.0
	var bot := Bot.new()
	bot.rng.seed = 5
	if OS.get_environment("FURY"):
		main.titan.health = 820.0
	for i in 24 * 50:
		main.step(bot.think(main))
		main.player.health = 5
		await physics_frame
		if i % 50 == 49:
			await _snap()


func _motion() -> void:
	await _hold(60)
	for i in 16:
		await _hold(7)
		await _snap()


func _faces() -> void:
	await _hold(60)
	for i: int in [0, 1, 2, 3]:
		for side: float in [0.0, 1.0]:
			main._camera.shot = func() -> Dictionary:
				var h: Node3D = main.titan.heads[i]
				var way: Vector3 = h.look.rotated(Vector3.UP, 0.25 + side * 0.9)
				return {from = h.pos + way * 7.5 * h.size + Vector3.UP * 0.8, to = h.pos - h.look * 0.5, fov = 40.0}
			main._camera.cine = 1.0
			await _hold(6)
			await _snap()
	for x: float in [-1.0, 1.0]:
		main._camera.shot = func() -> Dictionary: return {from = Vector3(x * 13, 5, 2), to = Vector3(x * 9, 1.5, -8), fov = 50.0}
		await _hold(6)
		await _snap()


func _cut() -> void:
	await _hold(60)
	var h: Node3D = main.titan
	h._attack = h._strike.bind(h.heads[3])
	h._t = 0
	await _hold(62)
	h.take(h.heads[3].title(), 500.0, 0.0, false)
	for wait: int in [4, 20, 60, 140, 40, 40]:
		await _hold(wait)
		await _snap()
	h.take(h.heads[1].title(), 500.0, 0.0, false)
	await _hold(70)
	await _snap()
	main.burn(h.heads[1].pos, 2.0)
	for wait: int in [3, 30, 120]:
		await _hold(wait)
		await _snap()


func _kneel() -> void:
	await _hold(60)
	main.titan.take("body", 0.0, 200.0, false)
	for wait: int in [10, 30, 60, 110, 20, 40]:
		await _hold(wait)
		await _snap()


func _finale() -> void:
	await _hold(60)
	var h: Node3D = main.titan
	h._enraged = true
	h.health = 1.0
	h.take("body", 50.0, 0.0, false)
	for wait: int in [30, 60, 100]:
		await _hold(wait)
		await _snap()
	var input := Bot.idle()
	input.melee = true
	main.step(input)
	for i in 29:
		await _hold([12, 12, 7][i] if i < 3 else 18)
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
