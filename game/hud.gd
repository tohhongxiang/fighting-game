extends Control

const Build = preload("res://build.gd")
const Player = preload("res://player.gd")
const Titan = preload("res://titan.gd")
const TITLE = preload("res://assets/fonts/Cinzel.ttf")
const TEXT = preload("res://assets/fonts/BarlowCondensed-Medium.ttf")
const STRONG = preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const PLATE = preload("res://assets/ui/plate.png")
const BOSS_FRAME = preload("res://assets/ui/boss_frame.png")
const GEM_FULL = preload("res://assets/ui/gem_full.png")
const GEM_EMPTY = preload("res://assets/ui/gem_empty.png")
const BULLET_FULL = preload("res://assets/ui/bullet_full.png")
const BULLET_EMPTY = preload("res://assets/ui/bullet_empty.png")

const PLATE_SCALE := Vector2(0.74, 0.74)
const PALE := Color("f3f0e6")
const SOFT := Color("c3c8d8")
const DARK := Color("0e0b1a")
const BRONZE := Color("cfa552")
const MOVES := [["WASD", "Move"], ["Mouse", "Aim"], ["Left click", "Sword"], ["Hold left click", "Charge a heavy strike"], ["Right click", "Pistol"], ["Space", "Roll"]]
const PAD_MOVES := [["L stick", "Move"], ["R stick", "Aim"], ["RB", "Sword"], ["Hold RB", "Charge a heavy strike"], ["RT", "Pistol"], ["LB", "Roll"]]

var main: Node3D
var _shown := Titan.MAX_HEALTH
var _bump := 0.0
var _hurt := 0.0
var _last_health := Player.MAX_HEALTH
var _since := 0.0
var _phase := -1
var _title: FontVariation
var _shade: GradientTexture2D
var _floor: GradientTexture2D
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
	queue_redraw()


func _draw() -> void:
	if main.phase == main.Phase.START:
		_draw_start()
		return
	draw_texture_rect(_shade, Rect2(0, 0, size.x, 190), false, Color(DARK, 0.75))
	_draw_edges()
	_draw_boss()
	_draw_player()
	match main.phase:
		main.Phase.FIGHT:
			_draw_marks()
		main.Phase.PAUSED:
			_draw_card("Paused", "", [["Start" if main.on_gamepad else "Esc", "Continue"], ["Y" if main.on_gamepad else "V", "Shake and flashes: " + ("on" if main.full_effects else "off")]], PALE)
		main.Phase.LOST:
			_draw_card("Fallen", main.cause, [["LB" if main.on_gamepad else "Space", "Retry"]], Color("ff5a6e"))
		main.Phase.WON:
			var time := "%s%s" % [clock(main.frame), ", your best time" if main.new_best else ", best %s" % clock(main.best)]
			_draw_card("Talos has fallen", time, [["LB" if main.on_gamepad else "Space", "Fight again"]], BRONZE)


static func clock(frames: int) -> String:
	return "%d:%02d" % [frames / 3600, frames / 60 % 60]


func _draw_start() -> void:
	draw_texture_rect(_floor, Rect2(0, size.y - 400, size.x, 400), false, Color(DARK, 0.85))
	var left := size.x * 0.06
	_write(_title, "Talos", Vector2(left, size.y - 178), 124, PALE)
	_write(TEXT, "Bronze guardian of Crete", Vector2(left + 6, size.y - 132), 30, BRONZE)
	var x := left + 6
	for move: Array in PAD_MOVES if main.on_gamepad else MOVES:
		x += _key(move[0], move[1], Vector2(x, size.y - 72)) + 26
	var go: String = "LB" if main.on_gamepad else "Space"
	var wide := _key_width(go, "Fight", 1.35)
	_key(go, "Fight", Vector2(size.x - left - wide, size.y - 146), 1.35, 1.0 if fmod(_since, 1.4) < 1.0 else 0.55)


