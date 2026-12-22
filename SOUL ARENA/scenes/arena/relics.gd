extends Node3D

# Each guard and hand prop is allocated once with the costume. The three
# UIT echoes share the imported mesh and hold snapshots of the real rig.
var shield: MeshInstance3D
var guard_paint:=ShaderMaterial.new()
var paint:=ShaderMaterial.new()
var props:Array[MeshInstance3D]=[]
var ghosts:Array[Skeleton3D]=[]
var ghost_paint:Array[ShaderMaterial]=[]
var age:=PackedFloat32Array()
var _next:=0
var _school:=0
var _dash:=false
var _split:=0.
var _ghost_clock:=0.
var _wire:=false
var _glitch:=0.

func setup(style:int) -> void:
	_school=style
	guard_paint.shader=preload("res://scenes/arena/shield.gdshader")
	guard_paint.set_shader_parameter("style",style)
	var panel:=QuadMesh.new()
	panel.size=Vector2(2.34,2.34)
	shield=_part(panel,guard_paint)
	shield.position=Vector3(0,1.28,.95)
	shield.visible=false
	paint.shader=preload("res://scenes/arena/relic.gdshader")
	paint.set_shader_parameter("style",style)
	if style==0:
		return
	if style==4:
		props.append(_part(_compass_ring(),paint))
		props.append(_part(_anchor_hook(),paint))
		return
	if style==5:
		props.append(_part(_justice_scales(),paint))
		props.append(_part(_judicial_gavel(),paint))
		return
	var model:=_geometry(style)
	for j in (2 if style==3 else 1):
		props.append(_part(model,paint))

func _part(model:Mesh,mat:Material)->MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.mesh=model
	piece.material_override=mat
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	return piece

func _vertex(mesh:ImmediateMesh,p:Vector3,normal:Vector3,uv:Vector2,tint:Color)->void:
	mesh.surface_set_color(tint)
	mesh.surface_set_uv(uv)
	mesh.surface_set_normal(normal)
	mesh.surface_add_vertex(p)

func _geometry(style:int)->ImmediateMesh:
	var model:=ImmediateMesh.new()
	if style==1:
		model.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 53:
			var u:=i/52.
			var a:=u*TAU*1.32
			var c:=Vector3(.148*cos(a),u*.28-.127,.148*sin(a))
			for sign_side in [-1.,1.]:
				_vertex(model,c+Vector3.UP*sign_side*.022*sin(u*PI),Vector3.UP,Vector2(u,.5+.5*sign_side),Color.WHITE)
	else:
		model.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		var n:=5 if style==2 else 4
		for i in n:
			var a:=TAU*i/n
			var b:=TAU*(i+1)/n
			var p:=Vector3(.108*cos(a),0.,.108*sin(a))
			var q:=Vector3(.108*cos(b),0.,.108*sin(b))
			if style==3:
				p*=Vector3(.51,.0,.21)
				q*=Vector3(.51,.0,.21)
			for sign_side in [-1.,1.]:
				var tip:Vector3=Vector3.UP*sign_side*.136 if style==2 else Vector3.UP*(.09 if sign_side>0 else -.64)
				var normal:Vector3=(p-tip).cross(q-tip).normalized()
				var tint:=Color.from_hsv(fposmod(.14*i+.5+.17*sign_side,1.),.76,1.)
				_vertex(model,p,normal,Vector2(.0,.0),tint)
				_vertex(model,q,normal,Vector2(.0,1.),tint)
				_vertex(model,tip,normal,Vector2(1.,1.),Color.WHITE)
	model.surface_end()
	return model

func _tri_box(model:ImmediateMesh, center:Vector3, half:Vector3, tint:Color, uv_x:=0.5)->void:
	var c := [
		center+Vector3(-half.x,-half.y,-half.z), center+Vector3( half.x,-half.y,-half.z),
		center+Vector3( half.x, half.y,-half.z), center+Vector3(-half.x, half.y,-half.z),
		center+Vector3(-half.x,-half.y, half.z), center+Vector3( half.x,-half.y, half.z),
		center+Vector3( half.x, half.y, half.z), center+Vector3(-half.x, half.y, half.z),
	]
	var quads := [[0,1,2,3],[5,4,7,6],[4,0,3,7],[1,5,6,2],[3,2,6,7],[4,5,1,0]]
	for q in quads:
		var n:Vector3 = (c[q[1]]-c[q[0]]).cross(c[q[2]]-c[q[0]]).normalized()
		for tri in [[q[0],q[1],q[2]],[q[0],q[2],q[3]]]:
			for idx in tri:
				_vertex(model,c[idx],n,Vector2(uv_x,0.7),tint)

