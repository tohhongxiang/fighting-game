extends SceneTree

const Lab = preload("res://lab/lab.gd")
const Acts = preload("res://lab/acts.gd")

var main: Node3D
var lab: Lab
var failures := 0


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	lab = Lab.new()
	lab.main = main
	main.add_child(lab)
	await process_frame
	lab.set_physics_process(false)
	lab.open()
	var asked := OS.get_cmdline_user_args()
	for stage: Dictionary in main.STAGES:
		if asked.is_empty() or stage.title.to_lower() in asked:
			lab.travel(main.STAGES.find(stage))
			await _attacks(stage.title)
			await _rewind(stage.title)
			await _events(stage.title)
			await _fight(stage.title)
			await _empty(stage.title)
			await _broken(stage.title)
			await _controls(stage.title)
	if asked.is_empty() or "hero" in asked:
		await _hero()
	lab.close()
	_check(not main.manual and main.phase == main.Phase.START and Engine.physics_ticks_per_second == 60 and main.titan.visible, "closing gives the game back")
	main.manual = true
	print("ALL PASSED" if failures == 0 else "%d FAILURES" % failures)
	quit(failures)


func _check(good: bool, what: String) -> void:
	if not good:
		failures += 1
		print("FAIL: ", what)


func _run(frames: int) -> void:
	for i in frames:
		lab._physics_process(0.0)


func _attacks(boss: String) -> void:
	var book: Dictionary = Acts.BOSSES[boss]
	for row: Array in book.attacks + book.moments + Acts.MOMENTS:
		for level in range(row[3].x, row[3].y + 1):
			for side in 2 if book.has("sides") and row in book.attacks else 1:
				lab.acts.side = side
				lab.acts.level = level
				lab.loop = false
				lab.pick(row[0])
				var name_ := "%s %s, phase %d, side %d" % [boss, row[0], level, side]
				_check(main.titan._enraged == (level > 0) and main.titan._dire == (level > 1), name_ + ": wrong phase")
				for i in 40:
					_run(1 if not lab.acts.busy() or i < 3 else 0)
				_check(lab.acts.busy(), name_ + ": does not start")
				if row[3] == Acts.ANY and row in book.attacks and boss != "Hydra" and not row[0] in Acts.HAIR:
					_check(main.titan._last == row[0], name_ + ": another attack runs: " + main.titan._last)
				var left := 1500
				var deeds := {}
				while not lab.paused and left > 0:
					_run(1)
					deeds[String(main.titan._attack.get_method())] = true
					left -= 1
				_check(left > 0, name_ + ": never ends")
				_check(row[0] != "charge" or boss != "Talos" or not deeds.has("_recoil") and main.arena.columns.size() == 6, name_ + ": a column stops the charge")
				print("%s: %d frames, %s, hits %s" % [name_, lab.at, deeds.keys(), lab.hits])
				await process_frame
	lab.loop = true
	lab.acts.side = 1


func _state() -> Array:
	return [main.titan.center(), main.player.position, main.titan._t, main.hazards._items.size(), main.titan.targets().map(func(t: Dictionary) -> Vector3: return t.pos)]


func _rewind(boss: String) -> void:
	for level in 3:
		lab.acts.level = level
		lab.pick({Talos = "slam", Hydra = "claw", Minotaur = "stomp", Medusa = "sweep"}[boss])
		_run(50)
		lab.deed(["break", Acts.BOSSES[boss].parts[0][0], 0])
		_run(20)
		var then := _state()
		_run(25)
		lab.seek(70)
		_run(1)
		_check(lab.at == 70 and _state() == then, "%s, phase %d: a rewind shows the same frame: %s, %s" % [boss, level, then.slice(0, 4), _state().slice(0, 4)])
		await process_frame


func _things() -> Array:
	return main.hazards._items.map(func(i: Dictionary) -> int: return i.node.get_instance_id()) + main.arena.cars.map(func(c: Dictionary) -> int: return c.node.get_instance_id())


func _events(boss: String) -> void:
	lab.acts.level = 0
	lab.attack = ""
	lab.run()
	for row: Array in Acts.BOSSES[boss].arena + Acts.BOSSES[boss].parts.map(func(p: Array) -> Array: return ["break", p[1], p[0], p[2] if p.size() > 2 else 0]):
		var before := _things()
		lab.deed([row[0]] + row.slice(2))
		_run(2)
		_check(_things().any(func(t: Variant) -> bool: return not t in before) or row[1] in ["Burn the stumps", "Statue flies"], "%s: %s does something" % [boss, row[1]])
		_run(100)
		await process_frame
	for part: Array in Acts.BOSSES[boss].parts:
		lab.deed(["break", part[0], part[2] if part.size() > 2 else 0])
		_run(2)
	for row: Array in Acts.BOSSES[boss].attacks:
		lab.deed(["start", row[0]])
		_run(30)
	for row: Array in Acts.GROUND:
		lab.deed([row[0]] + row.slice(2))
		_run(30)
	for ill: String in main.Player.ILLS:
		lab.deed(["ill", ill])
		_run(20)
		_check(main.player.ills.has(ill), "%s: she suffers from %s" % [boss, ill])
	for place: String in Acts.PLACES:
		lab.deed(["place", place])
		_run(5)
	_check(main.titan.health > 0.0 and main.player.health == main.Player.MAX_HEALTH, boss + ": health is endless")
	await process_frame


