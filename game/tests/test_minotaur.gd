extends SceneTree

const Bot = preload("res://tests/bot.gd")
const Build = preload("res://build.gd")
const Minotaur = preload("res://minotaur.gd")
const Frame = Minotaur.Frame

const RITE := 270

var main: Node3D
var him: Node3D
var failures := 0
var held := true


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	main.travel(main.stage_of("minotaur"))
	var asked := OS.get_cmdline_user_args()
	var tests: Array[Callable] = [_a_pillar_holds_his_horns, _no_pillar_no_hold, _a_broken_hold_closes_the_ring, _he_throws_the_axe_twice, _low_stone_blocks_nothing, _he_fights_at_the_back_wall, _walls_break_in_the_charge, _a_horn_ploughs_the_floor, _his_palm_stays_inward, _his_wrists_never_flip, _his_fist_closes_around_the_axe, _walls_stop_shots_and_the_hero, _the_maze_changes_at_half_health, _hoofs_stay_planted, _strikes_land_on_their_circle, _hits_stay_inside_their_warning, _a_still_player_loses, _wind_ups_stay_on_the_screen, _every_attack_can_be_dodged, _broken_parts_remove_their_attacks, _a_broken_horn_is_gone, _a_break_during_each_attack_is_safe, _a_struck_slab_stuns_him, _an_amphora_stuns_him, _the_bones_bring_him_down, _a_pillar_catches_the_axe, _kneel_offers_the_ring, _he_tears_his_axe_out_of_the_floor, _a_skipped_scene_leaves_no_trace, _every_attack_ends_at_the_edges, _last_hit_ends_the_fight, _nothing_moves_after_death, _hydra_leads_to_the_minotaur, _the_arm_follows_the_boulder, _the_throw_keeps_his_shoulder, _each_ground_slam_has_a_circle, _the_slab_never_leaves_his_palm, _the_last_quarter_starts_his_last_stand, _the_last_stand_works_without_an_axe, _his_last_stand_is_faster, _a_chain_leaves_him_breathless, _a_pillar_stops_the_last_run, _he_breaks_pillars_in_the_first_runs, _the_fall_stops_his_last_attacks, _he_hurries_only_before_a_strike, _nothing_hides_the_hero, _the_loincloth_keeps_its_shape, _the_loincloth_trails_and_comes_to_rest, _the_loincloth_survives_a_cut, _his_charge_opens_each_wing, _he_never_runs_on_the_spot, _a_shut_wing_stops_the_hero, _his_last_stand_opens_every_wing, _a_wing_is_no_safe_place, _a_restart_shuts_the_wings]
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
	him = main.titan
	him._last = "roar"
	held = true


func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("  FAIL: " + what)


func _play(frames: int, change := {}, mortal := false) -> void:
	for i in frames:
		var input := Bot.idle()
		input.merge(change, true)
		if held and not main.titan._attack.is_valid():
			main.titan._pause = 1 << 30
		main.step(input)
		if not mortal:
			main.player.health = 5


func _force(title: String, fury := false) -> void:
	if title in LAST:
		_despairs()
	if title == "smash":
		him.take("axe", 999.0, 0.0, false)
		him.stagger = 0.0
	him._stop()
	him._fury = fury
	him._enraged = fury
	him._attack = Callable(him, "_" + title)
	him._t = 0
	him._runs = 0
	him._begun = 0
	him._marks.clear()


func _despairs() -> void:
	him._enraged = true
	him._dire = true
	him._dread = 1.0
	him._opened = true
	him._break_axe()


func _moods(title: String) -> Array:
	return [true] if title in LAST else [false, true]


func _bare() -> void:
	main.arena.columns.clear()
	main.arena.cars.clear()
	main.arena.walls.clear()


const ATTACKS := ["cleave", "whirl", "charge", "gore", "throw", "stomp", "hurl", "swat", "smash"]
const LAST := ["rush", "flurry", "leap"]
const NEAR := {gore = 9.0, swat = 5.0, stomp = 7.0, smash = 9.0, whirl = 10.0, flurry = 10.0}


func _over() -> bool:
	return not him._attack.is_valid()


func _lure() -> Dictionary:
	main.arena.walls.clear()
	main.arena.cars.clear()
	var pillar: Dictionary = main.arena.columns[0]
	him.frame.at = pillar.pos + Vector3(16, 0, 4)
	him.frame.yaw = -1.8
	for foot in him.frame.feet:
		foot.pos = him.frame.stance(foot)
	main.player.position = pillar.pos + Vector3(4.4, 0, 1.2)
	_play(2)
	_force("charge")
	return pillar


func _a_pillar_holds_his_horns() -> void:
	var pillar := _lure()
	for i in 130:
		if him._doing(["_stuck"]):
			break
		if i == 48:
			main.player.position += Vector3(0, 0, 8)
		_play(1)
	_check(him._doing(["_stuck"]), "his horns stick in the pillar")
	_play(20)
	var ring: Array = him.targets().filter(func(t: Dictionary) -> bool: return t.part == "plug")
	_check(ring.size() == 1 and ring[0].pos.y - ring[0].radius < 2.6, "the ring hangs in reach")
	var health: float = him.health
	him.take("plug", 20.0, 0.0, false)
	_check(him.health < health - 20.0, "a hit on the ring counts more")
	_play(130)
	_check(him._doing(["_stuck"]) and pillar in main.arena.columns, "he is held for more than two seconds")
	_play(90)
	_check(not him._doing(["_stuck"]) and not pillar in main.arena.columns, "then he tears free and the pillar falls")


func _a_broken_hold_closes_the_ring() -> void:
	_lure()
	for i in 130:
		if him._doing(["_stuck"]):
			break
		if i == 48:
			main.player.position += Vector3(0, 0, 8)
		_play(1)
	_play(20)
	him.parts.horns = 5.0
	him.take("horns", 10.0, 0.0, false)
	_check(not him.exposed(), "a hold that breaks closes the ring")


func _he_throws_the_axe_twice() -> void:
	_bare()
	main.player.position = Vector3(0, 0, 6)
	_play(30)
	_force("throw")
	var throws := 0
	var before := false
	for i in 400:
		_play(1)
		throws += int(him._loose and not before)
		before = him._loose
	_check(throws == 2, "the axe flies %d times" % throws)


func _low_stone_blocks_nothing() -> void:
	_bare()
	_play(5)
	var count: int = main.arena.blocks().size()
	main.arena._lift_wall(main.player.position + Vector3(0, 0, -1), 0.0)
	_play(5)
	_check(main.arena.blocks().size() == count, "a wall below the floor does not block")
	_play(80)
	_check(main.arena.blocks().size() == count + 1, "a risen wall blocks")


