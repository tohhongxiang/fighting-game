extends MeshInstance3D

const Build = preload("res://build.gd")
const STONE = preload("res://shaders/boulder.gdshader")
const LINE = preload("res://shaders/boulder_line.gdshader")
const METRES := 4.0
const BULK := Vector3(2.3, 1.55, 1.75)
const SWELL := 1.12
const CUTS := 11
const CORES := 8
const CORE := Vector3(0.95, 0.55, 0.65)
const ROOM := AABB(Vector3.ONE * -0.7, Vector3.ONE * 1.4)

static var _fine := _cube(38)
static var _rough := _cube(18)

var line: ShaderMaterial
var shape := {}


func _init(land: Dictionary, detail := true) -> void:
	shape = _hew()
	mesh = _fine if detail else _rough
	custom_aabb = ROOM
	material_override = Build.shade(STONE, shape)
	for key: String in ["tint", "paving", "earth", "marble"]:
		if land.get("boulder", {}).has(key):
			material_override.set_shader_parameter(key, land.boulder[key])
	line = Build.shade(LINE, shape)
	line.set_shader_parameter("ink", Build.INK)
	line.set_shader_parameter("tint", Build.ACT)
	material_override.next_pass = line


func answer(width: float) -> void:
	line.set_shader_parameter("react", 1.0)
	line.set_shader_parameter("width", width)


func strain(power: float) -> void:
	set_instance_shader_parameter("strain", power)


func pieces() -> Array[MeshInstance3D]:
	var list: Array[MeshInstance3D] = []
	line.set_shader_parameter("react", 0.0)
	for i in CORES:
		var part := MeshInstance3D.new()
		part.mesh = _rough
		part.custom_aabb = ROOM
		part.material_override = material_override
		part.transform = transform.translated_local(shape.cores[i] / METRES)
		part.set_instance_shader_parameter("piece", float(i))
		list.append(part)
	return list


static func _cube(parts: int) -> BoxMesh:
	var cube := BoxMesh.new()
	cube.subdivide_width = parts
	cube.subdivide_height = parts
	cube.subdivide_depth = parts
	return cube


static func _hew() -> Dictionary:
	var cuts := PackedVector4Array()
	for i in CUTS:
		var y := 1.0 - 2.0 * i / (CUTS - 1.0)
		var way := (Vector3(cos(i * 2.4) * sqrt(1.0 - y * y), y, sin(i * 2.4) * sqrt(1.0 - y * y)) + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.45).normalized()
		var far := (way * BULK).length() * lerpf(0.68, 1.0, sqrt(randf()))
		cuts.append(Vector4(way.x, way.y, way.z, far))
	var last := cuts[CUTS - 1]
	cuts[CUTS - 1] = cuts[1]
	cuts[1] = last
	var cores := PackedVector3Array()
	for i in CORES:
		cores.append(Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1) * CORE + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.28)
	return {cuts = cuts, cores = cores, bulk = BULK * SWELL, seed = randf() * 60.0}
