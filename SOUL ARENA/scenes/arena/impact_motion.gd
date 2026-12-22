extends RefCounted

# The same clock drives simulation, the offline dummy and network replay.
enum { NONE, LIGHT, STUMBLE, AIR, DOWN, BLOCK, RISE, ROLL }
# The camera returns .45 s after the impact. Keep .32 s of usable roll input.
const HOLD := .55
const AIR_TIME := .60
const WAKE_SAFE := .60
var mode := NONE
var elapsed := 0.
var duration := 0.
var invulnerable := 0.
var axis := Vector3.ZERO
var local := Vector3.ZERO
var slide := 0.
var juggle := 0
var knockout := false
var roll_side := 1.
var floor_hit := false
var initial_height := 0.

func clear() -> void:
	mode = NONE
	elapsed = 0.
	duration = 0.
	invulnerable = 0.
	knockout = false
	juggle = 0
	slide = 0.
	floor_hit = false

func locked() -> bool:
	return mode != NONE and mode != BLOCK

func protected() -> bool:
	return invulnerable > 0. or mode == DOWN or (mode == AIR and juggle >= 2)

func can_roll() -> bool:
	return mode == DOWN and elapsed >= .22 and not knockout

func start(body, kind:int, direction:Vector3, fatal:bool) -> void:
	if mode == AIR and not fatal and kind != DOWN:
		# Neither a second launcher nor a delayed field can reset airtime.
		juggle += 1
		return
	knockout = fatal
	mode = DOWN if fatal else kind
	elapsed = 0.
	juggle = 0
	initial_height = body.height
	axis = Vector3(direction.x,0.,direction.z).normalized()
	if axis.is_zero_approx(): axis = -body.basis.z
	local = body.basis.inverse()*axis
	match mode:
		LIGHT: duration = .25; slide = .086
		STUMBLE: duration = .50; slide = .65
		AIR: duration = AIR_TIME; slide = .55
		DOWN: duration = .22+HOLD; slide = .74
		BLOCK: duration = .19; slide = .105
	if mode != BLOCK:
		body._velocity = Vector3.ZERO
		body._gather = 0.
		body.guarding = false
		if mode == AIR or mode == DOWN: body._lift = 0.

func advance(body, dt:float, direction:Vector3, evade:bool) -> Vector3:
	floor_hit = false
	invulnerable = maxf(0.,invulnerable-dt)
	if mode == NONE: return Vector3.ZERO
	if can_roll() and evade and direction.length_squared() > .01:
		mode = ROLL
		axis = direction.normalized()
		local = body.basis.inverse()*axis
		roll_side = -1. if body.basis.x.dot(axis) > 0. else 1.
		slide = 1.86
		duration = .36
		elapsed = 0.
		invulnerable = WAKE_SAFE
		body.cooldown = maxf(.65,body.cooldown)
	var old := elapsed
	elapsed = minf(duration,elapsed+dt)
	var progress := elapsed/duration
	var travel := .29 if mode==AIR else duration
	var shift := axis*slide*(smoothstep(0.,travel,elapsed)-smoothstep(0.,travel,old))
	if mode == AIR:
		body.height = initial_height*(1.-progress)+3.8*progress*(1.-progress)
		body._lift = (3.8*(1.-2.*progress)-initial_height)/AIR_TIME
	elif mode == DOWN:
		var t := minf(1.,elapsed/.22)
		body.height = initial_height*(1.-t)+.86*t*(1.-t)
		floor_hit = old < .22 and elapsed >= .22
	if elapsed+.000001 >= duration:
		if mode == DOWN:
			if not knockout:
				mode = RISE
				duration = .43
				elapsed = 0.
				slide = 0.
				invulnerable = WAKE_SAFE
		else:
			if mode == AIR:
				body.height = 0.
				body._lift = 0.
				floor_hit = true
			mode = NONE
	return shift

# Pose in the victim's frame. The root carries the fall, not the camera.
const Curves=preload("res://scenes/arena/motion_curves.gd")
const Mocap=preload("res://scenes/arena/mocap_player.gd")

