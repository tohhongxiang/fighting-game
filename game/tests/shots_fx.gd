extends SceneTree

const Bot = preload("res://tests/bot.gd")
const Build = preload("res://build.gd")

var main: Node3D
var folder: String
var title: String
var shot := 0


func _initialize() -> void:
	folder = OS.get_cmdline_user_args()[0]
	title = OS.get_cmdline_user_args()[1]
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	main.travel(maxi(main.stage_of(OS.get_environment("STAGE")), 0))
	main.restart(11)
	main._camera.title = 0.0
	main.player.position = Vector3(9, 0, 12)
	await _hold(100)
	if OS.get_environment("NEAR"):
		main._camera.shot = func() -> Dictionary: return {from = Vector3(0, 9, 15), to = Vector3(0, 0, 3), fov = 45.0}
		main._camera.cine = 1.0
	await call("_" + title.get_slice("-", 0))
	quit()


func _hold(frames: int) -> void:
	for i in frames:
		main.titan._pause = 1 << 30
		main.step(Bot.idle())
		main.player.health = 5
		await physics_frame


func _snap() -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%d.png" % [folder, title, shot])
	shot += 1


func _marks() -> void:
	var fx: Node3D = main.hazards
	fx.crater(Vector3(-9, 0, 2), 3.2)
	fx.crater(Vector3(-1, 0, 2), 3.0, Build.MOLTEN)
	fx.scar("scorch", Vector3(7, 0, 1), Vector3.BACK, 3.5, Build.DANGER)
	fx.scar("claw", Vector3(-10, 0, 9), Vector3(0.3, 0, 1), 3.0)
	fx.scar("gouge", Vector3(-5, 0, 9), Vector3(-0.2, 0, 1), 3.0)
	fx.scar("split", Vector3(0, 0, 9), Vector3(0.4, 0, 1), 4.0, Build.GASH)
	fx.scar("crack", Vector3(5, 0, 8), Vector3.BACK, 3.0)
	for i in 50:
		fx.grind("axe", Vector3(12, 0, -4) + Vector3(sin(i * 0.06) * 6.0 - 3.0, 0, i * 0.26), 1.0, Build.DANGER)
		await _hold(1)
		if i in [4, 30]:
			await _snap()
	await _hold(200)
	await _snap()


func _warn() -> void:
	var fx: Node3D = main.hazards
	fx.warn_circle(Vector3(-11, 0, 3), 4.0, 60)
	fx.warn_circle(Vector3(-1, 0, 1), 2.4, 60, "warning", "lightning")
	fx.warn_circle(Vector3(4.5, 0, 1), 2.4, 60, "warning", "acid")
	fx.warn_circle(Vector3(10, 0, 1), 2.4, 60, "warning", "cold")
	fx.warn_rake(Vector3(-6, 0, 4), Vector3(4, 0, 9), 1.7, 60)
	fx.warn_rake(Vector3(8, 0, 6), Vector3(14, 0, 10), 1.5, 60, "warning", 0, "poison")
	fx.warn_lane(Vector3(0, 0, -5), 2.6, 1.0, 60)
	for i in 5:
		await _hold([4, 22, 22, 8, 3][i])
		await _snap()


func _crash() -> void:
	main.crash(Vector3(-2, 0, 4), 4.2, "", 0.9)
	for i in 9:
		await _hold([1, 1, 2, 4, 6, 10, 20, 40, 140][i])
		await _snap()


func _blast() -> void:
	main.gas_blast(Vector3(-2, 0, 4), 4.6)
	for i in 9:
		await _hold([1, 1, 2, 4, 6, 10, 20, 40, 140][i])
		await _snap()


func _fire() -> void:
	main.hazards.fire(Vector3(-6, 0, 4), 3.0, 200)
	main.hazards.fire(Vector3(2, 0, 6), 1.8, 200)
	for i in 6:
		await _hold([6, 20, 30, 1, 1, 190][i])
		await _snap()


func _despair() -> void:
	main.despair(main.titan.center())
	for i in 12:
		main.mood(1.0, minf(i / 6.0, 1.0))
		await _hold([1, 2, 3, 6, 10, 12, 14, 16, 20, 30, 40, 60][i])
		await _snap()


func _last() -> void:
	main.titan.health = main.titan.MAX_HEALTH * 0.24
	main.titan._pause = 0
	for i in 6:
		for k in [60, 60, 60, 80, 60, 60][i]:
			main.step(Bot.idle())
			main.player.health = 5
			await physics_frame
		await _snap()


func _fight() -> void:
	var bot := Bot.new()
	bot.rng.seed = 3
	for i in 3600:
		main.step(bot.think(main))
		main.player.health = 5
		main.titan.health = maxf(main.titan.health, 420.0)
		if i % 4 == 0:
			await process_frame
	main._camera.shot = Callable()
	await _hold(60)
	await _snap()
	main.titan.visible = false
	await _snap()
	main._camera.shot = func() -> Dictionary: return {from = Vector3(0, 34, 24), to = Vector3(0, 0, 2), fov = 50.0}
	main._camera.cine = 1.0
	await _hold(3)
	await _snap()
