extends Node3D

const Build = preload("res://build.gd")
const COUNT := 5

var _spirits: Array[Node3D] = []
var _wings: Array[Node3D] = []
var _threads: Array[MeshInstance3D] = []
var _strength := 0.0
var _wide := 0.0
var _clock := 0


func _ready() -> void:
	var feathers: Node3D = Build.parts("res://assets/keres/wing.glb").Wing
	var gold := Build.paint(Color(2.6, 1.7, 0.45, 0.8), true)
	for i in COUNT:
		var spirit := Node3D.new()
		add_child(spirit)
		_spirits.append(spirit)
		var body: Node3D = load("res://assets/keres/keres.glb").instantiate()
		body.scale = Vector3.ONE * 1.95
		body.position.y = -2.1
		spirit.add_child(body)
		var cloth := Build.paint(Color("8a74c9"), false, Color("e9e0ff"), 0.02)
		var bone := Build.paint(Color(1.1, 1.08, 1.2), false, Color("e9e0ff"), 0.02)
		for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			if mesh.name.contains("Leg"):
				mesh.visible = false
			elif mesh.name.contains("Eyes"):
				mesh.material_override = Build.paint(Color(3.2, 0.35, 0.7), true)
			elif mesh.name.contains("Hood") or mesh.name.contains("Cape") or mesh.name.contains("Body"):
				mesh.material_override = cloth
			else:
				bone.albedo_texture = mesh.mesh.surface_get_material(0).albedo_texture
				mesh.material_override = bone
		var anim: AnimationPlayer = body.find_child("AnimationPlayer", true, false)
		anim.get_animation("Dualwield_Melee_Attack_Slice").loop_mode = Animation.LOOP_LINEAR
		anim.play("Dualwield_Melee_Attack_Slice")
		anim.seek(0.3 * i)
		for side: float in [-1.0, 1.0]:
			var wing: Node3D = feathers.duplicate()
			wing.position = Vector3(0.22 * side, 0.25, -0.45)
			wing.scale = Vector3(side, 1, 1) * 1.15
			spirit.add_child(wing)
			_wings.append(wing)
		var thread := Build.add(self, Build.box(Vector3(0.07, 0.07, 1.0)), gold)
		_threads.append(thread)
	feathers.free()
	visible = false


func swarm(at: Vector3, hungry: bool, mourning: bool) -> void:
	_clock += 1
	if hungry and _strength == 0.0:
		_clock = 0
	_strength = move_toward(_strength, 1.0 if hungry or mourning else 0.0, 0.025)
	_wide = move_toward(_wide, 1.0 if mourning else 0.0, 0.02)
	visible = _strength > 0.0
	position = at
	if not visible:
		return
	var near := smoothstep(0.0, 1.0, _strength)
	for i in COUNT:
		var a := TAU * i / COUNT + _clock * lerpf(0.035, 0.015, _wide)
		var bite := pow(maxf(sin(_clock * 0.09 + i * 2.4), 0.0), 3.0) * (1.0 - _wide)
		var out := lerpf(24.0, lerpf(6.2 - 2.8 * bite, 11.0, _wide), near)
		var high := lerpf(20.0, lerpf(2.2 + 1.1 * sin(_clock * 0.05 + i * 1.7) - 1.2 * bite, 13.0 + sin(i * 2.0), _wide), near)
		var spirit := _spirits[i]
		spirit.position = Vector3(cos(a) * out, high, sin(a) * out)
		var heart := Vector3(0, lerpf(0.4, high - 2.0, _wide), 0)
		spirit.transform.basis = Basis.looking_at(spirit.position - heart) * Basis(Vector3.RIGHT, 0.45 + 0.35 * bite)
		for k in 2:
			_wings[i * 2 + k].rotation.y = (-0.25 - 0.75 * sin(_clock * 0.24 + i)) * [-1.0, 1.0][k]
			_wings[i * 2 + k].rotation.z = (0.25 + 0.3 * sin(_clock * 0.24 + i + 0.8)) * [-1.0, 1.0][k]
		var thread := _threads[i]
		var gap := spirit.position + Vector3(0, -0.3, 0)
		thread.visible = hungry and near > 0.95 and gap.length() > 0.5
		if thread.visible:
			thread.transform = Transform3D(Basis.looking_at(gap), gap * 0.5).scaled_local(Vector3(1.0 + bite * 1.5, 1.0 + bite * 1.5, gap.length()))
