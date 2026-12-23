extends Node3D

const Build = preload("res://build.gd")
const Particles = preload("res://particles.gd")
const SLASH = preload("res://shaders/slash.gdshader")

const MAX_HEALTH := 5
const MAX_AMMO := 6
const SIZE := 1.25
const RADIUS := 0.35
const RUN := 11.4 / 60.0
const GRIP := 0.32
const ROLL_FRAMES := 24
const ROLL_SAFE := 14
const ROLL_PERFECT := 6
const ROLL_DISTANCE := 6.2
const BUFFER := 9
const HEAVY_HOLD := 12
const CHARGE_READY := 16
const CHARGE_FULL := 46
const CHARGE_LIMIT := 74
const COUNTER_FRAMES := 60
const REACH := 2.9
const LUNGE := 7.5
const LUNGE_SPEED := 1.25
const SHOT_GAP := 20
const AIM_FRAMES := 22
const HEAVY := 3
const TILTS := [0.35, -0.25, 0.9, 1.45]
const SWINGS := [
	{hit = 5, free = 8, end = 18, damage = 10.0, freeze = 7, clip = "1H_Melee_Attack_Slice_Diagonal", from = 0.24, pace = 2.4},
	{hit = 5, free = 8, end = 18, damage = 10.0, freeze = 7, clip = "1H_Melee_Attack_Slice_Horizontal", from = 0.06, pace = 2.4},
	{hit = 7, free = 11, end = 25, damage = 16.0, freeze = 12, clip = "1H_Melee_Attack_Chop", from = 0.36, pace = 2.4},
	{hit = 6, free = 24, end = 42, damage = 42.0, freeze = 14, clip = "2H_Melee_Attack_Chop", from = 0.62, pace = 2.4},
]

const ILLS := {cold = 200, fire = 96, lightning = 34, poison = 359, acid = 300}
const POISON_BEAT := 180
const POISON_CURE := 60
const CHILL := 0.55
const SKID := 0.045
const LUNGS := 44

enum State { MOVE, ROLL, SWING, CHARGE, DEAD }

var main: Node3D
var state := State.MOVE
var health := MAX_HEALTH
var ammo := MAX_AMMO
var velocity := Vector3.ZERO
var facing := Vector3.FORWARD
var safe := 0
var counter := 0
var ills := {}

var _t := 0
var _swing := 0
var _power := 0.0
var _squash := 0.0
var _held := 0
var _shot_wait := 0
var _aiming := 0
var _speed := Vector3.ZERO
var _roll_dir := Vector3.FORWARD
var _perfect := false
var _knock := Vector3.ZERO
var _buffer := {roll = 0, melee = 0, shoot = 0}
var _stride := 0.0
var _model: Node3D
var _anim: AnimationPlayer
var _slash: MeshInstance3D
var _slash_paint: ShaderMaterial
var _blade: Node3D
var _blaze: StandardMaterial3D
var _gather: GPUParticles3D
var _glow: OmniLight3D
var _skin: StandardMaterial3D
var _auras := {}
var _fumes := 0


func _ready() -> void:
	_model = load("res://assets/hero/hero.glb").instantiate()
	_model.scale = Vector3.ONE * SIZE
	add_child(_model)
	var skin := Build.paint(Color(1.12, 1.12, 1.12), false, Color.WHITE, 0.035)
	skin.albedo_texture = preload("res://assets/hero/hero_texture.png")
	_skin = skin
	for ill: String in ILLS:
		_auras[ill] = Particles.make("aura", 1.0, Build.hue(ill))
		_auras[ill].position = Vector3.UP
		_auras[ill].emitting = false
		add_child(_auras[ill])
	var behind := ShaderMaterial.new()
	behind.shader = preload("res://shaders/behind.gdshader")
	skin.next_pass.next_pass = behind
	var halo := behind.duplicate()
	halo.set_shader_parameter("tint", Vector3(1.0, 1.0, 1.0))
	halo.set_shader_parameter("grow", 0.05)
	halo.render_priority = -1
	behind.next_pass = halo
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = skin
	var cape := Build.paint(Color(1.12, 1.12, 1.12))
	cape.albedo_texture = skin.albedo_texture
	cape.disable_fog = true
	cape.cull_mode = BaseMaterial3D.CULL_DISABLED
	_model.find_child("Rogue_Cape", true, false).material_override = cape
	for spare in ["Knife_Offhand", "1H_Crossbow", "2H_Crossbow", "Knife", "Throwable"]:
		_model.find_child(spare, true, false).visible = false
	_blade = Build.parts("res://assets/hero/gunblade.glb").Blade
	_blade.get_node("BladeLine").material_override = Build.paint(Color.WHITE, true)
	_model.find_child("handslot_r", true, false).add_child(_blade)
	_blaze = Build.paint(Color(2.4, 0.3, 0.5, 0.99), true)
	_blade.get_node("BladeSkin").material_overlay = _blaze
	_gather = Particles.make("gather", 1.7, Color(1.6, 0.25, 0.4))
	_gather.emitting = false
	_gather.position = Vector3(0, 0.9, 0)
	_blade.add_child(_gather)
	_glow = OmniLight3D.new()
	_glow.light_color = Color("ff5a70")
	_glow.omni_range = 9.0
	_glow.position = Vector3(0, 2.0, 0)
	add_child(_glow)
	_anim = _model.find_child("AnimationPlayer", true, false)
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in ["Running_A", "Idle"]:
		_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_slash_paint = ShaderMaterial.new()
	_slash_paint.shader = SLASH
	_slash = Build.add(self, _crescent(), _slash_paint, Vector3(0, 1.3, 0))
	_slash.visible = false
	_play("Idle")


