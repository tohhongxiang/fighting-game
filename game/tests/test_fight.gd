extends SceneTree

const Bot = preload("res://tests/bot.gd")
const Build = preload("res://build.gd")
const Player = preload("res://player.gd")
const Titan = preload("res://titan.gd")
const Referee = preload("res://tests/referee.gd")

var main: Node3D
var failures := 0
var cover := false


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	var asked := OS.get_cmdline_user_args()
	var tests: Array[Callable] = [_space_starts_and_retries, _pause_stops_clock, _standing_still_loses, _roll_protects_then_exposes, _perfect_dodge_counters, _sword_lunges_to_target, _lunge_ignores_far_targets, _a_late_foot_does_not_pull_her, _the_sword_goes_where_the_cursor_points, _a_hanging_fist_can_be_struck, _a_hit_staggers_her, _a_combo_fells_a_column, _a_knockdown_hurts_nobody, _a_column_stops_the_lunge, _sword_loads_pistol, _pistol_has_limit, _tapped_shot_waits_for_roll, _heavy_charges_and_stops_time, _titan_follows_player, _titan_keeps_moving, _broken_fist_stops_attacking, _broken_fist_keeps_other_warnings, _plug_opens_after_stomp, _finisher_heals, _car_hurts_fist_and_player, _half_health_keeps_attack, _no_defeat_after_victory, _kneel_keeps_blast_warning, _plug_comes_before_foot, _killing_bullet_clears_hazards, _hit_keeps_hero_visible, _rake_hits_a_still_player, _corner_is_not_a_trap, _double_slam_gap_is_safe, _sweep_can_be_rolled, _ring_can_be_rolled, _leap_can_be_escaped, _leap_never_teleports, _windups_stay_on_screen, _barrage_warns_every_hit, _barrage_ends_without_fists, _footfall_hits_its_circle, _leap_warns_both_hits, _titan_attacks_often, _slow_motion_ends, _titan_holds_his_ground, _edges_are_visible, _slam_breaks_street_props, _flashes_are_limited, _only_the_next_warning_is_strong, _boulder_rests_then_wounds, _flying_boulder_can_be_returned, _fingers_wrap_the_boulder, _each_boulder_is_hewn_and_breaks, _the_arm_follows_the_boulder, _a_broken_pitch_leaves_no_trace, _idle_elbows_bend_backward, _stomp_on_boulder_wounds, _broken_fist_drops_boulder, _last_shot_ends_the_fight, _wound_calms_fury, _fury_is_faster, _fury_sweep_returns, _heavy_miss_still_lands, _footstep_on_boulder_wounds, _knockdown_drops_boulder, _boulders_are_limited, _each_shockwave_has_a_cause, _his_fist_sticks_before_the_second_wave, _a_broken_fist_ends_the_pull, _death_scene_allows_a_fast_retry, _early_knockdown_keeps_surge, _car_numbs_the_fist_that_hits_it, _struck_car_slides_into_him, _car_can_be_hurled, _column_falls_on_him, _tower_quenches_him, _a_column_stops_his_attack, _standing_columns_stop_him, _columns_wait_for_the_hero, _a_column_falls_over, _a_stump_stays_solid_until_it_is_gone, _the_pad_finds_the_towers, _a_near_shot_flies_forward, _a_tanker_knocks_him_back, _fury_brings_cars_back, _perch_lands_on_its_circle, _shots_break_his_grip, _wound_slows_every_attack, _beam_stops_at_cover, _plaza_is_open, _returned_car_hits_once, _two_cars_burst_safely, _wound_drops_the_boulder, _broken_grip_stops_the_climb, _aim_and_victory_stay_still, _wall_pose_touches_the_wall, _wounded_attacks_land_on_their_circle, _fist_lost_in_the_air_drops_him, _knees_stay_above_the_road, _no_car_blocks_the_last_shot, _he_falls_toward_the_hero, _a_skipped_fall_ends_in_the_same_place, _he_walks_around_buildings, _he_lets_go_when_the_hero_dies, _the_boulder_never_leaves_his_palm, _last_quarter_starts_his_last_stand, _a_desperate_titan_is_faster, _new_attacks_hit_and_can_be_dodged, _new_attacks_hit_inside_their_warning, _a_column_stops_his_charge, _his_charge_builds_up_speed, _his_weight_follows_his_charge, _no_damage_keeps_her_hearts, _escape_leaves_the_death_screen, _a_titan_waits_as_he_was_left, _a_long_chain_tires_him, _a_waking_fist_stays_out_of_the_quake, _the_quake_strikes_two_times, _a_broken_quake_makes_no_fire, _the_quake_spares_her_at_the_fists, _his_dead_hands_are_open, _she_leaves_the_roundabout, _the_statue_wakes, _the_wake_can_be_skipped, _the_vein_fades_with_him, _the_square_has_no_corner_trap, _he_reaches_every_street, _a_skipped_last_stand_tramples_nobody, _his_arms_bend_like_arms, _his_raised_fists_do_not_rest, _his_fists_meet_overhead, _he_punches_only_in_front, _he_jumps_in_a_straight_line]
	if asked.size() == 2:
		tests = tests.slice(int(asked[0]), tests.size(), int(asked[1]))
	for test in [_fight_can_be_finished] if "bots" in asked else tests:
		main.restart(11)
		cover = false
		seed(11)
		main.best = 0
		main.full_effects = true
		await test.call()
		print("done ", test.get_method())
	print("FAILED %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("  FAIL: " + what)


func _play(frames: int, change := {}) -> void:
	for i in frames:
		var input := Bot.idle()
		input.merge(change, true)
		main.step(input)


func _tap(change: Dictionary) -> void:
	_play(1, change)


func _hold_titan() -> void:
	main.titan._pause = 1 << 30
	main.titan._last = "rake"


func _force(attack: Callable) -> void:
	_hold_titan()
	if not cover:
		main.arena.columns.clear()
	main.titan._attack = attack
	main.titan._t = 0


func _beside_foot() -> Vector3:
	return main.titan.feet[0].pos + Vector3(0, 0, 3.6)


func _space_starts_and_retries() -> void:
	main.phase = main.Phase.START
	_tap({melee = true})
	_check(main.phase == main.Phase.START, "only Space starts")
	_tap({roll = true})
	_check(main.phase == main.Phase.FIGHT and main.titan._doing("_wake"), "Space wakes him")
	_play(5)
	_tap({roll = true})
	_play(3)
	_hold_titan()
	for i in 5:
		main.player.safe = 0
		main.freeze = 0
		main.hit_point(main.player.position, 1.0, "test")
	_play(20)
	_check(main.phase == main.Phase.LOST, "five hits end the fight")
	_play(31)
	_tap({roll = true})
	_check(main.phase == main.Phase.FIGHT and main.player.health == 5 and main.titan.health == Titan.MAX_HEALTH and main.arena.cars.size() == main.arena.CARS.size(), "Space restarts a fresh fight")


func _pause_stops_clock() -> void:
	_tap({pause = true})
	var before: int = main.frame
	_play(20)
	_check(main.phase == main.Phase.PAUSED and main.frame == before, "pause stops the clock")
	_tap({pause = true})
	_check(main.phase == main.Phase.FIGHT, "pause again continues")


func _standing_still_loses() -> void:
	for i in 6000:
		if main.phase == main.Phase.LOST:
			break
		_play(1)
	_check(main.phase == main.Phase.LOST and main.cause != "", "an idle player loses to a named hit")
	print("  idle player lasted %.1f s, last hit: %s" % [main.frame / 60.0, main.cause])


func _roll_protects_then_exposes() -> void:
	_hold_titan()
	_tap({roll = true})
	_play(9)
	main.hit_point(main.player.position, 1.0, "test")
	_check(main.player.health == 5, "the middle of a roll is safe")
	_play(8)
	main.hit_point(main.player.position, 1.0, "test")
	_check(main.player.health == 4, "the end of a roll is not safe")


func _perfect_dodge_counters() -> void:
	_hold_titan()
	_tap({roll = true})
	_play(2)
	main.hit_point(main.player.position, 1.0, "test")
	_check(main.player.counter > 0 and main.player.health == 5, "an early dodge opens a counter")
	_play(34)
	main.player.position = _beside_foot()
	var health: float = main.titan.health
	_tap({melee = true, aim = main.titan.feet[0].pos})
	_play(8, {aim = main.titan.feet[0].pos})
	_check(is_equal_approx(health - main.titan.health, 2.0 * 10.0 * 0.3), "the counter doubles damage, got %.1f" % (health - main.titan.health))


func _sword_lunges_to_target() -> void:
	_hold_titan()
	_play(120)
	var foot: Vector3 = main.titan.feet[0].pos
	main.player.position = foot + Vector3(0, 0, 8.5)
	main.player.ammo = 0
	_tap({melee = true, aim = foot})
	_play(8, {aim = foot})
	_check(main.player.position.distance_to(foot) < 5.0, "the hero closes the gap, now %.1f m" % main.player.position.distance_to(foot))
	_check(main.player.ammo == 1, "the lunge ends in a hit")


func _lunge_ignores_far_targets() -> void:
	_hold_titan()
	_play(120)
	main.player.position = Vector3(0, 0, 13)
	var from: Vector3 = main.player.position
	_tap({melee = true, aim = Vector3(0, 0, -10)})
	_play(8)
	_check(main.player.position.distance_to(from) < 1.0, "no lunge without a target")


func _a_late_foot_does_not_pull_her() -> void:
	_hold_titan()
	_play(120)
	main.arena.cars.clear()
	main.player.position = Vector3(0, 0, 13)
	var from: Vector3 = main.player.position
	_tap({melee = true, aim = Vector3(0, 0, 30)})
	_play(4)
	for i in 5:
		main.titan.feet[0].pos = from + Vector3(1.5, 0, 7.0)
		_play(1)
	_check(main.player.position.distance_to(from) < 1.5, "a foot that lands during a swing does not pull her in, she moved %.1f m" % main.player.position.distance_to(from))


func _the_sword_goes_where_the_cursor_points() -> void:
	for part: String in ["right fist", "left foot"]:
		main.restart(11)
		_hold_titan()
		_play(120)
		main.arena.cars.clear()
		main.arena.columns.clear()
		var foot: Vector3 = main.titan.feet[0].pos
		var hand: Titan.Hand = main.titan.hands[1]
		var spot := foot + Vector3(9.0, 2.3, 2.0)
		main.player.position = foot + Vector3(3.6, 0, 3.4)
		var from: Vector3 = main.player.position
		for i in 9:
			hand.pos = spot
			hand.was = spot
			hand.resting = true
			var aim: Vector3 = spot if part == "right fist" else main.titan.targets().filter(func(t: Dictionary) -> bool: return t.part == part)[0].pos
			_play(1, {melee = i == 0, aim = aim})
			if i == 0:
				_check(main.marked.part == part, "the mark is on the %s under the cursor, it is on %s" % [part, main.marked.part])
		var way: Vector3 = main.player.position - from
		_check((way.x > 0.3) == (part == "right fist"), "she lunges to the %s, she moved %s" % [part, way.snappedf(0.1)])
		_check((hand.health < Titan.FIST_HEALTH) == (part == "right fist"), "only a swing at the fist hurts the fist, aim at %s, health %.0f" % [part, hand.health])


func _a_hanging_fist_can_be_struck() -> void:
	_hold_titan()
	_play(200)
	main.arena.cars.clear()
	main.arena.columns.clear()
	var hand: Titan.Hand = main.titan.hands[1]
	main.player.position = Build.flat(hand.pos) + Vector3(1.0, 0, 4.4)
	for i in 10:
		_play(1, {melee = i == 0, aim = hand.pos})
	_check(hand.health < Titan.FIST_HEALTH, "she strikes the fist that hangs at %.1f m" % hand.pos.y)
	main.freeze = 0
	hand.pos.y = 14.0
	hand.was = hand.pos
	_play(1, {aim = hand.pos})
	_check(main.eyed.get("part", "") == "right fist" and main.marked.get("part", "") != "right fist", "a raised fist shows the mark for the pistol only")


func _a_hit_staggers_her() -> void:
	_hold_titan()
	main.arena.cars.clear()
	main.arena.columns.clear()
	var from: Vector3 = main.player.position
	main.hit_point(from + Vector3(0, 0, -1), 3.0, "test")
	_check(main.player.state == Player.State.HURT and main._sting > 0.9 and main._ink_left > 0 and main.freeze >= 12, "a hit gives a red flash, an impact frame and a pause")
	while main.freeze > 0:
		_play(1)
	_play(Player.REEL_ROLL - 2, {move = Vector2(0, -1), melee = true, roll = true})
	_check(main.player.state == Player.State.HURT and main.player.position.z > from.z + 1.5, "she stumbles back and cannot act, %.1f m" % (main.player.position.z - from.z))
	_play(3, {move = Vector2(0, -1), roll = true})
	_check(main.player.state == Player.State.ROLL, "a roll ends the stagger early")
	main.player.safe = 0
	_play(30)
	main.hit_point(main.player.position, 3.0, "test")
	_play(60)
	_check(main.player.state == Player.State.MOVE and not main._blood.visible, "then she can act, and the red is gone")
	for ill: String in ["stone", "lightning"]:
		main.restart(11)
		_hold_titan()
		main.player.ills.clear()
		main.hit_point(main.player.position, 3.0, "test", ill)
		var rolled := 0
		while main.player.ills.has(ill) and rolled == 0:
			_play(1, {roll = true})
			rolled += int(main.player.state == Player.State.ROLL and main.player.ills.has(ill))
		_check(rolled == 0, "no roll breaks %s" % ill)
	main.restart(11)
	_hold_titan()
	main.hazards.beam(Vector3(20, 0, 0), Vector3(20, 0, 10), 30)
	main.hit_point(main.player.position, 3.0, "test")
	_check(main._ink_left > 0, "a hit of a beam has an impact frame too")


func _a_combo_fells_a_column() -> void:
	_hold_titan()
	_play(60)
	main.arena.cars.clear()
	main.titan.feet[0].pos = Vector3(0, 0, -30)
	main.titan.feet[1].pos = Vector3(4, 0, -30)
	var column: Dictionary = main.arena.columns[0]
	var way := Vector3(-1, 0, 0)
	for hit in main.arena.COLUMN_HITS:
		_check(column in main.arena.columns, "the column stands after %d strikes" % hit)
		main.arena.strike(main._in_reach.bind(column.pos - way * 4.0, way, 3.0), way, 0.0)
		_play(4)
	_check(not column in main.arena.columns, "the last strike fells it")
	_play(24)
	_check(column.node.basis.y.normalized().dot(way) > 0.5, "it falls away from her, %s" % column.node.basis.y.normalized().snappedf(0.1))


func _a_knockdown_hurts_nobody() -> void:
	for wait: int in [60, 80, 92, 94]:
		main.restart(11)
		main.player.position = Vector3(0, 0, -2)
		_force(main.titan._leap)
		for i in wait:
			main.player.safe = 2
			_play(1)
		main.titan._start_kneel()
		main.player.safe = 0
		main.player.health = 5
		for i in 40:
			main.player.position = main.titan._body
			_play(1)
		_check(main.titan._rise == 0.0 and main.player.health == 5, "a titan who is knocked out of the air at %d lands without a hit" % wait)


func _a_column_stops_the_lunge() -> void:
	_hold_titan()
	main.arena.cars.clear()
	var column: Dictionary = main.arena.columns[1]
	var goal: Vector3 = column.pos + Vector3.FORWARD * 6.2
	main.titan.feet[0].pos = goal
	main.player.position = column.pos + Vector3.BACK * (column.size + 0.3)
	_check(Build.flat(main.lock(main.player.position, Vector3.FORWARD).get("pos", Vector3.ZERO) - goal).length() < 1.0, "the lunge has a target behind the column")
	_tap({melee = true, aim = goal})
	_play(20, {aim = goal})
	var gap: Vector3 = main.player.position - column.pos
	_check(gap.z > 0.0 and gap.length() > column.size - 0.1, "the lunge ends in front of the column, now %s from its middle" % gap)


func _sword_loads_pistol() -> void:
	_hold_titan()
	main.player.ammo = 0
	main.player.position = _beside_foot()
	var stagger: float = main.titan.stagger
	_tap({melee = true, aim = main.titan.feet[0].pos})
	_play(12, {aim = main.titan.feet[0].pos})
	_check(main.player.ammo == 1, "one sword hit loads one bullet, got %d" % main.player.ammo)
	_check(main.titan.stagger > stagger, "hits build stagger")


func _pistol_has_limit() -> void:
	_hold_titan()
	for i in 200:
		_play(1, {shoot_held = true, aim = main.titan._torso.transform * Vector3(0, 4.6, 0.6)})
	_check(main.player.ammo == 0, "the pistol runs dry")
	_check(is_equal_approx(main.titan.health, Titan.MAX_HEALTH - 6 * 15.0 * 0.5), "six shots reach the chest, health %.1f" % main.titan.health)


func _tapped_shot_waits_for_roll() -> void:
	_hold_titan()
	_tap({roll = true})
	_play(18)
	_tap({shoot = true})
	_play(10)
	_check(main.player.ammo == 5, "a shot tapped late in a roll fires once")


func _heavy_charges_and_stops_time() -> void:
	var stops := []
	var harm := []
	for hold: int in [26, 75]:
		main.restart(11)
		_hold_titan()
		_play(240)
		main.player.health = 5
		main.player.position = _beside_foot() + Vector3(0, 0, 3)
		var foot: Vector3 = main.titan.feet[0].pos
		_tap({melee = true, melee_held = true, aim = foot})
		_play(hold, {melee_held = true, aim = foot})
		_check(main.player.state == Player.State.CHARGE, "holding the button charges, %d frames" % hold)
		var health: float = main.titan.health
		var stop := 0
		for i in 60:
			_play(1, {aim = foot})
			stop += 1 if main.freeze > 0 else 0
		_check(main.player.health == 5, "the charge was not interrupted by: %s" % main.cause)
		stops.append(stop)
		harm.append(health - main.titan.health)
	print("  heavy: hitstop %s frames, damage %s" % [stops, harm])
	_check(stops[0] >= 12 and stops[1] >= stops[0] + 6, "a full charge stops time for longer")
	_check(harm[1] > harm[0] * 1.6, "a full charge deals more damage")


func _titan_follows_player() -> void:
	_hold_titan()
	main.player.position = Vector3(10, 0, 12)
	_play(400)
	var near: Vector3 = main.titan.center()
	main.player.position = Vector3(-10, 0, -18)
	_play(900)
	var far: Vector3 = main.titan.center()
	_check(near.x > 2.0 and far.x < -2.0, "he follows from side to side: %.1f to %.1f" % [near.x, far.x])
	_check(near.z - far.z > 15.0, "he walks along the street: %.1f to %.1f" % [near.z, far.z])
	_check(far.z < main.player.position.z, "he ends in front of the player again")


func _titan_keeps_moving() -> void:
	main.player.health = 9999
	var still := 0
	var longest := 0
	var where := ""
	var travel := 0.0
	var last := []
	for i in 3000:
		_play(1, {move = Vector2(sin(i * 0.02), cos(i * 0.013))})
		var now := [main.titan.hands[0].pos, main.titan.hands[1].pos, main.titan._torso.transform * Vector3(0, 9, 0), main.titan.feet[0].pos]
		if not last.is_empty() and main.freeze == 0:
			var step := 0.0
			for k in now.size():
				step += now[k].distance_to(last[k])
			travel += step
			still = still + 1 if step < 0.004 else 0
			if still > longest:
				longest = still
				where = "%s at %d, kneel %d" % [main.titan._last, main.titan._t, main.titan.kneel]
		last = now
	print("  his limbs travel %.0f m in 50 s" % travel)
	_check(longest < 12, "he stands still for %d frames in %s" % [longest, where])
	_check(travel > 1500.0, "he attacks and walks, travel %.0f m" % travel)


func _broken_fist_stops_attacking() -> void:
	main.titan.take("left fist", 500.0, 0.0, false)
	main.titan.take("right fist", 500.0, 0.0, false)
	_check(main.broken == 2, "both fists break once")
	var seen := {}
	main.titan.health = 1200.0
	main.player.health = 9999
	for i in 5000:
		_play(1)
		seen[main.titan._last] = true
	for gone in ["slam", "sweep", "double", "barrage", "hurl"]:
		_check(not seen.has(gone), "no %s without fists" % gone)
	_check(seen.has("stomp") and seen.has("rake") and seen.has("leap"), "other attacks continue: %s" % [seen.keys()])


func _broken_fist_keeps_other_warnings() -> void:
	for title: String in ["stomp", "slam"]:
		main.restart(11)
		_play(60)
		main.hazards.clear(["warning"])
		_force(main.titan._stomp if title == "stomp" else main.titan._slam.bind(main.titan.hands[1]))
		_play(10)
		main.titan.take("left fist", 500.0, 0.0, false)
		_check(main.hazards.count("warning") == 1, "another attack keeps its warning: %s" % title)
	main.titan.take("right fist", 500.0, 0.0, false)
	_check(main.hazards.count("warning") == 0, "the broken fist's own warning goes away")


func _plug_opens_after_stomp() -> void:
	_force(main.titan._stomp)
	main.player.position = Vector3(12, 0, 12)
	_play(80)
	_check(main.titan.plug_open > 0, "a stomp opens the plug")
	main.titan._attack = Callable()
	_hold_titan()
	_play(Titan.PLUG_FRAMES + 25)
	_check(main.titan.plug_open == 0, "the plug closes again")


func _finisher_heals() -> void:
	_hold_titan()
	main.player.health = 2
	main.titan.take("foot", 0.0, 100.0, false)
	_check(main.titan.kneel > 0 and main.titan.plug_open > 0, "full stagger brings him down")
	_play(30)
	main.player.position = _beside_foot() + Vector3(1, 0, 1)
	var plug: Vector3 = main.titan.ankle()
	_tap({melee = true, melee_held = true, aim = plug})
	_play(100, {melee_held = true, aim = plug})
	_check(main.player.health == 3, "the heavy finisher restores 1 health, got %d" % main.player.health)
	_play(330)
	_check(main.titan.kneel == 0, "he stands up again, %d frames left, stagger %.0f, phase %d" % [main.titan.kneel, main.titan.stagger, main.phase])


func _car_hurts_fist_and_player() -> void:
	var car: Dictionary = main.arena.cars[0]
	_force(main.titan._gasp)
	_play(30)
	car.pos = Build.flat(main.titan.hands[1].pos) + Vector3(3, 0, 1)
	car.node.position = car.pos
	main.player.position = car.pos + Vector3(0, 0, 3)
	main.arena.light(car)
	_play(40)
	_check(main.titan.hands[1].health < Titan.FIST_HEALTH, "a car blast hurts a fist")
	_check(main.player.health == 4, "a car blast hurts the player")
	_check(not car in main.arena.cars, "the car is gone")


func _half_health_keeps_attack() -> void:
	for cross in range(1, 60, 2):
		main.restart(11)
		main.player.position = Vector3(13, 0, 11)
		_force(main.titan._stomp)
		_play(cross)
		main.titan.health = 1200.0
		_play(80 - cross)
		if main.titan.plug_open == 0 or main.titan.feet[0].lift > 0.0:
			_check(false, "stomp survives half health at frame %d" % cross)


func _no_defeat_after_victory() -> void:
	_hold_titan()
	main.player.health = 1
	main.player.position = main.arena.cars[0].pos + Vector3(0, 0, 3)
	main.arena.light(main.arena.cars[0])
	main.titan.take("body", 99999.0, 0.0, false)
	_play(60)
	main.titan.shot_down()
	_play(Titan.FALL_FRAMES + 60)
	_check(main.phase == main.Phase.WON, "a late blast cannot undo a win")


func _kneel_keeps_blast_warning() -> void:
	_hold_titan()
	main.arena.light(main.arena.cars[0])
	main.titan.take("foot", 0.0, 100.0, false)
	_check(main.hazards.count("blast") == 1, "a lit car keeps its warning")


func _plug_comes_before_foot() -> void:
	_hold_titan()
	main.titan.plug_open = 60
	var health: float = main.titan.health
	var plug: Vector3 = main.titan.ankle()
	main.bullet_hit(plug + Vector3(-4, 0, 3), plug)
	_check(is_equal_approx(health - main.titan.health, 15.0 * 1.2), "a bullet at the plug hits the plug")


func _killing_bullet_clears_hazards() -> void:
	_hold_titan()
	main.titan.health = 1.0
	main.hazards.bullet(Vector3(0, 2, 6), main.titan._torso.transform * Vector3(0, 4.6, 0.6))
	main.hazards.trench(Vector3(0, 0, -8), 90)
	_play(40)
	_check(main.titan.health == 0.0 and main.hazards.count("trench") == 0, "a killing bullet clears all hazards")


func _hit_keeps_hero_visible() -> void:
	_hold_titan()
	main.hit_point(main.player.position, 1.0, "test")
	_check(main.freeze > 0 and main.player.visible, "the hero is visible during the hit freeze")


func _rake_hits_a_still_player() -> void:
	_force(main.titan._rake)
	main.player.position = Vector3(3, 0, 6)
	_play(260)
	_check(main.player.health < 5, "the beam hits a still player")


func _corner_is_not_a_trap() -> void:
	for corner: Vector3 in [Vector3(16, 0, 13), Vector3(-16, 0, 13)]:
		main.restart(11)
		main.player.position = corner
		_force(main.titan._slam.bind(main.titan.hands[1 if corner.x > 0 else 0]))
		_play(70)
		var before: float = absf(main.player.position.x)
		_play(60, {move = Vector2(-signf(corner.x), -0.4)})
		_check(absf(main.player.position.x) < before - 2.0, "player can leave the corner %s" % corner)


func _double_slam_gap_is_safe() -> void:
	for spot: Array in [[1.0, 5], [6.7, 4]]:
		main.restart(11)
		main.player.position = Vector3(1, 0, 6)
		_force(main.titan._double)
		_play(2)
		main.player.position = Vector3(spot[0], 0, 6)
		_play(66)
		_check(main.player.health == spot[1], "double slam at x %.1f leaves %d health" % [spot[0], main.player.health])


func _count_clean(attack: Callable, spot: Vector3, starts: Array, way: Vector2) -> int:
	var clean := 0
	for start: int in starts:
		main.restart(11)
		main.arena.cars.clear()
		main.arena.columns.clear()
		main.player.position = spot
		_force(attack.call())
		_play(start, {aim = Vector3(0, 0, 40)})
		_tap({roll = true, move = way})
		_play(60)
		clean += 1 if main.player.health == 5 else 0
	return clean


func _sweep_can_be_rolled() -> void:
	var starts := range(62, 94)
	var clean := _count_clean(func() -> Callable: return main.titan._sweep.bind(main.titan.hands[0]), Vector3(0, 0, 5), starts, Vector2(-1, 0))
	print("  start frames that beat the sweep: %d of %d" % [clean, starts.size()])
	_check(clean >= 6 and clean < starts.size(), "a roll through the sweep needs timing")
	for z: float in [main.area.end.y, main.area.position.y]:
		main.restart(11)
		main.player.position = Vector3(0, 0, z)
		_force(main.titan._sweep.bind(main.titan.hands[0]))
		_play(100)
		_check(main.player.health < 5, "the edge of the street is not a safe spot, z %.0f" % z)


func _ring_can_be_rolled() -> void:
	main.player.position = Vector3(3.4, 0, 6)
	main.hazards.ring(Vector3(0, 0, 6))
	main.titan._pause = 1 << 30
	_play(11)
	_check(main.player.health == 5, "a ring shows itself before it hurts")
	main.restart(11)
	var starts := range(60, 105)
	var clean := _count_clean(func() -> Callable: return main.titan._stomp, Vector3(6, 0, 10), starts, Vector2(-0.7, -0.7))
	print("  start frames that beat the shock ring: %d of %d" % [clean, starts.size()])
	_check(clean >= 6 and clean < starts.size(), "a roll through the ring needs timing")


func _leap_can_be_escaped() -> void:
	for run: Array in [[Vector2(0, 1), true], [Vector2.ZERO, false]]:
		main.restart(11)
		main.player.position = Vector3(0, 0, -2)
		_force(main.titan._leap)
		_play(95, {move = run[0]})
		if run[1]:
			_check(main.player.health == 5, "running clears the leap circle")
		else:
			_play(8)
			_check(main.player.health < 5, "standing under the leap is not safe")


func _leap_never_teleports() -> void:
	for stop: int in [0, 60, 70]:
		main.restart(11)
		main.player.health = 9999
		_play(30)
		_force(main.titan._leap)
		var last: float = main.titan._torso.position.y
		var worst := 0.0
		for i in 200:
			_play(1)
			if i == stop and stop > 0:
				main.titan.take("body", 0.0, 100.0, false)
			worst = maxf(worst, absf(main.titan._torso.position.y - last))
			last = main.titan._torso.position.y
		_check(worst < 6.0, "he falls smoothly after a knockdown at %d, largest step %.1f m" % [stop, worst])


func _windups_stay_on_screen() -> void:
	var attacks := {slam = 42, sweep = 46, stomp = 44, double = 44, rake = 32, hurl = 50, quake = 48, charge = 40}
	for title: String in attacks:
		for side in 2:
			main.restart(11)
			main.arena.cars.clear()
			main.player.health = 9999
			main.player.position = Vector3([-9.0, 9.0][side], 0, 5)
			_play(150)
			var hand: Titan.Hand = main.titan.hands[side]
			_force({slam = main.titan._slam.bind(hand), sweep = main.titan._sweep.bind(hand), stomp = main.titan._stomp, double = main.titan._double, rake = main.titan._rake, hurl = main.titan._hurl.bind([hand]), quake = main.titan._quake, charge = main.titan._charge}[title])
			_play(attacks[title])
			var limb: Vector3 = hand.pos
			if title == "stomp":
				limb = main.titan.feet[0].pos + Vector3(0, main.titan.feet[0].lift + 1, 0)
			elif title == "hurl":
				limb = main.hazards.stones()[0].position
			elif title == "rake":
				limb = main.titan._torso.transform * Titan.FURNACE
			var local: Vector3 = main._camera.transform.affine_inverse() * limb
			var spot := Vector2(local.x * 9.0 / 16.0, -local.y) / (-local.z * tan(deg_to_rad(main._camera.fov / 2.0)))
			_check(absf(spot.x) < 1.0 and spot.y > -0.86 and spot.y < 1.0, "%s wind-up is visible, side %d at %s" % [title, side, spot.snappedf(0.01)])


func _unwarned_slams(frames: int, cut := -1) -> int:
	var circles := []
	var known := {}
	var missed := 0
	var tick := 0
	for i in frames:
		tick += 1 if main.freeze == 0 else 0
		if i == cut:
			main.titan.take("left fist", 500.0, 0.0, false)
		for item: Dictionary in main.hazards._items:
			if item.kind in ["warning", "blast"]:
				circles.append([item.node.position, tick, item.node.get_meta("lane")])
		_play(1)
		for item: Dictionary in main.hazards._items:
			var id: int = item.node.get_instance_id()
			if item.kind == "bit" and item.node.has_meta("half") and not known.has(id):
				known[id] = true
				var warned := circles.any(func(c: Array) -> bool: return tick - c[1] <= 3 and (absf(c[0].z - item.node.position.z) if c[2] else c[0].distance_to(item.node.position)) < 0.7)
				missed += 0 if warned else 1
				if not warned:
					print("    no warning at ", item.node.position, " size ", item.node.get_meta("half"), " frame ", i)
	_check(not known.is_empty(), "the attack lands at least once")
	return missed


func _barrage_warns_every_hit() -> void:
	for cut: int in [20, 40, 50, 60, 75]:
		main.restart(11)
		main.player.health = 9999
		main.player.position = Vector3(2, 0, 4)
		_play(60)
		main.hazards.clear(["warning", "step", "bit"])
		_force(main.titan._barrage.bind(main.titan._ready_hands()))
		var missed := _unwarned_slams(170, cut)
		_check(missed == 0, "%d barrage slams had no circle, fist broken at %d" % [missed, cut])


func _barrage_ends_without_fists() -> void:
	_force(main.titan._barrage.bind(main.titan._ready_hands()))
	_play(20)
	main.titan.take("left fist", 500.0, 0.0, false)
	main.titan.take("right fist", 500.0, 0.0, false)
	for i in 60:
		if main.freeze == 0:
			break
		_play(1)
	_play(2)
	_check(not main.titan._attack.is_valid(), "the barrage ends when both fists are gone")


func _footfall_hits_its_circle() -> void:
	for offset: Vector3 in [Vector3(0, 0, 2.2), Vector3(0, 0, 1.6), Vector3(2.0, 0, 0)]:
		main.restart(11)
		_hold_titan()
		_play(240)
		main.player.health = 5
		var foot: Titan.Foot = main.titan.feet[1]
		foot.from = foot.pos
		foot.to = foot.pos + Vector3(3, 0, 4)
		foot.step = 0
		main.player.position = foot.to + offset
		_play(30)
		_check(main.player.health == 4, "a footfall hurts at %s" % offset)


func _leap_warns_both_hits() -> void:
	for wait: int in [40, 52, 64, 76]:
		main.restart(11)
		main.arena.columns.clear()
		main.player.health = 9999
		main.player.position = Vector3(14, 0, 12)
		_hold_titan()
		_play(wait)
		for i in 200:
			if main.titan.feet.any(func(f: Titan.Foot) -> bool: return f.step > 2 and f.step < 12):
				break
			main.player.position.x = -14.0 if i % 90 < 45 else 14.0
			_play(1)
		main.hazards.clear(["warning", "step", "bit"])
		_force(main.titan._leap)
		var missed := _unwarned_slams(130)
		_check(missed == 0, "%d leap hits had no circle, wait %d" % [missed, wait])


func _titan_attacks_often() -> void:
	main.player.health = 9999
	var idle := 0
	var longest := 0
	var total := 0
	for i in 6000:
		_play(1, {move = Vector2(sin(i * 0.02), cos(i * 0.013))})
		main.player.health = 9999
		var waits: bool = not main.titan._attack.is_valid() and main.titan.kneel == 0 and main.freeze == 0
		idle = idle + 1 if waits else 0
		total += 1 if waits else 0
		longest = maxi(longest, idle)
	print("  no attack for %d%% of the time, longest gap %.1f s" % [total / 60, longest / 60.0])
	_check(longest < 100 and total < 1200, "he keeps attacking")


func _slow_motion_ends() -> void:
	main.manual = false
	main._slow_down(5)
	main.manual = true
	main.phase = main.Phase.PAUSED
	_play(6)
	_check(Engine.time_scale == 1.0, "slow motion ends during a pause")


func _titan_holds_his_ground() -> void:
	_hold_titan()
	_play(200)
	var from: Vector3 = main.titan.center()
	for i in 200:
		main.player.health = 5
		_play(1, {move = Vector2(0, -1 if main.player.position.z > from.z + 7.0 else 0)})
	_check(main.titan.center().distance_to(from) < 3.5, "he does not back away, moved %.1f m" % main.titan.center().distance_to(from))


func _edges_are_visible() -> void:
	var walls: Array = main.street.props.filter(func(prop: Dictionary) -> bool: return prop.has("barrier")).map(func(prop: Dictionary) -> Node3D: return prop.node)
	_hold_titan()
	for way: Vector2 in [Vector2(0, 1), Vector2(0, -1)]:
		main.player.position.x = 9.0
		_play(400, {move = way})
		var close: Array = walls.filter(func(n: Node3D) -> bool: return n.position.distance_to(main.player.position) < 3.0)
		_check(not close.is_empty(), "a barrier stands where the player stops, z %.1f" % main.player.position.z)
	main.arena.cars.clear()
	main.arena.columns.clear()
	for i in 16:
		var way := Vector2.RIGHT.rotated(TAU * i / 16.0)
		main.player.position = Vector3(way.x, 0, way.y) * 24.0
		main.player.health = 5
		_play(200, {move = way})
		var spot: Vector3 = main.player.position
		_check(main.street.props.any(func(prop: Dictionary) -> bool: return prop.pos.distance_to(spot) < 3.2) or main.arena.plinth.position.distance_to(spot) < 9.0 or _house_near(spot, 2.4), "a real thing marks the edge at %s" % spot.snappedf(0.1))


func _house_near(spot: Vector3, far: float) -> bool:
	return main.street.lots.any(func(lot: Dictionary) -> bool:
		var mesh: MeshInstance3D = lot.node.find_children("*", "MeshInstance3D", true, false)[0]
		var box := mesh.get_aabb()
		var local := mesh.global_transform.affine_inverse() * (spot + Vector3.UP * 2.0)
		return Build.flat(mesh.global_transform * local.clamp(box.position, box.end) - spot).length() < far)


func _slam_breaks_street_props() -> void:
	_hold_titan()
	var before: int = main.street.props.size()
	main.crash(main.street.props[0].pos, 4.0, "test", 0.5)
	_check(main.street.props.size() < before, "a slam breaks street objects")
	main.restart(11)
	_check(main.street.props.size() == before, "a retry repairs the street")


func _flashes_are_limited() -> void:
	_hold_titan()
	var shown := 0
	for i in 120:
		var was: int = main._ink_left
		main.ink(Vector3.ZERO, 6)
		shown += 1 if main._ink_left > was else 0
		_play(1)
	_check(shown == 1, "one flash in 4 seconds, got %d in 2 s" % shown)
	main.full_effects = false
	_play(60)
	main.ink(Vector3.ZERO, 6)
	_check(main._ink_left == 0, "flashes can be turned off")


func _only_the_next_warning_is_strong() -> void:
	_hold_titan()
	var marks := [40, 43, 70].map(func(tell: int) -> Node3D: return main.hazards.warn_circle(Vector3(tell - 50, 0, 8), 2.0, tell))
	_play(30)
	_check(marks.map(func(m: Node3D) -> float: return m.get_meta("later")) == [0.0, 0.0, 1.0], "the next hits are strong, the later one is dim, %s" % [marks.map(func(m: Node3D) -> Array: return [m.get_meta("later"), m.get_meta("left")])])
	_play(24)
	_check(marks[2].get_meta("later") == 0.0, "the later one is strong when it is next")


func _throw_boulder() -> Node3D:
	main.arena.cars.clear()
	main.player.health = 9999
	_force(main.titan._hurl.bind([main.titan.hands[1]]))
	_play(120)
	return main.hazards.boulders()[0]


func _boulder_rests_then_wounds() -> void:
	for swing: int in [1, 30]:
		main.restart(11)
		main.player.position = Vector3(9, 0, 9)
		var stone := _throw_boulder()
		_check(main.player.health == 9998, "a boulder hits a player who stands still")
		_check(main.titan.bleed == 0, "no wound before the return")
		main.player.position = Build.flat(stone.position) + Vector3(0, 0, 3)
		var health: float = main.titan.health
		_tap({melee = true, melee_held = swing > 1, aim = stone.position})
		_play(swing, {melee_held = swing > 1, aim = stone.position})
		_play(70, {aim = stone.position})
		_check(main.hazards.boulders().is_empty(), "a sword strike sends the boulder away, hold %d" % swing)
		_check(main.titan.bleed > 0 and main.titan.plug_open > 0, "it opens his ankle, hold %d" % swing)
		_check(health - main.titan.health > 40.0, "the wound costs health, got %.0f" % (health - main.titan.health))


func _flying_boulder_can_be_returned() -> void:
	var good := 0
	for moment in range(56, 80):
		main.restart(11)
		main.player.health = 9999
		_force(main.titan._hurl.bind([main.titan.hands[1]]))
		_play(moment)
		_tap({melee = true})
		_play(60)
		if main.titan.bleed > 0 and main.player.health == 9999:
			good += 1
			_check(main.hazards.count("rock") == 0, "its circle goes away")
	_check(good >= 3, "a swing in time returns a flying boulder, %d good frames" % good)


func _fingers_wrap_the_boulder() -> void:
	var hand: RefCounted = main.titan.hands[1]
	_force(main.titan._hurl.bind([hand]))
	_play(46)
	var stone: Node3D = main.hazards.stones()[0]
	_check(stone.position.distance_to(main.titan.grasp(hand).origin) < 0.5, "the boulder lies in his palm")
	for f in 4:
		var tip: Vector3 = hand.fist.transform * (hand.grip.bone(f, 2) * (hand.grip.chains[f][3] as Vector3))
		_check(tip.distance_to(stone.position) < 3.2, "finger %d touches the boulder, %.1f m" % [f, tip.distance_to(stone.position)])
		var ahead: Vector3 = (hand.fist.transform.affine_inverse() * tip) - hand.hold.at
		_check(ahead.z > 0.0, "finger %d reaches over the front of the boulder" % f)


func _each_boulder_is_hewn_and_breaks() -> void:
	_hold_titan()
	var seen := {}
	for i in 40:
		var stone: Node3D = main.hazards.Boulder.new(main.hazards.scars.land)
		seen[stone.shape.seed] = true
		for way: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
			var far: float = (way * stone.BULK).length() * stone.SWELL
			for cut: Vector4 in stone.shape.cuts:
				var lean := way.dot(Vector3(cut.x, cut.y, cut.z))
				far = minf(far, cut.w / lean if lean > 0.01 else INF)
			_check(far > 0.9 and far < 2.6, "a boulder keeps the size that his fingers hold, %.2f m along %s" % [far, way])
		stone.free()
	_check(seen.size() == 40, "no two boulders are the same")
	var stone := _throw_boulder()
	main.hazards.shatter(stone)
	_check(main.hazards.boulders().is_empty(), "a broken boulder does not block")
	_play(main.hazards.OPENING)
	var parts: Array = main.hazards._items.filter(func(i: Dictionary) -> bool: return i.node.get("material_override") == stone.material_override and i.node != stone)
	_check(parts.size() == 8, "it breaks into its pieces, %d" % parts.size())
	_play(200)
	_check(parts.all(func(i: Dictionary) -> bool: return not i in main.hazards._items), "the pieces go away")


func _the_arm_follows_the_boulder() -> void:
	var worst := 0.0
	var place := ""
	var joints := {}
	var bends := {}
	for x: float in [-16.0, 0.0, 16.0]:
		for side in 2:
			main.restart(11)
			main.player.position = Vector3(x, 0, 10)
			var titan: Node3D = main.titan
			var hand: RefCounted = titan.hands[side]
			_force(titan._hurl.bind([hand]))
			var was: Vector3 = hand.pos
			var rock := Vector3.ZERO
			var flight := Vector3.ZERO
			var since := -1
			for i in 130:
				_play(1)
				main.player.health = 5
				var stones: Array = main.hazards.stones()
				if since < 0 and not stones.is_empty() and stones[0].get_meta("state").get("flying", false) and stones[0].position.distance_to(rock) > 0.3:
					since = 0
					flight = (stones[0].position - rock).normalized()
				if not stones.is_empty():
					rock = stones[0].position
				var move: Vector3 = hand.pos - was
				was = hand.pos
				if titan._t > 58 and titan._t < 90:
					var deep: float = hand.pos.distance_to(titan._reachable(hand, INF, Titan.CHEST))
					place = "hero at %d, hand %d, frame %d" % [x, side, titan._t] if deep > worst else place
					worst = maxf(worst, deep)
				_joints(joints, bends)
				if since >= 0:
					if since <= 1:
						var off := rad_to_deg(move.angle_to(flight))
						_check(off < 35.0, "hero at %d, hand %d: the hand moves along the throw %d frames after it, %d deg off" % [x, side, since, off])
						_check(move.length() > 1.5, "hero at %d, hand %d: the hand follows through %d frames after the throw, %.1f m" % [x, side, since, move.length()])
					since += 1
				if since > 30:
					break
			_check(since > 2, "hero at %d, hand %d: the boulder flies" % [x, side])
	_check(worst < 1.5, "the throwing arm stays out of his body, %.1f m deep, %s" % [worst, place])
	_check(joints.get("elbow turn", 0.0) < 45.0, "the elbow does not twist, %s" % joints)


func _a_broken_pitch_leaves_no_trace() -> void:
	for moment: int in [16, 28, 44, 52, 62]:
		main.restart(11)
		var titan: Node3D = main.titan
		var hand: RefCounted = titan.hands[1]
		_force(titan._hurl.bind([hand]))
		_play(moment)
		titan.take("right fist", 500.0, 0.0, false)
		for i in 60:
			titan._pause = 1 << 30
			_play(1)
		_check(hand.held == 0.0 and titan.feet.all(func(f: RefCounted) -> bool: return f.lift < 0.1 or f.step >= 0), "a broken hand ends the pitch at %d" % moment)


func _idle_elbows_bend_backward() -> void:
	main.titan._attack = Callable()
	for i in 150:
		main.titan._pause = 1 << 30
		_play(1)
	for hand: RefCounted in main.titan.hands:
		var own: Transform3D = main.titan._torso.transform.affine_inverse()
		var elbow: Vector3 = own * hand.arm.lower.position
		var middle: Vector3 = (own * hand.arm.upper.position + own * hand.pos) * 0.5
		_check(elbow.z < middle.z and absf(elbow.x) < 10.0, "the elbow points back, %s" % elbow)


func _stomp_on_boulder_wounds() -> void:
	var stone := _throw_boulder()
	main.player.position = Vector3(12, 0, 12)
	stone.position = main.titan.feet[0].pos + Vector3(3, 1, 4)
	_force(main.titan._stomp)
	_play(75)
	_check(main.titan.bleed > 0, "a stomp on a boulder cuts his ankle")


func _broken_fist_drops_boulder() -> void:
	_force(main.titan._hurl.bind([main.titan.hands[1]]))
	_play(45)
	_check(main.hazards.count("boulder") == 1, "he holds a boulder")
	main.titan.take("right fist", 500.0, 0.0, false)
	_play(40)
	_check(main.hazards.count("boulder") == 0 and main.hazards.count("rock") == 0, "a broken fist drops it")


func _last_shot_ends_the_fight() -> void:
	_hold_titan()
	main.player.position = Vector3(-12, 0, 11)
	main.titan.take("body", 99999.0, 0.0, false)
	_play(250, {shoot_held = true, melee_held = true})
	_check(main.phase == main.Phase.FIGHT and main.titan.doomed() and main.arrow == null, "he waits for the last shot, and a held button does not fire it")
	_check(main._camera.cine == 1.0, "the camera leaves the fight")
	var gap: Vector3 = Build.flat(main.player.position - main.titan.ankle())
	_check(gap.length() > 7.0 and gap.length() < 15.0 and gap.z > 0.0, "the hero takes the mark in front of the ankle, %s" % gap)
	_tap({melee = true})
	_check(main.arrow != null, "any attack button fires the pistol")
	_play(120)
	_check(not main.titan.doomed(), "the arrow reaches the ankle")
	_play(Titan.FALL_FRAMES + 40)
	_check(main.phase == main.Phase.WON, "then he falls")


func _death_scene_allows_a_fast_retry() -> void:
	_hold_titan()
	main.player.health = 1
	main.hit_point(main.player.position, 1.0, "test")
	_play(2)
	_check(main.phase == main.Phase.LOST and main._camera.cine == 1.0, "a fatal hit starts the death scene")
	_play(12)
	_tap({roll = true})
	_check(main.phase == main.Phase.FIGHT and main._camera.cine == 0.0 and main.player.health == 5, "Space skips it")


func _wound_calms_fury() -> void:
	_hold_titan()
	main.titan.health = 1200.0
	main.titan._choose()
	_check(main.titan._fury and main.titan._last == "roar", "half health starts the second phase")
	_play(40)
	main.titan.graze(0.0)
	main.titan._choose()
	_check(not main.titan._fury, "a bleeding titan attacks at the slow pace")
	main.titan.bleed = 0
	main.titan._choose()
	_check(main.titan._fury, "his fury returns")


func _fury_is_faster() -> void:
	var titan: Titan = main.titan
	for attack: Callable in [titan._slam.bind(titan.hands[1]), titan._stomp, titan._leap, titan._rake, titan._barrage.bind(titan._ready_hands())]:
		var lengths := []
		for fury: bool in [false, true]:
			titan._fury = fury
			_force(attack)
			var t := 0
			while titan._attack.is_valid() and t < 900:
				main.player.health = 9999
				main.hazards.clear(["ring", "beam", "trench"])
				_play(1)
				t += 1 if main.freeze == 0 else 0
			lengths.append(t)
		print("  %s: %s frames" % [attack.get_method(), lengths])
		_check(lengths[1] < lengths[0] or attack.get_method() in ["_rake", "_barrage"], "%s is faster in the second phase" % attack.get_method())


func _fury_sweep_returns() -> void:
	for side in 2:
		main.restart(11)
		main.arena.cars.clear()
		main.arena.columns.clear()
		main.titan._fury = true
		main.player.position = Vector3(0, 0, 5)
		_force(main.titan._sweep.bind(main.titan.hands[side]))
		var ways := []
		var moves := []
		var last: float = main.titan.hands[side].pos.x
		for i in 150:
			main.player.safe = 5
			_play(1)
			var hand: Titan.Hand = main.titan.hands[side]
			for item: Dictionary in main.hazards._items:
				if item.kind == "warning" and item.t == 1:
					ways.append(item.node.get_meta("paint").get_shader_parameter("way"))
			if i in [55, 118]:
				moves.append(signf(hand.pos.x - last))
			last = hand.pos.x
		_check(ways.size() == 2 and ways[0] == -ways[1], "two warned sweeps, ways %s" % [ways])
		_check(moves == ways, "the arrows match the fist, %s and %s" % [ways, moves])


func _heavy_miss_still_lands() -> void:
	_hold_titan()
	main.player.position = Vector3(0, 0, 13)
	var away := Vector3(0, 0, 40)
	_tap({melee = true, melee_held = true, aim = away})
	_play(66, {melee_held = true, aim = away})
	var ink := 0
	var stop := 0
	for i in 40:
		_play(1, {aim = away})
		ink = maxi(ink, main._ink_left)
		stop += 1 if main.freeze > 0 else 0
	_check(ink >= 5 and stop >= 10, "a heavy miss shows an impact frame, ink %d, hitstop %d" % [ink, stop])


func _footstep_on_boulder_wounds() -> void:
	var stone := _throw_boulder()
	main.footfall(stone.position, false)
	_check(main.hazards.boulders().is_empty() and main.titan.bleed == 0, "the other foot only breaks a boulder")
	main.restart(11)
	main.footfall(_throw_boulder().position, true)
	_check(main.titan.bleed > 0, "the weak ankle steps on a boulder")


func _knockdown_drops_boulder() -> void:
	_force(main.titan._hurl.bind([main.titan.hands[1]]))
	_play(45)
	main.titan.take("foot", 0.0, 100.0, false)
	_play(30)
	_check(main.titan.kneel > 0 and main.hazards.count("boulder") + main.hazards.count("rock") == 0, "a knockdown drops the boulder and its circle")


func _boulders_are_limited() -> void:
	for x: float in [-9.0, -3.0, 3.0, 9.0]:
		main.player.position = Vector3(x, 0, 10)
		main.hazards.boulder(Vector3(x, 0, 2), 40, main.titan.hands[0])
		_hold_titan()
		_play(60)
	_check(main.hazards.boulders().size() == 3, "three boulders stay, got %d" % main.hazards.boulders().size())


func _rings(title: String, frames: int) -> Array:
	main.restart(11)
	main.titan._fury = true
	main.titan._enraged = true
	main.player.position = Vector3(4, 0, 9)
	_force(Callable(main.titan, title).bindv([main.titan.hands[1]] if title == "_slam" else []))
	var starts := []
	var known := {}
	for i in frames:
		main.player.health = 5
		_play(1)
		for item: Dictionary in main.hazards._items:
			if item.kind == "ring" and not known.has(item.node.get_instance_id()):
				known[item.node.get_instance_id()] = true
				starts.append({t = main.titan._t - 1, shown = item.node.visible or item.t <= 1})
	return starts


func _each_shockwave_has_a_cause() -> void:
	for row: Array in [["_stomp", 1], ["_leap", 1], ["_double", 0], ["_slam", 2]]:
		var rings := _rings(row[0], 170)
		_check(rings.size() == row[1] and rings.all(func(r: Dictionary) -> bool: return r.shown), "%s in the second phase: %d shockwaves, and none waits hidden: %s" % [row[0], row[1], rings])


func _his_fist_sticks_before_the_second_wave() -> void:
	main.titan._fury = true
	main.player.position = Vector3(3, 0, 8)
	_force(main.titan._slam.bind(main.titan.hands[1]))
	var hand: Titan.Hand = main.titan.hands[1]
	var held := 0
	while main.titan._attack.is_valid() and main.titan._t < 40 + Titan.STUCK:
		main.player.health = 5
		_play(1)
		held += int(main.titan._t > 42 and hand.pos.y < Titan.FIST_LOW + 0.4)
	_check(held > Titan.STUCK - 8, "the fist stays in the road for %d frames" % held)
	_check(main.hazards.count("ring") == 1, "one shockwave while it is stuck")
	_play(3)
	_check(main.hazards.count("ring") == 2, "the second comes with the pull")
	main.titan._start_kneel()


func _a_broken_fist_ends_the_pull() -> void:
	main.titan._fury = true
	main.player.position = Vector3(3, 0, 8)
	_force(main.titan._slam.bind(main.titan.hands[1]))
	while main.titan._t < 60:
		main.player.health = 5
		_play(1)
	main.titan.take("right fist", 999.0, 0.0, false)
	main.freeze = 0
	_play(60)
	_check(main.hazards.count("ring") <= 1 and not main.titan._doing("_slam"), "a broken fist makes no second shockwave")


func _early_knockdown_keeps_surge() -> void:
	_hold_titan()
	main.titan.health = 1200.0
	main.titan._choose()
	_play(10)
	main.titan.take("foot", 0.0, 100.0, false)
	main.titan._choose()
	_check(main.titan._last == "roar" and not main.titan._enraged, "a roar that was cut short starts again")


func _car_numbs_the_fist_that_hits_it() -> void:
	main.player.health = 9999
	for car: Dictionary in main.arena.cars.slice(1):
		main.arena.cars.erase(car)
	main.player.position = main.arena.cars[0].pos + Vector3(2.2, 0, 0)
	var hand: Titan.Hand = main.titan.hands[0]
	_force(main.titan._slam.bind(hand))
	_play(80)
	_check(hand.numb > 0 and main.arena.cars.is_empty(), "a slam on a car disables the fist")
	for i in 200:
		main.titan._choose()
		_check(not hand in main.titan._attack.get_bound_arguments(), "a numb fist does not attack: %s" % main.titan._last)
	main.titan._attack = Callable()
	_hold_titan()
	_play(200)
	_check(hand.pos.y < 2.5, "a numb fist hangs on the road, in reach of the sword, %.1f m high" % hand.pos.y)
	_play(Titan.NUMB_FRAMES - 160)
	_check(hand.numb == 0, "the fist recovers")


func _struck_car_slides_into_him() -> void:
	_hold_titan()
	_play(200)
	main.player.health = 9999
	var foot: Titan.Foot = main.titan.feet[0]
	var car: Dictionary = main.arena.cars[0]
	main.arena.cars.assign([car])
	car.pos = foot.pos + Vector3(0, 0, 11)
	main.player.position = car.pos + Vector3(0, 0, 3)
	var health: float = main.titan.health
	_tap({melee = true, aim = foot.pos})
	_play(60, {aim = foot.pos})
	_check(main.arena.cars.is_empty() and main.titan.health < health - 10.0, "a struck car hits him, damage %.0f" % (health - main.titan.health))


func _car_can_be_hurled() -> void:
	main.player.health = 9999
	_hold_titan()
	_play(100)
	var car: Dictionary = main.arena.cars[0]
	main.arena.cars.assign([car])
	car.pos = main.titan._body + Vector3(9, 0, 6)
	main.player.position = Vector3(0, 0, 11)
	_force(main.titan._hurl.bind([main.titan.hands[1]]))
	_play(21)
	var gap: float = main.titan.hands[1].pos.distance_to(car.pos + Vector3.UP * 1.6)
	_check(gap < 1.5, "his hand reaches the car before he takes it, %.1f m away" % gap)
	_play(12)
	_check(main.arena.cars.is_empty() and main.hazards.count("boulder") == 1, "he picks up the car")
	_play(70)
	_check(main.cause == "Hurled car" and main.hazards.count("boulder") == 0, "the car explodes on the player, last hit: %s" % main.cause)


func _column_falls_on_him() -> void:
	_hold_titan()
	_play(200)
	main.player.health = 9999
	var foot: Vector3 = main.titan.feet[1].pos
	main.arena.columns[0].pos = foot + Vector3(0, 0, 8)
	var health: float = main.titan.health
	_check(main.arena.strike(main._in_reach.bind(foot + Vector3(0, 0, 10), Vector3.FORWARD, 3.0), Vector3.FORWARD, 0.0) != Vector3.ZERO and main.arena.columns.size() == 6, "one light strike does not fell a column")
	main.arena.strike(main._in_reach.bind(foot + Vector3(0, 0, 10), Vector3.FORWARD, 3.0), Vector3.FORWARD, 1.0)
	_play(60)
	_check(main.arena.columns.size() == 5 and main.titan.health < health - 15.0 and main.titan.stagger > 30.0, "a heavy strike drops it on him, damage %.0f" % (health - main.titan.health))


func _tower_quenches_him() -> void:
	_hold_titan()
	main.titan.health = 1200.0
	main.titan._enraged = true
	_play(200)
	main.player.health = 9999
	var tower: Dictionary = main.arena.towers[0]
	main.bullet_hit(tower.pos + Vector3(4, -1, 6), tower.pos)
	_check(main.arena.towers.size() == 3, "one shot brings the tower down")
	_play(70)
	_check(main.titan._cold > 0 and main.titan.kneel > 0, "the water reaches him and brings him down")
	main.titan.kneel = 0
	main.titan._choose()
	_check(not main.titan._fury, "cold bronze has no fury")
	_play(60)
	_check(main.titan._power == 0.0, "his veins go dark")


func _a_column_stops_his_attack() -> void:
	cover = true
	for title: String in ["sweep", "slam"]:
		main.restart(11)
		main.arena.cars.clear()
		main.player.position = Vector3(0, 0, 6)
		_play(30)
		var hand: Titan.Hand = main.titan.hands[1]
		_force(main.titan._sweep.bind(hand) if title == "sweep" else main.titan._slam.bind(hand))
		main.arena.columns.assign(main.arena.columns.slice(0, 1))
		_play(2)
		main.arena.columns[0].pos = Vector3(6, 0, 6) if title == "sweep" else main.titan._aim + Vector3(1.5, 0, 0)
		if title == "slam":
			main.player.position = Vector3(16, 0, 12)
		for i in 130:
			_play(1)
			if main.titan.reeling():
				break
		_check(main.titan.reeling() and main.arena.columns.is_empty() and main.titan.plug_open > 60, "a column stops the %s and opens his ankle" % title)
		_check(main.player.health == 5 and main.titan.stagger > 25.0, "the hero behind the column is safe from the %s" % title)
		_play(180)
		_check(not main.titan.reeling(), "then he recovers")


func _standing_columns_stop_him() -> void:
	cover = true
	var broke := 0
	var stopped := 0
	for title: String in ["_slam", "_sweep", "_stomp", "_barrage"]:
		for column in 2:
			for side: float in [-1.0, 1.0]:
				main.restart(11)
				main.arena.cars.clear()
				main.player.position = main.arena.columns[column].pos + Vector3(4.0 * side, 0, 2.0)
				_hold_titan()
				_play(150, {aim = Vector3(0, 0, -30)})
				main.player.health = 5
				var hand: Titan.Hand = main.titan.hands[column]
				var before: int = main.arena.columns.size()
				_force({_slam = main.titan._slam.bind(hand), _sweep = main.titan._sweep.bind(hand), _stomp = main.titan._stomp, _barrage = main.titan._barrage.bind(main.titan._ready_hands())}[title])
				for i in 110:
					_play(1)
					if main.arena.columns.size() < before:
						break
				if main.arena.columns.size() < before:
					broke += 1
					stopped += int(main.titan.reeling() or main.titan.kneel > 0)
	print("  %d attacks met a standing column, %d stopped" % [broke, stopped])
	_check(broke >= 5 and stopped == broke, "each column that he breaks in an attack stops him, %d of %d" % [stopped, broke])


func _columns_wait_for_the_hero() -> void:
	var fits := 0
	for number in range(1, 9):
		main.restart(number)
		var before: int = main.arena.columns.size()
		for i in 480:
			_play(1)
			main.player.health = 5
			main.player.position = Vector3(0, 0, 14)
			fits += int(main.titan._attack.is_valid() and main.titan._attack.get_method() == "_recoil" and main.titan._t == 1)
		fits += before - main.arena.columns.size()
	_check(fits <= 1, "no column falls and he does not reel while the hero stays away, %d times in 8 fights" % fits)


func _a_stump_stays_solid_until_it_is_gone() -> void:
	_hold_titan()
	var column: Dictionary = main.arena.columns[0]
	var inside := func() -> bool: return Build.flat(main.keep_inside(column.pos + Vector3.BACK) - column.pos).length() < 1.01
	main.arena.shake(column.pos, 0.1)
	_check(not inside.call(), "the stump of a falling column is solid")
	_play(118)
	_check(not inside.call(), "the stump is solid while it sinks")
	_play(10)
	_check(inside.call(), "the place is free after the stump sank")


func _a_column_falls_over() -> void:
	_hold_titan()
	var column: Dictionary = main.arena.columns[0]
	main.arena.shake(column.pos, 0.1)
	_play(26)
	_check(column.node.basis.y.normalized().y < 0.8, "a column that he touches tips over, %.2f" % column.node.basis.y.normalized().y)


func _the_pad_finds_the_towers() -> void:
	_hold_titan()
	for tower: Dictionary in main.arena.towers:
		main.player.position = main.clamp_to_street(Build.flat(tower.pos) * 0.6 + Vector3(0, 0, 9))
		var way: Vector3 = Build.flat(tower.pos - main.player.position).normalized()
		_check(main._pad_aim(Vector2(way.x, way.z)).is_equal_approx(tower.pos), "a pad aims at the tower at %s" % tower.pos)


func _a_near_shot_flies_forward() -> void:
	for far: float in [0.5, 1.6, 2.5, 6.0]:
		main.restart(11)
		_hold_titan()
		_play(30)
		main.player.position = Vector3(0, 0, 12)
		_play(20)
		_tap({shoot = true, aim = main.player.position + Vector3(0, 1.2, -far)})
		var shot: Dictionary = main.hazards._items.filter(func(i: Dictionary) -> bool: return i.kind == "bullet")[0]
		_check(shot.node.global_basis.z.z > 0.5, "a shot at %.1f m flies toward the cursor" % far)


func _a_tanker_knocks_him_back() -> void:
	_hold_titan()
	_play(200)
	var foot: Vector3 = main.titan.feet[0].pos
	var truck: Dictionary = main.arena.cars.filter(func(c: Dictionary) -> bool: return c.kind == "tanker")[0]
	main.arena.cars.assign([truck])
	truck.pos = foot + Vector3(-4, 0, 14)
	main.player.position = truck.pos + Vector3(-1, 0, 4.5)
	var health: float = main.titan.health
	_tap({melee = true, aim = truck.pos})
	_play(90, {aim = foot})
	_check(main.arena.cars.is_empty() and main.titan.health < health - 60.0 and (main.titan.reeling() or main.titan.kneel > 0), "a struck tanker finds his foot, damage %.0f" % (health - main.titan.health))


func _fury_brings_cars_back() -> void:
	_hold_titan()
	main.player.position = Vector3(0, 0, 14)
	main.arena.cars.clear()
	main.surge(Vector3(0, 10, -14))
	_play(70)
	_check(main.arena.cars.size() >= 6 and main.arena.cars.all(func(c: Dictionary) -> bool: return c.drop == 0), "his roar throws new cars into the square, %d" % main.arena.cars.size())


func _perch_lands_on_its_circle() -> void:
	for side in 2:
		main.restart(11)
		main.arena.columns.clear()
		main.player.health = 9999
		main.player.position = Vector3(3, 0, 6)
		_play(30)
		main.hazards.clear(["warning", "step", "bit"])
		_force(main.titan._perch.bind(main.titan.hands[side]))
		var missed := _unwarned_slams(130)
		_check(main.titan.clinging() and absf(main.titan._torso.position.x) > 5.0 and main.titan._rise > 6.0, "he hangs on the wall")
		main.hazards.clear(["bit"])
		missed += _unwarned_slams(130)
		_check(missed == 0 and main.titan._rise == 0.0, "he lands on his circle, %d hits without one" % missed)


func _shots_break_his_grip() -> void:
	main.player.health = 9999
	_force(main.titan._perch.bind(main.titan.hands[1]))
	_play(90)
	var grip: Dictionary = main.titan.targets()[0]
	_check(grip.part == "grip", "his grip is the target")
	for i in Titan.GRIP_HITS:
		main.bullet_hit(grip.pos + Vector3(0, -2, 6), grip.pos)
	_check(main.titan.kneel > 0 and not main.titan.clinging(), "three shots break it")
	_play(90)
	_check(main.titan._rise == 0.0 and main.titan.kneel > 0, "he falls and stays down")


func _wound_slows_every_attack() -> void:
	var lengths := []
	for wound: int in [0, 9999]:
		main.restart(11)
		main.player.position = Vector3(12, 0, 12)
		_force(main.titan._stomp)
		main.titan.bleed = wound
		var t := 0
		while main.titan.plug_open == 0 and t < 300:
			main.titan.health = 1500.0
			_play(1)
			t += 1
		lengths.append(t)
		_check(main.hazards.count("warning") == 0, "the warning ends with the stomp")
	_check(lengths[1] > lengths[0] * 1.35, "a wounded titan is slower: %s" % [lengths])


func _beam_stops_at_cover() -> void:
	for cover: bool in [false, true]:
		main.restart(11)
		main.arena.cars.clear()
		_hold_titan()
		_play(200)
		main.player.health = 5
		main.player.position = main.titan._body + Vector3(0, 0, 18)
		if cover:
			main.arena.columns[0].pos = main.titan._body + Vector3(0, 0, 11)
		main.hazards.beam(main.titan._body + Vector3(0, 0, 6.5), main.titan._body + Vector3(0, 0, 24), Titan.RAKE_TIME)
		_play(20)
		_check((main.player.health == 5) == cover, "a column blocks the beam: %s, health %d" % [cover, main.player.health])


func _plaza_is_open() -> void:
	_hold_titan()
	main.arena.cars.clear()
	main.player.position = Vector3(0, 0, 1)
	_play(260, {move = Vector2(1, 0)})
	_check(main.player.position.x > 34.0, "the hero can walk into the side street, x %.1f" % main.player.position.x)
	_play(200, {move = Vector2(0, -1)})
	_check(main.player.position.z > -12.1, "the houses close it in the north, z %.1f" % main.player.position.z)
	_play(500)
	_check(main.titan.center().x > 8.0, "he follows into the plaza, x %.1f" % main.titan.center().x)


func _returned_car_hits_once() -> void:
	main.player.health = 9999
	_hold_titan()
	_play(100)
	main.player.position = Vector3(0, 0, 11)
	main.arena.cars[0].pos = main.titan._body + Vector3(9, 0, 6)
	_force(main.titan._hurl.bind([main.titan.hands[1]]))
	_play(50)
	var health: float = main.titan.health
	main.hazards.return_boulder(main.hazards.stones()[0], 0.0)
	for i in 120:
		await process_frame
		_play(1)
	var harm: float = health - main.titan.health
	_check(harm > 40.0 and harm < 400.0, "a returned car explodes once, damage %.0f" % harm)


func _two_cars_burst_safely() -> void:
	_hold_titan()
	_play(200)
	main.player.health = 5
	var spot: Vector3 = main.titan.feet[0].pos
	main.arena.cars[0].pos = spot + Vector3(1, 0, 1)
	main.arena.cars[1].pos = spot + Vector3(-1, 0, 1)
	main.titan.health = 20.0
	main.player.position = spot + Vector3(0, 0, 5)
	main.arena.burst(spot, 3.0)
	_check(main.player.health == 5, "a car that he hits does not hurt the hero")
	for i in 200:
		await process_frame
		_play(1, {shoot = i % 10 == 0})
	_check(not main.titan.doomed(), "the last shot still works after a double blast")


func _wound_drops_the_boulder() -> void:
	main.arena.cars.clear()
	main.player.health = 9999
	_force(main.titan._hurl.bind([main.titan.hands[1]]))
	_play(45)
	main.titan.graze(0.0)
	_play(30)
	_check(main.titan.reeling() and main.hazards.count("boulder") == 0, "he drops the boulder when he holds his ankle")


func _broken_grip_stops_the_climb() -> void:
	_force(main.titan._perch.bind(main.titan.hands[1]))
	_play(10)
	main.titan.take("right fist", 500.0, 0.0, false)
	_play(60)
	_check(main.titan._rise == 0.0 and not main.titan.clinging(), "no climb with a broken fist")


func _aim_and_victory_stay_still() -> void:
	_hold_titan()
	main.titan.take("body", 99999.0, 0.0, false)
	_play(250)
	_check(not main.stalled(), "no prompt in the first seconds")
	_check(_hand_travel(200) < 0.1, "the pistol arm stays up while he waits")
	_check(main.stalled(), "a prompt comes after 5 seconds without a shot")
	_tap({shoot = true})
	_check(not main.stalled(), "the shot removes the prompt")
	_play(Titan.FALL_FRAMES + 140)
	_check(main.phase == main.Phase.WON and _hand_travel(200) < 0.1, "the hero rests after the win")


func _hand_travel(frames: int) -> float:
	var low := Vector3.INF
	var high := -Vector3.INF
	for i in frames:
		_play(1)
		var spot: Vector3 = main.player._model.palms[1]
		low = low.min(spot)
		high = high.max(spot)
	return low.distance_to(high)


func _wall_pose_touches_the_wall() -> void:
	for side in 2:
		main.restart(11)
		main.player.health = 9999
		main.player.position = Vector3(3, 0, 6)
		_force(main.titan._perch.bind(main.titan.hands[side]))
		_play(56)
		var step := 0.0
		for i in 16:
			var before: Vector3 = main.titan._torso.position
			_play(1)
			step = maxf(step, before.distance_to(main.titan._torso.position))
		_check(step < 1.0, "he catches the ledge without a jump, %.2f m" % step)
		var wall: Vector3 = main.street.walls[main.titan.hands[side].side]
		for i in 60:
			_play(1)
			for foot: Titan.Foot in main.titan.feet:
				var sole: Transform3D = foot.sole.transform
				_check(absf(sole.origin.x - wall.x) < 0.3 and absf(sole.basis.y.normalized().x) > 0.99, "a sole lies flat on the wall, %s" % sole.origin)
				_check(foot.leg.lower.transform.basis.y.length() < 1.05, "the leg does not stretch")
				var knee: Vector3 = foot.leg.lower.transform.origin
				var hip: Vector3 = foot.leg.upper.transform.origin
				_check(absf(knee.x) < absf(wall.x) - 1.0, "a knee stays out of the wall, %s, wall %.1f" % [knee, wall.x])
				_check(i < 8 or (knee - hip).dot(main.titan._pelvis().z) > 0.0 and knee.y > sole.origin.y, "a knee points the way that his hips face, above the foot, %s" % knee)
			var fist: Vector3 = main.titan.hands[side].pos
			_check(absf(fist.y - main.street.LEDGE.y) < 1.5 and absf(fist.z - wall.z) < main.street.LEDGE.z / 2.0 and absf(fist.x - wall.x) < main.street.LEDGE.x + 0.5, "the fist holds the ledge, %s" % fist)
			var arm: RefCounted = main.titan.hands[side].arm
			_check(arm.lower.transform.basis.y.length() < 1.05, "the arm does not stretch")
			var bend: float = rad_to_deg(arm.upper.transform.basis.y.angle_to(arm.lower.transform.basis.y))
			_check(i < 20 or bend < 65.0, "the arm that holds him is almost straight, elbow bends %.0f degrees" % bend)
			var ahead: float = arm.upper.transform.basis.y.normalized().dot(main.titan._torso.transform.basis.z.normalized())
			_check(ahead > 0.1, "the arm that holds him reaches up in front of his chest, %.2f" % ahead)


func _wounded_attacks_land_on_their_circle() -> void:
	for spot: Vector3 in [Vector3(12, 0, 10), Vector3(-12, 0, 10), Vector3(3, 0, -4), Vector3(0, 0, 12)]:
		for title: String in ["_stomp", "_leap"]:
			main.restart(11)
			main.arena.cars.clear()
			main.arena.columns.clear()
			main.player.health = 9999
			_hold_titan()
			_play(60)
			main.player.position = spot
			main.hazards.clear(["warning", "step", "bit"])
			main.titan.bleed = 9999
			_force(Callable(main.titan, title))
			var missed := _unwarned_slams(170)
			_check(missed == 0, "a wounded %s hits outside its circle, hero at %s" % [title, spot])


func _fist_lost_in_the_air_drops_him() -> void:
	main.player.health = 9999
	_force(main.titan._perch.bind(main.titan.hands[1]))
	_play(45)
	main.titan.take("right fist", 500.0, 0.0, false)
	_play(130)
	_check(main.titan.kneel > 0 and main.titan._rise == 0.0 and main.titan._on_wall == 0.0, "he falls when the gripping fist breaks")


func _knees_stay_above_the_road() -> void:
	var lowest := INF
	var where := ""
	for title: String in ["_stomp", "_leap", "_perch", "_rake", "_reel", "kneel"]:
		for x: float in [-13.0, 0.0, 13.0]:
			main.restart(11)
			main.player.health = 9999
			main.player.position = Vector3(x, 0, 6)
			_hold_titan()
			_play(120)
			if title == "kneel":
				main.titan.take("foot", 0.0, 100.0, false)
			else:
				_force(Callable(main.titan, title).bind(main.titan.hands[1]) if title == "_perch" else Callable(main.titan, title))
			for i in 240:
				_play(1)
				for foot: Titan.Foot in main.titan.feet:
					var knee: float = foot.leg.lower.transform.origin.y
					if knee < lowest:
						lowest = knee
						where = "%s at %d" % [title, i]
	print("  lowest knee %.2f m in %s" % [lowest, where])
	_check(lowest > 1.6, "a knee goes into the road, %.2f m in %s" % [lowest, where])


func _no_car_blocks_the_last_shot() -> void:
	_force(main.titan._perch.bind(main.titan.hands[1]))
	_play(100)
	_check(main.titan.clinging(), "he hangs on the wall")
	main.titan.health = 0.0
	main.titan._fall()
	_play(60)
	main.arena.cars[0].pos = (Build.flat(main.titan.ankle()) + main.player.position) * 0.5
	_play(200)
	_check(main.hazards.count("sight") == 1, "the aim line appears when the hero stands on the mark")
	var ankle: Vector3 = Build.flat(main.titan.ankle())
	_check(main.arena.cars.all(func(c: Dictionary) -> bool: return not main.near_line(c.pos, ankle, main.player.position, 3.0)), "no car stands between the hero and the ankle")


func _fight_can_be_finished() -> void:
	var flips := 0
	var played := 0
	for run: Array in [[1.0, 1], [1.0, 2], [0.9, 4], [0.9, 5]]:
		main.restart(run[1])
		seed(run[1])
		var bot := Bot.new()
		bot.skill = run[0]
		bot.rng.seed = run[1]
		var hits := 0
		var causes := {}
		var downs := 0
		var was_down := false
		var worst := {}
		var bends := {}
		for i in 60 * 60 * 6:
			main.step(bot.think(main))
			_joints(worst, bends)
			if main.player.health < 5:
				hits += 5 - main.player.health
				causes[main.cause] = causes.get(main.cause, 0) + 1
				main.player.health = 5
			if main.titan.kneel > 0 and not was_down:
				downs += 1
			was_down = main.titan.kneel > 0
			if main.phase != main.Phase.FIGHT:
				break
		print("  bot skill %.1f: %s in %.0f s, hits taken %d, knockdowns %d, fists broken %d %s" % [run[0], "won" if main.phase == main.Phase.WON else "did not finish", main.frame / 60.0, hits, downs, main.broken, causes])
		_check(worst.get("knee", 0.0) < 1.0, "knees bend inside their limits, %s" % worst)
		_check(worst.get("knee turn", 0.0) < 30.0 and worst.get("elbow turn", 0.0) < 60.0, "no knee or elbow twists over in one frame, %s" % worst)
		_check(main.phase == main.Phase.WON, "a bot that cannot die finishes the fight")
		flips += worst.get("elbow flips", 0)
		played += main.frame
	_check(flips < 2, "no elbow flips over, %d flips in %.1f minutes" % [flips, played / 3600.0])


func _joints(worst: Dictionary, bends: Dictionary) -> void:
	if main.freeze > 0:
		return
	var t: Titan = main.titan
	var rows := []
	for foot: Titan.Foot in t.feet:
		rows.append([foot.leg, t._pelvis().x, lerpf(Titan.KNEE_SPREAD, Titan.FROG_SPREAD, smoothstep(0.0, 1.0, t._on_wall)), "knee"])
	for hand: Titan.Hand in t.hands:
		rows.append([hand.arm, Vector3.ZERO, 0.0, "elbow"])
	for row: Array in rows:
		var limb: RefCounted = row[0]
		var side: Vector3 = row[1]
		var spread: float = row[2]
		var joint: String = row[3]
		var top: Vector3 = limb.upper.transform.basis.y.normalized()
		var low: Vector3 = limb.lower.transform.basis.y.normalized()
		var axis: Vector3 = (top * limb.sizes[0] + low * limb.sizes[1]).normalized()
		var hinge: Vector3 = side - axis * axis.dot(side)
		var bend: Vector3 = limb._bend
		var bent := top.angle_to(low) > deg_to_rad(30.0)
		var resting: bool = limb.lower.transform.origin.y < Titan.KNEE_FLOOR + 0.2
		var airborne: bool = joint == "knee" and t._rise > 0.0
		if bent and hinge.length() > 0.3 and not resting and not airborne:
			var over := rad_to_deg(top.cross(low).angle_to(hinge) - limb.opening(spread, hinge.length()))
			worst[joint] = maxf(worst.get(joint, 0.0), over)
		if bent and bends.has(limb):
			var before: Vector3 = Quaternion(bends[limb][1], axis) * bends[limb][0]
			worst[joint + " turn"] = maxf(worst.get(joint + " turn", 0.0), rad_to_deg(bend.angle_to(before)))
			worst[joint + " flips"] = worst.get(joint + " flips", 0) + int(rad_to_deg(bend.angle_to(before)) > 45.0)
		bends[limb] = [bend, axis]


func _he_falls_toward_the_hero() -> void:
	for at: Vector3 in [Vector3(0, 0, -20), Vector3(-7.5, 0, -20), Vector3(5, 0, -36), Vector3(-17, 0, -3), Vector3(17, 0, -3)]:
		_defeat(at)
		var turn := 0.0
		var lowest := INF
		var hero: Vector3 = main.player.position
		var bends: Array[Vector3] = [main.titan.feet[0].leg._bend, main.titan.feet[1].leg._bend]
		var facing := Vector3.ZERO
		var arms: Array[Vector3] = _places().slice(6)
		var moves: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
		var shakes := 0
		var hidden := 0
		while main.titan.fallen < Titan.FALL_FRAMES - 1:
			_play(1)
			if main.titan.fallen == Titan.KNEES:
				facing = Build.flat(main.titan._torso.transform.basis.z).normalized()
			for k in 2:
				var leg: RefCounted = main.titan.feet[k].leg
				var axis: Vector3 = (leg.upper.transform.basis.y.normalized() * leg.sizes[0] + leg.lower.transform.basis.y.normalized() * leg.sizes[1]).normalized()
				if main.titan.fallen > Titan.BUCKLE:
					turn = maxf(turn, rad_to_deg(leg._bend.angle_to(bends[k] - axis * axis.dot(bends[k]))))
					lowest = minf(lowest, leg.lower.transform.origin.y)
				bends[k] = leg._bend
			var now: Array[Vector3] = _places().slice(6)
			for k in now.size():
				var move: Vector3 = now[k] - arms[k]
				shakes += int(move.distance_to(moves[k]) > 1.0)
				moves[k] = move
			arms = now
			hidden += int(main.arena.columns.any(func(c: Dictionary) -> bool: return main.near_line(c.pos, Build.flat(main._camera.position), Build.flat(main.titan._head.global_position), 2.5)))
		_check(shakes < 12, "the arms do not shake, %d frames, Talos at %s" % [shakes, at])
		_check(hidden == 0, "no column hides him, %d frames, Talos at %s" % [hidden, at])
		_check(main.arena.columns.all(func(c: Dictionary) -> bool: return arms.all(func(arm: Vector3) -> bool: return Build.flat(arm).distance_to(c.pos) > 2.5)), "no column stands in his arm, Talos at %s" % at)
		_check(turn < 15.0 and lowest > 1.6, "the knees turn smoothly and stay above the road, %.1f degrees in one frame, lowest %.2f" % [turn, lowest])
		_check(main.player.position.distance_to(hero) < 0.5, "the hero stands still while he falls")
		var torso: Transform3D = main.titan._torso.transform
		var fall := Build.flat(torso.basis.y).normalized()
		_check(absf(torso.basis.y.normalized().y) < 0.3 and torso.origin.y < 4.5, "he lies flat, %s" % torso.origin)
		_check(torso.basis.z.normalized().y < -0.8, "he lies face down")
		_check(rad_to_deg(fall.angle_to(facing)) < 15.0, "he falls the way he faces, %.0f degrees off, Talos at %s" % [rad_to_deg(fall.angle_to(facing)), at])
		_check(rad_to_deg(fall.angle_to(Build.flat(hero - torso.origin))) < 20.0, "he falls toward the hero, Talos at %s" % at)
		var parts: Array[Vector3] = [torso.origin, main.titan._head.global_position]
		for limb: RefCounted in main.titan.feet + main.titan.hands:
			parts.append(limb.pos)
		for part in parts:
			_check(Build.flat(hero).distance_to(Build.flat(part)) > 4.0, "he does not land on the hero, part %s, hero %s" % [part, hero])
			_check(absf(part.x) < main.street.front(part.z) - 0.5, "he does not fall into a building, part %s, Talos at %s" % [part, at])
		_play(5)
		var still := _places()
		for i in 120:
			_play(1)
			_check(_places() == still, "a dead titan does not move")


func _a_skipped_fall_ends_in_the_same_place() -> void:
	var ends: Array = []
	for skip in 2:
		_defeat(Vector3(4, 0, -20))
		_play(70)
		if skip:
			_tap({roll = true})
			_check(main.phase == main.Phase.WON and main.titan.fallen < Titan.BUCKLE, "Space shows the result at once, and he still falls")
		_play(Titan.FALL_FRAMES)
		ends.append(_places())
	_check(range(ends[0].size()).all(func(i: int) -> bool: return ends[0][i].distance_to(ends[1][i]) < 1.0), "a skipped fall ends in the same place")


func _defeat(at: Vector3) -> void:
	main.restart(11)
	main.arena.cars.clear()
	main.player.health = 9999
	_hold_titan()
	main.titan._body = at
	for foot: Titan.Foot in main.titan.feet:
		foot.pos = main.titan._stance(foot, at)
	main.player.position = at + Vector3(0, 0, 14)
	_play(1)
	main.titan.take("body", 99999.0, 0.0, false)
	_play(250)
	_tap({shoot = true})
	while main.titan.fallen == 0:
		_play(1)


func _places() -> Array[Vector3]:
	var t: Titan = main.titan
	var list: Array[Vector3] = [t._torso.position, t._head.global_position]
	for foot in t.feet:
		list.append_array([foot.leg.lower.position, foot.sole.position])
	for hand in t.hands:
		list.append_array([hand.arm.lower.position, hand.fist.position])
	return list


func _he_walks_around_buildings() -> void:
	var houses: Array[AABB] = []
	for mesh: MeshInstance3D in main.street.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		if box.size.y > 6.0 and minf(absf(box.position.x), absf(box.end.x)) > main.street.ALLEY - 0.5 and signf(box.position.x) == signf(box.end.x) and absf(sin(mesh.global_rotation.y * 2.0)) < 0.01:
			houses.append(box)
	for spot: Vector3 in [Vector3(40, 0, 6), Vector3(-25, 0, 10), Vector3(12, 0, -34), Vector3(23, 0, -14), Vector3(-19, 0, -20)]:
		main.restart(11)
		main.player.health = 9999
		var deepest := 0.0
		var where := ""
		for i in 2400:
			main.player.position = spot
			_play(1)
			var t: Titan = main.titan
			if t._last == "perch" and (t._attack.is_valid() or t.kneel > 0):
				continue
			var parts: Array[Vector3] = [t._torso.position, t._head.global_position]
			var names := ["hips", "head"]
			for foot: Titan.Foot in t.feet:
				parts.append_array([foot.stand.origin, foot.leg.lower.transform.origin])
				names.append_array(["foot", "knee"])
			for hand: Titan.Hand in t.hands:
				parts.append_array([hand.pos, hand.arm.lower.transform.origin])
				names.append_array(["fist", "elbow"])
			for n in parts.size():
				var part := parts[n]
				for house in houses:
					var depth := minf(minf(part.x - house.position.x, house.end.x - part.x), minf(part.z - house.position.z, house.end.z - part.z))
					if house.has_point(part) and depth > deepest:
						deepest = depth
						where = "%s %s t%d at %s" % [names[n], t._last, t._t, part]
		_check(deepest < 1.0, "no part of him goes into a building, hero at %s, %.1f m inside, %s" % [spot, deepest, where])


func _he_lets_go_when_the_hero_dies() -> void:
	for wait: int in [59, 90]:
		main.restart(11)
		main.player.position = Vector3(3, 0, 6)
		_force((main.titan._slam if wait == 59 else main.titan._perch).bind(main.titan.hands[1]))
		_play(wait)
		main.player.health = 1
		main.player.safe = 0
		main.hit_point(main.player.position, 3.0, "Stomp")
		_play(120)
		_check(main.phase == main.Phase.LOST and main.titan._on_wall == 0.0 and main.titan._rise == 0.0, "he comes down from the wall when the hero dies")
		_check(main.titan.hands.all(func(h: Titan.Hand) -> bool: return h.goal == Vector3.INF), "he stops his strike when the hero dies")


func _the_boulder_never_leaves_his_palm() -> void:
	for x: float in [-14.0, 2.0, 15.0]:
		for side in 2:
			main.restart(11)
			main.player.position = Vector3(x, 0, 9)
			var hand: RefCounted = main.titan.hands[side]
			_hold_titan()
			_play(60)
			_force(main.titan._hurl.bind([hand]))
			var was := Vector3.ZERO
			var step := Vector3.ZERO
			var held := 0
			var left := 0.0
			for i in 130:
				_play(1)
				main.player.health = 5
				if main.freeze > 0 or main.hazards.stones().is_empty():
					continue
				var stone: Node3D = main.hazards.stones()[0]
				var gap: float = stone.position.distance_to(main.titan.grasp(hand).origin)
				var move := stone.position - was
				was = stone.position
				if not stone.get_meta("state").get("flying", false):
					held += 1
					_check(gap < 0.01, "hero at %d, hand %d: the boulder is in the palm in frame %d, %.2f m off" % [x, side, i, gap])
				elif left == 0.0:
					_check(rad_to_deg(move.angle_to(step)) < 25.0, "hero at %d, hand %d: it leaves along the hand, %.0f deg off" % [x, side, rad_to_deg(move.angle_to(step))])
					_check(absf(move.length() / step.length() - 1.0) < 0.15, "hero at %d, hand %d: it keeps the speed of the hand, %.1f to %.1f m" % [x, side, step.length(), move.length()])
					left = gap
				else:
					_check(gap > left, "hero at %d, hand %d: the hand falls behind the boulder" % [x, side])
					break
				step = move
			_check(held > 40 and left > 0.0, "hero at %d, hand %d: he throws it, held for %d frames" % [x, side, held])


func _make_desperate() -> void:
	main.titan.health = Titan.MAX_HEALTH * 0.24
	main.titan._fury = true
	main.titan._enraged = true
	main.titan._dire = true
	main.titan._dread = 1.0
	main.titan._chain = Titan.CHAIN


func _last_quarter_starts_his_last_stand() -> void:
	main.titan._last = "rake"
	main.titan.health = Titan.MAX_HEALTH * 0.24
	main.titan._pause = 2
	_play(8)
	_check(main.titan._doing("_despair") and main._camera.shot.is_valid(), "a quarter of his health starts the last stand")
	var health: float = main.titan.health
	main.titan.take("body", 9999.0, 200.0, true)
	_check(main.titan.health == health, "he cannot die in the scene")
	for i in 400:
		if not main.titan._doing("_despair"):
			break
		_play(1)
	_check(main.titan._dire and main.titan._dread > 0.9, "he is desperate after it")
	_check(main.player.health == 5, "the scene does not hurt")
	_play(8)
	_check(main.titan._doing("_quake"), "the quake always comes first")
	_play(90)
	_check(not main._camera.shot.is_valid(), "the camera returns before the hit")
	for i in 900:
		main.player.health = 5
		_play(1)
		_check(not main.titan._doing("_despair"), "it comes only once")


func _a_desperate_titan_is_faster() -> void:
	var counts := []
	for dire: bool in [false, true]:
		main.restart(11)
		main.titan._last = "rake"
		main.titan.health = 1300.0
		main.titan._fury = true
		main.titan._enraged = true
		if dire:
			_make_desperate()
		var count := 0
		var last := 0
		for i in 3600:
			main.player.health = 5
			_play(1, {move = Vector2(sin(i * 0.02), cos(i * 0.013))})
			count += 1 if main.titan._attack.is_valid() and main.titan._t < last and not main.titan._attack.get_method() in ["_gasp", "_recoil", "_reel"] else 0
			last = main.titan._t
			main.titan.health = maxf(main.titan.health, 100.0)
		counts.append(count)
	print("  attacks in 60 s: second phase %d, last stand %d" % counts)
	_check(counts[1] > counts[0] * 1.3, "he attacks more often in the last stand: %s" % [counts])


func _new_attacks_hit_and_can_be_dodged() -> void:
	for title: String in ["_quake", "_charge"]:
		for x: float in [-15.0, 0.0, 12.0]:
			for roll: bool in [false, true]:
				main.restart(11)
				_hold_titan()
				_make_desperate()
				main.arena.cars.clear()
				main.player.position = Vector3(x, 0, 8 if title == "_quake" else 5)
				_play(30)
				main.player.position = Vector3(x, 0, 8 if title == "_quake" else 5)
				main.player.health = 5
				_force(Callable(main.titan, title))
				if title == "_charge" and main.titan._charge_end() == main.titan._body:
					continue
				_play(1)
				var out: Vector3 = Build.flat(main.player.position - main.titan._body).normalized().rotated(Vector3.UP, 0.62 if title == "_quake" else -PI / 2.0 * signf(x + 0.1))
				for i in 100:
					var roll_now := i % 26 == 0
					for item: Dictionary in main.hazards._items:
						if item.kind == "ring" and item.node.visible:
							var gap: float = Build.flat(main.player.position - item.node.position).length() - item.node.get_meta("radius")
							roll_now = gap > 0.0 and gap < 1.6
					_play(1, {move = Vector2(out.x, out.z), roll = roll_now} if roll else {})
				_check((main.player.health == 5) == roll, "%s, hero at %d, %s: %d health" % [title, x, "rolls" if roll else "stands", main.player.health])


func _new_attacks_hit_inside_their_warning() -> void:
	for title: String in ["_quake", "_charge"]:
		for x: float in [-14.0, 3.0]:
			main.restart(11)
			_hold_titan()
			_make_desperate()
			main.player.health = 9999
			main.player.position = Vector3(x, 0, 6)
			_play(30)
			main.hazards.clear(["warning", "step", "bit"])
			_force(Callable(main.titan, title))
			var known := {}
			var zones := []
			for i in 110:
				for item: Dictionary in main.hazards._items:
					if item.kind in ["warning", "step"]:
						zones.append([item.node.transform.affine_inverse(), item.node.get_meta("half"), item.node.get_meta("lane"), i])
				zones = zones.filter(func(zone: Array) -> bool: return i - zone[3] < 4 or main.freeze > 0)
				_play(1)
				for item: Dictionary in main.hazards._items:
					var id: int = item.node.get_instance_id()
					if item.kind != "bit" or not item.node.has_meta("half") or known.has(id):
						continue
					known[id] = true
					var inside := zones.any(func(zone: Array) -> bool:
						var at: Vector3 = zone[0] * item.node.position
						return absf(at.x) < zone[1].x + 1.2 and absf(at.z) < zone[1].y + 1.2 if zone[2] else Build.flat(at).length() < zone[1].x + 1.2)
					_check(inside, "%s, hero at %d: a hit without a warning at %s, frame %d" % [title, x, item.node.position, i])
			main.titan.take("body", 99999.0, 0.0, false)
			_check(main.hazards.count("warning") == 0 and main.hazards.count("trench") == 0 and main.hazards.count("rend") == 0, "%s stops when he falls" % title)


func _a_column_stops_his_charge() -> void:
	cover = true
	_hold_titan()
	_make_desperate()
	main.arena.cars.clear()
	main.player.position = Vector3(-19, 0, 6)
	_play(20)
	main.player.position = Vector3(-19, 0, 6)
	_force(main.titan._charge)
	_play(1)
	var middle: Vector3 = main.titan._body.lerp(main.titan._aim, 0.6)
	main.arena.columns[0].pos = middle
	main.arena.columns[0].node.position = middle
	_play(100)
	_check(main.titan._doing("_recoil") and main.titan.plug_open > 0, "a column stops the charge and opens his ankle, %s" % main.titan._attack.get_method())


func _his_charge_builds_up_speed() -> void:
	for x: float in [-14.0, 0.0, 15.0]:
		main.restart(11)
		_hold_titan()
		_make_desperate()
		main.arena.cars.clear()
		main.arena.columns.clear()
		main.player.position = Vector3(x, 0, 5)
		_play(30)
		main.player.health = 9999
		_force(main.titan._charge)
		_play(1)
		var was: Vector3 = main.titan._body
		var speed := 0.0
		while main.titan._t < Titan.CHARGE_TELL + main.titan._run.rush:
			_play(1)
			var now: float = main.titan._body.distance_to(was)
			if now > 0.0:
				_check(now < speed + 0.45, "the charge at a hero at %d builds up, frame %d: %.2f to %.2f m a frame" % [x, main.titan._t, speed, now])
				speed = now
			was = main.titan._body


func _his_weight_follows_his_charge() -> void:
	for x: float in [-14.0, 0.0, 15.0]:
		main.restart(11)
		_hold_titan()
		_make_desperate()
		main.arena.cars.clear()
		main.arena.columns.clear()
		main.player.position = Vector3(x, 0, 5)
		_play(30)
		main.player.health = 9999
		_force(main.titan._charge)
		_play(1)
		var way: Vector3 = main.titan._run.way
		var halt: int = Titan.CHARGE_TELL + main.titan._run.rush + main.titan._run.slide
		var feet: float = main.titan._body.dot(way)
		var chest: float = main.titan._torso.position.dot(way)
		var pace := INF
		while main.titan._t < halt + Titan.CATCH + 10:
			var t: int = main.titan._t
			_play(1)
			var now: float = main.titan._torso.position.dot(way)
			if main.titan._t > t and t >= halt - 1:
				_check(now - chest < pace + 0.15, "hero at %d, frame %d: no new push, %.2f to %.2f m" % [x, t, pace, now - chest])
				pace = now - chest
			if main.titan._t > t and t >= Titan.CHARGE_TELL + main.titan._run.rush and t < halt:
				_check(now - chest > (main.titan._body.dot(way) - feet) * 0.7, "hero at %d, frame %d: his chest (%.2f m) keeps up with his feet (%.2f m)" % [x, t, now - chest, main.titan._body.dot(way) - feet])
				_check(main.titan._lean.x > 0.85, "hero at %d, frame %d: he leans into the slide, %.2f" % [x, t, main.titan._lean.x])
			chest = now
			feet = main.titan._body.dot(way)


func _no_damage_keeps_her_hearts() -> void:
	_hold_titan()
	_tap({ward = true})
	main.hit_point(main.player.position, 1.0, "test")
	_check(main.warded and main.player.health == 5, "no heart is lost: %d" % main.player.health)
	_check(main.player.state == Player.State.HURT, "she still staggers")
	main.wither("test", "acid")
	_check(main.player.health == 5, "acid takes no heart")
	main._win()
	_check(main.best == 0 and not main.new_best, "a win without damage is no best time")
	_tap({ward = true})
	main.restart(11)
	main.hit_point(main.player.position, 1.0, "test")
	_check(not main.warded and main.player.health == 4, "the second press brings the damage back")


func _escape_leaves_the_death_screen() -> void:
	_hold_titan()
	main.player.health = 1
	main.hit_point(main.player.position, 1.0, "test")
	_play(40)
	_check(main.phase == main.Phase.LOST, "she is dead")
	_tap({pause = true})
	_check(main.phase == main.Phase.START and main.stage.title == "Talos" and not main.player.visible, "Escape shows the title of the same titan")
	_check(main.titan.health == Titan.MAX_HEALTH and Engine.time_scale == 1.0, "the titan is whole again")


func _a_titan_waits_as_he_was_left() -> void:
	main._present(0)
	var talos: Node3D = main.titan
	_tap({pick = 1})
	_check(main.stage.title == "Hydra" and not talos.is_inside_tree(), "the next titan takes the place")
	_tap({pick = -1})
	_check(main.titan == talos and talos.is_inside_tree() and main.arena.is_inside_tree(), "Talos comes back without a new build")
	_tap({roll = true})
	_check(main.phase == main.Phase.FIGHT, "the fight starts with him")
	_play(20)
	main._present(1)
	main._present(0)
	_check(main.titan != talos and main.titan.health == Titan.MAX_HEALTH, "a titan who fought is built again")
	_tap({roll = true})
	main._present(1)
	_check(main._fresh.has("Talos"), "a new Talos waits after a fight")
	main._present(0)


func _a_waking_fist_stays_out_of_the_quake() -> void:
	main.player.health = 9999
	main.player.position = Vector3(0, 0, 8)
	var fist: Titan.Hand = main.titan.hands[0]
	fist.numb = 75
	_force(main.titan._quake)
	for i in 160:
		_play(1)
		if fist.resting:
			break
	_check(fist.numb == 0 and not fist.resting, "a fist that wakes in the quake does not rest %.1f m above the road" % fist.pos.y)


func _a_long_chain_tires_him() -> void:
	_make_desperate()
	main.titan._last = "rake"
	main.titan._chain = 1
	var longest := 0
	for i in 900:
		main.player.health = 5
		_play(1)
		if main.titan._doing("_gasp"):
			longest += 1
			_check(main.titan.plug_open > 0, "his ankle is open while he gasps")
	_check(longest > 90, "he has to rest after a chain, %d frames" % longest)


func _begin_the_wake() -> void:
	main.phase = main.Phase.START
	_play(30)
	_tap({roll = true})


func _quake_at(spot: Vector3, frames: int) -> void:
	_hold_titan()
	_make_desperate()
	main.arena.cars.clear()
	main.player.position = spot
	_play(30)
	main.player.position = spot
	main.player.health = 9999
	_force(main.titan._quake)
	_play(1)
	while main.titan._t < frames:
		_play(1)


func _the_quake_strikes_two_times() -> void:
	_quake_at(Vector3(1, 0, 8), 66)
	_check(main.hazards.count("ring") == 0, "the quake makes no shockwave")
	var lane: Vector3 = main.titan._aims[1]
	var root_: Vector3 = main.titan._quake_root(lane)
	var beside: Vector3 = (lane - root_).normalized().cross(Vector3.UP)
	main.player.safe = 0
	main.freeze = 0
	var causes := []
	for step: Array in [[66 + Titan.QUAKE_SPIKES + 6, 0.0], [66 + Titan.QUAKE_FIRE + Titan.QUAKE_SPIKES + 8, Titan.QUAKE_HALF + 1.0]]:
		main.cause = ""
		main.player.safe = 0
		while main.titan._t < step[0]:
			main.player.position = main.clamp_to_street(root_.lerp(lane, 0.5) + beside * step[1])
			_play(1)
		causes.append(main.cause)
		if causes.size() == 1:
			var rows: Array = main.hazards._items.filter(func(i: Dictionary) -> bool: return i.kind == "spikes")
			_check(rows.size() == 3, "three rows of spikes, %d" % rows.size())
			var list: Array = rows[1].node.get_meta("state").list
			var near: float = list.slice(0, 7).reduce(func(most: float, s: Dictionary) -> float: return maxf(most, s.size), 0.0)
			var far: float = list.slice(-7).reduce(func(most: float, s: Dictionary) -> float: return maxf(most, s.size), 0.0)
			_check(far > near * 2.0, "the spikes grow away from him, %.1f to %.1f" % [near, far])
			_check(main.hazards.thorns().size() > 20, "the spikes are solid")
	_check(causes == ["Quake", "Quake fire"], "first the spikes hit, then the fire hits wider: %s" % [causes])
	_check(main.hazards.thorns().is_empty(), "the fire destroys the spikes, %d left" % main.hazards.thorns().size())


func _a_broken_quake_makes_no_fire() -> void:
	for start: int in [66 + 6, 66 + 30, 66 + Titan.QUAKE_FIRE + 4]:
		main.restart(11)
		_quake_at(Vector3(1, 0, 8), start)
		var from: Vector3 = main.titan._quake_root(main.titan._aims[1])
		var to: Vector3 = main.titan._aims[1]
		main.titan._start_kneel()
		main.cause = ""
		main.freeze = 0
		for i in 160:
			main.player.safe = 0
			main.player.position = main.clamp_to_street(from.lerp(to, 0.2 + 0.1 * (i % 7)))
			_play(1)
		_check(not main.cause.begins_with("Quake") and main.hazards.count("spikes") == 0 and main.hazards.thorns().is_empty(), "a knockdown stops the fire, and the spikes sink, last hit: %s" % main.cause)


func _the_quake_spares_her_at_the_fists() -> void:
	for spot: Vector3 in [Vector3(3, 0, 3), Vector3(-3, 0, 2), Vector3(0, 0, 3)]:
		main.restart(11)
		_quake_at(Vector3(1, 0, 8), 66 + 12)
		main.cause = ""
		while main.titan._t < 66 + Titan.QUAKE_FIRE + Titan.QUAKE_SPIKES + 6:
			main.player.safe = 0
			main.player.position = main.titan._aim + spot
			_play(1)
		_check(main.cause == "", "no fire at the fists, at %s: %s" % [spot, main.cause])


func _his_dead_hands_are_open() -> void:
	_play(60)
	main.titan.health = 1.0
	main.titan.take("body", 50.0, 0.0, false)
	main.titan.shot_down()
	main.freeze = 0
	while main.titan.fallen < Titan.FALL_FRAMES:
		main.titan.tick()
	for hand in main.titan.hands:
		_check(hand.grip.turns.all(func(turn: Array) -> bool: return turn[1] > 0.5), "the %s is open: %s" % [hand.title(), hand.grip.turns[1]])


func _she_leaves_the_roundabout() -> void:
	_hold_titan()
	main.arena.cars.clear()
	main.arena.columns.clear()
	for way: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -0.7), Vector2(-1, -0.7)]:
		main.player.position = Vector3(way.x * 12, 0, way.y * 12)
		main.player.health = 5
		for i in 260:
			_play(1, {move = way.normalized(), roll = i % 40 == 0})
		_check(main.player.position.length() > 32.0, "she walks past the kerb to %s" % main.player.position.snappedf(0.1))
	var prop: Dictionary = main.street.props.filter(func(p: Dictionary) -> bool: return p.has("size"))[0]
	_check(Build.flat(main.keep_inside(prop.pos + Vector3(0.2, 0, 0)) - prop.pos).length() > 0.3, "street furniture is solid")
	main.street.barge(prop.pos, Vector3.RIGHT)
	_check(not prop in main.street.props, "a roll breaks it")


