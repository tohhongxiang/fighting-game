extends SceneTree

const Player = preload("res://player.gd")

var main: Node3D
var failures := 0
var cursor := Vector2.ZERO


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	while main.loaded < main.STAGES.size():
		await process_frame
	await _frames(3)
	await _key(KEY_SPACE, true)
	await _frames(4)
	await _key(KEY_SPACE, false)
	_check(main.phase == main.Phase.FIGHT, "Space starts the fight")
	await _key(KEY_SPACE, true)
	await _frames(4)
	await _key(KEY_SPACE, false)
	_check(not main._camera.shot.is_valid(), "Space again skips the scene")
	main.titan._pause = 1 << 30
	await _frames(80)
	var from: Vector3 = main.player.position
	await _key(KEY_W, true)
	await _frames(15)
	await _key(KEY_W, false)
	_check(main.player.position.z < from.z - 1.0, "W moves toward the titan")
	await _key(KEY_SPACE, true)
	await _frames(2)
	_check(main.player.state == Player.State.ROLL, "Space rolls")
	await _key(KEY_SPACE, false)
	await _frames(40)
	var chest: Vector2 = main._camera.unproject_position(main.titan._torso.transform * Vector3(0, 4.6, 2.0))
	await _move(chest)
	_check(main._mouse_aim().y > 8.0, "the mouse aims at the chest: %s" % main._mouse_aim())
	var health: float = main.titan.health
	await _mouse(MOUSE_BUTTON_RIGHT, true)
	await _frames(6)
	await _mouse(MOUSE_BUTTON_RIGHT, false)
	await _frames(50)
	_check(main.titan.health < health, "right click shoots the chest")
	await _key(KEY_ESCAPE, true)
	await _frames(3)
	await _key(KEY_ESCAPE, false)
	_check(main.phase == main.Phase.PAUSED, "Esc pauses")
	await _key(KEY_V, true)
	await _frames(3)
	await _key(KEY_V, false)
	_check(not main.full_effects, "V turns shake off")
	await _lab()
	main.tree_exiting.connect(func() -> void: print("FAILED %d" % failures if failures else "ALL PASSED"))
	main._present(0)
	await _key(KEY_ESCAPE, true)
	await _frames(20)
	_check(false, "Esc closes the game on the start screen")
	quit(1)


func _press(key: Key) -> void:
	await _key(key, true)
	await _key(key, false)


func _lab() -> void:
	var lab: CanvasLayer = main.get_node("Lab")
	await _press(KEY_L)
	_check(lab.active and main.manual, "L opens the test lab")
	var button: Button = lab.dock.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Fist slam")[0]
	await _move(button.global_position + button.size / 2.0)
	await _mouse(MOUSE_BUTTON_LEFT, true)
	await _mouse(MOUSE_BUTTON_LEFT, false)
	_check(lab.attack == "slam" and main.titan._attack.get_method() == "_slam", "a click starts the fist slam")
	await _press(KEY_2)
	var angle: Vector2 = lab.view.angle
	await _move(Vector2(700, 400))
	await _mouse(MOUSE_BUTTON_LEFT, true)
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.position = cursor
	drag.relative = Vector2(80, 0)
	Input.parse_input_event(drag)
	await _frames(3)
	await _mouse(MOUSE_BUTTON_LEFT, false)
	_check(lab.view.current and lab.view.angle.x < angle.x, "a drag turns the boss camera")
	await _press(KEY_P)
	var at: int = lab.at
	await _press(KEY_PERIOD)
	_check(lab.at == at + 1, "a step shows the next frame")
	await _press(KEY_COMMA)
	await _press(KEY_COMMA)
	_check(lab.at == at - 1, "a step back shows the frame before")
	await _press(KEY_1)
	lab.perform("play")
	await _frames(5)
	var from: Vector3 = main.player.position
	await _key(KEY_D, true)
	await _frames(15)
	await _key(KEY_D, false)
	_check(main.player.position.x > from.x + 1.0, "the player moves the hero in the lab")
	await _press(KEY_L)
	_check(not main.manual and main.phase == main.Phase.START, "L goes back to the title")
	await _press(KEY_SPACE)
	_check(main.phase == main.Phase.FIGHT, "the game starts again after the lab")


func _check(ok: bool, what: String) -> void:
	print(("  ok: " if ok else "  FAIL: ") + what)
	failures += 0 if ok else 1


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _key(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = down
	Input.parse_input_event(event)
	await process_frame
	await _frames(2)


func _mouse(button: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	event.position = cursor
	event.global_position = cursor
	Input.parse_input_event(event)
	await _frames(3)


func _move(to: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	cursor = root.get_final_transform() * to
	event.position = cursor
	event.global_position = cursor
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await _frames(2)
