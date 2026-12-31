extends Node3D

const Build = preload("res://build.gd")
const Clips = preload("res://hero_clips.gd")
const Sheet = preload("res://hero_sheet.gd")
const PAINT = preload("res://shaders/hero.gdshader")
const INK = preload("res://shaders/hero_ink.gdshader")
const TRAIL = preload("res://shaders/trail.gdshader")
const SMEAR = preload("res://shaders/smear.gdshader")

const ARM := Vector2(0.44, 0.4)
const PALM := 0.095
const FORE := Vector2(0.44, 0.485)
const LEG := Vector2(0.6002, 0.6005)
const BLADE := 2.06
const MUZZLE := Vector3(0, 1.32, -0.085)
const POMMEL := Vector3(0, -0.26, 0)
const FOREGRIP := Vector3(0, 0.34, 0.25)
const HIPS_AHEAD := 0.18
const HIPS_BEHIND := 0.27
const BRACE := deg_to_rad(29.0)
const TIPTOE := 0.2
const EASE := 0.76
const STRIDE := Vector2(0.95, 2.7)
const CONTACT := Vector2(0.62, 1.08)
const BACKWARD := deg_to_rad(110.0)
const BACK := 0.14
const MOST_BACK := 0.58
const EFFORT := 0.05
const TOP_SPEED := 0.19
const FAR := 2.4
const HIP := 0.125
const SHOULDER := Vector2(0.25, 0.276)
const LOINS := 0.184
const RIBS := 0.2024
const NAPE := Vector3(0, 0.375, 0.062)
const TRAIL_LIFE := 9.0
const SMEAR_LIFE := 2.4
const REACHED := 1.16
const SLICES := 8
const SIDES := ["_l", "_r"]
const HEEL := deg_to_rad(66.0)
const SOLE := Vector3(0, 0.09, -0.17)
const LEG_REACH := 1.197
const LEG_FOLD := 0.55
const ROLL_FOLD := 0.4
const CAPE := Vector2i(9, 8)
const CAPE_LONG := 1.5
const SKIRT := Vector2i(12, 4)
const SKIRT_LONG := 0.44
const CAPE_HEM := [0.0, 0.7, -0.3, 0.45, 0.1, 0.9, -0.2, 0.5, 0.0, 0.8, -0.35, 0.6, 0.15, 0.95, -0.1, 0.4]
const SKIRT_HEM := [0.0, 0.45, 0.1, 0.45]
const CRIMSON := Color(0.66, 0.012, 0.03)
const WINE := Color(0.2, 0.004, 0.014)
const NIGHT := Color(0.03, 0.026, 0.05)
const DUSK := Color(0.085, 0.07, 0.13)
const SETTLE := 70
const SWISH := 0.42
const STEADY := 0.35
const QUICK := 0.76
const LEASH := 0.09
const PADDING := 0.05
const CLING := 0.1
const GUTS := 0.17
const CLEAR := 0.13
const TUCK := 8.0
const DRAFT := {ahead = 0.12, aim = 0.55, back = 1.15}


class Foot:
	var side: float
	var ball := Vector3.ZERO
	var turn := Basis.IDENTITY
	var down := true
	var loose := false
	var u := 1.0
	var rate := 0.1
	var high := 0.1
	var from := Vector3.ZERO
	var goal := Vector3.ZERO
	var yaw := 0.0
	var slack := Vector3.ZERO

	func rise(at: Vector3, to: Vector3, angle: float, frames: float, height: float) -> void:
		down = false
		loose = false
		u = 0.0
		rate = 1.0 / maxf(frames, 1.0)
		high = height
		from = ball - at
		goal = to
		yaw = angle


static var _hung: Array[PackedVector3Array] = []

var stride := 0.0
var landed := false
var coast := Vector3.ZERO
var swell := 1.0
var feet: Array[Foot] = [Foot.new(), Foot.new()]
var elbows := [Vector3.ZERO, Vector3.ZERO]
var knees := [Vector3.ZERO, Vector3.ZERO]
var shoulders := [Vector3.ZERO, Vector3.ZERO]
var palms := [Vector3.ZERO, Vector3.ZERO]
var hips := Transform3D.IDENTITY
var chest := Transform3D.IDENTITY
var head := Transform3D.IDENTITY
var blade_at := Transform3D.IDENTITY
var sheets: Array[Sheet] = []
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
var _aim: Array[Vector3] = []
var _rate: Array[Vector3] = []
var _off: Array[Vector3] = []
var _push: Array[Vector3] = []
var _clip := ""
var _age := 0.0
var _heading := 0.0
var _at := Vector3.ZERO
var _speed := Vector3.ZERO
var _lean := Vector3.ZERO
var _lean_rate := Vector3.ZERO
var _drag := Vector2.ZERO
var _drag_rate := Vector2.ZERO
var _skid := Vector3.ZERO
var _brake := Vector3.ZERO
var _pace := Vector3.ZERO
var _run := 0.0
var _strode := false
var _gains := false
var _way := 0.0
var _legs := 0.0
var _nod := Vector2.ZERO
var _bends: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]
var _grips: Array[Vector3] = [Vector3.FORWARD, Vector3.FORWARD]
var _clock := 0.0
var _slip := 0.0
var _waist := Transform3D.IDENTITY
var _solid := {}
var _gale := Vector3.ZERO
var _fore := 0.0
var _hold := 0.0
var _faced := 0.0
var _cuts: Array[Dictionary] = []
var _swings := 0
var _ribbon: ImmediateMesh
var _trail_paint: ShaderMaterial
var _smear: ImmediateMesh
var _long := 1.0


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
	_smear = ImmediateMesh.new()
	var smear_paint := ShaderMaterial.new()
	smear_paint.shader = SMEAR
	for band: Array in [[_ribbon, _trail_paint], [_smear, smear_paint]]:
		var trail := Build.add(self, band[0], band[1])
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
	_sew()


