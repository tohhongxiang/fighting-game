extends SceneTree

const Bot = preload("res://tests/bot.gd")
const Build = preload("res://build.gd")
const Hydra = preload("res://hydra.gd")
const Coast = preload("res://coast.gd")

const SOLOS := ["_strike", "_breath", "_spit", "_fumes", "_frost", "_storm"]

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
	var tests: Array[Callable] = [_a_cut_head_grows_back_as_two, _fire_seals_a_stump, _heads_never_exceed_nine, _the_crown_cannot_be_cut, _her_own_breath_burns_a_stump, _a_tank_burns_a_stump, _a_burning_tree_burns_a_stump, _burning_acid_burns_a_stump, _elements_react, _each_element_hurts_in_its_own_way, _a_broken_claw_stays_broken, _claws_land_on_their_circle, _no_joint_leaves_the_body, _necks_stay_out_of_each_other, _the_necks_leave_the_front_of_the_chest, _the_low_neck_leaves_the_middle, _bites_land_on_their_circle, _a_chain_bites_each_circle_once, _one_head_does_one_attack, _a_cut_early_in_a_long_chain_ends_it, _hits_stay_inside_their_warning, _slam_hits_inside_its_lane, _a_slam_ends_on_the_ground, _a_brush_gives_no_pause, _a_stunned_head_sinks_in_a_pause, _sweep_stops_at_cover, _a_slam_on_a_chimney_stuns_the_head, _cover_stops_the_beam, _a_pole_stuns_all_heads, _a_burning_blade_seals_a_stump, _a_struck_tank_flies_to_the_stump, _idle_heads_leave_the_chimneys, _a_burning_blade_lights_a_tree, _tanks_come_back, _tanks_glow_when_a_stump_lives, _a_bitten_tank_stuns_the_head, _a_still_player_loses, _heads_stay_on_the_screen, _sweep_can_be_rolled, _slam_misses_beside_its_lane, _every_attack_can_be_dodged, _the_last_stand_can_be_dodged, _a_walk_does_not_escape_the_chain, _the_beam_strikes_twice, _a_struck_boulder_flies_back, _a_kneel_stops_the_beam, _the_wave_has_no_safe_spot, _no_place_on_the_bank_is_safe, _bodies_stir_the_pond, _claws_dig_holes_that_close, _she_does_not_fell_herself, _claws_hold_the_ledge, _her_heads_quarrel_before_the_fight, _the_bank_is_the_same_everywhere, _kneel_offers_the_crown, _a_cut_during_each_attack_is_safe, _every_attack_ends_at_the_edges, _last_cut_ends_the_fight, _nothing_moves_after_death, _the_dead_hero_stays_in_sight, _she_makes_a_last_stand, _old_pools_dry_in_the_last_stand, _she_tires_in_the_last_stand, _the_last_stand_is_faster, _a_shot_pushes_the_head_back, _a_thrown_thing_keeps_its_speed, _she_swims_with_weight, _talos_leads_to_the_hydra]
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


func _spot(along: float, away: float) -> Vector3:
	return main.clamp_to_street(Coast.point(along / 28.0, away + 5.5))


func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("  FAIL: " + what)


func _play(frames: int, change := {}, mortal := false) -> void:
	for i in frames:
		var input := Bot.idle()
		input.merge(change, true)
		if held and "heads" in main.titan:
			main.titan._solo_gap = 1 << 30
			if not main.titan._attack.is_valid():
				main.titan._pause = 1 << 30
		main.step(input)
		if not mortal:
			main.player.health = 5


func _force(attack: Callable) -> void:
	hydra._call_off()
	hydra._stop()
	if attack.get_method() in SOLOS:
		hydra._begin(attack.get_bound_arguments()[0], Callable(hydra, attack.get_method()))
		return
	hydra._attack = attack
	hydra._t = 0


func _over() -> bool:
	return not hydra._attack.is_valid() and hydra._solos() == 0


func _rage() -> void:
	hydra.health = Hydra.MAX_HEALTH * 0.2
	hydra._fury = true
	hydra._enraged = true
	hydra._dire = true
	hydra._ashore_to = 1.0
	for paw: RefCounted in hydra._trunk.paws:
		paw.ashore = 1.0
		paw.ashore_to = 1.0


func _head(kind: String) -> Node3D:
	return hydra.whole().filter(func(h: Node3D) -> bool: return h.kind == kind)[0]


func _cut(head: Node3D) -> void:
	hydra.take(head.title(), 999.0, 0.0, false)


func _attacks() -> Dictionary:
	return {
		bite = hydra._strike.bind(_head("acid")), chain = hydra._chain, slam = hydra._slam, breath = hydra._breath.bind(_head("fire")),
		spit = hydra._spit.bind(_head("acid")), fumes = hydra._fumes.bind(_head("poison")), frost = hydra._frost.bind(_head("cold")), storm = hydra._storm.bind(_head("lightning")),
		prism = hydra._prism.bind(hydra.crown()), claw = hydra._claw.bind(hydra._trunk.paws[1]), rend = hydra._rend.bind(hydra._trunk.paws[0]),
		beam = hydra._beam.bind(hydra.crown()), swipe = hydra._swipe.bind(hydra._trunk.paws[1]), tide = hydra._tide, quarry = hydra._quarry.bind(_head("fire")),
		cascade = hydra._cascade, thrash = hydra._thrash, tempest = hydra._tempest.bind(_head("acid"), _head("fire")), gasp = hydra._gasp,
		toss = hydra._toss.bind(hydra._trunk.paws[1], main.arena.cars[-1] if not main.arena.cars.is_empty() else {pos = Vector3(3, 0, -2), fuse = -1}), sweep = hydra._sweep.bind(_head("acid")), dive = hydra._dive, roar = hydra._roar,
	}


func _a_cut_head_grows_back_as_two() -> void:
	var head := _head("acid")
	_cut(head)
	_check(hydra.whole().size() == 5 and hydra.stumps().size() == 1, "a cut leaves a stump")
	_play(Hydra.STUMP_FRAMES - 10)
	_check(hydra.stumps().size() == 1, "the stump stays open for four seconds")
	_play(Hydra.GROW_FRAMES + 60)
	_check(hydra.whole().size() == 7 and hydra.stumps().is_empty(), "two heads grow back, whole %d" % hydra.whole().size())


func _fire_seals_a_stump() -> void:
	var head := _head("poison")
	_cut(head)
	var health: float = hydra.health
	main.burn(head.pos + Vector3(1, 0, 0), 1.7)
	_check(head.life == hydra.Life.BURNT and hydra.health <= health - 100.0, "fire seals the stump and hurts her")
	_play(Hydra.STUMP_FRAMES * 2)
	_check(hydra.whole().size() == 5 and hydra.stumps().is_empty(), "a burned neck never grows back")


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
	var head := _head("acid")
	_cut(head)
	_play(30)
	var from: Vector3 = _head("fire").pos
	main.player.position = main.clamp_to_street(head.pos + Build.flat(head.pos - Vector3(from.x, 0, -11.5)).normalized() * 4.0)
	_force(hydra._breath.bind(_head("fire")))
	_play(120)
	_check(head.life == hydra.Life.BURNT, "breath aimed at the hero behind a stump burns the stump")


func _a_tank_burns_a_stump() -> void:
	var head := _head("acid")
	_cut(head)
	_play(20)
	var tank: Dictionary = main.arena.cars[0]
	tank.pos = head.pos * Vector3(1, 0, 1) + Vector3(3, 0, 0)
	main.arena.light(tank)
	_play(40)
	_check(head.life == hydra.Life.BURNT, "a tank that explodes burns the stump")