func _the_statue_wakes() -> void:
	main.phase = main.Phase.START
	_play(30)
	_check(main.titan.center().distance_to(Titan.Plinth.AT) < 0.1 and main.titan.feet[0].pos.y > 4.0 and main.arena.plinth._whole.visible, "he stands on his plinth on the title screen")
	var still := _places()
	_play(60)
	_check(range(still.size()).all(func(i: int) -> bool: return still[i].distance_to(_places()[i]) < 0.01), "a statue does not move, %s" % [range(still.size()).map(func(i: int) -> float: return still[i].distance_to(_places()[i]))])
	_tap({roll = true})
	var last: Vector3 = main.titan._torso.position
	var worst := 0.0
	var reach := INF
	var long := 0
	while main.titan._doing("_wake") and long < 600:
		_play(1)
		long += int(main.freeze == 0)
		worst = maxf(worst, last.distance_to(main.titan._torso.position))
		last = main.titan._torso.position
		reach = minf(reach, Build.flat(main.titan._head.global_position - main.player.position).length())
	_check(long >= 240 and long <= 420, "the scene takes 4 to 7 seconds, %.1f s" % (long / 60.0))
	_check(worst < 1.6, "he never jumps in the scene, %.2f m in a frame" % worst)
	_check(reach < 6.5, "his head comes close over her, %.1f m" % reach)
	_check(not main.arena.plinth._whole.visible, "the plinth breaks")
	_play(2)
	_check(not main._camera.shot.is_valid() and main.player.health == 5, "she has control again and is not hurt")
	_check(main.titan._still == 0.0 and main.titan._rise == 0.0 and main.titan._pigeons == null, "no trace of the statue stays")


