extends Control

const Acts = preload("res://lab/acts.gd")
const View = preload("res://lab/view.gd")
const Player = preload("res://player.gd")
const Particles = preload("res://particles.gd")
const Sfx = preload("res://sfx.gd")
const TEXT = preload("res://assets/fonts/BarlowCondensed-Medium.ttf")
const STRONG = preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const PALE := Color("f3f0e6")
const SOFT := Color("c3c8d8")
const DARK := Color("0e0b1a")
const BRONZE := Color("cfa552")
const LEVELS := ["Start", "Second phase", "Last stand"]
const PACES := {"10%": 0.1, "25%": 0.25, "50%": 0.5, "100%": 1.0, "200%": 2.0}
const TABS := ["Boss", "Hero", "Arena", "Effects"]
const SHOWN := {boss = "Boss", hero = "Hero", arena = "Objects", effects = "Effects", hud = "Fight display"}
const HOW := {
	game = "The game moves this camera. Choose 2 to 7 to turn it yourself.",
	boss = "Drag: turn. Scroll: zoom. Shift and drag: move.",
	fly = "WASD, Q, E: fly. Drag: look. Shift: fast.",
}
const WIDE := 372.0
const NARROW := 258.0
const EDGE := 14.0
const LOW := 84.0

var lab: CanvasLayer
var _tab := "Boss"
var _size := 1.0
var _checks := {}
var _body: VBoxContainer
var _scroll: ScrollContainer
var _facts: Label
var _how: Label
var _news: Label
var _count: Label
var _bar: HSlider
var _ticks: Control
var _told := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = _look()


func refresh() -> void:
	for node in get_children():
		remove_child(node)
		node.queue_free()
	_body = null
	_right()
	_left()
	_bottom()
	_fill()


func tell(words: String) -> void:
	_news.text = words
	_told = Time.get_ticks_msec()


func _look() -> Theme:
	var look := Theme.new()
	look.default_font = TEXT
	look.default_font_size = 19
	var plain := _box(Color("2a2440"), 5)
	look.set_stylebox("normal", "Button", plain)
	look.set_stylebox("hover", "Button", _box(Color("41395f"), 5))
	look.set_stylebox("pressed", "Button", _box(BRONZE, 5))
	look.set_stylebox("hover_pressed", "Button", _box(BRONZE.lightened(0.15), 5))
	look.set_stylebox("disabled", "Button", _box(Color("1a162a"), 5))
	look.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for state: Array in [["font_color", PALE], ["font_hover_color", Color.WHITE], ["font_pressed_color", DARK], ["font_hover_pressed_color", DARK], ["font_disabled_color", Color(SOFT, 0.4)]]:
		look.set_color(state[0], "Button", state[1])
	look.set_color("font_color", "Label", SOFT)
	look.set_stylebox("panel", "PanelContainer", _box(Color(DARK, 0.86), 8, 14))
	look.set_constant("separation", "VBoxContainer", 6)
	look.set_constant("separation", "HBoxContainer", 6)
	for side: String in ["h_separation", "v_separation"]:
		look.set_constant(side, "GridContainer", 6)
	look.set_constant("h_separation", "HFlowContainer", 6)
	look.set_constant("v_separation", "HFlowContainer", 6)
	return look


