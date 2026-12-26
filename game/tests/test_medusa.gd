extends SceneTree

const Bot = preload("res://tests/bot.gd")
const Build = preload("res://build.gd")
const Medusa = preload("res://medusa.gd")
const HAIR := ["volley", "lash", "drip"]
const LAST := ["crack", "glare", "pounce"]

var main: Node3D
var medusa: Node3D
var failures := 0
var held := true


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	main.travel(main.stage_of("medusa"))
	var asked := OS.get_cmdline_user_args()
	var tests: Array[Callable] = [_a_panel_sends_the_gaze_back, _a_bare_panel_only_cracks, _the_gaze_turns_the_hero_to_stone, _panels_come_back, _a_window_falls_with_weight, _a_balcony_breaks_on_the_second_blow, _she_reaches_every_edge, _a_heavy_strike_turns_a_panel, _a_struck_statue_stuns_her, _the_sweep_throws_statues, _a_flung_statue_keeps_its_circle, _a_lash_keeps_its_pace, _a_skipped_intro_stays_skipped, _a_gondola_falls_on_her, _useful_things_light_up, _venom_can_be_shot, _broken_parts_lose_their_attacks, _stone_snakes_stop_the_hair, _hits_stay_inside_their_warning, _claws_and_snakes_land_on_their_circle, _the_ring_can_be_left, _every_attack_can_be_dodged, _a_still_player_loses, _every_attack_appears, _a_break_during_each_attack_is_safe, _kneel_offers_the_brow, _her_face_stays_on_the_screen, _every_attack_ends_at_the_edges, _the_hero_never_stands_in_the_coil, _her_tail_follows_her_track, _her_tail_strikes_from_where_it_lies, _a_broken_slam_drops_the_tail, _her_tail_stays_supple, _the_slam_finds_a_still_hero, _each_prowl_arrives, _her_eyes_open_before_the_fight, _her_own_gaze_ends_the_fight, _nothing_moves_after_death, _her_last_quarter_makes_her_desperate, _desperate_hits_stay_inside_their_warning, _every_desperate_attack_can_be_dodged, _her_eyes_are_gone_after_the_scene, _the_glare_waits_before_it_turns, _the_glass_answers_the_moving_gaze, _she_tires_in_her_last_quarter, _the_whip_runs_from_her_hips_to_the_tip, _the_sweep_hits_only_where_it_shows, _the_slam_lands_in_its_lane, _the_whip_works_from_every_place, _a_curled_tail_lands_in_its_lane, _her_haste_spares_the_strike, _her_body_carries_its_momentum, _the_whip_stays_whole, _a_prowl_keeps_the_next_warning_in_step, _her_last_stand_stays_clear]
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
	medusa = main.titan
	medusa._last = "roar"
	held = true


func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("  FAIL: " + what)


func _play(frames: int, change := {}, mortal := false) -> void:
	for i in frames:
		var input := Bot.idle()
		input.merge(change, true)
		if held:
			medusa._hair_pause = 1 << 30
			if not medusa._attack.is_valid():
				medusa._pause = 1 << 30
		main.step(input)
		if not mortal:
			main.player.health = 5


func _attacks() -> Dictionary:
	return {
		stare = medusa._stare, fan = medusa._fan, sweep = medusa._sweep, slam = medusa._slam, constrict = medusa._constrict, claw = medusa._claw,
		scream = medusa._scream, lunge = medusa._lunge, roar = medusa._roar, crack = medusa._crack, glare = medusa._glare, pounce = medusa._pounce, despair = medusa._despair, pant = medusa._pant, volley = medusa._volley, lash = medusa._lash, drip = medusa._drip,
	}


func _anger(title: String, fury: bool) -> void:
	medusa._fury = fury
	medusa._enraged = fury
	medusa.health = 900.0 if fury else 1900.0
	if title in LAST:
		medusa.health = 500.0
		medusa._dire = true
		medusa._dread = 1.0


func _force(title: String) -> void:
	medusa._stop()
	medusa._hush()
	if title in HAIR:
		medusa._hair = _attacks()[title]
		medusa._hair_t = 0
	else:
		medusa._attack = _attacks()[title]
		medusa._t = 0


func _over() -> bool:
	return not medusa._attack.is_valid() and not medusa._hair.is_valid()


func _clear_floor() -> void:
	main.arena.panels.map(func(p: Dictionary) -> void: p.node.queue_free())
	main.arena.panels.clear()
	for stone: Node3D in main.hazards.boulders():
		main.hazards.drop([stone])


func _shelter(i: int) -> Vector3:
	var panel: Dictionary = main.arena.panels[i]
	return panel.pos + Build.flat(panel.pos - medusa.eyes()).normalized() * 2.2


func _a_panel_sends_the_gaze_back() -> void:
	for title: String in ["stare", "fan"]:
		_fresh()
		main.player.position = _shelter(0)
		_play(60)
		main.player.position = _shelter(0)
		var health: float = medusa.health
		_force(title)
		for i in 110:
			_play(1, {}, true)
			if medusa.kneel > 0:
				break
		_check(medusa.kneel > 0 and medusa.health < health and main.player.health == 5, "%s behind glass returns to her" % title)
		_check(main.arena.panels.size() == 4 and medusa.snakes().size() == 11 - Medusa.PETRIFIED, "the panel breaks and three snakes are stone, %d panels, %d snakes" % [main.arena.panels.size(), medusa.snakes().size()])


func _a_bare_panel_only_cracks() -> void:
	main.player.position = Vector3(0, 0, 3)
	_play(30)
	var panel: Dictionary = main.arena.panels[0]
	var way := Build.flat(panel.pos - medusa.eyes()).normalized()
	for i in 20:
		medusa._shine(null, Build.flat(medusa.eyes()), way, 1.5, 1.0)
	_check(panel.wear >= 19.0 and medusa.kneel == 0 and panel in main.arena.panels, "a gaze without the hero behind the glass only cracks it")
	for i in 40:
		medusa._shine(null, Build.flat(medusa.eyes()), way, 1.5, 1.0)
	_check(not panel in main.arena.panels and medusa.kneel == 0, "then the glass breaks")


func _the_gaze_turns_the_hero_to_stone() -> void:
	_clear_floor()
	main.player.position = Vector3(0, 0, 8)
	_play(60)
	_force("stare")
	for i in 120:
		_play(1, {}, true)
		if main.player.health < 5:
			break
	var at: Vector3 = main.player.position
	_check(main.player.ills.has("stone") and main.cause == "Petrifying gaze", "the gaze turns her to stone")
	medusa._stop()
	_play(30, {move = Vector2.DOWN})
	_check(Build.flat(main.player.position - at).length() < 3.6, "stone does not walk, %.1f m" % Build.flat(main.player.position - at).length())
	at = main.player.position
	_play(50, {move = Vector2.UP})
	_check(main.player.position.distance_to(at) > 2.0, "then she walks again")


func _panels_come_back() -> void:
	main.player.position = Vector3(0, 0, 4)
	main.arena.clear_glass()
	_check(main.arena.panels.is_empty(), "all glass breaks")
	_play(main.arena.TRICKLE * 3 + 60)
	_check(main.arena.panels.size() >= 3, "new glass comes down, %d" % main.arena.panels.size())