func _a_burning_tree_burns_a_stump() -> void:
	var head := _head("acid")
	_cut(head)
	_play(80)
	var tree: Dictionary = main.arena.columns.filter(func(c: Dictionary) -> bool: return c.kind == "tree")[0]
	tree.pos = Build.flat(head.pos) + Vector3(-6, 0, 0)
	main.burn(tree.pos + Vector3(-1, 0, 0), 1.5)
	_play(60)
	_check(head.life == hydra.Life.BURNT, "a tree that burns falls and burns the stump")


func _bites_land_on_their_circle() -> void:
	for fury: bool in [false, true]:
		_fresh()
		hydra._fury = fury
		main.player.position = _spot(5, 4)
		_force(hydra._strike.bind(_head("fire")))
		var head := _head("fire")
		var worst := INF
		for i in 130:
			_play(1)
			if head.deed.is_valid() and head.clock - 1 == (38 if fury else 46):
				worst = Build.flat(head.pos - head.aims[0]).length()
		_check(worst < 0.6, "the bite lands on its circle, %.1f m off" % worst)


func _a_chain_bites_each_circle_once() -> void:
	for fury: bool in [false, true]:
		for x: float in [-8.0, 0.0, 9.0]:
			_fresh()
			hydra._fury = fury
			main.arena.cars.clear()
			main.arena.columns.clear()
			main.player.position = _spot(x, 6)
			_force(hydra._chain)
			var struck := {}
			for i in 500:
				_play(1, {move = Vector2(sin(i * 0.05), 0)})
				for item: Dictionary in main.hazards._items:
					if item.kind == "bit" and item.node.has_meta("half"):
						struck[item.node.get_instance_id()] = Build.flat(item.node.position)
				if not hydra._attack.is_valid():
					break
			_check(struck.size() == 6 and hydra._aims.size() == 6, "a chain strikes each circle once, %d strikes for %d circles" % [struck.size(), hydra._aims.size()])


func _one_head_does_one_attack() -> void:
	held = false
	var twice := 0
	var most := 0
	var hues := 0
	var bitten := {}
	var used := {}
	for number in 20:
		main.restart(number + 1)
		hydra = main.titan
		var last := number >= 12
		if last:
			_rage()
			hydra._pause = 0
			hydra._last = "despair"
		hydra.health = 700.0
		hydra._enraged = true
		for i in 1300 if last else 900:
			if last:
				hydra.health = 700.0
				hydra.stagger = 0.0
			_play(1, {move = Vector2(sin(i * 0.02), cos(i * 0.013))})
			var team: Array = hydra._team.filter(func(h: Variant) -> bool: return is_instance_valid(h))
			twice += team.filter(func(h: Node3D) -> bool: return h.deed.is_valid()).size()
			twice += team.filter(func(h: Node3D) -> bool: return hydra._doing(["_thrash", "_slam"]) and team.count(h) > 1).size()
			most = maxi(most, hydra._solos())
			for head: Node3D in hydra.heads:
				if head.deed.is_valid():
					bitten[head.kind] = true
			if last and hydra._attack.is_valid():
				used[hydra._last] = true
				var shown := {}
				for tint: String in hydra._tints():
					shown[tint] = true
				hues = maxi(hues, shown.size())
	_check(twice == 0, "no head bites and attacks at the same time, %d frames" % twice)
	_check(["prism", "beam", "tempest"].all(func(title: String) -> bool: return used.has(title)), "the crown still uses its own attacks in the last stand, %s" % [used.keys()])
	_check(hues <= 2, "at most two colours beside the fire in the last stand, %d" % hues)
	_check(most > 1 and bitten.size() == 6, "each head attacks on its own timer, %d at once, %s" % [most, bitten.keys()])


func _a_cut_early_in_a_long_chain_ends_it() -> void:
	for kind: String in ["poison", "fire", "acid"]:
		_cut(_head(kind))
		hydra.health = Hydra.MAX_HEALTH
	_play(Hydra.STUMP_FRAMES + Hydra.GROW_FRAMES + 120)
	main.player.position = _spot(12, 6)
	_force(hydra._chain)
	_play(8)
	_check(hydra.whole().size() == 9 and hydra._team.size() == 1, "one head bites first, %d heads, %d bite" % [hydra.whole().size(), hydra._team.size()])
	for head: Node3D in hydra._team.duplicate():
		_cut(head)
	for i in 20:
		await process_frame
		_play(20)
	_check(not hydra._attack.is_valid(), "the chain ends after its head is gone")


func _hits_stay_inside_their_warning() -> void:
	for title: String in ["slam", "sweep", "breath", "rend", "prism", "swipe", "cascade", "thrash"]:
		for fury: bool in [true] if title in ["cascade", "thrash"] else [false, true]:
			var outside := 0
			var turn := 0
			for x in range(-35, 36, 10):
				for z in range(-5, 20, 4):
					_fresh()
					hydra._fury = fury
					main.arena.cars.clear()
					main.arena.columns.clear()
					main.hazards.clear(["pool"])
					main.player.position = [_spot(2, 4), _spot(-36, -5.5), _spot(20, 18)][turn % 3]
					turn += 1
					_force(_attacks()[title])
					_play(2)
					main.player.position = _spot(x, z)
					var warned := false
					for i in 130:
						for item: Dictionary in main.hazards._items:
							if item.kind in ["warning", "stray", "blast"]:
								var half: Vector2 = item.node.get_meta("half") + Vector2.ONE * 0.4
								var local: Vector3 = main.hazards.lane_at(item.node, main.player.position)
								warned = warned or absf(local.x) < half.x and absf(local.z) < half.y
						_play(1, {}, true)
						if main.player.health < 5 and not warned:
							outside += 1
						main.player.health = 5
			_check(outside == 0, "%s%s hits only where it warns, %d hits outside" % [title, " (fury)" if fury else "", outside])


func _slam_hits_inside_its_lane() -> void:
	for x: float in [-18.0, 0.0, 18.0]:
		_fresh()
		main.arena.cars.clear()
		main.arena.columns.clear()
		main.player.position = _spot(x, 6)
		_play(100)
		_force(hydra._slam)
		_play(66)
		var worst := 0.0
		for i: int in hydra._team.size():
			worst = maxf(worst, Build.flat(hydra._team[i].pos - hydra._aims[i * 2]).length())
		_check(hydra._team.size() == 3 and worst < 1.0, "three necks land on their lanes, %.1f m off" % worst)


func _a_slam_ends_on_the_ground() -> void:
	main.arena.columns.clear()
	main.player.position = _spot(3, 7)
	_play(60)
	_force(hydra._slam)
	while hydra._t <= hydra._haste(60, 48):
		_play(1)
	for head: Node3D in hydra._team:
		_check(head.pos.y < 1.0 * head.size, "%s lies on the road in the frame of the hit, height %.2f" % [head.title(), head.pos.y])


func _a_brush_gives_no_pause() -> void:
	var head := _head("fire")
	head.driven = true
	head.pos = main.arena.columns.filter(func(c: Dictionary) -> bool: return c.kind == "chimney")[0].pos + Vector3.UP * 5.0
	main.freeze = 0
	hydra._brush_cover()
	_check(main.freeze == 0 and head.numb > 0, "a brush with a chimney stuns the head with no pause, freeze %d, numb %d" % [main.freeze, head.numb])