func _he_fights_at_the_back_wall() -> void:
	him.parts.horns = 0.0
	him._last = "stomp"
	held = false
	var attacks := 0
	for i in 1200:
		main.player.position = Vector3(0, 0, -22.0)
		attacks += int(him._attack.is_valid() and him._t == 1)
		_play(1)
	_check(attacks >= 5, "he attacks a hero at the back wall, %d times" % attacks)


func _no_pillar_no_hold() -> void:
	_bare()
	main.player.position = Vector3(4, 0, 6)
	_force("charge")
	var stuck := false
	for i in 700:
		_play(1)
		stuck = stuck or him._doing(["_stuck"])
	_check(not stuck and _over(), "a charge without a pillar only ends in a short daze")


func _walls_break_in_the_charge() -> void:
	main.arena.columns.clear()
	main.arena.cars.clear()
	main.player.position = Vector3(0, 0, 8)
	var before: int = main.arena.walls.size()
	_force("charge")
	_play(120)
	_check(main.arena.walls.size() < before, "the charge breaks a wall")


func _a_horn_ploughs_the_floor() -> void:
	for row: Array in [["charge", 0], ["charge", 1], ["gore", 0]]:
		_fresh()
		_bare()
		main.player.position = Vector3(0, 0, 14)
		_play(20)
		_force(row[0])
		him._runs = row[1]
		var ploughs := 0
		var rubs := 0
		var least := INF
		for i in 90:
			_play(1)
			if not him._doing(["_" + row[0]]):
				break
			var tips := [-1.0, 1.0].map(func(side: float) -> float: return him.frame.on_head(him.Frame.HORN_TIP * Vector3(side, 1, 1)).y)
			least = minf(least, tips.min())
			var snout := minf(him.frame.on_head(him.Frame.SNOUT[0]).y, him.frame.on_head(him.Frame.SNOUT[1]).y)
			least = minf(least, snout)
			rubs += int(snout < 0.3)
			if tips.min() < him.TOUCHES:
				ploughs += 1
				_check(tips.max() > 3.0, "%s: only one horn is on the floor, the other is at %.1f m" % [row, tips.max()])
		_check(ploughs > 1 and least > -0.05, "%s: a horn ploughs in %d frames and nothing goes through the floor, lowest %.2f m" % [row, ploughs, least])
		_check(rubs == 0, "%s: his snout stays off the floor, %d frames below 0.3 m" % [row, rubs])


func _his_palm_stays_inward() -> void:
	for row: Array in [["walk", true], ["reel", true], ["charge", true], ["gore", true], ["walk", false], ["reel", false], ["charge", false], ["gore", false], ["rush", false], ["rush", true]]:
		_fresh()
		_bare()
		main.player.position = Vector3(0, 0, 14)
		if not row[1]:
			him.take("axe", 999.0, 0.0, false)
		_play(80)
		if row[0] == "reel":
			him._start_reel(80)
		elif row[0] == "walk":
			main.player.position = Vector3(-20, 0, -14)
		else:
			_force(row[0])
		var least := 1.0
		for i in 110:
			_play(1)
			for hand: RefCounted in him.frame.hands:
				if i > 20:
					least = minf(least, (hand.palm.basis.x.normalized() as Vector3).dot(him.frame.chest.basis.x.normalized()))
		_check(least > (0.0 if row[0] == "rush" else 0.5), "%s, with axe %s: the palms of both hands face his body, least %.2f of 1" % (row + [least]))


func _his_wrists_never_flip() -> void:
	for title: String in ["whirl", "flurry"]:
		_fresh()
		_bare()
		_play(80)
		_force(title)
		var was := [Basis(), Basis()]
		var worst := 0.0
		for i in 150:
			_play(1)
			for h in 2:
				var now: Basis = him.frame.hands[h].palm.basis.orthonormalized()
				worst = maxf(worst, now.get_rotation_quaternion().angle_to((was[h] as Basis).get_rotation_quaternion()) if i else 0.0)
				was[h] = now
		_check(worst < 1.4, "%s: a hand turns %.0f degrees in one frame" % [title, rad_to_deg(worst)])


func _his_fist_closes_around_the_axe() -> void:
	_bare()
	_play(80)
	var hand: RefCounted = him.frame.hands[1]
	var haft: Vector3 = hand.palm.affine_inverse() * hand.pos
	for f in 4:
		var chain: Array = hand.grip.chains[f]
		var joints: Array = range(4).map(func(i: int) -> Vector3: return hand.grip.bone(f, mini(i, 2)) * (chain[i] as Vector3))
		var bend := rad_to_deg((joints[1] - joints[0] as Vector3).angle_to(chain[1] - chain[0]))
		_check(bend > 25.0 and joints[1].x < joints[0].x - 0.4, "finger %d: the knuckle bends to the palm, %.0f degrees" % [f, bend])
		for i in 3:
			var along: Vector3 = hand.grip.hinge
			var gap := Geometry3D.get_closest_point_to_segment(haft.slide(along), (joints[i] as Vector3).slide(along), (joints[i + 1] as Vector3).slide(along)).distance_to(haft.slide(along))
			_check(absf(gap - 0.7) < 0.15, "finger %d, bone %d touches the haft, %.2f from its middle" % [f, i, gap])
	var thumb: Array = him.frame.THUMB.map(him.frame._spot)
	for i in 2:
		for k in 3:
			var chain: Array = hand.grip.chains[3]
			var near := Geometry3D.get_closest_points_between_segments(hand.thumb[i] * thumb[i], hand.thumb[i] * thumb[i + 1], hand.grip.bone(3, k) * chain[k], hand.grip.bone(3, k) * chain[k + 1])
			_check(near[0].distance_to(near[1]) > 0.55, "thumb bone %d stays outside of bone %d of the first finger, %.2f apart" % [i, k, near[0].distance_to(near[1])])


func _walls_stop_shots_and_the_hero() -> void:
	var wall: Dictionary = main.arena.walls[2]
	main.player.position = wall.pos + Vector3(0, 0, 3)
	_play(60, {move = Vector2.UP})
	_check(main.player.position.z > wall.pos.z + 1.0, "a wall stops the hero")
	_check(main.arena.shot(wall.pos + Vector3(0, 1.4, 3), wall.pos + Vector3(0, 1.4, -3)), "a wall stops a low shot")
	_check(not main.arena.shot(wall.pos + Vector3(0, 6, 3), wall.pos + Vector3(0, 6, -3)), "a high shot passes over it")