func _the_wake_can_be_skipped() -> void:
	for wait: int in [1, 40, 100, 150, 168, 186, 210, 260, 320]:
		main.restart(11)
		_begin_the_wake()
		_play(wait)
		_tap({roll = true})
		_play(4)
		var titan: Node3D = main.titan
		_check(not main._camera.shot.is_valid() and main.phase == main.Phase.FIGHT and not titan._doing("_wake"), "a roll ends the scene at frame %d" % wait)
		_check(titan.center().distance_to(Titan.WOKEN) < 1.0 and titan.feet.all(func(f: RefCounted) -> bool: return f.pos.y == 0.0 and f.lift < 0.1) and titan._still == 0.0 and not main.arena.plinth._whole.visible, "the skip at frame %d ends in the same state" % wait)
		for i in 60:
			_play(1)
			_check(titan.hands.all(func(h: RefCounted) -> bool: return h.arm.lower.transform.basis.y.length() < 1.1), "no arm stretches after the skip at frame %d" % wait)


func _the_vein_fades_with_him() -> void:
	_hold_titan()
	_play(80)
	var full: float = main.titan._vein.x
	main.titan.health = 700.0
	_play(80)
	var weak: float = main.titan._vein.x
	_check(full > 0.95 and weak < full - 0.2 and weak > 0.3, "the vein fades with his health, %.2f to %.2f" % [full, weak])
	main.titan.take("body", 99999.0, 0.0, false)
	_play(250)
	_tap({shoot = true})
	_play(400)
	_check(main.titan._vein.x == 0.0, "it is dark when he is dead")