func _sew() -> void:
	var cape := PackedVector3Array()
	for r in CAPE.y:
		var v := r / (CAPE.y - 1.0)
		for c in CAPE.x:
			var a := deg_to_rad(lerpf(-104.0, 104.0, c / (CAPE.x - 1.0)))
			cape.append(Vector3(sin(a) * (0.25 + 0.26 * v), 0.31 - CAPE_LONG * v, -cos(a) * (0.17 + 0.2 * v) - 0.01))
	var skirt := PackedVector3Array()
	for r in SKIRT.y:
		var v := r / (SKIRT.y - 1.0)
		for c in SKIRT.x:
			var a := TAU * c / SKIRT.x
			skirt.append(Vector3(sin(a) * (0.198 + 0.17 * v), 0.0 - SKIRT_LONG * v, cos(a) * (0.15 + 0.17 * v)))
	sheets = [
		Sheet.new(cape, CAPE.x, false, CAPE_HEM, func(v: float, c: int, half: int) -> Color: return CRIMSON.lerp(WINE, 0.1 + 0.6 * v) * (1.12 - 0.2 * (c % 2) - 0.07 * half)),
		Sheet.new(skirt, SKIRT.x, true, SKIRT_HEM, func(v: float, c: int, half: int) -> Color: return (DUSK if v > 0.8 else NIGHT) * (1.15 - 0.25 * (c % 2) - 0.1 * half)),
	]
	for sheet in sheets:
		add_child(sheet)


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
		for sheet in sheets:
			sheet.cloth.shift(at - _at)
		_solid.clear()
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
	_pose[Clips.TURN].y -= turned
	_pose[Clips.BLADE].x -= turned
	_way -= turned
	_legs -= turned
	_lead(facing)
	var goal := _goal(clip, age, gaze)
	if clip != _clip or age < _age:
		_change(clip, age, goal, gaze, turned)
	elif clip not in Clips.CLIPS:
		for i: int in [Clips.TURN, Clips.CHEST, Clips.BLADE]:
			var jump := goal[i] - _aim[i]
			if jump.length() > 0.3:
				_off[i] -= jump
	_aim = goal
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
	_hang(clip, age)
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
	_hang(_clip, _age)
	_bent = Engine.get_physics_frames()


func flinch() -> void:
	var was := feet.map(_hip)
	for i in 7:
		_off[i] *= 0.85 if i == Clips.TURN else 0.25
		_push[i] = Vector3.ZERO
	_pose = _summed(_goal(_clip, _age, Vector3.INF))
	for i in 2:
		if not feet[i].down:
			var moved: Vector3 = _hip(feet[i]) - was[i]
			feet[i].from += moved
			feet[i].ball += moved
			feet[i].ball.y = maxf(feet[i].ball.y, 0.0)
	drift(0.0)


func kick(gaze: Vector3) -> void:
	for i in 6:
		_off[i] *= 0.55 if i == Clips.TURN else 0.3
		_push[i] = Vector3.ZERO
	var back := (Basis.from_euler(_pose[Clips.TURN]) * Basis.from_euler(_pose[Clips.CHEST])).inverse() * Basis(Vector3.UP, _pose[Clips.BLADE].x).z
	_push[Clips.GRIP] = back * -0.085 + Vector3(0, 0.03, 0)
	_push[Clips.BLADE] = Vector3(-0.04, 0.16, 0.04)
	_push[Clips.CHEST] = Vector3(-0.2, -0.17, 0)
	_push[Clips.TURN] = Vector3(-0.13, -0.1, 0)
	_push[Clips.HIPS] = Vector3(0, -0.07, -0.17)
	_off[Clips.LOOK] = Vector3.ZERO
	_push[Clips.LOOK] = Vector3.ZERO
	_bends[1] = Vector3(-0.4, -0.85, -0.3)
	_fore = 1.0
	_hold = 1.0
	_pose = _summed(_goal("aim", 0.0, gaze))
	_solve("aim", gaze)
	_hang("aim", 0.0)
	_was = _now.duplicate()
	_blade_was = blade_at


func muzzle(gaze: Vector3) -> Vector3:
	return _at + _body(_aimed(Clips.rest(Clips.AIM), gaze))[2] * MUZZLE


func braking() -> float:
	return _brake.length()


func front(way: Vector3) -> Vector3:
	return feet[0 if (feet[0].ball - feet[1].ball).dot(way) > 0.0 else 1].ball


func frame(title: String) -> Transform3D:
	return _now[_bones[title]] * _fix[_bones[title]].affine_inverse()


func _begin(at: Vector3, facing: Vector3) -> void:
	_heading = atan2(facing.x, facing.z)
	_at = at
	_clip = "move"
	_pose = Clips.rest(Clips.IDLE)
	_aim = _pose
	for i in 7:
		_rate.append(Vector3.ZERO)
		_off.append(Vector3.ZERO)
		_push.append(Vector3.ZERO)
	for foot in feet:
		_stand(foot)
		foot.ball = at + foot.goal
		foot.turn = Basis(Vector3.UP, foot.yaw)
	_solve("move", Vector3.INF)
	_faced = atan2(chest.basis.z.x, chest.basis.z.z)
	var home := Transform3D(Basis(Vector3.UP, _heading), at)
	if _hung.is_empty():
		var frames := _frames()
		for i in sheets.size():
			sheets[i].cloth.settle(sheets[i].whole(frames[i]))
		for i in SETTLE:
			_hang("move", 0.0)
		for sheet in sheets:
			_hung.append(home.affine_inverse() * sheet.cloth.points)
	for i in sheets.size():
		sheets[i].cloth.settle(home * _hung[i])
		sheets[i].keep(_at, true)
	_was = _now.duplicate()
	_blade_was = blade_at