func _the_maze_changes_at_half_health() -> void:
	var before: int = main.arena.columns.size()
	held = false
	him.health = 1000.0
	him._pause = 0
	_play(130)
	_check(main.arena.walls.any(func(w: Dictionary) -> bool: return w.kind == "Maze" and absf(w.node.position.y) < 0.1), "labyrinth walls rise from the floor")
	_check(main.arena.columns.size() > before - 2 and him._enraged, "fresh pillars rise too")


func _hoofs_stay_planted() -> void:
	main.player.position = Vector3(20, 0, 10)
	var worst := 0.0
	var steps := 0
	for i in 300:
		var before: Array = him.frame.feet.map(func(f: RefCounted) -> Vector3: return f.pos)
		var still: Array = him.frame.feet.map(func(f: RefCounted) -> bool: return f.step >= f.frames)
		_play(1)
		for k in 2:
			if still[k] and him.frame.feet[k].step >= him.frame.feet[k].frames:
				worst = maxf(worst, before[k].distance_to(him.frame.feet[k].pos))
			steps += int(still[k] and him.frame.feet[k].step < him.frame.feet[k].frames)
	_check(steps > 4 and worst < 0.01, "he walks in %d steps and a planted hoof slides %.2f m" % [steps, worst])


func _strikes_land_on_their_circle() -> void:
	for x: float in [-9.0, 0.0, 9.0]:
		_fresh()
		_bare()
		main.player.position = Vector3(x, 0, 2)
		_play(40)
		_force("cleave")
		for i in 90:
			_play(1)
			if him._t == 49:
				break
		_check(Build.flat(him._blade - him._aim).length() < 0.6 and him._blade.y < 1.8, "the axe lands on its circle at x %.0f, %.1f m beside it" % [x, Build.flat(him._blade - him._aim).length()])


func _hits_stay_inside_their_warning() -> void:
	for title: String in ATTACKS + LAST:
		for fury: bool in _moods(title):
			var outside := 0
			var cause := ""
			var turn := 0
			for x in range(-24, 25, 8):
				for z in range(-18, 21, 6):
					_fresh()
					_bare()
					main.player.position = [Vector3(2, 0, 2), Vector3(-14, 0, -4), Vector3(12, 0, 6)][turn % 3]
					turn += 1
					_play(4)
					_force(title, fury)
					_play(2)
					main.player.position = Vector3(x, 0, z)
					var warned := -99
					for i in 120:
						for item: Dictionary in main.hazards._items:
							if item.kind == "ring" and item.node.visible and Build.flat(item.node.position - main.player.position).length() < item.node.get_meta("radius") + 3.0:
								warned = i
							elif item.node.has_meta("half") and item.kind != "bit":
								var half: Vector2 = item.node.get_meta("half") + Vector2.ONE * 0.8
								var local: Vector3 = item.node.transform.affine_inverse() * main.player.position
								if absf(local.x) < half.x and absf(local.z) < half.y:
									warned = i
						_play(1, {}, true)
						if main.player.health < 5 and i - warned > 12 and main.cause != "Burns":
							outside += 1
							cause = main.cause
						main.player.health = 5
			_check(outside == 0, "%s%s hits only where it warns, %d hits outside, last %s" % [title, " (fury)" if fury else "", outside, cause])


func _a_still_player_loses() -> void:
	held = false
	him._pause = 0
	him._last = ""
	for i in 4000:
		if main.phase == main.Phase.LOST:
			break
		_play(1, {}, true)
	_check(main.phase == main.Phase.LOST and main.cause != "", "a still player loses to a named hit")
	print("  still player lasted %.1f s, last hit: %s" % [main.frame / 60.0, main.cause])
	_play(31, {}, true)
	_play(1, {roll = true}, true)
	_check(main.phase == main.Phase.FIGHT and main.stage.title == "Minotaur", "Space retries the same titan")


func _wind_ups_stay_on_the_screen() -> void:
	var worst := 0.0
	var where := ""
	for title: String in ATTACKS + ["rush", "flurry"]:
		_fresh()
		main._camera.title = 0.0
		main.player.position = Vector3(0, 0, 6)
		_play(90)
		_force(title)
		for i in 60:
			_play(1)
			for at: Vector3 in [him.frame.hands[0].pos, him.frame.hands[1].pos, him.frame.on_head(him.Frame.BROW), him._blade if not him._loose else Vector3.ZERO]:
				var seen: Vector3 = main._camera.transform.affine_inverse() * at
				var high := seen.y / (-seen.z * tan(deg_to_rad(main._camera.fov * 0.5)))
				if high > worst:
					worst = high
					where = title
	_check(worst < 0.95, "each wind-up stays on the screen, highest %.2f in %s" % [worst, where])


func _dodge(title: String, fury: bool, way: Vector2, lead: int, zigzag := false) -> int:
	_fresh()
	_bare()
	main.player.position = Vector3(0, 0, -11.0 + NEAR.get(title, 14.0))
	_play(60)
	main.player.health = 5
	_force(title, fury)
	var hits := 0
	for i in 330:
		var now := false
		for item: Dictionary in main.hazards._items:
			var at: Vector3 = main.player.position - item.node.position
			if item.kind == "ring" and item.node.visible:
				now = now or absf(Build.flat(at).length() - item.node.get_meta("radius")) < 1.6
			elif item.node.has_meta("half") and item.kind in ["warning", "stray", "splat", "blast", "rock", "topple"]:
				var half: Vector2 = item.node.get_meta("half")
				var local: Vector3 = item.node.transform.affine_inverse() * main.player.position
				var inside := absf(local.x) < half.x + 0.4 and absf(local.z) < half.y + 0.4
				now = now or inside and item.node.get_meta("paint").get_shader_parameter("fill") > 1.0 - lead * 0.01
		_play(1, {move = way, roll = now and lead > 0}, true)
		if zigzag and main.player.state == main.player.State.ROLL and main.player._t == 1:
			way = -way
		hits += 5 - main.player.health
		main.player.health = 5
	return hits


func _every_attack_can_be_dodged() -> void:
	for title: String in ATTACKS + LAST:
		for fury: bool in _moods(title):
			_check(_dodge(title, fury, Vector2.ZERO, 0) > 0, "%s hits a hero who stands still" % title)
			var least := 99
			for lead: int in [12, 20, 30, 45]:
				for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2(0.7, 0.7), Vector2(-0.7, 0.7)]:
					for zigzag: bool in [false, true]:
						if least > 0:
							least = mini(least, _dodge(title, fury, way, lead, zigzag))
			_check(least == 0, "%s%s can be dodged with rolls, best try took %d hits" % [title, " (fury)" if fury else "", least])


