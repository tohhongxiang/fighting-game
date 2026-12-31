extends Control

const Build = preload("res://build.gd")
const Player = preload("res://player.gd")
const TITLE = preload("res://assets/fonts/Cinzel.ttf")
const TEXT = preload("res://assets/fonts/BarlowCondensed-Medium.ttf")
const STRONG = preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const PLATE = preload("res://assets/ui/plate.png")
const BOSS_FRAME = preload("res://assets/ui/boss_frame.png")
const GEM_FULL = preload("res://assets/ui/gem_full.png")
const GEM_EMPTY = preload("res://assets/ui/gem_empty.png")
const BULLET_FULL = preload("res://assets/ui/bullet_full.png")
const BULLET_EMPTY = preload("res://assets/ui/bullet_empty.png")

const RETICLE := 21.0
const TRIUMPH := 2.0
const TRIUMPH_MOVE := 0.6
const TRIUMPH_SIZE := 118
const SWEEP_SPEED := 5200.0
const TETHER_GAP := 24.0
const DOT_ROOM := 1.25
const PLATE_SCALE := Vector2(0.74, 0.74)
const PALE := Color("f3f0e6")
const SOFT := Color("c3c8d8")
const DARK := Color("0e0b1a")
const BRONZE := Color("cfa552")
const MOVES := [["A D", "Choose titan"], ["WASD", "Move"], ["Mouse", "Aim"], ["Left click", "Sword"], ["Hold left click", "Charge a heavy strike"], ["Right click", "Pistol"], ["Space", "Roll"]]
const PAD_MOVES := [["L stick", "Choose titan, move"], ["R stick", "Aim"], ["RB", "Sword"], ["Hold RB", "Charge a heavy strike"], ["RT", "Pistol"], ["LB", "Roll"]]

var main: Node3D
var _shown := 0.0
var _bump := 0.0
var _hurt := 0.0
var _last_health := Player.MAX_HEALTH
var _since := 0.0
var _phase := -1
var _title: FontVariation
var _shade: GradientTexture2D
var _floor: GradientTexture2D
var _dot := GradientTexture2D.new()
var _sweep := 0.0
var _mouse := Vector2.ZERO
var _ammo := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = FontVariation.new()
	_title.base_font = TITLE
	_title.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	_shade = GradientTexture2D.new()
	_shade.gradient = fade
	_shade.fill_to = Vector2(0, 1)
	_shade.width = 4
	_shade.height = 128
	_floor = _shade.duplicate()
	_floor.fill_from = Vector2(0, 1)
	_floor.fill_to = Vector2.ZERO
	_dot.gradient = Gradient.new()
	_dot.gradient.offsets = [0.7, 0.9]
	_dot.gradient.colors = [Color.WHITE, Color(1, 1, 1, 0)]
	_dot.fill = GradientTexture2D.FILL_RADIAL
	_dot.fill_from = Vector2.ONE * 0.5
	_dot.fill_to = Vector2(1.0, 0.5)


func _process(delta: float) -> void:
	if main.phase != _phase:
		_phase = main.phase
		_since = 0.0
	_since += delta
	if main.titan.health > _shown:
		_shown = main.titan.health
	if _shown - main.titan.health > 1.0 and _bump <= 0.0:
		_bump = 1.0
	_bump = maxf(_bump - delta * 5.0, 0.0)
	_shown = move_toward(_shown, main.titan.health, delta * 230.0)
	if main.player.health < _last_health:
		_hurt = 1.0
	_last_health = main.player.health
	_hurt = maxf(_hurt - delta * 1.8, 0.0)
	var mouse := get_local_mouse_position()
	_sweep = maxf(move_toward(_sweep, 0.0, delta * 5.0), clampf(mouse.distance_to(_mouse) / maxf(delta, 0.001) / SWEEP_SPEED - 0.4, 0.0, 1.0))
	_mouse = mouse
	queue_redraw()


func _draw_loading() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), DARK)
	var left := size.x * 0.06
	_write(_title, main.STAGES[(main.loaded + 1) % main.STAGES.size()].title, Vector2(left, size.y - 178), 124, PALE)
	_write(TEXT, "Loading", Vector2(left + 6, size.y - 132), 30, BRONZE)
	draw_rect(Rect2(left + 6, size.y - 90, size.x * 0.88 - 12, 4), Color(PALE, 0.15))
	draw_rect(Rect2(left + 6, size.y - 90, (size.x * 0.88 - 12) * (main.loaded + main.kindled) / main.STAGES.size(), 4), BRONZE)


