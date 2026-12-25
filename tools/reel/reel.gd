extends SceneTree

const Bot = preload("res://tests/bot.gd")
const PLAY := [Vector3(0, 22.0, 28.5), Vector3(0, 2.6, -24.0)]
const TOURS := {
	talos = [[Vector3(7, 2.0, 17), Vector3(0, 14, -10)], [Vector3(16, 13.5, 6), Vector3(27, 8, -18)], [Vector3(-17, 3.5, 11), Vector3(-13, 6, 2)], [Vector3(-30, 15, 15), Vector3(2, 8, -22)], PLAY],
	hydra = [[Vector3(4, 2.2, 15), Vector3(0, 8, -12)], [Vector3(-6, 3.0, 2), Vector3(-2, 1, -12)], [Vector3(6, 4.5, -1), Vector3(4, 3, -14)], [Vector3(4, 13, 18), Vector3(0, 3, -12)], PLAY],
	minotaur = [[Vector3(5, 2.2, 16), Vector3(0, 6, -7)], [Vector3(-6, 5.5, 9), Vector3(-22, 5, -12)], [Vector3(6, 8.5, 8), Vector3(20, 4, -14)], [Vector3(0, 14, 18), Vector3(0, 8, -24)], PLAY],
	medusa = [[Vector3(7, 1.8, 16), Vector3(0, 7, -5)], [Vector3(-17, 2.4, 11), Vector3(-11, 2, 3)], [Vector3(23, 9, 13), Vector3(-4, 14, -32)], [Vector3(-24, 13, 14), Vector3(4, 4, -10)], PLAY],
}
const ORBIT := {talos = [30.0, 9.0, 13.0, 21.0], hydra = [27.0, 7.0, 7.0, 9.5], minotaur = [15.0, 5.0, 5.5, 9.0], medusa = [15.0, 5.5, 6.0, 10.5]}
const HERO := {talos = Vector3(3, 0, 6), hydra = Vector3(3, 0, 6), minotaur = Vector3(3, 0, 6), medusa = Vector3(3, 0, 7)}
const SIDE := {talos = [Vector3(34, 9, 16), Vector3(0, 9, -6), 60.0], hydra = [Vector3(27, 9, 8), Vector3(0, 6, -5), 62.0], minotaur = [Vector3(24, 7, 8), Vector3(0, 5, -4), 58.0], medusa = [Vector3(27, 12, 4), Vector3(0, 5, -4), 58.0]}
const SPOTS := {
	claw = Vector3(3, 0, -1), swipe = Vector3(3, 0, -1), cleave = Vector3(1, 0, 5), whirl = Vector3(1, 0, 1), charge = Vector3(2, 0, 11), gore = Vector3(1, 0, -2),
	throw = Vector3(3, 0, 8), hurl_minotaur = Vector3(-2, 0, 8), stomp_minotaur = Vector3(1, 0, -3), swat = Vector3(4.5, 0, -14), smash = Vector3(0, 0, 0),
}

var main: Node3D
var boss := ""
var folder := ""
var every := 0
var clock := 0
var saved := 0


func _initialize() -> void:
	var asked := OS.get_cmdline_user_args()
	var beat := asked[0].split("_")
	boss = beat[1]
	folder = OS.get_environment("SHEET")
	every = int(OS.get_environment("EVERY")) if OS.get_environment("EVERY") else 30
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	main.travel(main.stage_of(boss))
	_fresh(HERO[boss])
	match beat[0]:
		"tour":
			await _tour()
		"still":
			await _still()
		"skin":
			await _skin()
		"atk":
			await _strike(beat[2], beat[3] if beat.size() > 3 else "play")
		"fight":
			await _fight(int(beat[2]) if beat.size() > 2 else 900)
		"dire":
			await _dire(beat[2] if beat.size() > 2 else "play")
		"warn", "fire", "crash", "after", "water", "puddle", "glass", "trees", "title", "intro", "end", "arena", "cloth", "stone", "mirror", "wing", "ledge":
			await call("_" + beat[0])
	quit()


