extends Node3D

const Build = preload("res://build.gd")
const Clips = preload("res://hero_clips.gd")
const Cloth = preload("res://hero_cloth.gd")
const PAINT = preload("res://shaders/hero.gdshader")
const INK = preload("res://shaders/hero_ink.gdshader")
const TRAIL = preload("res://shaders/trail.gdshader")

const ARM := Vector2(0.44, 0.4)
const PALM := 0.095
const LEG := Vector2(0.5402, 0.5406)
const BLADE := 2.06
const MUZZLE := Vector3(0, 1.32, -0.085)
const POMMEL := -0.26
const STRIDE := Vector2(0.95, 2.5)
const CONTACT := Vector2(0.62, 1.1)
const FAR := 2.4
const TRAIL_LIFE := 8.0
const SLICES := 5
const SIDES := ["_l", "_r"]
const HEEL := deg_to_rad(62.0)


class Foot:
	var side: float
	var ball := Vector3.ZERO
	var turn := Basis.IDENTITY
	var down := true
	var u := 1.0
	var rate := 0.1
	var high := 0.1
	var from := Vector3.ZERO
	var goal := Vector3.ZERO
	var yaw := 0.0

	func rise(at: Vector3, to: Vector3, angle: float, frames: float, height: float) -> void:
		down = false
		u = 0.0
		rate = 1.0 / maxf(frames, 1.0)
		high = height
		from = ball - at
		goal = to
		yaw = angle


var stride := 0.0
var landed := false
var feet: Array[Foot] = [Foot.new(), Foot.new()]
var elbows := [Vector3.ZERO, Vector3.ZERO]
var knees := [Vector3.ZERO, Vector3.ZERO]
var shoulders := [Vector3.ZERO, Vector3.ZERO]
var palms := [Vector3.ZERO, Vector3.ZERO]
var hips := Transform3D.IDENTITY
var chest := Transform3D.IDENTITY
var head := Transform3D.IDENTITY
var blade_at := Transform3D.IDENTITY
var cloth: Cloth
var blade: MeshInstance3D
var paints: Array[ShaderMaterial] = []

var _rig: Skeleton3D
var _bones := {}
var _fix: Array[Transform3D] = []
var _was: Array[Transform3D] = []
var _now: Array[Transform3D] = []
var _blade_was := Transform3D.IDENTITY
var _bent := 0
var _joints := {}
var _pose: Array[Vector3] = []
var _rate: Array[Vector3] = []
var _off: Array[Vector3] = []
var _push: Array[Vector3] = []
var _clip := ""
var _age := 0.0
var _heading := 0.0
var _at := Vector3.ZERO
var _speed := Vector3.ZERO
var _lean := Vector3.ZERO
var _run := 0.0
var _way := 0.0
var _nod := Vector2.ZERO
var _grips := [Vector3.FORWARD, Vector3.FORWARD]
var _clock := 0.0
var _slip := 0.0
var _cuts: Array[Dictionary] = []
var _swings := 0
var _ribbon: ImmediateMesh
var _trail_paint: ShaderMaterial


func _ready() -> void:
	var model: Node3D = load("res://assets/hero/hero.glb").instantiate()
	add_child(model)
	_rig = model.find_children("*", "Skeleton3D", true, false)[0]
	blade = model.find_child("Blade", true, false)
	model.remove_child(blade)
	blade.owner = null
	blade.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(blade)
	for mesh: MeshInstance3D in _rig.find_children("*", "MeshInstance3D", false, false) + [blade]:
		var paint := ShaderMaterial.new()
		paint.shader = PAINT
		paint.next_pass = ShaderMaterial.new()
		paint.next_pass.shader = INK
		paint.next_pass.set_shader_parameter("sheet", mesh.name == "Cloak")
		mesh.material_override = paint
		mesh.custom_aabb = AABB(Vector3(-4, -3, -4), Vector3(8, 9, 8))
		paints.append(paint)
	paints[-1].set_shader_parameter("shine", 1.0)
	for i in _rig.get_bone_count():
		var rest := _rig.get_bone_global_rest(i)
		_bones[_rig.get_bone_name(i)] = i
		_joints[_rig.get_bone_name(i)] = rest.origin
		_now.append(rest)
		_fix.append(rest)
	_ribbon = ImmediateMesh.new()
	_trail_paint = ShaderMaterial.new()
	_trail_paint.shader = TRAIL
	var trail := Build.add(self, _ribbon, _trail_paint)
	trail.top_level = true
	trail.transform = Transform3D.IDENTITY
	trail.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	trail.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 40, 120))
	_measure()