func _a_stunned_head_sinks_in_a_pause() -> void:
	_play(30)
	var head := _head("cold")
	var still := _head("fire")
	hydra.numb(head.title())
	main.freeze = 16
	var high := [head.pos.y, still.pos.y]
	_play(16)
	_check(head.pos.y < high[0] - 2.0 and still.pos.y == high[1], "a stunned head sinks in a pause, from %.1f to %.1f m" % [high[0], head.pos.y])


func _sweep_stops_at_cover() -> void:
	for side in [0, 1]:
		for cover: bool in [false, true]:
			_fresh()
			main.arena.cars.clear()
			main.arena.columns.assign(main.arena.columns.slice(2, 3) if cover else [])
			main.player.position = _spot(0, 4)
			var head: Node3D = hydra.whole().filter(func(h: Node3D) -> bool: return h.lane in [0, 4])[side]
			_force(hydra._sweep.bind(head))
			if cover:
				main.arena.columns[0].pos = _spot(5.0 * signf(head.pos.x), 4)
			var from := 0.0
			for i in 130:
				_play(1)
				if hydra._t == 60:
					from = head.pos.x
			if cover:
				_check(head.numb > 0 and main.player.health == 5 and main.arena.columns.is_empty(), "a chimney stops the sweep and stuns the head")
			else:
				_check(head.pos.x * from < 0.0 and absf(head.pos.x) > 14.0, "the sweep crosses the whole street, ends at %.1f" % head.pos.x)


func _a_slam_on_a_chimney_stuns_the_head() -> void:
	main.arena.cars.clear()
	main.player.position = _spot(0, 6)
	_play(60)
	_force(hydra._slam)
	_play(56)
	main.arena.columns.assign(main.arena.columns.slice(2, 3))
	main.arena.columns[0].pos = hydra._aims[3].lerp(hydra._aims[2], 0.6)
	var struck: Node3D = hydra._team[1]
	_play(20)
	_check(struck.numb > 0 and hydra.whole().filter(func(h: Node3D) -> bool: return h.numb > 0).size() == 1, "only the neck that hits the chimney is stunned")


func _cover_stops_the_beam() -> void:
	main.arena.cars.clear()
	main.arena.columns.assign(main.arena.columns.slice(2, 3))
	main.hazards.clear(["pool"])
	main.arena.columns[0].pos = _spot(0, 4)
	var hits := 0
	_force(hydra._beam.bind(hydra.crown()))
	for i in 230:
		main.player.position = _spot(0, 7.5)
		_play(1, {}, true)
		hits += 5 - main.player.health
		main.player.health = 5
	_check(hits == 0 and main.arena.columns.size() == 1, "behind a chimney the beam is harmless, %d hits" % hits)


func _a_pole_stuns_all_heads() -> void:
	_play(30)
	var pole: Dictionary = main.arena.towers[0]
	var health: float = hydra.health
	main.bullet_hit(pole.pos + Vector3(3, -1, 6), pole.pos)
	for i in 90:
		_play(1)
		if hydra.kneel > 0:
			break
	_check(main.arena.towers.size() == 1 and hydra.kneel > 0 and hydra.health <= health - 100.0, "a power pole in the pond stuns the whole Hydra")
	pole = main.arena.towers[0]
	main.player.position = Build.flat(pole.pos) + Vector3(-1.2, 0, 2.0)
	_play(20)
	_play(1, {shoot = true, aim = pole.pos})
	_play(12, {aim = pole.pos})
	_check(main.arena.towers.is_empty(), "a shot from the foot of a pole hits its transformer")


func _a_burning_blade_seals_a_stump() -> void:
	for hold: int in [24, 75]:
		_fresh()
		main.arena.cars.clear()
		var head := _head("acid")
		_cut(head)
		_play(30)
		main.player.position = Build.flat(head.pos) + Vector3(1.0, 0, 5.0)
		_play(1, {melee = true, melee_held = true, aim = head.pos})
		_play(hold, {melee_held = true, aim = head.pos})
		_play(40, {aim = head.pos})
		_check((head.life == hydra.Life.BURNT) == (hold > 60), "only a fully charged blade burns the stump, hold %d" % hold)


func _a_struck_tank_flies_to_the_stump() -> void:
	var head := _head("acid")
	_cut(head)
	_play(40)
	main.arena.columns.clear()
	main.arena.cars.assign(main.arena.cars.slice(0, 1))
	main.arena.cars[0].pos = Build.flat(head.pos) + Vector3(9, 0, 6)
	main.player.position = Build.flat(head.pos) + Vector3(11.5, 0, 6.5)
	_play(1, {melee = true, aim = main.arena.cars[0].pos})
	_play(60, {aim = head.pos})
	_check(head.life == hydra.Life.BURNT, "a struck tank finds the stump")


func _idle_heads_leave_the_chimneys() -> void:
	var before: int = main.arena.columns.size()
	_force(hydra._roar)
	for i in 1200:
		_play(1, {move = Vector2(sin(i * 0.02), 0)})
	_check(main.arena.columns.size() == before, "idle heads leave the cover alone, %d of %d" % [main.arena.columns.size(), before])


func _a_burning_blade_lights_a_tree() -> void:
	var head := _head("acid")
	_cut(head)
	_play(20)
	var tree: Dictionary = main.arena.columns.filter(func(c: Dictionary) -> bool: return c.kind == "tree")[0]
	main.arena.columns.assign([tree])
	main.arena.cars.clear()
	tree.pos = Build.flat(head.pos) + Vector3(-8, 0, 4)
	main.player.position = tree.pos + Vector3(-3, 0, 1)
	_play(1, {melee = true, melee_held = true, aim = tree.pos})
	_play(75, {melee_held = true, aim = tree.pos})
	_play(70, {aim = tree.pos})
	_check(head.life == hydra.Life.BURNT, "a burning blade sets a tree on fire, and the tree burns the stump")


func _tanks_come_back() -> void:
	main.arena.cars.clear()
	main.player.position = _spot(0, 6)
	main.arena.restock(3)
	_check(main.arena.cars.size() == 3 and main.arena.take_car(main.arena.cars[0]) == null, "the wave brings three tanks")
	_play(60)
	_check(main.arena.cars.all(func(c: Dictionary) -> bool: return c.drop == 0 and c.node.position.distance_to(c.pos) < 0.5), "they land on their places")


func _tanks_glow_when_a_stump_lives() -> void:
	var lamp: Node = main.arena.cars[0].node.get_node("Torch")
	_play(30)
	_check(not lamp.emitting, "a calm tank does not burn")
	_cut(_head("acid"))
	_play(30)
	_check(lamp.emitting and main.arena.columns.any(func(c: Dictionary) -> bool: return c.get("tint", Color.BLACK).r > 0.5), "each fire source glows while a stump lives")


func _a_bitten_tank_stuns_the_head() -> void:
	main.player.position = _spot(5, 4)
	var head := _head("fire")
	_play(5)
	main.arena.cars[0].pos = Vector3(5, 0, 6.2)
	main.player.position = _spot(5, 4)
	var tanks: int = main.arena.cars.size()
	_force(hydra._strike.bind(head))
	_play(80)
	_check(head.numb > 0 and main.arena.cars.size() == tanks - 1, "a head that bites a tank is stunned")
	_play(80)
	_check(head.resting and head.pos.y < 4.0, "a stunned head lies in reach")