func _fresh(at: Vector3) -> void:
	main.restart(11)
	main._camera.title = 0.0
	main.titan._last = "roar"
	main.titan._pause = 1 << 30
	if "_solo_gap" in main.titan:
		main.titan._solo_gap = 1 << 30
	if "_hair_pause" in main.titan:
		main.titan._hair_pause = 1 << 30
	main.player.position = at
	main.player.visible = true


func _hud(shown: bool) -> void:
	for node: Node in main.get_children():
		if node is Control and node.get_script():
			node.visible = shown


func _see(from: Vector3, to: Vector3, fov := 50.0) -> void:
	main._camera.shot = func() -> Dictionary: return {from = from, to = to, fov = fov}
	main._camera.cine = 1.0


func _step(input: Dictionary) -> void:
	main.step(input)
	main.player.health = 5
	await physics_frame
	clock += 1
	if folder != "" and clock % every == 0:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/f_%03d.png" % [folder, saved])
		saved += 1


func _settle(frames: int) -> void:
	for i in frames:
		main.step(Bot.idle())
		main.player.health = 5


func _tour() -> void:
	_hud(false)
	_settle(150)
	var keys: Array = TOURS[boss]
	var legs := keys.size() - 1
	var frames := 150 * legs
	for i in frames + 50:
		var u := smoothstep(0.0, 1.0, minf(float(i) / frames, 1.0)) * legs
		var k := mini(int(u), legs - 1)
		var w := u - k
		var spots := [keys[maxi(k - 1, 0)], keys[k], keys[k + 1], keys[mini(k + 2, legs)]]
		_see(spots[1][0].cubic_interpolate(spots[2][0], spots[0][0], spots[3][0], w), spots[1][1].cubic_interpolate(spots[2][1], spots[0][1], spots[3][1], w), lerpf(50.0, 45.0, clampf(u - legs + 1.0, 0.0, 1.0)))
		await _step(Bot.idle())


func _still() -> void:
	_settle(150)
	for i in 240:
		var input := Bot.idle()
		input.move = Vector2(1, 0) if i > 40 and i < 110 else Vector2(-1, 0.4) if i > 130 and i < 200 else Vector2.ZERO
		await _step(input)


func _skin() -> void:
	_hud(false)
	_settle(150)
	_bare()
	var size: Array = ORBIT[boss]
	for i in 360:
		var u := float(i) / 359.0
		var a := lerpf(-0.75, 0.75, smoothstep(0.0, 1.0, u))
		var near := lerpf(1.0, 0.55, smoothstep(0.35, 1.0, u))
		var heart: Vector3 = main.titan.center()
		var aim := Vector3(heart.x, lerpf(size[2], size[3], smoothstep(0.35, 1.0, u)), heart.z)
		_see(aim + Vector3(sin(a), 0, cos(a)) * size[0] * near + Vector3.UP * (size[1] - aim.y) * near, aim, 42.0)
		await _step(Bot.idle())


