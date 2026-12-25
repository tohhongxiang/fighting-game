@tool
extends EditorScenePostImport

const PLAIN := ["Line", "Glow", "Eyes"]
const FAR := 9.0
const SOFT := 0.35
const FLAT := 0.96
const HARD := 0.8
const FINE := 0.55
const FORMAT := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT | Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT


func _post_import(scene: Node) -> Object:
	for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if not PLAIN.any(func(end: String) -> bool: return mesh.name.ends_with(end)):
			mesh.mesh = _carve(mesh)
	return scene


func _carve(node: MeshInstance3D) -> ArrayMesh:
	var from := node.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = from[Mesh.ARRAY_INDEX] if from[Mesh.ARRAY_INDEX] else PackedInt32Array(range(points.size()))
	var known := {}
	var spot := PackedInt32Array()
	for at in points:
		spot.append(known.get_or_add(Vector3i((at * 2000.0).round()), known.size()))
	var edges := {}
	var normals := PackedVector3Array()
	var smooth := PackedVector3Array()
	smooth.resize(known.size())
	for t in order.size() / 3:
		var a := points[order[t * 3]]
		var out := (points[order[t * 3 + 2]] - a).cross(points[order[t * 3 + 1]] - a)
		normals.append(out.normalized())
		for k in 3:
			smooth[spot[order[t * 3 + k]]] += out
			var pair := Vector2i(spot[order[t * 3 + k]], spot[order[t * 3 + (k + 1) % 3]])
			edges.get_or_add(Vector2i(mini(pair.x, pair.y), maxi(pair.x, pair.y)), []).append([t, points[order[t * 3 + (k + 2) % 3]]])
	var metal := node.name.ends_with("Skin")
	var round_ := metal or node.name.ends_with("Vein")
	var veins := _veins(node) if metal else PackedVector3Array()
	var rows: Array[Dictionary] = []
	for t in normals.size():
		if normals[t] == Vector3.ZERO:
			continue
		var tri: Array[Dictionary] = []
		for k in 3:
			var i := order[t * 3 + k]
			tri.append({i = i, at = points[i], ridge = Vector3.ZERO, dent = Vector3.ZERO, out = smooth[spot[i]].normalized()})
		for k in 3:
			var one: Vector3 = tri[(k + 1) % 3].at
			var two: Vector3 = tri[(k + 2) % 3].at
			var tall: float = (tri[k].at - one).slide((two - one).normalized()).length()
			var pair := Vector2i(spot[tri[(k + 1) % 3].i], spot[tri[(k + 2) % 3].i])
			var bend := _bend(t, normals, edges[Vector2i(mini(pair.x, pair.y), maxi(pair.x, pair.y))], one)
			for j in 3:
				tri[j].ridge[k] = (tall if j == k else 0.0) + bend.x
				tri[j].dent[k] = (tall if j == k else 0.0) + bend.y
		if metal:
			_split(tri, rows)
		else:
			rows.append_array(tri)
	return _commit(node, from, rows, round_, veins)


func _bend(t: int, normals: PackedVector3Array, sides: Array, on: Vector3) -> Vector2:
	var bend := Vector2(FAR, FAR)
	if sides.size() == 1:
		bend.x = 0.0
	for side: Array in sides:
		var turn := normals[t].dot(normals[side[0]])
		if side[0] == t or turn > FLAT:
			continue
		var far := lerpf(0.0, SOFT, smoothstep(HARD, FLAT, turn))
		if normals[t].dot((side[1] - on as Vector3).normalized()) < 0.0:
			bend.x = minf(bend.x, far)
		else:
			bend.y = minf(bend.y, far)
	return bend


func _split(tri: Array[Dictionary], rows: Array[Dictionary]) -> void:
	var worst := 0
	var long := 0.0
	for k in 3:
		var side: float = tri[k].at.distance_to(tri[(k + 1) % 3].at)
		if side > long:
			long = side
			worst = k
	if long < FINE:
		rows.append_array(tri)
		return
	var one := tri[worst]
	var two := tri[(worst + 1) % 3]
	var three := tri[(worst + 2) % 3]
	var mid := {i = one.i, at = (one.at + two.at) * 0.5, ridge = (one.ridge + two.ridge) * 0.5, dent = (one.dent + two.dent) * 0.5, out = (one.out + two.out).normalized()}
	var left: Array[Dictionary] = [one, mid, three]
	var right: Array[Dictionary] = [mid, two, three]
	_split(left, rows)
	_split(right, rows)


func _veins(node: MeshInstance3D) -> PackedVector3Array:
	var vein := node.get_node_or_null("../" + node.name.trim_suffix("Skin") + "Vein") as MeshInstance3D
	return vein.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] if vein else PackedVector3Array()


func _commit(node: MeshInstance3D, from: Array, rows: Array[Dictionary], round_: bool, veins: PackedVector3Array) -> ArrayMesh:
	var to := []
	to.resize(Mesh.ARRAY_MAX)
	for kind: int in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		if from[kind] == null:
			continue
		var wide: int = from[kind].size() / from[Mesh.ARRAY_VERTEX].size()
		to[kind] = from[kind].slice(0, 0)
		for row in rows:
			for k in wide:
				to[kind].append(from[kind][row.i * wide + k])
	var points := PackedVector3Array()
	var rest := PackedFloat32Array()
	var ridge := PackedFloat32Array()
	var dent := PackedFloat32Array()
	var heat := {}
	for n in rows.size():
		var row := rows[n]
		points.append(row.at)
		if round_:
			to[Mesh.ARRAY_NORMAL][n] = row.out
		var near: float = heat.get_or_add(row.at, _near(row.at, veins))
		rest.append_array([row.at.x, row.at.y, row.at.z, near])
		ridge.append_array([row.ridge.x, row.ridge.y, row.ridge.z])
		dent.append_array([row.dent.x, row.dent.y, row.dent.z])
	to[Mesh.ARRAY_VERTEX] = points
	to[Mesh.ARRAY_CUSTOM0] = rest
	to[Mesh.ARRAY_CUSTOM1] = ridge
	to[Mesh.ARRAY_CUSTOM2] = dent
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, to, [], {}, FORMAT)
	mesh.surface_set_material(0, node.mesh.surface_get_material(0))
	mesh.resource_name = node.mesh.resource_name
	return mesh


func _near(at: Vector3, veins: PackedVector3Array) -> float:
	var near := FAR
	for i in range(0, veins.size(), 4):
		near = minf(near, at.distance_squared_to(veins[i]))
	return sqrt(near)