func _a_window_falls_with_weight() -> void:
	for turn in 2:
		_fresh()
		main.player.position = Vector3(0, 0, 8)
		_play(30)
		main.arena.shatter(main.arena.panels[0])
		var home: Vector3 = main.arena.PANELS[0][0]
		if turn == 0:
			main.arena.restock(1)
		else:
			main.arena.restock(1, false)
			main.player.position = home + Vector3(0, 0, 2)
		var panel: Dictionary = main.arena.panels[-1]
		_check(absf(panel.wall.origin.x) > main.street.SIDE - 1.0 and panel.wall.origin.y < main.street.WINDOWS.max() + 0.1, "the mirror starts in the wall of a tower, %s" % panel.wall.origin)
		if turn == 1:
			_play(main.arena.CREAK)
			_check(main.hazards.count("splat") == 0 and main.player.health == 5, "the window creaks before it falls")
		var high: Array[float] = []
		var frames := 0
		while panel.drop > 0 and frames < 200:
			var warned: bool = main.hazards.count("splat") > 0
			_play(1, {}, true)
			main.freeze = 0
			frames += 1
			if panel.drop >= main.arena.SLAMS and panel.drop < main.arena.SLAMS + main.arena.FLIES:
				high.append((panel.node.transform * Vector3(0, main.arena.MIDDLE, 0)).y)
			if main.player.health < 5:
				_check(warned and turn == 1 and main.cause == "Falling window", "the window hurts only below its warning")
				break
		if turn == 1:
			_check(main.player.health < 5, "a window that falls on her hurts")
			continue
		_check(frames < 75 and main.player.health == 5, "the fall takes a second, %d frames" % frames)
		var last := 0.0
		for i in range(1, high.size()):
			var pace := high[i - 1] - high[i]
			_check(pace > last, "it never brakes, %.3f after %.3f" % [pace, last])
			last = pace
		_play(80)
		_check(absf(panel.node.rotation.x) < 0.01 and panel.node.position.distance_to(home) < 0.1, "then it stands still")


func _a_balcony_breaks_on_the_second_blow() -> void:
	for stays: bool in [true, false]:
		_fresh()
		_clear_floor()
		var out := Vector3(38, 0, 5)
		_check(main.outline.size() <= 40 and main.clamp_to_street(out) == out, "the hero can stand on a balcony, %d points" % main.outline.size())
		main.player.position = out
		_play(5)
		main.arena.pound(Vector3(18, 0, 5), Vector3(40, 0, 5))
		_play(120)
		_check(main.clamp_to_street(out) == out and main.arena.balconies.size() == 2, "the first blow only cracks the glass")
		main.arena.pound(Vector3(18, 0, 5), Vector3(40, 0, 5))
		_check(main.hazards.count("splat") == 1, "the second blow warns")
		main.player.health = 5
		for i in main.arena.GIVES + main.arena.THROWN + 20:
			_play(1, {} if stays else {move = Vector2.LEFT}, true)
		_check(main.clamp_to_street(out).distance_to(out) > 6.0 and main.arena.balconies.size() == 1, "then the balcony is gone")
		_check(main.player.health == (4 if stays else 5), "the fall hurts only a hero who stays, %d hearts" % main.player.health)
		_check(main.clamp_to_street(main.player.position).distance_to(main.player.position) < 0.1 and main.player.position.x < 31.0 and main.player.state != main.player.State.DEAD, "she is back on the terrace")
	_fresh()
	_clear_floor()
	main.player.position = Vector3(38, 0, 5)
	main.player.health = 2
	main.arena.pound(Vector3(18, 0, 5), Vector3(40, 0, 5))
	main.arena.pound(Vector3(18, 0, 5), Vector3(40, 0, 5))
	_play(main.arena.GIVES - 2, {}, true)
	main.player.ills = {acid = 200}
	main.player.health = 2
	_play(main.arena.THROWN + 22, {}, true)
	_check(main.player.health >= 1 and main.player.position.x < 31.0, "the fall never kills, %d hearts at %.0f" % [main.player.health, main.player.position.x])
	main.restart(11)
	_check(main.clamp_to_street(Vector3(38, 0, 5)) == Vector3(38, 0, 5), "a new round has both balconies")
	medusa = main.titan
	main.player.position = Vector3(38, 0, 5)
	_play(20)
	var cracked := 0
	for i in 5:
		medusa._attack = medusa._prowl.bind("slam")
		medusa._t = 0
		medusa._plan_route("slam")
		_play(230)
		cracked = maxi(cracked, 2 - main.arena.balconies.size())
		for ledge: Dictionary in main.arena.balconies:
			cracked = maxi(cracked, ledge.hurt)
		main.player.position = Vector3(38, 0, 5)
	_check(cracked > 0, "her slam finds the balcony")


func _she_reaches_every_edge() -> void:
	for spot: Vector3 in [Vector3(-31, 0, -11), Vector3(31, 0, -11), Vector3(-40, 0, 5), Vector3(40, 0, 5), Vector3(0, 0, 26.5), Vector3(-22, 0, 16), Vector3(22, 0, 16)]:
		_fresh()
		main.player.position = spot
		held = false
		medusa._pause = 20
		var first := -1
		for i in 1500:
			main.player.position = spot
			_play(1, {}, true)
			if main.player.health < 5:
				first = i
				break
		_check(first >= 0 and first < 900, "a hero who hides at %s is hit, after %d frames" % [spot, first])


func _a_heavy_strike_turns_a_panel() -> void:
	var panel: Dictionary = main.arena.panels[0]
	var turn: float = panel.turn
	main.player.position = panel.pos + Vector3(0, 0, 2.2)
	main.arena.strike(main._in_reach.bind(main.player.position, Vector3(-1, 0, -1).normalized(), 3.0), Vector3(-1, 0, -1).normalized(), 0.0)
	_check(panel.turn == turn, "a light strike leaves the glass")
	var at: Vector3 = panel.pos
	main.arena.strike(main._in_reach.bind(main.player.position, Vector3(-1, 0, -1).normalized(), 3.0), Vector3(-1, 0, -1).normalized(), 1.0)
	_check(panel.turn != turn and panel.pos.distance_to(at) > 1.0, "a heavy strike turns and shoves it")


func _a_struck_statue_stuns_her() -> void:
	_play(20)
	var stones: Array = main.hazards.boulders()
	_check(stones.size() == 4, "statues stand on the terrace, %d" % stones.size())
	var health: float = medusa.health
	main.hazards.return_boulder(stones[0], 0.0)
	_play(20)
	_check(medusa.health < health and medusa.kneel > 0, "a struck statue flies at her and stuns her")


func _a_flung_statue_keeps_its_circle() -> void:
	_play(20)
	main.arena.fling(main.hazards.boulders()[0], main.player.position)
	_play(6)
	medusa.quench()
	_play(6)
	_check(main.hazards.count("flung") == 1 and main.hazards.count("splat") == 1, "a stun keeps the circle of a statue in the air")


func _a_lash_keeps_its_pace() -> void:
	medusa.health = medusa.MAX_HEALTH * 0.51
	_play(20)
	held = false
	medusa._pause = 1 << 30
	medusa._hair_bag.assign(["lash"])
	medusa._hair_pause = 1
	_play(30)
	_check(medusa._hair.is_valid(), "the lash runs")
	medusa.health = medusa.MAX_HEALTH * 0.4
	var early := 0
	for i in 200:
		var due: bool = medusa._hair.is_valid() and medusa._hair_t < 46
		_play(1, {}, true)
		early += int(due and main.player.health < 5)
		main.player.health = 5
	_check(early == 0, "a lash does not speed up at half health")


func _a_skipped_intro_stays_skipped() -> void:
	medusa.greet()
	_play(20)
	main.curtain()
	medusa._start_kneel(40)
	_play(60)
	medusa._pause = 0
	main.step(Bot.idle())
	_check(not (medusa._attack.is_valid() and medusa._attack.get_method() == "_wake") and medusa._gleam == 1.0, "a stun ends the intro for good")