func _measure() -> void:
	var reach := Vector3(1, -1, 0).normalized()
	for title: String in ["hips", "spine", "chest", "head"]:
		_fix[_bones[title]] = Transform3D(Basis.IDENTITY, _joints[title]).affine_inverse() * _now[_bones[title]]
	for k in 2:
		var arm := Vector3(reach.x * [1.0, -1.0][k], reach.y, 0)
		_fit("upper" + SIDES[k], arm, Vector3.FORWARD)
		_fit("fore" + SIDES[k], arm, Vector3.FORWARD)
		_fit("hand" + SIDES[k], Vector3.BACK, arm)
		_fit("thigh" + SIDES[k], _joints["shin" + SIDES[k]] - _joints["thigh" + SIDES[k]], Vector3.BACK)
		_fit("shin" + SIDES[k], _joints["foot" + SIDES[k]] - _joints["shin" + SIDES[k]], Vector3.BACK)
		_fit("foot" + SIDES[k], Vector3.UP, Vector3.BACK, _joints["toe" + SIDES[k]])
		_fit("toe" + SIDES[k], Vector3.UP, Vector3.BACK)
		feet[k].side = [1.0, -1.0][k]
	var rest := PackedVector3Array()
	for r in Cloth.ROWS:
		for c in Cloth.COLS:
			rest.append(_joints["cloak%d%d" % [c, r]])
	for i in Cloth.BRAID - 1:
		rest.append(_joints["braid%d" % i])
	rest.append(rest[-1] * 2.0 - rest[-2])
	for i in Cloth.TAIL - 1:
		rest.append(_joints["tail%d" % i])
	rest.append(rest[-1] * 2.0 - rest[-2])
	cloth = Cloth.new(rest)
	_drape(rest, func(title: String, frame: Transform3D) -> void: _fix[_bones[title]] = frame.affine_inverse() * _now[_bones[title]])


func _fit(title: String, y: Vector3, z: Vector3, at := Vector3.INF) -> void:
	_fix[_bones[title]] = _frame(_joints[title] if at == Vector3.INF else at, y, z).affine_inverse() * _now[_bones[title]]


static func _frame(at: Vector3, y: Vector3, z: Vector3) -> Transform3D:
	var up := y.normalized()
	var out := z.slide(up).normalized()
	return Transform3D(Basis(up.cross(out), up, out), at)


func _put(title: String, frame: Transform3D) -> void:
	var i: int = _bones[title]
	_now[i] = frame * _fix[i]


func step(clip: String, age: float, at: Vector3, facing: Vector3, gaze: Vector3) -> void:
	_clock += 1.0
	_slip *= 0.8
	if _pose.is_empty():
		_begin(at, facing)
	elif at.distance_to(_at) > FAR:
		cloth.shift(at - _at)
		for foot in feet:
			foot.ball += at - _at
		_at = at
	_speed = at - _at
	var before := _at
	_at = at
	var turned := wrapf(atan2(facing.x, facing.z) - _heading, -PI, PI)
	_heading += turned
	_off[Clips.TURN].y -= turned
	_off[Clips.BLADE].x -= turned
	_lead(facing)
	var goal := _goal(clip, age, gaze)
	if clip != _clip or age < _age:
		_change(clip, age, goal, gaze)
	_age = age
	_soften(Clips.CLIPS[clip].pace if clip in Clips.CLIPS else 0.34 if clip == "aim" else 0.2)
	var last := _pose
	_pose = _summed(goal)
	for i in 7:
		_rate[i] = _pose[i] - last[i]
	_walk(clip, age)
	_was = _now.duplicate()
	_blade_was = blade_at
	_solve(clip, gaze)
	_hang()
	_cut(clip, age, before, last, gaze)
	_bent = Engine.get_physics_frames()


func drift(amount: float) -> void:
	if _clip not in Clips.CLIPS or _pose.is_empty():
		return
	_slip += amount
	_pose = _summed(_goal(_clip, _age + _slip, _at + Vector3.BACK))
	_was = _now.duplicate()
	_blade_was = blade_at
	_solve(_clip, Vector3.INF)
	_bent = Engine.get_physics_frames()