func blow(wind: Vector3) -> void:
	_gale += wind


func _lead(facing: Vector3) -> void:
	var fast := _speed.length()
	var flat := Build.flat(_speed) if fast < 0.4 else Vector3.ZERO
	_run = lerpf(_run, clampf(fast / TOP_SPEED, 0.0, 1.0), 0.35)
	if fast > 0.02:
		_way = lerp_angle(_way, wrapf(atan2(_speed.x, _speed.z) - _heading, -PI, PI), 0.4)
	elif _run < 0.05:
		_way = 0.0
	_way = wrapf(_way, -PI, PI)
	_legs = wrapf(lerp_angle(_legs, _way + PI if absf(_way) > BACKWARD else _way, 0.25), -PI, PI)
	var gain := flat - _pace
	var push := Basis(Vector3.UP, _heading).inverse() * gain
	_skid = (_skid * 0.92 - _pace.normalized() * minf(gain.dot(_pace.normalized()), 0.0) * 9.0).limit_length()
	_brake = _brake.lerp(_skid, 0.25)
	_gains = flat.length() > _pace.length() * 0.99
	_strode = _strode and flat.dot(_pace) >= 0.0
	_pace = flat
	_lean_rate += (gain * 9.0 - _lean) * 0.08 - _lean_rate * 0.38
	_lean = (_lean + _lean_rate).limit_length(0.4)
	_drag_rate += (Vector2(push.x, push.z) * -14.0 - _drag) * 0.03 - _drag_rate * 0.16
	_drag = (_drag + _drag_rate).limit_length(0.7)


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
		var back := absf(_way) > BACKWARD
		var turn := clampf(_legs, -1.7, 1.7)
		var bob := cos(2.0 * (beat - TAU * _duty() * 0.45))
		go[Clips.TURN] += Vector3(-0.03 * bob, turn * 0.8 - 0.19 * twist, -0.07 * sin(beat))
		if back:
			go[Clips.TURN].x = -0.05
		go[Clips.CHEST] += Vector3(0.05 * bob, 0.42 * twist - turn * 0.5, 0.06 * sin(beat))
		go[Clips.HIPS] += Vector3(0.03 * sin(beat), -0.05 * bob, 0) + Vector3(sin(_way), 0, cos(_way)) * HIPS_AHEAD
		go[Clips.GRIP] += Vector3(-0.035 * twist, -0.055 * cos(2.0 * beat - 1.6), 0.03 * twist)
		go[Clips.BLADE] += Vector3(0.12 * twist, 0.13 * cos(2.0 * beat - 2.6), 0)
		var ahead := maxf(-twist, 0.0)
		go[Clips.LEFT] += Vector3(-0.1 * ahead, 0.24 * ahead * ahead, -0.32 * twist)
		var part := smoothstep(0.0, 0.8, _run)
		for i in 7:
			pose[i] = still[i].lerp(go[i], part)
	var brake := Clips.rest(Clips.BRAKE)
	var halt := _brake * (0.5 if clip == "aim" else 1.0)
	for i in 7:
		pose[i] += brake[i] * halt.length()
	pose[Clips.HIPS] -= Basis(Vector3.UP, _heading).inverse() * halt * HIPS_BEHIND
	var tilt := Basis(Vector3.UP, _heading + _pose[Clips.TURN].y).inverse() * (_lean - halt * BRACE)
	pose[Clips.TURN] += Vector3(tilt.z, 0, -tilt.x)
	pose[Clips.HIPS].y -= 0.25 * _lean.length()
	pose[Clips.CHEST].y += 0.35 * _drag.x
	pose[Clips.GRIP] += Vector3(_drag.x * 0.12, 0, _drag.y * 0.12)
	pose[Clips.BLADE] += Vector3(_drag.x * 0.7, _drag.y * 0.35, 0)
	return _aimed(pose, gaze) if clip == "aim" else pose


func _aimed(pose: Array[Vector3], gaze: Vector3) -> Array[Vector3]:
	var aim := Clips.rest(Clips.AIM)
	var gap := gaze - _at - Vector3.UP * 1.85
	aim[Clips.BLADE].x = wrapf(atan2(gap.x, gap.z) - _heading, -PI, PI)
	aim[Clips.BLADE].y = clampf(atan2(gap.y, Build.flat(gap).length()), -0.3, 0.85)
	aim[Clips.CHEST].x -= aim[Clips.BLADE].y * 0.3
	aim[Clips.CHEST].y = aim[Clips.TURN].y + aim[Clips.CHEST].y - lerpf(aim[Clips.TURN].y, pose[Clips.TURN].y, _run)
	aim[Clips.TURN].y = lerpf(aim[Clips.TURN].y, pose[Clips.TURN].y, _run)
	aim[Clips.TURN].x = lerpf(aim[Clips.TURN].x, pose[Clips.TURN].x * 0.6, _run)
	aim[Clips.TURN].z = pose[Clips.TURN].z
	var level := Clips.rest(Clips.RUN)[Clips.HIPS]
	aim[Clips.HIPS] = aim[Clips.HIPS].lerp(level + (pose[Clips.HIPS] - level) * STEADY - Vector3(0, 0.07, 0), _run)
	var trunk := Basis.from_euler(aim[Clips.TURN]) * Basis.from_euler(aim[Clips.CHEST])
	var level_ := Basis(Vector3.UP, aim[Clips.BLADE].x)
	var pivot := level_.inverse() * trunk * Vector3(-SHOULDER.x, 0, 0)
	aim[Clips.GRIP] = trunk.inverse() * level_ * (pivot + Basis(Vector3.RIGHT, -aim[Clips.BLADE].y) * (aim[Clips.GRIP] - pivot))
	return aim


