extends Node3D

const Forms=preload("res://scenes/arena/school_forms.gd")
const Mocap=preload("res://scenes/arena/mocap_player.gd")
const CAST := {
	"hcmut": [preload("res://data/cast/hcmut.glb"), preload("res://data/uniforms/hcmut.png")],
	"ussh": [preload("res://data/cast/ussh.glb"), preload("res://data/uniforms/ussh.png")],
	"hcmus": [preload("res://data/cast/hcmus.glb"), preload("res://data/uniforms/hcmus.png")],
	"uit": [preload("res://data/cast/uit.glb"), preload("res://data/uniforms/uit.png")],
	"uth": [preload("res://data/cast/uth.glb"), preload("res://data/uniforms/uth.png")],
	"uel": [preload("res://data/cast/uel.glb"), preload("res://data/uniforms/uel.png")],
}
const LIGHT_CAST:={
	"hcmut":preload("res://data/mobile/hcmut.glb"),
	"ussh":preload("res://data/mobile/ussh.glb"),
	"hcmus":preload("res://data/mobile/hcmus.glb"),
	"uit":preload("res://data/mobile/uit.glb"),
	"uth":preload("res://data/mobile/uth.glb"),
	"uel":preload("res://data/mobile/uel.glb")}
var lightweight:=false
const EYES := [
	preload("res://data/eyes/gemini/hcmut.png"), preload("res://data/eyes/gemini/ussh.png"),
	preload("res://data/eyes/gemini/hcmus.png"), preload("res://data/eyes/gemini/uit.png"),
	preload("res://data/eyes/gemini/uth.png"), preload("res://data/eyes/gemini/uel.png")
]
const IRIS := [
	preload("res://data/eyes/hcmut.png"), preload("res://data/eyes/ussh.png"),
	preload("res://data/eyes/hcmus.png"), preload("res://data/eyes/uit.png"),
	preload("res://data/eyes/uth.png"), preload("res://data/eyes/uel.png")
]
const JERSEY_INK := [Color("101135"), Color("19132d"), Color("0e1526"), Color("383957"), Color("0c3d32"), Color("182d59")]
const HAIR_INK := [Color("10142b"), Color("391326"), Color("414461"), Color("20122e"), Color("0e1c24"), Color("241210")]
const Ribbon=preload("res://scenes/arena/motion_ribbon.gd")
var ribbons:Array[Ribbon]=[]
var _springs := preload("res://scenes/arena/secondary_motion.gd").new()
var _hair: ShaderMaterial
var _glow: ShaderMaterial
var relics: Node3D
var _next_blink := 0.0
var _blink_start := -10.0
var _voice := 0.0
var _rng := RandomNumberGenerator.new()
const SURFACE = preload("res://scenes/arena/fighter_surface.gdshader")
const SKIN_RAMP = preload("res://assets/textures/toon_ramp_skin.png")
const CLOTH_RAMP = preload("res://assets/textures/toon_ramp_cloth.png")
const FACE = preload("res://scenes/arena/expression.gdshader")
const OUTLINE = preload("res://scenes/arena/linework.gdshader")
const FINISH := {"Jersey":1, "Skin":2, "Hair":3, "Metal":4, "Glow":5, "Ink":6}
var _face: ShaderMaterial
var _lashes: ShaderMaterial
var _rival:Node3D
const Curves=preload("res://scenes/arena/motion_curves.gd")
var curve_pose:=PackedFloat32Array([0.,0.,0.,0.,0.,0.,0.])
var _aim_angles:=Vector2.ZERO
var _start_weight:=0.
var _wrist_lag:=0.
var _wrist_speed:=0.
var _hip_turn:=0.
var gather:=0.
var skid:=0.
var strafe:=0.
var _brake:=Vector3.ZERO
var _gaze := Vector2.ZERO
var _glance := 0.0
var _attend := 0.0
var _gust := 0.0
var _identity := 0
var _focus := 0.0
var _flare := 0.0
var _drag := 0.0
var _last_heading := 0.0
var rig: Skeleton3D
var joints := {}
var mocap_ids := PackedInt32Array()
var surfaces: Array[ShaderMaterial] = []
var _model: Node3D
var _flash := 0.0
var _clock := 0.0
var _charge := -1.0
var _lean:=Vector3.ZERO
var _strain:=0.
var _knock:=Vector3.ZERO
var _freeze:=0.
var _impact := 0.0
var _role := ""
var _recoil := Vector3.ZERO
var _settle := 0.0
var _weight := 0.0
var _guard := 0.0
var _dash := 0.0
var _phase := 0.0
var _landing := 0.0
var _vertical_speed := 0.0
var _stride := 1.32
var _travel := Vector3.BACK
var _release := 0.0
var _last_pose: Array[Quaternion] = []
var _motion:Array[Quaternion]=[]
var _bones:=PackedInt32Array()
var _root_pose:=Vector3.ZERO
var _last_hips := Vector3.ZERO
var _blend := 1.0
var showcase := true
var skin_id := 0
var _guest := false
var _tint := Color.WHITE
var heat:=0.
var rush:=false
var _aura_level:=0.0
var status_nodes:Array[MeshInstance3D]=[]

