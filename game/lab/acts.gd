extends RefCounted

const Build = preload("res://build.gd")
const Bot = preload("res://tests/bot.gd")
const Player = preload("res://player.gd")
const ANY := Vector2i(0, 2)
const LATE := Vector2i(1, 2)
const EARLY := Vector2i(0, 1)
const LAST := Vector2i(2, 2)
const MOMENTS := [
	["intro", "Entrance", Vector3(0, 0, 8), Vector2i.ZERO], ["roar", "Second phase starts", Vector3(2, 0, 9), Vector2i.ZERO],
	["despair", "Last stand starts", Vector3(2, 0, 9), Vector2i.ONE], ["kneel", "Knocked down", Vector3(3, 0, 8), ANY], ["death", "Death", Vector3(3, 0, 8), ANY],
]
const BOSSES := {
	Talos = {
		sides = ["Left fist", "Right fist"],
		attacks = [
			["slam", "Fist slam", Vector3(2, 0, 8), ANY], ["barrage", "Fist barrage", Vector3(-3, 0, 8), ANY], ["double", "Double slam", Vector3(0, 0, 8), LATE],
			["sweep", "Arm sweep", Vector3(3, 0, 10), ANY], ["hurl", "Boulder throw", Vector3(3, 0, 10), ANY], ["stomp", "Stomp", Vector3(-2, 0, 5), ANY],
			["rake", "Furnace beam", Vector3(3, 0, 6), ANY], ["leap", "Leap", Vector3(3, 0, 10), ANY], ["perch", "Wall climb", Vector3(2, 0, 2), EARLY],
			["quake", "Quake", Vector3(1, 0, 8), LAST], ["charge", "Charge", Vector3(-16, 0, 6), LAST], ["gasp", "Out of breath", Vector3(3, 0, 8), LAST],
		],
		moments = [["trip", "Ankle hit", Vector3(3, 0, 8), ANY], ["recoil", "Recoil from a column", Vector3(8, 0, 4), ANY]],
		parts = [["left fist", "Left fist"], ["right fist", "Right fist"]],
		arena = [["fuse", "Car explodes"], ["tanker", "Tanker explodes"], ["topple", "Column falls"], ["tower", "Water tower falls"], ["restock", "New cars arrive"]],
	},
	Hydra = {
		sides = ["Left side", "Right side"],
		attacks = [
			["bite", "Bite", Vector3(3, 0, 12), ANY], ["breath", "Fire breath", Vector3(3, 0, 12), ANY], ["frost", "Frost breath", Vector3(3, 0, 12), ANY],
			["storm", "Lightning", Vector3(3, 0, 12), ANY], ["spit", "Acid spit", Vector3(3, 0, 12), ANY], ["fumes", "Poison cloud", Vector3(3, 0, 12), ANY],
			["chain", "Bite chain", Vector3(3, 0, 12), ANY], ["slam", "Neck slam", Vector3(3, 0, 12), ANY], ["sweep", "Neck sweep", Vector3(3, 0, 12), ANY],
			["prism", "Prism", Vector3(3, 0, 12), ANY], ["beam", "Crown beam", Vector3(3, 0, 12), ANY], ["claw", "Claw", Vector3(3, 0, 8), ANY],
			["swipe", "Claw swipe", Vector3(3, 0, 8), ANY], ["rend", "Claw rend", Vector3(3, 0, 12), ANY], ["toss", "Tank throw", Vector3(3, 0, 12), ANY],
			["tide", "Tidal wave", Vector3(3, 0, 12), ANY], ["quarry", "Rock throw", Vector3(3, 0, 12), EARLY], ["dive", "Dive", Vector3(3, 0, 12), EARLY],
			["cascade", "Cascade", Vector3(3, 0, 12), LAST], ["thrash", "Thrash", Vector3(3, 0, 12), LAST], ["tempest", "Tempest", Vector3(3, 0, 12), LAST],
			["gasp", "Out of breath", Vector3(3, 0, 12), LAST],
		],
		moments = [["quench", "Electric shock", Vector3(3, 0, 12), ANY]],
		parts = [
			["acid", "Acid head"], ["lightning", "Lightning head"], ["cold", "Frost head"], ["fire", "Fire head"], ["poison", "Poison head"], ["twins", "Twin acid heads"],
			["left claw", "Left claw"], ["right claw", "Right claw"], ["sear", "Burn the stumps"],
		],
		arena = [["fuse", "Gas tank explodes"], ["chimney", "Chimney falls"], ["tree", "Tree burns"], ["tower", "Power pole falls"], ["restock", "New tanks arrive"]],
	},
	Minotaur = {
		attacks = [
			["cleave", "Axe cleave", Vector3(1, 0, 6), EARLY], ["whirl", "Axe whirl", Vector3(2, 0, 3), EARLY], ["throw", "Axe throw", Vector3(2, 0, 8), EARLY],
			["charge", "Charge", Vector3(-3, 0, 11), EARLY], ["stomp", "Stomp", Vector3(2, 0, 0), ANY], ["gore", "Horn strike", Vector3(1, 0, 0), ANY],
			["swat", "Backhand", Vector3(1, 0, 0), ANY], ["hurl", "Marble throw", Vector3(3, 0, 8), EARLY], ["smash", "Fist smash, no axe", Vector3(1, 0, 4), EARLY],
			["rush", "Rush on all fours", Vector3(-3, 0, 12), LAST], ["flurry", "Fist flurry", Vector3(1, 0, 6), LAST], ["leap", "Leap", Vector3(2, 0, 10), LAST],
			["gasp", "Out of breath", Vector3(2, 0, 8), LAST],
		],
		moments = [["stuck", "Horns stuck in a pillar", Vector3(8, 0, 6), EARLY], ["reel", "Stagger", Vector3(2, 0, 8), EARLY]],
		parts = [["axe", "Axe"], ["horns", "Horns"], ["hooves", "Hooves"]],
		arena = [
			["fuse", "Jar explodes"], ["topple", "Pillar falls"], ["wall", "Wall breaks"], ["tower", "Skeleton falls"], ["maze", "Labyrinth rises"],
			["wing", "East wing opens", "east"], ["wing", "West wing opens", "west"], ["wing", "North wing opens", "north"], ["wing", "South wing opens", "south"], ["restock", "New jars arrive"],
		],
	},
	Medusa = {
		attacks = [
			["stare", "Petrifying gaze", Vector3(-2, 0, 8), ANY], ["fan", "Gaze fan", Vector3(-2, 0, 8), ANY], ["sweep", "Tail sweep", Vector3(-2, 0, 8), ANY],
			["slam", "Tail slam", Vector3(-2, 0, 8), ANY], ["constrict", "Constrict", Vector3(-2, 0, 8), ANY], ["claw", "Claws", Vector3(-2, 0, 3), ANY],
			["scream", "Scream", Vector3(-2, 0, 8), ANY], ["lunge", "Lunge", Vector3(-2, 0, 8), ANY], ["volley", "Venom volley", Vector3(-2, 0, 8), ANY],
			["lash", "Snake bites", Vector3(-2, 0, 6), ANY], ["drip", "Venom pools", Vector3(-2, 0, 8), ANY],
			["crack", "Triple tail crack", Vector3(-2, 0, 8), LAST], ["glare", "Blind glare", Vector3(-2, 0, 8), LAST], ["pounce", "Pounce", Vector3(-2, 0, 8), LAST],
			["pant", "Out of breath", Vector3(-2, 0, 8), LAST],
		],
		moments = [["mirror", "Gaze hits a mirror", Vector3(-14.4, 0, 6.6), EARLY]],
		parts = [["crown", "Crown"], ["blade", "Tail blade"], ["left hand", "Left hand"], ["right hand", "Right hand"], ["snakes", "Three snakes", 3], ["snakes", "All snakes", 99]],
		arena = [["glass", "Mirror breaks"], ["balcony", "Balcony falls"], ["tower", "Gondola falls"], ["fling", "Statue flies"], ["bloom", "Stone grows"], ["restock", "New mirror falls"]],
	},
}
const HERO := {
	stand = ["Ready stance", 150], run = ["Run in a circle", 160], dash = ["Run, stop, turn", 180], zigzag = ["Zigzag", 170], strafe = ["Run and shoot", 180],
	shoot = ["Aim and shoot", 120], single = ["One cut", 60], combo = ["Three-hit combo", 90], tap = ["Quick heavy strike", 100], heavy = ["Full heavy strike", 150],
	roll = ["Roll", 120], cut_roll = ["Roll into a cut", 110], dodge = ["Perfect dodge", 100], hurt = ["Hit", 80], run_hurt = ["Hit while running", 110], death = ["Death", 260],
}
const GROUND := [
	["patch", "Acid pool", "acid"], ["patch", "Water", "water"], ["patch", "Ice", "ice"], ["patch", "Gas", "gas"], ["fire", "Fire"], ["bolt", "Lightning"], ["ring", "Shock ring"], ["geyser", "Geyser"],
	["blast", "Explosion"], ["crater", "Crater"], ["impact", "Impact"], ["fissure", "Fissure"], ["tremor", "Tremor"], ["warp", "Air warp"], ["wave", "Wave"], ["flash", "Flash"],
	["trench", "Molten trench"], ["stone", "Falling stone"], ["circle", "Round warning"], ["lane", "Lane warning"],
]
const PLACES := {Middle = Vector3.ZERO, North = Vector3(0, 0, -90), East = Vector3(90, 0, 0), South = Vector3(0, 0, 90), West = Vector3(-90, 0, 0)}
const NEEDS := {
	Talos = {slam = ["Left fist", "Right fist"], barrage = ["Left fist", "Right fist"], sweep = ["Left fist", "Right fist"], hurl = ["Left fist", "Right fist"], perch = ["Left fist", "Right fist"], quake = ["Left fist", "Right fist"], double = ["Left fist", "Right fist"]},
	Hydra = {claw = ["Left claw", "Right claw"], swipe = ["Left claw", "Right claw"], rend = ["Left claw", "Right claw"], toss = ["Left claw", "Right claw"], breath = ["Fire head"], frost = ["Frost head"], storm = ["Lightning head"], spit = ["Acid head"], fumes = ["Poison head"]},
	Minotaur = {cleave = ["Axe"], whirl = ["Axe"], throw = ["Axe"], charge = ["Horns"], gore = ["Horns"], rush = ["Horns"], stuck = ["Horns"], stomp = ["Hooves"], leap = ["Hooves"]},
	Medusa = {
		stare = ["Crown"], fan = ["Crown"], glare = ["Crown"], mirror = ["Crown"], sweep = ["Tail blade"], slam = ["Tail blade"], crack = ["Tail blade"], claw = ["Left hand", "Right hand"], pounce = ["Left hand", "Right hand"],
		volley = ["All snakes"], lash = ["All snakes"], drip = ["All snakes"],
	},
}
const SOLOS := {bite = "_strike", breath = "_breath", frost = "_frost", storm = "_storm", spit = "_spit", fumes = "_fumes"}
const BREWS := {breath = "fire", frost = "cold", storm = "lightning", spit = "acid", fumes = "poison"}
const HAIR := ["volley", "lash", "drip"]