func _the_sweep_throws_statues() -> void:
	main.player.position = Vector3(0, 0, 5)
	_play(60)
	_force("sweep")
	var flung := 0
	for i in 130:
		_play(1)
		flung = maxi(flung, main.hazards.count("flung"))
	_check(flung > 0, "the tail throws statues")


func _a_gondola_falls_on_her() -> void:
	_play(20)
	var health: float = medusa.health
	var tower: Dictionary = main.arena.towers[0]
	main.bullet_hit(tower.pos + Vector3(4, -2, 6), tower.pos)
	_play(60)
	_check(main.arena.towers.size() == 1 and medusa.kneel > 0 and medusa.health < health - 80.0, "a gondola falls on her")


func _useful_things_light_up() -> void:
	var lit := func(thing: Dictionary) -> bool: return thing.ink.get_shader_parameter("power") == 1.0
	main.player.position = Vector3(0, 0, 3)
	_play(20)
	_check(not (main.arena.panels + main.arena.towers).any(lit), "all lines are dim at rest")
	_play(2, {aim = main.arena.towers[1].pos})
	_check(main.arena.towers.map(lit) == [false, true], "the gondola in her aim lights up")
	main.player.position = _shelter(0)
	_force("stare")
	_play(4)
	_check(lit.call(main.arena.panels[0]) and main.arena.panels.filter(lit).size() == 1, "only the panel before the gaze lights up")


func _venom_can_be_shot() -> void:
	main.player.position = Vector3(0, 0, 14)
	_play(30)
	_force("volley")
	_play(34)
	var before: int = main.hazards.count("venom")
	var drop: Dictionary = main.hazards._items.filter(func(i: Dictionary) -> bool: return i.kind == "venom")[0]
	main.bullet_hit(drop.node.position + Vector3(0, 0, 4), drop.node.position - Vector3(0, 0, 1))
	_check(before > 0 and main.hazards.count("venom") == before - 1, "a shot bursts the venom")
	_force("lunge")
	_play(40)
	medusa._hair = medusa._volley
	medusa._hair_t = 0
	for i in 90:
		main.player.position = Build.flat(medusa.snakes()[6].pos) + Vector3(0, 0, 3)
		_play(1)
		for item: Dictionary in main.hazards._items.filter(func(i: Dictionary) -> bool: return i.kind == "venom" and i.t < 2):
			var far: float = item.node.position.distance_to(main.player.position)
			_check(far > Medusa.VENOM_LEAST - 1.0, "no snake spits at a hero beside its mouth, %.1f m" % far)


func _broken_parts_lose_their_attacks() -> void:
	main.player.position = Vector3(0, 0, 2)
	_play(20)
	_check(medusa._options().size() == 8, "she knows eight attacks, %s" % [medusa._options().keys()])
	medusa.take("crown", 999.0, 0.0, false)
	_check(not medusa._options().has("stare") and not medusa._options().has("fan") and main.broken == 1, "a broken crown ends the gaze")
	medusa.health = Medusa.MAX_HEALTH
	medusa.take("blade", 999.0, 0.0, false)
	_check(not medusa._options().has("sweep") and not medusa._options().has("slam"), "a broken tail blade ends the sweep and the slam")
	medusa.health = Medusa.MAX_HEALTH
	medusa.take("left hand", 999.0, 0.0, false)
	_check(medusa._options().has("claw"), "one hand still strikes")
	medusa.health = Medusa.MAX_HEALTH
	medusa.take("right hand", 999.0, 0.0, false)
	_check(not medusa._options().has("claw"), "without hands no claws")


func _stone_snakes_stop_the_hair() -> void:
	held = false
	medusa._pause = 1 << 30
	medusa._petrify(11)
	medusa._hair_pause = 1
	_play(60)
	_check(medusa.snakes().is_empty() and not medusa._hair.is_valid(), "stone snakes do not attack")


func _hits_stay_inside_their_warning() -> void:
	_check_warnings(["fan", "sweep", "slam", "constrict", "lunge", "scream", "claw", "lash"], [false, true])


func _desperate_hits_stay_inside_their_warning() -> void:
	_check_warnings(["crack", "pounce", "slam", "claw"], [true])


func _check_warnings(titles: Array, moods: Array) -> void:
	for title: String in titles:
		for fury: bool in moods:
			var outside := {}
			var turn := 0
			for x in range(-36, 37, 18):
				for z in range(-11, 23, 6):
					_fresh()
					_clear_floor()
					_anger(title, fury)
					main.player.position = [Vector3(2, 0, 4), Vector3(-38, 0, 5), Vector3(20, 0, 17)][turn % 3]
					turn += 1
					_play(20)
					_force(title)
					_play(2)
					main.player.position = main.keep_inside(Vector3(x, 0, z))
					var warned := -100
					for i in 210:
						for item: Dictionary in main.hazards._items:
							if item.kind in ["warning", "stray"]:
								if item.node.has_meta("swathe"):
									warned = i if item.node.holds(main.player.position) else warned
									continue
								var half: Vector2 = item.node.get_meta("half") + Vector2.ONE * 0.5
								var local: Vector3 = item.node.transform.affine_inverse() * main.player.position
								if absf(local.x) < half.x and absf(local.z) < half.y if item.node.get_meta("lane") else Build.flat(local).length() < half.x:
									warned = i
						_play(1, {}, true)
						if main.player.health < 5 and i - warned > 30 and main.cause != "Shock ring":
							outside[main.cause] = outside.get(main.cause, 0) + 1
						main.player.health = 5
			_check(outside.is_empty(), "%s%s hits only where it warns, outside: %s" % [title, " (fury)" if fury else "", outside])


func _claws_and_snakes_land_on_their_circle() -> void:
	for fury: bool in [false, true]:
		for x: float in [-9.0, 0.0, 9.0]:
			_fresh()
			_clear_floor()
			medusa._fury = fury
			main.player.position = Vector3(x, 0, 1)
			_play(80)
			main.player.position = Vector3(x, 0, 1)
			_force("claw")
			_play(37 if fury else 45)
			var hand: RefCounted = medusa._paws[0]
			var off := Build.flat(hand.palm() - medusa._aims[0]).length()
			_check(off < 1.6, "the claw lands on its circle at %.0f, %.1f m off" % [x, off])
			_fresh()
			_play(40)
			_force("lash")
			_play(47)
			_check(Build.flat(medusa._team[0].pos - medusa._spots[0]).length() < 0.8, "the snake lands on its circle")


func _the_ring_can_be_left() -> void:
	var free := 0
	for turn in 8:
		_fresh()
		_clear_floor()
		main.player.position = Vector3(3, 0, 7)
		_play(40)
		main.player.health = 5
		_force("constrict")
		var way := Vector2.from_angle(turn * PI / 4.0)
		var hurt := false
		for i in 130:
			_play(1, {move = way, roll = i % 30 == 25}, true)
			hurt = hurt or main.player.health < 5
			main.player.health = 5
		free += int(not hurt)
	_check(free >= 3, "a hero who rolls leaves the ring, %d of 8 ways" % free)