func dress(profile: Dictionary) -> void:
	if _model:
		# Release overrides while the old mesh and its materials are still valid.
		var previous:=rig.get_node("Costume") as MeshInstance3D
		for index in previous.get_surface_override_material_count():
			previous.set_surface_override_material(index,null)
		remove_child(_model)
		_model.queue_free()
	if relics:
		remove_child(relics)
		relics.queue_free()
	var base_id: String = str(profile.get("base", profile.id))
	_guest = base_id != profile.id
	_tint = profile.color
	_role = base_id
	_identity = CAST.keys().find(_role)
	if _identity < 0:
		_identity = 0
		_role = "hcmut"
	if ribbons.is_empty():
		for left in [true,false]:
			var trail:=Ribbon.new()
			add_child(trail)
			trail.setup(left)
			ribbons.append(trail)
	for trail in ribbons: trail.style(_identity)
	lightweight=not showcase and (OS.has_feature("mobile") or OS.has_feature("web") or OS.has_environment("ARENA_MOBILE"))
	_model = LIGHT_CAST[_role].instantiate() if lightweight else CAST[_role][0].instantiate()
	_model.name = "FighterRig"
	add_child(_model)
	rig = _model.get_node("Skeleton3D")
	joints.clear()
	for i in rig.get_bone_count():
		joints[rig.get_bone_name(i)] = i
	mocap_ids = Mocap.map_joints(joints)
	_springs.bind(joints)
	_bones.clear()
	for bone in ["Spine","Chest","Neck","Head","Sash","ThighL","ThighR","CalfL","CalfR","FootL","FootR","ArmL","ArmR","ForearmL","ForearmR","HandL","HandR"]:
		_bones.append(joints[bone])
	relics=preload("res://scenes/arena/relics.gd").new()
	add_child(relics)
	relics.setup(_identity)
	var suit := rig.get_node("Costume") as MeshInstance3D
	suit.extra_cull_margin = 1.6
	suit.layers = 3 if get_parent().name == "Fighter" else 5
	surfaces.clear()
	for i in suit.mesh.get_surface_count():
		var part := suit.mesh.surface_get_material(i).resource_name
		var mat := ShaderMaterial.new()
		if part == "Face":
			_face = mat
			mat.shader = FACE
			mat.set_shader_parameter("style", _identity)
			mat.set_shader_parameter("iris_map", IRIS[_identity])
			mat.set_shader_parameter("eye_art", EYES[_identity])
		elif part == "Hologram":
			mat.shader = preload("res://scenes/arena/data_silk.gdshader")
		elif part == "Glass":
			mat.shader = preload("res://scenes/arena/glass.gdshader")
		elif part == "Lashes":
			_lashes = mat
			mat.shader = preload("res://scenes/arena/lashes.gdshader")
			mat.set_shader_parameter("compression", [0.16,0.131,0.151,0.134,0.155,0.136][_identity])
		else:
			mat.shader = SURFACE
			mat.set_shader_parameter("fabric", FINISH.get(part,0))
		if mat.shader == SURFACE or mat.shader == FACE:
			mat.set_shader_parameter("tone_ramp",SKIN_RAMP if part in ["Skin","Face"] else CLOTH_RAMP)
		if part=="Glow":
			_glow=mat
		if part == "Hair":
			_hair = mat
		if part=="Face" or (not lightweight and part in ["Hair","Jersey","Cloth","Metal","Skin"]):
			var line := ShaderMaterial.new()
			line.shader = OUTLINE
			var ink: Color = JERSEY_INK[_identity]
			var width := .0029
			match part:
				"Skin", "Face":
					ink = Color("71373b")
					width = .0017 if part=="Face" else .0022
				"Hair":
					ink = HAIR_INK[_identity]
					width = .00125
				"Cloth", "Metal":
					ink = Color("171629")
					width = .00188
			line.set_shader_parameter("thickness", width*(.84 if lightweight else 1.))
			line.set_shader_parameter("ink", ink)
			mat.next_pass = line
		mat.set_shader_parameter("edge", profile.color)
		if part == "Jersey":
			mat.set_shader_parameter("print_map", CAST[_role][1])
		suit.set_surface_override_material(i, mat)
		surfaces.append(mat)
	apply_skin(skin_id)
	reset()

func apply_skin(mode: int) -> void:
	skin_id = clampi(mode, 0, 2)
	var shader_skin := 3 if (_guest and skin_id == 0) else skin_id
	var skin_col := Color("ffd66b") if skin_id == 2 else _tint
	for mat in surfaces:
		if mat.shader == SURFACE:
			mat.set_shader_parameter("skin_mode", shader_skin)
			mat.set_shader_parameter("skin_tint", skin_col)
			if skin_id == 2:
				mat.set_shader_parameter("edge", Color("ffd66b"))
			else:
				mat.set_shader_parameter("edge", _tint)

