extends SceneTree

const Player = preload("res://player.gd")

var main: Node3D
var failures := 0
var cursor := Vector2.ZERO


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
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
	print("FAILED %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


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