func _draw() -> void:
	if main.loaded < main.STAGES.size():
		_draw_loading()
		return
	if main.phase == main.Phase.START:
		_draw_start()
		return
	var cine: float = main._camera.cine
	if cine > 0.0:
		var bar := size.y * 0.115 * smoothstep(0.0, 1.0, cine)
		draw_rect(Rect2(0, 0, size.x, bar), Color.BLACK)
		draw_rect(Rect2(0, size.y - bar, size.x, bar), Color.BLACK)
		if main.phase == main.Phase.LOST:
			_draw_health()
	else:
		draw_texture_rect(_shade, Rect2(0, 0, size.x, 190), false, Color(DARK, 0.75))
		_draw_edges()
		_draw_boss()
		_draw_player()
	match main.phase:
		main.Phase.FIGHT:
			if cine == 0.0:
				_draw_marks()
			elif main.stalled():
				_draw_prompt()
			elif main.said > 0:
				_write(_title, main.caption, Vector2(size.x * 0.5, size.y * 0.82), 64, Color(PALE, main.spoken()), 0.5)
		main.Phase.PAUSED:
			_draw_card("Paused", "", [["Start" if main.on_gamepad else "Esc", "Continue"], ["Y" if main.on_gamepad else "V", "Shake and flashes: " + ("on" if main.full_effects else "off")]] + _ward_key(), PALE)
		main.Phase.LOST when _since > 1.5:
			_draw_ending("Fallen", main.cause, "Retry", Color("ff5a6e"), 1.0)
		main.Phase.WON:
			var time := "%s%s" % [clock(main.frame), ", no damage was on" if main.ward_used else ", your best time" if main.new_best else ", best %s" % clock(main.best)]
			_draw_ending(main.stage.won, time, "Fight again" if main.next_stage() == 0 else "Face the " + main.STAGES[main.next_stage()].title, BRONZE, clampf((_since - TRIUMPH) / TRIUMPH_MOVE, 0.0, 1.0))


func _draw_ending(title: String, note: String, action: String, tint: Color, settled: float) -> void:
	var line := size.y * 0.965
	var cap := "LB" if main.on_gamepad else "Space"
	var wide := _title.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, TRIUMPH_SIZE).x
	var part := ease(settled, -4.0)
	var big := lerpf(1.0, 46.0 / TRIUMPH_SIZE, part)
	draw_set_transform(Vector2((size.x - wide) / 2.0, size.y * 0.5).lerp(Vector2(size.x * 0.05, line), part), 0.0, Vector2.ONE * big)
	_write(_title, title, Vector2.ZERO, TRIUMPH_SIZE, Color(tint, smoothstep(0.0, 0.3, _since)))
	draw_set_transform(Vector2.ZERO)
	_write(TEXT, note, Vector2(size.x / 2.0, line - 4), 28, SOFT, 0.5)
	var x := size.x * 0.95 - _key_width(cap, action)
	_key(cap, action, Vector2(x, line - 16))
	var back := "Start" if main.on_gamepad else "Esc"
	_key(back, "Main menu", Vector2(x - 34 - _key_width(back, "Main menu"), line - 16))


func _ward_key() -> Array:
	return [["G", "No damage: " + ("on" if main.warded else "off")]] if OS.is_debug_build() else []


static func clock(frames: int) -> String:
	return "%d:%02d" % [frames / 3600, frames / 60 % 60]


func _draw_start() -> void:
	draw_texture_rect(_floor, Rect2(0, size.y - 400, size.x, 400), false, Color(DARK, 0.85))
	var left := size.x * 0.06
	_write(_title, main.stage.title, Vector2(left, size.y - 178), 124, PALE)
	_write(TEXT, main.stage.note, Vector2(left + 6, size.y - 132), 30, BRONZE)
	var x := left + 6
	for move: Array in PAD_MOVES if main.on_gamepad else MOVES:
		x += _key(move[0], move[1], Vector2(x, size.y - 72)) + 26
	var go: String = "LB" if main.on_gamepad else "Space"
	var wide := _key_width(go, "Fight", 1.35)
	_key(go, "Fight", Vector2(size.x - left - wide, size.y - 146), 1.35, 1.0 if fmod(_since, 1.4) < 1.0 else 0.55)
	var x_quit := size.x - left - _key_width("Esc", "Quit")
	if not main.on_gamepad:
		_key("Esc", "Quit", Vector2(x_quit, 60))
	if OS.is_debug_build():
		for key: Array in [["L", "Test lab"]] + _ward_key():
			x_quit -= 26 + _key_width(key[0], key[1])
			_key(key[0], key[1], Vector2(x_quit, 60))