func reset() -> void:
	gather=0.
	skid=0.
	strafe=0.
	heat=0.
	rush=false
	for trail in ribbons: trail.clear()
	for node in status_nodes: node.visible=false
	for mat in surfaces: mat.set_shader_parameter("rush",false)
	_impact = 0.0
	_freeze=0.
	_strain=0.
	_lean=Vector3.ZERO
	_knock=Vector3.ZERO
	_brake=Vector3.ZERO
	scale=Vector3.ONE
	_gaze = Vector2.ZERO
	_aim_angles=Vector2.ZERO
	_start_weight=0.
	_wrist_lag=0.
	_wrist_speed=0.
	_hip_turn=0.
	_glance = 0.0
	_attend = 0.0
	_gust = 0.0
	rotation.y = 0.0
	_recoil = Vector3.ZERO
	position = Vector3.ZERO
	_settle = 0.0
	_weight = 0.0
	_guard = 0.0
	_dash = 0.0
	_phase = 0.0
	_landing = 0.0
	_vertical_speed = 0.0
	_travel = Vector3.BACK
	_release = 0.0
	_blend = 1.0
	_focus = 0.0
	_flare = 0.0
	_drag = 0.0
	_springs.reset()
	if relics: relics.reset(self)
	_next_blink = _clock + _rng.randf_range(3.,5.)
	_blink_start = -10.
	_voice = 0.
	_last_heading = rotation.y
	if is_inside_tree():
		_last_heading = global_rotation.y
	_flash = 0.0
	_aura_level = 0.0
	for mat in surfaces:
		mat.set_shader_parameter("flash", 0.0)
		mat.set_shader_parameter("flare", 0.0)
		mat.set_shader_parameter("aura", 0.0)
	if rig:
		_last_pose.resize(rig.get_bone_count())
		rig.reset_bone_poses()
		pose(0.0,0.0)
		_motion.clear()
		for b in _bones: _motion.append(rig.get_bone_pose_rotation(b))
		_root_pose=rig.get_bone_pose_position(joints.Pelvis)

