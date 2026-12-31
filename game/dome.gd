extends Node

const Build = preload("res://build.gd")
const DOME := preload("res://shaders/dome.gdshader")
const SLIDE := "cloud_slide"
const WIDE := 1024
const STRIPS := 128

var drift := 0.0

var _sky: ShaderMaterial
var _views: Array[SubViewport] = []
var _rects: Array[ColorRect] = []
var _from := [0.0, 0.0]
var _back := 1
var _strip := 0
var _tick := -1


func _init(sky: ShaderMaterial) -> void:
	_sky = sky
	for i in 2:
		var view := SubViewport.new()
		view.size = Vector2i(WIDE, WIDE)
		view.use_hdr_2d = true
		view.disable_3d = true
		view.transparent_bg = true
		view.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		var rect := ColorRect.new()
		rect.size = Vector2(WIDE, WIDE)
		rect.material = Build.shade(DOME, {wide = float(WIDE)})
		view.add_child(rect)
		add_child(view)
		_views.append(view)
		_rects.append(rect)


func feed(key: String, value: Variant) -> void:
	_sky.set_shader_parameter(key, value)
	for rect in _rects:
		rect.material.set_shader_parameter(key, value)
	if key == "puff":
		value.changed.connect(_whole)


func _ready() -> void:
	_whole()
	await RenderingServer.frame_post_draw
	_sky.set_shader_parameter("dome", _views[0].get_texture())


func _whole() -> void:
	_strip = 0
	_from[1 - _back] = drift
	_rects[1 - _back].position.y = 0.0
	_rects[1 - _back].size.y = WIDE
	_rects[1 - _back].material.set_shader_parameter("drift", drift)
	_views[1 - _back].render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(_delta: float) -> void:
	RenderingServer.global_shader_parameter_set(SLIDE, drift - _from[1 - _back])
	if Engine.get_physics_frames() == _tick:
		return
	_tick = Engine.get_physics_frames()
	if _strip == STRIPS:
		_sky.set_shader_parameter("dome", _views[_back].get_texture())
		_sky.set_shader_parameter("drift", drift)
		RenderingServer.global_shader_parameter_set(SLIDE, drift - _from[_back])
		_back = 1 - _back
		_strip = 0
	if _strip == 0:
		_from[_back] = drift
		_rects[_back].material.set_shader_parameter("drift", drift)
	var tall := float(WIDE) / STRIPS
	_rects[_back].position.y = _strip * tall
	_rects[_back].size.y = tall
	_views[_back].render_target_update_mode = SubViewport.UPDATE_ONCE
	_strip += 1