func _broken_parts_remove_their_attacks() -> void:
	for row: Array in [["axe", ["cleave", "whirl", "throw"]], ["horns", ["charge", "gore"]], ["hooves", ["stomp"]]]:
		_fresh()
		_check(row[1].all(func(t: String) -> bool: return him._options().has(t)), "%s has its attacks" % row[0])
		var broken: int = main.broken
		him.take(row[0], 9999.0, 0.0, false)
		him.health = 1500.0
		him._slain = false
		_check(not row[1].any(func(t: String) -> bool: return him._options().has(t)), "a broken %s takes its attacks away" % row[0])
		_check(main.broken == broken + 1, "the break counts once")


func _a_broken_horn_is_gone() -> void:
	him.take("horns", 700.0, 0.0, false)
	_play(200)
	_check(not him.frame.horned[1] and him.frame.horned[0], "one horn breaks off and one stays")
	_check(him.targets().any(func(t: Dictionary) -> bool: return t.part == "head"), "his head can still be hit")
	him.take("axe", 700.0, 0.0, false)
	_play(120)
	var still: Transform3D = him.frame.axe.transform
	_play(30)
	_check(still.is_equal_approx(him.frame.axe.transform) and still.origin.y > 0.0 and still.origin.y < 2.0, "the lost axe lies on the floor")


func _a_break_during_each_attack_is_safe() -> void:
	for title: String in ATTACKS + LAST:
		for moment: int in [5, 30, 46, 62, 80]:
			_fresh()
			_play(20)
			_force(title, moment % 2 == 0)
			_play(moment)
			for part: String in ["axe", "horns", "hooves"]:
				if him.parts[part] > 0.0:
					him.parts[part] = 1.0
					him.take(part, 5.0, 0.0, false)
			for i in 700:
				_play(1)
				if _over():
					break
			_check(_over() and him.frame.at.is_finite() and him.frame.head.origin.is_finite(), "a break in frame %d of %s ends cleanly" % [moment, title])


func _a_struck_slab_stuns_him() -> void:
	_bare()
	main.hazards.boulder(Vector3(0, 0, 4), 30, him, null, 3.0, func() -> Vector3: return Vector3(0, 8, -8))
	main.player.position = Vector3(10, 0, 12)
	_play(40)
	var health: float = him.health
	main.hazards.return_boulder(main.hazards.boulders()[0], 0.0)
	_play(30)
	_check(him.health < health - 50.0 and him._doing(["_reel"]) and him.exposed(), "his own slab makes him reel and opens the ring")


func _an_amphora_stuns_him() -> void:
	main.arena.walls.clear()
	main.arena.columns.clear()
	var jar: Dictionary = main.arena.cars[0]
	jar.pos = him.frame.at + Vector3(-2, 0, 9)
	main.player.position = jar.pos + Vector3(0, 0, 2.5)
	main.arena.strike(main._in_reach.bind(main.player.position, Vector3.FORWARD, 3.0), Vector3.FORWARD, 0.0)
	_play(60)
	_check(him._doing(["_reel"]), "a struck amphora bursts at his hoof and he reels")


func _the_bones_bring_him_down() -> void:
	main.arena.shot(main.arena.towers[0].pos + Vector3.ONE, main.arena.towers[0].pos)
	_play(46)
	_check(him.kneel > 0 and main.arena.towers.size() == 1, "the hanging bones fall on him and he kneels")


func _a_pillar_catches_the_axe() -> void:
	main.arena.walls.clear()
	main.arena.columns.assign([main.arena.columns[2]])
	var pillar: Dictionary = main.arena.columns[0]
	main.player.position = pillar.pos + Build.flat(pillar.pos - him.frame.at).normalized() * 4.0
	_play(60)
	_force("throw")
	_play(90)
	_check(main.arena.columns.is_empty() and him._doing(["_reel"]), "a pillar stops the thrown axe")


func _kneel_offers_the_ring() -> void:
	_play(30)
	him.take("body", 0.0, 200.0, false)
	_play(80)
	var spot: Dictionary = him.targets().filter(func(t: Dictionary) -> bool: return t.part == "plug")[0]
	_check(spot.pos.y - spot.radius < 1.0 and spot.pos.y > 0.3, "the ring lies on the floor, %.1f m high" % spot.pos.y)
	main.player.health = 2
	var health: float = him.health
	him.take("plug", 40.0, 0.0, true)
	_check(main.player.health == 3 and him.health <= health - 119.0, "a finisher heals and hits three times as hard")
	_play(Minotaur.RISE_FRAMES + 30)
	_check(him.kneel == 0, "then he rises")


func _wake() -> void:
	main.travel(main.stage_of("minotaur"))
	main.phase = main.Phase.START
	main.player.position = Vector3(0, 0, 8)
	him = main.titan
	held = false
	_play(20)
	_play(1, {roll = true}, true)


func _he_tears_his_axe_out_of_the_floor() -> void:
	_wake()
	var stuck: Vector3 = him._blade
	_check(stuck.y < 1.0 and Build.flat(stuck - him.SUNK - him.START).length() < 0.1, "the axe starts in the floor")
	var worst := {pulled = 0.0, off = 0.0, wrist = 0.0}
	var faced := -1.0
	var lowest := INF
	var frames := 0
	while main._camera.shot.is_valid() and not main._camera._leaving and frames < 500:
		_play(1, {move = Vector2.RIGHT}, true)
		frames += 1
		var t: int = him._t
		if t < him.WAKE.free:
			worst.pulled = maxf(worst.pulled, him._blade.distance_to(stuck))
		if t > him.WAKE.take + 6 and t < him.WAKE.free:
			var shaft: Vector3 = him.frame.axe.transform.basis.y.normalized()
			for hand: RefCounted in him.frame.hands:
				worst.off = maxf(worst.off, (hand.pos - him._blade).slide(shaft).length())
		for hand: RefCounted in him.frame.hands:
			worst.wrist = maxf(worst.wrist, hand.way.angle_to(hand.limb.lower.transform.basis.y))
		if t > him.WAKE.roar + 12 and t < him.WAKE.end:
			var way: Vector3 = (him.frame.head.basis * him.frame._face.basis.z).normalized()
			faced = maxf(faced, way.angle_to(main._camera.position - him.ankle()))
			lowest = minf(lowest, him.frame.jaw)
		if t == him.WAKE.hush + 10:
			var aim: Vector3 = him.frame.axe.transform.basis.y.normalized()
			_check(aim.angle_to(main.player.position + Vector3.UP - him._blade) < 0.25, "he points the axe at her")
	_check(main.player.position.distance_to(Vector3(0, 0, 8)) < 0.1, "the hero waits")
	_check(worst.pulled < 1.2, "the axe sticks until it breaks out, %.1f m" % worst.pulled)
	_check(worst.off < 0.35, "both hands stay on the shaft, %.2f m off" % worst.off)
	_check(worst.wrist < 1.25, "his wrists stay straight, %d deg" % rad_to_deg(worst.wrist))
	_check(faced > 0.0 and faced < 0.75 and lowest > 0.4, "he roars into the camera, %d deg off, jaw %.2f" % [rad_to_deg(faced), lowest])
	_check(frames > 240 and frames < 420, "the scene takes %.1f s" % (frames / 60.0))
	_play(60, {}, true)
	_check(not main._camera.shot.is_valid() and main.player.health == 5 and main.frame < 60, "then the fight starts")


