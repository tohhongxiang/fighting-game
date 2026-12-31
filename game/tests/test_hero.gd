extends SceneTree

const Bot = preload("res://tests/bot.gd")
const WildBot = preload("res://tests/wild_bot.gd")
const LIMITS := {
	slide = 0.04, grip = 0.03, arm_back = 40.0, elbow_shut = 148.0, knee_wrong = 0.0, knee_shut = 150.0, run_fold = 128.0, hurt_spin = 65.0,
	arm_spin = 95.0, leg_spin = 75.0, body_spin = 62.0, cloth_low = 0.0, cape_in_body = 0.045, cape_rises = 0.0, left_grip = 0.06, hold = 58.0, cape_starts = 0.25, cape_rests = 0.08, skirt_torn = 4.0, foot_ahead = 0.25, roll_split = 0.0, foot_jumps = 0.45, crouched = 45.0, both_feet_up = 0.5, blade_grows = 1.6, cape_bunches = 0.0, gaze = 45.0, blade_low = 0.05, blade_in_body = 0.07, leg_stretch = 0.02,
	body_hops = 0.35, slow_start = 0.0, long_stop = 0.8, soft_hit = 0.0,
}
const RARE := {hurt_spin = 1, foot_jumps = 8, elbow_shut = 12, arm_back = 3, arm_spin = 30, leg_spin = 30, body_spin = 24, blade_in_body = 10, cape_in_body = 5, left_grip = 3, hold = 45}
const ACTS := ["idle", "run", "zigzag", "reverse", "strafe", "stop", "combo", "single", "heavy", "tap_heavy", "roll", "roll_combo", "shoot", "hurt", "run_hurt", "death"]

var main: Node3D
var worst := {}
var failures := 0
var tally := {}
var act_ := ""
var _hem := Vector3.ZERO
var bad := {}