var main: Node3D
var side := 1
var level := 0
var share := 1.0
var spot := Vector3.INF


func book() -> Dictionary:
	return BOSSES[main.stage.title]


func entry(id: String) -> Array:
	for row: Array in book().attacks + book().moments + MOMENTS:
		if row[0] == id:
			return row
	return []


func hold(gently := false) -> void:
	var him: Node3D = main.titan
	if him.get("_greeting") or him.health <= 0.0:
		return
	if not gently and not him._attack.is_valid():
		him._pause = 1 << 30
	if "heads" in him:
		him._solo_gap = 1 << 30
	if "_hair" in him and not him._hair.is_valid():
		him._hair_pause = 1 << 30


func release() -> void:
	var him: Node3D = main.titan
	him._pause = mini(him._pause, 20)
	if "heads" in him:
		him._solo_gap = mini(him._solo_gap, 60)
	if "_hair" in him:
		him._hair_pause = mini(him._hair_pause, 60)


func busy() -> bool:
	var him: Node3D = main.titan
	return him.health <= 0.0 or him.kneel > 0 or him._attack.is_valid() or main._camera.shot.is_valid() or him.get("_rise") is float and main.stage.title == "Talos" and him._rise > 0.0 \
		or "heads" in him and him.heads.any(func(h: Node3D) -> bool: return h.deed.is_valid()) or "_hair" in him and him._hair.is_valid()