func _dodge(title: String, fury: bool, way: Vector2, lead: int, zigzag := false) -> int:
	_fresh()
	_clear_floor()
	_anger(title, fury)
	main.player.position = Vector3(0, 0, 1.5 if title == "claw" else 7.0)
	_play(60)
	main.player.health = 5
	_force(title)
	var hits := 0
	for i in 300:
		var me: Vector3 = main.player.position
		var now := false
		for item: Dictionary in main.hazards._items:
			var at: Vector3 = me - item.node.position
			if item.kind == "ring" and item.node.visible:
				now = now or absf(Build.flat(at).length() - item.node.get_meta("radius")) < 1.6
			elif item.kind == "venom":
				now = now or at.length() < 3.6
			elif item.kind == "pool" and Build.flat(at).length() < Medusa.VENOM_WIDE + 1.0 and lead > 0:
				way = Vector2(at.x, at.z).normalized()
			elif item.kind == "gaze" and item.node.has_meta("line"):
				var line: Array = item.node.get_meta("line")
				var off := Build.flat(me - Geometry3D.get_closest_point_to_segment(me, line[0], line[1]))
				if off.length() < 2.0 + lead * 0.05 and main.player.state != main.player.State.ROLL and lead > 0:
					now = true
					if title in ["stare", "glare"]:
						way = -Vector2(off.x, off.z).normalized()
			elif item.node.has_meta("half") and not item.node.has_meta("swathe") and item.kind in ["warning", "stray", "splat"]:
				var half: Vector2 = item.node.get_meta("half")
				var local: Vector3 = item.node.transform.affine_inverse() * me
				var inside := absf(local.x) < half.x + 0.4 and absf(local.z) < half.y + 0.4
				now = now or inside and item.node.get_meta("paint").get_shader_parameter("fill") > 1.0 - lead * 0.01
		if title == "sweep":
			for k in range(1, 8):
				now = now or Build.flat(me - Geometry3D.get_closest_point_to_segment(me, medusa._rig.tail.joints[k], medusa._rig.tail.joints[k + 1])).length() < 4.0 - lead * 0.03
		_play(1, {move = way, roll = now and lead > 0}, true)
		if zigzag and main.player.state == main.player.State.ROLL and main.player._t == 1:
			way = -way
		hits += 5 - main.player.health
		main.player.health = 5
	return hits


func _every_attack_can_be_dodged() -> void:
	_check_dodges(["stare", "fan", "sweep", "slam", "constrict", "claw", "scream", "lunge", "volley", "lash", "drip"], [false, true])


func _every_desperate_attack_can_be_dodged() -> void:
	_check_dodges(LAST, [true])


func _check_dodges(titles: Array, moods: Array) -> void:
	for fury: bool in moods:
		for title: String in titles:
			_check(_dodge(title, fury, Vector2.ZERO, 0) > 0, "%s hits a hero who stands still" % title)
			var least := 99
			for lead: int in [12, 20, 30]:
				for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
					for zigzag: bool in [false, true]:
						if least > 0:
							least = mini(least, _dodge(title, fury, way, lead, zigzag))
			_check(least == 0, "%s%s can be dodged with rolls, best try took %d hits" % [title, " (fury)" if fury else "", least])


func _a_still_player_loses() -> void:
	held = false
	medusa._pause = 0
	for i in 4000:
		if main.phase == main.Phase.LOST:
			break
		_play(1, {}, true)
	_check(main.phase == main.Phase.LOST and main.cause != "", "a still player loses to a named hit")
	print("  still player lasted %.1f s, last hit: %s" % [main.frame / 60.0, main.cause])
	_play(31, {}, true)
	_play(1, {roll = true}, true)
	_check(main.phase == main.Phase.FIGHT and main.stage.title == "Medusa" and main.titan.snakes().size() == 11, "Space retries the same titan")


func _every_attack_appears() -> void:
	held = false
	var seen := {}
	medusa._pause = 0
	for i in 6000:
		main.player.position = Vector3(6.0 * sin(i * 0.01), 0, 2.0)
		_play(1)
		medusa.health = Medusa.MAX_HEALTH
		for title: Callable in [medusa._attack, medusa._hair]:
			if title.is_valid():
				seen[title.get_method()] = true
	_check(seen.size() >= 11, "each attack appears within 100 seconds, %s" % [seen.keys()])
	var tail := 0
	var all := 0
	var bot := Bot.new()
	_fresh()
	held = false
	var last := ""
	for i in 7200:
		main.step(bot.think(main))
		main.player.health = 5
		medusa.health = Medusa.MAX_HEALTH
		medusa.blade_health = 300.0
		var now: String = medusa._attack.get_method() if medusa._attack.is_valid() else ""
		if now != last and now not in ["", "_prowl"]:
			all += 1
			tail += int(now in ["_sweep", "_slam"])
		last = now
	_check(tail > all * 0.15, "her tail does its share, %d of %d attacks" % [tail, all])


func _her_face_stays_on_the_screen() -> void:
	var worst := 0.0
	var where := ""
	for title: String in _attacks():
		_fresh()
		main._camera.title = 0.0
		main.player.position = Vector3(0, 0, 5)
		_play(90)
		_force(title)
		for i in 60:
			_play(1)
			var seen: Vector3 = main._camera.transform.affine_inverse() * medusa.eyes()
			var high := seen.y / (-seen.z * tan(deg_to_rad(main._camera.fov * 0.5)))
			if high > worst:
				worst = high
				where = title
	_check(worst < 0.88, "her eyes stay on the screen, highest %.2f in %s" % [worst, where])


func _kneel_offers_the_brow() -> void:
	_play(30)
	medusa.take("body", 0.0, 200.0, false)
	_play(70)
	var spot: Dictionary = medusa.targets().filter(func(t: Dictionary) -> bool: return t.part == "plug")[0]
	_check(spot.pos.y - spot.radius < 2.0, "her brow lies in reach, %.1f m high" % spot.pos.y)
	main.player.health = 2
	var health: float = medusa.health
	medusa.take("plug", 40.0, 0.0, true)
	_check(main.player.health == 3 and medusa.health <= health - 119.0, "a finisher heals and hits three times as hard")
	_play(Medusa.RISE_FRAMES + 40)
	_check(medusa.kneel == 0, "then she rises")


func _a_break_during_each_attack_is_safe() -> void:
	for title: String in _attacks():
		for part: String in ["crown", "blade", "right hand", "hair", "body"]:
			for moment: int in [5, 40, 62, 90]:
				_fresh()
				main.player.position = Vector3(2, 0, 2)
				_play(20)
				_force(title)
				_play(moment)
				medusa.take(part, 1.0 if part == "body" else 700.0, 200.0 if part == "body" else 0.0, false)
				for i in 700:
					_play(1)
					if _over() and medusa.kneel == 0:
						break
				_check(_over() and medusa._rig.tail.joints[0].is_finite() and main.hazards.count("gaze") + main.hazards.count("warning") == 0, "a broken %s in frame %d of %s ends cleanly" % [part, moment, title])


func _every_attack_ends_at_the_edges() -> void:
	for fury: bool in [false, true]:
		for spot: Vector3 in [Vector3(-32, 0, -12), Vector3(32, 0, -12), Vector3(-41, 0, 5), Vector3(41, 0, 5), Vector3(0, 0, 27)]:
			for title: String in _attacks():
				_fresh()
				medusa._fury = fury
				medusa._enraged = fury
				main.player.position = spot
				_play(20)
				_force(title)
				var lost := 0.0
				for i in 460:
					_play(1)
					lost = maxf(lost, absf(medusa._rig.head.origin.x))
					if _over():
						break
				_check(_over(), "%s ends at %s" % [title, spot])
				_check(lost < main.street.SIDE - 3.0, "%s at %s keeps her head between the towers, %.1f" % [title, spot, lost])


func _the_hero_never_stands_in_the_coil() -> void:
	held = false
	var inside := 0
	for number in 4:
		main.restart(number + 1)
		medusa = main.titan
		var bot := Bot.new()
		bot.rng.seed = number
		for i in 1800:
			main.step(bot.think(main))
			main.player.health = 5
			inside += int(main.freeze == 0 and Build.flat(main.player.position - medusa.center()).length() < 1.8 and medusa.health > 0.0)
	_check(inside < 20, "the hero stays out of her coil, %d frames inside" % inside)


