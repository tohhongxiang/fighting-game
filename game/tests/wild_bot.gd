extends "res://tests/bot.gd"

const MOODS := ["fight", "fight", "wander", "corner", "hug", "behind", "mash", "still"]

var mood := "fight"

var _left := 0
var _goal_left := 0
var _spot := Vector3.ZERO
var _aim := Vector3.ZERO
var _hold := 0
var _burst := 0


func think(main: Node3D) -> Dictionary:
	_left -= 1
	if _left <= 0:
		mood = MOODS[rng.randi() % MOODS.size()]
		_left = rng.randi_range(180, 900)
		_goal_left = 0
		skill = rng.randf()
	if mood == "fight" or main.titan.health <= 0.0:
		return super.think(main)
	var input := idle()
	_goal_left -= 1
	if _goal_left <= 0:
		_goal_left = rng.randi_range(20, 50) if mood == "mash" else rng.randi_range(90, 300)
		_spot = somewhere(main)
		_aim = _next_aim(main)
	if mood == "hug":
		_spot = main.titan.center()
	elif mood == "behind":
		_spot = main.titan.center() + Vector3(0, 0, -7)
	var way: Vector3 = Build.flat(_spot - main.player.position)
	if way.length() > 0.5 and mood != "still":
		input.move = Vector2(way.x, way.z).normalized()
	input.aim = _aim
	_act(input, 0.12 if mood == "mash" else 0.015)
	return input


func _act(input: Dictionary, eager: float) -> void:
	_hold -= 1
	_burst -= 1
	if rng.randf() < eager * 0.5 and _hold < -20:
		_hold = rng.randi_range(1, 90)
		input.melee = true
	if rng.randf() < eager * 0.5:
		_burst = rng.randi_range(1, 60)
	input.melee = input.melee or rng.randf() < eager
	input.melee_held = _hold > 0
	input.shoot_held = _burst > 0
	input.shoot = _burst > 0
	input.roll = rng.randf() < eager * 0.4


func somewhere(main: Node3D) -> Vector3:
	var area: Rect2 = main.stage.ground[-1] if rng.randf() < 0.5 else main.stage.ground[0]
	var part := Vector2(rng.randf(), rng.randf())
	var spot := area.position + area.size * (part.round() if mood == "corner" else part)
	return Vector3(spot.x, 0, spot.y)


func _next_aim(main: Node3D) -> Vector3:
	var things: Array = main.titan.targets() + main.arena.cars + main.arena.columns + main.arena.towers + main.arena.towers
	return main.player.position + Vector3(rng.randf_range(-9, 9), 1, rng.randf_range(-9, 9)) if things.is_empty() else things[rng.randi() % things.size()].pos