func press(input: Dictionary) -> void:
	for action: String in _buffer:
		if input[action]:
			_buffer[action] = BUFFER
	_held = _held + 1 if input.melee_held else 0


func tick(input: Dictionary) -> void:
	_t += 1
	safe = maxi(safe - 1, 0)
	counter = maxi(counter - 1, 0)
	_shot_wait = maxi(_shot_wait - 1, 0)
	_aiming = maxi(_aiming - 1, 0)
	var before := position
	var move := Vector3(input.move.x, 0, input.move.y).limit_length()
	var aim: Vector3 = Build.flat(input.aim - position)
	_suffer()
	if ills.has("lightning"):
		move = Vector3.ZERO
	match state:
		State.MOVE when ills.has("lightning"):
			_speed = Vector3.ZERO
		State.MOVE:
			var icy: bool = not main.hazards.pools("ice", position, 0.0).is_empty()
			_speed = _speed.lerp(move * RUN * (CHILL if ills.has("cold") else 1.0), SKID if icy else GRIP)
			position += _speed
			if _aiming > 0 and aim.length() > 0.3:
				_turn(aim)
			elif move.length() > 0.2:
				_turn(move)
			_try_actions(input, move, aim)
		State.ROLL:
			position += _roll_dir * (2.0 * ROLL_DISTANCE / ROLL_FRAMES) * (1.0 - (_t - 0.5) / ROLL_FRAMES)
			if _t >= ROLL_FRAMES:
				_enter(State.MOVE)
		State.SWING:
			_tick_swing(input, move, aim)
		State.CHARGE:
			_tick_charge(input, move, aim)
	position += _knock
	_knock *= 0.8
	position = main.keep_inside(position)
	velocity = position - before
	for action: String in _buffer:
		_buffer[action] = maxi(_buffer[action] - 1, 0)
	_pose()


func idle() -> void:
	if state == State.DEAD:
		_anim.advance(1.0 / 60.0)
		_glow.light_energy = 0.0
		_blaze.albedo_color.a = 0.0
	else:
		velocity = Vector3.ZERO
		_aiming = 0
		_enter(State.MOVE)
		_pose()


func charge() -> float:
	return clampf(float(_t - CHARGE_READY) / (CHARGE_FULL - CHARGE_READY), 0.0, 1.0) if state == State.CHARGE else 0.0


func burning() -> bool:
	return charge() >= 1.0 or state == State.SWING and _swing == HEAVY and _power >= 1.0


func lunge() -> float:
	return LUNGE + 4.0 * (_power if state == State.SWING and _swing == HEAVY else charge())


func rattle(amount: float) -> void:
	_model.position += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * amount


func choke() -> bool:
	_fumes += 2
	if _fumes < LUNGS or ills.has("poison"):
		return false
	_fumes = 0
	return true


func shake_off() -> void:
	if ills.has("poison"):
		ills.poison -= POISON_CURE
		if ills.poison <= 0:
			ills.erase("poison")


func _suffer() -> void:
	_fumes = maxi(_fumes - 1, 0)
	for ill: String in ills.keys():
		ills[ill] -= 1
		if ill == "poison" and ills.poison % POISON_BEAT == 0:
			main.wither("Poison", ill)
		elif ill == "fire" and ills.fire == 0:
			main.wither("Burns", ill)
		if ills[ill] <= 0:
			ills.erase(ill)