func _burning_acid_burns_a_stump() -> void:
	var head := _head("cold")
	_cut(head)
	_play(20)
	main.hazards.clear(["pool"])
	main.hazards.patch("acid", head.pos + Vector3(3, 0, 0), 3.0, 400)
	_play(5)
	main.burn(Build.flat(head.pos) + Vector3(5.5, 0, 0), 0.5)
	_play(20)
	_check(head.life == hydra.Life.BURNT, "fire runs through the acid to the stump")


func _states() -> Array:
	return main.hazards.pools("", Vector3(0, 0, 10), 0.0).map(func(n: Node3D) -> String: return n.get_meta("state").kind)


func _elements_react() -> void:
	var here := Vector3(0, 0, 10)
	main.player.position = _spot(18, 12)
	main.arena.cars.clear()
	for case: Array in [["acid", "fire", [], 1], ["ice", "fire", ["water"], 0], ["water", "cold", ["ice"], 0]]:
		main.hazards.clear(["pool", "fire"])
		main.hazards.patch(case[0], here, 3.0, 900)
		main.touch(case[1], here + Vector3.RIGHT, 1.0)
		_play(3)
		_check(_states() == case[2] and main.hazards.count("fire") == case[3], "%s meets %s: %s" % [case[1], case[0], _states()])
	main.hazards.clear(["pool", "fire"])
	main.hazards.patch("water", here, 3.0, 900)
	main.hazards.patch("water", here + Vector3(5, 0, 0), 3.0, 900)
	_play(20)
	main.player.position = here + Vector3(6, 0, 0)
	main.touch("lightning", here + Vector3.LEFT, 1.0)
	_play(main.hazards.LIVE_TELL - 6, {}, true)
	_check(main.player.health == 5, "charged water warns first")
	_play(20, {}, true)
	_check(main.player.health == 4 and main.player.ills.has("lightning"), "the charge runs from one puddle to the next")
	_play(200)
	main.player.position = here + Vector3.RIGHT
	_play(5, {}, true)
	_check(main.player.health == 5, "then the water is safe again")
	main.hazards.clear(["pool"])
	main.hazards.patch("gas", here, 5.0, 900)
	_play(5)
	main.burn(here + Vector3(4, 0, 0), 0.5)
	_play(10, {}, true)
	_check(main.player.health == 5, "gas warns before it bursts")
	_play(30, {}, true)
	_check(main.player.health == 4 and _states().is_empty(), "fire bursts the gas")


func _ail(element: String) -> void:
	_fresh()
	main.arena.cars.clear()
	main.hazards.clear(["pool"])
	main.player.position = _spot(0, 8)
	main.player.health = 5
	main._hurt(Vector3(0, 0, 7), "Test", element)
	_play(20, {}, true)


func _walked(frames: int) -> float:
	var from: Vector3 = main.player.position
	_play(frames, {move = Vector2.RIGHT}, true)
	return main.player.position.distance_to(from)


func _each_element_hurts_in_its_own_way() -> void:
	_ail("")
	var free := _walked(60)
	_ail("cold")
	_check(_walked(60) < free * 0.7 and main.player.health == 4, "cold slows the hero")
	_ail("lightning")
	_check(_walked(10) < 0.6, "lightning holds the hero still")
	_ail("fire")
	_play(100, {}, true)
	_check(main.player.health == 3, "fire burns on")
	_ail("fire")
	_play(1, {roll = true}, true)
	_play(100, {}, true)
	_check(main.player.health == 4, "a roll puts the fire out")
	_ail("poison")
	_check(main.player.health == 5, "poison does not hurt at once")
	_play(360, {}, true)
	_check(main.player.health == 3, "poison takes health over time, left %d" % main.player.health)
	_ail("poison")
	for i in 6:
		main.player.shake_off()
	_play(360, {}, true)
	_check(main.player.health == 5, "hits on the boss shake the poison off")
	_ail("acid")
	_play(60, {}, true)
	main._hurt(Vector3(0, 0, 7), "Test")
	_check(main.player.health == 2, "acid makes the next hit count double")
	_ail("poison")
	main.player.health = 1
	_play(360, {}, true)
	_check(main.player.health == 1, "poison never takes the last health")


func _a_broken_claw_stays_broken() -> void:
	var paw: RefCounted = hydra._trunk.paws[1]
	_play(60)
	_check(hydra.targets().any(func(t: Dictionary) -> bool: return t.part == "right claw" and t.pos.y - t.radius < 2.6), "a claw on the bank is in reach")
	_force(hydra._claw.bind(paw))
	_play(40)
	hydra.take("right claw", 500.0, 0.0, false)
	_check(not hydra._attack.is_valid() and main.hazards.count("warning") == 0, "a broken claw stops its attack")
	_play(400)
	_check(not paw.able() and hydra._ready_paw(Vector3(10, 0, 0)) == hydra._trunk.paws[0], "only the other claw attacks")
	hydra.take("left claw", 500.0, 0.0, false)
	held = false
	hydra._pause = 0
	var clawed := false
	for i in 2400:
		_play(1)
		clawed = clawed or hydra._attack.is_valid() and hydra._attack.get_method() in ["_claw", "_rend"]
	_check(not clawed, "no claw attack without claws")


func _claws_land_on_their_circle() -> void:
	for fury: bool in [false, true]:
		for spot: Vector3 in [_spot(-14, -5), _spot(0, 1), _spot(9, -3), _spot(20, -5)]:
			_fresh()
			hydra._fury = fury
			main.player.position = spot
			_play(120)
			_force(hydra._claw.bind(hydra._ready_paw(spot)))
			var tell := 44 if fury else 54
			var worst := 0.0
			for i in 120:
				_play(1)
				for k: int in hydra._hands.size():
					if hydra._t - 1 - k * 30 == tell:
						var hand: RefCounted = hydra._hands[k]
						worst = maxf(worst, Build.flat(hand.pos - hydra._aims[k]).length())
						worst = maxf(worst, hand.limb.missing(hydra._trunk.chest * (hand.SHOULDER * Vector3(hand.side, 1, 1)), hand.pos).length())
			_check(worst < 1.7, "the claw at %s lands on its circle and the arm reaches it, %.1f m off" % [spot, worst])


func _no_joint_leaves_the_body() -> void:
	var worst := 0.0
	var where := ""
	for title: String in _attacks():
		_fresh()
		var rig: Skeleton3D = hydra._trunk._rig
		main.player.position = _spot(6, 0)
		_play(60)
		_force(_attacks()[title])
		for i in 160:
			_play(1)
			hydra._trunk._process(0.0)
			for paw: RefCounted in hydra._trunk.paws:
				var side := "_l" if paw.side < 0.0 else "_r"
				for pair: Array in [["chest", "upper", paw.SHOULDER], ["upper", "fore", paw.ELBOW], ["fore", "hand", paw.WRIST], ["hand", "digit1", Vector3(paw.WRIST.x - 0.28, 0.95, 7.2)]]:
					var at: Vector3 = pair[2] * Vector3(paw.side, 1, 1)
					var a := rig.find_bone(pair[0] + (side if pair[0] != "chest" else ""))
					var b := rig.find_bone(pair[1] + side)
					var gap := (rig.get_bone_global_pose(a) * rig.get_bone_global_rest(a).affine_inverse() * at).distance_to(rig.get_bone_global_pose(b) * rig.get_bone_global_rest(b).affine_inverse() * at)
					if gap > worst:
						worst = gap
						where = "%s %s" % [title, pair[1]]
	_check(worst < 0.8, "each bone starts where the last one ends, worst %.2f m in %s" % [worst, where])


