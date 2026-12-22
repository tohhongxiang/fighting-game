extends SceneTree

const Bot = preload("res://tests/bot.gd")


func _initialize() -> void:
	var main: Node3D = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	main.travel(1)
	var used := {}
	var first := int(OS.get_cmdline_user_args()[0])
	for sd in range(first, first + 3):
		main.restart(sd)
		seed(sd)
		var bot := Bot.new()
		bot.skill = 0.8
		bot.rng.seed = sd
		var hits := 0
		var causes := {}
		var most := 0
		var cuts := 0
		var burns := 0
		var kneels := 0
		for i in 60 * 240:
			var before: int = main.titan.stumps().size()
			var down: bool = main.titan.kneel > 0
			main.step(bot.think(main))
			if main.player.health < 5:
				hits += 5 - main.player.health
				causes[main.cause] = causes.get(main.cause, 0) + 1
				main.player.health = 5
			var t: Node3D = main.titan
			cuts += maxi(t.stumps().size() - before, 0)
			kneels += int(t.kneel > 0 and not down)
			burns = t.heads.filter(func(h: RefCounted) -> bool: return h.life == t.Life.BURNT and h.kind != "crown").size()
			most = maxi(most, t.whole().size())
			if t._t == 1 and main.freeze == 0 and t._attack.is_valid():
				used[t._last] = used.get(t._last, 0) + 1
			if main.phase != main.Phase.FIGHT:
				break
			if i % 200 == 0:
				await process_frame
		print("seed %d phase %d %ds hits %d (%.1f/min) cuts %d burns %d most heads %d kneels %d %s" % [sd, main.phase, main.frame / 60, hits, hits * 3600.0 / main.frame, cuts, burns, most, kneels, causes])
	print(used)
	quit()
