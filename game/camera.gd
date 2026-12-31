extends Camera3D

const SPOT := Vector3(0, 22.0, 28.5)
const TILT := -0.355
const FOV := 45.0
const START := Vector3(0, 0, 8)
const OVER := Vector3(0, 40.0, 19.0)
const OVER_TILT := -1.05
const BLEND_FRAMES := 55.0
const SHAKE_MOST := 0.75
const KICK_MOST := 1.1
const BODY := 12.0
const PULL := 0.07
const BLUR_LEAST := 0.004
const REARS := 0.7

var main: Node3D
var shot := Callable()
var cine := 0.0
var zoom := 0.0
var title := 1.0

var _leaving := false
var _clock := 0
var _view := START
var _shake := 0.0
var _vista := 0.0
var _over := 0.0
var _kick := Vector3.ZERO
var _noise := FastNoiseLite.new()
var _sharp := Vector3(20.0, 60.0, 0.05)


func _ready() -> void:
	fov = FOV
	far = 400.0
	_noise.frequency = 0.09
	attributes = CameraAttributesPractical.new()


func leave() -> void:
	_leaving = shot.is_valid()


func reset() -> void:
	_leaving = false
	_view = START
	shot = Callable()
	cine = 0.0
	_clock = 0
	_shake = 0.0
	_vista = 0.0
	_over = 0.0
	_kick = Vector3.ZERO
	_sharp = Vector3.ZERO


func cut(to: Callable) -> void:
	shot = to
	_leaving = false
	cine = 1.0
	_sharp = Vector3.ZERO
	tick()


func jolt(power: float, way: Vector3) -> void:
	_shake = minf(maxf(_shake, power) + power * 0.15, SHAKE_MOST)
	_kick = (_kick + way * 0.6).limit_length(KICK_MOST)


func tick() -> void:
	_clock += 1
	_shake = maxf(_shake - 0.032, 0.0)
	_kick *= 0.78
	zoom *= 0.86
	title = move_toward(title, 1.0 if main.phase == main.Phase.START else 0.0, 0.022)
	var hero: Vector3 = main.player.position
	_view = _view.lerp(Vector3(hero.x * 0.58 + main.titan.center().x * 0.15, 0, hero.z + main.player.velocity.z * 6.0), 0.09)
	var blend := smoothstep(0.0, 1.0, title)
	_vista = move_toward(_vista, 1.0 if main.titan.clinging() else REARS if main.titan.rears() else 0.0, 0.022)
	var high := smoothstep(0.0, 1.0, _vista)
	var him: Vector3 = main.titan.center() - hero
	var blocked := smoothstep(-8.0, 1.0, him.z) * smoothstep(main.stage.overhead, main.stage.overhead - 10.0, absf(him.x)) if main.stage.has("overhead") and main.titan.fallen == 0 else 0.0
	_over = move_toward(_over, blocked, 0.012 if blocked > _over else 0.006)
	var place := Transform3D(Basis.from_euler(Vector3(lerpf(lerpf(TILT, -0.19, high), OVER_TILT, _over), 0, 0).lerp(Vector3(main.stage.get("gaze", 0.2), -0.34, 0), blend)), (_view + SPOT.lerp(OVER, _over) * main.stage.back).lerp(Vector3(-8.5 + 0.7 * sin(_clock * 0.006), 2.4, 10.5), blend))
	var wide := lerpf(FOV + 16.0 * high + zoom * 0.6 - 5.0 * main.player.charge(), 52.0, blend)
	var calm := 1.0
	var sharp := _in_play(place, blend)
	if shot.is_valid():
		cine = move_toward(cine, 0.0 if _leaving else 1.0, 1.0 / BLEND_FRAMES)
		var scene: Dictionary = shot.call()
		var part := smoothstep(0.0, 1.0, cine)
		place = place.interpolate_with(Transform3D(Basis.looking_at(scene.to - scene.from), scene.from), part)
		wide = lerpf(wide, scene.fov + zoom * 0.4, part)
		calm = 1.0 - 0.72 * part
		sharp = sharp.lerp(_in_scene(place, scene.to) * Vector3(1, 1, float(not scene.has("deep"))), part)
		if _leaving and cine <= 0.0:
			shot = Callable()
			_leaving = false
	if main.full_effects:
		var power := _shake * _shake * calm
		var sway := Vector3(_noise.get_noise_2d(_clock * 9.0, 0), _noise.get_noise_2d(_clock * 9.0, 90), _noise.get_noise_2d(_clock * 9.0, 180))
		place.basis = place.basis * Basis.from_euler(sway * power * Vector3(0.03, 0.03, 0.035))
		place.origin += sway * power * 1.7 + _kick * calm
	transform = place
	fov = wide
	RenderingServer.global_shader_parameter_set("cue", 1.0 - minf(title + cine, 1.0))
	_focus(sharp)


func _depth(place: Transform3D, at: Vector3) -> float:
	return (place.origin - at).dot(place.basis.z.normalized())


func _in_play(place: Transform3D, blend: float) -> Vector3:
	var beast := _depth(place, main.titan.center())
	var hero := lerpf(_depth(place, main.player.position), beast, blend)
	return Vector3(minf(hero, beast) - lerpf(9.0, BODY, blend), maxf(hero, beast) + BODY, 0.08 * blend)


func _in_scene(place: Transform3D, at: Vector3) -> Vector3:
	var subject := _depth(place, at)
	var hero := _depth(place, main.player.position + Vector3.UP)
	var near := minf(subject, hero) if hero > 1.0 and main.player.visible else subject
	return Vector3(near * 0.6, subject + BODY, 0.1)


func _focus(sharp: Vector3) -> void:
	_sharp = sharp if _sharp == Vector3.ZERO else _sharp.lerp(sharp, PULL)
	attributes.dof_blur_near_distance = maxf(_sharp.x, 0.1)
	attributes.dof_blur_near_transition = maxf(_sharp.x * 0.7, 0.1)
	attributes.dof_blur_far_distance = _sharp.y
	attributes.dof_blur_far_transition = _sharp.y * 0.9
	attributes.dof_blur_amount = _sharp.z
	attributes.dof_blur_far_enabled = _sharp.z > BLUR_LEAST
	attributes.dof_blur_near_enabled = _sharp.z > BLUR_LEAST
