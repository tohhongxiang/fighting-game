extends SceneTree

const Bot = preload("res://tests/bot.gd")
const Build = preload("res://build.gd")
const Hydra = preload("res://hydra.gd")

var main: Node3D
var hydra: Node3D
var failures := 0
var held := true


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	main.travel(1)
	var asked := OS.get_cmdline_user_args()
	var tests: Array[Callable] = [_a_cut_head_grows_back_as_two, _fire_seals_a_stump, _heads_never_exceed_nine, _the_crown_cannot_be_cut, _her_own_breath_burns_a_stump, _a_tank_burns_a_stump, _a_burning_tree_burns_a_stump, _bites_land_on_their_circle, _a_chain_bites_each_circle_once, _one_head_does_one_attack, _a_cut_early_in_a_long_chain_ends_it, _hits_stay_inside_their_warning, _slam_hits_inside_its_lane, _sweep_crosses_the_street_past_tanks, _a_bitten_tank_stuns_the_head, _mud_slows_and_fire_dries_it, _a_still_player_loses, _heads_stay_on_the_screen, _sweep_can_be_rolled, _slam_misses_beside_its_lane, _every_attack_can_be_walked_out_of, _kneel_offers_the_crown, _a_cut_during_each_attack_is_safe, _every_attack_ends_at_the_edges, _last_cut_ends_the_fight, _nothing_moves_after_death, _talos_leads_to_the_hydra]
	if asked.size() == 2:
		tests = tests.slice(int(asked[0]), tests.size(), int(asked[1]))
	for test in [_fight_can_be_finished] if "bots" in asked else tests:
		_fresh()
		await test.call()
		print("done ", test.get_method())
	print("FAILED %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _fresh() -> void:
	main.restart(11)
	seed(11)
	main.best = 0
	hydra = main.titan
	hydra._last = "breath"
	held = true


func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("  FAIL: " + what)


func _play(frames: int, change := {}, mortal := false) -> void:
	for i in frames:
		var input := Bot.idle()
		input.merge(change, true)
		if held and "heads" in main.titan and not main.titan._attack.is_valid():
			main.titan._pause = 1 << 30
			main.titan._side_wait = 1 << 30
		main.step(input)
		if not mortal:
			main.player.health = 5


func _force(attack: Callable) -> void:
	hydra._stop()
	hydra._attack = attack
	hydra._t = 0


func _head(kind: String) -> Node3D:
	return hydra.whole().filter(func(h: Node3D) -> bool: return h.kind == kind)[0]


func _cut(head: Node3D) -> void:
	hydra.take(head.title(), 999.0, 0.0, false)


func _attacks() -> Dictionary:
	return {
		bite = hydra._strike.bind(_head("fang")), chain = hydra._chain, slam = hydra._slam, breath = hydra._breath.bind(_head("flame")),
		spit = hydra._spit.bind(_head("marsh")), sweep = hydra._sweep.bind(_head("fang")), dive = hydra._dive, roar = hydra._roar,
	}


func _a_cut_head_grows_back_as_two() -> void:
	var head := _head("fang")
	_cut(head)
	_check(hydra.whole().size() == 4 and hydra.stumps().size() == 1, "a cut leaves a stump")
	_play(Hydra.STUMP_FRAMES - 10)
	_check(hydra.stumps().size() == 1, "the stump stays open for four seconds")
	_play(Hydra.GROW_FRAMES + 60)
	_check(hydra.whole().size() == 6 and hydra.stumps().is_empty(), "two heads grow back, whole %d" % hydra.whole().size())


func _fire_seals_a_stump() -> void:
	var head := _head("marsh")
	_cut(head)
	var health: float = hydra.health
	main.burn(head.pos + Vector3(1, 0, 0), 1.7)
	_check(head.life == hydra.Life.BURNT and hydra.health <= health - 100.0, "fire seals the stump and hurts her")
	_play(Hydra.STUMP_FRAMES * 2)
	_check(hydra.whole().size() == 4 and hydra.stumps().is_empty(), "a burned neck never grows back")


func _heads_never_exceed_nine() -> void:
	for turn in 4:
		for head: Node3D in hydra.whole():
			if head.kind != "crown":
				_cut(head)
				hydra.health = Hydra.MAX_HEALTH
		_play(Hydra.STUMP_FRAMES + Hydra.GROW_FRAMES + 60)
	_check(hydra.whole().size() == 9, "nine heads at most, got %d" % hydra.whole().size())


func _the_crown_cannot_be_cut() -> void:
	hydra.take("crown", 1200.0, 0.0, false)
	_play(5)
	_check(hydra.crown().life == hydra.Life.WHOLE and hydra.health < Hydra.MAX_HEALTH - 600.0, "the gold head only loses health")


func _her_own_breath_burns_a_stump() -> void:
	var head := _head("fang")
	_cut(head)
	_play(30)
	var from: Vector3 = _head("flame").pos
	main.player.position = main.clamp_to_street(head.pos + Build.flat(head.pos - Vector3(from.x, 0, -11.5)).normalized() * 4.0)
	_force(hydra._breath.bind(_head("flame")))
	_play(120)
	_check(head.life == hydra.Life.BURNT, "breath aimed at the hero behind a stump burns the stump")


func _a_tank_burns_a_stump() -> void:
	var head := _head("fang")
	_cut(head)
	_play(20)
	var tank: Dictionary = main.arena.cars[0]
	tank.pos = head.pos * Vector3(1, 0, 1) + Vector3(3, 0, 0)
	main.arena.light(tank)
	_play(40)
	_check(head.life == hydra.Life.BURNT, "a tank that explodes burns the stump")


func _a_burning_tree_burns_a_stump() -> void:
	var head := _head("fang")
	_cut(head)
	_play(80)
	var tree: Dictionary = main.arena.columns[0]
	tree.pos = Build.flat(head.pos) + Vector3(-6, 0, 0)
	main.burn(tree.pos + Vector3(-1, 0, 0), 1.5)
	_play(60)
	_check(head.life == hydra.Life.BURNT, "a tree that burns falls and burns the stump")


func _bites_land_on_their_circle() -> void:
	for fury: bool in [false, true]:
		_fresh()
		hydra._fury = fury
		main.player.position = Vector3(5, 0, 4)
		_force(hydra._strike.bind(_head("flame")))
		var worst := 0.0
		var landed := {}
		for i in 130:
			_play(1)
			for k: int in hydra._team.size():
				var head: Node3D = hydra._team[k]
				if hydra._t - 1 - k * 26 == (34 if fury else 44):
					landed[k] = true
					worst = maxf(worst, Build.flat(head.pos - hydra._aims[k]).length())
		_check(landed.size() == (2 if fury else 1) and worst < 0.6, "the bite lands on its circle, %d bites, %.1f m off" % [landed.size(), worst])


func _a_chain_bites_each_circle_once() -> void:
	for fury: bool in [false, true]:
		for x: float in [-8.0, 0.0, 9.0]:
			_fresh()
			hydra._fury = fury
			main.arena.cars.clear()
			main.player.position = Vector3(x, 0, 6)
			_force(hydra._chain)
			var struck := {}
			for i in 500:
				_play(1, {move = Vector2(sin(i * 0.05), 0)})
				for item: Dictionary in main.hazards._items:
					if item.kind == "bit" and item.node.has_meta("half"):
						struck[item.node.get_instance_id()] = Build.flat(item.node.position)
				if not hydra._attack.is_valid():
					break
			_check(struck.size() == 5 and hydra._aims.size() == 5, "a chain strikes each circle once, %d strikes for %d circles" % [struck.size(), hydra._aims.size()])


func _one_head_does_one_attack() -> void:
	held = false
	var twice := 0
	for number in 12:
		main.restart(number + 1)
		hydra = main.titan
		hydra.health = 700.0
		hydra._enraged = true
		for i in 900:
			hydra._side_wait = mini(hydra._side_wait, 0)
			_play(1, {move = Vector2(sin(i * 0.02), cos(i * 0.013))})
			twice += hydra._team.filter(func(h: Variant) -> bool: return is_instance_valid(h) and h.hunt >= 0).size()
	_check(twice == 0, "no head bites and attacks at the same time, %d frames" % twice)


func _a_cut_early_in_a_long_chain_ends_it() -> void:
	for kind: String in ["marsh", "flame", "fang"]:
		_cut(_head(kind))
		hydra.health = Hydra.MAX_HEALTH
	_play(Hydra.STUMP_FRAMES + Hydra.GROW_FRAMES + 120)
	main.player.position = Vector3(12, 0, 6)
	_force(hydra._chain)
	_play(8)
	var large: Array = hydra._team.filter(func(h: Node3D) -> bool: return h.twin == 0.0 and h.kind != "crown")
	_check(hydra.whole().size() == 8 and large.size() == 1, "a large head bites first, %d heads, %d large" % [hydra.whole().size(), large.size()])
	for head: Node3D in large:
		_cut(head)
	for i in 20:
		await process_frame
		_play(20)
	_check(not hydra._attack.is_valid(), "the chain ends after its head is gone")


func _hits_stay_inside_their_warning() -> void:
	for title: String in ["slam", "sweep", "breath"]:
		for fury: bool in [false, true]:
			var outside := 0
			var turn := 0
			for x in range(-21, 22, 7):
				for z in range(-5, 14, 3):
					_fresh()
					hydra._fury = fury
					main.arena.cars.clear()
					main.arena.columns.clear()
					main.player.position = [Vector3(2, 0, 4), Vector3(-21, 0, -5.5), Vector3(21, 0, 13)][turn % 3]
					turn += 1
					_force(_attacks()[title])
					_play(2)
					main.player.position = Vector3(x, 0, z)
					var warned := false
					for i in 130:
						for item: Dictionary in main.hazards._items:
							if item.kind == "warning":
								var half: Vector2 = item.node.get_meta("half") + Vector2.ONE * 0.4
								var local: Vector3 = item.node.transform.affine_inverse() * main.player.position
								warned = warned or absf(local.x) < half.x and absf(local.z) < half.y
						_play(1, {}, true)
						if main.player.health < 5 and not warned:
							outside += 1
						main.player.health = 5
			_check(outside == 0, "%s%s hits only where it warns, %d hits outside" % [title, " (fury)" if fury else "", outside])


func _slam_hits_inside_its_lane() -> void:
	for x: float in [-20.0, 20.0]:
		_fresh()
		main.player.position = Vector3(-x, 0, 6)
		_play(200)
		main.player.position = Vector3(x, 0, 6)
		_force(hydra._slam)
		_play(1)
		var root: Vector3 = hydra._root(hydra._team[0])
		_play(54)
		_check(root.distance_to(hydra._root(hydra._team[0])) < 0.05, "the neck stays on its lane")


func _sweep_crosses_the_street_past_tanks() -> void:
	for side in [0, 1]:
		for z: float in [-2.0, 3.0, 10.0]:
			_fresh()
			main.player.position = Vector3(0, 0, z)
			var head: Node3D = hydra.whole().filter(func(h: Node3D) -> bool: return h.kind == "fang")[side]
			_force(hydra._sweep.bind(head))
			var from := 0.0
			for i in 120:
				_play(1)
				if hydra._t == 60:
					from = head.pos.x
			_check(head.life == hydra.Life.WHOLE and head.pos.x * from < 0.0 and absf(head.pos.x) > 10.0, "the sweep at z %.0f crosses the whole street, ends at %.1f" % [z, head.pos.x])


func _a_bitten_tank_stuns_the_head() -> void:
	main.player.position = Vector3(5, 0, 4)
	var head := _head("flame")
	_play(5)
	main.arena.cars[0].pos = Vector3(5, 0, 6.2)
	_force(hydra._strike.bind(head))
	_play(60)
	_check(head.numb > 0 and main.arena.cars.size() == 4, "a head that bites a tank is stunned")
	_play(40)
	_check(head.resting and head.pos.y < 4.0, "a stunned head lies in reach")


func _mud_slows_and_fire_dries_it() -> void:
	main.player.position = Vector3(0, 0, 8)
	main.hazards.pool(Vector3(0, 0, 8), 3.4, 480)
	_play(5)
	_check(main.footing(main.player.position) < 1.0, "mud slows the hero")
	main.hazards.fire(Vector3(1, 0, 8), 1.5, 100)
	_play(40)
	_check(main.footing(main.player.position) == 1.0 and main.hazards.count("fire") == 0, "fire dries the mud and goes out")


func _a_still_player_loses() -> void:
	held = false
	hydra._pause = 0
	hydra._last = ""
	for i in 4000:
		if main.phase == main.Phase.LOST:
			break
		_play(1, {}, true)
	_check(main.phase == main.Phase.LOST and main.cause != "", "a still player loses to a named hit")
	print("  still player lasted %.1f s, last hit: %s" % [main.frame / 60.0, main.cause])
	_play(31, {}, true)
	_play(1, {roll = true}, true)
	_check(main.phase == main.Phase.FIGHT and main.stage.title == "Hydra" and main.titan.whole().size() == 5, "Space retries the same titan")


func _heads_stay_on_the_screen() -> void:
	var worst := 0.0
	var where := ""
	for title: String in _attacks():
		_fresh()
		main._camera.title = 0.0
		main.player.position = Vector3(0, 0, 6)
		_play(90)
		_force(_attacks()[title])
		for i in 60:
			_play(1)
			for head: Node3D in hydra._team:
				var seen: Vector3 = main._camera.transform.affine_inverse() * head.pos
				var high := seen.y / (-seen.z * tan(deg_to_rad(main._camera.fov * 0.5)))
				if high > worst:
					worst = high
					where = title
	_check(worst < 0.95, "each wind-up stays on the screen, highest %.2f in %s" % [worst, where])


func _sweep_can_be_rolled() -> void:
	var clean := 0
	for start in range(0, 40, 2):
		_fresh()
		main.player.position = Vector3(0, 0, 5)
		_force(hydra._sweep.bind(_head("fang")))
		main.arena.cars.clear()
		_play(60 + start - 10)
		var side := signf(hydra._team[0].pos.x)
		_play(1, {roll = true, move = Vector2(side, 0)})
		main.player.health = 5
		var hurt := false
		for i in 50:
			_play(1, {move = Vector2(side, 0)}, true)
			hurt = hurt or main.player.health < 5
			main.player.health = 5
		clean += int(not hurt)
	_check(clean >= 3, "a roll through the sweeping head is safe at %d of 20 moments" % clean)


func _slam_misses_beside_its_lane() -> void:
	main.player.position = Vector3(0, 0, 6)
	_force(hydra._slam)
	_play(20)
	main.player.position = Vector3(4.2, 0, 6)
	_play(60, {}, true)
	_check(main.player.health == 5, "beside the lane the hero is safe")


func _every_attack_can_be_walked_out_of() -> void:
	for fury: bool in [false, true]:
		for title: String in ["bite", "slam", "breath", "spit"] if fury else ["bite", "slam", "breath", "spit", "dive"]:
			var safest := 99
			for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2(-0.7, 0.7), Vector2(0.7, 0.7)]:
				_fresh()
				hydra._fury = fury
				hydra._enraged = fury
				main.arena.cars.clear()
				main.player.position = Vector3(0, 0, 2)
				_play(60)
				main.player.health = 5
				_force(_attacks()[title])
				var hits := 0
				for i in 200:
					_play(1, {move = way if i > 14 and i < 110 else Vector2.ZERO, roll = i % 30 == 15 and (main.hazards.count("ring") > 0 or fury and title == "bite")}, true)
					hits += 5 - main.player.health
					main.player.health = 5
				safest = mini(safest, hits)
			_check(safest == 0, "%s%s can be left by foot, best try took %d hits" % [title, " (fury)" if fury else "", safest])


