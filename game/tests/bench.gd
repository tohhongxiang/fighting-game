extends SceneTree
const Bot = preload("res://tests/bot.gd")
const Lean = preload("res://lean.gd")

var main: Node3D
var bot := Bot.new()


func _initialize() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	var parts := _env("SIZE", "3840x2160").split("x")
	var size := Vector2i(int(parts[0]), int(parts[1]))
	if _env("FULL", "1") == "1":
		root.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		root.content_scale_size = size
		for i in 30:
			await process_frame
		if Lean.on():
			Lean.fit(root)
			root.scaling_3d_scale = Lean.LINES / size.y
	else:
		root.borderless = true
		root.size = size
	seed(7)
	main.travel(main.stage_of(_env("BOSS", "talos")))
	main.restart(1)
	main.titan.health = 900.0
	seed(7)
	physics_frame.connect(_step)
	for line in _env("TWEAK", "").split(";", false):
		var act := Expression.new()
		if act.parse(line, ["env", "sky", "vp", "rs", "main", "bench"]) != OK:
			print("BAD TWEAK ", line, act.get_error_text())
		act.execute([main.street.sky.env, main.street.sky, root, RenderingServer, main, self])
	var frames := int(_env("FRAMES", "600"))
	var shots := _env("SHOTS", "")
	var wall := []
	var cpu := []
	var gpu := []
	var physics := []
	var draw := []
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for i in int(_env("WARM", "240")):
		await process_frame
	var began := Time.get_unix_time_from_system()
	var last := Time.get_ticks_usec()
	for i in frames:
		await process_frame
		var now := Time.get_ticks_usec()
		wall.append((now - last) / 1000.0)
		last = now
		cpu.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		physics.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		draw.append(RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu())
		if shots != "" and i % 100 == 99:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s_%03d.png" % [shots, i + 1])
			last = Time.get_ticks_usec()
	var total := 0.0
	for t: float in wall:
		total += t
	for view: Viewport in [root] + root.find_children("*", "SubViewport", true, false):
		var row := []
		for kind in 2:
			for info in 3:
				row.append(RenderingServer.viewport_get_render_info(view.get_viewport_rid(), kind, info))
		print("VIEW ", view.name, " visible objects/tris/draws, shadow objects/tris/draws ", row)
	if _env("CENSUS", "") != "":
		census()
	if _env("WEIGH", "") != "":
		await weigh()
	print("SERIES ", ",".join(wall.slice(0, 80).map(func(t: float) -> String: return "%.1f" % t)))
	print("BENCH ", JSON.stringify({
		boss = main.stage.title, began = began, ended = Time.get_unix_time_from_system(), size = str(root.size) if DisplayServer.get_name() == "headless" else str(root.get_texture().get_image().get_size()), fps = snappedf(frames * 1000.0 / total, 0.1),
		wall = _mid(wall, 0.5), p99 = _mid(wall, 0.99), gpu = _mid(gpu, 0.5), draw = _mid(draw, 0.5), process = _mid(cpu, 0.5), physics = _mid(physics, 0.5),
		draws = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		objects = Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		tris = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		vram = snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 1.0),
		nodes = Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
	}))
	quit()


func stand(at: Vector3, pitch: float, yaw: float) -> void:
	var eye := Camera3D.new()
	eye.fov = main._camera.fov
	main.add_child(eye)
	eye.global_transform = Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0.0)), at)
	eye.make_current()


func hide(kind: String, title := "*") -> void:
	for node: Node in root.find_children(title, kind, true, false):
		node.visible = false


func every(kind: String, key: String, value: Variant) -> void:
	for node: Node in root.find_children("*", kind, true, false):
		node.set(key, value)


func plain(only := "") -> void:
	var flat := StandardMaterial3D.new()
	for node: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if (node is MeshInstance3D or node is MultiMeshInstance3D) and (only == "" or only in _look(node)):
			node.material_override = flat


func hush(look: String) -> void:
	for node: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if (node is MeshInstance3D or node is MultiMeshInstance3D) and look in _look(node):
			node.layers = 0