func _her_tail_follows_her_track() -> void:
	_play(30)
	medusa._attack = medusa._prowl.bind("fan")
	medusa._t = 0
	medusa._goal = Vector3(14, 0, -7)
	var track: Array[Vector3] = []
	for i in 60:
		_play(1)
		track.append(Build.flat(medusa.center()))
	var start: Vector3 = track[0]
	_check(start.distance_to(track[-1]) > 9.0, "she slithers through the arena, %.1f m" % start.distance_to(track[-1]))
	var off := 0.0
	for link in range(1, 5):
		var joint := Build.flat(medusa._tail_at(link))
		off = maxf(off, track.map(func(spot: Vector3) -> float: return spot.distance_to(joint)).min())
	_check(off < 1.3, "each part of the tail goes where her hips went, %.1f m off" % off)


func _trail_her_tail() -> void:
	_fresh()
	_clear_floor()
	for goal: Vector3 in [Vector3(13, 0, -6), Vector3(-5, 0, -8)]:
		medusa._attack = medusa._prowl.bind("scream")
		medusa._t = 0
		medusa._goal = goal
		medusa._landed = 0
		_play(70)
		medusa._stop()
	_play(20)
	main.player.position = Vector3(-2, 0, 8)


func _a_broken_slam_drops_the_tail() -> void:
	_trail_her_tail()
	_force("slam")
	_play(50)
	medusa._start_kneel(100)
	var was: PackedVector3Array = medusa._rig.tail.joints
	var fastest := 0.0
	for i in 60:
		_play(1)
		var now: PackedVector3Array = medusa._rig.tail.joints
		for k in now.size():
			fastest = maxf(fastest, now[k].distance_to(was[k]))
		was = now
	_check(fastest < 6.0, "a raised tail falls and does not flip, %.2f m in a frame" % fastest)


func _her_tail_strikes_from_where_it_lies() -> void:
	for title: String in ["sweep", "slam", "constrict", "fury sweep", "fury slam"]:
		_trail_her_tail()
		medusa._fury = title.begins_with("fury")
		medusa._enraged = medusa._fury
		title = title.trim_prefix("fury ")
		_force(title)
		_play(1)
		var pivot: int = medusa._pivot
		var root: PackedVector3Array = medusa._rig.tail.joints.slice(Medusa.LINKS - pivot)
		var was: PackedVector3Array = medusa._rig.tail.joints
		var fastest := 0.0
		var after := 0.0
		var drift := 0.0
		var whirl := 0.0
		for i in 400:
			var busy: bool = medusa._attack.is_valid()
			var swing: float = medusa._swing
			_play(1)
			if busy and title == "slam" and i > 0:
				whirl = maxf(whirl, absf(medusa._swing - swing))
			var now: PackedVector3Array = medusa._rig.tail.joints
			for k in now.size():
				fastest = maxf(fastest, now[k].distance_to(was[k]))
				if not busy:
					after = maxf(after, Build.flat(now[k] - was[k]).length())
			if medusa._attack.is_valid():
				for k in root.size():
					drift = maxf(drift, Build.flat(root[k] - now[Medusa.LINKS - pivot + k]).length())
			was = now
		var leap := 0.0
		for goal: Vector3 in [Vector3(12, 0, -7), Vector3(-10, 0, -6)]:
			medusa._attack = medusa._prowl.bind("scream")
			medusa._t = 0
			medusa._goal = goal
			medusa._landed = 0
			for i in 70:
				_play(1)
				var now: PackedVector3Array = medusa._rig.tail.joints
				for k in now.size():
					leap = maxf(leap, now[k].distance_to(was[k]))
				was = now
			medusa._stop()
		_check(leap < 1.5, "%s: the tail does not jump when she slithers away, %.2f m in a frame" % [title, leap])
		_check(not medusa._attack.is_valid(), "%s ends" % title)
		_check(whirl < 3.5, "%s: the tail does not turn a full circle to its second strike, %.1f rad" % [title, whirl])
		_check(drift < 1.2, "%s: the tail below the striking part stays where it lies, %.2f m" % [title, drift])
		_check(fastest < {sweep = 8.5, slam = 9.0, constrict = 3.2}[title], "%s: no part of the tail jumps, %.2f m in a frame" % [title, fastest])
		_check(after < 0.3, "%s: the tail stays where the strike left it, %.2f m in a frame" % [title, after])


func _each_prowl_arrives() -> void:
	held = false
	medusa._hair_pause = 1 << 30
	var worst := 0.0
	var late := 0
	for i in 20:
		main.player.position = Vector3([-20, 0, 20, 8][i % 4], 0, 10)
		medusa._attack = medusa._prowl.bind("scream")
		medusa._t = 0
		medusa._plan_route("scream")
		var was: PackedVector3Array = medusa._rig.tail.joints
		for k in 150:
			_play(1)
			for j in was.size():
				worst = maxf(worst, was[j].distance_to(medusa._rig.tail.joints[j]))
			was = medusa._rig.tail.joints
			if not (medusa._attack.is_valid() and medusa._attack.get_method() == "_prowl"):
				break
		late += int(medusa._landed > Medusa.PROWL_MOST)
		medusa._attack = medusa._lunge if i % 3 == 0 else Callable()
		medusa._t = 0
		_play(90 if i % 3 == 0 else 5)
	_check(late == 0, "she reaches her place, %d of 20 were late" % late)
	_check(worst < 2.5, "her tail never jumps, %.1f m in a frame" % worst)


func _her_eyes_open_before_the_fight() -> void:
	main.travel(main.stage_of("medusa"))
	main.phase = main.Phase.START
	main.player.position = Vector3(0, 0, 8)
	held = false
	medusa = main.titan
	_play(1, {roll = true}, true)
	_play(40, {move = Vector2.RIGHT}, true)
	_check(main.player.position.distance_to(Vector3(0, 0, 8)) < 0.1 and main._camera.shot.is_valid() and medusa._gleam < 0.1, "the hero waits while her eyes are closed")
	var frames := 41
	for i in 500:
		if not main._camera.shot.is_valid():
			break
		_play(1, {}, true)
		frames += 1
	_check(frames > 240 and frames < 420, "the scene takes four to seven seconds, %d frames" % frames)
	_check(not main._camera.shot.is_valid() and main.player.health == 5 and medusa._gleam == 1.0, "then her eyes open and the fight starts")
	main.travel(main.stage_of("medusa"))
	main.titan.greet()
	medusa = main.titan
	_play(20, {}, true)
	_play(1, {roll = true}, true)
	_play(60, {}, true)
	_check(not main._camera.shot.is_valid(), "Space skips the scene")
	for moment: int in [2, 60, 112, 150, 200, 260, 300]:
		main.travel(main.stage_of("medusa"))
		main.phase = main.Phase.START
		main.player.position = Vector3(0, 0, 8)
		medusa = main.titan
		held = false
		_play(30, {}, true)
		_check(medusa._idol != null and absf(medusa._rig.facing) > 1.0, "she turns her back on the title screen")
		_play(1, {roll = true}, true)
		_play(moment, {}, true)
		_play(1, {roll = true}, true)
		medusa._hair_pause = 1 << 30
		for i in 90:
			if not medusa._attack.is_valid() and not medusa._greeting:
				medusa._pause = 1 << 30
			_play(1, {}, true)
		_check(medusa._idol == null and absf(medusa._rig.facing) < 0.01 and medusa._gleam == 1.0 and not medusa._greeting and not main._camera.shot.is_valid() and main.player.health == 5, "a skip in frame %d leaves a clean fight, %s" % [moment, [medusa._idol, medusa._rig.facing, medusa._gleam, medusa._greeting]])
		_check(medusa._rig.hands.all(func(hand: RefCounted) -> bool: return hand.hook < 0.05) and main.arena.panels[0].paint.get_shader_parameter("silver") != 1.0, "her hand and the mirror are free again")


