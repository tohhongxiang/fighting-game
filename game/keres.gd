extends Node3D

const Build = preload("res://build.gd")
const CLOTH := preload("res://shaders/keres.gdshader")
const DUSK := Color(0.3, 0.26, 0.38)
const COUNT := 5
const AHEAD := 5.0

var _spirits: Array[Node3D] = []
var _wings: Array[Node3D] = []
var _threads: Array[MeshInstance3D] = []
var _fades: Array[float] = []
var _strength := 0.0
var _wide := 0.0
var _clock := 0


func _ready() -> void:
	var feathers: Node3D = Build.parts("res://assets/keres/wing.glb").Wing
	for mesh: MeshInstance3D in feathers.find_children("*Skin", "MeshInstance3D", true, false):
		var plume: StandardMaterial3D = mesh.mesh.surface_get_material(0).duplicate()
		plume.albedo_color = DUSK
		mesh.material_override = plume
	var gold := Build.paint(Color(2.6, 1.7, 0.45, 0.8), true)
	for i in COUNT:
		var spirit := Node3D.new()
		add_child(spirit)
		_spirits.append(spirit)
		_fades.append(1.0)
		var body: Node3D = load("res://assets/keres/keres.glb").instantiate()
		body.scale = Vector3.ONE * 1.95
		body.position.y = -2.1
		spirit.add_child(body)
		var bone := Build.paint(Color(0.2, 0.18, 0.28), false, Build.INK, 0.02)
		for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			if mesh.name.contains("Leg"):
				mesh.visible = false
			elif mesh.name.contains("Eyes"):
				mesh.material_override = Build.paint(Color(3.2, 0.35, 0.7), true)
			elif mesh.name.contains("Hood") or mesh.name.contains("Cape") or mesh.name.contains("Body"):
				mesh.material_override = Build.shade(CLOTH, {hem = mesh.mesh.get_aabb().position.y if not mesh.name.contains("Hood") else -9.0})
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


func swarm(at: Vector3, hungry: bool, mourning: bool, waiting := false) -> void:
	_clock += 1
	if hungry and _strength == 0.0:
		_clock = 0
	_strength = move_toward(_strength, 1.0 if hungry or mourning or waiting else 0.0, 0.025)
	_wide = move_toward(_wide, 1.0 if mourning or waiting and not hungry else 0.0, 0.02)
	position = position.lerp(at, 0.08) if visible and not mourning and (waiting or _wide > 0.0) else at
	visible = _strength > 0.0
	if not visible:
		return
	var near := smoothstep(0.0, 1.0, _strength)
	for i in COUNT:
		var a := TAU * i / COUNT + _clock * lerpf(0.035, 0.015, _wide)
		var bite := pow(maxf(sin(_clock * 0.09 + i * 2.4), 0.0), 3.0) * (1.0 - _wide)
		var out := lerpf(24.0, lerpf(6.2 - 2.8 * bite, 20.0 if waiting else 11.0, _wide), near)
		var high := lerpf(20.0, lerpf(2.2 + 1.1 * sin(_clock * 0.05 + i * 1.7) - 1.2 * bite, 13.0 + sin(i * 2.0), _wide), near)
		var spirit := _spirits[i]
		spirit.position = Vector3(cos(a) * out, high, minf(sin(a) * out * (0.4 if waiting else 1.0), AHEAD))
		var heart := Vector3(0, lerpf(0.4, high - 2.0, _wide), 0)
		spirit.transform.basis = Basis.looking_at(spirit.position - heart) * Basis(Vector3.RIGHT, 0.45 + 0.35 * bite)
		for k in 2:
			_wings[i * 2 + k].rotation.y = (-0.25 - 0.75 * sin(_clock * 0.24 + i)) * [-1.0, 1.0][k]
			_wings[i * 2 + k].rotation.z = (0.25 + 0.3 * sin(_clock * 0.24 + i + 0.8)) * [-1.0, 1.0][k]
		_fades[i] = move_toward(_fades[i], float(mourning or not _blocks(spirit)), 0.1)
		spirit.scale = Vector3.ONE * maxf(_fades[i], 0.01)
		var thread := _threads[i]
		var gap := spirit.position + Vector3(0, -0.3, 0)
		thread.visible = hungry and near > 0.95 and _fades[i] > 0.9 and gap.length() > 0.5
		if thread.visible:
			thread.transform = Transform3D(Basis.looking_at(gap), gap * 0.5).scaled_local(Vector3(1.0 + bite * 1.5, 1.0 + bite * 1.5, gap.length()))


func _blocks(spirit: Node3D) -> bool:
	var main: Node3D = get_parent().main
	var ahead: Vector3 = -main._camera.basis.z
	return not main._camera.shot.is_valid() and (spirit.global_position - main._camera.position).dot(ahead) < (main.player.position - main._camera.position).dot(ahead) - 1.0