func _deed(title: String) -> void:
	var t: Node3D = main.titan
	match boss:
		"talos":
			var hands: Array = t.hands
			var binds := {slam = [hands[1]], sweep = [hands[0]], hurl = [[hands[1]]], perch = [hands[1]]}
			t._attack = Callable(t, "_" + title).bindv(binds.get(title, []))
			t._t = 0
		"hydra":
			var heads: Array = t.heads
			var paws: Array = t._trunk.paws
			var binds := {strike = heads[4], breath = heads[4], spit = heads[0], fumes = heads[5], frost = heads[3], storm = heads[1], prism = heads[2], beam = heads[2], quarry = heads[4], sweep = heads[4], claw = paws[1], rend = paws[0], swipe = paws[1]}
			if title in ["strike", "breath", "spit", "fumes", "frost", "storm"]:
				t._begin(binds[title], Callable(t, "_" + title))
			elif title == "toss":
				t._attack = t._toss.bind(paws[1], main.arena.cars[4])
				t._t = 0
			else:
				t._attack = Callable(t, "_" + title).bindv([binds[title]] if binds.has(title) else [])
				t._t = 0
		"minotaur":
			t._attack = Callable(t, "_" + title)
			t._t = 0
			t._runs = 0
			t._begun = 0
		"medusa":
			if title in ["sweep", "slam", "constrict"]:
				for goal: Vector3 in [Vector3(13, 0, -6), Vector3(-5, 0, -8)]:
					t._attack = t._prowl.bind("scream")
					t._t = 0
					t._goal = goal
					t._landed = 0
					_settle(70)
					t._stop()
			if title in ["volley", "lash", "drip"]:
				t._hair = Callable(t, "_" + title)
				t._hair_t = 0
			else:
				t._attack = Callable(t, "_" + title)
				t._t = 0


func _strike(title: String, view: String) -> void:
	var frames := int(OS.get_environment("FRAMES")) if OS.get_environment("FRAMES") else 170
	var pace := float(OS.get_environment("PACE")) if OS.get_environment("PACE") else 1.0
	_fresh(SPOTS.get(title + "_" + boss, SPOTS.get(title, HERO[boss])))
	_hud(false)
	_settle(150)
	if OS.get_environment("FURY"):
		main.titan.health = main.titan.MAX_HEALTH * 0.45
		main.titan._enraged = true
		main.titan._fury = true
	_deed(title)
	Engine.time_scale = pace
	Engine.physics_ticks_per_second = roundi(60.0 * pace)
	if view == "side":
		_bare()
	for i in frames:
		if view == "side":
			_aside()
		await _step(Bot.idle())
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60


func _bare() -> void:
	for thing: Dictionary in main.arena.columns + main.arena.towers + main.arena.cars.filter(func(c: Dictionary) -> bool: return c.get("kind", "") == "tree"):
		thing.node.visible = false


func _aside() -> void:
	if boss == "minotaur":
		var at: Vector3 = main.titan.center()
		_see(at + Vector3(30, 9, 4), at + Vector3(0, 7.5, 2), 46.0)
	else:
		_see(SIDE[boss][0], SIDE[boss][1], SIDE[boss][2])


func _fight(frames: int) -> void:
	var bot := Bot.new()
	bot.rng.seed = 5
	main.titan._pause = 40
	if "_solo_gap" in main.titan:
		main.titan._solo_gap = 60
	if "_hair_pause" in main.titan:
		main.titan._hair_pause = 60
	var part := float(OS.get_environment("HEALTH")) if OS.get_environment("HEALTH") else 1.0
	main.titan.health = main.titan.MAX_HEALTH * part
	for i in frames:
		main.titan.health = maxf(main.titan.health, main.titan.MAX_HEALTH * 0.06)
		await _step(bot.think(main))


func _dire(view: String) -> void:
	_hud(view == "play")
	_settle(120)
	main.titan._pause = 20
	main.titan.health = main.titan.MAX_HEALTH * 0.24
	if "_enraged" in main.titan:
		main.titan._enraged = true
		main.titan._fury = true
	var bot := Bot.new()
	bot.rng.seed = 5
	for i in int(OS.get_environment("FRAMES")) if OS.get_environment("FRAMES") else 900:
		main.titan.health = maxf(main.titan.health, main.titan.MAX_HEALTH * 0.06)
		if view == "side":
			_aside()
		await _step(bot.think(main))


func _pan(from: Array, to: Array, frames: int, deed := Callable()) -> void:
	for i in frames:
		var u := smoothstep(0.0, 1.0, float(i) / (frames - 1))
		_see(from[0].lerp(to[0], u), from[1].lerp(to[1], u), 48.0)
		if deed.is_valid():
			deed.call(i)
		await _step(Bot.idle())