func kick(gaze: Vector3) -> void:
	for i in 6:
		_off[i] *= 0.3
		_push[i] = Vector3.ZERO
	var back := (Basis.from_euler(_pose[Clips.TURN]) * Basis.from_euler(_pose[Clips.CHEST])).inverse() * Basis(Vector3.UP, _pose[Clips.BLADE].x).z
	_push[Clips.GRIP] = back * -0.3 + Vector3(0, 0.36, 0)
	_push[Clips.BLADE] = Vector3(-0.16, 1.05, 0.15)
	_push[Clips.CHEST] = Vector3(-0.22, -0.34, 0)
	_push[Clips.TURN] = Vector3(-0.12, -0.16, 0)
	_push[Clips.HIPS] = Vector3(0, -0.05, -0.11)
	_push[Clips.LEFT] = Vector3(0.14, 0.2, -0.12)
	_pose = _summed(_goal("aim", 0.0, gaze))
	_solve("aim", gaze)
	_was = _now.duplicate()
	_blade_was = blade_at


func muzzle(gaze: Vector3) -> Vector3:
	return _at + _body(_aimed(Clips.rest(Clips.AIM), gaze))[2] * MUZZLE


func spot(title: String) -> Vector3:
	return (_now[_bones[title]] * _fix[_bones[title]].affine_inverse()).origin


func _begin(at: Vector3, facing: Vector3) -> void:
	_heading = atan2(facing.x, facing.z)
	_at = at
	_clip = "move"
	_pose = Clips.rest(Clips.IDLE)
	for i in 7:
		_rate.append(Vector3.ZERO)
		_off.append(Vector3.ZERO)
		_push.append(Vector3.ZERO)
	for foot in feet:
		_stand(foot)
		foot.ball = at + foot.goal
		foot.turn = Basis(Vector3.UP, foot.yaw)
	_solve("move", Vector3.INF)
	cloth.settle(_pins())
	for i in 90:
		_hang()
	_was = _now.duplicate()
	_blade_was = blade_at


func _lead(facing: Vector3) -> void:
	var fast := _speed.length()
	_run = lerpf(_run, clampf(fast / 0.175, 0.0, 1.0), 0.35)
	if fast > 0.02:
		var way := wrapf(atan2(_speed.x, _speed.z) - _heading, -PI, PI)
		_way = lerp_angle(_way, way, 0.4)
	elif _run < 0.05:
		_way = 0.0
	var gain := Basis(Vector3.UP, _heading).inverse() * _speed
	var want := Vector3((gain.z - _lean.y) * 1.6, gain.z, clampf(-gain.x * 1.2, -0.3, 0.3))
	_lean = _lean.lerp(want, 0.22)


func _goal(clip: String, age: float, gaze: Vector3) -> Array[Vector3]:
	if clip in Clips.CLIPS:
		var held := Clips.sample(clip, age)
		if Clips.CLIPS[clip].get("shiver", false):
			held[Clips.GRIP] += Vector3(sin(_clock * 1.9), sin(_clock * 2.3), 0) * 0.006 * clampf(age / 46.0, 0.0, 1.0)
		return held
	var still := Clips.rest(Clips.IDLE)
	var breath := sin(_clock * 0.045)
	still[Clips.HIPS] += Vector3(0.012 * sin(_clock * 0.0225), 0.01 * breath, 0)
	still[Clips.CHEST] += Vector3(-0.025 * breath, 0.02 * sin(_clock * 0.0225), 0)
	still[Clips.GRIP] += Vector3(0, 0.006 * breath, 0)
	still[Clips.LEFT] += Vector3(0.01 * breath, 0.012 * breath, 0)
	var pose: Array[Vector3] = still
	if _run > 0.01:
		var go := Clips.rest(Clips.RUN)
		var beat := TAU * stride
		var twist := cos(beat - 0.35)
		var back := absf(_way) > deg_to_rad(110.0)
		var turn := wrapf(_way + PI, -PI, PI) if back else _way
		go[Clips.TURN] += Vector3(_lean.x, turn * 0.8 - 0.24 * twist, _lean.z - 0.05 * sin(beat))
		if back:
			go[Clips.TURN].x = -0.05
		go[Clips.CHEST] += Vector3(0.03 * cos(beat * 2.0), 0.52 * twist - turn * 0.5, 0.04 * sin(beat))
		go[Clips.HIPS] += Vector3(0.02 * sin(beat), -0.05 * cos(2.0 * (beat - TAU * _duty() * 0.5)), 0)
		go[Clips.GRIP] += Vector3(-0.02 * twist, 0.03 * sin(beat * 2.0), 0.1 * twist)
		go[Clips.BLADE] += Vector3(0.1 * twist, 0.05 * sin(beat * 2.0 + 0.6), 0)
		go[Clips.LEFT] += Vector3(-0.1 * maxf(-twist, 0.0), 0.16 * maxf(-twist, 0.0), -0.36 * twist)
		var part := smoothstep(0.0, 0.8, _run)
		for i in 7:
			pose[i] = still[i].lerp(go[i], part)
	return _aimed(pose, gaze) if clip == "aim" else pose


