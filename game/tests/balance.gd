extends SceneTree
const Bot = preload("res://tests/bot.gd")
func _initialize() -> void:
	var main: Node3D = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	main.travel(main.stage_of(OS.get_environment("BOSS")))
	var hydra: bool = main.stage.title == "Hydra"
	var talos: bool = main.stage.title == "Talos"
	var total := 0
	var frames := 0
	var used := {}
	var share := {fury = 0, slow = 0, down = 0, reel = 0, all = 0}
	var asked := OS.get_cmdline_user_args()
	for sd in range(1, 9) if asked.is_empty() else [int(asked[0])]:
		main.restart(sd)
		var bot := Bot.new(); bot.skill = 0.8; bot.rng.seed = sd
		var hits := 0; var causes := {}; var last = null
		for i in 60 * 240:
			main.step(bot.think(main))
			if main.player.health < 5:
				hits += 5 - main.player.health; causes[main.cause] = causes.get(main.cause, 0) + 1; main.player.health = 5
			var t = main.titan
			if t._t == 1 and main.freeze == 0 and t._attack.is_valid() and t._attack.get_method() != "_reel":
				used[t._last] = used.get(t._last, 0) + 1
			if t.health > 0 and talos:
				share.all += 1; share.fury += int(t.furious() and t._power > 0.9); share.slow += int(t.lagging() or t.bleed > 0 or t._cold > 0); share.down += int(t.kneel > 0); share.reel += int(t._attack.is_valid() and t._attack.get_method() == "_reel")
			if main.phase != main.Phase.FIGHT: break
		total += hits
		frames += main.frame
		if hydra:
			print("burnt %d whole %d" % [main.titan.heads.filter(func(h: Node3D) -> bool: return h.life == 3).size(), main.titan.whole().size()])
		print("seed %d %s %ds hits %d cars left %d columns %d towers %d %s" % [sd, main.phase, main.frame / 60, hits, main.arena.cars.size(), main.arena.columns.size(), main.arena.towers.size(), causes])
	print("%.1f hits a minute, %.0f s a fight" % [total * 3600.0 / frames, frames / 60.0 / (1 if asked else 8)])
	print(used)
	print(share)
	quit()