func start(id: String, placed := true) -> void:
	var him: Node3D = main.titan
	him._fury = level > 0
	him.stagger = 0.0
	match id:
		"":
			pass
		"intro":
			main.phase = main.Phase.FIGHT
			main.sfx.play("select")
			him.greet()
		"roar", "despair":
			share = 0.49 if id == "roar" else 0.24
			him.health = him.MAX_HEALTH * share
			him._pause = 0
		"kneel":
			him._start_kneel(him.KNEEL_FRAMES)
		"death":
			him._enraged = true
			him.health = 1.0
			him.take("body", 50.0, 0.0, false)
		_:
			call("_" + main.stage.title.to_lower(), id, placed)


func _begin(id: String, args := []) -> void:
	main.titan._stop()
	main.titan._attack = Callable(main.titan, "_" + id).bindv(args)
	main.titan._t = 0
	main.titan._last = id


func _talos(id: String, _placed: bool) -> void:
	var him: Node3D = main.titan
	var ready: Array = him._ready_hands()
	ready.sort_custom(func(a: Object, b: Object) -> bool: return a == him.hands[side] and b != a)
	if ready.is_empty() and id in NEEDS.Talos:
		return
	match id:
		"slam", "sweep", "perch":
			_begin(id, [ready[0]])
		"hurl":
			_begin(id, [ready if level > 0 else ready.slice(0, 1)])
		"barrage":
			_begin(id, [him._ready_hands()])
		"trip":
			him.graze(1.0)
		"recoil":
			him.rebuff(main.player.position)
		_:
			_begin(id)


