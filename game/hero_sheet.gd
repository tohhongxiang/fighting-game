extends MeshInstance3D

const Cloth = preload("res://hero_cloth.gd")
const PAINT = preload("res://shaders/hero_cloth.gdshader")
const FINE := 2

var cloth: Cloth:
	get:
		_land()
		return cloth
var paint := ShaderMaterial.new()

var _rest: PackedVector3Array
var _was: PackedVector3Array
var _now: PackedVector3Array
var _task := -1
var _due := []


func _init(rest: PackedVector3Array, cols: int, loop: bool, hem: Array, dye: Callable, fine := FINE) -> void:
	_rest = rest
	cloth = Cloth.new(rest, cols, loop)
	paint.shader = PAINT
	paint.set_shader_parameter("cols", cols)
	paint.set_shader_parameter("rows", cloth.rows)
	paint.set_shader_parameter("loop", loop)
	material_override = paint
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	custom_aabb = AABB(Vector3(-4, -14, -4), Vector3(8, 20, 8))
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide := (cols if loop else cols - 1) * fine
	var tall := (cloth.rows - 1) * fine
	for r in tall:
		for c in wide:
			var spots: Array[Vector2] = []
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var low := r + k.y
				spots.append(Vector2(c + k.x, low + (hem[(c + k.x) % hem.size()] if low == tall else 0.0)) / fine)
			var order := [0, 1, 2, 0, 2, 3] if (r + c) % 2 else [0, 1, 3, 1, 2, 3]
			for i in 6:
				skin.set_color(dye.call(float(r) / tall, c, i / 3))
				skin.set_uv(spots[order[i]])
				skin.add_vertex(Vector3(spots[order[i]].x, spots[order[i]].y, 0))
	mesh = skin.commit()


func pins(frame: Transform3D) -> PackedVector3Array:
	return frame * _rest.slice(0, cloth.cols)


func whole(frame: Transform3D) -> PackedVector3Array:
	return frame * _rest


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_land()


func step(held: PackedVector3Array, body: Array, wind: Vector3, front: Plane, turn: float, home := PackedVector3Array(), leash := 0.0) -> void:
	_task = WorkerThreadPool.add_task(cloth.step.bind(held, body, wind, front, turn, home, leash), true)


func _land() -> void:
	if _task < 0:
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	if _due:
		keep.callv(_due)
		_due = []


func keep(at: Vector3, fresh := false) -> void:
	if _task >= 0:
		_due = [at, fresh]
		return
	_was = _now
	_now = Transform3D(Basis.IDENTITY, -at) * cloth.points
	if fresh:
		_was = _now


func draw(part: float) -> void:
	_land()
	var mixed := PackedVector3Array()
	for i in _now.size():
		mixed.append(_was[i].lerp(_now[i], part))
	paint.set_shader_parameter("points", mixed)