func _process(delta: float) -> void:
	if _flash>0.:
		_flash=maxf(0.,_flash-delta)
		for mat in surfaces:
			mat.set_shader_parameter("flash",smoothstep(0.,.055,_flash)*.84)
	if _freeze>0.:
		var stopped:=minf(_freeze,delta)
		delta-=stopped
		_freeze-=stopped
		if delta<=0.:
			relics.sync(self,0.)
			return
	_clock += delta
	if not rig:
		return
	var heading := global_rotation.y
	var turn := clampf(angle_difference(_last_heading,heading)/maxf(delta,0.001),-9.0,9.0)
	_last_heading = heading
	_drag = lerpf(_drag,turn*0.053,1.0-exp(-delta*12.0))
	var h:=minf(delta,.032)
	var pull:=clampf(-_drag*.67-.035*_brake.x,-.31,.31)
	_wrist_speed+=((pull-_wrist_lag)*290.-23.*_wrist_speed)*h
	_wrist_lag+=_wrist_speed*h
	if not showcase and is_instance_valid(_rival):
		var local:=global_basis.inverse()*(_rival.global_position-global_position)
		var aim:=Vector2(-atan2(local.y,maxf(.5,Vector2(local.x,local.z).length())),atan2(local.x,local.z))
		aim=aim.clamp(Vector2(-.39,-.61),Vector2(.39,.61))
		_aim_angles=_aim_angles.lerp(aim*(1.-_impact),1.-exp(-13.*delta))
	_focus = move_toward(_focus,0.0,delta*3.0)
	if showcase:
		_attend = lerpf(_attend,_glance,1.-exp(-delta*5.7))
		pose(0.0,0.0)
	_gust = sin(_clock*1.71+.72*_identity)*.53+sin(_clock*3.8)*.31+sin(_clock*6.5)*.16
	_springs.update(delta,rig,joints,_gust,_phase,_weight)
	relics.sync(self,delta)
	if _glow and _identity in [0,3,4,5]:
		var pulse:=sin(_clock*3.72) if _identity in [0,4] else sin(_clock*13.1)*sin(_clock*6.3)
		_glow.set_shader_parameter("pulse",pulse*.66+heat*1.7+(1.2 if rush else 0.))
	var head_pose := rig.get_bone_global_pose(joints.Head)
	var head := head_pose.basis
	_hair.set_shader_parameter("crown",head_pose.origin)
	_hair.set_shader_parameter("up_axis",head.y)
	var frame := global_basis * head
	var lens := get_viewport().get_camera_3d()
	var perspective := Vector3.BACK
	if lens:
		perspective = frame.inverse() * (lens.global_position - to_global(head_pose.origin+Vector3(0,.076,.11))).normalized()
	var direction := Vector2(perspective.x,perspective.y)
	if _clock >= _next_blink and _focus < .23 and _charge < 0. and _impact <= 0.:
		_blink_start = _clock
		_next_blink = _clock + _rng.randf_range(3.,5.)
	var cycle := fposmod(_clock,4.64)
	var lid_time := _clock - _blink_start
	var blink := smoothstep(.0,.063,lid_time)*(1.0-smoothstep(.087,.218,lid_time))
	blink = maxf(blink*(1.0-_focus),smoothstep(.30,.76,_impact))
	var target := Vector2.ZERO
	if _charge >= 0.0:
		blink = 1.0 - smoothstep(.11,.44,_charge)
		_focus = smoothstep(.18,.66,_charge)
		_flare = _charge*.74
		target = direction*Vector2(17.,9.)+Vector2(0,0.55)
	elif showcase:
		_glance = smoothstep(.46,.56,cycle)*(1.0-smoothstep(1.79,1.89,cycle))
		var glance := Vector2(1.78*cos(.27*_clock+_identity),-.73)
		target = glance.lerp(direction*Vector2(16.,9.),.36+.64*_glance)
		target *= smoothstep(0.,.5,perspective.z)
	else:
		var glance:=sin(_clock*2.13+_identity)*.28
		target = Vector2(clampf(-_drag*11.+glance,-4.,4.),.84-.42*_weight+.17*sin(_clock*2.7))
		if _charge<0. and _impact<=0. and is_instance_valid(_rival):
			var eye_target:=frame.inverse()*(_rival.global_position-global_position).normalized()
			target.x=clampf(target.x+eye_target.x*5.25,-5.7,5.7)
			target.y+=eye_target.y*2.7
	_voice = move_toward(_voice,0.,delta*3.5)
	var shout := maxf(_voice,smoothstep(.49,.88,_charge))
	_face.set_shader_parameter("shout",shout)
	_face.set_shader_parameter("pain",_impact)
	var damping := 1.-exp(-delta*29.)
	_gaze = _gaze.lerp(target.clamp(Vector2(-6.0,-2.4),Vector2(6.,2.7)),damping)
	_lashes.set_shader_parameter("up_axis",head.y)
	_lashes.set_shader_parameter("front_axis",head.z)
	_lashes.set_shader_parameter("blink",blink)
	_lashes.set_shader_parameter("focus",_focus)
	_face.set_shader_parameter("blink",blink)
	_face.set_shader_parameter("focus",_focus)
	_face.set_shader_parameter("look",_gaze)
	_face.set_shader_parameter("angle",direction)
	_face.set_shader_parameter("mood",sin(_clock*1.64+.47*_identity)*.42+.44*_glance if showcase else 0.)
	var breath := .12*(1.0+sin(2.55*_clock)) if showcase else .19*(1.0+sin(3.72*_clock))
	_face.set_shader_parameter("exhale",maxf(breath,maxf(_impact,0.49*_focus)))
	if _flare > 0.0:
		_flare = move_toward(_flare,0.0,delta*2.9)
		for mat in surfaces:
			mat.set_shader_parameter("flare",_flare)
	if _settle > 0.0:
		_settle = maxf(0, _settle - delta/0.23)
		var progress:=1.-_settle
		position = _recoil * (1.-smoothstep(0.,1.,progress))
		# Small blows stay planted. Launch height follows real displacement.
		position.y += minf(.16,_recoil.length()*.26)*4.*progress*_settle
	_impact = maxf(0, _impact - delta * 4.1)

func hit(blocked: bool, axis:=Vector3.ZERO, weight:=1.) -> void:
	_knock=global_basis.inverse()*axis*weight
	_voice = 0.0
	_impact = 0.35 if blocked else 1.0
	_flash = 0. if blocked else .055
	for mat in surfaces:
		mat.set_shader_parameter("flash",0. if blocked else .84)

func follow_push(displacement: Vector3) -> void:
	_recoil = displacement
	position = displacement
	_settle = 1.0

func _turn(bone: String, pitch: float, yaw := 0.0, roll := 0.0) -> void:
	var target := Quaternion.from_euler(Vector3(pitch,yaw,roll))
	var id:int=joints[bone]
	rig.set_bone_pose_rotation(id,rig.get_bone_pose_rotation(id).slerp(target,_blend).normalized())

func hand(left: bool) -> Vector3:
	var bone := "HandL" if left else "HandR"
	return rig.global_transform * (rig.get_bone_global_pose(joints[bone]) * Vector3(0,-0.085,0))

func charge_expression(progress: float) -> void:
	_charge = progress