func _kneel_offers_the_crown() -> void:
	_play(30)
	hydra.take("body", 0.0, 200.0, false)
	_play(70)
	var spot: Dictionary = hydra.targets().filter(func(t: Dictionary) -> bool: return t.part == "plug")[0]
	_check(spot.pos.y - spot.radius < 2.6 and spot.pos.z > Hydra.SHORE, "the gold head lies in reach")
	main.player.health = 2
	var health: float = hydra.health
	hydra.take("plug", 40.0, 0.0, true)
	_check(main.player.health == 3 and hydra.health <= health - 119.0, "a finisher heals and hits three times as hard")
	_play(Hydra.RISE_FRAMES + 30)
	_check(hydra.kneel == 0, "then she rises")


func _a_cut_during_each_attack_is_safe() -> void:
	for title: String in _attacks():
		for moment: int in [5, 30, 46, 62, 80]:
			_fresh()
			_play(20)
			_force(_attacks()[title])
			_play(moment)
			for head: Node3D in hydra._team.duplicate():
				if head.kind != "crown":
					_cut(head)
			_play(Hydra.STUMP_FRAMES + 90)
			_check(hydra.heads.all(func(h: Node3D) -> bool: return h.pos.is_finite()) and not hydra._attack.is_valid(), "a cut in frame %d of %s ends cleanly" % [moment, title])