func is_untouchable() -> bool:
	return safe > 0 or (state == State.ROLL and _t <= ROLL_SAFE)


func hurt(from: Vector3, element := "") -> bool:
	if state == State.DEAD:
		return false
	if is_untouchable():
		if state == State.ROLL and _t <= ROLL_PERFECT and not _perfect:
			_perfect = true
			counter = COUNTER_FRAMES
			main.perfect_dodge()
		return false
	health = maxi(health - (0 if element == "poison" else 2 if ills.has("acid") else 1), 0)
	safe = 60
	if element == "fire":
		ills.erase("cold")
	if element != "":
		ills[element] = ILLS[element]
	_knock = (Build.flat(position - from).normalized() if position.distance_to(from) > 0.1 else -facing) * 0.5
	_speed = Vector3.ZERO
	_enter(State.DEAD if health <= 0 else State.MOVE)
	_play("Death_B" if state == State.DEAD else "Hit_A", 0.03, 1.4)
	_pose()
	return true


func take_aim(at: Vector3, mark: Vector3, armed: bool) -> void:
	if state != State.MOVE:
		_enter(State.MOVE)
	safe = 0
	var before := position
	position = position.move_toward(mark, RUN)
	velocity = position - before
	facing = Build.flat(velocity if velocity.length() > 0.02 else at - position).normalized()
	_aiming = AIM_FRAMES if armed and velocity.length() <= 0.02 else 0
	if _aiming > 0 and _anim.assigned_animation != "1H_Ranged_Aiming":
		_play("1H_Ranged_Aiming", 0.2)
	_pose()


func vault(from: Vector3, to: Vector3, u: float) -> void:
	if state != State.SWING:
		_swing = HEAVY
		_power = 1.0
		_enter(State.SWING)
		_play("2H_Melee_Attack_Chop", 0.05, 0.75)
	position = from.lerp(to, u) + Vector3.UP * 11.0 * u * (1.0 - u)
	facing = Build.flat(to - from).normalized()
	_t = 1 if u < 1.0 else 6
	_pose()


func land(from: Vector3, to: Vector3, u: float) -> void:
	if state == State.SWING:
		_enter(State.MOVE)
		_play("Jump_Idle", 0.1)
	position = from.lerp(to, u) + Vector3.UP * 6.0 * u * (1.0 - u)
	facing = Build.flat(from - to).normalized()
	velocity = Vector3.ZERO
	_aiming = AIM_FRAMES
	_pose()


func drop_blade() -> void:
	var copy: Node3D = _blade.duplicate()
	main.hazards.blade(copy, _blade.global_transform, position + Vector3(2.4, 0.9, 0.8))
	_blade.visible = false


func load_bullet() -> void:
	ammo = mini(ammo + 1, MAX_AMMO)


func _enter(next: State) -> void:
	if state == State.CHARGE:
		_gather.emitting = false
		main.sfx.stop("charge")
	state = next
	_t = 0


func _turn(way: Vector3) -> void:
	facing = facing.rotated(Vector3.UP, facing.signed_angle_to(way, Vector3.UP) * 0.45).normalized()


func _try_actions(input: Dictionary, move: Vector3, aim: Vector3) -> void:
	if _buffer.roll > 0:
		_buffer.roll = 0
		ills.erase("fire")
		_roll_dir = move.normalized() if move.length() > 0.2 else facing
		facing = _roll_dir
		_speed = _roll_dir * RUN
		_perfect = false
		_enter(State.ROLL)
		_play("Jump_Idle", 0.04)
		main.hazards.spray("step_dust", position, 1.4)
		main.hazards.spray("scarves", position + Vector3.UP, 1.0, Color.WHITE, -_roll_dir + Vector3.UP * 0.4)
		main.sfx.play("dash")
	elif _buffer.melee > 0:
		_start_swing(0, aim)
	else:
		_try_shot(input, aim)


func _try_shot(input: Dictionary, aim: Vector3) -> void:
	if not (input.shoot_held or _buffer.shoot > 0) or _shot_wait > 0 or ammo <= 0:
		return
	_buffer.shoot = 0
	ammo -= 1
	_shot_wait = SHOT_GAP
	_aiming = AIM_FRAMES
	if aim.length() > 0.3:
		facing = aim.normalized()
	_play("1H_Ranged_Shoot", 0.03, 2.0, 0.28)
	main.shoot(position + Vector3.UP * 1.5 + facing * 1.2, input.aim)


