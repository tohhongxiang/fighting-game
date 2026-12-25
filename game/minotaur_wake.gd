extends "res://minotaur_moves.gd"

const WAKE := {take = 24, strain = 64, brace = 86, heave = 100, free = 138, fall = 156, seek = 172, level = 206, hush = 222, breath = 244, roar = 258, end = 308, out = 334}
const SUNK := Vector3(2.6, 0.5, 9.6)
const CREAKS := [38, 52, 106, 116, 126]
const DOWN_BESIDE := Vector3(14.0, 1.3, 7.0)
const HAND_BESIDE := Vector3(8.4, 5.0, 4.8)
const POINTING := Vector3(4.8, 8.8, 9.2)
const ARM_LONG := 6.2
const LIFT_CHIN := 0.44

var _sunk := false


func greet() -> void:
	_bury()
	_attack = _awaken
	_t = 0
	_last = "roar"
	main.sfx.music(false)
	main._camera.cut(main.cinema.awaken)


func idle() -> void:
	_clock += 1
	_stand_easy()
	_bury()
	_lean_on_axe()
	_clear_sight(true)
	_settle()


func _bury() -> void:
	if _sunk:
		return
	_sunk = true
	_blade_low = SUNK.y
	_aim = frame.base() * SUNK
	main.hazards.crater(_aim, 2.2)
	main.hazards.scar("crack", _aim, frame.way(), 4.0)
	_blade_to = _aim
	_stand_easy()
	_lean_on_axe()
	_snap_still()


func _lean_on_axe() -> void:
	var breath := sin(_clock * 0.045)
	_sink_to = 1.3 + 0.14 * breath
	_slide_to = Vector3(0.5, 0, 0.5)
	_tilt_to = Vector3(0.06, 0, 0)
	_lean_to = Vector3(0.42 + 0.05 * breath, 0.12, -0.04)
	_look_to = Vector3(-0.42 + 0.04 * breath, -0.12, 0.05)
	_hold_sunk(6.8)
	frame.hands[0].goal = frame.base() * Vector3(-6.6, 4.7, 4.6)


func _hold_sunk(gap: float, up := Vector3.ZERO) -> void:
	var hand := frame.hands[1]
	_normal_to = frame.base().basis.x
	_blade_driven = true
	_blade = _aim + up
	_blade_to = _blade
	hand.driven = true
	hand.goal = _on_haft(_blade, gap)
	hand.pos = hand.pos.lerp(hand.goal, 0.3)


func _awaken(t: int) -> bool:
	var watched: bool = main._camera.shot.is_valid() and not main._camera._leaving
	_speed *= 0.8
	if t < WAKE.free:
		_pull_at_axe(t)
	elif t < WAKE.seek:
		_swing_past(t)
	elif t < WAKE.end:
		_point_axe(t)
	if t == WAKE.free or not watched and _sunk:
		_break_out()
	_clear_sight(watched and t < WAKE.end)
	if t < WAKE.end and watched:
		return false
	if watched:
		main.curtain()
	main.sfx.music(true)
	return t >= WAKE.out or not watched and t < WAKE.end


func _pull_at_axe(t: int) -> void:
	var tries := smoothstep(WAKE.take, WAKE.strain - 8.0, t) * (1.0 - smoothstep(WAKE.strain - 4.0, WAKE.strain + 8.0, t))
	var loads := smoothstep(WAKE.brace - 8.0, WAKE.heave - 2.0, t)
	var heaves := pow(clampf((t - float(WAKE.heave)) / (WAKE.free - WAKE.heave), 0.0, 1.0), 1.6)
	var pull := maxf(tries * 0.4, heaves)
	var spent := smoothstep(WAKE.strain - 4.0, WAKE.strain + 6.0, t) * (1.0 - loads)
	var take := smoothstep(0.0, WAKE.take, t)
	_both = t > 6
	_choke = 2.5
	_pace = 0.16 if spent == 0.0 else 0.13
	_damp = LOOSE if spent > 0.0 else CALM
	_sink_to = lerpf(1.3, 2.1, take) + 0.6 * loads - 0.4 * tries - 1.5 * heaves
	_slide_to = Vector3(0.5 - 0.3 * take, 0, 0.5 + 0.5 * take + 0.6 * loads - 1.6 * tries - 4.2 * heaves)
	_tilt_to = Vector3(0.06 + 0.1 * take - 0.12 * tries - 0.42 * heaves, 0, 0)
	_lean_to = Vector3(0.42 + 0.22 * take - 0.06 * loads - 0.3 * tries - 0.54 * heaves, 0.0, 0.03 * sin(t * 0.9) * pull)
	_look_to = Vector3(-0.42 - 0.12 * take - 0.22 * maxf(loads, spent) + 0.1 * pull, 0.16 * sin(t * 0.3) * spent, 0.09 * sin(t * 1.3) * pull)
	_jaw_to = 0.1 + 0.35 * pull + 0.25 * spent
	_heat = maxf(_heat, heaves)
	_hold_sunk(6.4, Vector3.UP * (0.25 * tries + 0.7 * heaves * heaves) + _tremble(0.05 * tries + 0.16 * heaves))
	if t == 8:
		main.sfx.play("groan")
	if pull > 0.1 and t % (8 if heaves == 0.0 else 5) == 0:
		main.strain(_aim, pull)
	if t in CREAKS:
		var turn := 2.4 * CREAKS.find(t)
		main.hazards.scar("crack" if t < WAKE.brace else "split", _aim + Vector3(sin(turn), 0, cos(turn)) * 2.4, Vector3(sin(turn), 0, cos(turn)), 3.2 + 0.03 * t)
		main.sfx.play("crumble")
	if t == WAKE.strain:
		main.hazards.spray("steam", frame.on_head(Frame.RING), 1.4, Color.WHITE, frame.way() + Vector3.DOWN * 0.3)
		main.sfx.play("hiss")
	if t == WAKE.brace:
		_plant(frame.feet[0], frame.base() * Vector3(-2.4, 0, 5.2), 12, 2.4, WAKE.free - WAKE.brace - 12)
	if t == WAKE.heave:
		main.sfx.play("cry")


