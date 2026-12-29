extends Camera3D

const Build = preload("res://build.gd")
const SIZES := {Talos = Vector3(8, 50, 28), Hydra = Vector3(9, 60, 35), Minotaur = Vector3(4.5, 33, 20), Medusa = Vector3(7, 44, 27)}
const LOOKS := {Front = Vector2(0, 0.12), Side = Vector2(PI / 2.0, 0.12), Back = Vector2(PI, 0.42), Above = Vector2(0, 1.45)}
const MODES := {game = "Game", boss = "Boss", head = "Head", hero = "Hero", map = "Map", fly = "Fly", spot = "Event"}
const FOLLOW := 10.0
const TURN := 0.006
const ROOF := 26.0
const ROOM := {hero = 3.0, spot = 13.0}
const ASIDE := Vector2(0.0525, -0.045)

var main: Node3D
var mode := "game"
var angle := Vector2(0.45, 0.15)
var away := 20.0
var shift := Vector3.ZERO
var spot := Vector3.ZERO
var framed := true

var _focus := Vector3.ZERO
var _was := 0


func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	fov = 45.0
	near = 0.05


func use(to: String) -> void:
	var from: Vector3 = global_position if mode != "game" else main._camera.global_position
	var way: Vector3 = (self if mode != "game" else main._camera).global_basis.z
	mode = to
	shift = Vector3.ZERO
	match to:
		"game":
			main._camera.make_current()
			if main.street.has_method("_uncover"):
				main.street._uncover(false)
			return
		"boss":
			angle = Vector2(0.45, 0.12)
			away = SIZES[main.stage.title].y
		"head":
			angle = Vector2(0.35, 0.05)
			away = SIZES[main.stage.title].y * 0.4
		"hero":
			angle = Vector2(0.5, 0.18)
			away = 6.5
		"map":
			angle = Vector2(0, 0.95)
			away = 95.0
		"spot":
			angle = Vector2(0.3, 0.35)
			away = 32.0
		"fly":
			angle = Vector2(atan2(way.x, way.z), asin(clampf(way.y, -1.0, 1.0)))
			_focus = from
			away = 0.0
	if to != "fly":
		_focus = _goal()
	make_current()
	_place()


func visit(at: Vector3) -> void:
	spot = Build.flat(at)
	use("spot")


func look(title: String) -> void:
	if mode in ["game", "fly"]:
		use("boss")
	angle = LOOKS[title]


func _goal() -> Vector3:
	match mode:
		"boss":
			return Build.flat(main.titan.center()) + Vector3.UP * SIZES[main.stage.title].x
		"head":
			return _face()
		"hero":
			return main.player.position + Vector3.UP * 1.1
		"spot":
			return spot + Vector3.UP * 3.0
		"map":
			return Vector3.ZERO
	return _focus


func _face() -> Vector3:
	var him: Node3D = main.titan
	match main.stage.title:
		"Talos":
			return him._head.global_position + Vector3.UP * 1.5
		"Hydra":
			return him.crown().pos
		"Minotaur":
			return him.frame.on_head(Vector3.ZERO)
	return him._rig.head.origin


func _unhandled_input(event: InputEvent) -> void:
	if mode == "game" or not current:
		return
	if event is InputEventMouseMotion:
		var pan: bool = event.shift_pressed or event.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE)
		if event.button_mask and pan:
			shift += (global_basis.x * -event.relative.x + global_basis.y * event.relative.y) * maxf(away, 8.0) * 0.0011
		elif event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			angle.x -= event.relative.x * TURN
			angle.y = clampf(angle.y + event.relative.y * TURN, -1.5, 1.5)
	elif get_viewport().gui_get_hovered_control():
		return
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom(0.92 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.087)
	elif event is InputEventPanGesture:
		_zoom(exp(event.delta.y * 0.06))
	elif event is InputEventMagnifyGesture:
		_zoom(1.0 / event.factor)


func _zoom(by: float) -> void:
	if mode == "fly":
		_focus += global_basis.z * (by - 1.0) * 14.0
	else:
		away = clampf(away * by, 1.2, 180.0)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var gone := minf((now - _was) / 1000000.0, 0.1)
	_was = now
	if mode == "game" or not current:
		return
	if mode == "fly":
		var push := Input.get_vector("left", "right", "up", "down")
		var climb := float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
		_focus += (global_basis * Vector3(push.x, 0, push.y) + Vector3.UP * climb) * gone * (45.0 if Input.is_key_pressed(KEY_SHIFT) else 14.0)
	else:
		_focus = _focus.lerp(_goal(), 1.0 - exp(-FOLLOW * gone))
	_place()
	if main.street.has_method("_uncover"):
		main.street._uncover(global_position.y > ROOF)


func _place() -> void:
	var turn := Basis.from_euler(Vector3(-angle.y, angle.x, 0))
	global_transform = Transform3D(turn, _focus + shift + turn.z * away)
	h_offset = away * ASIDE.x * float(framed)
	v_offset = away * ASIDE.y * float(framed)
	var room: float = SIZES[main.stage.title].z if mode in ["boss", "head"] else ROOM.get(mode, INF)
	near = maxf(away - room, 0.05)