func _the_low_neck_leaves_the_middle() -> void:
	for x: float in [0.0, -14.0, 14.0]:
		main.player.position = _spot(x, 6)
		_play(120)
		var low := _head("poison")
		var root: Vector3 = hydra._root(low)
		for joint: Vector3 in low.neck.joints:
			if joint.distance_to(root) < 6.0 and joint.z > root.z:
				_check(absf(joint.x - root.x) < 3.0, "the low neck comes straight out of the chest, %.1f m aside" % absf(joint.x - root.x))


func _the_necks_leave_the_front_of_the_chest() -> void:
	for lane: Dictionary in Hydra.LANES:
		_check(lane.root.z > hydra._trunk.paws[1].SHOULDER.z + 3.0 and lane.way.normalized().z > 0.8, "%s starts on the front of the chest" % lane.kind)
	for title: String in _attacks():
		_fresh()
		if title in ["cascade", "thrash", "tempest", "gasp"]:
			_rage()
		_play(70)
		_force(_attacks()[title])
		var least := 1.0
		var where := ""
		for i in 400:
			_play(1)
			if _over():
				break
			for head: Node3D in hydra.heads:
				var ahead := _ahead(head)
				if hydra._depth < 1.0 and ahead < least:
					least = ahead
					where = "%s, frame %d" % [head.kind, i]
		_check(least > 0.5, "%s: the first metres of each neck go forward, %.2f (%s)" % [title, least, where])


func _ahead(head: Node3D) -> float:
	var line: PackedVector3Array = head.neck.curve
	var i := line.size() - 3
	var root := line[i]
	while line[i].distance_to(root) < 2.0:
		i -= 1
	return (line[i] - root).normalized().dot(hydra._trunk.chest.basis.z.normalized())


func _necks_stay_out_of_each_other() -> void:
	var bad := 0
	for lane: int in [0, 1, 3, 4]:
		_cut(hydra.heads.filter(func(h: Node3D) -> bool: return h.lane == lane)[0])
		hydra.health = Hydra.MAX_HEALTH
	_play(420)
	for spot: Vector3 in [_spot(0, 8), _spot(-18, 2), _spot(18, 2)]:
		main.player.position = spot
		_play(80)
		for i in 60:
			_play(4)
			for a: Node3D in hydra.heads:
				for b: Node3D in hydra.heads:
					if a.id < b.id:
						bad += int(_neck_gap(a, b) < 0.95 * (a.size + b.size))
	_check(bad < 42, "necks go through each other in %d of 180 looks" % bad)


func _neck_gap(a: Node3D, b: Node3D) -> float:
	var near := INF
	for one: Vector3 in _bare_neck(a):
		for two: Vector3 in _bare_neck(b):
			near = minf(near, one.distance_to(two))
	return near


func _bare_neck(head: Node3D) -> Array:
	return head.neck.joints.slice(0, maxi(int(head.neck.length / 2.0) - 3, 1))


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
	_check(main.phase == main.Phase.FIGHT and main.stage.title == "Hydra" and main.titan.whole().size() == 6, "Space retries the same titan")


func _heads_stay_on_the_screen() -> void:
	var worst := 0.0
	var where := ""
	for title: String in _attacks():
		_fresh()
		main._camera.title = 0.0
		main.player.position = _spot(0, 6)
		_play(90)
		_force(_attacks()[title])
		for i in 60:
			_play(1)
			for head: Node3D in hydra.heads.filter(func(h: Node3D) -> bool: return h.busy):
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
		main.player.position = _spot(0, 5)
		_force(hydra._sweep.bind(_head("acid")))
		main.arena.cars.clear()
		main.arena.columns.clear()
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
	main.arena.cars.clear()
	main.player.position = _spot(0, 6)
	_force(hydra._slam)
	_play(48)
	main.player.position = hydra._aims[2].lerp(hydra._aims[0], 0.5)
	_play(40, {}, true)
	_check(main.player.health == 5, "between two lanes the hero is safe")


func _dodge(title: String, fury: bool, way: Vector2, lead: int, zigzag := false, last := false) -> int:
	_fresh()
	if last:
		_rage()
	hydra._fury = fury or last
	hydra._enraged = fury or last
	main.arena.cars.assign([main.arena.cars[-1]] if title == "toss" else [])
	main.arena.columns.clear()
	main.hazards.clear(["pool"])
	main.player.position = _spot(0, 0.5 if title in ["claw", "swipe"] else 5.0)
	_play(60)
	main.player.health = 5
	_force(_attacks()[title])
	var hits := 0
	for i in 330:
		var now := false
		for item: Dictionary in main.hazards._items:
			var at: Vector3 = main.player.position - item.node.position
			if item.kind == "ring" and item.node.visible:
				now = now or absf(Build.flat(at).length() - item.node.get_meta("radius")) < 1.6
			elif item.kind == "tide":
				now = now or absf(main.hazards.tide_gap(item.node, main.player.position) - 1.0) < 2.2
			elif item.kind == "sweep":
				now = now or Bot.near_ray(main, main.player.position) < 3.2
			elif item.node.has_meta("half") and item.kind in ["warning", "stray", "splat", "blast", "rock"]:
				var half: Vector2 = item.node.get_meta("half")
				var local: Vector3 = main.hazards.lane_at(item.node, main.player.position)
				var inside := absf(local.x) < half.x + 0.4 and absf(local.z) < half.y + 0.4
				now = now or inside and item.node.get_meta("paint").get_shader_parameter("fill") > 1.0 - lead * 0.01
		_play(1, {move = way, roll = now and lead > 0}, true)
		if zigzag and main.player.state == main.player.State.ROLL and main.player._t == 1:
			way = -way
		hits += 5 - main.player.health
		main.player.health = 5
	return hits


func _every_attack_can_be_dodged() -> void:
	for fury: bool in [false, true]:
		for title: String in ["bite", "chain", "slam", "breath", "spit", "fumes", "frost", "storm", "prism", "claw", "rend", "swipe", "beam", "tide", "quarry", "toss", "dive"]:
			_check(_dodge(title, fury, Vector2.ZERO, 0) > 0, "%s hits a hero who stands still" % title)
			var least := 99
			for lead: int in [12, 20, 30]:
				for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
					for zigzag: bool in [false, true]:
						if least > 0:
							least = mini(least, _dodge(title, fury, way, lead, zigzag))
			_check(least == 0, "%s%s can be dodged with rolls, best try took %d hits" % [title, " (fury)" if fury else "", least])


func _the_last_stand_can_be_dodged() -> void:
	for title: String in ["cascade", "thrash", "tempest", "chain", "slam", "sweep", "prism", "claw", "swipe", "rend", "tide", "beam", "toss", "bite", "breath"]:
		_check(_dodge(title, true, Vector2.ZERO, 0, false, true) > 0, "%s in the last stand hits a hero who stands still" % title)
		var least := 99
		for lead: int in [12, 20, 30]:
			for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				for zigzag: bool in [false, true]:
					if least > 0:
						least = mini(least, _dodge(title, true, way, lead, zigzag, true))
		_check(least == 0, "%s in the last stand can be dodged with rolls, best try took %d hits" % [title, least])


func _a_walk_does_not_escape_the_chain() -> void:
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_fresh()
		main.arena.cars.clear()
		main.player.position = _spot(-way.x * 12.0, 4.0 - way.y * 7.0)
		_play(60)
		main.player.health = 5
		_force(hydra._chain)
		var before: int = 0
		for i in 230:
			_play(1, {move = way}, true)
			before += 5 - main.player.health
			main.player.health = 5
		_check(before >= 1, "the chain catches a hero who only walks %s" % way)