func _draw_health() -> Vector2:
	var titan: Node3D = main.titan
	var kick := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _bump * (6.0 if main.full_effects else 0.0)
	var at := Vector2(size.x / 2.0 - 450.0, 46) + kick
	_write(_title, main.stage.title, Vector2(size.x / 2.0, 44) + kick, 32, PALE, 0.5)
	draw_texture_rect(BOSS_FRAME, Rect2(at, Vector2(900, 58)), false)
	var bar := Rect2(at + Vector2(46, 20), Vector2(808, 16))
	_fill(bar, _shown / titan.MAX_HEALTH, PALE, PALE)
	var strong: bool = titan.furious()
	var shades: Array = titan.BAR[int(strong)]
	_fill(bar, titan.health / titan.MAX_HEALTH, shades[0], shades[1])
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * titan.health / titan.MAX_HEALTH, 4)), Color(1, 1, 1, 0.35))
	draw_rect(Rect2(bar.get_center().x - 1.5, bar.position.y - 3, 3, 22), BRONZE)
	draw_rect(Rect2(bar.position.x + bar.size.x * 0.25 - 1.5, bar.position.y - 3, 3, 22), Build.GASH if titan.desperate() else BRONZE)
	return at


func _draw_boss() -> void:
	var titan: Node3D = main.titan
	var at := _draw_health()
	var down: bool = titan.kneel > 0
	var part: float = float(titan.kneel) / titan.KNEEL_FRAMES if down else titan.stagger / titan.MAX_STAGGER
	_small_bar("Down" if down else "Stagger", Rect2(at.x + 290, at.y + 58, 320, 8), part, Build.ACT if down else PALE, 0.5)
	for i in 2:
		var gauge: Array = titan.gauges()[i]
		_small_bar(gauge[0], Rect2(at.x + 50 + i * 650, at.y + 58, 150, 8), gauge[1], titan.TINT.lightened(0.35), float(i))
	_write(STRONG, clock(main.frame), Vector2(size.x - 40, 54), 32, PALE, 1.0)


func _small_bar(label: String, area: Rect2, part: float, color: Color, pivot: float) -> void:
	part = clampf(part, 0.0, 1.0)
	draw_rect(area.grow(2.0), Color(DARK, 0.9))
	draw_rect(Rect2(area.position + Vector2(area.size.x * (1.0 - part) * pivot, 0), Vector2(area.size.x * part, area.size.y)), color)
	_write(TEXT, label, Vector2(area.position.x + area.size.x * pivot, area.end.y + 22), 20, PALE if part > 0.0 or pivot == 0.5 else Color(PALE, 0.5), pivot)


func _fill(area: Rect2, part: float, top: Color, bottom: Color) -> void:
	var wide := area.size.x * clampf(part, 0.0, 1.0)
	if wide < 1.0:
		return
	var end := area.position + Vector2(wide, area.size.y)
	draw_polygon(PackedVector2Array([area.position, Vector2(end.x, area.position.y), end, Vector2(area.position.x, end.y)]), PackedColorArray([top, top, bottom, bottom]))