func _break_out() -> void:
	_sunk = false
	_blade_low = BLADE_LOW
	_both = false
	main.tear(_aim)
	main.arena._burst("WallA", Transform3D(frame.base().basis * 0.62, _aim - frame.way()), _aim - frame.way() * 3.0, 0.8)
	main.sfx.play("wreck")
	frame.hands[1].from = frame.hands[1].pos
	_blade_from = _blade


func _swing_past(t: int) -> void:
	var base := frame.base()
	var hand := frame.hands[1]
	var run := clampf(float(t - WAKE.free + 1) / (WAKE.fall - WAKE.free), 0.0, 1.0)
	var u := pow(run, 1.25)
	var lies := smoothstep(WAKE.fall, WAKE.fall + 8.0, t)
	_pace = 0.2
	_damp = LOOSE
	_choke = 2.5
	_sink_to = lerpf(0.1, 1.5, u) + 0.8 * lies
	_slide_to = Vector3(1.7 * u, 0, -1.6)
	_tilt_to = Vector3(-0.16 * (1.0 - u), 0.28 * u, -0.1 * u)
	_lean_to = Vector3(lerpf(-0.32, 0.18, u) + 0.16 * lies, 0.66 * u, -0.16 * u)
	_look_to = Vector3(-0.3, -0.1 - 0.75 * smoothstep(WAKE.fall + 2.0, WAKE.seek, t), 0)
	_jaw_to = 0.4
	_normal_to = base.basis.x.lerp(Vector3.UP, u)
	_blade_driven = true
	hand.driven = true
	_blade = _blade_from.bezier_interpolate(base * Vector3(3.0, 15.0, 11.0), base * Vector3(12.0, 18.0, 7.0), base * DOWN_BESIDE, u)
	hand.pos = hand.from.bezier_interpolate(base * Vector3(4.5, 9.5, 6.5), base * Vector3(8.6, 9.6, 4.6), base * HAND_BESIDE, u)
	frame.hands[0].goal = base * Vector3(-10.4, 8.6, 3.0)
	frame.hands[0].gain = 1.8
	frame.hands[0].open_to = 0.8
	if t < WAKE.fall:
		_push += base.basis * Vector3(0.05, 0, -0.07) * u
	if t == WAKE.free + 2:
		_plant(frame.feet[0], base * Vector3(-3.8, 0, -1.4), 11, 1.4, 20, -0.2)
	if t == WAKE.free + 10:
		_plant(frame.feet[1], base * Vector3(6.0, 0, -2.6), 10, 1.8, 24, 0.4)
		main.sfx.play("swing_heavy")
	if t == WAKE.fall:
		_bob += 0.7
		main.hazards.impact(Build.flat(_blade), 1.0)
		main.hazards.scar("claw", Build.flat(_blade), base.basis.x, 3.0)
		main.jolt(0.4, Vector3.DOWN)
		main.sfx.play("land")
		main.sfx.play("scrape")