func _the_beam_strikes_twice() -> void:
	for spot: Vector3 in [_spot(0, -5.5), _spot(-12, -5), _spot(0, 6), _spot(-17, 0), _spot(18, 11)]:
		_fresh()
		main.arena.cars.clear()
		main.arena.columns.clear()
		main.hazards.clear(["pool"])
		main.player.position = spot
		_force(hydra._beam.bind(hydra.crown()))
		var hits := 0
		for i in 230:
			main.player.ills.clear()
			main.player.position = spot
			_play(1, {}, true)
			hits += int(main.player.health < 5)
			main.player.health = 5
		_check(hits >= 2, "the beam crosses %s twice, %d hits" % [spot, hits])


func _a_kneel_stops_the_beam() -> void:
	for title: String in ["beam", "breath"]:
		_fresh()
		_force(_attacks()[title])
		_play(90)
		_check(main.hazards.count("sweep") + main.hazards.count("breath") > 0, "%s burns" % title)
		hydra.take("body", 0.0, 200.0, false)
		_play(1)
		_check(hydra.kneel > 0 and main.hazards.count("sweep") + main.hazards.count("breath") == 0, "a kneel stops the %s" % title)


func _no_place_on_the_bank_is_safe() -> void:
	for place: Vector2 in [Vector2(0, 5), Vector2(-36, 2), Vector2(36, 2), Vector2(0, 19.5), Vector2(-30, 14), Vector2(30, 14)]:
		var longest := 0
		var hits := 0
		for number in 3:
			main.restart(number + 1)
			hydra = main.titan
			held = false
			var spot := _spot(place.x, place.y)
			var quiet := 0
			for i in 1500:
				main.player.position = spot
				_play(1, {}, true)
				quiet += 1
				if main.player.health < 5:
					hits += 1
					quiet = 0
				main.player.health = 5
				longest = maxi(longest, quiet if i > 260 else 0)
		_check(hits >= 30 and longest < 540, "she hits a hero who stands at %s, %d times in 75 s, longest rest %.1f s" % [place, hits, longest / 60.0])


func _the_wave_has_no_safe_spot() -> void:
	var missed := []
	for z: float in [-5.5, 4.0, 18.0]:
		for x: float in [-35.0, -12.0, -3.0, 3.0, 12.0, 35.0]:
			_fresh()
			main.arena.cars.clear()
			_force(hydra._tide)
			var hurt := false
			for i in 190:
				main.player.position = _spot(x, z)
				_play(1, {}, true)
				hurt = hurt or main.player.health < 5
				main.player.health = 5
			if not hurt:
				missed.append(Vector2(x, z))
	_check(missed.is_empty(), "the wave hits the whole bank, not at %s" % [missed])


func _bodies_stir_the_pond() -> void:
	var water: RefCounted = main.street._ripples
	_play(30)
	_check(water._bodies.has("hull0"), "her body pushes the water aside")
	_force(hydra._dive)
	_play(40)
	var foams: int = water._pulses.filter(func(p: Dictionary) -> bool: return p.foam == main.street.FOAM).size()
	_check(foams == 2, "her dive leaves foam once: 2 rings, not %d" % foams)
	_play(40)
	_check(not water._bodies.has("hull0"), "no hull at the surface while she is down")
	_fresh()
	_play(5)
	water._pulses.clear()
	var stone := Node3D.new()
	main.hazards.add_child(stone)
	stone.position = Vector3(30, 6, -30)
	main.hazards.toss(stone, Vector3.ZERO, Vector3.ZERO, 200)
	var rings := 0
	for i in 60:
		_play(1)
		rings += water._pulses.filter(func(p: Dictionary) -> bool: return p.t == 1 and p.at.distance_to(Vector2(30, -30)) < 1.0).size()
	_check(rings == 1, "a stone that falls into the pond makes one splash, not %d" % rings)
	_play(60)
	water._pulses.clear()
	main.street.ripple(Vector3(20, 0, -20), 1.0)
	_play(1)
	var sent: Vector4 = water._marks[0]
	_check(Vector2(sent.x, sent.y).distance_to(Vector2(20, -20) - water.area.position) < 0.1 and sent.w != 0.0, "the ring of a hit reaches the shader before the bodies")
	_check(maxi(water._marks.size(), water._froths.size()) <= water.MANY, "all %d marks and %d froths fit in the list" % [water._marks.size(), water._froths.size()])


func _she_does_not_fell_herself() -> void:
	held = false
	var falls := []
	for number in range(1, 9):
		main.restart(number)
		hydra = main.titan
		var bot := Bot.new()
		bot.rng.seed = number
		for i in 480:
			main.step(bot.think(main))
			main.player.health = 5
			if hydra.kneel > 0:
				falls.append(i)
				break
	_check(falls.size() <= 1, "she rarely falls in the first 8 seconds, falls at %s" % [falls])


func _holes() -> int:
	return main.hazards._items.filter(func(i: Dictionary) -> bool: return i.kind == "bit" and i.node.get_child_count() == 2 and i.node.get_child(1) is MultiMeshInstance3D).size()


func _claws_dig_holes_that_close() -> void:
	main.arena.cars.clear()
	main.arena.columns.clear()
	main.player.position = _spot(3, -1)
	_play(150)
	var before := _holes()
	_force(hydra._claw.bind(hydra._trunk.paws[1]))
	_play(90)
	_check(before == 8 and _holes() >= before + 3, "each claw tip digs a hole, %d, then %d" % [before, _holes()])
	for i in 3600:
		_play(1, {move = Vector2(1.0 if i / 200 % 2 == 0 else -1.0, 0)})
	_check(_holes() < 130, "old holes close, %d are left" % _holes())


func _a_struck_boulder_flies_back() -> void:
	main.arena.cars.clear()
	main.player.position = _spot(0, 6)
	_force(hydra._quarry.bind(_head("fire")))
	var marked := 0
	for i in 260:
		_play(1)
		marked += int(not main.hazards.incoming().is_empty())
	var stones: Array = main.hazards.boulders()
	_check(marked == hydra.PITCH.flight, "the boulder shows its mark for its whole flight, %d frames" % marked)
	_check(stones.size() == 1, "the boulder from the house stays on the ground")
	var health: float = hydra.health
	main.hazards.return_boulder(stones[0], 0.0)
	_play(30)
	_check(hydra.health < health and hydra.heads.any(func(h: Node3D) -> bool: return h.numb > 0), "a boulder sent back stuns a head")


func _claws_hold_the_ledge() -> void:
	_play(200)
	hydra._trunk._process(0.0)
	for paw: RefCounted in hydra._trunk.paws:
		_check(paw.dug and paw.tips.all(func(t: Vector3) -> bool: return t.y < 0.1 and t.y > -0.6), "each claw is in the ground, %s" % [paw.tips])
	var rig: Skeleton3D = hydra._trunk._rig
	for side: String in ["_l", "_r"]:
		for i in 4:
			var spot: Vector2 = hydra._trunk.paws[0].FINGERS[i]
			var tip := Vector3((10.4 + spot.x * 1.5) * (-1.0 if side == "_l" else 1.0), 0.82, spot.y)
			var bone := rig.find_bone("tip%d%s" % [i, side])
			var at: Vector3 = rig.get_bone_global_pose(bone) * rig.get_bone_global_rest(bone).affine_inverse() * tip
			_check(Coast.at(at) > Coast.WATER + 0.6 and at.y < 1.4 and at.y > 0.0, "finger %d%s hangs over the ledge, %s" % [i, side, at])