func _the_square_has_no_corner_trap() -> void:
	var size := 0.0
	var line: PackedVector2Array = main.outline
	for i in line.size():
		size += line[i - 1].cross(line[i]) * 0.5
	_check(absf(size) > 3500.0, "the floor is a third larger than the old street, %.0f square metres" % absf(size))
	for thing: Dictionary in main.arena.cars + main.arena.columns:
		_check(main.clamp_to_street(thing.pos).distance_to(thing.pos) < 0.01, "%s stands on the floor" % thing.kind)


func _he_reaches_every_street() -> void:
	for spot: Vector3 in [Vector3(12, 0, -38), Vector3(-42, 0, 6), Vector3(42, 0, -6), Vector3(-12, 0, 29), Vector3(22, 0, 19)]:
		main.restart(11)
		var hurt := 0
		var wait := 0
		var longest := 0
		for i in 1500:
			main.player.position = spot
			main.player.health = 5
			main.player.safe = 0
			_play(1)
			wait += 1
			if main.player.health < 5:
				hurt += 1
				wait = 0
			longest = maxi(longest, wait)
		_check(hurt >= 3 and longest < 700, "no safe place at %s, %d hits in 25 s, longest rest %.1f s, last hit: %s" % [spot, hurt, longest / 60.0, main.cause])