func _tick_charge(input: Dictionary, move: Vector3, aim: Vector3) -> void:
	position += move * RUN * 0.3
	var target: Dictionary = main.lock(position, aim)
	var way: Vector3 = Build.flat(target.pos - position) if not target.is_empty() else aim
	if way.length() > 0.3:
		_turn(way)
	if _t == CHARGE_READY:
		_anim.speed_scale = 0.12
	elif _t == CHARGE_FULL:
		main.charged(position + Vector3.UP * 2.6)
	if _buffer.roll > 0:
		_try_actions(input, move, aim)
	elif _t >= CHARGE_READY and (_held == 0 or _t >= CHARGE_LIMIT):
		_power = charge()
		_start_swing(HEAVY, aim)


func _start_charge() -> void:
	_held = 0
	_enter(State.CHARGE)
	_play(SWINGS[HEAVY].clip, 0.06, 2.1)
	_gather.emitting = true
	main.sfx.play("charge")


func _start_swing(index: int, aim: Vector3) -> void:
	_buffer.melee = 0
	_swing = index
	_enter(State.SWING)
	var target: Dictionary = main.lock(position, aim)
	if not target.is_empty() and Build.flat(target.pos - position).length() > 0.2:
		facing = Build.flat(target.pos - position).normalized()
	elif aim.length() > 0.3:
		facing = aim.normalized()
	if index != HEAVY:
		main.hazards.spray("step_dust", position, 1.6)
	_play(SWINGS[index].clip, 0.02, SWINGS[index].pace, SWINGS[index].from)
	main.sfx.play("swing_heavy" if index == HEAVY else "swing")
	if index == HEAVY:
		main.hazards.spray("scarves", position + Vector3.UP, 1.5, Color.WHITE, -facing)
		main.hazards.spray("dust_ring", position, 0.6)


func _tick_swing(input: Dictionary, move: Vector3, aim: Vector3) -> void:
	var s: Dictionary = SWINGS[_swing]
	_speed = Vector3.ZERO
	if _t <= s.hit:
		var target: Dictionary = main.lock(position, facing)
		var gap: float = Build.flat(target.pos - position).length() - target.radius - 1.1 if not target.is_empty() else 0.0
		if not target.is_empty() and gap > 0.1:
			facing = Build.flat(target.pos - position).normalized()
		position += facing * clampf(gap / (s.hit - _t + 1), 0.3 if _swing == HEAVY else 0.08, LUNGE_SPEED * (1.5 if _swing == HEAVY else 1.0))
	if _t == s.hit:
		var heavy := _swing == HEAVY
		var damage: float = s.damage * (2.0 if counter > 0 else 1.0) * (1.0 + _power if heavy else 1.0)
		if main.strike(position, facing, REACH + (0.8 if heavy else 0.0), damage, s.freeze + int(9.0 * _power) if heavy else s.freeze, heavy, _power, TILTS[_swing]):
			counter = 0
		_squash = 1.0 if heavy else 0.55
		_anim.speed_scale = 0.5
		if heavy:
			main.ground_slam(position + facing * 2.3, facing, _power)
	if _buffer.roll > 0 and (_t < s.hit - 1 or _t >= s.free):
		_try_actions(input, move, aim)
	elif _t < s.free:
		return
	elif _swing != HEAVY and _held >= HEAVY_HOLD:
		_start_charge()
	elif _buffer.melee > 0 and _t >= s.free + 2 and _swing < 2:
		_start_swing(_swing + 1, aim)
	elif _t >= s.end or (move.length() > 0.2 and _t >= s.free + 5 and _held == 0):
		_enter(State.MOVE)
	else:
		_try_shot(input, aim)


