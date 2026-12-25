extends SceneTree

const Bot = preload("res://tests/bot.gd")

var main: Node3D
var folder := ""
var scene := ""
var shot := 0

const VIEWS := {
	side = [Vector3(27, 9, 8), Vector3(0, 6, -5), 62.0], left = [Vector3(-27, 9, 8), Vector3(0, 6, -5), 62.0],
	near = [Vector3(17, 5, 12), Vector3(3, 4, -3), 58.0], front = [Vector3(0, 7, 22), Vector3(0, 6, -10), 62.0],
	top = [Vector3(0, 42, 4), Vector3(0, 0, -4), 60.0], ledge = [Vector3(15, 7, 5), Vector3(3, 2, -9), 60.0],
}


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	folder = OS.get_cmdline_user_args()[0]
	scene = OS.get_cmdline_user_args()[1]
	main.travel(1)
	_fresh(Vector3(3, 0, 12))
	var h: Node3D = main.titan
	var plans := {
		bite = [[8, 24, 36, 42, 46, 60], func() -> Callable: return h._strike.bind(h.heads[4])],
		chain = [[20, 38, 46, 60, 77, 90, 108, 130, 160], func() -> Callable: return h._chain],
		slam = [[10, 34, 52, 56, 60, 90], func() -> Callable: return h._slam],
		breath = [[12, 40, 60, 66, 74, 84, 100, 130, 160], func() -> Callable: return h._breath.bind(h.heads[4])],
		spit = [[14, 30, 48, 64, 78, 110], func() -> Callable: return h._spit.bind(h.heads[0])],
		fumes = [[14, 30, 48, 64, 90, 110], func() -> Callable: return h._fumes.bind(h.heads[5])],
		frost = [[14, 34, 50, 56, 70, 90, 100, 110, 130], func() -> Callable: return h._frost.bind(h.heads[3])],
		storm = [[14, 40, 64, 80, 82, 97, 114, 130, 146], func() -> Callable: return h._storm.bind(h.heads[1])],
		prism = [[14, 40, 70, 77, 84, 92, 100, 112, 130], func() -> Callable: return h._prism.bind(h.heads[2])],
		claw = [[14, 30, 46, 50, 54, 60, 90, 125, 150], func() -> Callable: return h._claw.bind(h._trunk.paws[1])],
		rend = [[14, 34, 50, 55, 58, 64, 70, 78, 110], func() -> Callable: return h._rend.bind(h._trunk.paws[0])],
		beam = [[14, 50, 70, 78, 90, 100, 118, 130, 150, 165, 190], func() -> Callable: return h._beam.bind(h.heads[2])],
		swipe = [[14, 34, 48, 54, 58, 62, 68, 74, 100], func() -> Callable: return h._swipe.bind(h._trunk.paws[1])],
		tide = [[14, 50, 74, 82, 92, 104, 116, 130, 150], func() -> Callable: return h._tide],
		quarry = [[20, 36, 42, 54, 64, 68, 90, 122, 130, 138, 148, 154], func() -> Callable: return h._quarry.bind(h.heads[4])],
		toss = [[14, 28, 32, 46, 56, 62, 72, 80, 86, 100], func() -> Callable: return h._toss.bind(h._trunk.paws[1], main.arena.cars[4])],
		sweep = [[14, 40, 56, 68, 80, 110], func() -> Callable: return h._sweep.bind(h.heads[4])],
		dive = [[14, 36, 70, 112, 122, 170], func() -> Callable: return h._dive],
		roar = [[12, 26, 32, 44, 60, 74], func() -> Callable: return h._roar],
		despair = [[10, 40, 70, 84, 96, 110, 119, 126, 136, 150, 166, 176], func() -> Callable: return h._despair],
		cascade = [[20, 40, 46, 58, 68, 80, 92, 104, 120, 140, 160, 172, 184, 200, 230, 280], func() -> Callable: return h._cascade],
		thrash = [[20, 44, 54, 62, 70, 80, 90, 100, 130, 150, 160, 170, 180, 200], func() -> Callable: return h._thrash],
		tempest = [[16, 24, 36, 50, 66, 80, 96, 110, 120, 138, 142, 150, 158, 170, 190], func() -> Callable: return h._tempest.bind(h._brewer(["acid"]), h._brewer(["fire"]))],
		gasp = [[20, 50, 90, 128], func() -> Callable: return h._gasp],
	}
	if plans.has(scene):
		if scene in ["claw", "swipe"]:
			main.player.position = Vector3(3, 0, 5)
		await _hold(120)
		if OS.get_environment("FURY"):
			h.health = 900.0
			h._enraged = true
			h._fury = true
			h._power = 1.0
		if OS.get_environment("LAST") or scene in ["cascade", "thrash", "tempest", "gasp"]:
			h.health = 600.0
			h._fury = true
			h._enraged = true
			h._dire = true
			h._power = 1.0
			h._dread = 1.0
			h._dread_to = 1.0
			h._ashore = 1.0
			h._ashore_to = 1.0
			for paw in h._trunk.paws:
				paw.ashore = 1.0
				paw.ashore_to = 1.0
			for thing: Dictionary in main.arena.columns:
				thing.node.visible = false
			main.arena.columns.clear()
			await _hold(70)
		elif scene == "despair":
			h.health = 700.0
		var view: Variant = VIEWS.get(OS.get_environment("VIEW"))
		if view:
			main._camera.shot = func() -> Dictionary: return {from = view[0], to = view[1], fov = view[2]}
			main._camera.cine = 1.0
			for thing: Dictionary in main.arena.columns + main.arena.towers:
				thing.node.visible = false
		var deed: Callable = plans[scene][1].call()
		if deed.get_method() in ["_strike", "_breath", "_spit", "_fumes", "_frost", "_storm"]:
			h._begin(deed.get_bound_arguments()[0], Callable(h, deed.get_method()))
		else:
			h._attack = deed
			h._t = 0
		var marks: Array = plans[scene][0]
		if OS.get_environment("SPAN"):
			var span := OS.get_environment("SPAN").split(" ")
			marks = range(int(span[0]), int(span[1]) + 1, int(span[2]))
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
	main.titan._solo_gap = 1 << 30
	main.player.position = at