func _fight(boss: String) -> void:
	for level in 3:
		lab.reach(level)
		lab.perform("bot")
		lab.let(true)
		var seen := {}
		for i in 900:
			_run(1)
			seen[main.titan._last] = true
			if i % 100 == 0:
				await process_frame
		_check(seen.size() > 2, "%s, phase %d: the boss fights: %s" % [boss, level, seen.keys()])
		_check(lab.at == 900 and main.titan.health > 0.0, "%s, phase %d: the practice fight goes on" % [boss, level])
	lab.let(false)
	lab.acts.level = 0
	lab.pick({Talos = "slam", Hydra = "breath", Minotaur = "stomp", Medusa = "stare"}[boss])
	var starts := 0
	for i in 1200:
		var was: bool = lab.acts.busy()
		_run(1)
		starts += int(lab.acts.busy() and not was)
	_check(starts > 2 and lab.at == 1200, "%s: the attack repeats while a bot plays: %d times" % [boss, starts])
	lab.perform("still")


func _empty(boss: String) -> void:
	lab.acts.level = 1
	lab.show_only("arena")
	for row: Array in Acts.BOSSES[boss].attacks.filter(func(r: Array) -> bool: return r[3].x < 2):
		lab.pick(row[0])
		_run(240)
		_check(main.arena.cars.is_empty() and main.arena.columns.is_empty(), "%s %s: the arena is empty" % [boss, row[0]])
		await process_frame
	lab.show_only("arena")


func _broken(boss: String) -> void:
	lab.acts.level = 0
	for part: Array in Acts.BOSSES[boss].parts:
		if part[0] == "sear":
			continue
		lab.pick("kneel")
		var whole := str(main.titan.targets().map(func(t: Dictionary) -> String: return t.part)) + str(main.titan.gauges() if main.titan.has_method("gauges") else [])
		lab.smash(part)
		_run(2)
		lab.pick("kneel")
		_run(1)
		_check(part[1] in lab.broken and str(main.titan.targets().map(func(t: Dictionary) -> String: return t.part)) + str(main.titan.gauges() if main.titan.has_method("gauges") else []) != whole, "%s: %s stays broken" % [boss, part[1]])
		for row: Array in Acts.BOSSES[boss].attacks:
			lab.broken = [part[1]]
			lab.pick(row[0])
			_run(5)
			_check(lab.acts.busy(), "%s: %s starts without %s" % [boss, row[0], part[1]])
			lab.acts.level = 0
		lab.broken = []
		await process_frame


func _controls(boss: String) -> void:
	lab.acts.level = 0
	lab.pick("kneel")
	_run(20)
	lab.nudge(10)
	_run(1)
	_check(lab.paused and lab.at == 30, boss + ": +10 goes past the end")
	lab.let(true)
	lab.paused = false
	_run(400)
	var then := _state()
	_run(100)
	lab.seek(430)
	_run(1)
	_check(_state() == then, boss + ": a rewind repeats a free fight")
	lab.replay()
	_run(2)
	_check(main.titan.kneel > 0, boss + ": the replay starts with the same moment")
	lab.let(false)
	lab.loop = false
	lab.pick("kneel")
	while not lab.paused:
		_run(1)
	var end: int = lab.at
	lab.deed(["place", "Middle"])
	_run(20)
	_check(lab.at == end + 20, boss + ": the lab goes on after the end")
	lab.loop = true
	lab.perform("still")
	lab.attack = ""
	lab.run()
	_run(Lab.LONGEST + 50)
	lab.nudge(-10)
	_check(not lab.can_rewind() and lab.want < 0 and lab.beats.size() == Lab.LONGEST, boss + ": no rewind of a very long run")
	lab.replay()
	_check(lab.at == 0 and lab.can_rewind(), boss + ": a replay starts again")
	await process_frame


func _hero() -> void:
	var clips := {}
	for id: String in Acts.HERO:
		lab.loop = false
		lab.perform(id)
		var left := 1000
		clips[id] = {}
		while not lab.paused and left > 0:
			_run(1)
			clips[id][main.player._model._clip] = true
			left -= 1
		_check(left > 0, "hero %s ends" % id)
		print("%s: %s" % [id, clips[id].keys()])
		await process_frame
	for pair: Array in [["combo", "swing2"], ["heavy", "charge"], ["heavy", "swing3"], ["roll", "roll"], ["shoot", "aim"], ["hurt", "hurt"], ["death", "death"], ["run", "move"]]:
		_check(clips[pair[0]].has(pair[1]), "hero %s shows %s" % pair)
	lab.loop = true