# Ankle target in the local frame of the fighter. During support the ankle
# moves backwards by the distance covered by the root. Both leg segments use
# their bind lengths, so neither a landing nor a guard needs a knee snap.
func _leg(side: String, s: float, phase: float, hips: Vector3, airborne: float) -> void:
	var cycle := fposmod(phase/TAU + (0.5 if s>0 else 0.0),1.0)
	var support := lerpf(0.54,0.37,_weight)
	var flight := clampf((cycle-support)/(1.0-support),0.0,1.0)
	var extent := _stride * 0.5 * support
	var gait_weight := smoothstep(0.0,0.38,_weight)
	var travel := extent - minf(support,cycle)*_stride
	if cycle>support:
		# Match foot speed on both sides of the contact point.
		travel = -extent + _stride*(smoothstep(0.0,1.0,flight) - flight*(1.0-support))
	var swing := sin(PI*flight)
	var toe := swing*swing*(0.66-0.98*flight)*_weight
	var lift := swing*swing*(0.34-0.16*flight)*_weight
	lift *= [1.04,.88,.59,.72,.96,.82][_identity]
	lift *= 1.+.16*_start_weight-.23*strafe
	toe *= [1.,1.25,.57,.7,1.08,1.12][_identity]
	var width := lerpf([.153,.114,.116,.173,.160,.118][_identity]+.052*_guard,.055+.148*strafe,_weight)
	var reach := (0.15+0.05*_guard)*(1.0-gait_weight)
	var x := s*width + travel*_travel.x*gait_weight*lerpf(.63,.96,strafe) - hips.x
	if strafe>.15:
		# The trailing shoe stays on its own side when the stick reverses.
		x=s*maxf(-.058,x*s)
	var z := -s*reach + travel*_travel.z*gait_weight
	x+=s*skid*.09
	z+=s*skid*.13
	# Undo pelvis yaw in the IK target so planted shoes stay on their tracks.
	var local_foot:=Vector3(x,0.,z).rotated(Vector3.UP,-_hip_turn)
	x=local_foot.x
	z=local_foot.z
	var down := hips.y-0.006-0.145-lift
	if _dash>0.0:
		x = lerpf(x,s*0.15,_dash)
		z = lerpf(z,s*[.32,-.37,.13,.42,.38,-.28][_identity],_dash)
		down -= _dash*(0.06+0.05*s)
		toe += _dash*0.22
	var axis := sqrt(down*down+x*x)
	var length := clampf(sqrt(axis*axis+z*z),0.18,1.029)
	var hip_angle := -atan2(z,axis)-acos(clampf((length*length+0.513*0.513-0.516*0.516)/(1.026*length),-1,1))
	var knee := PI-acos(clampf((0.513*0.513+0.516*0.516-length*length)/(2*0.513*0.516),-1,1))
	var lifting := smoothstep(-4.0,4.0,_vertical_speed)
	hip_angle = lerpf(hip_angle, -0.59-0.28*lifting+s*(0.30+0.25*lifting),airborne)
	knee = lerpf(knee, 0.79+0.55*lifting+0.23*s,airborne)
	hip_angle+=airborne*[-.13,.29*s,.34,-.42*s,-.24*s,.22*s][_identity]
	knee+=airborne*[.13,-.19*s,-.34,.36*s,.26*s,-.14*s][_identity]
	var upper := Quaternion(Vector3.BACK,atan2(x,down))*Quaternion(Vector3.RIGHT,hip_angle)
	var lower := Quaternion(Vector3.RIGHT,knee)
	var shoe := Quaternion(Vector3.UP,s*(0.17-0.095*_weight))*Quaternion(Vector3.RIGHT,toe+airborne*0.36)
	rig.set_bone_pose_rotation(joints["Thigh"+side],upper)
	rig.set_bone_pose_rotation(joints["Calf"+side],lower)
	rig.set_bone_pose_rotation(joints["Foot"+side],(upper*lower).inverse()*shoe)


func gait(dt: float, distance: float, direction: Vector3, height: float, lift: float, guard: bool, dash: bool) -> void:
	rotation.y = lerp_angle(rotation.y,0.0,1.0-exp(-dt*33.0))
	var velocity:=direction/maxf(.0001,dt)
	var pace:=velocity.limit_length(6.)
	_brake=_brake.lerp((_lean-pace).limit_length(4.),1.-exp(-dt*19.))
	_lean=_lean.lerp(pace,1.-exp(-dt*14.))
	# Preserve volume around the foot pivot. Scale the rig and equipment together.
	var extend:=.085*smoothstep(3.,7.8,lift) - .088*_landing*(1.-smoothstep(0.,.3,height))
	if dash: extend=-.082
	_strain=lerpf(_strain,extend,1.-exp(-dt*(31. if absf(extend)>.04 else 16.)))
	var lateral:=1./sqrt(1.+_strain)
	scale=Vector3(lateral,1.+_strain,lateral)
	var target := clampf(distance/(maxf(dt,0.0001)*4.6),0.0,1.0)
	if dash:
		target = 0.0
	_start_weight=lerpf(_start_weight,clampf((target-_weight)*2.,0.,1.),1.-exp(-dt*21.))
	_weight = lerpf(_weight,target,1.0-exp(-dt*18.0))
	_guard = lerpf(_guard,float(guard),1.0-exp(-dt*23.0))
	_dash = lerpf(_dash,float(dash),1.0-exp(-dt*(29.0 if dash else 17.0)))
	_stride = lerpf(1.32,[1.91,1.72,2.46,2.31,2.24,1.86][_identity],_weight)
	if direction.length_squared()>0.0001:
		_travel = _travel.lerp(direction.normalized(),1.0-exp(-dt*21.0))
	strafe=lerpf(strafe,(1.-smoothstep(.28,.85,_travel.z))*target,1.-exp(-dt*22.))
	_vertical_speed = lift
	# Bend into the final part of the fall before transferring weight to the feet.
	var brace:=(1.-smoothstep(.015,.39,height))*smoothstep(.32,4.75,-lift)
	_landing=lerpf(_landing,brace,1.-exp(-dt*(46. if brace>_landing else 14.)))
	if not dash:
		_phase = fposmod(_phase + TAU*distance/_stride, TAU)
	pose(_phase,height)
	# Filter only locomotion, before layering attacks. Never delay a contact
	# by interpolating through the previous frame's attacking arm.
	var mix_pose:=1.-exp(-dt*(53. if _impact>.18 or dash else 39.))
	for i in _bones.size():
		var bone:=_bones[i]
		_motion[i]=_motion[i].slerp(rig.get_bone_pose_rotation(bone),mix_pose).normalized()
		rig.set_bone_pose_rotation(bone,_motion[i])
	_root_pose=_root_pose.lerp(rig.get_bone_pose_position(joints.Pelvis),mix_pose)
	rig.set_bone_pose_position(joints.Pelvis,_root_pose)
	if _release>0.0:
		_release = maxf(0.0,_release-dt/0.16)
		var mix := smoothstep(0,1,_release)
		for i in _last_pose.size():
			rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i).slerp(_last_pose[i],mix))
		rig.set_bone_pose_position(joints.Pelvis,rig.get_bone_pose_position(joints.Pelvis).lerp(_last_hips,mix))


