extends Node3D

const Build = preload("res://build.gd")
const COUNT := 6

var strength := 0.0
var _clock := 0


func _ready() -> void:
	var cloth := Build.paint(Color("241031"), false, Build.CRIMSON, 0.05)
	var cloak := CylinderMesh.new()
	cloak.top_radius = 0.08
	cloak.bottom_radius = 0.42
	cloak.height = 1.7
	cloak.radial_segments = 6
	var feather := PrismMesh.new()
	feather.size = Vector3(0.9, 2.1, 0.07)
	for i in COUNT:
		var spirit := Node3D.new()
		spirit.scale = Vector3.ONE * 1.3
		add_child(spirit)
		Build.add(spirit, cloak, cloth, Vector3(0, 0, -0.5), Vector3(PI / 2.0, 0, 0))
		Build.add(spirit, Build.ball(0.32), cloth, Vector3(0, 0.05, 0.45))
		Build.add(spirit, Build.ball(0.13), Build.paint(Color(3.0, 0.3, 0.6), true), Vector3(0, 0.1, 0.72))
		for side: float in [-1.0, 1.0]:
			var wing := Node3D.new()
			spirit.add_child(wing)
			Build.add(wing, feather, cloth, Vector3(1.05 * side, 0, -0.1), Vector3(PI / 2.0, 0, -PI / 2.0 * side))
	visible = false


func swarm(at: Vector3, hungry: bool) -> void:
	_clock += 1
	strength = move_toward(strength, 1.0 if hungry else 0.0, 0.035)
	visible = strength > 0.0
	position = at
	for i in COUNT:
		var a := TAU * i / COUNT + _clock * 0.075
		var out := lerpf(17.0, 3.9 + 0.6 * sin(_clock * 0.11 + i * 2.0), smoothstep(0.0, 1.0, strength))
		var spirit: Node3D = get_child(i)
		spirit.position = Vector3(cos(a) * out, lerpf(15.0, 0.9 + 1.5 * sin(_clock * 0.06 + i * 1.7), strength), sin(a) * out)
		spirit.rotation = Vector3(0.25, -a + 0.35, 0.3)
		for k in 2:
			spirit.get_child(3 + k).rotation.z = (0.25 + 0.65 * sin(_clock * 0.42 + i)) * [-1.0, 1.0][k]