func _warn() -> void:
	_fresh(Vector3(0, 0, 10))
	_settle(150)
	for i in 170:
		if i == 20:
			main.hazards.warn_circle(Vector3(-7, 0, 7), 4.0, 100)
			main.hazards.warn_lane(Vector3(7, 0, 8), 2.0, 0.3, 100)
			main.hazards.warn_rake(Vector3(-14, 0, 13), Vector3(9, 0, 14), 1.6, 100)
		await _step(Bot.idle())


func _fire() -> void:
	_hud(false)
	_fresh(Vector3(0, 0, 13))
	_settle(150)
	main.hazards.fire(Vector3(-5, 0, 9), 2.4, 900)
	main.hazards.fire(Vector3(4, 0, 8), 1.8, 900)
	main.hazards.fire(Vector3(-1, 0, 5), 1.4, 900)
	_settle(40)
	main._camera.shot = Callable()
	for i in 260:
		await _step(Bot.idle())


func _crash() -> void:
	_hud(false)
	_fresh(Vector3(0, 0, 12))
	_settle(150)
	for i in 300:
		if i == 30:
			main.crash(Vector3(-5, 0, 6), 4.5, "", 1.0)
		if i == 120:
			main.bombard(Vector3(5, 0, 7), 3.5, Vector3(0.3, 0, 1), "")
		await _step(Bot.idle())


func _after() -> void:
	var bot := Bot.new()
	bot.rng.seed = 5
	main.titan._pause = 40
	if "_solo_gap" in main.titan:
		main.titan._solo_gap = 60
	if "_hair_pause" in main.titan:
		main.titan._hair_pause = 60
	for i in 1800:
		main.titan.health = maxf(main.titan.health, main.titan.MAX_HEALTH * 0.6)
		main.step(bot.think(main))
		main.player.health = 5
	_hud(false)
	main.titan._pause = 1 << 30
	await _pan([Vector3(-16, 16, 20), Vector3(-6, 0, 2)], [Vector3(16, 13, 20), Vector3(6, 0, 2)], 300)


func _water() -> void:
	_hud(false)
	_settle(150)
	await _pan([Vector3(-26, 6, -5), Vector3(-15, 0, -13)], [Vector3(-15, 5, -4.5), Vector3(-14, 0, -15)], 330, func(i: int) -> void:
		if i in [50, 140, 230]:
			main.street.ripple(Vector3(-17.0 + i * 0.012, 0, -12), 1.0))


func _puddle() -> void:
	_hud(false)
	_fresh(Vector3(-3, 0, 12))
	main.hazards.patch("water", Vector3(2, 0, 9), 3.6, 9000)
	_settle(150)
	await _pan([Vector3(9, 2.0, 17), Vector3(0, 5, -4)], [Vector3(-2, 2.6, 17), Vector3(1, 4, -4)], 260)


func _glass() -> void:
	_hud(false)
	_fresh(Vector3(-14.4, 0, 6.6))
	_settle(120)
	await _pan([Vector3(-21, 2.4, 13), Vector3(-12, 2.6, 2)], [Vector3(-15, 3.2, 15), Vector3(-9, 3.4, 0)], 340, func(i: int) -> void:
		if i == 70:
			main.titan._attack = main.titan._stare
			main.titan._t = 0)


func _trees() -> void:
	_hud(false)
	_settle(150)
	for thing: Dictionary in main.arena.columns + main.arena.towers:
		thing.node.visible = false
	main.titan.visible = false
	await _pan([Vector3(-20, 4.0, 15), Vector3(-26, 7, 3)], [Vector3(-13, 6.0, 9), Vector3(-19, 8, -31)], 280)


func _title() -> void:
	main._present(main.stage_of(boss))
	for i in 200:
		main.step(Bot.idle())
		await physics_frame
		clock += 1
		if folder != "" and clock % every == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/f_%03d.png" % [folder, saved])
			saved += 1


