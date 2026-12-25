extends RefCounted

const Build = preload("res://build.gd")
const Flora = preload("res://flora.gd")
const SIDE := 30.0
const SHORE := -5.9
const QUAY_TOP := 1.32
const FAR := -40.0
const TREES := [["banyan", Vector3(-34, 0, -15.5), 17.0], ["mangrove", Vector3(35, 0, -18), 16.0], ["dead", Vector3(-20, 0, -31), 20.0], ["willow", Vector3(21, 0, -35), 23.0], ["banyan", Vector3(-6, 0, -48), 27.0], ["willow", Vector3(-34, 0, -45), 28.0], ["dead", Vector3(33, 0, -50), 30.0], ["mangrove", Vector3(9, 0, -62), 32.0], ["banyan", Vector3(-18, 0, -67), 34.0], ["dead", Vector3(29, 0, -25), 17.0]]
const IVY := [[-9.5, 7.0, 8.5, false], [3.5, 9.0, 7.0, false], [5.0, 9.0, 10.5, true], [14.5, 8.0, 9.0, false], [-10.0, 6.5, 10.5, true], [24.0, 9.0, 9.0, false]]
const RAFTS := [Vector2(-18, -9), Vector2(18, -9.5), Vector2(-22, -15), Vector2(23, -14), Vector2(13, -24), Vector2(-12, -26), Vector2(26, -21), Vector2(-27, -24)]
const PUDDLES := preload("res://yard.gd").PUDDLES
const POSTS := [[Vector3(-48, 0, -36), 1.4, 0.03, 0.05], [Vector3(-24, 0, -41), 1.5, -0.05, -0.1], [Vector3(3, 0, -40), 1.65, 0.1, 0.07], [Vector3(27, 0, -43), 1.5, -0.04, -0.06], [Vector3(52, 0, -38), 1.4, 0.0, 0.05]]
const FLOTSAM := [["Boat", Vector3(-24.0, -0.12, -11.5), 0.7, 0.05, 0.04], ["Boat", Vector3(25.5, 0.5, 15.0), 1.2, 0.0, 0.32], ["Barrel", Vector3(-28.4, 0, 13.0), 0.4, 0.0, 0.0], ["Barrel", Vector3(-27.6, 0.38, 13.9), 1.0, 1.57, 0.0], ["Barrel", Vector3(28.3, 0, 9.5), 2.0, 0.0, 0.0], ["Barrel", Vector3(16.5, -0.15, -10.5), 0.5, 1.5, 0.1], ["Plank", Vector3(-15.5, 0.08, -9.8), 0.3, 0.02, 0.02], ["Plank", Vector3(20.0, 0.08, -8.6), 1.1, 0.0, 0.03], ["Plank", Vector3(29.0, 1.4, -8.3), 0.2, 0.4, 1.25], ["Plank", Vector3(-28.9, 0.06, -1.4), 1.9, 0.03, 0.0], ["Plank", Vector3(-28.3, 0.16, -0.6), 0.9, 0.0, 0.06], ["Plank", Vector3(28.6, 0.06, -0.2), 1.3, 0.02, 0.0]]
const SUNK := [["car_sedan", Vector3(-26.5, -0.9, -18.5), 5.2, Vector3(0.24, 0.7, 0.14)], ["car_hatchback", Vector3(27.0, -1.1, -29.0), 5.2, Vector3(-0.2, 2.3, -0.2)], ["streetlight", Vector3(-15.5, -3.0, -28.0), 5.4, Vector3(0.1, 0.5, 0.12)], ["streetlight", Vector3(15.0, -2.6, -30.0), 5.4, Vector3(-0.06, 2.6, -0.1)], ["trafficlight_A", Vector3(5.0, -3.4, -36.0), 6.0, Vector3(0.1, 0.3, 0.16)]]
const FEET := [Vector3(-11.5, 0, 6.0), Vector3(11.5, 0, 6.5), Vector3(-19.5, 0, 10.0), Vector3(20.0, 0, 10.5), Vector3(-26.0, 0, 3.0), Vector3(26.0, 0, 3.0), Vector3(-27.0, 0, -4.4), Vector3(27.0, 0, -4.4)]
const BUSHES := [[Vector3(-28.6, 0, 20.5), 2.2, "bush"], [Vector3(28.8, 0, 21.0), 2.4, "bush"], [Vector3(-24.5, 0, 22.0), 1.7, "bloom"], [Vector3(24.0, 0, 21.8), 1.8, "bush"], [Vector3(-29.0, 0, -3.6), 1.3, "fern"], [Vector3(29.0, 0, -3.2), 1.4, "fern"], [Vector3(-29.0, 0, 6.4), 1.3, "fern"], [Vector3(29.1, 0, 7.0), 1.2, "fern"], [Vector3(-17.0, 0, 22.4), 1.5, "fern"], [Vector3(16.0, 0, 22.2), 1.6, "bloom"], [Vector3(-7.0, 0, 22.8), 1.6, "bush"], [Vector3(6.0, 0, 22.6), 1.4, "fern"]]


