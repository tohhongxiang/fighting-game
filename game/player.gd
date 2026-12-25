extends Node3D

const Build = preload("res://build.gd")
const Particles = preload("res://particles.gd")
const Rig = preload("res://hero_rig.gd")

const MAX_HEALTH := 5
const MAX_AMMO := 6
const RADIUS := 0.35
const RUN := 11.4 / 60.0
const GRIP := 0.32
const ROLL_FRAMES := 24
const ROLL_SAFE := 14
const ROLL_PERFECT := 6
const ROLL_DISTANCE := 6.2
const ROLL_OUT := 0.1
const BUFFER := 9
const HEAVY_HOLD := 12
const CHARGE_READY := 16
const CHARGE_FULL := 46
const CHARGE_LIMIT := 74
const COUNTER_FRAMES := 60
const REACH := 2.9
const MARK := 1.0
const REEL := 3.0
const NEAR_SHOT := 3.5
const HIGH_SHOT := 3.0
const LUNGE := 7.5
const LUNGE_SPEED := 1.9
const PUSH := [0.01, 0.02, 0.05, 0.15, 0.3]
const STEP := 0.55
const SHOT_GAP := 20
const AIM_FRAMES := 22
const HEAVY := 3
const TILTS := [0.35, -0.25, 0.9, 1.45]
const SWINGS := [
	{hit = 8, free = 10, end = 21, damage = 10.0, freeze = 7},
	{hit = 8, free = 10, end = 21, damage = 10.0, freeze = 7},
	{hit = 11, free = 14, end = 30, damage = 16.0, freeze = 12},
	{hit = 9, free = 27, end = 45, damage = 42.0, freeze = 14},
]

const ILLS := {cold = 200, fire = 96, lightning = 34, poison = 359, acid = 300, stone = 45}
const POISON_BEAT := 180
const POISON_CURE := 60
const CHILL := 0.55
const SKID := 0.045
const LUNGS := 44
const STAGGER := 44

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
var _held := 0
var _shot_wait := 0
var _aiming := 0
var _speed := Vector3.ZERO
var _roll_dir := Vector3.FORWARD
var _perfect := false
var _knock := Vector3.ZERO
var _buffer := {roll = 0, melee = 0, shoot = 0}
var _gaze := Vector3.INF
var _fired := false
var _model: Rig
var _blade: Node3D
var _blaze: StandardMaterial3D
var _gather: GPUParticles3D
var _fire: ShaderMaterial
var _flames: Array[Node3D] = []
var _embers: GPUParticles3D
var _burn := 0.0
var _glow: OmniLight3D
var _mark := Node3D.new()
var _auras := {}
var _fumes := 0


func _ready() -> void:
	_model = Rig.new()
	add_child(_model)
	_blade = _model.blade
	for ill: String in ILLS:
		_auras[ill] = Particles.make("aura", 1.0, Build.hue(ill))
		_auras[ill].position = Vector3.UP
		_auras[ill].emitting = false
		add_child(_auras[ill])
	var behind := ShaderMaterial.new()
	behind.shader = preload("res://shaders/behind.gdshader")
	var halo := behind.duplicate()
	halo.set_shader_parameter("tint", Vector3(1.0, 1.0, 1.0))
	halo.set_shader_parameter("grow", 0.05)
	halo.render_priority = -1
	behind.next_pass = halo
	for paint in _model.paints:
		paint.next_pass.next_pass = behind
	_blaze = Build.paint(Color(2.4, 0.3, 0.5, 0.99), true)
	_blade.material_overlay = _blaze
	_gather = Particles.make("gather", 1.7, Color(1.6, 0.25, 0.4))
	_gather.emitting = false
	_gather.position = Vector3(0, 1.1, 0)
	_blade.add_child(_gather)
	_fire = Build.ramp(preload("res://shaders/blaze.gdshader"), "fire")
	for i in 6:
		var size := 0.75 + 0.3 * sin(i * 2.4)
		_flames.append(Build.add(_blade, QuadMesh.new(), _fire, Vector3(0, 0.62 + 0.25 * i, 0.06 * sin(i * 1.7))))
		_flames[i].scale = Vector3(size * 0.72, size, 1)
	_embers = Particles.make("embers", 0.35)
	_embers.position = Vector3(0, 1.3, 0)
	_embers.emitting = false
	_blade.add_child(_embers)
	_glow = OmniLight3D.new()
	_glow.light_color = Color("ff5a70")
	_glow.omni_range = 9.0
	_glow.position = Vector3(0, 2.0, 0)
	add_child(_glow)
	var dark := Build.paint(Color(0.05, 0.04, 0.1, 0.55), true)
	var pale := Build.paint(Color(1.25, 1.25, 1.2, 0.9), true)
	for line: Array in [[Vector2(MARK - 0.12, MARK + 0.12), dark, 0.05], [Vector2(MARK - 0.05, MARK + 0.05), pale, 0.07]]:
		Build.add(_mark, Build.hoop(line[0].x, line[0].y), line[1], Vector3(0, line[2], 0)).scale.y = 0.05
	var tip := PrismMesh.new()
	tip.size = Vector3(0.62, 0.62, 0.02)
	for line: Array in [[1.35, dark, 0.05], [1.0, pale, 0.07]]:
		Build.add(_mark, tip, line[1], Vector3(0, line[2], MARK + 0.45), Vector3(PI / 2.0, 0, 0)).scale *= line[0]
	add_child(_mark)
	_pose()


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
	_gaze = input.aim
	_suffer()
	if ills.has("lightning") or ills.has("stone"):
		move = Vector3.ZERO
	match state:
		State.MOVE when ills.has("lightning") or ills.has("stone"):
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
			position += _roll_dir * (ROLL_OUT + 2.0 * (ROLL_DISTANCE / ROLL_FRAMES - ROLL_OUT) * (1.0 - (_t - 0.5) / ROLL_FRAMES))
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
		_t += 1
		_glow.light_energy = 0.0
		_blaze.albedo_color.a = 0.0
		_pose()
	else:
		velocity = Vector3.ZERO
		_aiming = 0
		_gaze = Vector3.INF
		_enter(State.MOVE)
		_pose()