func _change(clip: String, age: float, goal: Array[Vector3], gaze: Vector3, turned: float) -> void:
	_pose[Clips.HIPS] = Basis(Vector3.UP, -turned) * _pose[Clips.HIPS]
	_rate[Clips.HIPS] = Basis(Vector3.UP, -turned) * _rate[Clips.HIPS]
	var next := _goal(clip, age + 1.0, gaze)
	var turns := func(channel: int, axis: int) -> float: return roundf((_pose[channel][axis] - goal[channel][axis]) / TAU) * TAU
	var wind: float = turns.call(Clips.TURN, 1)
	_pose[Clips.TURN] -= Vector3(turns.call(Clips.TURN, 0), wind, 0)
	_pose[Clips.BLADE].x -= wind
	if absf(_pose[Clips.BLADE].y - goal[Clips.BLADE].y - turns.call(Clips.BLADE, 1)) > PI * 0.5:
		var blade_now := _pose[Clips.BLADE]
		_pose[Clips.BLADE] = Vector3(blade_now.x + (PI if blade_now.x < goal[Clips.BLADE].x else -PI), PI - blade_now.y, blade_now.z + PI)
		_rate[Clips.BLADE].y *= -1.0
	_pose[Clips.BLADE] -= Vector3(0, turns.call(Clips.BLADE, 1), turns.call(Clips.BLADE, 2))
	for i in 7:
		var most := 0.08 if clip == "roll" and i in [Clips.HIPS, Clips.TURN, Clips.CHEST] else 0.15 if i == Clips.HIPS else 0.45
		_push[i] = _rate[i].limit_length(most) - (next[i] - goal[i]).limit_length(most)
		_off[i] = _pose[i] - goal[i] + _rate[i].limit_length(most)
	_clip = clip
	_swings += 1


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
	var middle := Transform3D(low.basis * Basis.from_euler(pose[Clips.CHEST] * 0.5), low * Vector3(0, LOINS, 0))
	var top := Transform3D(low.basis * Basis.from_euler(pose[Clips.CHEST]), middle * Vector3(0, RIBS, 0))
	var lift := maxf(0.2 - _at.y - minf(minf((top * Vector3(0, 0.62, 0)).y, (top * Vector3(0, 0.25, 0)).y), low.origin.y), 0.0)
	low.origin.y += lift
	middle.origin.y += lift
	top.origin.y += lift
	var grip := top * (Vector3(0, SHOULDER.y, 0) + _within(pose[Clips.GRIP], -1.0))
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


static func _within(hand: Vector3, side: float) -> Vector3:
	var from := hand - Vector3(SHOULDER.x * side, 0, 0)
	var low := smoothstep(0.34, 0.1, hand.y)
	from.z = maxf(from.z, lerpf(-BACK, 0.3, smoothstep(0.0, 0.3, -from.x * side) * low))
	return Vector3(SHOULDER.x * side, 0, 0) + from.normalized() * clampf(from.length(), 0.31, 0.86)


func _duty() -> float:
	return lerpf(CONTACT.x, CONTACT.y, _run) / (2.0 * lerpf(STRIDE.x, STRIDE.y, _run))


func _stand(foot: Foot) -> void:
	var guard: Vector3 = Clips.GUARD.left if foot.side > 0.0 else Clips.GUARD.right
	foot.goal = Basis(Vector3.UP, _heading) * Vector3(guard.x, 0, guard.z) + coast + _brake * 0.38
	foot.yaw = _heading + deg_to_rad(guard.y)


func _walk(clip: String, age: float) -> void:
	landed = false
	if clip in ["move", "aim"] and _run > 0.12 and _speed.length() > 0.01 and (_strode or _gains) and coast == Vector3.ZERO:
		_stride()
		_strode = true
		return
	_strode = false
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
			foot.rise(_base(foot), Basis(Vector3.UP, _heading) * Vector3(to.x, 0, to.z), _heading + deg_to_rad(to.y), step_[2] - step_[1], step_[4])
		elif table.has("air") and (age >= air[0] or not foot.down) and age < (air[1] if step_.is_empty() else step_[1]):
			_tuck(foot, table.left if foot.side > 0.0 else table.right)
			continue
		if foot.down:
			var other := feet[1 - k]
			if table.is_empty() and other.down:
				_stand(foot)
				var gap := (foot.ball - _at).distance_to(foot.goal)
				if gap > 0.3 or absf(angle_difference(atan2(foot.turn.z.x, foot.turn.z.z), foot.yaw)) > 0.9:
					foot.rise(_at, foot.goal, foot.yaw, 8.0, 0.1)
			_reach(foot, step_)
		elif foot.loose:
			_settle(foot, step_)
		if not foot.down:
			if coast != Vector3.ZERO:
				_stand(foot)
			_fly(foot)