func _aimed(pose: Array[Vector3], gaze: Vector3) -> Array[Vector3]:
	var aim := Clips.rest(Clips.AIM)
	var gap := gaze - _at - Vector3.UP * 1.85
	aim[Clips.BLADE].x = wrapf(atan2(gap.x, gap.z) - _heading, -PI, PI)
	aim[Clips.BLADE].y = clampf(atan2(gap.y, Build.flat(gap).length()), -0.3, 0.85)
	aim[Clips.CHEST].x -= aim[Clips.BLADE].y * 0.3
	aim[Clips.CHEST].y = aim[Clips.TURN].y + aim[Clips.CHEST].y - lerpf(aim[Clips.TURN].y, pose[Clips.TURN].y, _run)
	aim[Clips.TURN].y = lerpf(aim[Clips.TURN].y, pose[Clips.TURN].y, _run)
	aim[Clips.TURN].x = lerpf(aim[Clips.TURN].x, pose[Clips.TURN].x * 0.4, _run)
	aim[Clips.TURN].z = pose[Clips.TURN].z
	aim[Clips.HIPS] = aim[Clips.HIPS].lerp(pose[Clips.HIPS], _run)
	var way := Basis.from_euler(Vector3(-aim[Clips.BLADE].y, aim[Clips.BLADE].x, 0)).z
	aim[Clips.GRIP] = Vector3(-0.225, -0.05, 0) + (Basis.from_euler(aim[Clips.TURN]) * Basis.from_euler(aim[Clips.CHEST])).inverse() * way * 0.86
	return aim


func _change(clip: String, age: float, goal: Array[Vector3], gaze: Vector3) -> void:
	var next := _goal(clip, age + 1.0, gaze)
	var wind := roundf((_pose[Clips.TURN].y - goal[Clips.TURN].y) / TAU) * TAU
	for i in 7:
		_push[i] = _rate[i] - (next[i] - goal[i])
		_off[i] = _pose[i] - goal[i] + _push[i]
	_off[Clips.TURN].y -= wind
	_off[Clips.BLADE].x -= wind
	_off[Clips.TURN].x -= roundf(_off[Clips.TURN].x / TAU) * TAU
	_off[Clips.BLADE].y -= roundf(_off[Clips.BLADE].y / TAU) * TAU
	_off[Clips.BLADE].z -= roundf(_off[Clips.BLADE].z / TAU) * TAU
	if absf(_off[Clips.BLADE].y) > PI * 0.6:
		_off[Clips.BLADE] = _flipped(_off[Clips.BLADE], goal[Clips.BLADE])
	_clip = clip
	_swings += 1


func _flipped(off: Vector3, goal: Vector3) -> Vector3:
	var now := off + goal
	var other := Vector3(now.x - PI, PI - now.y, now.z + PI) - goal
	return Vector3(wrapf(other.x, -PI * 1.3, PI * 0.7), wrapf(other.y, -PI, PI), wrapf(other.z, -PI, PI))


func _soften(pace: float) -> void:
	var keep := exp(-pace)
	for i in 7:
		var swing := (_push[i] + _off[i] * pace)
		_off[i] = (_off[i] + swing) * keep
		_push[i] = (_push[i] - swing * pace) * keep