func _hydra(id: String, _placed: bool) -> void:
	var her: Node3D = main.titan
	var edge := _living("fire" if side == 1 else "acid")
	var paws: Array = her._trunk.paws
	var paw: Object = paws[side] if paws[side].able() else paws[1 - side]
	match id:
		"quench":
			main.shock(Build.flat(her.center() + Vector3(0, 0, 9)))
		"prism", "beam":
			_begin(id, [her.crown()])
		"sweep", "quarry":
			_begin(id, [edge])
		"claw", "swipe", "rend":
			_begin(id, [paw])
		"toss":
			var tank := _nearest(main.arena.cars, her.center() + Vector3(14.0 * paw.side, 0, 16))
			if not tank.is_empty():
				_begin(id, [paw, tank])
		"tempest":
			_begin(id, [_living("acid"), _living("fire")])
		_:
			if SOLOS.has(id):
				var head: Node3D = _living(BREWS[id]) if BREWS.has(id) else edge
				if head.able():
					her._begin(head, Callable(her, SOLOS[id]))
			else:
				_begin(id)


func _living(kind: String) -> Node3D:
	var head: Node3D = main.titan._head_of(kind)
	return head if head and head.able() else main.titan.crown()


func _minotaur(id: String, placed: bool) -> void:
	var him: Node3D = main.titan
	var ahead: Vector3 = him.frame.way()
	match id:
		"smash":
			if him.armed():
				_break("axe")
				him.stagger = 0.0
		"gore", "swat":
			if placed:
				main.player.position = main.clamp_to_street(him.frame.at + ahead * (7.0 if id == "gore" else -5.0), 1.0)
		"stuck":
			var pillar := _nearest(main.arena.columns, main.player.position)
			if pillar.is_empty():
				return
			if placed:
				main.player.position = main.clamp_to_street(pillar.pos + Build.flat(pillar.pos - him.frame.at).normalized() * 6.0, 1.0)
		"reel":
			him._start_reel(90)
			return
	_begin("charge" if id == "stuck" else id)
	him._runs = 5 if id == "hurl" else 0
	him._begun = 0
	him._marks.clear()


func _medusa(id: String, placed: bool) -> void:
	var her: Node3D = main.titan
	if id in HAIR:
		her._calm()
		her._hair = Callable(her, "_" + id)
		her._hair_t = 0
		her._hair_fury = level > 0
	elif placed or id == "pant":
		_begin("stare" if id == "mirror" else id)
	else:
		_begin("prowl", [id])
		her._plan_route(id)


func calm_street() -> void:
	if "_surf" in main.street:
		main.street._surf.clear()
		main.street._clock = 0
		main.street._last = Vector3.INF
		main.street._moved = 0.0


func empty() -> void:
	for list: String in ["columns", "cars", "walls", "panels", "towers"]:
		if list in main.arena:
			main.arena.get(list).clear()


func settle(step: Callable) -> void:
	if main.stage.title != "Medusa":
		for i in 290 if main.stage.title == "Minotaur" else 0:
			if i < 50 or not main.arena.settled():
				step.call()
		return
	for goal: Vector3 in [Vector3(13, 0, -6), Vector3(-5, 0, -8)]:
		_begin("prowl", ["scream"])
		main.titan._goal = goal
		main.titan._landed = 0
		for i in 70:
			step.call()
		main.titan._stop()
	for i in 20:
		step.call()


