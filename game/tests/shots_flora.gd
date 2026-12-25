extends SceneTree

const Flora = preload("res://flora.gd")
const Build = preload("res://build.gd")
const ALL := ["oak", "willow", "banyan", "mangrove", "cypress", "pine", "dead"]
const SUN := Vector3(-38, -40, 0)

var folder := ""
var scene := ""
var shot := 0
var eye := Camera3D.new()
var land := Node3D.new()


func _initialize() -> void:
	folder = OS.get_cmdline_user_args()[0]
	scene = OS.get_cmdline_user_args()[1]
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("8fa3a8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("86b0c4")
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.ssao_enabled = true
	var world := WorldEnvironment.new()
	world.environment = env
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = SUN
	sun.light_color = Color("f3f1de")
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	root.add_child(sun)
	root.add_child(land)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(200, 200)
	Build.add(land, sheet, Build.paint(Color("6d756f")))
	root.add_child(eye)
	eye.fov = 45.0
	await process_frame
	await call("_" + scene)
	quit()


func _species() -> void:
	for i in ALL.size():
		for k in 2:
			var node := Flora.tree(ALL[i], 1 + k)
			node.position = Vector3(-36 + i * 12, 0, -16 * k)
			land.add_child(node)
	for x: float in [-30.0, -6.0, 18.0, 32.0]:
		await _see(Vector3(x, 6, 26), Vector3(x, 5, 0))
	for x: float in [-30.0, 18.0]:
		await _see(Vector3(x, 7, -44), Vector3(x, 5, -16))
	await _see(Vector3(-36, 6, 6), Vector3(-36, 8.5, 0))
	await _see(Vector3(-12, 1.6, 7), Vector3(-12, 2.0, 0))
	await _see(Vector3(0, 28, 34), Vector3(0, 3, -6))


func _small() -> void:
	var at := -8.0
	for kind: String in ["bush", "fern", "bloom"]:
		for i in 2:
			var node := Flora.bush(i, 1.8 if kind != "fern" else 1.3, kind)
			node.position = Vector3(at, 0, 0)
			land.add_child(node)
			at += 3.0
	for kind: String in ["bush", "cypress"]:
		var node := Flora.potted(1, 1.8 if kind == "bush" else 4.0, kind)
		node.position = Vector3(at, 0, 0)
		land.add_child(node)
		at += 3.0
	at = -9.0
	for kind: String in ["grass", "reeds", "lily", "duckweed", "litter", "fern"]:
		Flora.scatter(land, kind, Rect2(at, 4, 2.6, 2.6), 9, 3)
		at += 3.4
	Build.add(land, Build.box(Vector3(20, 7, 1)), Build.stone(Color("9aa19c")), Vector3(0, 3.5, -5))
	Flora.ivy(land, Transform3D(Basis(), Vector3(-9, 0, -4.5)), Vector2(8, 7), 4)
	Flora.ivy(land, Transform3D(Basis(), Vector3(1, 0, -4.5)), Vector2(8, 7), 5, true)
	await _see(Vector3(0, 5, 15), Vector3(0, 2, 0))
	await _see(Vector3(-5, 2.4, 6), Vector3(-5, 1, 0))
	await _see(Vector3(5, 2.4, 6), Vector3(6, 1, 0))
	await _see(Vector3(-4, 3.5, 10), Vector3(-4, 0, 5))
	await _see(Vector3(4, 3.5, 10), Vector3(4, 0, 5))
	await _see(Vector3(-4, 4, 1), Vector3(-4, 4, -5))
	await _see(Vector3(5, 4, 1), Vector3(5, 4, -5))
	await _see(Vector3(-5, 1.2, -3.6), Vector3(-5, 1.2, 0))


func _see(from: Vector3, to: Vector3) -> void:
	eye.look_at_from_position(from, to)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%d.png" % [folder, scene, shot])
	shot += 1