func relax() -> void:
	_last_pose.resize(rig.get_bone_count())
	for i in rig.get_bone_count():
		_last_pose[i]=rig.get_bone_pose_rotation(i)
	_last_hips = rig.get_bone_pose_position(joints.Pelvis)
	_release = 1.0


func pose(phase: float, height: float) -> void:
	_charge = -1.0
	var rhythm: float = [2.32,2.18,2.41,2.64,2.52,2.24][_identity]
	var breath := sin(_clock*rhythm)
	var airborne := smoothstep(0.0,0.46,height)
	var step := cos(phase)*_weight
	var ground_bob := -cos(phase*2.0-2.0)*0.032*_weight
	var idle:=Curves.peak("idle")
	var run:=Curves.peak("start_run")
	var brake:=Curves.peak("stop_skid")
	var side_step:=Curves.peak("combat_strafe")
	var land:=Curves.peak("landing_squash")
	_hip_turn=deg_to_rad(run[Curves.YAW]*step+side_step[Curves.YAW]*strafe*_travel.x)
	rig.set_bone_pose_rotation(joints.Pelvis,Quaternion(Vector3.UP,_hip_turn))
	var stand:float=1.151 if showcase else [1.061,1.114,1.141,1.055,1.068,1.106][_identity]
	ground_bob*=[1.07,.68,.19,.41,.86,.56][_identity]
	if not showcase and _role=="hcmus":
		ground_bob+=_weight*(.057+.018*sin(phase))
	var sink := gather*.151+skid*.111+strafe*.054+_guard*0.089 + _dash*0.195 + _landing*0.084*(1.0-airborne)
	var hip_height := stand + ground_bob - 0.03*smoothstep(0.0,0.38,_weight) - sink
	hip_height+=breath*clampf(absf(idle[Curves.HEIGHT]),.005,.013)
	hip_height+=clampf(run[Curves.HEIGHT]*_start_weight+brake[Curves.HEIGHT]*skid+land[Curves.HEIGHT]*_landing,-.16,0.)*.31
	var shift := 0.017*sin(_clock*1.51) if showcase else 0.023*sin(_clock*3.32)+sin(phase)*0.024*_weight
	shift+=.009*_brake.x+.013*_weight*sin(phase-.3)
	hip_height-=.007*_brake.length()
	var hips := Vector3(shift,hip_height,0)+_knock*(_impact*.12)
	rig.set_bone_pose_position(joints.Pelvis,hips)
	var twist: float = [0.16,-0.12,0.12,-0.19,0.22,-0.14][_identity]+0.038*breath if showcase else 0.20-0.34*step
	var lean := 0.04 + .029*_brake.z + _weight*.102 + .024*_lean.z + _dash*.39 - _impact*(.34-.16*_knock.z) + _landing*0.09
	if not showcase:
		match _role:
			"hcmut":
				lean+=.16+.046*breath+.08*_guard+.13*_weight
				twist=-.36+.09*breath-.43*step+.32*_guard
			"ussh":
				lean+=.021-.16*_weight-.24*_dash+.026*breath
				twist=-.42+.096*breath+.17*step+.28*_guard+.8*_dash
			"hcmus":
				lean+=.021-.19*_weight-.49*_dash-.11*_guard
				twist=-.19+.046*breath-.095*step-.16*_guard+.44*_dash
			"uit":
				lean+=.21+.24*_weight+.11*_dash-.11*_guard
				twist=.54+.12*breath-.13*step-.57*_guard-.59*_dash
			"uth":
				lean+=.19+.20*_weight+.14*_dash+.06*_guard
				twist=.38+.09*breath-.32*step-.40*_guard-.48*_dash
			"uel":
				lean+=.04-.10*_weight-.18*_dash+.03*breath
				twist=-.34+.07*breath+.14*step+.24*_guard+.55*_dash
	if not showcase:
		var running:=smoothstep(.36,1.,_weight)*(1.-_dash)*(1.-_guard)
		lean=lerpf(lean,deg_to_rad(14.)+.027*breath,running*(1.-strafe))
		lean=lerpf(lean,.12+.038*breath,strafe*(1.-_dash))
		lean+=.26*gather-.15*skid*_travel.z
		lean+=deg_to_rad(land[Curves.PITCH]*_landing+brake[Curves.PITCH]*skid)*.36-.021*_brake.z
		twist+=.18*strafe*sin(phase)-_hip_turn*1.4
	_turn("Spine",lean,twist*0.56+_impact*0.28,0.028*breath-_drag*0.14-.032*_lean.x-.26*_knock.x*_impact)
	_turn("Chest",-deg_to_rad(idle[Curves.PITCH])*breath-.056*_landing,twist*0.44-.025*_brake.x,-0.028*step+.017*_brake.x)
	# Resist the first contact, then let the head follow the ribcage.
	var recoil_wave:=sin(_impact*PI)*minf(_knock.length(),1.2)
	var nod := -lean+.034+.019*breath-.25*recoil_wave+.085*_impact+.052*_landing
	var aim := -twist*.89-_hip_turn
	var tilt := .018*breath-.14*_knock.x*recoil_wave
	if showcase:
		var expression: float = [.035,.087,-.034,-.085,.042,.064][_identity]
		var posture: float = [-.043,.014,.031,-.028,-.032,.018][_identity]
		tilt += expression*(.49+.68*_attend)
		nod += posture-.073*_attend+.025*sin(_clock*1.4)
		aim -= .135+.059*sin(_clock*1.68)+.154*_attend
	else:
		tilt += .038 if _role in ["ussh","uel"] else -.019
	_turn("Neck",.32*_aim_angles.x,.32*_aim_angles.y)
	_turn("Head",nod+.68*_aim_angles.x,aim+.68*_aim_angles.y,tilt)
	_turn("Sash",0.1*breath+_weight*0.42,-twist,0.10*step)
	for i in 2:
		var s := 1.0 if i==1 else -1.0
		var side := "L" if i==1 else "R"
		_leg(side,s,phase,hips,airborne)
		if not showcase:
			Forms.stance(self,i==1,sin((_clock-.12)*rhythm),step,airborne)
			continue
		var swing:=0.
		var side_angle:=0.
		var elbow:=0.
		var fold:=0.
		swing = 0.16 + 0.033*breath
		side_angle = s*(0.13 + 0.022*breath)
		elbow = -0.38 if i==1 else -0.67
		if _role in ["uit","uth"] and i==0:
			swing = -0.48 if _role=="uit" else -0.36
			elbow = -1.87 if _role=="uit" else -1.55
			side_angle = -0.30 if _role=="uit" else -0.22
		if _role in ["hcmus","ussh","uel"] and i==1:
			swing = -0.17 if _role!="uel" else -0.24
			elbow = -1.85 if _role=="ussh" else (-1.62 if _role=="uel" else -1.52)
			fold = 0.31 if _role=="ussh" else (0.18 if _role=="uel" else -0.05)
		_turn("Arm"+side, swing+_impact*0.75, -s*(0.20+0.35*_guard), side_angle+_impact*s*0.42)
		_turn("Forearm"+side, elbow, fold, -s*0.045)
		var wrist := -0.24 if showcase and i==1 and _role in ["ussh","hcmus","uel"] else 0.06
		_turn("Hand"+side, wrist, -s*0.24)
	_apply_mocap_locomotion(phase, height, airborne)