func _reach(foot: Foot, step_: Array) -> void:
	if not _planted(foot, _hip(foot))[2]:
		_settle(foot, step_)


func _settle(foot: Foot, step_: Array) -> void:
	_stand(foot)
	if not step_.is_empty() and _age >= step_[1]:
		foot.goal = Basis(Vector3.UP, _heading) * Vector3(step_[3].x, 0, step_[3].z)
		foot.yaw = _heading + deg_to_rad(step_[3].y)
	var hard := _brake.length() > 0.3
	foot.rise(_base(foot), foot.goal, foot.yaw, 4.0 if hard else 5.0, 0.02 if hard else 0.08)


func _base(foot: Foot) -> Vector3:
	return _at - _speed if foot.loose else _at


func _planted(foot: Foot, hip: Vector3) -> Array:
	var turn := foot.turn
	var ball := foot.ball + Vector3.UP * 0.03
	var ankle := ball + turn * SOLE
	var lift := 0.0
	while hip.distance_to(ankle) > LEG_REACH and lift < HEEL:
		lift += 0.05
		turn = foot.turn * Basis(Vector3.RIGHT, lift)
		ankle = ball + turn * SOLE
	return [ankle, turn, hip.distance_to(ankle) <= LEG_REACH + 0.001]


func _hip(foot: Foot) -> Vector3:
	return _at + _body(_pose)[0] * Vector3(HIP * foot.side, 0, 0)


func _tread(foot: Foot) -> void:
	foot.down = false
	foot.loose = true
	foot.from = foot.ball - _at


func _fly(foot: Foot) -> void:
	foot.u = minf(foot.u + foot.rate, 1.0)
	var u := smoothstep(0.0, 1.0, foot.u)
	var spot := foot.from.lerp(foot.goal, u)
	spot.y = lerpf(foot.from.y, 0.0, foot.u * foot.u if foot.high > 0.0 else foot.u) + foot.high * sin(PI * foot.u)
	foot.ball = _at + spot
	var flat := Basis(Vector3.UP, foot.yaw) * Basis(Vector3.RIGHT, 0.7 * sin(PI * foot.u) * (1.0 - foot.u))
	foot.turn = foot.turn.orthonormalized().slerp(flat, foot.u)
	if foot.u >= 1.0:
		foot.turn = Basis(Vector3.UP, foot.yaw)
		foot.ball.y = 0.0
		foot.down = _planted(foot, _hip(foot))[2]
		foot.u = 0.9


func _tuck(foot: Foot, at: Vector3) -> void:
	foot.down = false
	foot.loose = true
	var low := _body(_pose)[0]
	var kept := hips.affine_inverse() * (foot.ball - _at + _speed)
	var leg := Vector3(HIP * foot.side, 0, 0)
	var part := minf(0.12 + _age * 0.06, 0.3)
	var spot := leg + (kept - leg).normalized().slerp((at - leg).normalized(), part) * lerpf((kept - leg).length(), (at - leg).length(), part)
	var to := low * spot
	to.y = maxf(to.y, 0.03 - _at.y)
	foot.ball = _at + to
	foot.turn = low.basis * (hips.basis.inverse() * foot.turn).orthonormalized().slerp(Basis(Vector3.RIGHT, 0.7), 0.3)


func _stride() -> void:
	var brisk := lerpf(1.0, QUICK, _fore)
	var step_long := lerpf(STRIDE.x, STRIDE.y, _run) * brisk
	var contact := lerpf(CONTACT.x, CONTACT.y, _run) * brisk
	var duty := contact / (2.0 * step_long)
	var way := _speed.normalized()
	if not _strode:
		var most := -INF
		for foot in feet:
			var ahead := (foot.ball - _at).dot(way)
			if foot.down and ahead > most:
				most = ahead
				stride = clampf((contact * 0.42 - ahead) / (2.0 * step_long), 0.0, duty * 0.9) + (0.0 if foot.side > 0.0 else 0.5)
	stride = fposmod(stride + _speed.length() / (2.0 * step_long), 1.0)
	var side := Vector3.UP.cross(way)
	var back := absf(_way) > BACKWARD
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
			var roll := maxf(TIPTOE * (1.0 - smoothstep(0.0, 0.3, u / duty)), smoothstep(0.25, 1.0, u / duty) * 0.95)
			foot.slack = Vector3.ZERO
			foot.turn = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.0 if back else roll)
			if _planted(foot, _hip(foot))[2]:
				continue
		if foot.down:
			_tread(foot)
		var v := clampf((u - duty) / (1.0 - duty), 0.0, 1.0)
		var start := foot.from
		var keys := [
			Vector4(0.0, start.dot(way), start.y, 1.2), Vector4(0.2, -contact * 0.62, 0.6 * _run * brisk * brisk + 0.08, 1.9), Vector4(0.45, -0.1 + HIPS_AHEAD * _run, 0.6 * _run * brisk * brisk + 0.1, 1.15),
			Vector4(0.7, contact * 0.42 + HIPS_AHEAD * _run, 0.56 * _run * brisk * brisk + 0.06, 0.15), Vector4(0.87, contact * 0.64 + HIPS_AHEAD * 0.6 * _run, 0.24 * _run + 0.03, 0.1), Vector4(1.0, contact * 0.42, 0.0, TIPTOE),
		]
		var i := 0
		while i < keys.size() - 2 and v > keys[i + 1].x:
			i += 1
		var a: Vector4 = keys[i]
		var b: Vector4 = keys[i + 1]
		var pre: Vector4 = keys[maxi(i - 1, 0)]
		var post: Vector4 = keys[mini(i + 2, keys.size() - 1)]
		var w := (v - a.x) / (b.x - a.x)
		var spot := Vector3(a.y, a.z, a.w).cubic_interpolate(Vector3(b.y, b.z, b.w), Vector3(pre.y, pre.z, pre.w), Vector3(post.y, post.z, post.w), w)
		var drift_ := lane.lerp(start - way * start.dot(way) - Vector3.UP * start.y, 1.0 - v)
		var path := way * spot.x + Vector3.UP * maxf(spot.y, 0.0) + drift_
		foot.slack = (foot.slack if _strode else foot.ball - _at - path) * EASE
		foot.ball = _at + path + foot.slack
		foot.turn = foot.turn.orthonormalized().slerp(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.4 if back else spot.z), 1.0 - minf(foot.slack.length() * 1.4, 0.75))