func _a_skipped_scene_leaves_no_trace() -> void:
	for moment: int in [2, 50, 110, 141, 170, 215, 262, 300]:
		_wake()
		_play(moment, {}, true)
		_play(1, {roll = true}, true)
		_play(70, {}, true)
		held = true
		_check(not main._camera.shot.is_valid() and not him._doing(["_awaken"]) and main.player.health == 5, "Space at frame %d starts the fight" % moment)
		him._stop()
		_play(60)
		_check(not him._sunk and him.armed() and not him._loose and absf(him.frame.blown) < 0.01 and him._blade.y > 2.0 and him.frame.look.length() < 1.2, "he stands ready after Space at frame %d" % moment)
		_check(main.arena.walls.all(func(w: Dictionary) -> bool: return w.node.visible), "all walls are back after Space at frame %d" % moment)


func _every_attack_ends_at_the_edges() -> void:
	for fury: bool in [false, true]:
		for spot: Vector3 in [Vector3(-22, 0, -16), Vector3(22, 0, -16), Vector3(-22, 0, 16), Vector3(22, 0, 16)]:
			for title: String in ATTACKS + (LAST if fury else []):
				_fresh()
				main.player.position = spot
				_play(20)
				_force(title, fury)
				var lost := false
				for i in 620:
					_play(1)
					lost = lost or him._inside(him.frame.at).distance_to(Build.flat(him.frame.at)) > 1.0
					if _over():
						break
				_check(_over(), "%s ends at %s" % [title, spot])
				_check(not lost, "%s at %s keeps him in the hall" % [title, spot])


func _last_hit_ends_the_fight() -> void:
	him.take("body", 99999.0, 0.0, false)
	_play(300, {melee_held = true, shoot_held = true})
	_check(main.phase == main.Phase.FIGHT and him.doomed(), "he waits for the last strike")
	_check(him.weak_spot().y < 2.0, "the ring hangs low")
	_play(1, {melee = true})
	_check(main.said > 0 and him.myth == him.Myth.LISTENS, "she says his name and he listens")
	_play(RITE)
	_check(not him.doomed() and him.targets().is_empty(), "one press ends him")
	_check(him.frame.horned.count(false) == 1 and him._spike.position.distance_to(him.heart()) < 6.0, "his own horn stands in his heart")
	_play(Minotaur.FALL_FRAMES + 80)
	_check(main.phase == main.Phase.WON, "then he falls")


func _nothing_moves_after_death() -> void:
	for spot: Vector3 in [Vector3(0, 0, -10), Vector3(-19, 0, 8), Vector3(19, 0, -18)]:
		var ends: Array[Array] = []
		for skip: bool in [false, true]:
			_fresh()
			him.frame.at = spot
			_play(4)
			him.take("body", 99999.0, 0.0, false)
			_play(330)
			_play(1, {melee = true})
			_play(RITE + 90)
			if skip:
				_play(1, {roll = true})
				_check(main.phase == main.Phase.WON and him.fallen < Minotaur.FALL_FRAMES, "Space shows the result at once")
			_play(Minotaur.FALL_FRAMES + 60)
			var still := _limbs()
			_play(60)
			var moved := 0.0
			for i in still.size():
				moved = maxf(moved, still[i].distance_to(_limbs()[i]))
			_check(moved < 0.01, "nothing moves after death, %.2f m" % moved)
			_check(him.frame.chest.origin.is_finite() and him.frame.on_head(him.Frame.FACE).y < 3.0, "he lies on the floor")
			ends.append(still)
		var gap := 0.0
		for i in ends[0].size():
			gap = maxf(gap, ends[0][i].distance_to(ends[1][i]))
		_check(gap < 0.5, "a skipped death ends in the same pose, %.2f m" % gap)


func _limbs() -> Array:
	var f: Node3D = him.frame
	var list := [f.on_head(f.RING), f.chest * f.SHOULDER, f.hips * f.HIP, f.axe.transform.origin]
	for hand: RefCounted in f.hands:
		list.append_array([hand.pos, hand.limb.lower.transform.origin])
	for foot: RefCounted in f.feet:
		list.append_array([foot.pos, foot.hock, foot.limb.lower.transform.origin])
	return list


func _hydra_leads_to_the_minotaur() -> void:
	main.travel(main.stage_of("hydra"))
	main.phase = main.Phase.WON
	main._wait = 0
	_play(1, {roll = true})
	_check(main.stage.title == "Minotaur" and main.phase == main.Phase.FIGHT, "after the Hydra, Space opens the Minotaur")
	main.travel(main.stage_of("minotaur"))


func _fight_can_be_finished() -> void:
	for run: Array in [[1.0, 1], [0.9, 2]]:
		main.restart(run[1])
		seed(run[1])
		var bot := Bot.new()
		bot.skill = run[0]
		bot.rng.seed = run[1]
		var hits := 0
		for i in 60 * 420:
			main.step(bot.think(main))
			hits += 5 - main.player.health
			main.player.health = 5
			if main.phase == main.Phase.WON:
				break
		_check(main.phase == main.Phase.WON, "a bot with skill %.1f wins" % run[0])
		print("  bot skill %.1f: won in %d s, hits taken %d" % [run[0], main.frame / 60, hits])