func _apply_mocap_locomotion(phase: float, height: float, airborne: float) -> void:
	if mocap_ids.is_empty():
		return
	if showcase:
		Mocap.apply("idle", _clock, false, rig, mocap_ids, 0.42, 0.28, 0.16, 0.52, 0.0, false, false, 0.05, 0.44)
		return
	var ground_w := (1.0 - airborne) * (1.0 - _dash)
	var guard_w := _guard * ground_w
	var run_w := smoothstep(0.16, 0.76, _weight) * (1.0 - strafe * 0.72) * ground_w * (1.0 - _guard)
	var idle_w := (1.0 - smoothstep(0.05, 0.40, _weight)) * ground_w * (1.0 - _guard)
	var land_w := _landing * ground_w * (1.0 - _guard) * (1.0 - smoothstep(0.0, 0.25, height))
	if idle_w > 0.01:
		var mir := _identity in [1, 3, 5]
		Mocap.apply("combat_idle", _clock, false, rig, mocap_ids, idle_w * 0.62, idle_w * 0.42, idle_w * 0.16, idle_w * 0.74, 0.0, false, mir, 0.09, idle_w * 0.58)
	if run_w > 0.01:
		var u := fposmod(phase / TAU, 1.0)
		var sprint_f := smoothstep(0.42, 0.85, _weight)
		if sprint_f < 0.99:
			var jw := run_w * (1.0 - sprint_f)
			Mocap.apply("jog", u, true, rig, mocap_ids, jw * 0.82, jw * 0.65, jw * 0.50, jw * 0.86, 0.0, false, false, 0.02, jw * 0.75)
		if sprint_f > 0.01:
			var rw := run_w * sprint_f
			Mocap.apply("run", u, true, rig, mocap_ids, rw * 0.86, rw * 0.70, rw * 0.56, rw * 0.90, 0.0, false, false, 0.0, rw * 0.80)
	if guard_w > 0.01:
		Mocap.apply("guard", 0.86, true, rig, mocap_ids, guard_w * 0.78, guard_w * 0.52, guard_w * 0.42, guard_w * 0.82, 0.0, false, false, 0.0, guard_w * 0.76)
	if airborne > 0.02:
		Mocap.apply("jump_air", _clock, false, rig, mocap_ids, airborne * 0.72, airborne * 0.30, airborne * 0.44, airborne * 0.78, 0.0, false, false, 0.0, airborne * 0.68)
	if land_w > 0.02:
		var lu := clampf(1.0 - _landing, 0.0, 0.65)
		Mocap.apply("jump_land", lu, true, rig, mocap_ids, land_w * 0.72, land_w * 0.68, land_w * 0.30, land_w * 0.82, 0.0, false, false, 0.04, land_w * 0.65)