func _summed(goal: Array[Vector3]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in 7:
		out.append(goal[i] + _off[i])
	return out


func _body(pose: Array[Vector3]) -> Array[Transform3D]:
	var way := Basis(Vector3.UP, _heading)
	var low := Transform3D(way * Basis.from_euler(pose[Clips.TURN]), way * pose[Clips.HIPS])
	var middle := Transform3D(low.basis * Basis.from_euler(pose[Clips.CHEST] * 0.5), low * Vector3(0, 0.2, 0))
	var top := Transform3D(low.basis * Basis.from_euler(pose[Clips.CHEST]), middle * Vector3(0, 0.22, 0))
	var shoulder := top * Vector3(-0.225, 0.31, -0.01)
	var grip := top * (Vector3(0, 0.31, 0) + pose[Clips.GRIP])
	var arm := grip - shoulder
	grip = shoulder + arm.normalized() * clampf(arm.length(), 0.3, 0.9)
	grip.y = maxf(grip.y, 0.12 - _at.y)
	var aim := pose[Clips.BLADE]
	var across := Basis(Vector3.UP, _heading + aim.x)
	var tip := across * Vector3(0, sin(aim.y), cos(aim.y))
	var least := (0.04 - _at.y - grip.y) / BLADE
	if tip.y < least:
		var flat := Vector3(tip.x, 0, tip.z).normalized()
		tip = flat * sqrt(maxf(1.0 - least * least, 0.0)) + Vector3.UP * least
	var edge := across.x * cos(aim.z) + tip.cross(across.x).normalized() * sin(aim.z)
	return [low, top, _frame(grip, tip, edge), middle]


func _duty() -> float:
	return lerpf(CONTACT.x, CONTACT.y, _run) / (2.0 * lerpf(STRIDE.x, STRIDE.y, _run))


func _stand(foot: Foot) -> void:
	var guard: Vector3 = Clips.GUARD.left if foot.side > 0.0 else Clips.GUARD.right
	foot.goal = Basis(Vector3.UP, _heading) * Vector3(guard.x, 0, guard.z)
	foot.yaw = _heading + deg_to_rad(guard.y)


func _walk(clip: String, age: float) -> void:
	landed = false
	if clip in ["move", "aim"] and _run > 0.12 and _speed.length() > 0.01:
		_stride()
		return
	var table: Dictionary = Clips.CLIPS.get(clip, {})
	var air: Array = table.get("air", [1.0, 0.0])
	for k in 2:
		var foot := feet[k]
		var step_: Array = []
		for row: Array in table.get("steps", []):
			if (row[0] == "left") == (foot.side > 0.0):
				step_ = row
		if not step_.is_empty() and age >= step_[1] and age < step_[1] + 1.0:
			var to: Vector3 = step_[3]
			foot.rise(_at, Basis(Vector3.UP, _heading) * Vector3(to.x, 0, to.z), _heading + deg_to_rad(to.y), step_[2] - step_[1], step_[4])
		elif age >= air[0] and age < air[1] and (step_.is_empty() or age < step_[1]):
			_tuck(foot, table.left if foot.side > 0.0 else table.right)
			continue
		if foot.down:
			var other := feet[1 - k]
			if table.is_empty() and other.down:
				_stand(foot)
				var gap := (foot.ball - _at).distance_to(foot.goal)
				if gap > 0.3 or absf(angle_difference(atan2(foot.turn.z.x, foot.turn.z.z), foot.yaw)) > 0.9:
					foot.rise(_at, foot.goal, foot.yaw, 8.0, 0.1)
			_reach(foot, table.is_empty())
		if not foot.down:
			_fly(foot)


func _reach(foot: Foot, _free: bool) -> void:
	var hip := _at + _body(_pose)[0] * Vector3(0.11 * foot.side, 0, 0)
	if hip.distance_to(foot.ball) > 1.22:
		_stand(foot)
		foot.rise(_at, foot.goal, foot.yaw, 5.0, 0.12)


func _fly(foot: Foot) -> void:
	foot.u = minf(foot.u + foot.rate, 1.0)
	var u := smoothstep(0.0, 1.0, foot.u)
	var spot := foot.from.lerp(foot.goal, u)
	spot.y = lerpf(foot.from.y, 0.0, foot.u * foot.u) + foot.high * sin(PI * foot.u)
	foot.ball = _at + spot
	var flat := Basis(Vector3.UP, foot.yaw) * Basis(Vector3.RIGHT, 0.7 * sin(PI * foot.u) * (1.0 - foot.u))
	foot.turn = foot.turn.orthonormalized().slerp(flat, foot.u)
	if foot.u >= 1.0:
		foot.down = true
		foot.ball.y = 0.0
		foot.turn = Basis(Vector3.UP, foot.yaw)


func _tuck(foot: Foot, at: Vector3) -> void:
	foot.down = false
	var low := _body(_pose)[0]
	var to := low * at
	to.y = maxf(to.y, 0.03 - _at.y)
	foot.ball = _at + (foot.ball - _at + _speed).lerp(to, 0.5)
	foot.turn = foot.turn.orthonormalized().slerp(low.basis * Basis(Vector3.RIGHT, 0.7), 0.5)


func _stride() -> void:
	var step_long := lerpf(STRIDE.x, STRIDE.y, _run)
	var contact := lerpf(CONTACT.x, CONTACT.y, _run)
	var duty := contact / (2.0 * step_long)
	stride = fposmod(stride + _speed.length() / (2.0 * step_long), 1.0)
	var way := _speed.normalized()
	var side := Vector3.UP.cross(way)
	var back := absf(_way) > deg_to_rad(110.0)
	var yaw := atan2(way.x, way.z) + (PI if back else 0.0)
	for foot in feet:
		var u := fposmod(stride + (0.0 if foot.side > 0.0 else 0.5), 1.0)
		var lane := side * foot.side * (-0.07 if back else 0.07)
		if u < duty:
			if not foot.down:
				foot.ball = _at + lane + way * (contact * 0.42 - u * 2.0 * step_long)
				foot.ball.y = 0.0
				foot.down = true
				landed = true
			var roll := smoothstep(0.35, 1.0, u / duty) * 0.95
			foot.turn = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.0 if back else roll)
			var hip := _at + _body(_pose)[0].origin
			if Vector2(hip.x - foot.ball.x, hip.z - foot.ball.z).length() < 0.95:
				continue
		if foot.down:
			foot.down = false
			foot.from = foot.ball - _at
		var v := clampf((u - duty) / (1.0 - duty), 0.0, 1.0)
		var start := foot.from
		var keys := [
			Vector4(0.0, start.dot(way), start.y, 0.95), Vector4(0.22, -contact * 0.72, 0.5 * _run + 0.08, 1.7),
			Vector4(0.5, -0.02, 0.56 * _run + 0.1, 1.15), Vector4(0.78, contact * 0.6, 0.3 * _run + 0.05, 0.0), Vector4(1.0, contact * 0.42, 0.0, 0.0),
		]
		var i := 0
		while i < 3 and v > keys[i + 1].x:
			i += 1
		var a: Vector4 = keys[i]
		var b: Vector4 = keys[i + 1]
		var pre: Vector4 = keys[maxi(i - 1, 0)]
		var post: Vector4 = keys[mini(i + 2, 4)]
		var w := (v - a.x) / (b.x - a.x)
		var spot := Vector3(a.y, a.z, a.w).cubic_interpolate(Vector3(b.y, b.z, b.w), Vector3(pre.y, pre.z, pre.w), Vector3(post.y, post.z, post.w), w)
		var drift_ := lane.lerp(start - way * start.dot(way) - Vector3.UP * start.y, 1.0 - v)
		foot.ball = _at + way * spot.x + Vector3.UP * maxf(spot.y, 0.0) + drift_
		foot.turn = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.4 if back else spot.z)