func weigh() -> void:
	physics_frame.disconnect(_step)
	main.process_mode = Node.PROCESS_MODE_DISABLED
	var groups := {}
	for node: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if node.is_visible_in_tree():
			var mesh: Mesh = node.mesh if node is MeshInstance3D else node.multimesh.mesh if node is MultiMeshInstance3D else null
			var key := "particles" if node is GPUParticles3D else "%s %s" % [_look(node).left(24), (mesh.resource_name if mesh else node.get_class())]
			groups.get_or_add(key, []).append(node)
	var whole := await _load()
	print("WEIGH visible %d shadow %d mirror %d" % whole)
	var rows := []
	for key: String in groups:
		var kept := []
		for node: GeometryInstance3D in groups[key]:
			kept.append(node.layers)
			node.layers = 0
		var less := await _load()
		for i in kept.size():
			groups[key][i].layers = kept[i]
		rows.append([whole[0] - less[0], whole[1] - less[1], whole[2] - less[2], groups[key].size(), key])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] + a[1] > b[0] + b[1])
	for row: Array in rows.slice(0, 45):
		print("WEIGH visible %7d shadow %7d mirror %7d nodes %4d  %s" % row)


func _load() -> Array:
	for i in 4:
		await process_frame
	var mirror: SubViewport = main.get_node("Reflection")
	return [RenderingServer.viewport_get_render_info(root.get_viewport_rid(), 0, 1), RenderingServer.viewport_get_render_info(root.get_viewport_rid(), 1, 1), RenderingServer.viewport_get_render_info(mirror.get_viewport_rid(), 0, 1)]


func census() -> void:
	var rows := {}
	for node: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = node.mesh if node is MeshInstance3D else node.multimesh.mesh if node is MultiMeshInstance3D else null
		if mesh == null or not node.is_visible_in_tree() or node.layers & 0xFFFFF == 0:
			continue
		var tris := 0
		for i in mesh.get_surface_count():
			var lists := mesh.surface_get_arrays(i)
			tris += (lists[Mesh.ARRAY_INDEX].size() if lists[Mesh.ARRAY_INDEX] else lists[Mesh.ARRAY_VERTEX].size()) / 3
		var many: int = node.multimesh.instance_count if node is MultiMeshInstance3D else 1
		var lods := 0
		if mesh is ArrayMesh and mesh.get_surface_count():
			lods = RenderingServer.mesh_get_surface(mesh.get_rid(), 0).get("lods", []).size()
		if node is MultiMeshInstance3D and node.multimesh.visible_instance_count >= 0:
			many = node.multimesh.visible_instance_count
		var key := "%s | %s | %d tris %d lods | %s" % [_look(node).left(40), node.get_class().left(9), tris, lods, node.get_path() if tris > 3000 else mesh.resource_name]
		var row: Array = rows.get_or_add(key, [0, 0, 0, 0, mesh.get_surface_count()])
		row[0] += 1
		row[1] += many
		row[2] += tris * many
		row[3] += tris * many if node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 0
	var keys := rows.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return rows[a][2] > rows[b][2])
	for key: String in keys:
		print("CENSUS %8d tris %5d nodes %6d copies %8d casting  %s" % [rows[key][2], rows[key][0], rows[key][1], rows[key][3], key])


func _look(node: GeometryInstance3D) -> String:
	var mesh: Mesh = node.mesh if node is MeshInstance3D else node.multimesh.mesh
	var paint: Material = node.material_override
	if paint == null and mesh and mesh.get_surface_count():
		paint = node.get_active_material(0) if node is MeshInstance3D else mesh.surface_get_material(0)
	var title := ""
	while paint:
		title += (paint.shader.resource_path.get_file().get_basename() if paint is ShaderMaterial else "standard") + "+"
		paint = paint.next_pass
	return title


func _env(key: String, other: String) -> String:
	return OS.get_environment(key) if OS.has_environment(key) else other


func _step() -> void:
	main.step(bot.think(main))
	main.player.health = 5


func _mid(list: Array, at: float) -> float:
	var sorted := list.duplicate()
	sorted.sort()
	return snappedf(sorted[int((sorted.size() - 1) * at)], 0.01)