func _a_skipped_last_stand_tramples_nobody() -> void:
	_hold_titan()
	_play(100)
	var foot: Titan.Foot = main.titan.feet[0]
	main.titan._take_step(foot, foot.pos + Vector3(-2, 0, 5), 21)
	_play(6)
	main.player.position = foot.to
	main.player.health = 5
	main.titan.health = Titan.MAX_HEALTH * 0.24
	main.titan._attack = main.titan._despair
	main.titan._t = 0
	_play(1)
	while main.freeze > 0:
		_play(1)
	_tap({roll = true})
	for i in 40:
		main.player.position = foot.to
		_play(1)
	_check(main.player.health == 5, "a step without its circle does not hurt, last hit: %s" % main.cause)


func _his_arms_bend_like_arms() -> void:
	var referee := Referee.new(main)
	referee.limits = Referee.LIMITS.merged({"elbow points the wrong way": 100.0}, true)
	await physics_frame
	await physics_frame
	for title: String in ["slam", "barrage", "double", "quake", "sweep", "hurl"]:
		for fury in [false, true]:
			for spot: Vector3 in [Vector3(-9, 0, 5), Vector3(0, 0, 8), Vector3(9, 0, 5)]:
				main.restart(11)
				main.arena.cars.clear()
				main.player.position = spot
				_play(60)
				var titan: Titan = main.titan
				titan._fury = fury
				titan._enraged = fury
				titan._dire = title == "quake"
				var hand: Titan.Hand = titan.hands[1]
				_force({slam = titan._slam.bind(hand), sweep = titan._sweep.bind(hand), hurl = titan._hurl.bind([hand]), barrage = titan._barrage.bind(titan._ready_hands()), double = titan._double, quake = titan._quake}[title])
				referee.start()
				for i in 150:
					main.player.health = 5
					main.player.position = spot
					_play(1)
					referee.watch()
				var bad := referee.found.keys().filter(func(key: String) -> bool: return ["elbow points", "elbow in his chest", "wrist"].any(func(check: String) -> bool: return key.begins_with(check)))
				_check(bad.is_empty(), "%s%s at %s: his arms bend like arms, %s" % [title, " in fury" if fury else "", spot, bad.map(func(key: String) -> Array: return [key, referee.found[key]])])