func _solve(clip: String, gaze: Vector3) -> void:
	var body := _body(_pose)
	hips = body[0]
	chest = body[1]
	blade_at = body[2]
	_put("hips", hips)
	_put("spine", body[3])
	_put("chest", chest)
	_look(clip, gaze)
	for k in 2:
		_leg(k)
	_arm(1, blade_at.origin, blade_at.basis.y)
	var hold := clampf(_pose[Clips.LOOK].z, 0.0, 1.0)
	var free := chest * (Vector3(0, 0.31, 0) + _pose[Clips.LEFT])
	var rest := (chest.basis * Vector3(-0.25, 0.25, 1)).normalized()
	_arm(0, free.lerp(blade_at * Vector3(0, POMMEL, 0), hold), rest.lerp(blade_at.basis.y, hold))


func _look(clip: String, gaze: Vector3) -> void:
	var front := chest.basis.z
	var upright := smoothstep(0.35, 0.85, chest.basis.y.y)
	var yaw := atan2(front.x, front.z)
	var want := Vector2(_pose[Clips.LOOK].x, _pose[Clips.LOOK].y)
	var to := _heading
	if gaze != Vector3.INF and clip in ["move", "aim", "charge"] and _run < 0.6:
		var gap := gaze - _at - Vector3.UP * 2.0
		to = atan2(gap.x, gap.z)
		want.y -= clampf(atan2(gap.y, maxf(Build.flat(gap).length(), 1.0)), -0.3, 0.4)
	want.x = clampf(wrapf(to + want.x - yaw, -PI, PI), -1.15, 1.15)
	_nod = _nod.lerp(want, 0.3)
	var free := Basis(Vector3.UP, yaw + _nod.x) * Basis(Vector3.RIGHT, _nod.y)
	var bound := chest.basis * Basis(Vector3.RIGHT, _nod.y)
	head = Transform3D(bound.slerp(free, upright * 0.85), chest * Vector3(0, 0.46, 0.0))
	_put("head", head)


static func _bent_joint(from: Vector3, to: Vector3, sizes: Vector2, pole: Vector3) -> Vector3:
	var gap := to - from
	var far := clampf(gap.length(), 0.1, sizes.x + sizes.y - 0.0005)
	var along := (sizes.x * sizes.x + far * far - sizes.y * sizes.y) / (2.0 * far)
	var way := gap.normalized()
	return from + way * along + pole.slide(way).normalized() * sqrt(maxf(sizes.x * sizes.x - along * along, 0.0))