static func grow(place: Node3D) -> void:
	for i in TREES.size():
		var tree := Flora.tree(TREES[i][0], i + 3, TREES[i][2])
		tree.position = TREES[i][1]
		if tree.position.z < FAR:
			tree.get_node("TreeLeaves").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		place.add_child(tree)
	_turf(place)
	Flora.scatter(place, "litter", Rect2(-29, -4, 9, 25), 26, 5, 0.7)
	Flora.scatter(place, "litter", Rect2(20, -4, 9, 25), 26, 6, 0.7)
	for side: float in [-1.0, 1.0]:
		Flora.scatter(place, "grass", Rect2(minf(side * 29.7, side * 27.6), -4.5, 2.1, 29.0), 120, 20 + int(side), 1.15)
		for row: Array in IVY:
			Flora.ivy(place, _wall(side, row[0], row[1]), Vector2(row[1], row[2]), int(row[0] * 3.0) + 60 + int(side), row[3])
	Flora.scatter(place, "grass", Rect2(-30, 20.6, 60, 4.0), 260, 30, 1.3)
	for bush: Array in BUSHES:
		var node := Flora.bush(int(bush[0].x) + 40, bush[1], bush[2])
		node.position = bush[0]
		place.add_child(node)
	_edges(place)
	_shore(place)
	var leaves := Flora.drift(Vector3(30, 5, 16))
	leaves.position = Vector3(0, 8, 2)
	place.add_child(leaves)


static func wreck(place: Node3D) -> void:
	var wires := SurfaceTool.new()
	wires.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last: Node3D = null
	for row: Array in POSTS:
		var post: Node3D = place._bring("Post", row[0], row[1])
		post.rotation.x = row[2]
		post.rotation.z = row[3]
		if last:
			for arm: float in [-2.1, -1.0, 1.0, 2.1]:
				_wire(wires, last.transform * Vector3(arm, 13.4, 0.28), post.transform * Vector3(arm, 13.4, 0.28))
		last = post
	Build.add(place, wires.commit(), Build.paint(Color("1b1d22"))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for row: Array in FLOTSAM:
		var node: Node3D = place._bring(row[0], row[1], row[2])
		node.rotation.x = row[3]
		node.rotation.z = row[4]
	for row: Array in SUNK:
		var node: Node3D = place._piece(row[0], row[1], row[2])
		node.rotation = row[3]
		place.add_child(node)


static func _wire(to: SurfaceTool, from: Vector3, end: Vector3) -> void:
	var side := (end - from).cross(Vector3.UP).normalized() * 0.035
	for i in 12:
		var u := i / 12.0
		var v := (i + 1) / 12.0
		var a := from.lerp(end, u) + Vector3.DOWN * 7.0 * u * (1.0 - u)
		var b := from.lerp(end, v) + Vector3.DOWN * 7.0 * v * (1.0 - v)
		for wide: Vector3 in [side, Vector3.UP * 0.035]:
			for at: Vector3 in [a - wide, b - wide, b + wide, a - wide, b + wide, a + wide, a - wide, b + wide, b - wide, a - wide, a + wide, b + wide]:
				to.set_normal(Vector3.UP)
				to.add_vertex(at)


static func drape(place: Node3D, house: Node3D, seed_: int) -> void:
	var box: AABB = house.find_children("*", "MeshInstance3D", true, false)[0].get_aabb()
	var size := house.scale.x
	var turn := house.transform.basis.orthonormalized()
	for face: Array in [[Vector3(box.position.x, 0, box.end.z), 0.0, box.size.x], [Vector3(box.end.x, 0, box.end.z), PI / 2.0, box.size.z], [Vector3(box.position.x, 0, box.position.z), -PI / 2.0, box.size.z]]:
		var low := -house.position.y - 0.4
		var foot: Vector3 = house.transform * face[0] + turn.y * low
		var wall := Transform3D(turn * Basis(Vector3.UP, face[1]), foot)
		var tall := box.end.y * size - low
		Flora.ivy(place, wall, Vector2(face[2] * size, tall * 0.8), seed_ * 7 + int(face[1] * 2.0))
		Flora.ivy(place, wall, Vector2(face[2] * size, tall), seed_ * 7 + 3 + int(face[1] * 2.0), true)


static func _wall(side: float, from: float, long: float) -> Transform3D:
	return Transform3D(Basis(Vector3(0, 0, side), Vector3.UP, Vector3(-side, 0, 0)), Vector3(side * SIDE, 0.0, from if side > 0.0 else from + long))


static func _turf(place: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for x in 5:
		for z in 3:
			var spots: Array[Transform3D] = []
			for i in 150 if x == 2 else 330:
				var at := Vector3(-30.0 + (x + rng.randf()) * 12.0, 0.0, -4.6 + (z + rng.randf()) * 9.4)
				if PUDDLES.all(func(p: Array) -> bool: return at.distance_to(p[0]) > p[1]):
					spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.65, 1.25)), at))
			Flora.plant(place, "turf", spots, x * 3 + z)


