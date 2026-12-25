extends Node3D

const Build = preload("res://build.gd")
const PAINT = preload("res://shaders/swathe.gdshader")
const RIM := 0.3
const HIGH := 0.09

var area: Array[PackedVector2Array] = []

var _sheet := MeshInstance3D.new()


func _init(at: Vector3, way: float, middle: float, bright := 0.0) -> void:
	position = Build.flat(at) + Vector3.UP * HIGH
	_sheet.material_override = Build.shade(PAINT, {way = way, middle = middle, bright = bright})
	_sheet.material_override.render_priority = 3
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sheet)
	set_meta("paint", _sheet.material_override)
	set_meta("swathe", self)


static func trail(path: PackedVector3Array, half: float) -> Array[PackedVector2Array]:
	var flat := PackedVector2Array()
	for spot in path:
		flat.append(Vector2(spot.x, spot.z))
	return _solid(Geometry2D.offset_polyline(flat, half, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND))


static func join(all: Array[PackedVector2Array], more: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	for patch in more:
		var apart: Array[PackedVector2Array] = []
		for old in all:
			var both := _solid(Geometry2D.merge_polygons(old, patch))
			if both.size() == 1:
				patch = both[0]
			else:
				apart.append(old)
		apart.append(patch)
		all = apart
	return all


static func _solid(patches: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	return patches.filter(func(patch: PackedVector2Array) -> bool: return not Geometry2D.is_polygon_clockwise(patch))


func holds(at: Vector3) -> bool:
	return area.any(func(patch: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(Vector2(at.x, at.z), patch))


func lay(patches: Array[PackedVector2Array]) -> void:
	area = patches
	var spots := PackedVector3Array()
	var marks := PackedVector2Array()
	for patch in patches:
		for i in Geometry2D.triangulate_polygon(patch):
			spots.append(_spot(patch[i]))
			marks.append(Vector2.ZERO)
		for i in patch.size():
			var a := patch[i]
			var b := patch[(i + 1) % patch.size()]
			var out := (b - a).orthogonal().normalized() * RIM
			for corner: Array in [[a + out, 0.0], [b + out, 0.0], [b - out, 1.0], [a + out, 0.0], [b - out, 1.0], [a - out, 1.0]]:
				spots.append(_spot(corner[0]) + Vector3.UP * 0.02)
				marks.append(Vector2(1.0, corner[1]))
	if spots.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_TEX_UV] = marks
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_sheet.mesh = mesh


func _spot(at: Vector2) -> Vector3:
	return Vector3(at.x - position.x, 0.0, at.y - position.z)
