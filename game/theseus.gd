extends RefCounted

const Build = preload("res://build.gd")
const NAME := "Asterion."
const CALLED := 96
const LEAP := 30
const CAUGHT := 34
const RETREAT := 42
const RUN_UP := 30
const POUNCE := 24
const AWAY := 34
const BACK := 11.0
const HORN_SIZE := 0.74
const ROOT := Vector3(-3.35, -0.6, 0.0)
const POINT := Vector3(0.9, 3.2, 3.1)
const DEEP := 1.3

var main: Node3D
var him: Node3D
var clock := 0
var stage := 0
var horn: Node3D

var _side := 1.0
var _from := Vector3.ZERO
var _spot := Vector3.ZERO
var _flung := Transform3D.IDENTITY


func _init(owner: Node3D) -> void:
	main = owner
	him = main.titan
	him.myth = him.Myth.LISTENS
	main.say(NAME, CALLED + 14)
	main.sfx.play("toll")
	main._camera.cut(main.cinema.call_)


func tick() -> bool:
	clock += 1
	match stage:
		0:
			_call()
		1:
			_leap()
		2:
			_fall_back()
		3:
			_run_up()
		4:
			_pounce()
		_:
			main.player.land(_from, _spot, float(clock) / AWAY)
			return clock >= AWAY
	return false


func _next() -> void:
	stage += 1
	clock = 0
	_from = main.player.position


func _call() -> void:
	main.player.take_aim(him.ankle(), main.player.position, false)
	if clock == 40:
		main.sfx.play("heart")
	if clock < CALLED:
		return
	_side = 1.0 if him.frame.horned[1] else -1.0
	main.sfx.play("dash")
	main.sfx.play("swing_heavy")
	main.hazards.spray("scarves", main.player.position + Vector3.UP, 2.0)
	main._camera.shot = main.cinema.flight
	_next()


func _leap() -> void:
	main.player.vault(_from, him.frame.on_head(him.Frame.HORN * Vector3(_side * 1.5, 1.4, 1.0)), float(clock) / LEAP)
	if clock < LEAP:
		return
	horn = him.snap_horn(int(_side > 0.0))
	_flung = horn.transform
	him.myth = him.Myth.REARS
	var at: Vector3 = main.player.position
	main.freeze = 16
	main.hit_shake = 0.5
	main.jolt(1.0, Vector3.DOWN)
	main.ink(at, 6)
	main.hazards.spray("chips", at, 2.6, Color("efe6cf"))
	main.hazards.spray("sparks", at, 1.6)
	main.hazards.flash(at, 11.0, Color("ffe9b0"), main.Hazards.STAR, 10)
	main.sfx.play("shatter")
	main.sfx.play("cry")
	main._camera.shot = main.cinema.lance
	_next()
	_spot = main.clamp_to_street(Build.flat(him.heart()) + him.frame.way() * BACK + him.frame.base().basis.x * 4.0, 1.0)


func _fall_back() -> void:
	main.player.land(_from, _spot, float(clock) / RETREAT)
	if clock < CAUGHT:
		var u := float(clock) / CAUGHT
		var to := _in_hand()
		var spin := Basis(Vector3(0.4, 0.2, 1.0).normalized(), TAU * 2.0 * (1.0 - u))
		horn.transform = Transform3D(_flung.basis.orthonormalized().slerp(to.basis.orthonormalized(), u) * spin, _flung.origin.lerp(to.origin, u) + Vector3.UP * 13.0 * u * (1.0 - u)).scaled_local(Vector3.ONE * lerpf(him.Frame.HEAD_SIZE, HORN_SIZE, u))
	else:
		if clock == CAUGHT:
			main.player.drop_blade()
			main.sfx.play("thud")
			main.hazards.wave(main.player.position + Vector3.UP * 1.5, 4.0, Build.ACT)
			main.jolt(0.25)
		horn.transform = _in_hand()
	if clock >= RETREAT:
		_next()


func _run_up() -> void:
	main.player.take_aim(him.heart(), main.clamp_to_street(Build.flat(him.heart()) + him.frame.way() * 3.0, 1.0), false)
	horn.transform = _in_hand()
	if clock >= RUN_UP:
		main.sfx.play("swing_heavy")
		main.sfx.play("dash")
		_next()


func _pounce() -> void:
	var out: Vector3 = (him.frame.way() + him.frame.base().basis.x * 0.7 + Vector3.UP * 0.35).normalized()
	main.player.vault(_from, him.heart() + out * 3.2 + Vector3.DOWN * 0.9, float(clock) / POUNCE)
	var held := _in_hand()
	var u := smoothstep(0.55, 1.0, float(clock) / POUNCE)
	var aimed := _pointed(him.heart() - out * DEEP, -out)
	horn.transform = Transform3D(held.basis.orthonormalized().slerp(aimed.basis.orthonormalized(), u), held.origin.lerp(aimed.origin, u)).scaled_local(Vector3.ONE * HORN_SIZE)
	if clock < POUNCE:
		return
	him.pierce(horn)
	him.shot_down()
	main.sfx.play("heavy")
	main.sfx.play("finisher")
	_next()
	_spot = main.clamp_to_street(Build.flat(him.heart()) + him.frame.way() * 17.0 + him.frame.base().basis.x * 5.0, 1.0)


func _in_hand() -> Transform3D:
	var grip: Transform3D = Transform3D(Basis.IDENTITY, main.player.position) * main.player.blade_at()
	var hold := _pointed(Vector3.ZERO, grip.basis.y.normalized())
	hold.origin = grip.origin - hold.basis * ROOT.lerp(POINT, 0.22)
	return hold


func _pointed(tip: Vector3, way: Vector3) -> Transform3D:
	var turn := Basis(Quaternion((POINT - ROOT).normalized(), way)).scaled(Vector3.ONE * HORN_SIZE)
	return Transform3D(turn, tip - turn * POINT)