func _pose() -> void:
	var spin := smoothstep(0.0, 1.0, minf(_t / (ROLL_FRAMES - 5.0), 1.0)) * TAU if state == State.ROLL else 0.0
	var turn := Basis(Vector3.UP, atan2(facing.x, facing.z)) * Basis(Vector3.RIGHT, spin)
	var whip := 0.0
	if state == State.SWING and _swing != HEAVY:
		var s: Dictionary = SWINGS[_swing]
		whip = -0.8 * smoothstep(0.0, 0.4, float(_t) / s.hit) if _t < s.hit - 1 else 1.25 * (1.0 - smoothstep(float(s.free), float(s.end), float(_t)))
		turn = turn * Basis(Vector3.UP, whip * [1.0, -1.0, 0.25][_swing]) * Basis(Vector3.RIGHT, maxf(whip, 0.0) * [0.3, 0.26, 0.5][_swing] + minf(whip, 0.0) * 0.25)
	var middle := Vector3(0, 1.15, 0)
	_squash = maxf(_squash - 0.07, 0.0)
	var full := charge()
	var brace := clampf(_t / float(CHARGE_READY), 0.0, 1.0) if state == State.CHARGE else 0.0
	var leap := sin(PI * minf(float(_t) / SWINGS[HEAVY].hit, 1.0)) if state == State.SWING and _swing == HEAVY else 0.0
	var tall := 1.0 - 0.13 * brace - 0.24 * _squash + 0.16 * leap
	var stretch := Vector3(1.0 / sqrt(tall), tall, 1.0 / sqrt(tall)) * SIZE
	_model.transform = Transform3D(turn.scaled_local(stretch), middle - turn * middle + Vector3(0, leap * (1.3 + 1.6 * _power), 0))
	if full > 0.0:
		_model.position += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.05 * full
	var hot := full if state == State.CHARGE else (_power if state == State.SWING and _swing == HEAVY and _t < SWINGS[HEAVY].free else 0.0)
	var big := 1.0 + (0.45 if whip > 0.0 else 0.0) + 0.2 * brace + 0.55 * hot + (0.35 if leap > 0.0 else 0.0)
	_blade.scale = _blade.scale.lerp(Vector3(big, big, big), 0.35)
	_blaze.albedo_color.a = lerpf(_blaze.albedo_color.a, hot * 0.85, 0.3)
	_glow.light_energy = lerpf(_glow.light_energy, hot * 5.0, 0.3)
	if state == State.MOVE and safe < 44 and _aiming < AIM_FRAMES - 10:
		if velocity.length() > RUN * 0.25:
			_play("Running_A", 0.07, 1.55 * velocity.length() / RUN)
			_stride += velocity.length()
			if _stride > 2.6:
				_stride = 0.0
				main.sfx.play("run")
				main.hazards.spray("step_dust", position, 0.7)
		else:
			_play("Idle", 0.1)
	var hue := Color(1.12, 1.12, 1.12)
	for ill: String in _auras:
		_auras[ill].emitting = ills.has(ill) and state != State.DEAD
		if ills.has(ill):
			hue = hue.lerp(Build.hue(ill) * 1.3, 0.45)
	_skin.albedo_color = hue
	_anim.advance(1.0 / 60.0)
	var s: Dictionary = SWINGS[_swing]
	var age: float = (_t - s.hit + 2) / 11.0
	_slash.visible = state == State.SWING and age >= 0.0 and age <= 1.0
	_slash.basis = Basis(Vector3.UP, atan2(-facing.x, -facing.z)) * Basis(Vector3.BACK, TILTS[_swing]) * Basis().scaled(Vector3(-1.0 if _swing == 1 else 1.0, 1, 1) * (1.75 + 0.6 * _power if _swing == HEAVY else 1.35))
	_slash_paint.set_shader_parameter("age", clampf(age, 0.0, 1.0))
	_slash_paint.set_shader_parameter("tint", Build.ACT if counter > 0 else Build.CRIMSON)
	visible = safe == 0 or state == State.DEAD or (safe / 4) % 2 == 1


func _play(clip: String, blend := 0.05, pace := 1.0, from := 0.0) -> void:
	if _anim.current_animation == clip and from == 0.0 and _anim.get_animation(clip).loop_mode == Animation.LOOP_LINEAR:
		_anim.speed_scale = pace
		return
	_anim.play(clip, blend)
	_anim.speed_scale = pace
	_anim.seek(from)


func _crescent() -> ArrayMesh:
	var points := PackedVector3Array()
	var marks := PackedVector2Array()
	var steps := 28
	for i in steps:
		var quad: Array[Vector3] = []
		var spots: Array[Vector2] = []
		for k: int in [i, i + 1]:
			var u := float(k) / steps
			var out := Vector3(sin(lerpf(-1.9, 1.9, u)), 0, -cos(lerpf(-1.9, 1.9, u)))
			quad.append(out * (REACH - 1.7 * sin(PI * u)))
			quad.append(out * REACH)
			spots.append(Vector2(u, 0))
			spots.append(Vector2(u, 1))
		for k: int in [0, 1, 2, 2, 1, 3]:
			points.append(quad[k])
			marks.append(spots[k])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = marks
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