func _pose_mocap(v, t: float, back: float, side: float) -> void:
	var ids: PackedInt32Array = v.mocap_ids
	var mir := local.x < -0.18
	var hit_yaw := clampf(atan2(-local.x, maxf(0.20, -local.z)), -0.95, 0.95)
	var old_blend: float = v._blend
	match mode:
		LIGHT:
			var w := smoothstep(0.0, 0.032, elapsed) * (1.0 - smoothstep(0.55, 1.0, t))
			Mocap.apply("hit_light", clampf(t * 1.12, 0.0, 1.0), true, v.rig, ids, w * 0.92, w * 0.72, w * 0.85, w * 0.80, hit_yaw * 0.35, false, mir, 0.0, w * 0.94)
			v._blend = w * 0.42
			v._turn("Spine", -0.34 * back, 0.25 * side, -0.28 * side)
			v._turn("Head", -0.46 * back, 0.32 * side, -0.34 * side)
		STUMBLE:
			var w := smoothstep(0.0, 0.042, elapsed) * (1.0 - smoothstep(0.72, 1.0, t))
			var buckle := sin(t * PI)
			Mocap.apply("hit_stumble", clampf(t * 1.05, 0.0, 1.0), true, v.rig, ids, w * 0.94, w * 0.85, w * 0.90, w * 0.84, hit_yaw * 0.55, false, mir, -0.15 * buckle, w * 0.94)
			var hunch := smoothstep(0.14, 0.52, t) * (1.0 - smoothstep(0.75, 1.0, t))
			v._blend = w * 0.58
			v._turn("Spine", lerpf(-0.52 * back, 0.68, hunch), 0.36 * side, -0.36 * side)
			v._turn("Chest", lerpf(-0.22 * back, 0.30, hunch), -0.18 * side, -0.22 * side)
			v._turn("Head", lerpf(-0.56 * back, 0.36, hunch), 0.38 * side, -0.30 * side)
			v._blend = w * 0.42
			v._turn("ThighL", -0.45 * buckle, 0.0, 0.14)
			v._turn("CalfL", 0.72 * buckle)
			v._turn("ThighR", 0.25 * buckle, 0.0, -0.14)
			v._turn("CalfR", 0.56 * buckle)
		BLOCK:
			var w := smoothstep(0.0, 0.028, elapsed) * (1.0 - smoothstep(0.50, 1.0, t))
			Mocap.apply("guard", lerpf(0.58, 0.95, t), true, v.rig, ids, w * 0.86, w * 0.72, w * 0.74, w * 0.86, hit_yaw * 0.18, false, false, -0.06 * w, w * 0.86)
			v._blend = w * 0.36
			v._turn("Spine", -0.22 * back, 0.14 * side, -0.16 * side)
		AIR:
			var w := smoothstep(0.0, 0.065, elapsed) * (1.0 - smoothstep(0.76, 1.0, t))
			Mocap.apply("jump_air", t, true, v.rig, ids, w * 0.82, w * 0.45, w * 0.85, w * 0.82, 0.0, false, mir, -0.06, w * 0.82)
			var arc := sin(t * PI)
			var tumble := Quaternion(Vector3.RIGHT, -0.78 * back * arc) * Quaternion(Vector3.BACK, -0.52 * side * arc)
			var pq: Quaternion = v.rig.get_bone_pose_rotation(v.joints.Pelvis)
			v.rig.set_bone_pose_rotation(v.joints.Pelvis, pq.slerp(tumble * pq, w * 0.88).normalized())
		DOWN:
			var fall_yaw := clampf(atan2(-local.x, maxf(0.15, -local.z)), -1.05, 1.05)
			var fall_u: float
			if elapsed <= 0.22:
				fall_u = lerpf(0.05, 0.46, smoothstep(0.0, 0.22, elapsed))
			else:
				fall_u = lerpf(0.46, 1.0, clampf((elapsed - 0.22) / HOLD, 0.0, 1.0))
			var w := smoothstep(0.0, 0.055, elapsed)
			Mocap.apply("knockdown", fall_u, true, v.rig, ids, w, w, w, w, fall_yaw, true, local.x < -0.25, 0.0, w)
		RISE:
			var fall_yaw := clampf(atan2(-local.x, maxf(0.15, -local.z)), -1.05, 1.05)
			var down_w := 1.0 - smoothstep(0.0, 0.44, t)
			var rise_w := smoothstep(0.0, 0.26, t) * (1.0 - smoothstep(0.76, 1.0, t))
			if down_w > 0.005:
				Mocap.apply("knockdown", 0.96, true, v.rig, ids, down_w, down_w, down_w, down_w, fall_yaw, true, local.x < -0.25, 0.0, down_w)
			if rise_w > 0.005:
				Mocap.apply("rise", smoothstep(0.05, 1.0, t), true, v.rig, ids, rise_w, rise_w, rise_w * 0.88, rise_w, fall_yaw * (1.0 - smoothstep(0.0, 0.7, t)), false, false, 0.0, rise_w)
		ROLL:
			var roll_yaw := atan2(local.x, local.z)
			var w := smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.84, 1.0, t))
			Mocap.apply("roll", clampf(t * 1.02, 0.0, 1.0), true, v.rig, ids, w, w, w, w, roll_yaw, false, roll_side < 0.0, 0.0, w)
	v._blend = old_blend