func _leg(k: int) -> void:
	var foot := feet[k]
	var hip := hips * Vector3(0.11 * foot.side, 0, 0)
	var ball := foot.ball - _at + Vector3.UP * 0.03
	var most := LEG.x + LEG.y - 0.004
	var turn := foot.turn
	var ankle := ball + turn * Vector3(0, 0.09, -0.17)
	var lift := 0.0
	while hip.distance_to(ankle) > most and lift < HEEL and foot.down:
		lift += 0.06
		turn = foot.turn * Basis(Vector3.RIGHT, lift)
		ankle = ball + turn * Vector3(0, 0.09, -0.17)
	if hip.distance_to(ankle) > most:
		ankle = hip + (ankle - hip).normalized() * most
	var pole := turn.z * 0.6 + hips.basis.z * 1.0 + hips.basis.x * 0.12 * foot.side
	if foot.down:
		pole = Basis(Vector3.UP, atan2(foot.turn.z.x, foot.turn.z.z)).z * 0.8 + hips.basis.z * 0.8 + Vector3.UP * 0.2
	var knee := _bent_joint(hip, ankle, LEG, pole)
	var bend := knee - hip.lerp(ankle, 0.5)
	if bend.length() < 0.02:
		bend = pole
	knees[k] = knee
	_put("thigh" + SIDES[k], _frame(hip, knee - hip, bend))
	_put("shin" + SIDES[k], _frame(knee, ankle - knee, bend))
	var sole := Transform3D(turn, ankle - turn * Vector3(0, 0.09, -0.17))
	_put("foot" + SIDES[k], sole)
	_put("toe" + SIDES[k], Transform3D(Basis(Vector3.UP, atan2(turn.z.x, turn.z.z)), sole.origin) if foot.down else sole)


func _arm(k: int, palm: Vector3, rod: Vector3) -> void:
	var side: float = [1.0, -1.0][k]
	var root := chest * Vector3(0.225 * side, 0.31, -0.01)
	var reach := palm - root
	root += chest.basis * (chest.basis.inverse() * reach * Vector3(0.0, 0.08, 0.08)).limit_length(0.05)
	reach = palm - root
	palm = root + reach.normalized() * minf(reach.length(), ARM.x + ARM.y + PALM - 0.02)
	rod = rod.normalized()
	var pole := chest.basis * Vector3(0.35 * side, -0.7, -0.75)
	var out: Vector3 = _grips[k]
	var elbow := root
	var wrist := palm
	for i in 3:
		var fore := (palm - (root if i == 0 else elbow)).slide(rod)
		if fore.length() > 0.04:
			out = out.slide(rod).normalized().lerp(fore.normalized(), 0.75).normalized()
		wrist = palm - out * PALM
		var gap := wrist - root
		wrist = root + gap.normalized() * minf(gap.length(), ARM.x + ARM.y - 0.002)
		elbow = _bent_joint(root, wrist, ARM, pole)
	_grips[k] = out
	var bend := elbow - root.lerp(wrist, 0.5)
	if bend.length() < 0.02:
		bend = pole
	shoulders[k] = root
	elbows[k] = elbow
	palms[k] = wrist + out * PALM
	_put("upper" + SIDES[k], _frame(root, elbow - root, bend))
	_put("fore" + SIDES[k], _frame(elbow, wrist - elbow, bend))
	_put("hand" + SIDES[k], _frame(wrist + out * PALM, rod, out))


func _pins() -> PackedVector3Array:
	var pins := PackedVector3Array()
	var top := Transform3D(chest.basis, _at + chest.origin) * Transform3D(Basis.IDENTITY, -_joints.chest)
	var skull := Transform3D(head.basis, _at + head.origin) * Transform3D(Basis.IDENTITY, -_joints.head)
	for i in cloth.points.size():
		if i < Cloth.COLS * Cloth.ROWS:
			pins.append(top * _joints["cloak%d%d" % [i % Cloth.COLS, i / Cloth.COLS]])
		elif i < Cloth.COLS * Cloth.ROWS + Cloth.BRAID:
			pins.append(skull * (_joints.braid0 + Vector3(0.012, -0.135, 0.01) * (i - Cloth.COLS * Cloth.ROWS)))
		else:
			pins.append(skull * (_joints.tail0 + Vector3(0, -0.12, -0.075) * (i - Cloth.COLS * Cloth.ROWS - Cloth.BRAID)))
	return pins