func charge() -> float:
	return clampf(float(_t - CHARGE_READY) / (CHARGE_FULL - CHARGE_READY), 0.0, 1.0) if state == State.CHARGE else 0.0


func burning() -> bool:
	return charge() >= 1.0 or state == State.SWING and _swing == HEAVY and _power >= 1.0


func lunge() -> float:
	return LUNGE + 4.0 * (_power if state == State.SWING and _swing == HEAVY else charge())


func muzzle() -> Vector3:
	return _model.muzzle(_gaze)


func rattle(amount: float) -> void:
	_model.drift(0.03)
	_model.position = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * amount


func gust(from: Vector3, power: float) -> void:
	var gap := position - from + Vector3.UP * 0.5
	_model.blow(gap.normalized() * power / maxf(gap.length() * 0.12, 1.0))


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
	_pose()
	_model.flinch()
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
	_gaze = at
	_pose()


func vault(from: Vector3, to: Vector3, u: float) -> void:
	if state != State.SWING:
		_swing = HEAVY
		_power = 1.0
		_enter(State.SWING)
	position = from.lerp(to, u) + Vector3.UP * 11.0 * u * (1.0 - u)
	facing = Build.flat(to - from).normalized()
	_pose("vault", 30.0 * u)


func land(from: Vector3, to: Vector3, u: float) -> void:
	if state == State.SWING:
		_enter(State.MOVE)
	position = from.lerp(to, u) + Vector3.UP * 6.0 * u * (1.0 - u)
	facing = Build.flat(from - to).normalized()
	velocity = Vector3.ZERO
	_pose("land", 30.0 * u)


func blade_at() -> Transform3D:
	return _model.blade_at


func drop_blade() -> void:
	var copy: Node3D = _blade.duplicate()
	main.hazards.blade(copy, Transform3D(Basis.IDENTITY, position) * _model.blade_at, position + Vector3(2.4, 0.9, 0.8))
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
		_speed = _roll_dir * ROLL_OUT
		_perfect = false
		_enter(State.ROLL)
		main.hazards.spray("step_dust", position, 1.4)
		main.hazards.spray("scarves", position + Vector3.UP, 1.0, Color.WHITE, -_roll_dir + Vector3.UP * 0.4)
		main.sfx.play("dash")
	elif _buffer.melee > 0:
		_start_swing(0, aim)
	else:
		_try_shot(input, aim)


func _try_shot(input: Dictionary, aim: Vector3) -> void:
	if ammo <= 0 and input.shoot:
		main.sfx.play("dry")
	if not (input.shoot_held or _buffer.shoot > 0) or _shot_wait > 0 or ammo <= 0:
		return
	_buffer.shoot = 0
	ammo -= 1
	_shot_wait = SHOT_GAP
	_aiming = AIM_FRAMES
	if aim.length() > 0.3:
		facing = aim.normalized()
	main.shoot(muzzle(), input.aim if aim.length() > NEAR_SHOT or input.aim.y > HIGH_SHOT else input.aim + facing * NEAR_SHOT)
	_fired = true


func _tick_charge(input: Dictionary, move: Vector3, aim: Vector3) -> void:
	position += move * RUN * 0.3
	var target: Dictionary = main.lock(position, aim)
	var way: Vector3 = Build.flat(target.pos - position) if not target.is_empty() else aim
	if way.length() > 0.3:
		_turn(way)
	if _t == CHARGE_FULL:
		main.charged(position + Vector3.UP * 2.6)
	if _buffer.roll > 0:
		_try_actions(input, move, aim)
	elif _t >= CHARGE_READY and (_held == 0 or _t >= CHARGE_LIMIT):
		_power = charge()
		_start_swing(HEAVY, aim)