func _title() -> void:
	main.phase = main.Phase.START
	main.player.visible = false
	main._camera.title = 1.0
	for i in 3:
		await _hold(40)
		await _snap()


func _stand() -> void:
	for spot: Vector3 in [Vector3(0, 0, 12), Vector3(-30, 0, -14), Vector3(21, 0, 14), Vector3(4, 0, 2), Vector3(-12, 0, 20), Vector3(31, 0, -4)]:
		main.player.position = spot
		await _hold(90)
		await _snap()


func _shock() -> void:
	await _hold(60)
	main.player.position = Vector3(14, 0, 4)
	await _hold(30)
	main.arena.shot(main.arena.towers[1].pos + Vector3.ONE, main.arena.towers[1].pos)
	for wait: int in [4, 14, 14, 3, 5, 12, 30, 40, 60]:
		await _hold(wait)
		await _snap()


func _body() -> void:
	await _look([[Vector3(0, 2.5, 3), Vector3(0, 4, -12), 60.0], [Vector3(20, 12, 4), Vector3(2, 5, -13), 50.0], [Vector3(-8, 3, 1), Vector3(-2, 4, -12), 60.0], [Vector3(18, 16, -32), Vector3(0, 5, -15), 50.0], [Vector3(6, 3.5, 0), Vector3(10.5, 1, -7), 50.0], [Vector3(0, 30, -14), Vector3(0, 5, -13), 60.0]])


func _intro() -> void:
	main.travel(1)
	main.phase = main.Phase.START
	main.player.visible = false
	main._camera.title = 1.0
	await _hold(30)
	var input := Bot.idle()
	input.roll = true
	main.step(input)
	main.player.visible = true
	for wait: int in [20, 24, 20, 16, 14, 10, 14, 14, 14, 16, 12, 12, 8, 8, 6, 8, 20, 22, 14, 16, 8, 5, 5, 4, 12, 14, 20, 30]:
		await _hold(wait)
		await _snap()


func _grip() -> void:
	await _look([[Vector3(5, 3.6, 1), Vector3(10.5, 0.8, -6), 46.0], [Vector3(16, 2.2, -1.5), Vector3(10.4, 1.0, -6), 46.0], [Vector3(10.4, 6.5, -0.5), Vector3(10.4, 0.5, -5.6), 46.0]])


func _water() -> void:
	await _hold(60)
	main._camera.shot = func() -> Dictionary: return {from = Vector3(17, 7, 1), to = Vector3(2, 0, -14), fov = 52.0}
	main._camera.cine = 1.0
	await _hold(6)
	await _snap()
	main.titan._attack = main.titan._dive
	main.titan._t = 0
	for wait: int in [14, 10, 14, 30, 30, 16, 12, 12, 14, 20, 40]:
		await _hold(wait)
		await _snap()


func _chest() -> void:
	main.player.position = Vector3(2, 0, -4)
	await _look([[Vector3(1, 4, 5), Vector3(0, 4.5, -10), 50.0], [Vector3(9, 6, 2), Vector3(0, 5, -12), 50.0], [Vector3(-10, 3, 0), Vector3(-1, 4.5, -12), 50.0]])


func _close() -> void:
	await _look([[Vector3(6, 14, 6), Vector3(0, 13, -9), 50.0], [Vector3(-14, 8, 6), Vector3(-9, 9, -8), 46.0], [Vector3(17, 11, 4), Vector3(9, 11, -8), 46.0], [Vector3(24, 8, -8), Vector3(0, 8, -13), 60.0], [Vector3(0, 5, 4), Vector3(0, 6, -13), 70.0], [Vector3(0, 40, -8), Vector3(0, 5, -13), 60.0]])