func _the_arm_follows_the_boulder() -> void:
	for x: float in [-14.0, 0.0, 14.0]:
		_fresh()
		_bare()
		_play(30)
		main.player.position = him.frame.at + Vector3(x, 0, 16)
		_force("hurl")
		var hand: RefCounted = him.frame.hands[0]
		var was: Vector3 = hand.pos
		var rock := Vector3.ZERO
		var flight := Vector3.ZERO
		var since := -1
		for i in 130:
			_play(1)
			var stones: Array = main.hazards.stones()
			if since < 0 and not stones.is_empty() and stones[0].get_meta("state").get("flying", false) and stones[0].position.distance_to(rock) > 0.3:
				since = 0
				flight = (stones[0].position - rock).normalized()
			if not stones.is_empty():
				rock = stones[0].position
			var move: Vector3 = hand.pos - was
			was = hand.pos
			if since >= 0:
				if since <= 2:
					var off := rad_to_deg(move.angle_to(flight))
					_check(off < (35.0 if since < 2 else 25.0), "hero at %d: the hand moves along the throw %d frames after it, %d deg off" % [x, since, off])
					_check(move.length() > 1.5, "hero at %d: the hand follows through %d frames after the throw, %.1f m" % [x, since, move.length()])
				since += 1
			if since > 30:
				break
		_check(since > 2, "hero at %d: the boulder flies" % x)


func _the_throw_keeps_his_shoulder() -> void:
	_fresh()
	_bare()
	_play(30)
	main.player.position = him.frame.at + Vector3(2, 0, 16)
	_force("hurl")
	him._runs = 5
	var hand: RefCounted = him.frame.hands[0]
	var twist := 0.0
	var spin := 0.0
	var late := 0.0
	var shove := 0.0
	var last: Vector3 = him.frame.shoulder(hand)
	var grain: Vector3 = hand.grain
	while not _over():
		_play(1)
		var top: Vector3 = him.frame.shoulder(hand)
		var reach: Vector3 = hand.pos - top
		var plain: Vector3 = him.frame.chest.basis.orthonormalized() * (him.frame._swung(hand, reach) * him.frame._own(Frame.ELBOW - Frame.SHOULDER, hand.side))
		twist = maxf(twist, absf(plain.signed_angle_to(hand.limb.heading(), reach.normalized())))
		var turn := absf(grain.slide(hand.way).signed_angle_to(hand.grain.slide(hand.way), hand.way))
		spin = maxf(spin, turn)
		late = maxf(late, turn if hand.held == 0.0 and him._t > 40 else 0.0)
		shove = maxf(shove, top.distance_to(last))
		last = top
		grain = hand.grain
	_check(twist < deg_to_rad(110.0), "his upper arm does not turn out of the socket, %d deg" % rad_to_deg(twist))
	_check(spin < deg_to_rad(24.0), "his wrist does not spin, %d deg in a frame" % rad_to_deg(spin))
	_check(shove < 4.5, "his body gains speed and does not jump, %.1f m in a frame" % shove)
	_check(late < deg_to_rad(9.0), "his wrist stays quiet after the throw, %d deg in a frame" % rad_to_deg(late))


func _each_ground_slam_has_a_circle() -> void:
	for fury: bool in [false, true]:
		_fresh()
		_bare()
		_play(30)
		main.player.position = him.frame.at + Vector3(2, 0, 17)
		_force("hurl", fury)
		var slams := 0
		var was := -1
		for i in 500:
			var circles: Array = main.hazards._items.filter(func(item: Dictionary) -> bool: return item.kind == "warning").map(func(item: Dictionary) -> Vector3: return Build.flat(item.node.position))
			_play(1)
			if him._attack.is_valid() and him._t == him.DIG - 3 and was != him._t:
				slams += 1
				_check(circles.any(func(at: Vector3) -> bool: return at.distance_to(him._dig) < 0.5), "ground slam %d has a circle" % slams)
			was = him._t
		_check(slams == (3 if fury else 2), "he throws again, %d slams" % slams)
		var stone: Node3D = main.hazards.boulders()[-1]
		_check(stone.basis.get_scale().x > main.hazards.FULL.x * 1.1, "the boulder that lands is a large one, %.1f" % stone.basis.get_scale().x)


func _the_slab_never_leaves_his_palm() -> void:
	for x: float in [-14.0, 0.0, 14.0]:
		for fury: bool in [false, true]:
			_fresh()
			_bare()
			_play(30)
			main.player.position = him.frame.at + Vector3(x, 0, 16)
			_force("hurl", fury)
			var hand: RefCounted = him.frame.hands[0]
			var was := Vector3.ZERO
			var step := Vector3.ZERO
			var held := 0
			var left := 0.0
			for i in 130:
				_play(1)
				if main.freeze > 0 or main.hazards.stones().is_empty():
					continue
				var stone: Node3D = main.hazards.stones()[0]
				var gap: float = stone.position.distance_to(him.frame.grasp(hand).origin)
				var move := stone.position - was
				was = stone.position
				if not stone.get_meta("state").get("flying", false):
					held += 1
					_check(gap < 0.01, "hero at %d: the slab is in the palm in frame %d, %.2f m off" % [x, i, gap])
				elif left == 0.0:
					_check(rad_to_deg(move.angle_to(step)) < 25.0, "hero at %d: it leaves along the hand, %.0f deg off" % [x, rad_to_deg(move.angle_to(step))])
					_check(absf(move.length() / step.length() - 1.0) < 0.2, "hero at %d: it keeps the speed of the hand, %.1f to %.1f m" % [x, step.length(), move.length()])
					left = gap
				else:
					_check(gap > left, "hero at %d: the hand falls behind the slab" % x)
					break
				step = move
			_check(held > 25 and left > 0.0, "hero at %d: he throws it, held for %d frames" % [x, held])


func _stand_and_watch(most: int, done: Callable) -> int:
	for i in most:
		if done.call():
			return i
		_play(1)
	return most


func _the_last_quarter_starts_his_last_stand() -> void:
	him._last = "stomp"
	him._enraged = true
	him.health = Minotaur.MAX_HEALTH * 0.24
	_play(90)
	_check(him._doing(["_despair"]) and main._camera.shot.is_valid(), "a quarter of his health starts the last stand")
	var health: float = him.health
	him.take("body", 9999.0, 200.0, true)
	him.quench()
	_check(him.health == health and him.kneel == 0, "nothing breaks the scene")
	var hurt := false
	for i in 260:
		if not him._doing(["_despair"]):
			break
		_play(1, {}, true)
		hurt = hurt or main.player.health < 5
	_check(not hurt, "the scene does not hurt")
	_check(him._dire and him._short and him._shaft != null, "he breaks his axe and keeps both halves")
	held = false
	_play(4)
	_check(him._doing(["_rush"]) and not main._camera.shot.is_valid(), "the bull rush always comes first")
	_play(60)
	_check(him._dread > 0.95, "he stays desperate")


