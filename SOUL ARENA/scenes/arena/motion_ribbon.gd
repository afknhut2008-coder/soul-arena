extends MeshInstance3D
# Fixed topology. The vertex shader expands a sliding window of 60 Hz joint
# positions in view space, including subsegments on tight curved swings.
const COUNT:=12
const LIFE:=.22
var history:=PackedVector3Array()
var material:=ShaderMaterial.new()
var count:=0
var fade:=0.
var recording:=false
var _school:=0
var _left:=false

func setup(left:bool)->void:
	_left=left
	history.resize(COUNT)
	var strip:=ImmediateMesh.new()
	strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for n in (COUNT-1)*3+1:
		for edge in [-1.,1.]:
			strip.surface_set_uv(Vector2(n/3.,edge))
			strip.surface_add_vertex(Vector3(n*.01,edge*.1,0.))
	strip.surface_end()
	mesh=strip
	custom_aabb=AABB(Vector3(-11,-3,-11),Vector3(22,12,22))
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material.shader=preload("res://scenes/arena/motion_ribbon.gdshader")
	material_override=material
	top_level=true
	global_transform=Transform3D.IDENTITY
	clear()

func style(id:int)->void:
	_school=id
	material.set_shader_parameter("school",id)
	material.set_shader_parameter("tint",[Color("1fbaff"),Color("ff571d"),Color("35ffc9"),Color("aa4bff"),Color("00e8b2"),Color("3b82ff")][id])

func clear()->void:
	visible=false
	count=0
	fade=0.
	recording=false

func point(av,move:int)->Vector3:
	if _school==1 and move==1:
		return av.origin_for(1)
	if _school==3 or ((_school==4 or _school==5) and not _left):
		return av.rig.global_transform*(av.relics.blade_frame(av,_left)*Vector3(0,-.56,0))
	if _school==2 and _left:
		var palm:Transform3D=av.rig.get_bone_global_pose(av.joints.HandL)
		return av.rig.global_transform*(palm*Vector3(0,-.143,0)+Vector3(.045,.195+.045*sin(av._clock*3.3),.018))
	return av.hand(_left)

func update(av,side,dt:float)->void:
	var move:int=side.move_id
	var relative:float=side._elapsed-side._duration*side._peak
	var active:bool=side._kind>=0 and relative>-.155 and relative<.128
	var paired:bool=move==4 or (move==2 and _school in [1,2,5]) or (_school in [3,4] and move>=2)
	var lead:bool=move==0 if _school in [0,4,5] else (_school!=3 or move==1)
	var writing:bool=active and (paired or lead==_left)
	# On hitstop the wrist may remain at a single sample for multiple
	# ticks. Never stack luminous triangles there. After the uppercut,
	# the contact arc carries the motion instead of another additive strip.
	if _school==0 and move==3 and side._struck:
		clear()
		return
	if writing and dt>0.:
		var p:=point(av,move)
		if recording and history[0].distance_squared_to(p)<.000025: return
		if not recording or history[0].distance_squared_to(p)>5.76:
			count=0
			history.fill(p)
		for i in range(mini(count,COUNT-1),0,-1):
			history[i]=history[i-1]
		history[0]=p
		count=mini(COUNT,count+1)
		fade=LIFE
		material.set_shader_parameter("points",history)
		material.set_shader_parameter("last",count-1)
		var boosted: bool = side.deadline or side._phantom_counter > 0.0
		var w_span := (.185 if move < 2 else .295) * (1.22 if boosted else 1.0)
		material.set_shader_parameter("span", w_span)
		visible=count>=2
	elif fade>0.:
		fade=maxf(0.,fade-dt)
		if fade<=0.: clear()
	if visible: material.set_shader_parameter("life",fade/LIFE)
	recording=writing