func _look(views: Array) -> void:
	await _hold(60)
	for view: Array in views:
		main._camera.shot = func() -> Dictionary: return {from = view[0], to = view[1], fov = view[2]}
		main._camera.cine = 1.0
		await _hold(8)
		await _snap()


func _bank() -> void:
	main.player.position = Vector3(3, 0, 6)
	await _look([[Vector3(-14, 5, 16), Vector3(-24, 3, 2), 55.0], [Vector3(20, 6, 9), Vector3(30, 5, -2), 55.0], [Vector3(-4, 3, 7), Vector3(-10, 0, 1), 50.0], [Vector3(9, 2.2, 3.5), Vector3(6, 1.2, -2.4), 45.0], [Vector3(-20, 6, 3), Vector3(-24, 0.5, -12), 55.0], [Vector3(17, 11, 4), Vector3(27, 9.6, -4.4), 40.0], [Vector3(-8, 4, 14), Vector3(-11.5, 3.6, 6), 50.0], [Vector3(-14, 10, -4), Vector3(-20, 4, -36), 60.0], [Vector3(14, 10, -4), Vector3(16, 4, -40), 60.0]])


func _hollow() -> void:
	await _look([[Vector3(18, 8, 3), Vector3(30, 7.0, -1), 50.0], [Vector3(23.5, 6, -4), Vector3(30, 7.4, -1), 55.0], [Vector3(-6, 7, 15), Vector3(-30, 5, 12), 50.0], [Vector3(-23.5, 5, 9), Vector3(-26.5, 10.5, 1), 50.0], [Vector3(24.5, 1.4, 21.5), Vector3(20, 0.6, 10), 45.0]])
	main.player.position = Vector3(16, 0, 3)
	main._camera.cine = 0.0
	main._camera.shot = Callable()
	await _hold(60)
	await _snap()


func _felled() -> void:
	main.player.position = Vector3(18, 0, 6)
	main._camera.shot = func() -> Dictionary: return {from = Vector3(8, 7, 17), to = Vector3(21, 4, 0), fov = 60.0}
	main._camera.cine = 1.0
	await _hold(40)
	main.arena.shake(Vector3(29, 0, 4), 2.0)
	for wait: int in [6, 10, 10, 5, 8, 14, 25, 30]:
		await _hold(wait)
		await _snap()


func _burning() -> void:
	main.player.position = Vector3(-14, 0, 9)
	main._camera.shot = func() -> Dictionary: return {from = Vector3(-8, 8, 19), to = Vector3(-21, 4, 0), fov = 55.0}
	main._camera.cine = 1.0
	await _hold(40)
	main.arena.light_near(Vector3(-25, 0, 3), 1.5)
	for wait: int in [6, 8, 8, 6, 3, 4, 12, 24, 40, 50, 40, 25]:
		await _hold(wait)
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
	h._begin(h.heads[3], h._strike)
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


func _pond() -> void:
	main.player.position = Vector3(16, 0, 4)
	await _look([[Vector3(12, 5, -2), Vector3(24, -1, -13), 50.0], [Vector3(26, 9, -4), Vector3(8, 0, -20), 55.0], [Vector3(-26, 3, -9), Vector3(-6, 1, -17), 55.0], [Vector3(-14, 16, 6), Vector3(-22, 0, -12), 50.0], [Vector3(0, 26, 2), Vector3(0, 0, -20), 60.0], [Vector3(20, 2.2, -1), Vector3(14, 0, -14), 55.0]])


func _wake() -> void:
	await _hold(60)
	main._camera.shot = func() -> Dictionary: return {from = Vector3(25, 7, -8), to = Vector3(15, 0, -20), fov = 60.0}
	main._camera.cine = 1.0
	main.player.position = Vector3(20, 0, 4)
	await _hold(50)
	for i in 4:
		await _hold(8)
		await _snap()
	for i in 5:
		main.street.ripple(Vector3(18, 0, -16), 1.0) if i == 0 else null
		await _hold(9)
		await _snap()


func _pools() -> void:
	main.hazards.clear(["pool"])
	main.arena.position.y = -60.0
	main.player.position = Vector3(20, 0, 14)
	for i in 4:
		main.hazards.patch(["acid", "water", "ice", "gas"][i], Vector3(-10.5 + 7.0 * i, 0, 6.0), 3.2, 9000)
	await _hold(60)
	await _look([[Vector3(0, 13, 19), Vector3(0, 0, 5), 50.0], [Vector3(-3, 4, 13), Vector3(-6, 0, 5), 55.0], [Vector3(6, 4, 13), Vector3(4, 0, 5), 55.0], [Vector3(20, 6, 9), Vector3(30, 2.5, -2), 50.0]])
	main._camera.shot = func() -> Dictionary: return {from = Vector3(12, 5, 8), to = Vector3(6, 2, -4), fov = 55.0}
	main.hazards.glob(Vector3(0, 6, -6), Vector3(8, 0, 2), 40, "acid", 3.0)
	main.plunge(Vector3(3, 0, -8), 6.0, 1.0)
	for i in 5:
		await _hold(7)
		await _snap()