func _start_charge() -> void:
	_held = 0
	_enter(State.CHARGE)
	_gather.emitting = true
	main.sfx.play("charge")


func _start_swing(index: int, aim: Vector3) -> void:
	_buffer.melee = 0
	_swing = index
	_aiming = 0
	_enter(State.SWING)
	var target: Dictionary = main.lock(position, aim)
	if not target.is_empty() and Build.flat(target.pos - position).length() > 0.2:
		facing = Build.flat(target.pos - position).normalized()
	elif aim.length() > 0.3:
		facing = aim.normalized()
	if index != HEAVY:
		main.hazards.spray("step_dust", position, 1.6)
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
		var left: int = s.hit - _t
		var part: float = 1.0 / maxf(left, 1.0) if left < 4 else PUSH[clampi(_t - 1, 0, 4)]
		position += facing * clampf(gap * part, (2.4 if _swing == HEAVY else STEP) / s.hit, LUNGE_SPEED * (1.4 if _swing == HEAVY else 1.0))
	elif _t <= s.hit + 4:
		position += facing * 0.05 * (s.hit + 5 - _t) / 4.0
	if _t == s.hit:
		var heavy := _swing == HEAVY
		var damage: float = s.damage * (2.0 if counter > 0 else 1.0) * (1.0 + _power if heavy else 1.0)
		if main.strike(position, facing, REACH + (0.8 if heavy else 0.0), damage, s.freeze + int(9.0 * _power) if heavy else s.freeze, heavy, _power, TILTS[_swing]):
			counter = 0
		if heavy:
			main.ground_slam(position + facing * 2.3, facing, _power)
	if _buffer.roll > 0 and (_t < s.hit - 1 or _t >= s.free):
		_try_actions(input, move, aim)
	elif _t < s.free:
		return
	elif _swing != HEAVY and _held >= HEAVY_HOLD:
		_start_charge()
	elif _buffer.melee > 0 and _t >= s.free + 1 and _swing < 2:
		_start_swing(_swing + 1, aim)
	elif _t >= s.end or (move.length() > 0.2 and _t >= s.free + 5 and _held == 0):
		_enter(State.MOVE)
	else:
		_try_shot(input, aim)


func _pose(scene := "", age := 0.0) -> void:
	var clip := scene if scene != "" else _clip()
	var striking := state == State.SWING and _swing == HEAVY
	var full := charge()
	var hot := full if state == State.CHARGE else (_power if striking and _t < SWINGS[HEAVY].free else 0.0)
	_model.swell = lerpf(_model.swell, 1.0 + 0.3 * hot, 0.35)
	_blaze.albedo_color.a = lerpf(_blaze.albedo_color.a, hot * 0.85, 0.3)
	if burning():
		_gather.emitting = false
	_embers.emitting = burning()
	_burn = move_toward(_burn, float(burning()), 0.12)
	_fire.set_shader_parameter("power", _burn)
	for flame in _flames:
		flame.visible = _burn > 0.0
	_glow.light_energy = lerpf(_glow.light_energy, hot * 5.0, 0.3)
	_model.paint_trail(Build.ACT if counter > 0 else Build.CRIMSON, _power if striking else 0.0)
	_model.position = Vector3.ZERO
	_mark.visible = scene == "" and state != State.DEAD and _gaze != Vector3.INF
	_mark.position.y = -position.y
	if _mark.visible:
		_mark.rotation.y = atan2(_gaze.x - position.x, _gaze.z - position.z)
	_model.step(clip, age if scene != "" else 60.0 + REEL - safe if clip == "hurt" else float(_t), position, facing, _gaze)
	if _fired:
		_model.kick(_gaze)
		_fired = false
	if _model.landed and state == State.MOVE:
		main.sfx.play("run")
		main.hazards.spray("step_dust", position, 0.7)
	var hue := Color.WHITE
	for ill: String in _auras:
		_auras[ill].emitting = ills.has(ill) and state != State.DEAD
		if ills.has(ill):
			hue = Color(0.5, 0.51, 0.52) if ill == "stone" else hue.lerp(Build.hue(ill) * 1.3, 0.45)
	for paint in _model.paints:
		paint.set_shader_parameter("tint", Vector3(hue.r, hue.g, hue.b))
	for sheet in _model.sheets:
		sheet.paint.set_shader_parameter("tint", Vector3(hue.r, hue.g, hue.b))
	visible = safe == 0 or safe > STAGGER or state == State.DEAD or (safe / 4) % 2 == 1


func _clip() -> String:
	match state:
		State.ROLL:
			return "roll"
		State.SWING:
			return "aim" if _aiming > 0 and _t >= SWINGS[_swing].free else "swing%d" % _swing
		State.CHARGE:
			return "charge"
		State.DEAD:
			return "death"
	if safe > STAGGER:
		return "hurt"
	return "aim" if _aiming > 0 else "move"
