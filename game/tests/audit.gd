extends SceneTree

const WildBot = preload("res://tests/wild_bot.gd")
const Build = preload("res://build.gd")
const Referee = preload("res://tests/referee.gd")

const LONGEST := 60 * 75
const AFTERMATH := 200
const CLOSE := 17.0
const BEFORE := 2
const STARTS := [1.0, 1.0, 0.75, 0.52, 0.5, 0.27, 0.25, 0.04]

var main: Node3D
var referee: Referee
var eye: Camera3D
var mark: MeshInstance3D
var shots: Array


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	physics_interpolation = false
	root.add_child(main)
	await process_frame
	var boss := OS.get_environment("BOSS")
	main.travel(main.stage_of(boss))
	await process_frame
	var own := "res://tests/referee_%s.gd" % boss
	referee = load(own).new(main) if ResourceLoader.exists(own) else Referee.new(main)
	await physics_frame
	await physics_frame
	var asked := OS.get_cmdline_user_args()
	if asked[0] == "play":
		await _play_many(int(asked[1]), int(asked[2]), asked[3])
	else:
		await _shoot_all(JSON.parse_string(FileAccess.get_file_as_string(asked[1])), asked[2])
	quit()


func _play_many(first: int, count: int, path: String) -> void:
	var games := []
	for number in range(first, first + count):
		await _game(number, LONGEST)
		games.append({game = number, steps = referee.step, found = referee.found})
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({games = games, seen = referee.seen}))


func _shoot_all(rows: Array, folder: String) -> void:
	main.get_children().filter(func(n: Node) -> bool: return n.get_script() == main.Hud).map(func(n: Node) -> void: n.visible = false)
	eye = Camera3D.new()
	root.add_child(eye)
	mark = Build.add(root, Build.ball(0.35), Build.paint(Color("ff00ff"), true), Vector3.ZERO)
	mark.material_override.no_depth_test = true
	var games := {}
	for row: Dictionary in rows:
		games.get_or_add(int(row.game), []).append(row)
	for number: int in games:
		shots = games[number]
		await _game(number, shots.reduce(func(most: int, row: Dictionary) -> int: return maxi(most, int(row.step)), 0), folder)


func _shoot(folder: String) -> void:
	for row: Dictionary in shots:
		var at := Vector3(row.at[0], row.at[1], row.at[2])
		if referee.step == int(row.step) - BEFORE:
			await _snap(at, 1.0, "%s/%d_before.jpg" % [folder, row.id])
		if referee.step != int(row.step):
			continue
		if not referee.found.has(row.key) or absf(referee.found[row.key].value - row.value) > 0.01:
			printerr("REPLAY DIFFERS: ", row.key)
		main._camera.make_current()
		mark.visible = false
		await _save("%s/%d_play.jpg" % [folder, row.id])
		await _snap(at, 1.0, "%s/%d_close.jpg" % [folder, row.id])
		await _snap(at, -1.0, "%s/%d_side.jpg" % [folder, row.id])


func _snap(at: Vector3, side: float, path: String) -> void:
	var best := Vector3.INF
	for turn: float in [0.7, 0.2, 1.2, 1.7, 2.4, 3.1]:
		var from := at + Vector3(sin(turn * side), 0.35, cos(turn * side)) * CLOSE
		from.y = maxf(from.y, 1.5)
		var ray := PhysicsRayQueryParameters3D.create(from, at.move_toward(from, 3.0), Referee.WORLD)
		ray.hit_from_inside = true
		if main.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			best = from
			break
	eye.look_at_from_position(best if best != Vector3.INF else at + Vector3(0, CLOSE, 1), at)
	eye.make_current()
	mark.visible = true
	mark.position = at
	await _save(path)


func _save(path: String) -> void:
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(path)


func _game(number: int, last_step: int, folder := "") -> void:
	seed(number)
	main.restart(number)
	main._camera.title = 0.0
	var bot := WildBot.new()
	bot.rng.seed = number
	main.titan.health *= STARTS[bot.rng.randi() % STARTS.size()]
	var mortal := bot.rng.randf() < 0.2
	main.player.position = bot.somewhere(main)
	referee.start()
	var over := 0
	while referee.step < last_step and over < AFTERMATH:
		var input := bot.think(main)
		input.roll = input.roll and main.phase == main.Phase.FIGHT
		main.step(input)
		referee.watch()
		if folder != "":
			await _shoot(folder)
		if not mortal and main.player.health < 5:
			main.player.health = 5
			referee._health = 5
		over += int(main.phase != main.Phase.FIGHT)
		if referee.step % 60 == 0:
			await process_frame