func _her_own_gaze_ends_the_fight() -> void:
	medusa.take("body", 99999.0, 0.0, false)
	_play(260, {melee_held = true, shoot_held = true})
	_check(main.phase == main.Phase.FIGHT and medusa.doomed(), "she waits for the last gaze")
	_play(1, {melee = true})
	_play(60)
	_check(not medusa.doomed() and medusa.targets().is_empty(), "one press sends her gaze back")
	_play(Medusa.FALL_FRAMES + 80)
	_check(main.phase == main.Phase.WON and medusa._stone == 1.0, "then she is stone")


func _limbs() -> Array:
	var list := [main.player.position, medusa._rig.chest.origin, medusa._rig.head.origin]
	list.append_array(medusa._rig.tail.joints)
	for hand: RefCounted in medusa._rig.hands:
		list.append(hand.pos)
	for asp: Node3D in medusa._rig.asps:
		list.append(asp.pos)
	return list


func _nothing_moves_after_death() -> void:
	for spot: Vector3 in [Vector3(0, 0, 8), Vector3(-40, 0, 5), Vector3(20, 0, 18)]:
		var ends: Array[Array] = []
		for skip: bool in [false, true]:
			_fresh()
			main.player.position = spot
			_play(200)
			medusa.take("body", 99999.0, 0.0, false)
			_play(260)
			_play(1, {melee = true})
			_play(200)
			if skip:
				_play(1, {roll = true})
				_check(main.phase == main.Phase.WON and medusa.fallen < Medusa.FALL_FRAMES, "Space shows the result at once")
			_play(Medusa.FALL_FRAMES + 40)
			var still := _limbs()
			_play(60)
			var moved := 0.0
			for i in still.size():
				moved = maxf(moved, still[i].distance_to(_limbs()[i]))
			_check(moved < 0.01, "nothing moves after death, %.2f m" % moved)
			ends.append(still)
		var gap := 0.0
		for i in ends[0].size():
			gap = maxf(gap, ends[0][i].distance_to(ends[1][i]))
		_check(gap < 0.5, "a skipped death ends in the same pose, %.2f m" % gap)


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
		print("  bot skill %.1f: won in %d s, hits taken %d" % [run[0], main.frame / 60, hits])
		_check(main.phase == main.Phase.WON, "a bot finishes the fight")


func _her_tail_stays_supple() -> void:
	for title: String in ["sweep", "slam", "constrict"]:
		_trail_her_tail()
		_force(title)
		var stiff := 0
		var most := 0
		while medusa._attack.is_valid():
			_play(1)
			var joints: PackedVector3Array = medusa._rig.tail.joints
			var bend := 0.0
			for k in range(1, Medusa.LINKS - medusa._pivot - 1):
				bend += rad_to_deg((joints[k] - joints[k + 1]).angle_to(joints[k - 1] - joints[k]))
			stiff = stiff + 1 if bend < 25.0 else 0
			most = maxi(most, stiff)
		_check(most < 12, "%s: the tail never stands straight as a pole, %d frames in a row" % [title, most])


func _a_curled_tail_lands_in_its_lane() -> void:
	var tries := 0
	for bend: float in [-1.3, -1.0, -0.7, 0.7, 1.0, 1.3]:
		for aside: float in [-1.7, -1.1, -0.5, 0.5, 1.1, 1.7]:
			_fresh()
			_clear_floor()
			_play(20)
			var spot := Build.flat(medusa._rig.root())
			var yaw := PI
			var line := PackedVector3Array([spot])
			for i in Medusa.LINKS:
				yaw += bend if i in range(9, 12) else 0.1 * signf(bend)
				spot += Vector3(sin(yaw), 0, cos(yaw)) * Medusa.LINK
				line.append(spot)
			line.reverse()
			medusa._slither.begin(line, medusa._slither.pitches)
			_play(1)
			var lies: float = medusa._rig.yaws[Medusa.ARM_FROM] + aside
			main.player.position = main.clamp_to_street(Build.flat(medusa._tail_at(Medusa.ARM_FROM)) + Vector3(sin(lies), 0, cos(lies)) * 20.0)
			_play(1)
			if medusa._arm_for(main.player.position) < 0:
				continue
			tries += 1
			_force("slam")
			while medusa._t < 59:
				_play(1)
			var off := Build.flat(medusa._tail_at(Medusa.LINKS)).distance_to(medusa._aims[1].move_toward(medusa._aims[0], 1.5))
			_check(off < 1.0, "a tail with a curl of %.1f strikes %.1f rad aside at the end of its lane, %.1f m off" % [bend, aside, off])
	_check(tries > 5, "a curled tail still strikes, %d times" % tries)


func _the_slam_finds_a_still_hero() -> void:
	var tries := 0
	var hits := 0
	for x in range(-12, 13, 6):
		for z: float in [2.0, 7.0, 12.0]:
			_trail_her_tail()
			main.player.position = Vector3(x, 0, z)
			_play(2)
			if medusa._arm_for(main.player.position) < 0:
				continue
			tries += 1
			_force("slam")
			for i in 90:
				_play(1, {}, true)
				if main.player.health < 5:
					break
			if main.player.health < 5:
				_check(medusa._tail_at(Medusa.LINKS).y < 1.5, "the tail is on the ground when it hits, tip %.1f m up" % medusa._tail_at(Medusa.LINKS).y)
			hits += int(main.player.health < 5)
			main.player.health = 5
	_check(tries > 5 and hits >= tries * 0.8, "the slam hits a hero who stands still, %d of %d" % [hits, tries])


func _her_last_quarter_makes_her_desperate() -> void:
	held = false
	medusa._pause = 1
	medusa.health = medusa.MAX_HEALTH * 0.24
	_play(20)
	_check(medusa._attack.is_valid() and medusa._attack.get_method() == "_despair" and main._camera.shot.is_valid(), "a quarter of her health starts the last stand")
	_check(main.hazards.count("warning") == 0, "nothing threatens the hero in the scene")
	var health: float = medusa.health
	medusa.take("body", 9999.0, 200.0, true)
	medusa.graze(1.0)
	medusa.quench()
	medusa.reflected(medusa.eyes())
	_check(medusa.health == health and medusa.kneel == 0 and medusa.snakes().size() == 11 and medusa._doing(["_despair"]), "nothing breaks the scene")
	for i in 400:
		if medusa._last != "despair":
			break
		_play(1, {}, true)
	_check(medusa._dire and medusa._dread > 0.9 and main.player.health == 5 and not main._camera.shot.is_valid(), "then she is desperate and the fight goes on, %s" % [[medusa._dire, medusa._dread, main.player.health, main._camera.shot.is_valid()]])
	_check(medusa._last == "crack", "her first attack is always the tail crack, %s" % medusa._last)
	var seen := {}
	for i in 5400:
		main.player.position = Vector3(6.0 * sin(i * 0.01), 0, 3.0)
		_play(1)
		medusa.health = 500.0
		if medusa._attack.is_valid():
			seen[medusa._attack.get_method()] = true
	_check(["_crack", "_glare", "_pounce", "_pant"].all(func(title: String) -> bool: return seen.has(title)), "each desperate attack appears, %s" % [seen.keys()])
	_fresh()
	held = false
	medusa._pause = 1
	medusa.health = 500.0
	medusa.blade_health = 0.0
	medusa.crown_health = 0.0
	for i in 400:
		_play(1)
		if medusa._dire and medusa._last != "despair":
			break
	_check(medusa._last == "pounce", "without tail blade and crown she pounces first, %s" % medusa._last)