static func _edges(place: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var tufts: Array[Transform3D] = []
	for foot: Vector3 in FEET:
		for i in 12:
			var a := TAU * i / 12.0 + rng.randf()
			tufts.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * rng.randf_range(0.5, 0.9)), foot + Vector3(cos(a), 0, sin(a)) * rng.randf_range(1.9, 2.6)))
	Flora.plant(place, "grass", tufts, 7)
	var moss: Array[Transform3D] = []
	for i in 70:
		var x := rng.randf_range(-30.0, 30.0)
		if absf(x) > 13.0 or rng.randf() < 0.3:
			moss.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.4, 0.75)), Vector3(x, QUAY_TOP, SHORE - rng.randf_range(-0.2, 0.45))))
	Flora.plant(place, "grass", moss, 8)
	for side: float in [-1.0, 1.0]:
		Flora.ivy(place, Transform3D(Basis(), Vector3(-29.5 if side < 0.0 else 15.0, 0.0, SHORE + 0.48)), Vector2(14.5, 1.3), 90 + int(side), true)


static func _shore(place: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var reeds: Array[Transform3D] = []
	for i in 230:
		var x := rng.randf_range(-31.0, 31.0)
		var near := smoothstep(9.0, 17.0, absf(x))
		if sin(x * 0.9) + 0.6 * sin(x * 2.3 + 1.0) < 0.35 - near * 0.7:
			continue
		reeds.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * lerpf(0.55, rng.randf_range(0.7, 1.15), near)), Vector3(x, -0.35, SHORE - 0.9 - rng.randf() * lerpf(0.8, 2.6, near))))
	Flora.plant(place, "reeds", reeds, 10)
	var pads: Array[Transform3D] = []
	var blooms: Array[Transform3D] = []
	for raft: Vector2 in RAFTS:
		for i in 9:
			var at := raft + Vector2.from_angle(i * 2.4) * sqrt(i + 0.3) * 1.05
			var size := rng.randf_range(0.6, 1.25)
			pads.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(at.x, 0.1, at.y)))
			if i % 4 == 1:
				blooms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.2)), Vector3(at.x + 0.2, 0.2, at.y)))
	Flora.plant(place, "lily", pads, 11)
	Flora.plant(place, "bloom", blooms, 12)
	Flora.scatter(place, "duckweed", Rect2(-32, -12, 14, 5), 16, 13).position.y = 0.07
	Flora.scatter(place, "duckweed", Rect2(18, -12, 14, 5), 16, 14).position.y = 0.07