func _the_bank_is_the_same_everywhere() -> void:
	var paint: String = load("res://shaders/coast.gdshaderinc").code
	for line: String in ["HUB = vec2(%.1f, %.1f)" % [Coast.HUB.x, Coast.HUB.z], "RADIUS = %.1f" % Coast.RADIUS, "OVAL = vec2(%.1f, %.1f)" % [main.street.RIM.x, main.street.RIM.y]]:
		_check(line in paint, "the shaders know %s" % line)
	for spot: Vector2 in main.BANK:
		var at := Vector3(spot.x, 0, spot.y)
		var rim: float = (Vector2(spot.x, spot.y - Coast.HUB.z) / main.street.RIM).length()
		_check(absf(Coast.at(at)) < 0.2 or absf(rim - 1.0) < 0.02, "%s lies on an edge of the bank, %.2f m and %.3f" % [spot, Coast.at(at), rim])


func _her_heads_quarrel_before_the_fight() -> void:
	for skip: int in [0, 30, 150, 210, 300]:
		main.travel(1)
		main.phase = main.Phase.START
		held = false
		hydra = main.titan
		_play(40)
		_check(hydra._depth > 14.0 and hydra.heads.filter(func(h: Node3D) -> bool: return h.pos.y > 0.0).size() == 1, "one head rests in the calm pool, depth %.1f, %s" % [hydra._depth, hydra.heads.map(func(h: Node3D) -> int: return int(h.pos.y))])
		var still: Array = hydra.heads.map(func(h: Node3D) -> Vector3: return h.pos)
		_play(1, {roll = true}, true)
		_play(1, {}, true)
		_check(hydra.heads.all(func(h: Node3D) -> bool: return h.pos.distance_to(still[h.id]) < 0.6), "the scene goes on from the title")
		var at: Vector3 = main.player.position
		var frames := 1
		while main._camera.shot.is_valid() and frames < 460:
			_play(1, {move = Vector2.RIGHT, roll = frames == skip}, true)
			if frames == 120 and skip == 0:
				_check(main.player.position.distance_to(at) < 0.1 and hydra._attack.get_method() == "_hunger", "the hero waits while the heads quarrel")
			frames += 1
		_check(skip == 0 or hydra._solo_gap > 60, "a skip at %d leaves her rest, %d frames" % [skip, hydra._solo_gap])
		_check(frames < (430 if skip == 0 else skip + 60) and main.player.health == 5, "the scene ends after %d frames, skip %d" % [frames, skip])
		_play(70, {}, true)
		_check(not hydra._greeting and hydra._depth < 0.5 and not hydra._doing(["_hunger"]) and hydra.heads.all(func(h: Node3D) -> bool: return h.busy or h.pos.y > 3.0), "she stands ready after a skip at %d, depth %.1f, heads %s" % [skip, hydra._depth, hydra.heads.map(func(h: Node3D) -> String: return "%d m high, %d m off" % [h.pos.y, h.pos.distance_to(hydra._home(h))])])


func _kneel_offers_the_crown() -> void:
	_play(30)
	hydra.take("body", 0.0, 200.0, false)
	_play(70)
	var spot: Dictionary = hydra.targets().filter(func(t: Dictionary) -> bool: return t.part == "plug")[0]
	_check(spot.pos.y - spot.radius < 2.6 and Coast.at(spot.pos) > 0.0, "the gold head lies in reach")
	_check(absf(spot.pos.x - main.player.position.x) > 4.5, "the gold head falls beside the hero, %.1f m" % absf(spot.pos.x - main.player.position.x))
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
			for hand: RefCounted in hydra._hands.duplicate():
				hydra.take(hand.title(), 999.0, 0.0, false)
			for head: Node3D in hydra.heads.filter(func(h: Node3D) -> bool: return h.busy) + [_head("acid")]:
				if head.kind != "crown" and head.life == hydra.Life.WHOLE:
					_cut(head)
			for i in 1200:
				_play(1)
				if i > Hydra.STUMP_FRAMES + 90 and _over():
					break
			_check(hydra.heads.all(func(h: Node3D) -> bool: return h.pos.is_finite()) and _over(), "a cut in frame %d of %s ends cleanly" % [moment, title])


func _every_attack_ends_at_the_edges() -> void:
	for fury: bool in [false, true]:
		for spot: Vector3 in [_spot(-36, -5.5), _spot(36, -5.5), _spot(-30, 18), _spot(30, 18), _spot(0, 19.5)]:
			for title: String in _attacks():
				_fresh()
				hydra._fury = fury
				hydra._enraged = fury
				main.player.position = spot
				_play(20)
				_force(_attacks()[title])
				var lost := false
				var over := false
				for i in 540 if title == "cascade" else 330:
					_play(1)
					lost = lost or hydra.heads.any(func(h: Node3D) -> bool: return h.life == hydra.Life.WHOLE and absf(h.pos.x) > main.street.SIDE)
					over = over or _over()
				_check(over, "%s ends at %s" % [title, spot])
				_check(not lost, "%s at %s keeps each head between the houses" % [title, spot])


func _last_cut_ends_the_fight() -> void:
	hydra.take("crown", 99999.0, 0.0, false)
	_play(260, {melee_held = true, shoot_held = true})
	_check(main.phase == main.Phase.FIGHT and hydra.doomed(), "she waits for the last cut")
	_check(hydra.crown().nape().y < 6.0 and Coast.at(hydra.crown().pos) > 0.0, "the gold head hangs over the bank")
	_play(1, {melee = true})
	_play(main.VAULT_FRAMES + 40)
	_check(not hydra.doomed() and hydra.targets().is_empty(), "one press strikes the gold head")
	_play(Hydra.FALL_FRAMES + 80)
	_check(main.phase == main.Phase.WON, "then she falls")


func _nothing_moves_after_death() -> void:
	var ends: Array[Array] = []
	for skip: bool in [false, true]:
		_fresh()
		_cut(_head("acid"))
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
		_check(hydra.heads.all(func(h: Node3D) -> bool: return not h._drool.emitting and h.pos.y < 2.6 and Coast.at(h.pos) > 0.0), "each dead head lies on the bank and does not drool")
		_check(moved < 0.01, "nothing moves after death, %.2f m" % moved)
		ends.append(still)
	var gap := 0.0
	for i in ends[0].size():
		gap = maxf(gap, ends[0][i].distance_to(ends[1][i]))
	_check(gap < 0.5, "a skipped death ends in the same pose, %.2f m" % gap)


func _the_dead_hero_stays_in_sight() -> void:
	for spot: Vector3 in [_spot(0, 5), _spot(-14, 0), _spot(20, 10)]:
		_fresh()
		main.player.position = spot
		_play(40)
		_force(hydra._chain)
		main.player.health = 1
		hydra.numb(_head("poison").title())
		for i in 400:
			_play(1, {}, true)
			if main.phase == main.Phase.LOST:
				break
		_play(170, {}, true)
		_check(main.phase == main.Phase.LOST, "she dies at %s" % spot)
		var eye: Vector3 = main._camera.position
		var hero: Vector3 = main.player.position + Vector3.UP * 0.6
		for head: Node3D in hydra.heads:
			for joint: Vector3 in Array(head.neck.joints) + [head.pos, head.pos + head.look * 1.5 * head.size]:
				_check(Geometry3D.get_closest_point_to_segment(joint, hero, eye).distance_to(joint) > head.size, "%s does not hide the dead hero at %s" % [head.title(), spot])