func _draw_player() -> void:
	var at := Vector2(22, size.y - 124)
	if main.full_effects:
		at += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 9.0 * _hurt * _hurt
	draw_set_transform(at, 0.0, PLATE_SCALE)
	draw_texture_rect(PLATE, Rect2(0, 0, 430, 142), false)
	for i in Player.MAX_HEALTH:
		var spot := Rect2(128 + i * 54, 28, 54, 42)
		draw_texture_rect(GEM_EMPTY, spot, false)
		if i < main.player.health:
			var beat := 2.0 * maxf(sin(_since * 7.0), 0.0) if main.player.health == 1 else 0.0
			draw_texture_rect(GEM_FULL, spot.grow(beat), false)
		elif i == main.player.health and _hurt > 0.0:
			draw_texture_rect(GEM_FULL, spot.grow(26.0 * (1.0 - _hurt)), false, Color(1, 1, 1, _hurt))
	for i in Player.MAX_AMMO:
		var slot := Rect2(134 + i * 31, 74, 20, 52)
		draw_texture_rect(BULLET_EMPTY, slot, false)
		var full: bool = i < main.player.ammo
		_ammo[i] = move_toward(_ammo[i], 1.0 if full else 0.0, get_process_delta_time() * 6.0)
		if full:
			draw_texture_rect(BULLET_FULL, Rect2(slot.position - Vector2(0, 16.0 * (1.0 - _ammo[i])), slot.size), false, Color(1, 1, 1, _ammo[i]))
		elif _ammo[i] > 0.0:
			draw_set_transform(at + (slot.get_center() - Vector2(-26.0, 60.0) * (1.0 - _ammo[i])) * PLATE_SCALE, 2.6 * (1.0 - _ammo[i]), PLATE_SCALE)
			draw_texture_rect(BULLET_FULL, Rect2(-slot.size / 2.0, slot.size), false, Color(1, 1, 1, _ammo[i]))
			draw_set_transform(at, 0.0, PLATE_SCALE)
	draw_set_transform(Vector2.ZERO)
	if main.warded:
		_write(TEXT, "No damage", Vector2(34, size.y - 134), 26, Build.ACT)


func _draw_edges() -> void:
	var danger := maxf(maxf(_hurt * 1.85 - 0.85, 0.0) * 0.35, 0.21 if main.player.health == 1 else 0.0)
	if danger <= 0.0 or main.phase != main.Phase.FIGHT:
		return
	var tint := Color(Build.CRIMSON, danger)
	draw_texture_rect(_floor, Rect2(0, size.y - 85, size.x, 85), false, tint)
	for side: float in [0.0, 1.0]:
		draw_set_transform(Vector2(size.x * side, 0 if side == 1.0 else size.y), PI / 2.0 if side == 1.0 else -PI / 2.0)
		draw_texture_rect(_shade, Rect2(0, 0, size.y, 75), false, tint)
	draw_set_transform(Vector2.ZERO)


func _draw_marks() -> void:
	var camera := get_viewport().get_camera_3d()
	var target: Dictionary = main.marked
	if not target.is_empty() and not camera.is_position_behind(target.pos):
		_brackets(camera.unproject_position(target.pos), 26.0)
	var eyed: Dictionary = main.eyed
	if not eyed.is_empty() and eyed.part != target.get("part", "") and not camera.is_position_behind(eyed.pos):
		_far_mark(camera.unproject_position(eyed.pos), 36.0)
	if not main.on_gamepad:
		_draw_tether(camera.unproject_position(main.player.position + Vector3.UP * 1.2))
		_draw_reticle()
		_draw_hit(_mouse)
	elif not camera.is_position_behind(main.hit_at):
		_draw_hit(camera.unproject_position(main.hit_at))


func _draw_tether(from: Vector2) -> void:
	var gap := _mouse - from
	var steps := int((gap.length() - RETICLE * 1.6) / TETHER_GAP)
	for i in range(2, steps):
		var at := from + gap.normalized() * i * TETHER_GAP
		var strong := lerpf(0.12, 0.6, float(i) / steps)
		_draw_dot(at, 3.2, Color(DARK, strong))
		_draw_dot(at, 1.9, Color(PALE, strong))


func _draw_dot(at: Vector2, radius: float, color: Color) -> void:
	draw_texture_rect(_dot, Rect2(at - Vector2.ONE * radius * DOT_ROOM, Vector2.ONE * radius * DOT_ROOM * 2.0), false, color)


func _draw_reticle() -> void:
	var kick: float = main.kicked * main.kicked if main.full_effects else 0.0
	var wide := RETICLE + 11.0 * kick + 8.0 * _sweep
	var part := TAU / Player.MAX_AMMO
	draw_arc(_mouse, wide, 0, TAU, 48, Color(DARK, 0.9), 12.0, true)
	draw_arc(_mouse, wide, 0, TAU, 48, Color.WHITE, 2.5, true)
	for i in Player.MAX_AMMO:
		var start := -PI / 2.0 + i * part + 0.1
		if i < main.player.ammo:
			draw_arc(_mouse, wide, start, start + part - 0.2, 12, Color.WHITE, 7.0, true)
	for i in 4:
		var way := Vector2.from_angle(i * PI / 2.0)
		draw_line(_mouse + way * (wide + 4.0), _mouse + way * (wide + 15.0), DARK, 8.0, true)
		draw_line(_mouse + way * (wide + 5.0), _mouse + way * (wide + 13.0), Color.WHITE, 4.0, true)
	draw_circle(_mouse, 8.0, DARK, true, -1.0, true)
	draw_circle(_mouse, 6.0, Color.WHITE, true, -1.0, true)
	draw_circle(_mouse, 3.5, Color("ff2d50"), true, -1.0, true)