func _his_raised_fists_do_not_rest() -> void:
	for title: String in ["_double", "_quake"]:
		main.restart(11)
		main.titan._fury = true
		main.titan._enraged = true
		main.titan._dire = true
		_force(Callable(main.titan, title))
		while main.titan._doing(title):
			main.player.health = 5
			_hold_titan()
			_play(1)
		_check(main.titan.hands.all(func(h: Titan.Hand) -> bool: return not h.resting), "no fist rests on the road after %s" % title)


func _his_fists_meet_overhead() -> void:
	main.titan._fury = true
	main.titan._enraged = true
	main.player.position = Vector3(1, 0, 6)
	_force(main.titan._double)
	while main.titan._t < 40:
		_play(1)
	for hand: Titan.Hand in main.titan.hands:
		var own: Transform3D = main.titan._torso.transform.affine_inverse()
		var shoulder: Vector3 = own * hand.arm.upper.position
		var elbow: Vector3 = own * hand.arm.lower.position
		var fist: Vector3 = own * hand.fist.position
		_check(fist.y - shoulder.y > 13.0 and absf(fist.x - shoulder.x) < 2.0, "the %s is straight above the shoulder, %s" % [hand.title(), fist - shoulder])
		_check(elbow.z > (shoulder.z + fist.z) * 0.5, "the elbow points ahead, %s" % elbow)


