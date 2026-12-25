extends SceneTree

const Bot = preload("res://tests/bot.gd")
const VIEWS := {side = Vector3(-6.4, 1.5, 0.0), front = Vector3(-1.6, 1.8, 6.2), back = Vector3(1.8, 4.6, -5.2), left = Vector3(6.4, 1.5, 0.0)}
const SCENES := {
	idle = [240, 20, 12], run = [70, 2, 18], start = [2, 3, 16], stop = [44, 3, 14], turn = [40, 3, 18], combo = [1, 2, 30], heavy = [54, 2, 24], charge = [1, 5, 16],
	swing = [1, 2, 24], roll = [30, 2, 24], shot = [20, 1, 16], runshot = [40, 2, 20], back = [40, 2, 18], hurt = [20, 2, 14], death = [2, 5, 24], first = [1, 1, 12], burn = [72, 3, 8], air = [1, 1, 48], airheavy = [44, 1, 36],
	launch = [1, 1, 20], brake = [39, 1, 20], reverse = [39, 1, 24], rollback = [19, 1, 30], rollcut = [6, 1, 30], recoil = [20, 1, 16], miss = [1, 1, 30], wade = [14, 2, 18],
}

var main: Node3D
var eye: Camera3D


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	var asked := OS.get_cmdline_user_args()
	var view := OS.get_environment("VIEW")
	for title in asked.slice(1):
		await _film(asked[0], title, view if view != "" else "side")
	quit()


func _film(folder: String, title: String, view: String) -> void:
	if title == "wade":
		main.travel(1)
	main.restart(11)
	main._camera.title = 0.0
	main.titan._last = "rake"
	main.titan._pause = 1 << 30
	for i in 60:
		main.step(Bot.idle())
	var hero: Node3D = main.player
	var foot: Vector3 = main.titan.feet[0].pos if "feet" in main.titan else Vector3(0, 0, -6)
	hero.position = {run = Vector3(10, 0, 9), turn = Vector3(8, 0, 6), runshot = Vector3(12, 0, 8), stop = Vector3(6, 0, 8), back = Vector3(0, 0, -2), launch = Vector3(8, 0, 6), brake = Vector3(8, 0, 6), reverse = Vector3(8, 0, 6), rollback = Vector3(8, 0, 6), rollcut = Vector3(8, 0, 6), miss = Vector3(8, 0, 6), wade = Vector3(12, 0, 9)}.get(title, foot + Vector3(1.0, 0, 6.5) if title in ["combo", "swing", "heavy", "charge", "burn", "first"] else Vector3(2, 0, 8))
	if title.begins_with("air"):
		hero.position = Vector3(0, 0, 0)
	hero.facing = Vector3.BACK if title.begins_with("air") else Vector3.LEFT if title in ["run", "runshot", "stop", "turn", "start", "launch", "brake", "reverse", "rollback", "rollcut", "miss", "wade"] else Vector3.FORWARD
	if view != "play":
		main.titan.visible = false
		main.arena.visible = false
		main.get_children().filter(func(n: Node) -> bool: return n is CanvasLayer or n is Control).map(func(n: Node) -> void: n.visible = false)
	for i in 30:
		main.step(Bot.idle())
	eye = Camera3D.new()
	main.add_child(eye)
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	eye.fov = float(OS.get_environment("FOV")) if OS.has_environment("FOV") else 34.0
	var way: Vector3 = hero.facing
	if view != "play":
		eye.make_current()
	var plan: Array = SCENES[title]
	var shot := 0
	for i in range(1, plan[0] + plan[1] * plan[2]):
		if title == "hurt" and i == 20 or title == "death" and i == 2:
			hero.health = 1 if title == "death" else 5
			hero.safe = 0
			main.hit_point(hero.position + Vector3(0, 0, -1), 3.0, "test")
			main._camera.shot = Callable() if view != "play" else main._camera.shot
			Engine.time_scale = 1.0
		main.step(_input(title, i, foot))
		if view != "play":
			var spot: Vector3 = hero.position * Vector3(1, 0.5, 1) + Vector3.UP * 1.15
			var turn := Basis(Vector3.UP, atan2(way.x, way.z))
			eye.look_at_from_position(spot + turn * VIEWS[view], spot)
		await physics_frame
		if i >= plan[0] and (i - plan[0]) % plan[1] == 0 and shot < plan[2]:
			await _snap("%s/%s_%d.png" % [folder, title, shot], view)
			shot += 1
	eye.free()
	main._camera.make_current()


func _input(title: String, i: int, foot: Vector3) -> Dictionary:
	var input := Bot.idle()
	input.aim = foot
	match title:
		"wade":
			input.move = Vector2.LEFT if i < 36 else Vector2.ZERO
		"run", "start", "launch":
			input.move = Vector2.LEFT
		"stop":
			input.move = Vector2.LEFT if i < 50 else Vector2.ZERO
		"brake", "reverse":
			input.move = Vector2.LEFT if i < 40 else Vector2.RIGHT if title == "reverse" else Vector2.ZERO
		"rollback":
			input.move = Vector2.LEFT if i < 20 else Vector2.RIGHT
			input.roll = i == 20
		"rollcut":
			input.aim = Vector3(-90, 0, 6)
			input.melee = i % 5 == 1 and i < 9
			input.move = Vector2.DOWN if i > 8 else Vector2.ZERO
			input.roll = i == 9
		"miss":
			input.aim = Vector3(-90, 0, 6)
			input.melee = i == 1
		"turn":
			input.move = Vector2.LEFT if i < 44 else Vector2(0, 1) if i < 62 else Vector2.RIGHT
		"combo":
			input.melee = i % 5 == 1 and i < 50
		"air":
			input.melee = i % 5 == 1 and i < 24
			input.aim = Vector3(0, 0, 100)
		"airheavy":
			input.melee = i == 1
			input.melee_held = i < 45
			input.aim = Vector3(0, 0, 100)
		"swing", "first":
			input.melee = i == 1
		"heavy", "charge", "burn":
			input.melee = i == 1
			input.melee_held = i < (66 if title == "heavy" else 200)
		"roll":
			input.move = Vector2.UP if i < (45 if OS.has_environment("HALT") else 90) else Vector2.ZERO
			input.roll = i == 30
		"shot", "recoil":
			input.shoot = i in [21]
			input.aim = main.titan.center() + Vector3.UP * 5
		"runshot":
			input.move = Vector2.LEFT
			input.shoot_held = i > 40
			input.aim = main.player.position + Vector3(-4, 3, -10)
		"back":
			input.move = Vector2.DOWN
			input.shoot_held = true
			input.aim = main.player.position + Vector3(0, 2, -10)
	return input


func _snap(path: String, view: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	if view == "play":
		var at: Vector2 = main._camera.unproject_position(main.player.position + Vector3.UP) * Vector2(picture.get_size()) / root.get_visible_rect().size
		picture = picture.get_region(Rect2i(clampi(int(at.x) - 200, 0, picture.get_width() - 400), clampi(int(at.y) - 160, 0, picture.get_height() - 320), 400, 320))
	else:
		picture = picture.get_region(Rect2i((picture.get_width() - picture.get_height()) / 2, 0, picture.get_height(), picture.get_height()))
	picture.save_png(path)