func pose(v) -> void:
	if mode == NONE: return
	var t := clampf(elapsed/duration,0.,1.)
	var back := -local.z
	var side := local.x
	if Mocap.ensure_loaded() and not v.mocap_ids.is_empty():
		_pose_mocap(v, t, back, side)
		return
	var a := smoothstep(0.,.047,elapsed)*(1.-smoothstep(.39,1.,t))
	var hips:Vector3 = v.rig.get_bone_pose_position(v.joints.Pelvis)
	var turn := Quaternion.IDENTITY
	var lean := -.40*back
	var curl := -.24*back
	var head := -.43*back
	var arm := -.55
	var spread := .43
	var elbow := -1.42
	var knee := .53
	var leg := -.35
	var split := .08
	var roll := -.38*side
	var sink := .054
	match mode:
		BLOCK:
			lean = -.24*back
			curl = .23
			head = .18
			arm = -1.04
			elbow = -1.84
			spread = .16
			sink = .067
		STUMBLE:
			var fold := smoothstep(.10,.42,t)
			lean = lerpf(-.52*back,.94,fold)
			curl = lerpf(-.23*back,.31,fold)
			head = lerpf(-.52*back,.37,fold)
			arm = lerpf(.48,-.72,fold)
			spread = .65-.48*fold
			split = .35*sin(TAU*t)
			knee = .88
			leg = -.52
			sink = .145
		AIR:
			a = smoothstep(0.,.078,elapsed)*(1.-smoothstep(.72,1.,t))
			turn = Quaternion(Vector3.RIGHT,-.81*back)*Quaternion(Vector3.BACK,-.71*side)
			lean = -.23*back
			head = -.22*back+.49*t
			curl = .24
			arm = .27
			spread = 1.19
			elbow = -.45
			leg = -.99
			knee = 1.04
			split = .43
			sink = .13
		DOWN, RISE, ROLL:
			var falling := mode == DOWN
			var rolling := mode == ROLL
			var stand := 0. if falling else smoothstep(.18,1.,t)
			var fold := 0. if falling else sin(t*PI)
			var fall := smoothstep(0.,.22,elapsed) if falling else 1.
			a = fall*(1.-stand)
			turn = Quaternion(Vector3(-back,0.,-side).normalized(),1.52)
			if rolling:
				# Apply the complete barrel rotation after blending out the fall.
				turn = Quaternion.IDENTITY.slerp(turn,a)*Quaternion(Vector3.UP,roll_side*TAU*smoothstep(0.,.90,t))
			lean = .066*back+fold*.84
			curl = fold*.35
			head = .06*back+.53*fold
			arm = -.13-.83*fold
			spread = .89-.53*fold
			elbow = -.24-1.22*fold
			knee = .19+1.77*fold
			leg = -.16-1.15*fold
			split = .056
			sink = hips.y-.223-.23*fold
			roll = 0.
	var head_weight:=a
	if mode in [LIGHT,STUMBLE,BLOCK,DOWN]:
		var key: String = ["","hitstun","stagger","","knockdown","guard_recoil"][mode]
		var track:Dictionary=Curves.tracks[key]
		Curves.sample(track,elapsed*1000.,v.curve_pose)
		if mode==DOWN:
			var bounce:=clampf((elapsed-.21)/.135,0.,1.)
			sink-=.072*sin(PI*bounce)*(1.-bounce)
			head+=deg_to_rad(v.curve_pose[Curves.HEAD])*.22
		else:
			head_weight=smoothstep(0.,.022,elapsed)*(1.-smoothstep(.4,1.,t))
			a=smoothstep(.03,.081,elapsed)*(1.-smoothstep(.45,1.,t))
			head+=deg_to_rad(v.curve_pose[Curves.HEAD])*.45
			curl+=deg_to_rad(v.curve_pose[Curves.PITCH])*.38
			knee+=deg_to_rad(v.curve_pose[Curves.KNEE])*.32
			hips+=local*.056*a*smoothstep(.048,.125,elapsed)
	hips.y -= a*sink
	v.rig.set_bone_pose_position(v.joints.Pelvis,hips)
	var q:Quaternion = v.rig.get_bone_pose_rotation(v.joints.Pelvis)
	v.rig.set_bone_pose_rotation(v.joints.Pelvis,turn if mode==ROLL else q.slerp(turn,a))
	v._blend = a
	v._turn("Spine",lean,.27*side,roll)
	v._turn("Chest",curl,-.14*side,.51*roll)
	v._blend=head_weight
	v._turn("Head",head,.32*side,.76*roll)
	v._blend=a
	for i in 2:
		var s := 1. if i==1 else -1.
		var brace:=sin(t*PI) if mode in [RISE,ROLL] and i==0 else 0.
		v._turn("ArmL" if i else "ArmR",arm+.13*s+.64*brace,-.18*s,s*(spread+.23*brace))
		v._turn("ForearmL" if i else "ForearmR",elbow)
		var step := 0.
		if mode==STUMBLE:
			var phase:=clampf((t-(.36 if i else .02))/.41,0.,1.)
			step=sin(PI*phase)
		v._turn("ThighL" if i else "ThighR",leg+s*split-.21*step,0.,.14*s-.16*step*side)
		v._turn("CalfL" if i else "CalfR",knee+.51*step)
		v._turn("FootL" if i else "FootR",-.5*knee,.12*s)
	v._blend = 1.