func act(deed: Array) -> void:
	spot = Vector3.INF
	var hero: Vector3 = main.player.position
	var at: Vector3 = main.clamp_to_street(hero + Vector3(0, 0, -5), 1.0)
	var hazards: Node3D = main.hazards
	match deed[0]:
		"start":
			start(deed[1], false)
		"break":
			_break(deed[1], deed[2])
		"ill":
			main.player.safe = 0
			main.hit_point(hero + Vector3(0, 0, -1), 3.0, deed[1], deed[1])
		"place":
			main.player.position = main.clamp_to_street(PLACES[deed[1]], 1.5)
			main.player.reset_physics_interpolation()
		"spray":
			hazards.spray(deed[1], at + Vector3.UP * 1.2, deed[2])
		"patch":
			hazards.patch(deed[1], at, 3.2, 420)
		"fire":
			hazards.fire(at, 2.4, 240)
		"bolt":
			main.strike_bolt(at + Vector3(2, 16, -2), at, 2.0)
		"ring":
			hazards.ring(at)
		"geyser":
			main.plunge(at, 8.0, 1.0)
		"blast":
			hazards.blast(at, 6.0)
		"crater":
			hazards.crater(at, 3.0)
		"impact":
			hazards.impact(at, 1.2)
		"fissure":
			hazards.fissure(at, Vector3.FORWARD, 1.0)
		"tremor":
			hazards.tremor(at, 12.0, 60)
		"warp":
			hazards.warp(at, 12.0)
		"wave":
			hazards.wave(at + Vector3.UP, 8.0, Build.ICHOR)
		"flash":
			hazards.flash(at + Vector3.UP * 2.0, 10.0, Color("ffe2b0"), hazards.STAR, 14)
		"trench":
			hazards.trench(at, 40)
		"stone":
			hazards.falling_stone(at, 50, 3.0, "Falling stone")
		"circle":
			hazards.warn_circle(at, 3.0, 60)
		"lane":
			hazards.warn_rake(at + Vector3(-7, 0, 0), at + Vector3(7, 0, 0), 2.0, 60)
		_:
			_event(deed)


func _event(deed: Array) -> void:
	var arena: Node3D = main.arena
	var hero: Vector3 = main.player.position
	var thing := {}
	match deed[0]:
		"restock":
			spot = _remove_one()
			_remove_one()
			arena.restock(3)
		"maze":
			spot = Vector3.ZERO
			arena.reshape()
		"wing":
			spot = arena.WINGS[deed[1]].at
			arena._open_wing(deed[1])
		"fuse", "tanker":
			thing = _nearest(arena.cars.filter(func(c: Dictionary) -> bool: return deed[0] == "fuse" or c.kind == "tanker"), hero)
			if thing:
				arena.light(thing)
		"topple", "chimney":
			thing = _nearest(arena.columns.filter(func(c: Dictionary) -> bool: return c.kind != "tree"), hero)
			if thing:
				arena._topple(thing, Vector3(-signf(thing.pos.x), 0, 0.3).normalized(), "Falling column")
		"tree":
			thing = _nearest(arena.columns.filter(func(c: Dictionary) -> bool: return c.kind == "tree"), hero)
			if thing:
				arena.light_near(thing.pos, 1.0)
		"tower":
			thing = _nearest(arena.towers, hero)
			if thing:
				arena.shot(thing.pos + Vector3.ONE, thing.pos)
		"wall":
			thing = _nearest(arena.walls, hero)
			if thing:
				arena._shatter_wall(thing, hero)
		"glass":
			thing = _nearest(arena.panels, hero)
			if thing:
				arena.shatter(thing)
		"balcony":
			thing = _nearest(arena.balconies, hero, "at")
			if thing:
				arena.pound(thing.at, thing.at)
				arena.pound(thing.at, thing.at)
		"bloom":
			spot = main.clamp_to_street(hero + Vector3(4, 0, -4), 1.0)
			arena.bloom(spot)
		"fling":
			var stones: Array = main.hazards.boulders()
			stones.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.position.distance_to(hero) < b.position.distance_to(hero))
			if stones:
				spot = hero
				arena.fling(stones[0], hero + Vector3(3, 0, -4))
	if thing:
		spot = thing.pos if thing.has("pos") else thing.at


