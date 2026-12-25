extends SceneTree

const Bot = preload("res://tests/bot.gd")
const Referee = preload("res://tests/referee_medusa.gd")

var main: Node3D
var referee: Referee
var failures := 0


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	main.travel(main.stage_of("medusa"))
	await process_frame
	referee = Referee.new(main)
	await physics_frame
	await physics_frame
	var faults := {
		"in his own body | arm in torso": func() -> void: _hand().pos = main.titan._rig.chest * Vector3(0, 9.0, 0.5),
		"in his own body | tail in torso": func() -> void:
			_tail(8, _rig().chest * Vector3(-1.5, 9.0, 0.0))
			_tail(9, _rig().chest * Vector3(1.5, 9.0, 0.0)),
		"in a building | tail": func() -> void:
			_tail(3, Vector3(36, 2, -18))
			_tail(4, Vector3(36, 2, -21)),
		"in the road | tail": func() -> void: _tail(3, _rig().tail.joints[3] * Vector3(1, 0, 1) - Vector3(0, 0.8, 0)),
		"in an object | tail": func() -> void:
			_tail(3, main.arena.panels[0].pos + Vector3(-1.5, 1.6, 0))
			_tail(4, main.arena.panels[0].pos + Vector3(1.5, 1.6, 0)),
		"jumps | tail": func() -> void: _tail(2, _rig().tail.joints[2] + Vector3(0, 4.0 if referee.step % 40 > 20 else 0.0, 0)),
		"shakes | arm": func() -> void: _hand().pos.y += 0.5 * (referee.step % 2),
		"spins | head": func() -> void: _rig().head.basis = _rig().head.basis.rotated(Vector3.RIGHT, 2.0 if referee.step % 3 == 0 else 0.0),
		"stretches | arm": func() -> void: _hand().limb.lower.transform.basis.y *= 1.3,
		"elbow folds too far | arm": func() -> void: _hand().limb.lower.transform.basis.y = -_hand().limb.upper.transform.basis.y,
		"arm behind the back | arm": func() -> void: _hand().limb.upper.transform.basis.y = -_rig().chest.basis.z,
		"neck twists | head": func() -> void: _rig().head.basis = _rig().head.basis.rotated(Vector3.UP, 1.8),
		"tail bends too far": func() -> void: _tail(5, _rig().tail.joints[5] + Vector3(0, 9, 0)),
		"strike misses its circle | arm": func() -> void:
			if not main.titan._attack.is_valid():
				main.titan._t = 0
				main.titan._attack = main.titan._claw
			if _hand().resting:
				_hand().pos.x += 7.0,
		"strike misses its circle | tail": func() -> void:
			if not main.titan._attack.is_valid():
				main.titan._t = 0
				main.titan._attack = main.titan._crack
			if main.titan._striking:
				_tail(0, main.titan._tail_at(Referee.Rig.LINKS) + Vector3(0, 2.4, 0)),
	}
	_run(Callable(), "", 100)
	var clean := referee.found.keys()
	for title: String in faults:
		if clean.any(func(key: String) -> bool: return key.begins_with(title)):
			_fail("a calm Medusa already shows: " + title)
		if not _run(faults[title], title, 400):
			_fail("the referee missed a planted fault: " + title)
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(failures)


func _rig() -> Node3D:
	return main.titan._rig


func _hand() -> RefCounted:
	return _rig().hands[1]


func _tail(i: int, at: Vector3) -> void:
	_rig().tail.joints[i] = at


func _run(fault: Callable, check: String, steps: int) -> bool:
	main.restart(11)
	main.titan._pause = 1 << 30
	main.titan._hair_pause = 1 << 30
	main._camera.title = 0.0
	main.player.position = Vector3(3, 0, 2)
	for i in 60:
		main.step(Bot.idle())
	referee.start()
	for i in steps:
		main.step(Bot.idle())
		if fault.is_valid() and i > 60:
			fault.call()
		referee.watch()
		if check != "" and referee.found.keys().any(func(key: String) -> bool: return key.begins_with(check)):
			return true
	return false


func _fail(what: String) -> void:
	failures += 1
	printerr("  FAIL: " + what)