func _compass_ring()->ImmediateMesh:
	var model:=ImmediateMesh.new()
	model.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var teal:=Color("00f0b5")
	var ora:=Color("ff8432")
	var segs:=24
	for i in segs:
		var a:=TAU*i/segs
		var b:=TAU*(i+1)/segs
		var col:=ora if i%6==0 else teal
		var r0:=0.135
		var r1:=0.168
		var p0:=Vector3(cos(a)*r0,0.0,sin(a)*r0)
		var p1:=Vector3(cos(a)*r1,0.0,sin(a)*r1)
		var q0:=Vector3(cos(b)*r0,0.0,sin(b)*r0)
		var q1:=Vector3(cos(b)*r1,0.0,sin(b)*r1)
		_vertex(model,p0,Vector3.UP,Vector2(float(i)/segs,0.2),col)
		_vertex(model,p1,Vector3.UP,Vector2(float(i)/segs,0.9),col)
		_vertex(model,q1,Vector3.UP,Vector2(float(i+1)/segs,0.9),col)
		_vertex(model,p0,Vector3.UP,Vector2(float(i)/segs,0.2),col)
		_vertex(model,q1,Vector3.UP,Vector2(float(i+1)/segs,0.9),col)
		_vertex(model,q0,Vector3.UP,Vector2(float(i+1)/segs,0.2),col)
	# 4 cardinal compass needles
	for k in 4:
		var ang:=k*PI*0.5
		var dir:=Vector3(cos(ang),0.0,sin(ang))
		var side:=Vector3(-sin(ang),0.0,cos(ang))
		var col:=ora if k==0 else teal
		_vertex(model,dir*0.23,Vector3.UP,Vector2(0.8,1.0),col)
		_vertex(model,dir*0.14+side*0.025,Vector3.UP,Vector2(0.2,0.4),col)
		_vertex(model,dir*0.14-side*0.025,Vector3.UP,Vector2(0.2,0.4),col)
	model.surface_end()
	return model

func _anchor_hook()->ImmediateMesh:
	var model:=ImmediateMesh.new()
	model.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var teal:=Color("00f0b5")
	var ora:=Color("ff8432")
	# Central anchor shaft + crossbar + twin curved cargo flukes
	_tri_box(model,Vector3(0,-0.26,0),Vector3(0.022,0.28,0.022),teal,0.3)
	_tri_box(model,Vector3(0,-0.06,0),Vector3(0.13,0.022,0.022),ora,0.8)
	for s: float in [-1.0,1.0]:
		_tri_box(model,Vector3(s*0.085,-0.51,0),Vector3(0.085,0.026,0.022),teal,0.6)
		_tri_box(model,Vector3(s*0.165,-0.44,0),Vector3(0.026,0.09,0.022),ora,0.9)
		# Sharp fluke tip
		var base:=Vector3(s*0.165,-0.35,0)
		_vertex(model,base+Vector3(-s*0.04,0,0),Vector3.BACK,Vector2(0.5,0.5),ora)
		_vertex(model,base+Vector3(s*0.04,0,0),Vector3.BACK,Vector2(0.5,0.5),ora)
		_vertex(model,base+Vector3(s*0.01,0.085,0),Vector3.BACK,Vector2(1.0,1.0),Color.WHITE)
	model.surface_end()
	return model

func _justice_scales()->ImmediateMesh:
	var model:=ImmediateMesh.new()
	model.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var gld:=Color("ffbe45")
	var blu:=Color("3b88ff")
	# Central balance pillar & base
	_tri_box(model,Vector3(0,0.02,0),Vector3(0.015,0.16,0.015),gld,0.5)
	_tri_box(model,Vector3(0,-0.14,0),Vector3(0.072,0.016,0.045),blu,0.2)
	# Horizontal balance beam
	_tri_box(model,Vector3(0,0.16,0),Vector3(0.21,0.015,0.015),gld,0.9)
	# Dual suspended scale pans
	for s: float in [-1.0,1.0]:
		var px: float = s*0.195
		_tri_box(model,Vector3(px,0.08,0),Vector3(0.006,0.085,0.006),gld,0.6)
		_tri_box(model,Vector3(px,-0.005,0),Vector3(0.072,0.014,0.072),gld,0.85)
		_tri_box(model,Vector3(px,-0.020,0),Vector3(0.052,0.012,0.052),blu,0.3)
	model.surface_end()
	return model

func _judicial_gavel()->ImmediateMesh:
	var model:=ImmediateMesh.new()
	model.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var gld:=Color("ffbe45")
	var blu:=Color("2e6ee6")
	# Baton shaft + heavy horizontal judicial gavel head with gold endcaps
	_tri_box(model,Vector3(0,-0.25,0),Vector3(0.018,0.25,0.018),blu,0.3)
	_tri_box(model,Vector3(0,-0.50,0),Vector3(0.14,0.052,0.052),blu,0.5)
	for s: float in [-1.0,1.0]:
		_tri_box(model,Vector3(s*0.135,-0.50,0),Vector3(0.022,0.062,0.062),gld,0.95)
	model.surface_end()
	return model

func blade_frame(av,left:bool)->Transform3D:
	var palm:Transform3D=av.rig.get_bone_global_pose(av.joints.HandL if left else av.joints.HandR)
	return palm*Transform3D(Basis(Vector3.FORWARD,.34 if left else -.34),Vector3(0,-.147,0))

