extends Node3D

const Hide = preload("res://hide.gd")
const Neck = preload("res://neck.gd")
const Spine = preload("res://spine.gd")
const SIZE := 0.62
const HINGE := Vector3(0, -0.1, -0.3)
const STEPS := 20
const LAG := 0.72
const CURL_LAG := 0.35
const STRETCH := Vector2(5.0, 12.0)
const SNAKE := 0.07
const CURL := 1.6
const SLACK := 0.09
const DROOP := 0.16
const FLOOR := 0.45

var id := 0
var root := Vector3.ZERO
var way := Vector3.UP
var pos := Vector3.ZERO
var was := Vector3.ZERO
var speed := Vector3.ZERO
var goal := Vector3.ZERO
var from := Vector3.ZERO
var gain := 1.0
var driven := false
var curls := false
var busy := false
var stone := false
var set_ := 0.0
var look := Vector3.BACK
var jaw := 0.3
var swell := 1.0
var swell_to := 1.0

var line := Neck.new()
var skull: Node3D

var _jaw: Node3D
var _spine: Spine
var _hide := Hide.new("asp")
var _kept := {}
var _path := PackedVector3Array()
var _slack := 0.0


func build(parts: Dictionary) -> void:
	skull = parts.AspSkull.duplicate()
	add_child(skull)
	_jaw = parts.AspJaw.duplicate()
	skull.add_child(_jaw)
	_hide.wear(skull, false, Hide.INK / SIZE)
	_hide.wear(_jaw, false, Hide.INK / SIZE)
	_spine = _hide.string(self, parts.Asp, SIZE * 0.62)
	line.length = 100.0


func mouth() -> Vector3:
	return pos + look * 1.6 * SIZE * swell


func tell(title: String, value: Variant) -> void:
	_hide.tell(title, value)


func pose(head: Transform3D, all_stone: float) -> void:
	set_ = move_toward(set_, 1.0 if stone else 0.0, 0.03)
	_hide.tell("stone", maxf(set_ * 1.4, all_stone))
	if set_ >= 1.0 or all_stone >= 1.0:
		if _kept.is_empty():
			_kept = {pos = head.affine_inverse() * pos, look = head.basis.inverse() * look, jaw = jaw}
		pos = head * (_kept.pos as Vector3)
		look = (head.basis * (_kept.look as Vector3)).normalized()
		jaw = _kept.jaw
		was = pos
	swell = lerpf(swell, swell_to, 0.2)
	var size := SIZE * swell
	var base := head * root
	var nape := pos - look * 1.1 * size
	var far := base.distance_to(nape)
	var out := head.basis * way
	var side := Vector3.UP.cross(look).normalized()
	var long := far * smoothstep(STRETCH.x, STRETCH.y, far)
	_slack = lerpf(_slack, 0.0 if driven and not curls else 1.0, 0.4 if driven and curls else 0.16)
	var path := PackedVector3Array()
	for i in STEPS + 1:
		var u := float(i) / STEPS
		var spot := nape.bezier_interpolate(nape - look * far * 0.4, base + out * far * 0.5, base, u)
		spot += side * sin(TAU * u) * long * (SNAKE + SLACK * _slack) * (CURL if driven and curls else 1.0) * (1.0 if id % 2 else -1.0)
		spot.y -= sin(PI * u) * long * DROOP * _slack
		if not _path.is_empty():
			spot = _path[i].lerp(spot, 1.0 - (CURL_LAG if driven and curls else LAG) * sin(PI * u))
		spot.y = maxf(spot.y, minf(FLOOR, maxf(nape.y, 0.0)))
		path.append(spot)
	_path = path
	line.joints = path
	var backs := PackedVector3Array()
	var up := look.cross(side).normalized()
	var back := up
	for i in STEPS:
		back = back.slide((path[i] - path[i + 1]).normalized()).normalized()
		backs.append(back)
	backs.append(back)
	line.backs = backs
	_spine.bend(line)
	skull.transform = Transform3D(Basis(side, up, look).scaled_local(Vector3.ONE * size), pos - look * 0.5 * size)
	_jaw.transform = Transform3D(Basis(Vector3.RIGHT, jaw), HINGE)