func _draw_boss() -> void:
	var titan: Titan = main.titan
	var kick := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _bump * (6.0 if main.full_effects else 0.0)
	var at := Vector2(size.x / 2.0 - 450.0, 46) + kick
	_write(_title, "Talos", Vector2(size.x / 2.0, 44) + kick, 32, PALE, 0.5)
	draw_texture_rect(BOSS_FRAME, Rect2(at, Vector2(900, 58)), false)
	var bar := Rect2(at + Vector2(46, 20), Vector2(808, 16))
	_fill(bar, _shown / Titan.MAX_HEALTH, PALE, PALE)
	var strong := titan.furious()
	_fill(bar, titan.health / Titan.MAX_HEALTH, Color("fff3b8") if strong else Color("f2b56b"), Color("ffae1a") if strong else Color("8a4a1c"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * titan.health / Titan.MAX_HEALTH, 4)), Color(1, 1, 1, 0.35))
	draw_rect(Rect2(bar.get_center().x - 1.5, bar.position.y - 3, 3, 22), BRONZE)
	var down := titan.kneel > 0
	var part := float(titan.kneel) / Titan.KNEEL_FRAMES if down else titan.stagger / Titan.MAX_STAGGER
	_small_bar("Down" if down else "Stagger", Rect2(at.x + 290, at.y + 58, 320, 8), part, Build.ACT if down else PALE, 0.5)
	for i in 2:
		var hand := titan.hands[i]
		_small_bar(["Left fist", "Right fist"][i], Rect2(at.x + 50 + i * 650, at.y + 58, 150, 8), hand.health / Titan.FIST_HEALTH, BRONZE, float(i))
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


func _draw_edges() -> void:
	var danger := maxf(_hurt * 0.7, 0.42 if main.player.health == 1 else 0.0)
	if danger <= 0.0 or main.phase != main.Phase.FIGHT:
		return
	var tint := Color(Build.CRIMSON, danger)
	draw_texture_rect(_floor, Rect2(0, size.y - 170, size.x, 170), false, tint)
	for side: float in [0.0, 1.0]:
		draw_set_transform(Vector2(size.x * side, 0 if side == 1.0 else size.y), PI / 2.0 if side == 1.0 else -PI / 2.0)
		draw_texture_rect(_shade, Rect2(0, 0, size.y, 150), false, tint)
	draw_set_transform(Vector2.ZERO)


func _draw_marks() -> void:
	var camera := get_viewport().get_camera_3d()
	var target: Dictionary = main.marked
	if not target.is_empty() and not camera.is_position_behind(target.pos):
		var spot := camera.unproject_position(target.pos)
		var reach := 26.0 + 3.0 * sin(_since * 9.0)
		for i in 4:
			var way := Vector2.from_angle(PI / 4.0 + i * PI / 2.0)
			var side := way.orthogonal()
			var tip := spot + way * reach
			draw_polyline(PackedVector2Array([tip - way * 11 + side * 11, tip, tip - way * 11 - side * 11]), DARK, 7.0, true)
			draw_polyline(PackedVector2Array([tip - way * 10 + side * 10, tip, tip - way * 10 - side * 10]), Build.ACT, 3.0, true)
	if not main.on_gamepad:
		var mouse := get_local_mouse_position()
		draw_arc(mouse, 11, 0, TAU, 32, DARK, 5.0, true)
		draw_arc(mouse, 11, 0, TAU, 32, PALE if main.player.ammo > 0 else Color(PALE, 0.4), 2.0, true)
		draw_circle(mouse, 2.5, Build.CRIMSON)
	var hint := ""
	if main.titan.doomed():
		hint = "%s: one last shot into the ankle" % ("RT" if main.on_gamepad else "Right click")
	elif target.get("part", "") == "boulder":
		hint = "Strike the boulder into his ankle"
	elif main.titan.kneel > Titan.RISE_FRAMES:
		hint = "%s: strike the plug" % ("Hold RB" if main.on_gamepad else "Hold left click")
	elif main.titan.plug_open > 0:
		hint = "Strike the plug"
	elif main.titan.bleed > 0:
		hint = "The Keres drain his ichor"
	if hint != "":
		var fits := STRONG.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		_slant(Rect2(size.x / 2.0 - fits / 2.0 - 26, size.y - 62, fits + 52, 40), Color(DARK, 0.82))
		_write(STRONG, hint, Vector2(size.x / 2.0, size.y - 33), 26, Build.ACT, 0.5)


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


func _slant(area: Rect2, color: Color) -> void:
	var lean := area.size.y * 0.28
	draw_colored_polygon(PackedVector2Array([area.position + Vector2(lean, 0), Vector2(area.end.x + lean, area.position.y), area.end, Vector2(area.position.x, area.end.y)]), color)


func _write(font: Font, text: String, at: Vector2, font_size: int, color: Color, pivot := 0.0) -> void:
	at.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * pivot
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(font_size / 5, 3) if color.get_luminance() > 0.3 else 0, Color(DARK, 0.8 * color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