func warm(av)->void:
	var src:Skeleton3D=av.rig
	while ghosts.size()<(3 if _school==3 else 2):
		var rig:=Skeleton3D.new()
		for i in src.get_bone_count():
			rig.add_bone(src.get_bone_name(i))
			rig.set_bone_parent(i,src.get_bone_parent(i))
			rig.set_bone_rest(i,src.get_bone_rest(i))
		add_child(rig)
		rig.top_level=true
		var ghost:=MeshInstance3D.new()
		var suit:=src.get_node("Costume") as MeshInstance3D
		ghost.mesh=suit.mesh
		ghost.lod_bias=.18
		ghost.skin=suit.skin
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://scenes/arena/echo_skin.gdshader")
		mat.set_shader_parameter("tint",[Color("51ddff"),Color("ff7143"),Color("78ffeb"),Color("bb67ff"),Color("00f0b5"),Color("4a94ff")][_school])
		ghost.material_override=mat
		ghost.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.extra_cull_margin=1.3
		rig.add_child(ghost)
		ghost.skeleton=NodePath("..")
		ghosts.append(rig)
		ghost_paint.append(mat)
		age.append(1.)
		rig.visible=false

func _snapshot(av)->void:
	warm(av)
	var src:Skeleton3D=av.rig
	var dest:=ghosts[_next]
	dest.visible=true
	dest.global_transform=src.global_transform
	dest.reset_physics_interpolation()
	for j in src.get_bone_count():
		dest.set_bone_pose(j,src.get_bone_pose(j))
	ghost_paint[_next].set_shader_parameter("wire",_wire)
	age[_next]=.0
	_next=(_next+1)%ghosts.size()

func split(wire:bool)->void:
	_split=.164
	_ghost_clock=.0
	_wire=wire

func reset(av)->void:
	_dash=false
	_split=0.
	_glitch=0.
	av._model.visible=true
	av._model.position.x=0.
	for i in ghosts.size():
		age[i]=1.
		ghosts[i].visible=false

func sync(av,dt:float)->void:
	var t:float=av._clock
	var active:bool=not av.showcase
	var defensive:bool=active and av._guard>.16
	shield.visible=defensive
	if defensive:
		var lens:=get_viewport().get_camera_3d()
		var angle:=0.
		if lens:
			var eye:=to_local(lens.global_position)
			angle=atan2(eye.x,eye.z)
			angle=wrapf(angle+PI*.5,0.,PI)-PI*.5
		shield.rotation.y=angle*.54
		shield.scale=Vector3.ONE*lerpf(.5,1.,av._guard)
		guard_paint.set_shader_parameter("time",t)
		guard_paint.set_shader_parameter("force",av._impact*2.6)
	if _glitch>0.:
		_glitch=maxf(0.,_glitch-dt)
		av._model.position.x=.49*_glitch*sin(_glitch*195.)
	if _split>0.:
		_ghost_clock-=dt
		if _ghost_clock<=0.:
			_snapshot(av)
			_ghost_clock+=.061
		_split-=dt
	for i in ghosts.size():
		if not ghosts[i].visible: continue
		age[i]+=dt
		ghost_paint[i].set_shader_parameter("age",age[i])
		ghost_paint[i].set_shader_parameter("opacity",.64*(1.-smoothstep(0.,.32,age[i])))
		ghosts[i].visible=age[i]<.32
	if _school==0:
		return
	paint.set_shader_parameter("time",t)
	var dash:bool=active and av.get_parent().dodge_time>0.
	if _school==2:
		av._model.visible=not (dash and av.get_parent().dodge_time<.18 and av.get_parent().dodge_time>.047)
	for i in props.size():
		var p:=props[i]
		p.visible=active and not defensive
		if not p.visible: continue
		var hand:Transform3D=av.rig.get_bone_global_pose(av.joints.HandL if i==0 else av.joints.HandR)
		if _school==1:
			p.transform=hand*Transform3D(Basis(Vector3.UP,t*2.78),Vector3(0,.075,0))
		elif _school==2:
			p.position=hand*Vector3(0,-.143,0)+Vector3(.045,.195+.045*sin(t*3.3),.018)
			p.rotation=Vector3(.36*sin(t*2.),t*2.74,.34)
			# A brief particle-only interval, with unchanged world hit tests.
			p.visible=av._model.visible
		elif _school==4:
			if i==0:
				p.transform=hand*Transform3D(Basis(Vector3.UP,t*3.4),Vector3(0,.05,0))
			else:
				p.transform=blade_frame(av,false)
		elif _school==5:
			if i==0:
				p.position=hand*Vector3(0,-.08,0)+Vector3(.06,.24+.035*sin(t*2.6),.04)
				p.rotation=Vector3(0.0,t*1.15,0.14*sin(t*2.4))
			else:
				p.transform=blade_frame(av,false)
		else:
			p.transform=blade_frame(av,i==0)
	if _school in [3,4]:
		if dash and not _dash: split(false)
	_dash=dash