func _draw_hit(at: Vector2) -> void:
	if main.marked_hit > 0.0:
		for i in 4:
			var way := Vector2.from_angle(PI / 4.0 + i * PI / 2.0)
			var out: float = 9.0 + 5.0 * (1.0 - main.marked_hit)
			draw_line(at + way * out, at + way * (out + 13.0), Color(DARK, main.marked_hit), 7.0, true)
			draw_line(at + way * out, at + way * (out + 12.0), Color(1.0, 0.18, 0.31, main.marked_hit), 4.0, true)


func _draw_prompt() -> void:
	var spot := get_viewport().get_camera_3d().unproject_position(main.titan.weak_spot())
	_brackets(spot, 54.0)
	_key("RT" if main.on_gamepad else "Right click", main.titan.LAST_WORD, spot + Vector2(78, 0), 1.2)


func _brackets(spot: Vector2, wide: float) -> void:
	var reach := wide + 3.0 * sin(_since * 9.0)
	for i in 4:
		var way := Vector2.from_angle(PI / 4.0 + i * PI / 2.0)
		var side := way.orthogonal()
		var tip := spot + way * reach
		draw_polyline(PackedVector2Array([tip - way * 11 + side * 11, tip, tip - way * 11 - side * 11]), DARK, 7.0, true)
		draw_polyline(PackedVector2Array([tip - way * 10 + side * 10, tip, tip - way * 10 - side * 10]), Build.ACT, 3.0, true)


func _far_mark(spot: Vector2, wide: float) -> void:
	for i in 4:
		var out := Vector2.from_angle(PI / 4.0 + i * PI / 2.0) * wide
		_draw_dot(spot + out, 5.0, DARK)
		_draw_dot(spot + out, 3.0, PALE)


func _draw_card(title: String, note: String, keys: Array, tint: Color) -> void:
	var grow := 1.0 - pow(1.0 - minf(_since / 0.22, 1.0), 3)
	var tall := 250.0 * grow
	draw_rect(Rect2(0, size.y / 2.0 - tall / 2.0, size.x, tall), Color(DARK, 0.86))
	for side: float in [-1.0, 1.0]:
		draw_rect(Rect2(size.x / 2.0 * (1.0 - grow), size.y / 2.0 + side * tall / 2.0 - 1, size.x * grow, 2), tint)
	if grow < 0.95:
		return
	_write(_title, title, Vector2(size.x / 2.0, size.y / 2.0 - 22), 72, tint, 0.5)
	_write(TEXT, note, Vector2(size.x / 2.0, size.y / 2.0 + 24), 28, SOFT, 0.5)
	var wide := -34.0
	for key: Array in keys:
		wide += _key_width(key[0], key[1]) + 34
	var x := size.x / 2.0 - wide / 2.0
	for key: Array in keys:
		x += _key(key[0], key[1], Vector2(x, size.y / 2.0 + 80)) + 34


func _key_width(cap: String, label: String, big := 1.0) -> float:
	return (STRONG.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, int(20 * big)).x + 22 * big) + 10 * big + TEXT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(24 * big)).x


func _key(cap: String, label: String, at: Vector2, big := 1.0, glow := 1.0) -> float:
	var font_size := int(20 * big)
	var wide := STRONG.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 22 * big
	var box := Rect2(at + Vector2(0, -17 * big), Vector2(wide, 34 * big))
	draw_rect(Rect2(box.position + Vector2(0, 4 * big), box.size), Color("8a8798"))
	draw_rect(box, PALE)
	_write(STRONG, cap, box.position + Vector2(wide / 2.0, 24 * big), font_size, DARK, 0.5)
	_write(TEXT, label, at + Vector2(wide + 10 * big, 8 * big), int(24 * big), Color(PALE, glow))
	return _key_width(cap, label, big)


func _write(font: Font, text: String, at: Vector2, font_size: int, color: Color, pivot := 0.0) -> void:
	at.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * pivot
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(font_size / 5, 3) if color.get_luminance() > 0.3 else 0, Color(DARK, 0.8 * color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
