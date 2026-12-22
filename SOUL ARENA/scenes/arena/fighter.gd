extends Node3D

const Reaction = preload("res://scenes/arena/impact_motion.gd")
var reaction := Reaction.new()
var footprints := preload("res://scenes/arena/ground_marks.gd").new()
var _gather := 0.
var _skid := 0.
var _dust_delay := 0.
var _landing_shake := false
var film_lock := false

func _physics_process(delta:float) -> void:
	# KO stops the duel immediately. Finish the collapse locally after its last tick.
	if not film_lock and reaction.knockout and reaction.elapsed < reaction.duration and not simulate:
		advance(delta,Vector3.ZERO,false,false,false,true)
		if _landing_shake:
			_landing_shake=false
			if is_instance_valid(impact_camera):
				impact_camera.impact(.062,reaction.axis)

var impact_camera:Node3D

func react(level:int, axis:Vector3, fatal:bool) -> void:
	reaction.start(self,level,axis,fatal)
	if not simulate:
		if level==Reaction.STUMBLE or level==Reaction.BLOCK:
			footprints.emit_at(global_position-Vector3.UP*height,.61,true,.86)
		if level==Reaction.BLOCK:
			footprints.shield_sparks(global_position+basis.z*.95+Vector3.UP*1.31)
		else:
			avatar._release=0.

var profile_id: String
var simulate := false
var avatar := preload("res://scenes/arena/uniform.gd").new()
var _velocity := Vector3.ZERO
var _lift := 0.0
var height := 0.0
var guarding := false
var guard_age := 10.
var parry_used := false
var slowed := 0.
var speed_scale := 1.0
var stun := 0.
var broken:=0.
var dodge_origin:=Vector3.ZERO
var dodge_age:=10.
var dodge_used:=false
var past:=PackedVector3Array()
var cursor:=0

# 60 Hz, plus the current sample.
func remember() -> void:
	if past.is_empty():
		past.resize(61)
		past.fill(position)
	past[cursor]=position
	cursor=(cursor+1)%61

func previous_second() -> Vector3:
	return past[cursor] if not past.is_empty() else position
var dodge_time := 0.0
var cooldown := 0.0
var _dodge_direction := Vector3.ZERO
const LIMIT := 6.85
var _shadow := MeshInstance3D.new()
var _shade := ShaderMaterial.new()

func _ready() -> void:
	add_child(avatar)
	add_child(footprints)
	if simulate:
		add_child(_shadow)
		set_process(false)
		return
	var contact := PlaneMesh.new()
	contact.size = Vector2(2.35,2.6)
	_shade.shader = preload("res://scenes/arena/contact.gdshader")
	_shadow.mesh = contact
	_shadow.material_override = _shade
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow)

func _process(_delta: float) -> void:
	_shadow.position = Vector3(avatar.position.x,0.024-height,avatar.position.z)
	_shade.set_shader_parameter("altitude",height+avatar.position.y)
	if avatar.rig:
		var l:Vector3=avatar.scale*avatar.rig.get_bone_global_pose(avatar.joints.FootL).origin
		var r:Vector3=avatar.scale*avatar.rig.get_bone_global_pose(avatar.joints.FootR).origin
		_shade.set_shader_parameter("left_foot",l)
		_shade.set_shader_parameter("right_foot",r)

func apply_profile(profile: Dictionary) -> void:
	var lite:=not avatar.showcase and (OS.has_feature("mobile") or OS.has_feature("web") or OS.has_environment("ARENA_MOBILE"))
	if profile_id != profile.id or avatar.lightweight!=lite:
		profile_id = profile.id
		avatar.dress(profile)
		footprints.tint=profile.color

func reset_motion() -> void:
	position = Vector3.ZERO
	rotation.y = -0.2
	_velocity = Vector3.ZERO
	_lift = 0
	height = 0
	dodge_time = 0
	cooldown = 0
	guarding = false
	guard_age=10.
	parry_used=false
	slowed=0.
	speed_scale=1.0
	stun=0.
	broken=0.
	dodge_used=false
	dodge_age=10.
	cursor=0
	past.clear()
	film_lock=false
	reaction.clear()
	_gather=0.
	_skid=0.
	_dust_delay=0.
	_landing_shake=false
	footprints.clear()
	if not simulate:
		avatar.reset()

func strike_pose(progress: float, heavy: bool, left: bool, skill := false, peak := 0.34) -> void:
	avatar.strike(progress,heavy,left,skill,peak)