func _every_attack_ends_at_the_edges() -> void:
	for fury: bool in [false, true]:
		for spot: Vector3 in [Vector3(-21, 0, -5.5), Vector3(21, 0, -5.5), Vector3(-21, 0, 13), Vector3(21, 0, 13)]:
			for title: String in _attacks():
				_fresh()
				hydra._fury = fury
				hydra._enraged = fury
				main.player.position = spot
				_play(20)
				_force(_attacks()[title])
				var lost := false
				for i in 330:
					_play(1)
					lost = lost or hydra.heads.any(func(h: Node3D) -> bool: return h.life == hydra.Life.WHOLE and absf(h.pos.x) > main.street.SIDE)
				_check(not hydra._attack.is_valid(), "%s ends at %s" % [title, spot])
				_check(not lost, "%s at %s keeps each head between the houses" % [title, spot])


func _last_cut_ends_the_fight() -> void:
	hydra.take("crown", 99999.0, 0.0, false)
	_play(260, {melee_held = true, shoot_held = true})
	_check(main.phase == main.Phase.FIGHT and hydra.doomed(), "she waits for the last cut")
	_check(hydra.crown().nape().y < 5.0 and hydra.crown().pos.z > Hydra.SHORE, "the gold head lies on the bank")
	_play(1, {melee = true})
	_play(main.VAULT_FRAMES + 40)
	_check(not hydra.doomed() and hydra.targets().is_empty(), "one press cuts it off")
	_play(Hydra.FALL_FRAMES + 80)
	_check(main.phase == main.Phase.WON, "then she falls")