func _solve(clip: String, gaze: Vector3) -> void:
	var body := _body(_pose)
	hips = body[0]
	chest = body[1]
	blade_at = body[2]
	var near := Geometry3D.get_closest_points_between_segments(blade_at * Vector3(0, 0.3, 0), blade_at * Vector3(0, BLADE, 0), hips.origin, chest * Vector3(0, 0.25, 0))
	var gap := near[0] - near[1]
	blade_at.origin += gap.normalized() * maxf(CLEAR - gap.length(), 0.0)
	_put("hips", hips)
	_waist = body[3]
	_put("spine", _waist)
	_put("chest", chest)
	_look(clip, gaze)
	for k in 2:
		_leg(k)
	_arm(1, blade_at.origin, blade_at.basis.y, 1.0)
	_hold = move_toward(_hold, clampf(_pose[Clips.LOOK].z, 0.0, 1.0), 0.16)
	var hold := _hold
	var free := chest * (Vector3(0, SHOULDER.y, 0) + _within(_pose[Clips.LEFT], 1.0))
	_fore = move_toward(_fore, float(clip == "aim"), 0.12)
	_arm(0, free.lerp(blade_at * POMMEL.lerp(FOREGRIP, _fore), hold), blade_at.basis.y, hold)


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
	var span: Array = Clips.cut(clip)
	if not span.is_empty():
		var eye := chest * NAPE + Vector3.UP * 0.15
		var foe := Basis(Vector3.UP, _heading) * Vector3(0, 1.3, 3.2)
		var sight := foe.lerp(blade_at * Vector3(0, BLADE * 0.85, 0), smoothstep(span[1] - 5.0, span[1] + 1.0, _age)) - eye
		to = atan2(sight.x, sight.z)
		want = Vector2(0, clampf(-atan2(sight.y, maxf(Build.flat(sight).length(), 0.3)), -0.6, 0.75))
	want.x = clampf(wrapf(to + want.x - yaw, -PI, PI), -1.25, 1.25)
	_nod = _nod.lerp(want, 0.42 if not span.is_empty() else 0.3)
	var free := Basis(Vector3.UP, yaw + _nod.x) * Basis(Vector3.RIGHT, _nod.y)
	var bound := chest.basis * Basis(Vector3.RIGHT, _nod.y)
	head = Transform3D(bound.slerp(free, upright * lerpf(0.85, 0.55, _run)), chest * NAPE)
	_put("head", head)


static func _bent_joint(from: Vector3, to: Vector3, sizes: Vector2, pole: Vector3) -> Vector3:
	var gap := to - from
	var far := clampf(gap.length(), 0.1, sizes.x + sizes.y - 0.0005)
	var along := (sizes.x * sizes.x + far * far - sizes.y * sizes.y) / (2.0 * far)
	var way := gap.normalized()
	return from + way * along + pole.slide(way).normalized() * sqrt(maxf(sizes.x * sizes.x - along * along, 0.0))


func _leg(k: int) -> void:
	var foot := feet[k]
	var hip := hips * Vector3(HIP * foot.side, 0, 0)
	var turn := foot.turn
	var ankle := foot.ball - _at + Vector3.UP * 0.03 + turn * SOLE
	if foot.down:
		var stand := _planted(foot, _at + hip)
		ankle = stand[0] - _at
		turn = stand[1]
		if not stand[2]:
			_tread(foot)
	var gap := ankle - hip
	var pole := gap.normalized().cross(hips.basis.x) + hips.basis.x * 0.12 * foot.side
	if foot.down:
		pole += foot.turn.z * maxf(foot.turn.z.dot(hips.basis.z), 0.0) * 0.6
	ankle = hip + gap.normalized() * clampf(gap.length(), 0.2 if foot.down else ROLL_FOLD if _clip == "roll" else LEG_FOLD, LEG_REACH)
	var knee := _bent_joint(hip, ankle, LEG, pole)
	var bend := knee - hip.lerp(ankle, 0.5)
	if bend.length() < 0.02:
		bend = pole
	knees[k] = knee
	_put("thigh" + SIDES[k], _frame(hip, knee - hip, bend))
	_put("shin" + SIDES[k], _frame(knee, ankle - knee, bend))
	var sole := Transform3D(turn, ankle - turn * SOLE)
	_put("foot" + SIDES[k], sole)
	_put("toe" + SIDES[k], Transform3D(Basis(Vector3.UP, atan2(turn.z.x, turn.z.z)), sole.origin) if foot.down else sole)