func _her_eyes_are_gone_after_the_scene() -> void:
	var ball: Node3D = medusa._rig._skull.get_node("HeadEyes")
	var pits: Node3D = medusa._rig._wounds[1]
	_play(20)
	_check(ball.visible and not pits.visible, "she has eyes before the last stand")
	held = false
	medusa._pause = 1
	medusa.health = medusa.MAX_HEALTH * 0.24
	var nearest := {}
	while not medusa._dire:
		_play(1)
		if medusa._t > 40 and medusa._t < Medusa.RIP:
			for hand: RefCounted in medusa._rig.hands:
				var bones: Dictionary = hand.bones(medusa._rig.chest)
				var eye: Vector3 = medusa._rig.face(Vector3(0.66 * hand.side, 1.98, 1.6))
				for i in 4:
					var tip: Vector3 = bones["tip%d" % i] * (Vector3(7.8, 3.1, 2.0) * Vector3(hand.side, 1, 1) + Vector3(0.3 * (i - 1.5) * hand.side, 0, 3.6))
					nearest[hand.side] = minf(nearest.get(hand.side, INF), tip.distance_to(eye))
					var own: Vector3 = medusa._rig.head.affine_inverse() * tip / medusa._rig.HEAD
					_check(((own - Vector3(0, 2.2, 0.2)) / Vector3(1.4, 1.6, 1.4)).length() > 0.75, "no finger goes through her skull, frame %d, %s" % [medusa._t, own])
				_check(hand.pos.y > hand.shoulder(medusa._rig.chest).y - 1.5 and (medusa._rig.chest.affine_inverse() * hand.limb.lower.transform.origin).x * hand.side > 3.6, "her elbow is out and her wrist is high in frame %d" % medusa._t)
	_check(nearest.values().max() < 1.1, "both hands reach the eyes, %s" % nearest)
	_check(not ball.visible and pits.visible, "her eyes are gone")
	medusa._stop()
	_play(200)
	_check(not ball.visible and pits.visible, "they stay gone in the fight")
	medusa.take("body", 99999.0, 0.0, false)
	_play(300)
	_check(not ball.visible and pits.visible, "and in the death")


func _the_glare_waits_before_it_turns() -> void:
	_anger("glare", true)
	main.player.position = Vector3(12, 0, 8)
	_play(30)
	_force("glare")
	var ways: Array[Vector3] = []
	for i in 140:
		_play(1)
		if not medusa._beams.is_empty() and is_instance_valid(medusa._beams[0]) and medusa._beams[0].has_meta("line"):
			ways.append(medusa._aims[0])
	_check(ways.size() > 60 and ways[0].angle_to(ways[12]) < 0.001, "the beam holds its lane for the first 12 frames")
	_check(ways[0].angle_to(ways[60]) > 0.2, "then it turns to the hero")


func _the_glass_answers_the_moving_gaze() -> void:
	_anger("glare", true)
	var health: float = medusa.health
	_play(30)
	_force("glare")
	for i in 200:
		var panel: Dictionary = main.arena.panels.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return a if a.pos.distance_to(main.player.position) < b.pos.distance_to(main.player.position) else b)
		main.player.position = panel.pos + Build.flat(panel.pos - medusa.eyes()).normalized() * 2.2
		_play(1, {}, true)
		if medusa.kneel > 0:
			break
	_check(medusa.kneel > Medusa.REEL_FRAMES and medusa.health <= health - 180.0, "glass returns the moving gaze and it costs her more, %d frames, %.0f" % [medusa.kneel, health - medusa.health])


func _she_tires_in_her_last_quarter() -> void:
	_anger("crack", true)
	_force("pant")
	_play(60)
	var spot: Dictionary = medusa.targets().filter(func(t: Dictionary) -> bool: return t.part == "crown")[0]
	_check(spot.pos.y - spot.radius < 2.6, "a tired Medusa lowers her brow, %.1f m high" % spot.pos.y)


func _the_whip_runs_from_her_hips_to_the_tip() -> void:
	for title: String in ["sweep", "slam", "crack"]:
		_trail_her_tail()
		_anger(title, title == "crack")
		var plan: Dictionary = Medusa.SWEEP_CAST if title == "sweep" else Medusa.SLAM_CAST
		_force(title)
		var start: int = {sweep = 62, slam = 39, crack = 37}[title]
		while medusa._t < start - 12:
			_play(1)
		var peaks := {}
		var chest := Vector2.ZERO
		var facing: Vector3 = medusa._rig.chest.basis.z
		var was: PackedVector3Array = medusa._rig.tail.joints
		var curled := 0.0
		var i := -12
		while i < plan.time:
			_play(1)
			i = medusa._t - 1 - start
			main.freeze = 0
			var turn := facing.angle_to(medusa._rig.chest.basis.z)
			facing = medusa._rig.chest.basis.z
			if turn > chest.x:
				chest = Vector2(turn, i)
			var now: PackedVector3Array = medusa._rig.tail.joints
			for link in range(medusa._pivot + 1, Medusa.LINKS + 1):
				var pace := now[Medusa.LINKS - link].distance_to(was[Medusa.LINKS - link])
				if i >= 0 and pace > peaks.get(link, Vector2.ZERO).x:
					peaks[link] = Vector2(pace, i)
			if i > plan.time * 0.6 and i < plan.time - 3:
				curled = maxf(curled, (now[0] - now[2]).angle_to(now[Medusa.LINKS - medusa._pivot - 4] - now[Medusa.LINKS - medusa._pivot - 2]))
			was = now
		var root: int = medusa._pivot + 2
		for link in range(root - 1, Medusa.LINKS + 1):
			if link > root:
				_check(peaks[link].x > peaks[link - 1].x * 0.95 and peaks[link].y >= peaks[link - 1].y - 1, "%s: link %d is faster and later than the link before it, %s after %s" % [title, link, peaks[link], peaks[link - 1]])
		_check(chest.y < peaks[root].y - 5, "%s: her chest turns before the tail moves, frames %d and %d" % [title, chest.y, peaks[root].y])
		_check(peaks[Medusa.LINKS].x > peaks[root].x * 3.0 and peaks[Medusa.LINKS].y >= plan.time - 4, "%s: the tip cracks last and three times as fast, %s and %s" % [title, peaks[Medusa.LINKS], peaks[root]])
		_check(curled > 1.3, "%s: the tip is curled on its way, %.1f rad" % [title, curled])


func _the_sweep_hits_only_where_it_shows() -> void:
	var hits := 0
	for x in range(-14, 11, 4):
		for z in range(0, 17, 4):
			_trail_her_tail()
			_force("sweep")
			_play(61)
			var marks: Array = medusa._marks + [medusa._ribbon]
			main.player.position = Vector3(x, 0, z)
			for i in Medusa.SWEEP_CAST.time + Medusa.AFTER:
				main.freeze = 0
				_play(1, {}, true)
				if not marks.all(func(mark: Variant) -> bool: return is_instance_valid(mark)):
					break
				for link in range(medusa._pivot, Medusa.LINKS + 1):
					_check(marks[1].holds(medusa._tail_at(link)) and marks[0].holds(medusa._tail_at(link)), "the ribbon lies below link %d in frame %d" % [link, i])
				if main.player.health < 5:
					hits += 1
					var at: Vector3 = main.player.position
					_check(marks[0].holds(at) and marks[1].holds(at), "the sweep hits at %s only where it shows, %s" % [at, [main.cause, marks[0].holds(at), marks[1].holds(at), i]])
					break
			main.player.health = 5
	_check(hits > 8, "the sweep hits, %d of 35 places" % hits)


