extends SceneTree

const Bot = preload("res://tests/bot.gd")
const Referee = preload("res://tests/referee_minotaur.gd")

var main: Node3D
var referee: Referee
var failures := 0


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	main.travel(main.stage_of("minotaur"))
	await process_frame
	referee = Referee.new(main)
	await physics_frame
	await physics_frame
	var f := func() -> Node3D: return main.titan.frame
	var faults := {
		"in his own body | arm in torso": func() -> void: _reach(0, f.call().chest * Vector3(0, 11.0, 0.5)),
		"in a building | arm": func() -> void: _reach(0, Vector3(-49, 6, -10)),
		"in the road | arm": func() -> void: _reach(0, f.call().at + Vector3(-7, -1.5, 5)),
		"in the road | head": func() -> void:
			if not main.titan._attack.is_valid():
				main.titan._attack = main.titan._gore
				main.titan._t = 0
			f.call().head.origin.y -= 8.0,
		"in an object | arm": func() -> void: _reach(0, main.arena.columns[0].pos + Vector3.UP * 3.0),
		"in an object | leg": func() -> void:
			var foot: RefCounted = f.call().feet[0]
			foot.pos = main.arena.walls[0].pos
			foot.hock = foot.pos + Vector3.UP * 2.0,
		"jumps | arm": func() -> void: _reach(0, f.call().hands[0].pos + Vector3(0, 3.0 if referee.step % 40 > 20 else 0.0, 0)),
		"shakes | arm": func() -> void: _reach(0, f.call().hands[0].pos + Vector3(0, 0.6 * (referee.step % 2), 0)),
		"stretches | arm": func() -> void: f.call().hands[1].limb.lower.transform.basis.y *= 1.3,
		"stretches | leg": func() -> void: f.call().feet[1].limb.lower.transform.basis.y *= 1.3,
		"foot slides": func() -> void: f.call().feet[1].pos.x += 0.05,
		"knee points away from the foot": func() -> void: f.call().feet[0].yaw += PI,
		"head breaks from the neck": func() -> void: f.call().look = Vector3(0, 1.6, 0),
		"palm faces outward | arm": func() -> void: f.call().hands[0].palm.basis = f.call().hands[0].palm.basis.rotated(Vector3.UP, PI),
		"in his own body | axe in torso": func() -> void:
			main.titan._break_axe()
			main.titan._blade_driven = true
			main.titan._blade = f.call().chest * Vector3(0, 11.0, 0.5)
			main.titan._point = f.call().chest.basis.x
			f.call().hands[0].pos = f.call().chest * Vector3(-2.4, 11.0, 0.5),
		"strike misses its circle": func() -> void:
			if not main.titan._attack.is_valid():
				main.titan._attack = main.titan._cleave
				main.titan._t = 0
				main.titan._runs = 0
				main.titan._begun = 0
			main.titan._blade.x += 4.0 * float(main.titan._t > 36),
	}
	_run(Callable(), "", 160)
	var clean := referee.found.keys()
	print(clean)
	for title: String in faults:
		if clean.any(func(key: String) -> bool: return key.begins_with(title)):
			_fail("a calm Minotaur already shows: " + title)
		if not _run(faults[title], title, 400):
			_fail("the referee missed a planted fault: " + title)
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(failures)


func _reach(i: int, at: Vector3) -> void:
	var hand: RefCounted = main.titan.frame.hands[i]
	hand.pos = at
	hand.limb.lower.transform.origin = (hand.limb.upper.transform.origin + at) * 0.5


func _run(fault: Callable, check: String, steps: int) -> bool:
	main.restart(11)
	main.titan._last = "roar"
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


func _fail(what: String) -> void:
	failures += 1
	printerr("  FAIL: " + what)
