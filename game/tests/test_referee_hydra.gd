extends SceneTree

const Bot = preload("res://tests/bot.gd")
const Referee = preload("res://tests/referee_hydra.gd")

var main: Node3D
var referee: Referee
var failures := 0


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	main.travel(1)
	await process_frame
	referee = Referee.new(main)
	await physics_frame
	await physics_frame
	var faults := {
		"in his own body | neck in neck": func() -> void: _shift(0, _neck(1).joints[3] - _neck(0).joints[3]),
		"in his own body | head in head": func() -> void:
			main.titan.heads[0].skull.position = main.titan.heads[1].skull.position,
		"in a building | neck": func() -> void: _shift(0, Vector3(-30, 0, 6)),
		"in the road | head": func() -> void: main.titan.heads[4].skull.position = Vector3(8, -0.6, 4),
		"in an object | head": func() -> void: main.titan.heads[4].skull.position = main.arena.cars[1].pos + Vector3.UP,
		"jumps | neck": func() -> void: _shift(0, Vector3(0, 3.0 if referee.step % 40 > 20 else 0.0, 0)),
		"shakes | neck": func() -> void: _shift(0, Vector3(0, 0.4 * (referee.step % 2), 0)),
		"spins | head": func() -> void: main.titan.heads[0].skull.rotate_object_local(Vector3.UP, 2.0 if referee.step % 3 == 0 else 0.0),
		"neck bends too far": func() -> void: _neck(0).joints[3] += Vector3(0, 0, 7),
		"neck leaves the body": func() -> void: _shift(2, Vector3(0, 0, 9)),
		"head breaks from the neck": func() -> void: main.titan.heads[2].look = Vector3(0, -0.2, -1).normalized(),
		"shakes | arm": func() -> void: main.titan._trunk.paws[0].pos.y += 0.5 * (referee.step % 2),
		"stretches | arm": func() -> void: main.titan._trunk.paws[1].limb.lower.transform.basis.y *= 1.3,
		"strike misses its circle": func() -> void:
			if not main.titan.heads[3].deed.is_valid():
				main.titan._begin(main.titan.heads[3], main.titan._strike)
			if main.titan.heads[3].resting:
				main.titan.heads[3].pos.x += 6.0,
	}
	_run(Callable(), "", 100)
	var clean := referee.found.keys()
	for title: String in faults:
		if clean.any(func(key: String) -> bool: return key.begins_with(title)):
			_fail("a calm Hydra already shows: " + title)
		if not _run(faults[title], title, 400):
			_fail("the referee missed a planted fault: " + title)
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(failures)


func _neck(i: int) -> RefCounted:
	return main.titan.heads[i].neck


func _shift(i: int, by: Vector3) -> void:
	for k in _neck(i).joints.size():
		_neck(i).joints[k] += by


func _run(fault: Callable, check: String, steps: int) -> bool:
	main.restart(11)
	main.titan._pause = 1 << 30
	main.titan._solo_gap = 1 << 30
	main._camera.title = 0.0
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