var _last := {}


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	var asked := OS.get_cmdline_user_args()
	for act: String in ACTS:
		if asked.is_empty() or act in asked:
			_act(act)
	if asked.is_empty() or "bots" in asked:
		for game in 3:
			_play(game)
	for title: String in LIMITS:
		var found: Array = worst.get(title, [0.0, "never"])
		var ok: bool = bad.get(title, 0) <= RARE.get(title, 0)
		print("%s %-14s %8.3f of %.3f  %3d frames  %s" % ["ok  " if ok else "FAIL", title, found[0], LIMITS[title], bad.get(title, 0), found[1]])
		failures += int(not ok)
	for key: String in tally:
		print(key, " ", tally[key])
	print("FAILED %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _act(act: String) -> void:
	act_ = act
	main.restart(11)
	var hem: float = main.player._model.sheets[0].cloth.points[-1].y
	for i in 20:
		main.step(Bot.idle())
		_note("cape_starts", main.player._model.sheets[0].cloth.points[-1].y - hem, "%s %d, start" % [act, i])
	seed(11)
	main.titan._pause = 1 << 30
	main.titan._last = "rake"
	for i in 100:
		main.step(Bot.idle())
	main.player.position = Vector3(0, 0, -7 if act == "run" else 4)
	if act == "run":
		main.arena.columns.clear()
		main.arena.cars.clear()
	_last = {}
	for i in 220:
		var input := Bot.idle()
		input.aim = Vector3(0, 1, 40)
		if act not in ["hurt", "run_hurt", "death"]:
			main.player.safe = 2
		match act:
			"run":
				input.move = Vector2.from_angle(i * 0.01)
			"zigzag":
				input.move = [Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT, Vector2.UP][i / 14 % 4]
			"reverse":
				input.move = Vector2.LEFT if i / 20 % 2 == 0 else Vector2.RIGHT
			"strafe":
				input.move = Vector2.from_angle(i / 25 * 1.7)
				input.shoot_held = true
				main.player.ammo = 6
			"stop":
				input.move = Vector2.LEFT if i % 60 < 25 else Vector2.ZERO
			"combo":
				input.melee = i % 5 == 1
			"single":
				input.melee = i % 60 == 1
			"heavy":
				input.melee = i == 1
				input.melee_held = i < 100
			"tap_heavy":
				input.melee = i % 90 == 1
				input.melee_held = i % 90 < 34
			"roll":
				input.roll = i % 40 == 1
				input.move = Vector2.from_angle(i / 40 * 2.1)
			"roll_combo":
				input.roll = i % 34 == 20
				input.melee = i % 34 < 18 and i % 4 == 0
			"shoot":
				input.shoot = i % 24 == 1
				input.aim = Vector3(sin(i / 24 * 1.3) * 12.0, 1 + i / 24, 14)
				main.player.ammo = 6
			"hurt", "death", "run_hurt":
				input.move = Vector2.from_angle(i / 53 * 1.7) if act == "run_hurt" else Vector2.ZERO
				if i % 70 == 5 if act != "run_hurt" else i % 53 == 30:
					main.player.safe = 0
					main.player.health = 1 if act == "death" else 5
					main.hit_point(main.player.position + Vector3(1, 0, -1), 3.0, "test")
		main.step(input)
		_measure("%s %d" % [act, i])


func _play(game: int) -> void:
	act_ = ""
	main.restart(40 + game)
	seed(40 + game)
	var bot := WildBot.new()
	bot.rng.seed = 40 + game
	_last = {}
	for i in 2400:
		main.player.health = maxi(main.player.health, 3)
		main.step(bot.think(main))
		_measure("bot %d %d" % [game, i])
		if main.phase != main.Phase.FIGHT:
			return


func _note(title: String, value: float, when: String) -> void:
	if OS.has_environment("LOUD") and value > LIMITS[title]:
		var key := "%s %s" % [title, when.get_slice(", ", 1).get_slice(" ", 0)]
		tally[key] = [maxf(tally.get(key, [0.0, 0])[0], value), tally.get(key, [0.0, 0])[1] + 1, when]
	if not value <= LIMITS[title]:
		bad[title] = bad.get(title, 0) + 1
	if value > worst.get(title, [-INF])[0]:
		worst[title] = [value, when]


func _measure(when: String) -> void:
	var hero: Node3D = main.player
	var rig: Node3D = hero._model
	when = "%s, %s %.1f" % [when, rig._clip, rig._age]
	var now := {at = hero.position, clip = rig._clip, chest = rig.chest.basis, hips = rig.hips.basis}
	var into: Basis = rig.chest.basis.inverse()
	var fresh: bool = hero._shot_wait >= hero.SHOT_GAP - 1
	for k in 2:
		var side: float = [1.0, -1.0][k]
		var shoulder: Vector3 = rig.shoulders[k]
		var upper: Vector3 = (rig.elbows[k] - shoulder).normalized()
		var wrist: Vector3 = rig.palms[k] - rig._grips[k] * rig.PALM
		var fore: Vector3 = (wrist - rig.elbows[k]).normalized()
		var local := into * upper
		_note("arm_back", rad_to_deg(asin(clampf(-local.z, -1.0, 1.0))), "%s side %d" % [when, k])
		_note("elbow_shut", rad_to_deg(upper.angle_to(fore)), "%s side %d" % [when, k])
		now["upper%d" % k] = into * upper
		now["fore%d" % k] = into * fore
		var foot: RefCounted = rig.feet[k]
		var hip: Vector3 = rig.hips * Vector3(rig.HIP * side, 0, 0)
		var thigh: Vector3 = rig.knees[k] - hip
		var ankle: Vector3 = rig.frame("foot" + rig.SIDES[k]) * rig.SOLE
		var shin: Vector3 = ankle - rig.knees[k]
		_note("leg_stretch", absf(shin.length() - rig.LEG.y), "%s side %d" % [when, k])
		var knee: Vector3 = rig.knees[k] - hip.lerp(ankle, 0.5)
		_note("knee_wrong", -knee.dot((ankle - hip).normalized().cross(rig.hips.basis.x)), "%s side %d" % [when, k])
		_note("knee_shut", rad_to_deg(thigh.angle_to(shin)), "%s side %d" % [when, k])
		if act_ in ["run", "run_hurt"]:
			_note("run_fold", rad_to_deg(thigh.angle_to(shin)), "%s side %d" % [when, k])
		now["thigh%d" % k] = rig.hips.basis.inverse() * thigh.normalized()
		now["shin%d" % k] = rig.hips.basis.inverse() * shin.normalized()
		now["toe%d" % k] = rig.frame("toe" + rig.SIDES[k]).origin + hero.position
		now["down%d" % k] = foot.down
		now["ball%d" % k] = foot.ball - hero.position
		if act_ in ["roll", "stop", "run"] and _last.has("ball%d" % k):
			_note("foot_jumps", minf(_last["ball%d" % k].distance_to(now["ball%d" % k]), (_last["ball%d" % k] + _last.at).distance_to(foot.ball)), "%s side %d" % [when, k])
		if _last.get("down%d" % k, false) and foot.down:
			_note("slide", _last["toe%d" % k].distance_to(now["toe%d" % k]), "%s side %d" % [when, k])
	if rig._clip in ["move", "aim", "charge"] and rig._age > 20 and main.freeze == 0:
		for k in 2:
			var fore: Vector3 = (rig.palms[k] - rig._grips[k] * rig.PALM - rig.elbows[k]).normalized()
			if k == 1 or rig._hold > 0.99:
				_note("hold", absf(rad_to_deg(fore.angle_to(rig.blade_at.basis.y)) - 90.0), "%s side %d" % [when, k])
	if rig._clip.begins_with("swing") and rig._age > rig.Clips.CLIPS[rig._clip].cut[1] + 3:
		var tip_: Vector3 = rig.blade_at * Vector3(0, rig.BLADE * 0.85, 0) - rig.head.origin
		_note("gaze", rad_to_deg(rig.head.basis.z.angle_to(tip_)), when)
	now["step"] = hero.velocity.length()
	now["from"] = hero.position if act_ == "stop" and hero.velocity.length() > hero.RUN * 0.95 else _last.get("from", hero.position)
	now["head"] = rig.head.origin
	if act_ == "stop" and hero.state == hero.State.MOVE and rig._clip == "move":
		var beat: int = when.get_slice(" ", 1).to_int()
		if beat == 5:
			_note("slow_start", hero.RUN * 0.75 - hero.velocity.length(), when)
		elif beat == 50:
			_note("long_stop", hero.position.distance_to(now.from) + hero.velocity.length(), when)
	if act_ == "single" and hero.state == hero.State.SWING and hero._t == hero.SWINGS[hero._swing].hit and main.freeze == 0 and hero.safe == 0:
		_note("soft_hit", _last.step * 1.05 - now.step, when)
	if rig._clip == "roll" and rig._age == 0.0 and not _last.is_empty():
		_note("body_hops", _last.head.distance_to(now.head), when)
	_note("grip", rig.palms[1].distance_to(rig.blade_at.origin), when)
	if not _last.is_empty() and _last.at.distance_to(hero.position) < 2.3:
		if not fresh:
			_note("body_spin", rad_to_deg(Quaternion(_last.hips.orthonormalized()).angle_to(Quaternion(rig.hips.basis.orthonormalized()))), when)
			_note("body_spin", rad_to_deg(Quaternion(_last.chest.orthonormalized()).angle_to(Quaternion(rig.chest.basis.orthonormalized()))), when)
		for part: String in ["upper0", "fore0", "upper1", "fore1", "thigh0", "shin0", "thigh1", "shin1"]:
			if not (fresh and part[-1] == "1" and part[0] in "uf"):
				_note("leg_spin" if part[0] in "ts" else "arm_spin", rad_to_deg(_last[part].angle_to(now[part])), "%s %s" % [when, part])
				if act_ == "run_hurt" and part[0] in "ts":
					_note("hurt_spin", rad_to_deg(_last[part].angle_to(now[part])), "%s %s" % [when, part])
	if rig._hold > 0.99 and rig._clip in ["aim", "swing0", "swing1"]:
		_note("left_grip", rig.palms[0].distance_to(rig.blade_at * rig.POMMEL.lerp(rig.FOREGRIP, rig._fore)), when)
	var cape: PackedVector3Array = rig.sheets[0].cloth.points
	for i in range(rig.CAPE.x, cape.size()) if main.freeze == 0 else []:
		for part: Array in [[rig._waist.origin, rig.chest * Vector3(0, 0.12, 0), 0.165], [rig.hips * Vector3(-0.1, 0, 0), rig.hips * Vector3(0.1, 0, 0), 0.165]]:
			_note("cape_in_body", part[2] - Geometry3D.get_closest_point_to_segment(cape[i] - hero.position, part[0], part[1]).distance_to(cape[i] - hero.position), when)
	if act_ == "idle" and rig._clip == "move":
		if when.get_slice(" ", 1).to_int() > 90:
			_note("cape_rests", cape[-1].distance_to(_hem), when)
		_hem = cape[-1]
		_note("cape_bunches", 0.55 - cape[-1].distance_to(cape[-rig.CAPE.x]), when)
	if act_ in ["idle", "stop"] and rig._clip == "move" and hero.velocity.length() < 0.01:
		_note("cape_rises", cape[-1].y - rig.chest.origin.y - hero.position.y, when)
	if act_ == "run" and rig._run > 0.95 and when.get_slice(" ", 1).to_int() > 40:
		var ahead: Vector3 = hero.velocity.normalized()
		for k in 2:
			if rig.feet[k].down:
				_note("foot_ahead", (rig.feet[k].ball - hero.position - rig.hips.origin).dot(ahead), when)
				_note("crouched", rad_to_deg((rig.knees[k] - rig.hips * Vector3(rig.HIP * rig.feet[k].side, 0, 0)).angle_to(rig.frame("foot" + rig.SIDES[k]) * rig.SOLE - rig.knees[k])), when)
	if act_ == "roll" and rig._clip == "roll" and rig._age == hero.ROLL_FRAMES - 1.0:
		var split: float = (rig.feet[0].ball - rig.feet[1].ball).dot(hero.facing)
		_note("roll_split", 0.6 - split, when)
	var hem_: PackedVector3Array = rig.sheets[1].cloth.points
	var torn := 0
	for i in range(rig.SKIRT.x, hem_.size()):
		torn += int(hem_[i].distance_to(hem_[i - rig.SKIRT.x]) > rig.SKIRT_LONG / 3.0 * 2.2)
	_note("skirt_torn", torn, when)
	_note("both_feet_up", float(not rig.feet[0].down and not rig.feet[1].down) if act_ == "shoot" and rig._clip == "aim" else 0.0, when)
	for sheet: Node3D in rig.sheets:
		for point: Vector3 in sheet.cloth.points:
			_note("cloth_low", 0.03 - point.y, when)
	if hero._blade.visible:
		rig._process(0.0)
		_note("blade_grows", rig.blade.scale.y, when)
		var root_: Vector3 = rig.blade_at * Vector3(0, 0.3, 0)
		var tip: Vector3 = rig.blade_at * Vector3(0, rig.BLADE, 0)
		_note("blade_low", -(tip.y + hero.position.y), when)
		var parts := [[rig.hips.origin, rig.chest * Vector3(0, 0.25, 0), 0.13], [rig.head * Vector3(0, 0.1, 0), rig.head * Vector3(0, 0.3, 0), 0.17]]
		for k in 2:
			parts.append([rig.hips * Vector3(rig.HIP * (1 - 2 * k), 0, 0), rig.knees[k], 0.075])
			parts.append([rig.knees[k], rig.frame("foot" + rig.SIDES[k]).origin, 0.07])
		for part: Array in parts:
			var near := Geometry3D.get_closest_points_between_segments(root_, tip, part[0], part[1])
			_note("blade_in_body", part[2] - near[0].distance_to(near[1]), when)
	_last = now