func _intro() -> void:
	main._present(main.stage_of(boss))
	for i in 40:
		main.step(Bot.idle())
		await physics_frame
	var press := Bot.idle()
	press.roll = true
	main.player.visible = true
	await _step(press)
	for i in 480:
		await _step(Bot.idle())
		if i > 60 and not main._camera.shot.is_valid():
			break
	for i in 30:
		await _step(Bot.idle())


func _end() -> void:
	_settle(60)
	main.titan._enraged = true
	main.titan.health = 1.0
	main.titan.take("body", 50.0, 0.0, false)
	for i in 150:
		await _step(Bot.idle())
	var strike := Bot.idle()
	strike.melee = true
	var left := 1500
	while main.titan.doomed() and left > 0:
		left -= 1
		await _step(strike)
	while main.phase != main.Phase.WON and left > 0:
		left -= 1
		await _step(Bot.idle())
	for i in 90:
		await _step(Bot.idle())


func _arena() -> void:
	_hud(false)
	_settle(150)
	for i in 300:
		var u := smoothstep(0.0, 1.0, i / 299.0)
		_see(Vector3(lerpf(-9.0, 9.0, u), 50.0, 36.0), Vector3(0, 0, 0), 62.0)
		await _step(Bot.idle())


func _cloth() -> void:
	_hud(false)
	_fresh(Vector3(2, 0, 11))
	for pillar: Dictionary in main.arena.columns:
		pillar.node.visible = false
	main.arena.columns.clear()
	_settle(150)
	for i in 420:
		if i == 130:
			_deed("charge")
		if i == 290:
			_deed("whirl")
		var frame: Node3D = main.titan.frame
		var way: Vector3 = frame.way()
		var runs := i > 130 and i <= 290
		var side := way.cross(Vector3.UP) * (1.0 if runs else 0.35)
		_see(frame.at + (way * (-0.5 if runs else 1.0) + side).normalized() * (21.0 if i > 130 else 15.0) + Vector3.UP * 3.4, frame.at + Vector3.UP * 4.6, 42.0)
		await _step(Bot.idle())


func _stone() -> void:
	_hud(false)
	_settle(150)
	_deed("hurl")
	var left := 330
	while main.hazards.boulders().is_empty() and left > 0:
		left -= 1
		await _step(Bot.idle())
	for i in 60:
		main.player.position = HERO[boss] + Vector3(9, 0, 3)
		await _step(Bot.idle())
	var stone: Node3D = main.hazards.boulders()[0]
	var at := stone.position
	main.titan.visible = false
	for i in 250:
		var a := lerpf(-0.6, 0.9, smoothstep(0.0, 1.0, minf(i / 170.0, 1.0)))
		_see(at + Vector3(sin(a), 0.42, cos(a)) * 7.0, at, 46.0)
		if i == 180:
			main.hazards.shatter(stone)
		await _step(Bot.idle())


func _mirror() -> void:
	_hud(false)
	_settle(150)
	for i in 330:
		if i == 30:
			main.arena.shatter(main.arena.panels[1])
			main.arena.shatter(main.arena.panels[0])
		if i == 90:
			main.arena.restock(2)
		await _step(Bot.idle())


func _wing() -> void:
	_hud(false)
	_fresh(Vector3(25, 0, 0))
	main.arena.columns.clear()
	main.arena.walls.clear()
	_settle(120)
	_deed("charge")
	for i in 230:
		await _step(Bot.idle())


func _ledge() -> void:
	_hud(false)
	_fresh(Vector3(35, 0, 5))
	_settle(120)
	for i in 330:
		if i in [30, 120]:
			main.arena.pound(Vector3(18, 0, 5), Vector3(40, 0, 5))
			main.crash(Vector3(32, 0, 2), 3.0, "", 0.8)
		await _step(Bot.idle())