func _box(color: Color, round_: int, room := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(round_)
	box.set_content_margin_all(room)
	if room == 0:
		box.content_margin_left = 10
		box.content_margin_right = 10
		box.content_margin_top = 3
		box.content_margin_bottom = 4
	return box


func _dock(from: Vector4, to: Vector4) -> VBoxContainer:
	var holder := PanelContainer.new()
	add_child(holder)
	holder.anchor_left = from.x
	holder.anchor_top = from.y
	holder.anchor_right = from.z
	holder.anchor_bottom = from.w
	holder.offset_left = to.x
	holder.offset_top = to.y
	holder.offset_right = to.z
	holder.offset_bottom = to.w
	var list := VBoxContainer.new()
	holder.add_child(list)
	return list


func _head(list: Control, words: String) -> void:
	var label := Label.new()
	label.text = words
	label.add_theme_font_override("font", STRONG)
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", BRONZE)
	list.add_child(label)


func _flow(list: Control) -> HFlowContainer:
	var flow := HFlowContainer.new()
	list.add_child(flow)
	return flow


func _grid(list: Control, wide: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = wide
	list.add_child(grid)
	return grid


func _key(list: Control, words: String, deed: Callable, on := Callable(), hint := "") -> Button:
	var button := Button.new()
	button.text = words
	button.focus_mode = FOCUS_NONE
	button.tooltip_text = hint
	button.pressed.connect(deed)
	if on.is_valid():
		button.toggle_mode = true
		_checks[button] = on
		button.tree_exiting.connect(func() -> void: _checks.erase(button))
	if list is GridContainer:
		button.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_child(button)
	return button


func _note(list: Control, words: String) -> void:
	var label := Label.new()
	label.text = words
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 17)
	list.add_child(label)


func _right() -> void:
	var list := _dock(Vector4(1, 0, 1, 1), Vector4(-WIDE - EDGE, EDGE, -EDGE, -LOW - EDGE * 2.0))
	var main: Node3D = lab.main
	var stages := _grid(list, 4)
	for i: int in main.STAGES.size():
		_key(stages, main.STAGES[i].title, lab.travel.bind(i), func() -> bool: return main.stage == main.STAGES[i])
	var levels := _grid(list, 3)
	for i in LEVELS.size():
		_key(levels, LEVELS[i], lab.reach.bind(i), func() -> bool: return lab.acts.level == i)
	list.add_child(HSeparator.new())
	var tabs := _grid(list, 4)
	for title: String in TABS:
		_key(tabs, title, _turn_to.bind(title), func() -> bool: return _tab == title)
	list.add_child(HSeparator.new())
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	list.add_child(_scroll)


func _turn_to(title: String) -> void:
	_tab = title
	_fill()


func _fill() -> void:
	if _body:
		_body.free()
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	_scroll.scroll_vertical = 0
	call("_tab_" + _tab.to_lower())


func _tab_boss() -> void:
	var book: Dictionary = lab.acts.book()
	if book.has("sides"):
		var sides := _flow(_body)
		for i in 2:
			_key(sides, book.sides[i], lab.turn.bind(i), func() -> bool: return lab.acts.side == i)
	for group: Array in [["Attacks", func(row: Array) -> bool: return row[3].x < 2], ["Only in the last stand", func(row: Array) -> bool: return row[3].x == 2]]:
		_head(_body, group[0])
		_moves(book.attacks.filter(group[1]))
	_head(_body, "Other moments")
	_moves(Acts.MOMENTS + book.moments)
	_head(_body, "Break a part")
	var parts := _flow(_body)
	for part: Array in book.parts:
		_key(parts, part[1], lab.smash.bind(part), func() -> bool: return part[1] in lab.broken)
	_note(_body, "A broken part stays broken in the next attacks. Click it again to repair it.")
	_head(_body, "Boss")
	var ways := _flow(_body)
	_key(ways, "Waits", lab.let.bind(false), func() -> bool: return not lab.roams, "Does only what you click")
	_key(ways, "Fights", lab.let.bind(true), func() -> bool: return lab.roams, "Picks its own attacks")


func _moves(rows: Array) -> void:
	var flow := _flow(_body)
	for row: Array in rows:
		_key(flow, row[1], lab.pick.bind(row[0]), func() -> bool: return lab.attack == row[0])


func _tab_hero() -> void:
	_head(_body, "Who controls the hero")
	var minds := _flow(_body)
	for mind: Array in [["still", "Nobody"], ["play", "You"], ["bot", "A bot"]]:
		_key(minds, mind[1], lab.perform.bind(mind[0]), func() -> bool: return lab.who == mind[0])
	_note(_body, "You: the normal controls in the Game view. In other views: WASD, Space, J sword, K pistol.")
	_head(_body, "Animations")
	var moves := _flow(_body)
	for id: String in Acts.HERO:
		_key(moves, Acts.HERO[id][0], lab.perform.bind(id), func() -> bool: return lab.who == id)
	_head(_body, "Hit her with an element")
	var ills := _flow(_body)
	for ill: String in Player.ILLS:
		_key(ills, ill.capitalize(), lab.deed.bind(["ill", ill]))
	_head(_body, "Health and ammo")
	var guard := _flow(_body)
	_key(guard, "Endless", lab.guard.bind(true), func() -> bool: return lab.endless, "For the hero and the boss")
	_key(guard, "Normal", lab.guard.bind(false), func() -> bool: return not lab.endless)


func _tab_arena() -> void:
	_head(_body, "Events")
	var events := _flow(_body)
	for row: Array in lab.acts.book().arena:
		_key(events, row[1], lab.deed.bind([row[0]] + row.slice(2)))
	_note(_body, "An event takes the object nearest to the hero.")
	_head(_body, "Move the hero to")
	var places := _flow(_body)
	for place: String in Acts.PLACES:
		_key(places, place, lab.deed.bind(["place", place]))
	_head(_body, "Put on the ground in front of the hero")
	var ground := _flow(_body)
	for row: Array in Acts.GROUND:
		_key(ground, row[1], lab.deed.bind([row[0]] + row.slice(2)))


func _tab_effects() -> void:
	_head(_body, "Particle size")
	var sizes := _flow(_body)
	for i: float in [0.5, 1.0, 2.0, 3.0]:
		_key(sizes, "x%s" % String.num(i), func() -> void: _size = i, func() -> bool: return _size == i)
	_head(_body, "Particles")
	var sprays := _flow(_body)
	for title: String in Particles.LOOKS:
		_key(sprays, title.replace("_", " ").capitalize(), func() -> void: lab.deed(["spray", title, _size]))
	_head(_body, "Sounds")
	var sounds := _flow(_body)
	for title: String in Sfx.SETS:
		_key(sounds, title.replace("_", " ").capitalize(), func() -> void: lab.main.sfx.play(title))
	_head(_body, "Music")
	var songs := _flow(_body)
	_key(songs, "On", func() -> void: lab.music = true, func() -> bool: return lab.music)
	_key(songs, "Off", func() -> void: lab.music = false, func() -> bool: return not lab.music)


func _left() -> void:
	var list := _dock(Vector4(0, 0, 0, 0), Vector4(EDGE, EDGE, NARROW + EDGE, 0))
	_head(list, "Camera")
	var views := _grid(list, 3)
	for i in View.MODES.size():
		var mode: String = View.MODES.keys()[i]
		_key(views, "%d %s" % [i + 1, View.MODES[mode]], lab.view.use.bind(mode), func() -> bool: return lab.view.mode == mode)
	var looks := _grid(list, 4)
	for title: String in View.LOOKS:
		_key(looks, title, lab.view.look.bind(title))
	_how = Label.new()
	_how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_how.add_theme_font_size_override("font_size", 17)
	list.add_child(_how)
	_head(list, "Show")
	var shown := _grid(list, 2)
	for key: String in SHOWN:
		_key(shown, SHOWN[key], lab.show_only.bind(key), func() -> bool: return lab.shown[key], "Off: no attack meets an object" if key == "arena" else "")
	_key(shown, "Damage areas", func() -> void: lab.marks.harm = not lab.marks.harm, func() -> bool: return lab.marks.harm, "Red: where an attack hits the hero")
	_key(shown, "Boss targets", func() -> void: lab.marks.zones = not lab.marks.zones, func() -> bool: return lab.marks.zones, "Yellow: what the hero can hit")
	_key(shown, "Walls and edges", func() -> void: lab.marks.plan = not lab.marks.plan, func() -> bool: return lab.marks.plan, "Red: solid. Green: edge of the arena")
	_head(list, "Now")
	_facts = Label.new()
	_facts.add_theme_font_size_override("font_size", 18)
	list.add_child(_facts)


func _bottom() -> void:
	var list := _dock(Vector4(0, 1, 1, 1), Vector4(EDGE, -LOW - EDGE, -EDGE, -EDGE))
	_bar = HSlider.new()
	_bar.focus_mode = FOCUS_NONE
	_bar.min_value = 0
	_bar.step = 1
	_bar.custom_minimum_size.y = 26
	_bar.scrollable = false
	_bar.value_changed.connect(func(to: float) -> void: lab.seek(int(to)))
	list.add_child(_bar)
	_ticks = Control.new()
	_ticks.mouse_filter = MOUSE_FILTER_IGNORE
	_ticks.draw.connect(_draw_ticks)
	_bar.add_child(_ticks)
	_ticks.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var row := HBoxContainer.new()
	list.add_child(row)
	_key(row, "Replay  R", lab.replay)
	_key(row, "-10", lab.nudge.bind(-10))
	_key(row, "-1  ,", lab.nudge.bind(-1))
	_key(row, "Pause  P", func() -> void: lab.paused = not lab.paused, func() -> bool: return lab.paused)
	_key(row, "+1  .", lab.nudge.bind(1))
	_key(row, "+10", lab.nudge.bind(10))
	row.add_child(VSeparator.new())
	for title: String in PACES:
		_key(row, title, func() -> void: lab.speed = PACES[title], func() -> bool: return lab.speed == PACES[title])
	row.add_child(VSeparator.new())
	_key(row, "Loop", func() -> void: lab.loop = not lab.loop, func() -> bool: return lab.loop)
	_count = Label.new()
	row.add_child(_count)
	_news = Label.new()
	_news.size_flags_horizontal = SIZE_EXPAND_FILL
	_news.clip_text = true
	_news.add_theme_color_override("font_color", BRONZE)
	row.add_child(_news)
	_key(row, "Photo", lab.photo)
	_key(row, "Hide  H", lab.hide_panels.bind(true))
	_key(row, "Back to the game  L", lab.close)


func _draw_ticks() -> void:
	for frame: int in lab.hits:
		var x := lerpf(8.0, _ticks.size.x - 8.0, frame / maxf(_bar.max_value, 1.0))
		_ticks.draw_rect(Rect2(x - 1.5, 0, 3, _ticks.size.y), Color("ff4a5a"))


func _process(_delta: float) -> void:
	if not lab.active or not _bar:
		return
	for button: Button in _checks:
		button.set_pressed_no_signal(_checks[button].call())
	var most := maxi(lab.length(), 60)
	_bar.set_block_signals(true)
	_bar.max_value = most
	if lab.want < 0:
		_bar.value = lab.at
	_bar.set_block_signals(false)
	_bar.editable = lab.can_rewind()
	_ticks.queue_redraw()
	_count.text = "Frame %d of %d" % [lab.at, lab.length()] if lab.can_rewind() else "Frame %d, too long to rewind" % lab.at
	if Time.get_ticks_msec() - _told > 5000:
		_news.text = "Hit by: %s" % lab.hits.values()[-1] if lab.hits else ""
	_facts.text = _state()
	_how.text = HOW.get(lab.view.mode, HOW.boss)


func _state() -> String:
	var main: Node3D = lab.main
	var him: Node3D = main.titan
	var me: Node3D = main.player
	var move: String = him._attack.get_method().trim_prefix("_") + "  frame %d" % him._t if him._attack.is_valid() else "waits"
	if him.health <= 0.0:
		move = "falls, frame %d" % him.fallen if him.fallen > 0 else "waits for the last shot"
	elif him.kneel > 0:
		move = "down, %d frames left" % him.kneel
	var solos: Array = him.heads.filter(func(h: Node3D) -> bool: return h.deed.is_valid()).map(func(h: Node3D) -> String: return "%s: %s  frame %d" % [h.kind, h.deed.get_method().trim_prefix("_"), h.clock]) if "heads" in him else []
	if "_hair" in him and him._hair.is_valid():
		solos.append("hair: %s  frame %d" % [him._hair.get_method().trim_prefix("_"), him._hair_t])
	var lines := ["%s: %s" % [main.stage.title, move]] + solos
	lines.append_array([
		"Health %d, stagger %d" % [him.health, him.stagger], "Hero: %s, %s  frame %d" % [Player.State.keys()[me.state].to_lower(), me._model._clip, me._model._age],
		"Hero at %.1f, %.1f" % [me.position.x, me.position.z], "Distance %.1f m" % Vector2(me.position.x - him.center().x, me.position.z - him.center().z).length(),
		"Effects %d" % main.hazards._items.size(), "%d fps" % Engine.get_frames_per_second(),
	])
	return "\n".join(lines)