func _arm(k: int, palm: Vector3, rod: Vector3, hold: float) -> void:
	var side: float = [1.0, -1.0][k]
	var root := chest * Vector3(SHOULDER.x * side, SHOULDER.y, -0.01)
	root += chest.basis * (chest.basis.inverse() * (palm - root) * Vector3(0.0, 0.08, 0.08)).limit_length(0.05)
	var reach := palm - root
	palm = root + reach.normalized() * clampf(reach.length(), 0.0 if hold >= 1.0 else 0.36, ARM.x + ARM.y + PALM - 0.03)
	var elbow := _elbow(k, root, palm, side, rod if hold > 0.5 else Vector3.ZERO)
	var fore := (palm - elbow).normalized()
	var held := rod.normalized()
	if hold < 1.0:
		held = (chest.basis * Vector3(-0.3 * side, 0.8, 0.6)).slide(fore).normalized().slerp(held, hold).normalized()
	var flat := fore.slide(held)
	var out := (flat if flat.length() > 0.12 else _grips[k].slide(held)).normalized()
	var wrist := palm - out * PALM
	_grips[k] = out
	var bend := elbow - root.lerp(wrist, 0.5)
	if bend.length() < 0.02:
		bend = chest.basis * Vector3(0.5 * side, -0.85, -0.22)
	shoulders[k] = root
	elbows[k] = elbow
	palms[k] = wrist + out * PALM
	_put("upper" + SIDES[k], _frame(root, elbow - root, bend))
	_put("fore" + SIDES[k], _frame(elbow, wrist - elbow, bend))
	_put("hand" + SIDES[k], _frame(palms[k], held, out))


func _belly(elbow: Vector3, palm: Vector3) -> float:
	var near := Geometry3D.get_closest_points_between_segments(elbow, palm, hips.origin, chest.origin)
	return near[0].distance_to(near[1])


func _elbow(k: int, root: Vector3, palm: Vector3, side: float, rod: Vector3) -> Vector3:
	var axis := (palm - root).normalized()
	var free := (chest.basis * Vector3(0.22 * side, -0.8, -0.45)).slide(axis).normalized()
	var swivel := free.signed_angle_to((chest.basis * Vector3(side, 0.1, 0.5)).slide(axis), axis)
	var best := INF
	var bend := free
	for i in 13:
		var way := free.rotated(axis, swivel * i / 12.0)
		var elbow := _bent_joint(root, palm, FORE, way)
		var at := chest.basis.inverse() * (elbow - root)
		var bent := absf((palm - elbow).angle_to(rod) - PI * 0.5) if rod != Vector3.ZERO else 0.0
		var high := maxf(at.y + 0.2, 0.0) * 6.0 if _clip == "aim" and k == 1 or k == 0 and _hold < 0.5 else 0.0
		if _clip == "aim" and k == 1:
			high += maxf(-at.x * side, 0.0) * TUCK
		var cost := bent + i * EFFORT + high + 20.0 * maxf(GUTS - _belly(elbow, palm), 0.0) + (4.0 if at.z < -ARM.x * MOST_BACK or at.x * side < -0.06 and at.z < 0.1 else 0.0)
		if cost < best:
			best = cost
			bend = way
	var last := (chest.basis * _bends[k]).slide(axis)
	if last.length() > 0.2:
		bend = last.normalized().rotated(axis, clampf(last.signed_angle_to(bend, axis) * 0.5, -0.5, 0.5))
	for i in 9:
		if (_bent_joint(root, palm, FORE, bend) - root).dot(chest.basis.z) > -ARM.x * MOST_BACK:
			break
		bend = (bend + chest.basis.z * 0.5).slide(axis).normalized()
	_bends[k] = chest.basis.inverse() * bend
	return _bent_joint(root, palm, FORE, bend)


func _frames() -> Array[Transform3D]:
	return [Transform3D(chest.basis, _at + chest.origin), Transform3D(_waist.basis, _at + _waist.origin)]


static func _padded(part: Array) -> Array:
	return part.slice(0, 4) + [part[4] + PADDING, Vector3.ZERO]