func _the_last_stand_works_without_an_axe() -> void:
	for part: String in ["axe", "horns", "hooves"]:
		him.health = 2000.0
		him.take(part, 700.0, 0.0, false)
		him.stagger = 0.0
	him.health = Minotaur.MAX_HEALTH * 0.2
	held = false
	_stand_and_watch(400, func() -> bool: return him._dire and not him._doing(["_despair"]))
	_play(4)
	_check(him._doing(["_flurry"]) and him._shaft == null, "a bull without axe, horns and hooves still has his fists")
	_check(["rush", "gore", "leap", "stomp"].all(func(t: String) -> bool: return not him._last_options().has(t)), "his broken parts stay useless")


func _his_last_stand_is_faster() -> void:
	var takes := []
	for dire: bool in [false, true]:
		_fresh()
		_bare()
		main.player.position = Vector3(0, 0, 0)
		_play(40)
		if dire:
			_despairs()
		_force("stomp", true)
		takes.append(_stand_and_watch(400, _over))
	_check(takes[1] < takes[0] * 0.92 and takes[1] > takes[0] * 0.75, "his stomps take %d frames, before %d" % [takes[1], takes[0]])


func _a_chain_leaves_him_breathless() -> void:
	_bare()
	_despairs()
	held = false
	him._pause = 0
	var chain := 0
	var before := ""
	for i in 1500:
		_play(1)
		if him._last != before:
			before = him._last
			chain += 1
		if him._doing(["_gasp"]):
			break
	_check(him._doing(["_gasp"]) and chain in [3, 4, 5, 6], "he gasps after %d attacks" % (chain - 1))
	_play(40)
	var ring: Array = him.targets().filter(func(t: Dictionary) -> bool: return t.part == "plug")
	_check(ring.size() == 1 and ring[0].pos.y - ring[0].radius < 2.0, "the ring hangs in reach")
	_check(_stand_and_watch(200, func() -> bool: return not him._doing(["_gasp"])) > 50, "she has time to strike it")


func _rush_at_a_pillar(run: int) -> Dictionary:
	_fresh()
	var pillar := _lure()
	_force("rush")
	him._runs = run
	him._turn_to(pillar.pos, PI)
	for i in 160:
		if him._doing(["_stuck"]):
			break
		if i == 40:
			main.player.position += Vector3(0, 0, 8)
		if not pillar in main.arena.columns:
			break
		_play(1)
	return pillar


func _a_pillar_stops_the_last_run() -> void:
	_rush_at_a_pillar(2)
	_check(him._doing(["_stuck"]) and him.exposed(), "a pillar holds the horns of a rushing bull")


func _he_breaks_pillars_in_the_first_runs() -> void:
	for run in 2:
		var pillar := _rush_at_a_pillar(run)
		_check(him._doing(["_rush"]) and not pillar in main.arena.columns, "run %d breaks the pillar" % (run + 1))
		_play(8)
		_check(him._doing(["_rush"]) and him._speed.length() > 0.5, "and he runs on")


func _the_fall_stops_his_last_attacks() -> void:
	for title: String in LAST:
		for moment: int in [20, 50, 64, 90]:
			_fresh()
			_bare()
			main.player.position = Vector3(0, 0, 4)
			_play(40)
			_force(title)
			_play(moment)
			him.take("body", 99999.0, 0.0, false)
			_play(2)
			main.player.health = 5
			_play(200, {}, true)
			_check(main.player.health == 5 and him.doomed() and him.frame.sink > 1.0, "%s stops at frame %d when he falls" % [title, moment])


func _he_hurries_only_before_a_strike() -> void:
	for title: String in LAST:
		_fresh()
		_bare()
		main.player.position = Vector3(0, 0, 6)
		_play(40)
		_force(title)
		var hurries := 0
		while not _over():
			_play(1)
			if him.hasty():
				hurries += 1
				var strikes: bool = title == "rush" and him._speed.length() > 0.36 or title == "leap" and him.frame.sink < -1.5 or title == "flurry" and him._blade_driven and him._blade_speed.length() > 1.0
				_check(not strikes, "%s runs at an even pace, frame %d" % [title, him._t])
		_check(hurries > 3, "%s has %d quick frames" % [title, hurries])
	_force("leap")
	_stand_and_watch(60, him.hasty)
	him._start_kneel()
	_play(40)
	_check(not him.hasty() and him.kneel > 0, "he does not hurry on his knees")


func _nothing_hides_the_hero() -> void:
	_play(90)
	var wall: Dictionary = main.arena.walls.filter(func(w: Dictionary) -> bool: return w.kind == "WallC")[0]
	var rope: Dictionary = main.street.props.filter(func(prop: Dictionary) -> bool: return prop.has("barrier"))[0]
	main.player.position = wall.pos + Vector3.FORWARD * 1.6
	_play(20)
	_check(wall.veil > 0.0 and wall.veil < 1.0, "a wall in front of her fades, %.2f" % wall.veil)
	main.player.position = wall.pos + Vector3.BACK * 6.0
	_play(40)
	_check(wall.veil == 0.0, "the wall comes back, %.2f" % wall.veil)
	main._camera.shot = main.cinema.death
	_play(20)
	_check(not rope.node.visible, "no rope stands in a scene")
	main._camera.leave()
	_play(120)
	_check(rope.node.visible, "the ropes come back after a scene")


func _worn(faults: Dictionary, when: String) -> void:
	var worst := {stretch = 0.0, inside = 0.0, above = 0.0, floor = 0.0}
	for panel in 2:
		var cloth: RefCounted = him.frame.aprons[panel].cloth
		for k: int in cloth._weave:
			worst.stretch = maxf(worst.stretch, cloth.points[cloth._a[k]].distance_to(cloth.points[cloth._b[k]]) / cloth._long[k])
		for i in range(cloth.cols, cloth.points.size()):
			var at: Vector3 = cloth.points[i]
			worst.above = maxf(worst.above, (at.y - cloth.points[i % cloth.cols].y) * Frame.CLOTH)
			worst.floor = maxf(worst.floor, -at.y * Frame.CLOTH)
			for bone: String in ["thigh_l", "thigh_r"]:
				var part: Array = him.frame._solid[bone]
				worst.inside = maxf(worst.inside, (part[4] - Geometry3D.get_closest_point_to_segment(at, part[1], part[3]).distance_to(at)) * Frame.CLOTH)
	for title: String in worst:
		if worst[title] > faults.get(title, [0.0])[0]:
			faults[title] = [worst[title], when]