func _remove_one() -> Vector3:
	var glass: bool = "panels" in main.arena
	var list: Array = main.arena.panels if glass else main.arena.cars
	var away := func(thing: Dictionary) -> float: return Build.flat(main.titan.center() - thing.pos).length()
	var thing := {}
	for other: Dictionary in list:
		if thing.is_empty() or away.call(other) > away.call(thing):
			thing = other
	if thing and glass:
		main.arena.shatter(thing)
	elif thing:
		thing.node.queue_free()
		list.erase(thing)
	return thing.pos if thing else main.player.position


func _nearest(list: Array, at: Vector3, key := "pos") -> Dictionary:
	var best := {}
	for thing: Dictionary in list:
		if best.is_empty() or Build.flat(thing[key] - at).length() < Build.flat(best[key] - at).length():
			best = thing
	return best


func _break(part: String, count := 0) -> void:
	var him: Node3D = main.titan
	var health: float = him.health
	if health <= 0.0:
		return
	him.health = him.MAX_HEALTH
	match part:
		"snakes":
			him._petrify(count)
		"sear":
			for stump: Node3D in him.stumps():
				him.health = him.MAX_HEALTH
				him.sear(stump.pos, 2.0)
		"twins":
			if him._head_of("acid"):
				him.take(him._head_of("acid").title(), 999.0, 0.0, false)
		"acid", "lightning", "cold", "fire", "poison":
			if him._head_of(part):
				him.take(him._head_of(part).title(), 999.0, 0.0, false)
		_:
			him.take(part, 999.0, 0.0, false)
	him.health = health


func wound(labels: Array, step: Callable) -> void:
	for part: Array in book().parts:
		if not part[1] in labels:
			continue
		_break(part[0], part[2] if part.size() > 2 else 0)
		for i in main.titan.STUMP_FRAMES + 90 if part[0] == "twins" else 30:
			main.titan.stagger = 0.0
			step.call()


func mend(id: String, labels: Array) -> Array:
	var needs: Array = NEEDS[main.stage.title].get(id, [])
	if id == "double":
		return labels.filter(func(l: String) -> bool: return l in needs)
	if needs.is_empty() or not needs.all(func(n: String) -> bool: return n in labels):
		return []
	return [needs[0]]


func hero(id: String, i: int) -> Dictionary:
	var input := Bot.idle()
	var me: Node3D = main.player
	input.aim = main.titan.center() if id == "still" else me.position + Vector3(0, 1.2, 30)
	if main.titan.doomed():
		input.shoot = main.cinema.clock % 10 == 0
		return input
	var laps := func(times: Array) -> Vector2: return times[i / 45 % times.size()]
	match id:
		"run", "run_hurt":
			input.move = Vector2.from_angle(i * 0.05)
		"dash":
			input.move = laps.call([Vector2.RIGHT, Vector2.LEFT, Vector2.RIGHT, Vector2.ZERO])
		"zigzag":
			input.move = [Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT, Vector2.UP][i / 14 % 4]
		"strafe":
			input.move = laps.call([Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP])
			input.shoot_held = true
		"shoot":
			input.shoot = i % 30 == 10
		"single":
			input.melee = i == 5
		"combo":
			input.melee = i % 5 == 1 and i < 24
		"tap", "heavy":
			input.melee = i == 5
			input.melee_held = i >= 5 and i < (39 if id == "tap" else 90)
		"roll":
			input.move = [Vector2.RIGHT, Vector2.LEFT][i / 60 % 2] if i % 60 < 40 else Vector2.ZERO
			input.roll = i % 60 == 10
		"cut_roll":
			input.move = Vector2.RIGHT if i < 30 else Vector2.ZERO
			input.roll = i == 10
			input.melee = i in [30, 36, 42]
		"dodge":
			input.move = Vector2.RIGHT if i < 40 else Vector2.ZERO
			input.roll = i == 10
			if me.state == Player.State.ROLL and me._t == 3:
				main.hit_point(me.position + Vector3(0, 0, -1), 3.0, "Test hit")
	if id in ["hurt", "run_hurt", "death"] and i == 30:
		me.safe = 0
		me.health = 1 if id == "death" else Player.MAX_HEALTH
		main.hit_point(me.position + Vector3(0.4, 0, 1), 3.0, "Test hit")
	return input