func _hang(clip: String, age: float) -> void:
	var back := chest.basis.z.lerp(Build.flat(chest.basis.z).normalized(), smoothstep(0.5, 0.75, chest.basis.y.y)) * -0.6 * smoothstep(0.0, 0.5, chest.basis.y.y)
	var up := Vector3.UP * 0.05
	var sword := blade_at if blade.visible else Transform3D(Basis.IDENTITY, Vector3.DOWN * 9.0)
	var parts := {
		seat = [hips * Vector3(-0.1, -0.02, 0), hips * Vector3(0.1, -0.02, 0), 0.165, back * 0.6], thigh_l = [hips * Vector3(HIP, 0, 0), knees[0], 0.125, Vector3.ZERO], thigh_r = [hips * Vector3(-HIP, 0, 0), knees[1], 0.125, Vector3.ZERO],
		sword = [sword * Vector3(0, 0.2, 0.05), sword * Vector3(0, BLADE, 0.05), 0.1, Vector3.ZERO], shin_l = [knees[0], feet[0].ball - _at + up, 0.09, Vector3.ZERO], shin_r = [knees[1], feet[1].ball - _at + up, 0.09, Vector3.ZERO],
		fore_l = [elbows[0], palms[0], 0.07, Vector3.ZERO], fore_r = [elbows[1], palms[1], 0.07, Vector3.ZERO], upper_l = [shoulders[0], elbows[0], 0.085, Vector3.ZERO], upper_r = [shoulders[1], elbows[1], 0.085, Vector3.ZERO],
		head = [head * Vector3(0, 0.12, -0.03), head * Vector3(0, 0.3, -0.03), 0.2, back], ribs = [chest * Vector3(-0.14, 0.24, 0), chest * Vector3(0.14, 0.24, 0), 0.125, back], waist = [_waist.origin, chest * Vector3(0, 0.12, 0), 0.165, back],
		skirt = [hips * Vector3(0, -0.1, 0), hips * Vector3(0, -0.36, 0), 0.27, back * 2.5],
	}
	var body := {}
	for title: String in parts:
		var part: Array = parts[title]
		var a: Vector3 = _at + part[0]
		var b: Vector3 = _at + part[1]
		var old: Array = _solid.get(title, [a, a, b, b])
		body[title] = [old[1], a, old[3], b, part[2], part[3]]
	_solid = body
	var wind := _gale + Vector3(0.012, 0, 0.005) * (1.0 + 0.8 * sin(_clock * 0.021))
	wind -= Build.flat(_speed) * 0.3 * sin(2.0 * TAU * stride)
	_gale *= 0.86
	var draft: Vector3 = Build.flat(_speed) * (DRAFT.back if _speed.dot(chest.basis.z) < 0.0 else DRAFT.aim if clip == "aim" else DRAFT.ahead)
	wind += draft
	var span: Array = Clips.cut(clip)
	if not span.is_empty() and age > span[0]:
		var way := Build.flat(blade_at.basis.y).normalized()
		var share: float = Clips.CLIPS[clip].get("swish", 1.0)
		wind += (Vector3.DOWN * 0.12 / share - way * SWISH * share) * clampf(1.0 - (age - span[1]) / 16.0, 0.0, 1.0)
	var frames := _frames()
	var yaw := atan2(chest.basis.z.x, chest.basis.z.z) if chest.basis.y.y > 0.4 else _faced
	var turn := angle_difference(_faced, yaw)
	_faced = yaw
	var ahead := Basis(Vector3.UP, yaw).z
	var legs: Vector3 = ((knees[0] + knees[1]) * 0.5 - hips.origin).normalized()
	var lap := Basis(Quaternion.IDENTITY.slerp(Quaternion(-hips.basis.y, legs), 0.45 if clip == "roll" and age < 19.0 else 0.15)) * hips.basis
	for sheet in sheets:
		sheet.cloth.tow = draft
	sheets[0].step(sheets[0].pins(frames[0]), body.values() + [body.seat, body.waist, _padded(body.thigh_l), _padded(body.thigh_r), _padded(body.seat), body.skirt], wind, Plane(ahead, ahead.dot(_at + chest.origin) + 0.12), turn, sheets[0].whole(frames[0]) if clip in ["roll", "hurt"] else PackedVector3Array(), CLING)
	sheets[1].step(sheets[1].pins(frames[1]), [body.seat.slice(0, 5) + [Vector3.ZERO], body.thigh_l, body.thigh_r, body.fore_l, body.fore_r], wind, Plane(), turn, sheets[1].whole(Transform3D(lap, frames[1].origin)), LEASH)
	for sheet in sheets:
		sheet.keep(_at)


func _cut(clip: String, age: float, before: Vector3, last: Array[Vector3], gaze: Vector3) -> void:
	_cuts = _cuts.filter(func(c: Dictionary) -> bool: return _clock - c.time < TRAIL_LIFE + 1.0)
	_long = lerpf(_long, 1.0, 0.6)
	var span: Array = Clips.cut(clip)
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
		_cuts.append({id = _swings, time = _clock - 1.0 + u, root = at + sword * Vector3(0, 0.1, 0), high = at + sword * Vector3(0, BLADE * REACHED, 0)})
	_long = lerpf(1.0, REACHED, clampf(_cuts[-1].high.distance_to(_cuts[-SLICES].high) / 1.2, 0.0, 1.0))


func _process(_delta: float) -> void:
	if _was.is_empty():
		return
	var part := Engine.get_physics_interpolation_fraction() if is_physics_interpolated_and_enabled() and Engine.get_physics_frames() == _bent else 1.0
	for i in _now.size():
		_rig.set_bone_global_pose(i, _was[i].interpolate_with(_now[i], part))
	blade.transform = _blade_was.interpolate_with(blade_at, part).scaled_local(Vector3(swell, swell * _long, swell))
	_weave(_clock - 1.0 + part)
	for sheet in sheets:
		sheet.draw(part)


func _weave(now: float) -> void:
	_band(_ribbon, now, TRAIL_LIFE, func(age: float) -> float: return 1.0 - 0.68 * pow(1.0 - age, 1.5))
	_band(_smear, now, SMEAR_LIFE, func(age: float) -> float: return 0.3 + 0.5 * age * age)


func _band(into: ImmediateMesh, now: float, life: float, inner: Callable) -> void:
	into.clear_surfaces()
	var shown := _cuts.filter(func(c: Dictionary) -> bool: return blade.visible and c.time <= now and now - c.time < life)
	for id: int in [_swings - 1, _swings]:
		var cut := shown.filter(func(c: Dictionary) -> bool: return c.id == id)
		if cut.size() < 2:
			continue
		into.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for c: Dictionary in cut:
			var age: float = (now - c.time) / life
			var low: float = inner.call(age)
			for k: Vector2 in [Vector2(low, 0), Vector2(1, 1)]:
				into.surface_set_uv(Vector2(age, k.x))
				into.surface_set_uv2(Vector2(k.y, 0))
				into.surface_add_vertex(c.root.lerp(c.high, k.x))
		into.surface_end()


func paint_trail(tint: Color, power: float) -> void:
	_trail_paint.set_shader_parameter("tint", tint)
	_trail_paint.set_shader_parameter("power", power)