func _the_loincloth_keeps_its_shape() -> void:
	var faults := {}
	for title: String in ["walk", "kneel", "roar", "despair", "gasp"] + ATTACKS + LAST:
		_fresh()
		_bare()
		_play(40)
		main.player.position = Vector3(16, 0, 10)
		if title == "kneel":
			him.take("body", 0.0, 200.0, false)
		elif title != "walk":
			_force(title)
		for i in 330:
			_play(1)
			_worn(faults, "%s %d" % [title, i])
	_fresh()
	him.take("body", 99999.0, 0.0, false)
	_play(300)
	_play(1, {melee = true})
	for i in RITE + Minotaur.FALL_FRAMES:
		_play(1)
		_worn(faults, "death %d" % i)
	var limits := {stretch = 1.8, inside = 0.8, above = 2.4, floor = 0.05}
	for title: String in limits:
		_check(faults.get(title, [0.0])[0] < limits[title], "the loincloth keeps its shape, %s %s" % [title, faults.get(title)])


func _hem(panel: int) -> Vector3:
	var cloth: RefCounted = him.frame.aprons[panel].cloth
	return (cloth.points[cloth.points.size() - cloth.cols / 2 - 1] - cloth.points[cloth.cols / 2]) * Frame.CLOTH


func _the_loincloth_trails_and_comes_to_rest() -> void:
	_bare()
	main.player.position = Vector3(14, 0, 14)
	_play(30)
	_force("charge")
	var still := _hem(1).dot(him.frame.way())
	var trail := 0.0
	var past := -INF
	while not _over():
		_play(1)
		var out := _hem(1).dot(him.frame.way())
		if him._speed.length() > 0.7:
			trail = minf(trail, out)
		elif trail < 0.0:
			past = maxf(past, out)
	_check(trail < still - 1.0, "the hem trails behind the belt in a charge, %.1f m, at rest %.1f m" % [trail, still])
	_check(past > trail + 1.0, "it swings forward when he stops, %.1f m" % past)
	_play(260)
	var worst := 0.0
	for i in 40:
		var was := [_hem(0), _hem(1)]
		_play(1)
		worst = maxf(worst, maxf(was[0].distance_to(_hem(0)), was[1].distance_to(_hem(1))))
	_check(worst < 0.04, "then it hangs still, %.3f m in a frame" % worst)


func _the_loincloth_survives_a_cut() -> void:
	_play(60)
	him.frame.at += Vector3(15, 0, 6)
	him.frame.yaw += 2.0
	for foot in him.frame.feet:
		foot.pos = him.frame.stance(foot)
	var faults := {}
	for i in 30:
		_play(1)
		_worn(faults, "cut %d" % i)
	_check(faults.stretch[0] < 1.8 and faults.get("above", [0.0])[0] < 0.5, "a cut carries the loincloth with him, %s" % faults)


func _face(at: Vector3, goal: Vector3) -> void:
	him.frame.at = at
	him.frame.yaw = atan2(goal.x - at.x, goal.z - at.z)
	for foot in him.frame.feet:
		foot.pos = him.frame.stance(foot)


func _wing_floor(title: String) -> Vector3:
	var plan: Dictionary = main.arena.WINGS[title]
	return plan.at + plan.out * plan.deep * 0.6


func _on_floor(at: Vector3) -> bool:
	return main.clamp_to_street(at).distance_to(at) < 0.01


func _his_charge_opens_each_wing() -> void:
	for title: String in main.arena.WINGS:
		for aside: float in [0.0, 2.0]:
			_fresh()
			_bare()
			var plan: Dictionary = main.arena.WINGS[title]
			var off: Vector3 = plan.out.cross(Vector3.UP) * aside
			main.player.position = plan.at - plan.out * 4.0 + off
			_face(-plan.out * 7.0 - off * 4.0, plan.at + off)
			_play(4)
			_force("charge")
			var opened := -1
			for i in 170:
				_play(1)
				if main.arena.wings[title].open:
					opened = i
					break
			_check(opened > 40, "his charge breaks the %s wing, %.0f m aside" % [title, aside])
			_check(_on_floor(_wing_floor(title)), "the %s wing becomes floor" % title)
			_check(him._doing(["_reel"]) and him.exposed(), "the wall makes him stagger")
	_check(him.GATE_REEL < him.STUCK_OPEN / 2, "a pillar stays the better counter")


func _he_never_runs_on_the_spot() -> void:
	for aside: float in [-7.0, -5.0, 5.0, 7.0]:
		_fresh()
		_bare()
		main.player.position = Vector3(aside, 0, 20)
		_face(Vector3(aside, 0, -9), Vector3(aside, 0, 20))
		_play(4)
		_force("charge")
		var still := 0
		for i in 200:
			var was: Vector3 = him.frame.at
			_play(1)
			still += int(him._doing(["_charge"]) and not him._dazed and him._speed.length() > 0.3 and him.frame.at.distance_to(was) < 0.05)
		_check(still < 5, "his charge at x %.0f runs on the spot for %d frames" % [aside, still])


func _a_shut_wing_stops_the_hero() -> void:
	_bare()
	for title: String in main.arena.WINGS:
		_check(not _on_floor(_wing_floor(title)), "the %s wing is shut" % title)
	main.player.position = Vector3(27, 0, 0)
	_play(60, {move = Vector2.RIGHT})
	_check(main.player.position.x <= 30.0, "the shutter stops the hero at %.1f" % main.player.position.x)
	main.arena.breach(Vector3(30, 0, 0), 1.0)
	_play(90, {move = Vector2.RIGHT})
	_check(main.player.position.x > 38.0, "she runs through the breach to %.1f" % main.player.position.x)
	_play(120, {move = Vector2.LEFT})
	_check(main.player.position.x < 28.0, "and out again")


func _his_last_stand_opens_every_wing() -> void:
	him._last = "stomp"
	him._enraged = true
	him.health = Minotaur.MAX_HEALTH * 0.24
	_stand_and_watch(400, func() -> bool: return him._dire and not him._doing(["_despair"]))
	_play(60)
	_check(main.arena.wings.values().all(func(wing: Dictionary) -> bool: return wing.open), "his last stand opens every wing")
	_check(main.outline.size() <= 40, "the outline has %d points" % main.outline.size())


func _a_wing_is_no_safe_place() -> void:
	for title: String in main.arena.WINGS:
		_fresh()
		main.arena.open_all(1)
		_play(20)
		held = false
		him._pause = 0
		var first := -1
		for i in 1500:
			main.player.position = _wing_floor(title)
			_play(1, {}, true)
			if main.player.health < 5:
				first = i
				break
			main.player.health = 5
		_check(first >= 0 and first < 360, "he reaches her in the %s wing, after %d frames, hit by %s" % [title, first, main.cause])


func _a_restart_shuts_the_wings() -> void:
	main.arena.open_all(1)
	_play(60)
	_fresh()
	_check(not main.arena.wings.values().any(func(wing: Dictionary) -> bool: return wing.open) and main.outline == main.HALL, "a restart shuts the wings")