func _he_punches_only_in_front() -> void:
	main.titan._fury = true
	main.titan._enraged = true
	main.titan.health = 1200.0
	var chosen := {}
	for ahead: float in [-2.0, 9.0]:
		main.player.position = main.titan._body + Vector3(0, 0, ahead)
		for i in 60:
			main.titan._last = "rake"
			main.titan._choose()
			chosen[main.titan._last] = ahead
			_check(ahead > 0.0 or not main.titan._last in ["slam", "barrage", "double"], "he does not punch a hero behind him, he chose %s" % main.titan._last)
	_check(chosen.has("slam") and chosen.has("barrage"), "he punches a hero in front of him, %s" % [chosen.keys()])
	main.titan._attack = Callable()


func _he_jumps_in_a_straight_line() -> void:
	for side in 2:
		for spot: Vector3 in [Vector3(-10, 0, 9), Vector3(10, 0, 9)]:
			main.restart(11)
			main.arena.columns.clear()
			main.arena.cars.clear()
			main.player.health = 9999
			main.player.position = spot
			_play(30)
			_force(main.titan._perch.bind(main.titan.hands[side]))
			while main.titan._t < 182:
				_play(1)
			var path: Array[Vector3] = []
			while main.titan._t < 214:
				_play(1)
				path.append(main.titan._torso.position)
			var way := Build.flat(path[-1] - path[0]).normalized()
			var off := path.map(func(at: Vector3) -> float: return Build.flat(at - path[0]).slide(way).length())
			_check(off.max() < 1.0, "he jumps from the wall straight to his circle, %.1f m off the line" % off.max())
			_check(path[8].y - path[0].y > Build.flat(path[8] - path[0]).length() * 2.0, "he first jumps up, %s" % (path[8] - path[0]))