func _hang() -> void:
	var up := Vector3.UP * 0.05
	var body := [
		[_at + hips.origin, _at + chest * Vector3(0, 0.18, 0), 0.2], [_at + chest * Vector3(-0.16, 0.24, 0), _at + chest * Vector3(0.16, 0.24, 0), 0.16],
		[_at + hips.origin + up, _at + knees[0], 0.15], [_at + hips.origin + up, _at + knees[1], 0.15],
		[_at + knees[0], feet[0].ball + up, 0.12], [_at + knees[1], feet[1].ball + up, 0.12], [_at + head * Vector3(0, 0.16, 0), _at + head * Vector3(0, 0.36, 0), 0.2],
	]
	cloth.step(_pins(), body, chest.basis, _speed.length())
	var points := cloth.points.duplicate()
	for i in points.size():
		points[i] -= _at
	_drape(points, _put)


func _drape(points: PackedVector3Array, place: Callable) -> void:
	for r in Cloth.ROWS:
		for c in Cloth.COLS:
			var i := r * Cloth.COLS + c
			var along := points[mini(r + 1, Cloth.ROWS - 1) * Cloth.COLS + c] - points[maxi(r - 1, 0) * Cloth.COLS + c]
			var across := points[r * Cloth.COLS + mini(c + 1, Cloth.COLS - 1)] - points[r * Cloth.COLS + maxi(c - 1, 0)]
			place.call("cloak%d%d" % [c, r], _frame(points[i], along, across.cross(along)))
	var first := Cloth.COLS * Cloth.ROWS
	for run: Array in [["braid", first, Cloth.BRAID], ["tail", first + Cloth.BRAID, Cloth.TAIL]]:
		var out := Vector3.BACK if place != _put else head.basis.z
		for i: int in run[2] - 1:
			var way := points[run[1] + i + 1] - points[run[1] + i]
			out = out.slide(way.normalized())
			out = out.normalized() if out.length() > 0.05 else way.cross(Vector3.RIGHT).normalized()
			place.call("%s%d" % [run[0], i], _frame(points[run[1] + i], way, out))


func _cut(clip: String, age: float, before: Vector3, last: Array[Vector3], gaze: Vector3) -> void:
	_cuts = _cuts.filter(func(c: Dictionary) -> bool: return _clock - c.time < TRAIL_LIFE + 1.0)
	var span: Array = Clips.CLIPS[clip].get("cut", []) if clip in Clips.CLIPS else []
	if span.is_empty() or age <= span[0] or age > span[1]:
		return
	for i in SLICES:
		var u := (i + 1.0) / SLICES
		var pose := _pose
		if u < 1.0:
			pose = _goal(clip, age - 1.0 + u, gaze)
			var older := _goal(clip, age - 1.0, gaze)
			for k in 7:
				pose[k] += (last[k] - older[k]).lerp(_off[k], u)
		var sword := _body(pose)[2]
		var at := before.lerp(_at, u)
		_cuts.append({id = _swings, time = _clock - 1.0 + u, low = at + sword * Vector3(0, 0.75, 0), high = at + sword * Vector3(0, BLADE, 0)})


func _process(_delta: float) -> void:
	if _was.is_empty():
		return
	var part := Engine.get_physics_interpolation_fraction() if is_physics_interpolated_and_enabled() and Engine.get_physics_frames() == _bent else 1.0
	for i in _now.size():
		_rig.set_bone_global_pose(i, _was[i].interpolate_with(_now[i], part))
	blade.transform = _blade_was.interpolate_with(blade_at, part).scaled_local(blade.scale)
	_weave(_clock - 1.0 + part)


func _weave(now: float) -> void:
	_ribbon.clear_surfaces()
	var shown := _cuts.filter(func(c: Dictionary) -> bool: return c.time <= now and now - c.time < TRAIL_LIFE)
	for id: int in [_swings - 1, _swings]:
		var cut := shown.filter(func(c: Dictionary) -> bool: return c.id == id)
		if cut.size() < 2:
			continue
		_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for c: Dictionary in cut:
			var age: float = (now - c.time) / TRAIL_LIFE
			_ribbon.surface_set_uv(Vector2(age, 0))
			_ribbon.surface_add_vertex(c.high.lerp(c.low, pow(1.0 - age, 1.5)))
			_ribbon.surface_set_uv(Vector2(age, 1))
			_ribbon.surface_add_vertex(c.high)
		_ribbon.surface_end()


func paint_trail(tint: Color, power: float) -> void:
	_trail_paint.set_shader_parameter("tint", tint)
	_trail_paint.set_shader_parameter("power", power)