func advance(delta: float, direction: Vector3, jump: bool, dodge: bool, guard: bool, track_opponent := false, real_dt := -1.) -> void:
	var previous_height := height
	dodge_age+=delta if real_dt<0. else real_dt
	var old_age:=reaction.elapsed
	var impulse := reaction.advance(self,delta,direction,dodge)
	if not simulate and reaction.mode==Reaction.STUMBLE and old_age<.215 and reaction.elapsed>=.215:
		footprints.emit_at(global_position-basis.x*.15,.56,true,.72)
	var disabled := reaction.locked() or stun>0.
	if disabled:
		guard=false
		jump=false
		dodge=false
		direction=Vector3.ZERO
		_velocity=Vector3.ZERO
	if slowed>0.: direction*=.75
	cooldown=maxf(0.,cooldown-delta)
	_dust_delay=maxf(0.,_dust_delay-delta)
	_skid=maxf(0.,_skid-delta)
	if height==0. and dodge_time<=0. and _gather<=0.:
		if dodge and cooldown==0.:
			_dodge_direction=direction.normalized() if not direction.is_zero_approx() else transform.basis.z
			dodge_time=.22
			dodge_origin=position
			dodge_age=0.
			dodge_used=false
			cooldown=1.
			if not simulate:
				footprints.emit_at(global_position, .82, false, .92)
		elif jump and not guard:
			_gather=.040
	var held:=guarding
	guarding = guard and height==0. and dodge_time<=0. and _lift==0. and _gather<=0.
	if not guarding or not held:
		guard_age=0. if guarding else 10.
		parry_used=false
	else:
		guard_age+=delta if real_dt<0. else real_dt
	var target:=direction*(1.65 if guarding else 4.6*speed_scale)
	var braking:=_velocity.length_squared()>9. and target.dot(_velocity)<1.
	var launch:=_velocity.length_squared()<.22 and target.length_squared()>10.
	if not simulate and (_dust_delay<=0. or (braking and _skid<=0.)) and height==0. and not disabled and (braking or launch):
		if braking: _skid=.18
		footprints.emit_at(global_position,.57 if braking else .40,braking,.65 if braking else .44)
		_dust_delay=.13
	_velocity=_velocity.move_toward(target,delta*(61. if direction.is_zero_approx() else 49.))
	var step:=_velocity*delta
	if dodge_time>0.:
		_velocity=Vector3.ZERO
		step=_dodge_direction*12.*minf(delta,dodge_time)
		dodge_time=maxf(0.,dodge_time-delta)
	if not track_opponent and not guarding and not step.is_zero_approx():
		rotation.y=rotate_toward(rotation.y,atan2(step.x,step.z),15.*delta)
	var old_ground:=Vector3(position.x,0.,position.z)
	var air_dt:=delta
	if _gather>0.:
		air_dt=maxf(0.,delta-_gather)
		_gather=maxf(0.,_gather-delta)
		if _gather<=0.:
			_lift=7.8
			if not simulate:
				footprints.emit_at(global_position, .74, false, .78)
	if reaction.mode!=Reaction.AIR and reaction.mode!=Reaction.DOWN:
		_lift-=21.*air_dt
		height=maxf(0.,height+_lift*air_dt)
		if height==0.: _lift=0.
	step+=impulse
	var planar:=Vector2(position.x+step.x,position.z+step.z).limit_length(LIMIT)
	var ground:=lerpf(.01,-.07,smoothstep(2.4,2.7,planar.length()))
	position=Vector3(planar.x,ground+height,planar.y)
	if simulate: return
	var landed:=height<=0. and previous_height>0.
	if landed or reaction.floor_hit:
		_landing_shake=reaction.floor_hit
		footprints.emit_at(global_position,1.32 if reaction.floor_hit else .89,false,1.)
	var actual:=Vector3(planar.x,0.,planar.y)-old_ground-impulse
	if disabled: actual=Vector3.ZERO
	avatar.gather=sin(PI*(1.-_gather/.04)) if _gather>0. else 0.
	avatar.skid=smoothstep(0.,.18,_skid)
	if landed: avatar._landing=1.
	avatar.gait(delta,actual.length(),basis.inverse()*actual,height,_lift,guarding,dodge_time>0.)
	if broken>0.: reaction.kneel(avatar,broken)
	else: reaction.pose(avatar)
