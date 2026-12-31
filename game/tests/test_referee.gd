extends SceneTree

const Bot = preload("res://tests/bot.gd")
const Referee = preload("res://tests/referee.gd")

var main: Node3D
var referee: Referee
var failures := 0


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	referee = Referee.new(main)
	await physics_frame
	await physics_frame
	var faults := {
		"in a building": func() -> void: main.titan._torso.position = Vector3(30, 12, -20),
		"in the road: forearm": func() -> void:
			main.titan.hands[0].arm.lower.position.y = 5.5
			_aim(main.titan.hands[0].arm, Vector3.DOWN, Vector3.DOWN),
		"in the road: fist": func() -> void: main.titan.hands[0].fist.position.y = -1.0,
		"in an object": func() -> void: main.titan.feet[0].sole.position = main.arena.cars[0].pos,
		"in his own body": func() -> void: main.titan.hands[0].fist.position = main.titan._torso.position + Vector3.UP * 5.0,
		"jumps: once": func() -> void: main.titan.hands[0].fist.position.y += 3.0 if referee.step % 40 > 20 else 0.0,
		"jumps: there and back": func() -> void: main.titan.hands[0].fist.position.y += 3.0 if referee.step % 4 == 0 else 0.0,
		"shakes": func() -> void: main.titan.hands[0].arm.lower.position.y += 0.4 * (referee.step % 2),
		"spins": func() -> void: main.titan.hands[0].arm.upper.rotate_object_local(Vector3.UP, 2.0 if referee.step % 3 == 0 else 0.0),
		"stretches": func() -> void: main.titan.hands[0].arm.lower.scale.y = 1.3,
		"foot slides": func() -> void: main.titan.feet[1].sole.position.x += 0.2 * (referee.step % 30),
		"elbow bends backward": func() -> void: _aim(main.titan.hands[0].arm, Vector3.DOWN, Vector3(0, -0.3, -1)),
		"elbow folds too far": func() -> void: _aim(main.titan.hands[0].arm, Vector3.DOWN, Vector3(0, 1, 0.1)),
		"arm behind the back": func() -> void: _aim(main.titan.hands[0].arm, Vector3.FORWARD, Vector3.FORWARD),
		"elbow points the wrong way": func() -> void: _raise(),
		"elbow in his chest": func() -> void: main.titan.hands[0].arm.lower.position = main.titan._torso.transform * Vector3(-1, 5, 0),
		"wrist comes off": func() -> void: main.titan.hands[0].fist.position += main.titan.hands[0].arm.lower.basis.x,
		"wrist breaks": func() -> void: main.titan.hands[0].fist.rotate_object_local(Vector3.RIGHT, 1.3),
		"knee points away from the foot": func() -> void: _aim(main.titan.feet[0].leg, Vector3(0, -1, -0.8), Vector3(0, -1, 0.8)),
		"knee folds too far": func() -> void: _aim(main.titan.feet[0].leg, Vector3.DOWN, Vector3(0, 1, -0.1)),
		"ankle breaks": func() -> void: main.titan.feet[0].sole.rotate_object_local(Vector3.RIGHT, 1.6),
		"neck twists": func() -> void: main.titan._head.rotation.y = 2.0,
		"waist twists": func() -> void: main.titan._torso.rotation.y = 2.2,
		"hero in his body": func() -> void: main.player.position = main.titan.feet[0].sole.position,
		"hero in a wall": func() -> void: main.player.position = Vector3(31, 0, -20),
		"hero in an object": func() -> void: main.player.position = main.arena.columns[0].pos,
		"hero leaves the arena": func() -> void: main.player.position = Vector3(0, 0, 34),
		"hero off the screen": func() -> void: main.player.position = main._camera.position + Vector3(0, 0, -2),
		"hero off the screen: behind the camera": func() -> void: main._camera.rotation.y = PI,
		"hero hidden by a building": func() -> void: main._camera.position = Vector3(40, 10, -20),
		"the camera is blocked": func() -> void: main._camera.position = main.arena.columns[0].pos + Vector3(0, 4, 3),
		"strike misses its circle": func() -> void:
			if main.titan._attack.is_null():
				main.titan._attack = main.titan._slam.bind(main.titan.hands[1])
				main.titan._t = 0
			main.titan.hands[1].fist.position.x += 6.0,
		"hit without a warning": func() -> void:
			if referee.step == 90:
				main.player.health -= 1,
		"he does nothing": func() -> void: pass,
		"not a number": func() -> void: main.titan._torso.position.x = NAN,
	}
	for check: String in Referee.LIMITS:
		if not faults.keys().any(func(title: String) -> bool: return title.begins_with(check)):
			_fail("no planted fault for: " + check)
	_run(Callable(), "", 100)
	var clean := referee.found.keys()
	for title: String in faults:
		var check := title.get_slice(":", 0)
		if clean.any(func(key: String) -> bool: return key.begins_with(check)):
			_fail("a calm titan already shows: " + check)
		if not _run(faults[title], check, 600):
			_fail("the referee missed a planted fault: " + title)
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(failures)


func _run(fault: Callable, check: String, steps: int) -> bool:
	main.restart(11)
	main.titan._pause = 1 << 30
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


func _aim(limb: RefCounted, top: Vector3, low: Vector3) -> void:
	for pair: Array in [[limb.upper, top], [limb.lower, low]]:
		var way: Vector3 = pair[1].normalized()
		pair[0].basis = Basis(Quaternion(Vector3.UP, way)) if way.y > -0.99 else Basis(Vector3.RIGHT, PI)


func _raise() -> void:
	var hand: RefCounted = main.titan.hands[0]
	var root: Vector3 = hand.arm.upper.position
	var turn: Basis = main.titan._torso.basis * Basis.from_scale(Vector3(-1, 1, 1))
	hand.arm.lower.position = root + turn * Vector3(0.5, 4.5, -4.0)
	hand.fist.position = root + turn * Vector3(1.0, 11.0, 0)
	hand.arm.lower.basis = Basis(Quaternion(Vector3.UP, (hand.fist.position - hand.arm.lower.position).normalized()))


func _fail(what: String) -> void:
	failures += 1
	printerr("  FAIL: " + what)