func strike(t: float, heavy: bool, left: bool, special: bool, peak: float) -> void:
	perform(4 if special else (3 if heavy else (0 if left else 1)),t,peak)

func technique(t: float) -> void:
	perform(5,t,.36)

func origin_for(move: int) -> Vector3:
	if _role=="ussh" and move==1:
		return rig.global_transform*(rig.get_bone_global_pose(joints.FootR)*Vector3(0,-.04,.16))
	if move==4 or (_role in ["ussh","hcmus","uel"] and move==2):
		return hand(false).lerp(hand(true),.5)
	if _role=="uth":
		return hand(move==0)
	if _role=="uel":
		return hand(move==0 or move==5)
	return hand(move==0 if _role=="hcmut" else (_role!="uit" or move==1))

func perform(move: int,t: float,peak: float,duration:=.55) -> void:
	Forms.attack(self,move,t,peak,duration)

func status(side)->void:
	_rival=side.rival
	for trail in ribbons:
		if side.director.locked() or side.director.over: trail.clear()
		else: trail.update(self,side,side.director._step)
	heat=side.marks if _identity in [0,4,5] else 0.
	var rage_full:bool = side.rage >= 100.0 and not side.submitted and side.hp > 0
	var phantom_on:bool = side._phantom_counter > 0.0 and side.hp > 0
	var want_aura:float = 1.35 if side.deadline else (1.18 if phantom_on else (0.95 if rage_full else 0.0))
	if absf(_aura_level - want_aura) > 0.01:
		_aura_level = want_aura
		for surface in surfaces:
			surface.set_shader_parameter("aura", _aura_level)
	if rush!=side.deadline:
		rush=side.deadline
		for surface in surfaces:
			surface.set_shader_parameter("rush",rush)
	if _identity==2:
		relics.paint.set_shader_parameter("rainbow",side.spectrum)
	var ink:bool=side.foe.profile.id=="ussh"
	var count:int=side.foe.marks if ink or side.foe.profile.id=="uit" else 0
	if status_nodes.is_empty():
		for j in 4:
			var part:=MeshInstance3D.new()
			var sheet:=QuadMesh.new()
			sheet.size=Vector2(.34,.34) if j<3 else Vector2(2.2,2.92)
			part.mesh=sheet
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var paint:=ShaderMaterial.new()
			paint.shader=preload("res://scenes/arena/sigil.gdshader")
			paint.set_shader_parameter("tint",side.profile.color)
			part.material_override=paint
			add_child(part)
			status_nodes.append(part)
	for j in status_nodes.size():
		var part:=status_nodes[j]
		part.visible=(rush or rage_full) if j==3 else j<count
		if not part.visible: continue
		var a:=j*TAU/3.+_clock*2.37
		part.position=Vector3(0,1.24,0) if j==3 else Vector3(.67*sin(a),1.18+.31*cos(a*2.2),.67*cos(a))
		part.material_override.set_shader_parameter("mode",(2 if rush else 3) if j==3 else (0 if ink else 1))
		part.material_override.set_shader_parameter("clock",_clock)

func reflect_hit(point:Vector3,tint:Color)->void:
	_face.set_shader_parameter("impact_light",Vector3(tint.r,tint.g,tint.b))
	for mat in surfaces:
		if mat.shader==SURFACE:
			mat.set_shader_parameter("strike_pos",point)
			mat.set_shader_parameter("strike_rgb",Vector3(tint.r,tint.g,tint.b))