# Settle onto the right knee. Keep the left shin vertical as weight shifts.
func kneel(v,left:float)->void:
	var t:=1.2-left
	var weight:=smoothstep(0.,.16,t)*smoothstep(0.,.16,left)
	var sway:=.10*sin(t*10.)
	if Mocap.ensure_loaded() and not v.mocap_ids.is_empty():
		Mocap.apply("kneel", t, false, v.rig, v.mocap_ids, weight * 0.96, weight * 0.96, weight * 0.88, weight * 0.96, 0.0, false, false, 0.0, weight * 0.94)
		var old_b: float = v._blend
		v._blend = weight * 0.25
		v._turn("Spine", 0.22, sway, 0.5 * sway)
		v._turn("Head", 0.28 + 0.05 * cos(12.0 * t), -sway, 0.4 * sway)
		v._blend = old_b
		return
	var hips:Vector3=v.rig.get_bone_pose_position(v.joints.Pelvis)
	hips.y=lerpf(hips.y,.54,weight)
	hips.x+=sway*.25*weight
	v.rig.set_bone_pose_position(v.joints.Pelvis,hips)
	var old:float=v._blend
	v._blend=weight
	v._turn("ThighL",-1.49,.09,.18)
	v._turn("CalfL",1.51)
	v._turn("FootL",-.06)
	v._turn("ThighR",-.20,-.15,-.13)
	v._turn("CalfR",1.86)
	v._turn("FootR",-.56)
	v._turn("Spine",.29,sway,.64*sway)
	v._turn("Chest",.21+.05*cos(15.*t),0.,sway)
	v._turn("Head",.27,-sway,.55*sway)
	for i in 2:
		var side:=1. if i else -1.
		v._turn("ArmL" if i else "ArmR",-1.54,.15*side,.18*side)
		v._turn("ForearmL" if i else "ForearmR",-2.27,-.22*side,-.18*side)
	v._blend=old
