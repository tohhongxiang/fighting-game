extends SceneTree
const WIDE := 64
const HALF := 32


func _initialize() -> void:
	assert(DisplayServer.get_name() != "headless", "the pixels live on the GPU: run with a window")
	var single: Array[Image] = []
	var corner: Array[Image] = []
	for z in WIDE:
		var one := Image.create_empty(WIDE, WIDE, false, Image.FORMAT_R16)
		var four := Image.create_empty(WIDE, WIDE, false, Image.FORMAT_RGBA8)
		for y in WIDE:
			for x in WIDE:
				var at := Vector3(_cell(x), _cell(y), _cell(z))
				one.set_pixel(x, y, Color(_hash(at), 0, 0))
				four.set_pixel(x, y, Color(_hash(at), _hash(_next(at, 1, 0)), _hash(_next(at, 0, 1)), _hash(_next(at, 1, 1))))
		single.append(one)
		corner.append(four)
	_keep(single, "lattice")
	_keep(corner, "corners")
	quit()


func _keep(layers: Array[Image], title: String) -> void:
	var map := ImageTexture3D.new()
	map.create(layers[0].get_format(), WIDE, WIDE, WIDE, false, layers)
	print(title, " ", ResourceSaver.save(map, "res://assets/noise/%s.res" % title, ResourceSaver.FLAG_COMPRESS))


func _cell(i: int) -> int:
	return i if i < HALF else i - WIDE


func _next(at: Vector3, x: int, y: int) -> Vector3:
	return Vector3(_cell(posmod(int(at.x) + x, WIDE)), _cell(posmod(int(at.y) + y, WIDE)), at.z)


func _hash(p: Vector3) -> float:
	p = p * Vector3(0.1031, 0.1030, 0.0973)
	p -= p.floor()
	p += Vector3.ONE * p.dot(Vector3(p.y, p.x, p.z) + Vector3.ONE * 33.33)
	return fposmod((p.x + p.y) * p.z, 1.0)
