extends Node3D

const Build = preload("res://build.gd")
const Boulder = preload("res://boulder.gd")
const AT := Vector3(0, 0, -26.0)
const TALL := 4.3
const SIZE := 5.4
const STEPS := [[Vector3(12.4, 0.8, 10.4), 0.4], [Vector3(11.0, 0.6, 9.0), 1.1], [Vector3(9.4, 2.2, 7.8), 2.5], [Vector3(10.4, 0.7, 8.8), 3.95]]
const HEAPS := [[Vector3(-4.6, 0.7, 1.8), 2.9], [Vector3(4.4, 0.8, -1.2), 3.2], [Vector3(-2.2, 0.8, -2.8), 3.4], [Vector3(1.6, 0.6, 3.0), 2.4], [Vector3(5.2, 0.5, 3.4), 1.7], [Vector3(-5.6, 0.4, -2.4), 1.6], [Vector3(0.2, 0.6, 0.0), 2.2]]
const PIECES := 3

var main: Node3D

var _whole := Node3D.new()
var _ruin := Node3D.new()


func _ready() -> void:
	position = AT
	add_child(_whole)
	add_child(_ruin)
	var skin := Build.stone(Color("b9ad99"))
	skin.next_pass = Build.paint(Color.WHITE, false, Build.INK, 0.05).next_pass
	for i in STEPS.size():
		Build.add(_whole, Build.box(STEPS[i][0]), skin, Vector3.UP * STEPS[i][1])
	Build.add(_ruin, Build.box(STEPS[0][0]), skin, Vector3.UP * (STEPS[0][1] - 0.3), Vector3(0.02, 0.03, -0.025))
	var name_ := Label3D.new()
	name_.text = "TALOS"
	name_.font = preload("res://assets/fonts/Cinzel.ttf")
	name_.font_size = 220
	name_.outline_size = 0
	name_.pixel_size = 0.008
	name_.modulate = Color("3d2f22")
	name_.shaded = true
	name_.position = Vector3(0, 2.45, STEPS[2][0].z * 0.5 + 0.03)
	_whole.add_child(name_)
	for heap: Array in HEAPS:
		var stone := Boulder.new(main.hazards.scars.land, false)
		_ruin.add_child(stone)
		stone.position = heap[0]
		stone.scale = Vector3(1.0, 0.75, 1.0) * heap[1]
		stone.rotation = heap[0] * 1.7
	stand(false)


func stand(whole: bool) -> void:
	_whole.visible = whole
	_ruin.visible = not whole


func fall_apart(way: Vector3) -> void:
	if not _whole.visible:
		return
	stand(false)
	for i in PIECES:
		var stone := Boulder.new(main.hazards.scars.land)
		main.hazards.add_child(stone)
		stone.position = position + Vector3(3.6 * (i - 1), 2.4, 1.5)
		stone.scale = main.hazards.FULL * 0.95
		main.hazards._burst(stone, way * 0.12)
		stone.queue_free()
	main.hazards.spray("pall", position, 2.0)
	for side: float in [-1.0, 1.0]:
		main.hazards.spray("plume", position + Vector3(4.0 * side, 1.0, 3.0), 1.5)