func _nothing_moves_after_death() -> void:
	var ends: Array[Array] = []
	for skip: bool in [false, true]:
		_fresh()
		_cut(_head("fang"))
		_play(330)
		hydra.take("crown", 99999.0, 0.0, false)
		_play(260)
		_play(1, {melee = true})
		_play(main.VAULT_FRAMES + 130)
		if skip:
			_play(1, {roll = true})
			_check(main.phase == main.Phase.WON and hydra.fallen < Hydra.FALL_FRAMES, "Space shows the result at once")
		_play(Hydra.FALL_FRAMES + 40)
		var still: Array = _limbs()
		_play(60)
		var moved := 0.0
		for i in still.size():
			moved = maxf(moved, still[i].distance_to(_limbs()[i]))
		_check(hydra._loose.find_children("*", "GPUParticles3D", true, false).all(func(p: GPUParticles3D) -> bool: return not p.emitting), "the dead head does not drool")
		_check(moved < 0.01, "nothing moves after death, %.2f m" % moved)
		ends.append(still)
	var gap := 0.0
	for i in ends[0].size():
		gap = maxf(gap, ends[0][i].distance_to(ends[1][i]))
	_check(gap < 0.5, "a skipped death ends in the same pose, %.2f m" % gap)


func _limbs() -> Array:
	var list := [hydra._loose.position, hydra._trunk.body.position]
	for head: Node3D in hydra.heads:
		list.append_array(head.neck.joints.slice(0, 12))
	return list


func _talos_leads_to_the_hydra() -> void:
	main.travel(0)
	main.phase = main.Phase.WON
	main._wait = 0
	_play(1, {roll = true})
	_check(main.stage.title == "Hydra" and main.phase == main.Phase.FIGHT, "after Talos, Space opens the Hydra")
	main.phase = main.Phase.START
	_play(1, {pick = -1})
	_check(main.stage.title == "Talos" and main.phase == main.Phase.START, "left and right choose the titan")
	main.travel(1)


func _fight_can_be_finished() -> void:
	for run: Array in [[1.0, 1], [0.9, 2]]:
		main.restart(run[1])
		seed(run[1])
		var bot := Bot.new()
		bot.skill = run[0]
		bot.rng.seed = run[1]
		var hits := 0
		for i in 60 * 300:
			main.step(bot.think(main))
			hits += 5 - main.player.health
			main.player.health = 5
			if main.phase == main.Phase.WON:
				break
		_check(main.phase == main.Phase.WON, "a bot with skill %.1f wins" % run[0])
		print("  bot skill %.1f: won in %d s, hits taken %d" % [run[0], main.frame / 60, hits])
