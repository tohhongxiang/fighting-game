extends SceneTree

const Bot = preload("res://tests/bot.gd")
const VIEWS := {
	talos = [[], [Vector3(5, 15, 6), Vector3(0, 13, -12), 50.0], [Vector3(-11, 9, 0), Vector3(-6, 7, -12), 46.0], [Vector3(2, 18, 0), Vector3(0, 19, -13), 46.0], [Vector3(9, 4, -2), Vector3(3, 3, -13), 46.0], [Vector3(-13, 17, -28), Vector3(0, 13, -14), 50.0], [Vector3(-3, 11, 0), Vector3(-3, 11.5, -10), 34.0]],
	hydra = [[], [Vector3(6, 14, 6), Vector3(0, 13, -9), 50.0], [Vector3(-14, 8, 6), Vector3(-9, 9, -8), 46.0], [Vector3(17, 11, 4), Vector3(9, 11, -8), 46.0], [Vector3(1, 4, 5), Vector3(0, 4.5, -10), 50.0], [Vector3(6, 3.5, 0), Vector3(10.5, 1, -7), 50.0], [Vector3(19, 5, -1), Vector3(9, 5, -10), 34.0]],
	minotaur = [[], [Vector3(4, 9, 26), Vector3(0, 8, 0), 46.0], [Vector3(-9, 13, 14), Vector3(0, 9, 0), 40.0], [Vector3(3, 11, 17), Vector3(0, 10.5, 6), 36.0], [Vector3(14, 6, 15), Vector3(7, 4, 5), 46.0], [Vector3(-12, 13, -22), Vector3(0, 8, 0), 46.0], [Vector3(-13, 9, 12), Vector3(-6, 9, 1), 34.0]],
	medusa = [[], [Vector3(0, 13, 14), Vector3(0, 9, -8), 50.0], [Vector3(6, 14, 4), Vector3(0, 14, -6), 50.0], [Vector3(20, 12, 4), Vector3(0, 7, -8), 50.0], [Vector3(-8, 5, 4), Vector3(-5, 5, -5), 60.0], [Vector3(12, 6, 3), Vector3(4, 2, -8), 50.0], [Vector3(-2, 4, 6), Vector3(-1, 2, -5), 34.0]],
}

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
	var words := scene.split("_")
	main.travel(main.stage_of(words[0]))
	main.restart(11)
	main._camera.title = 0.0
	main.player.position = Vector3(3, 0, 7)
	if words.size() > 1 and words[1] in ["fury", "dire"]:
		main.titan.health = main.titan.MAX_HEALTH * 0.45
		main.titan._enraged = true
		main.titan._power = 1.0
	if words[0] == "talos" and words.size() > 1 and words[1] != "hurt":
		main.titan.hands[0].health = 20.0
		main.titan.hands[1].heat = 1.0
	var views: Array = VIEWS[words[0]]
	if words.size() > 1 and words[1] == "low":
		main.street._sun.light_energy = 0.0
		var lamp := SpotLight3D.new()
		lamp.spot_range = 60.0
		lamp.spot_angle = 50.0
		lamp.light_energy = 60.0
		lamp.shadow_enabled = true
		main.add_child(lamp)
		lamp.look_at_from_position(views[-1][1] + Vector3(-9, 5, 2.5), views[-1][1])
	for i in views.size():
		if OS.get_environment("ONLY") and not str(i) in OS.get_environment("ONLY").split(" "):
			continue
		if not views[i].is_empty():
			main._camera.shot = func() -> Dictionary: return {from = views[i][0], to = views[i][1], fov = views[i][2]}
			main._camera.cine = 1.0
		await _hold(100 if shot == 0 else 8, words)
		await _snap()
	quit()


func _hold(frames: int, words: PackedStringArray) -> void:
	for i in frames:
		main.titan._pause = 1 << 30
		if "_hair_pause" in main.titan:
			main.titan._hair_pause = 1 << 30
		main.step(Bot.idle())
		main.player.health = 5
		if words[0] == "talos" and words.size() > 1 and words[1] != "hurt":
			main.titan.hands[0].health = 20.0
			main.titan.hands[1].heat = 1.0
		if words.size() > 1 and words[1] == "dire":
			RenderingServer.global_shader_parameter_set("boss_dire", 1.0)
		if words.size() > 1 and words[1] == "hurt":
			match words[0]:
				"talos":
					main.titan.hands[0].health = 8.0
				"hydra":
					main.titan._trunk.paws[1].health = 0.0
				"minotaur":
					main.titan.parts.hooves = 0.0
				"medusa":
					main.titan._rig.hands[1].health = 0.0
		if words.size() > 1 and words[1] == "keres":
			main.titan.bleed = 200
		if words.size() > 1 and words[1] == "stone":
			main.titan._stone = 0.55
		await physics_frame


func _snap() -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%d.png" % [folder, scene, shot])
	shot += 1
