extends "res://arena.gd"

const TANKS := [[Vector3(-13.5, 0, 3.0), 0.5], [Vector3(13.5, 0, 2.5), -0.4], [Vector3(-11.0, 0, 11.0), 0.2], [Vector3(9.5, 0, 10.5), -0.3], [Vector3(6.5, 0, -2.4), 0.3]]
const TREES := [Vector3(-19.6, 0, 2.5), Vector3(19.6, 0, 2.5), Vector3(-19.6, 0, 9.0), Vector3(19.6, 0, 9.0)]

const PUDDLES := [[Vector3(-6.5, 0, 0.5), 3.4], [Vector3(6.0, 0, 7.0), 3.8], [Vector3(13.5, 0, -1.5), 2.8], [Vector3(-14.5, 0, 7.5), 3.2]]


func _ready() -> void:
	for spot: Array in PUDDLES:
		main.hazards.patch("water", spot[0], spot[1], 1 << 30)
	for tank: Array in TANKS:
		_place("tank", main.street.tank(), tank[0], tank[1], cars)
		cars[-1].merge({fuse = -1, push = Vector3.ZERO})
	for i in TREES.size():
		_place("tree", main.street.tree(), TREES[i], i * 1.4, columns)


func _place(kind: String, node: Node3D, at: Vector3, turn: float, list: Array[Dictionary]) -> void:
	node.position = at
	node.scale = Vector3.ONE * 0.86
	node.rotation.y = turn
	node.find_child("*Line", true, false).material_override = Build.paint(Color("00a3bd"), true)
	add_child(node)
	list.append({kind = kind, pos = at, node = node})


func light_near(center: Vector3, radius: float) -> bool:
	for tree in near(columns, center, radius + 0.6):
		tree.lit = true
		_topple(tree, Build.flat(tree.pos - center).normalized())
	return super.light_near(center, radius)