func _the_slam_lands_in_its_lane() -> void:
	for x: float in [-10.0, -2.0, 6.0]:
		_trail_her_tail()
		main.player.position = Vector3(x, 0, 8)
		_play(2)
		_force("slam")
		_play(59)
		var lane: Array[Vector3] = medusa._aims
		for link in range(medusa._pivot + Medusa.BEND, Medusa.LINKS + 1):
			var joint: Vector3 = medusa._tail_at(link)
			var off := Build.flat(joint).distance_to(Geometry3D.get_closest_point_to_segment(Build.flat(joint), lane[0], lane[1]))
			_check(off < 0.6 and joint.y < 2.0, "link %d lies in the lane on the hit, %.1f m off, %.1f m up" % [link, off, joint.y])


func _the_whip_works_from_every_place() -> void:
	var hits := {}
	for number in 200:
		_fresh()
		var dice := RandomNumberGenerator.new()
		dice.seed = number
		var where: String = ["anywhere", "tower", "balcony", "tower", "balcony"][number % 5]
		var side := 1.0 if number % 2 else -1.0
		for k in 2:
			medusa._attack = medusa._prowl.bind("glare")
			medusa._t = 0
			medusa._goal = Vector3(dice.randf_range(-17, 17) if where == "anywhere" else side * [4.0, 15.0][k] + dice.randf_range(-3, 3), 0, dice.randf_range(-9, 6))
			medusa._landed = 0
			_play(60)
			medusa._stop()
		var spot: Vector3 = {
			anywhere = Vector3(dice.randf_range(-40, 40), 0, dice.randf_range(-12, 27)), tower = Vector3(side * dice.randf_range(20, 31), 0, dice.randf_range(-12, -2)),
			balcony = Vector3(side * dice.randf_range(26, 40), 0, dice.randf_range(-1, 11)),
		}[where]
		main.player.position = main.clamp_to_street(spot)
		_play(2)
		if medusa._arm_for(main.player.position) < 0:
			continue
		var title: String = ["slam", "crack", "sweep"][number % 3]
		_anger(title, title == "crack" or number % 4 == 0)
		_force(title)
		var way := Vector2.from_angle(dice.randf() * TAU) if number % 7 else Vector2.ZERO
		var most := 0.0
		var place := "%s from place %d (%s)" % [title, number, where]
		while medusa._attack.is_valid():
			var struck: bool = medusa._striking
			var was: PackedVector3Array = medusa._rig.tail.joints
			_play(1, {move = way})
			var now: PackedVector3Array = medusa._rig.tail.joints
			for k in now.size():
				most = maxf(most, now[k].distance_to(was[k]) * (0.5 if medusa.hasty() else 1.0))
			if struck and not medusa._striking and medusa._attack.is_valid():
				hits[where + str(side)] = hits.get(where + str(side), 0) + 1
				if title != "sweep":
					var off := Build.flat(was[0]).distance_to(medusa._aims[1].move_toward(medusa._aims[0], 1.5))
					_check(was[0].y < 0.6 and off < 1.0, "%s: the tip is on the ground at the end of its lane when it hits, %.1f m up, %.1f m off" % [place, was[0].y, off])
		_check(most < 12.0, "%s: the tail does not jump, %.1f m in a frame" % [place, most])
	_check(hits.size() == 6, "she strikes at both towers and both balconies, %s" % hits)


func _her_haste_spares_the_strike() -> void:
	for start in Medusa.HASTE:
		_fresh()
		_anger("crack", true)
		_clear_floor()
		_play(30 + start)
		_force("crack")
		var high := 0.0
		var hits := 0
		var hasty := 0
		var tip := 0.0
		for i in 200:
			var down: bool = medusa._striking
			_play(1)
			hasty += int(medusa.hasty())
			if medusa._striking:
				tip = medusa._tail_at(Medusa.LINKS).y
			elif down:
				hits += 1
				high = maxf(high, tip)
			if not medusa._attack.is_valid():
				break
		_check(hits == 3 and high < 1.0 and hasty > 5, "the tip is on the ground in each hit, %d hits, %.1f m high, %d double steps" % [hits, high, hasty])
	_force("crack")
	while not medusa.hasty():
		_play(1)
	medusa._start_kneel(60)
	_play(20)
	_check(not medusa.hasty(), "a kneel ends her haste")


func _her_body_carries_its_momentum() -> void:
	_play(60)
	_force("lunge")
	var most := 0.0
	var end := 0.0
	var last: float = medusa.center().z
	var speeds: Array[float] = []
	for i in 100:
		_play(1)
		speeds.append(medusa.center().z - last)
		last = medusa.center().z
		most = maxf(most, last)
		end = last
	var peak := speeds.find(speeds.max())
	_check(speeds.max() > 0.6 and speeds[peak - 6] < speeds.max() * 0.7, "the lunge speeds up, %.2f m a frame" % speeds.max())
	_check(most > end + 0.3, "she slides past her goal and comes back, %.2f m" % (most - end))


func _the_whip_stays_whole() -> void:
	for title: String in ["sweep", "slam", "constrict", "crack"]:
		_trail_her_tail()
		_anger(title, title == "crack")
		_force(title)
		var most := 0.0
		while medusa._attack.is_valid():
			_play(1)
			var joints: PackedVector3Array = medusa._rig.tail.joints
			for k in joints.size() - 1:
				most = maxf(most, absf(joints[k].distance_to(joints[k + 1]) - Medusa.LINK))
		_check(most < 0.9, "%s: no link of the tail stretches, %.2f m" % [title, most])


func _a_prowl_keeps_the_next_warning_in_step() -> void:
	for start in Medusa.HASTE:
		_fresh()
		_anger("glare", true)
		_play(30 + start)
		_force("scream")
		medusa._attack = medusa._prowl.bind("glare")
		medusa._landed = 1
		while not medusa._doing(["_glare"]):
			_play(1)
		_play(12)
		var marks: Array = main.hazards._items.filter(func(item: Dictionary) -> bool: return item.kind == "warning")
		_check(marks.size() == 1 and marks[0].t == medusa._t, "the warning of the gaze is in step after a prowl, %s and %d" % [marks.map(func(item: Dictionary) -> int: return item.t), medusa._t])


func _her_last_stand_stays_clear() -> void:
	_anger("crack", true)
	_play(30)
	main.hazards.patch("acid", main.player.position + Vector3(1, 0, 0), 2.6, 300)
	_force("slam")
	_play(30)
	_check(medusa._faint > 0.5, "pools fade during a tail attack, %.2f" % medusa._faint)
	medusa._start_kneel(100)
	_play(30)
	_check(medusa.kneel > 0 and medusa._faint == 0.0, "pools are clear again in a kneel, %.2f" % medusa._faint)
	_fresh()
	_anger("pounce", true)
	_play(30)
	_force("pounce")
	held = false
	medusa._hair_pause = 1
	medusa._hair_bag.assign(["drip"])
	var landed := -1
	var dripped := false
	for i in 160:
		if not medusa._attack.is_valid():
			medusa._pause = 1 << 30
			landed = i if landed < 0 else landed
		_play(1)
		dripped = dripped or medusa._hair.is_valid() and medusa._hair.get_method() == "_drip" and (landed < 0 or i < landed + Medusa.DRY - 5)
	_check(landed > 0 and not dripped, "no poison drips around a pounce")