func _point_axe(t: int) -> void:
	var base := frame.base()
	var hand := frame.hands[1]
	var up := smoothstep(WAKE.seek, WAKE.level, t)
	var dips := sin((t - WAKE.level) * 0.24) * exp(-(t - WAKE.level) * 0.09) if t > WAKE.level else 0.0
	var breath := smoothstep(WAKE.breath, WAKE.roar - 3.0, t) * (1.0 - smoothstep(WAKE.roar - 3.0, WAKE.roar + 3.0, t))
	var roars := smoothstep(WAKE.roar - 3.0, WAKE.roar + 8.0, t)
	var k := t - int(WAKE.roar)
	var heave := roars * sin(k * 0.34)
	var shake := roars * sin(k * 1.1)
	_pace = lerpf(0.13, 0.24, smoothstep(WAKE.breath, WAKE.roar, t))
	_damp = CALM if t < WAKE.breath else LOOSE
	_sink_to = lerpf(2.3, 0.9, up) - 0.6 * breath + 0.8 * roars + 0.12 * heave
	_slide_to = Vector3(lerpf(1.7, 0.0, up), 0, lerpf(-1.6, 0.4, up) - 1.6 * breath + 3.0 * roars)
	_tilt_to = Vector3(0.05 * up - 0.12 * breath + 0.12 * roars, lerpf(0.28, -0.08, up), -0.1 * (1.0 - up))
	_lean_to = Vector3(lerpf(0.34, 0.2, up) - 0.4 * breath + 0.5 * roars + 0.05 * heave, lerpf(0.66, -0.22, up) + 0.03 * shake, -0.16 * (1.0 - up) + 0.03 * shake)
	_look_to = _gaze(LIFT_CHIN * roars) + Vector3(-0.12 * breath, lerpf(-0.85, 0.2, up) + 0.05 * shake, 0.04 * shake)
	_jaw_to = 0.06 + 0.6 * roars + 0.05 * heave
	_heat = maxf(up * 0.5, roars)
	frame.blown = roars * (1.25 + 0.12 * shake)
	_axe_heat = roars
	_normal_to = Vector3.UP
	_blade_driven = true
	hand.driven = true
	var held := base * (POINTING + Vector3(0.5, 0.4, -1.2) * breath + Vector3(2.4, -2.9, -0.8) * roars) + Vector3.DOWN * 0.5 * dips
	var way: Vector3 = (main.player.position + Vector3.UP * 1.2 - held).normalized()
	var point := held + way * ARM_LONG + Vector3.DOWN * 1.4 * dips + _tremble(0.05 + 0.05 * roars) * up
	hand.pos = (base * HAND_BESIDE).bezier_interpolate(base * Vector3(10.4, 4.6, 4.0), base * Vector3(8.4, 6.6, 8.4), held, up)
	_blade = (base * DOWN_BESIDE).bezier_interpolate(base * Vector3(14.5, 1.2, 10.0), base * Vector3(11.0, 1.8, 15.0), point, up)
	frame.hands[0].goal = base * Vector3(-8.6, 5.0, 2.4).lerp(Vector3(-11.6, 6.4 + 0.5 * heave, 4.6), roars)
	frame.hands[0].gain = 1.0 + roars
	frame.hands[0].open_to = 0.9 * roars
	if t == WAKE.seek + 4:
		_plant(frame.feet[1], base * Vector3(4.4, 0, 2.8), 15, 1.4, 60, 0.1)
		main.hazards.grind("axe", Build.flat(_blade), 1.0, Build.DANGER)
		main.sfx.play("scrape")
	if t == WAKE.breath:
		main.sfx.play("hiss")
	if t == WAKE.roar - 4:
		_plant(frame.feet[0], base * Vector3(-4.2, 0, 3.6), 7, 1.6, 50, -0.1)
	if k == 0:
		main.jolt(0.7)
		main._camera.zoom = -5.0
		main.hazards.tremor(Build.flat(ankle()), 34.0, 46)
		main.sfx.play("roar")
		main.sfx.play("cry")
		main.sfx.play("land")
		main.sfx.music(true)
	if roars > 0.5 and k % 4 == 0:
		var out := (frame.head.basis * frame._face.basis.z).normalized()
		main.hazards.spray("spatter", frame.on_head(Vector3(0, -0.8, 4.4)), 1.6, Color.WHITE, out)
		main.hazards.spray("steam", frame.on_head(Vector3(0, -0.6, 4.0)), 0.7, Color.WHITE, out)
		main.player.gust(ankle(), 0.3)
		main.jolt(0.26)


func _gaze(lift: float) -> Vector3:
	var face := ankle()
	var gap: Vector3 = main._camera.position - face if main._camera.shot.is_valid() else main.player.position - face
	return Vector3(clampf(atan2(-gap.y, Build.flat(gap).length()) - lift - Frame.NOD - _tilt_to.x - _lean_to.x, -1.15, 0.3), 0, 0)
