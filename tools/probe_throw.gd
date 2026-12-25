extends SceneTree
const Bot = preload("res://tests/bot.gd")
var main: Node3D
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	var a := OS.get_cmdline_user_args()
	main.travel(main.stage_of(a[1]))
	main.restart(11)
	main._camera.title = 0.0
	main.titan._last = "roar"
	main.titan._pause = 1 << 30
	if "_hair_pause" in main.titan:
		main.titan._hair_pause = 1 << 30
	main.player.position = Vector3(2, 0, 8)
	for i in 110:
		main.step(Bot.idle())
	var him: Node3D = main.titan
	for thing: Dictionary in main.arena.columns + main.arena.cars:
		if thing.has("node"):
			thing.node.visible = false
	main.arena.columns.clear()
	main.arena.cars.clear()
	him._attack = him._hurl.bind([him.hands[1]]) if a[1] == "talos" else him._hurl
	him._t = 0
	if "_runs" in him:
		him._runs = 5
	var n := 0
	for i in 160:
		main.player.health = 5
		main.step(Bot.idle())
		if i % int(a[3]) == 0 and i >= int(a[4]) and n < 16:
			var at: Vector3 = him.center()
			if a[2] != "play":
				var side := 1.0 if a[1] == "talos" else -1.0
				var from: Vector3 = {side = Vector3(30 * side, 17, 14), front = Vector3(8 * side, 15, 34)}[a[2]]
				main._camera.shot = func() -> Dictionary: return {from = at + from, to = at + Vector3(0, 11.0 if a[1] == "talos" else 7.0, 3), fov = 50.0}
				main._camera.cine = 1.0
				main._camera.tick()
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(a[0] + "/p_%02d.png" % n)
			n += 1
	quit()