func _limbs() -> Array:
	var list := [main.player.position, hydra._trunk.chest.origin]
	for head: Node3D in hydra.heads:
		list.append_array(head.neck.joints.slice(0, 12))
	return list


func _she_makes_a_last_stand() -> void:
	held = false
	main.hazards.patch("acid", main.player.position, 3.0, 300)
	hydra.health = Hydra.MAX_HEALTH * 0.24
	while not hydra._doing(["_despair"]):
		_play(1)
	hydra.take("burn", 9999.0, 999.0, false)
	hydra.quench()
	_check(hydra._doing(["_despair"]) and hydra.health > 0.0, "nothing ends her last stand before it starts")
	hydra.health = Hydra.MAX_HEALTH * 0.24
	var hurt := 0
	var forth: float = hydra.center().z
	for i in 300:
		_play(1, {}, true)
		if hydra._doing(["_despair"]):
			hurt += 5 - main.player.health
		main.player.health = 5
		if hydra._doing(["_cascade"]):
			break
	_check(hurt == 0, "nothing hits the hero while she hauls herself out")
	_check(hydra._doing(["_cascade"]) and hydra._dire, "the last stand always opens with the rolling chain")
	_check(hydra.center().z > forth + 2.5 and hydra._trunk.paws.all(func(p: RefCounted) -> bool: return Coast.at(p.pos) > 0.0 and p.pos.y < 1.5), "she lies half on the bank, body at %.1f" % hydra.center().z)
	_check(hydra._dread > 0.5, "her plates glow, dread %.2f" % hydra._dread)
	_cut(_head("acid"))
	_check(_head_of(hydra.Life.STUMP).span < Hydra.STUMP_FRAMES, "a stump grows back faster")


func _old_pools_dry_in_the_last_stand() -> void:
	_rage()
	var at: Vector3 = main.player.position
	main.hazards.patch("ice", at + Vector3(4, 0, 0), 2.6, 420)
	main.hazards.patch("acid", at + Vector3(-22, 0, 4), 2.6, 420)
	main.arena.cars.clear()
	main.hazards.fire(at + Vector3(2, 0, 4), 2.6, 900)
	main.hazards.fire(at + Vector3(22, 0, 4), 2.6, 900)
	_check(main.hazards.count("fire") == 2, "two fires burn")
	var wet: int = main.hazards.pools("water", Vector3.ZERO, 40.0).size()
	_play(110)
	main.hazards.warn_circle(at, 5.0, 60)
	_play(40)
	_check(main.hazards.count("fire") == 1, "a fire inside a new warning goes out, a far fire stays")
	_check(main.hazards.pools("ice", at, 8.0).is_empty(), "old ice beside a new warning goes away")
	_check(main.hazards.pools("acid", at, 40.0).size() == 1 and main.hazards.pools("water", Vector3.ZERO, 40.0).size() == wet, "far pools and the water of the suburb stay")


func _head_of(life: int) -> Node3D:
	return hydra.heads.filter(func(h: Node3D) -> bool: return h.life == life)[0]


func _she_tires_in_the_last_stand() -> void:
	_rage()
	held = false
	hydra._pause = 0
	hydra._last = "despair"
	var rests := 0
	var beats := 0
	var since := 0
	var longest := 0
	for i in 4200:
		_play(1, {move = Vector2(sin(i * 0.05), cos(i * 0.03))})
		hydra.health = Hydra.MAX_HEALTH * 0.2
		hydra.stagger = 0.0
		if hydra._attack.is_valid() and hydra._t == 1:
			beats += 1
			rests += int(hydra._doing(["_gasp", "_cascade"]))
		since = 0 if hydra._doing(["_gasp"]) or hydra.kneel > 0 else since + 1
		longest = maxi(longest, since)
	_check(hydra._options().keys().all(func(title: String) -> bool: return title in Hydra.LAST_BAG + ["gasp"]), "each attack of the last stand is in its bag, %s" % [hydra._options().keys()])
	_check(longest <= 18 * 60, "she rests at least each 18 seconds, longest %.1f" % (longest / 60.0))
	_check(rests >= 2 and beats >= rests * 2, "she gets tired after a chain of attacks, %d rests in %d attacks" % [rests, beats])


func _the_last_stand_is_faster() -> void:
	held = false
	var begun := [0, 0]
	for last in 2:
		for number in 4:
			main.restart(number + 1)
			hydra = main.titan
			hydra._fury = true
			hydra._enraged = true
			if last:
				_rage()
			hydra._pause = 0
			hydra._last = "breath"
			for i in 1800:
				_play(1, {move = Vector2(sin(i * 0.05), cos(i * 0.03))})
				hydra.health = Hydra.MAX_HEALTH * (0.2 if last else 0.4)
				hydra.stagger = 0.0
				begun[last] += int(hydra._attack.is_valid() and hydra._t == 1 and main.freeze == 0 and not hydra._doing(["_gasp"]))
	_check(begun[1] >= begun[0] * 1.2, "the last stand has more attacks than the second phase, %d against %d" % [begun[1], begun[0]])


func _a_shot_pushes_the_head_back() -> void:
	main.arena.cars.clear()
	for title: String in ["spit", "breath"]:
		_fresh()
		main.player.position = _spot(0, 6)
		_force(_attacks()[title])
		var head: Node3D = _head("acid" if title == "spit" else "fire")
		var worst := 0.0
		var before: Vector3 = head.pos
		for i in 90:
			_play(1)
			worst = maxf(worst, (before - head.pos).dot(Build.flat(head.look).normalized()))
			before = head.pos
		_check(worst > 0.5, "%s kicks the head back, %.2f m in a frame" % [title, worst])


func _a_thrown_thing_keeps_its_speed() -> void:
	for title: String in ["toss", "quarry"]:
		_fresh()
		main.player.position = _spot(3, 6)
		_play(40)
		main.arena.cars.assign([main.arena.cars[4]])
		_force(_attacks()[title])
		var was := Vector3.INF
		var step := Vector3.ZERO
		var worst := 1.0
		var apart := 0.0
		for i in 160:
			_play(1)
			var stones: Array = main.hazards.stones()
			if stones.is_empty() or stones[0].get_meta("state").rest:
				continue
			var state: Dictionary = stones[0].get_meta("state")
			var now: Vector3 = stones[0].position - was if was != Vector3.INF else Vector3.ZERO
			if state.get("flying", false) and step.length() > 0.2:
				worst = minf(worst, now.normalized().dot(step.normalized()))
				apart = maxf(apart, absf(now.length() / step.length() - 1.0))
				break
			step = now
			was = stones[0].position
		_check(worst > 0.9 and worst < 1.0 and apart < 0.35, "%s leaves with the speed of the limb, direction %.2f, speed off by %.0f%%" % [title, worst, apart * 100.0])


func _she_swims_with_weight() -> void:
	_play(60)
	main.player.position = _spot(20, 6)
	var before: float = hydra.center().x
	var last := 0.0
	var jerk := 0.0
	var most := 0.0
	for i in 260:
		_play(1)
		var speed: float = hydra.center().x - before
		before = hydra.center().x
		jerk = maxf(jerk, absf(speed - last))
		most = maxf(most, speed)
		last = speed
	_check(most > 0.07 and jerk < 0.01, "she builds up speed and brakes, fastest %.3f, jerk %.3f" % [most, jerk])
	_check(absf(last) < 0.005 and before > 5.0, "then she lies still beside the hero, at %.1f" % before)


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
