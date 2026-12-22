extends Camera3D

const Burst=preload("res://scenes/arena/final_fx.gd")
const ArtPack=preload("res://data/art_pack.gd")
var fx:Burst
var bursts:Dictionary={}
var intensity:=0.
var color:=Color.WHITE
var grade:=ShaderMaterial.new()
var overlay:=CanvasLayer.new()
var caption:=Label.new()
var school:=Label.new()
var cutin_wrap:=Control.new()
var cutin_bg:=ColorRect.new()
var cutin_tex:=TextureRect.new()
var cutin_mat:=ShaderMaterial.new()
var cutin_top:=ColorRect.new()
var cutin_bot:=ColorRect.new()
var _has_cutin:=false
# Normalized vertical midpoint between both irises in each 21:9 illustration.
const EYE_LINE := {"hcmut":0.49, "ussh":0.535, "hcmus":0.516, "uit":0.526, "uth":0.56, "uel":0.536}
var base:=Transform3D.IDENTITY
var subject
var direction:=1.
var echo_index:=-1
var active:=false
var old_offset:=Vector3.ZERO

func _ready()->void:
	near=.04
	visible=false
	overlay.layer=20
	add_child(overlay)
	var screen:=ColorRect.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	grade.shader=preload("res://scenes/arena/film_grade.gdshader")
	screen.material=grade
	overlay.add_child(screen)
	for l in [school,caption]:
		overlay.add_child(l)
		l.mouse_filter=Control.MOUSE_FILTER_IGNORE
		l.add_theme_font_size_override("font_size",17 if l==school else 30)
		l.add_theme_color_override("font_outline_color",Color("070e22"))
		l.add_theme_constant_override("outline_size",5)
	cutin_wrap.mouse_filter=Control.MOUSE_FILTER_IGNORE
	cutin_wrap.clip_contents=true
	cutin_wrap.visible=false
	overlay.add_child(cutin_wrap)
	cutin_bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	cutin_bg.visible=false
	cutin_wrap.add_child(cutin_bg)
	cutin_tex.mouse_filter=Control.MOUSE_FILTER_IGNORE
	cutin_tex.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	cutin_tex.stretch_mode=TextureRect.STRETCH_SCALE
	cutin_mat.shader=preload("res://scenes/arena/cutin_mask.gdshader")
	cutin_tex.material=cutin_mat
	cutin_wrap.add_child(cutin_tex)
	for bar in [cutin_top,cutin_bot]:
		bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
		bar.visible=false
		cutin_wrap.add_child(bar)
	overlay.visible=false

func prepare(who)->Burst:
	var role:int=who.player.avatar._identity
	if not bursts.has(role):
		var batch:=Burst.new()
		get_parent().add_child(batch)
		bursts[role]=batch
	return bursts[role]

func finish(normal:Camera3D)->void:
	if not active: return
	active=false
	visible=false
	overlay.visible=false
	cutin_wrap.visible=false
	_has_cutin=false
	intensity=0.
	if is_instance_valid(subject):
		subject.position=old_offset
		subject.charge_expression(-1.)
		subject._voice=0.
	if is_instance_valid(fx):
		fx.visible=false
	fx=null
	normal.make_current()
	normal.reset_physics_interpolation()

func compose(d,normal:Camera3D)->void:
	var who=d.caster
	var avatar=who.player.avatar
	var role:int=avatar._identity
	var t:float=d.film_phase()
	var clock:float=d.film_time
	var extent:=get_viewport().get_visible_rect().size
	var tint:Color=[Color("51daff"),Color("ff8239"),Color("48efce"),Color("bd76ff"),Color("00e8b2"),Color("3b82ff")][role]
	color=tint
	if not active:
		active=true
		visible=true
		make_current()
		subject=avatar
		base=who.player.global_transform
		old_offset=avatar.position
		avatar._settle=0.
		avatar._release=0.
		avatar.rotation.y=0.
		avatar._guard=0.
		avatar._dash=0.
		avatar._weight=0.
		direction=1. if (base.affine_inverse()*normal.global_position).x>=0. else -1.
		echo_index=-1
		overlay.visible=true
		grade.set_shader_parameter("school",role)
		grade.set_shader_parameter("accent",tint)
		caption.text=who.FINALS[who.profile.id].to_upper()
		school.text=who.profile.school+"   /   ĐỒ ÁN TỐT NGHIỆP"
		school.modulate=tint
		var ctex:Texture2D=ArtPack.cutin(who.profile.id)
		_has_cutin=ctex!=null
		if _has_cutin:
			cutin_tex.texture=ctex
			cutin_bg.color=Color(tint.r*.14,tint.g*.14,tint.b*.22,.92)
			cutin_top.color=tint.lerp(Color.WHITE,.32)
			cutin_bot.color=tint
		cutin_wrap.visible=false
		fx=prepare(who)
		fx.visible=true
		fx.start(who,d.strike_point,base*Vector3(direction*5.,2.32,1.44))
	var gap:float=(base.affine_inverse()*d.strike_point).z
	var end:=smoothstep(d.FILM-d.RETURN_TIME,d.FILM,clock)
	var flash:=exp(-pow((clock-d.DETONATE)*23.,2.))
	intensity=smoothstep(.0,.14,t)*(1.-end)
	grade.set_shader_parameter("phase",t)
	grade.set_shader_parameter("aspect",extent.aspect())
	var u:=smoothstep(0.,d.CLOSE_END,clock)
	school.position=Vector2(38-42*(1.-u),extent.y-137.)
	caption.position=Vector2(36-60*(1.-u),extent.y-114.)
	school.modulate.a=intensity
	caption.modulate.a=intensity
	if _has_cutin and clock<d.CLOSE_END+.14:
		cutin_wrap.visible=true
		var bh:float=extent.y*.295
		var enter:float=smoothstep(0.,.10,clock)
		var exit_t:float=smoothstep(d.CLOSE_END-.05,d.CLOSE_END+.14,clock)
		var dx:float=(1.-enter)*(-extent.x*.65)+exit_t*(extent.x*.72)
		cutin_wrap.position=Vector2(dx,extent.y*.022)
		cutin_wrap.size=Vector2(extent.x,bh)
		var ratio := cutin_tex.texture.get_size().aspect()
		var th := maxf(bh, extent.x/ratio)
		var focus_y:float=EYE_LINE.get(who.profile.id,.5) if ratio>1. else .25
		cutin_tex.size=Vector2(extent.x,th)
		var ty := clampf(bh*.48-th*focus_y,bh-th,0.)
		cutin_tex.position=Vector2(0.,ty)
		cutin_mat.set_shader_parameter("crop_v",Vector2(-ty/maxf(1.,th),(-ty+bh)/maxf(1.,th)))
		cutin_mat.set_shader_parameter("accent",tint)
		cutin_mat.set_shader_parameter("clock",clock)
		cutin_mat.set_shader_parameter("alpha_mul",enter*(1.-exit_t))
		cutin_wrap.modulate.a=1.0
	else:
		cutin_wrap.visible=false
	_pose(avatar,role,t,gap)
	h_offset=0.
	v_offset=0.
	if clock<d.CLOSE_END:
		# Low portrait dolly positioned cleanly below the slanted 2D Cut-In blade
		# so both the 2D anime eyes AND the 3D character's visor/face shine together.
		cull_mask=2 if who.human else 4
		var head:Transform3D=avatar.rig.global_transform*avatar.rig.get_bone_global_pose(avatar.joints.Head)
		var target:=head.origin+head.basis*Vector3(0,.135,.095)
		var offset:=Vector3(direction*(.44-.34*u),-.075+.042*u,1.64-.42*u)
		global_position=target+head.basis*offset
		look_at(target)
		fov=lerpf(37.,34.,u)
		rotate_object_local(Vector3.BACK,direction*deg_to_rad(3.6-2.4*u))
	else:
		cull_mask=1
		# Three-quarter travel. Keep the same camera side as the live
		# view. Each school draws its own arc through the strike point.
		var v:=smoothstep(d.CLOSE_END,d.DETONATE,clock)
		var opening:=1.-smoothstep(.0,.76,v)
		var spread:=smoothstep(d.DETONATE-.058,d.DETONATE+.056,clock)
		var radius:float=[4.50,5.63,5.25,5.14,4.95,5.38][role]+maxf(0.,gap-2.25)*.70
		var spin:float=[.68,-.74,.91,-1.04,.84,-.66][role]
		var angle:=direction*(1.49+spin*(v-.52)+.13*spread)
		var aim:=Vector3(0,1.32,gap*lerpf(.28,.61,v))
		var lift:float=lerpf([-.41,2.84,1.83,.79,1.45,2.25][role],[.66,.46,.13,-.27,.38,.52][role],v)
		if role==1:
			aim.y+=1.53*opening
			radius+=opening*3.62
			lift+=opening*.68
		if role==2: aim.z+=.055*gap*v
		if role==3:
			aim.x=.38*sin(v*TAU)*direction
			aim.y+=.47*sin(v*PI)
			radius+=.81*sin(v*PI)
		radius+=spread*(1.17+gap*.073)
		lift+=spread*.62
		var eye:=aim+Vector3(sin(angle)*radius,lift,cos(angle)*radius)
		global_position=base*eye
		global_position.y=maxf(.87,global_position.y)
		look_at(base*aim)
		rotate_object_local(Vector3.BACK,deg_to_rad(lerpf(3.7*sin(v*PI+role),4.5,spread))*direction)
		fov=42.+2.1*v+spread*4.5+flash*2.
		# Last 350 ms follow the live spring, so moving victims cannot
		# produce a discontinuity when the gameplay camera takes over.
		global_transform=global_transform.interpolate_with(normal.global_transform,end)
		fov=lerpf(fov,normal.fov,end)
		var tail:=maxf(0.,clock-d.DETONATE)
		var impulse:=exp(-tail*15.)*(1.-end) if clock>=d.DETONATE else 0.
		h_offset=direction*.106*impulse*sin(tail*61.)
		v_offset=.058*impulse*sin(tail*45.)
	fx.visible=clock>=d.CLOSE_END
	fx.animate(t)

func _pose(av,role:int,t:float,gap:float)->void:
	av.position=Vector3.ZERO
	av.pose(0.,0.)
	var phase:=smoothstep(.14,.965,t)
	match role:
		0:
			av.perform(2,phase,.54)
			var extend:=smoothstep(.43,.58,t)*(1.-smoothstep(.79,.96,t))
			av._blend=1.-smoothstep(.77,1.,t)
			var guard:=smoothstep(.276,.425,t)
			av._turn("ArmL",lerpf(-.17,-1.03-extend*.39,guard),-.12,lerpf(.51,.18,guard))
			av._turn("ForearmL",lerpf(-1.52,-1.82+extend*1.61,guard))
			av.position.z=.4*extend
		1:
			av.perform(4,phase,.62)
			var drop:=smoothstep(.48,.70,t)
			av._blend=1.-smoothstep(.76,.98,t)
			av._turn("ArmR",-2.91+drop*2.54,.22,-.53)
			av._turn("ForearmR",-.31+.19*drop)
			av.position.y=sin(PI*smoothstep(.23,.70,t))*.33
		2:
			av.perform(5,phase,.59)
			var open:=smoothstep(.56,.725,t)
			av._blend=1.-smoothstep(.78,.97,t)
			for s in [-1.,1.]:
				var part: String="L" if s>0 else "R"
				av._turn("Arm"+part,-1.39-.46*(1.-open),0.,s*(.30+open*1.24))
				av._turn("Forearm"+part,-.62+.51*open)
			av.position.y=.49*sin(phase*PI)
		3:
			var f:=clampf((t-.29)/.46,0.,1.)
			var beat:=mini(3,int(f*4.))
			av.perform([0,1,0,2][beat],f*4.-beat,.42)
			var swing:=sin(f*PI)
			av.position=Vector3(sin(f*TAU*2.)*1.16*direction,.64*swing,(gap+1.04)*pow(sin(f*TAU),2.))
			if t>.29 and beat!=echo_index:
				echo_index=beat
				av.relics.split(beat%2==0)
		4:
			# UTH: Maritime Express Dash & Aerial Container-Anchor Drop!
			av.perform(3,phase,.58)
			var drop:=smoothstep(.46,.72,t)
			av._blend=1.-smoothstep(.76,.98,t)
			av._turn("ArmR",-2.75+drop*2.38,.18,-.42)
			av._turn("ForearmR",-.28+.18*drop)
			av.position=Vector3(0.,.52*sin(PI*smoothstep(.16,.70,t)),.55*smoothstep(.25,.70,t))
			if t>.32 and echo_index<0:
				echo_index=0
				av.relics.split(false)
		5:
			# UEL: Sovereign Judicial Gavel Verdict — lifts Scales high then slams Gavel!
			av.perform(3,phase,.62)
			var slam:=smoothstep(.48,.71,t)
			av._blend=1.-smoothstep(.76,.98,t)
			av._turn("ArmL",-1.32,-.16,.58)
			av._turn("ForearmL",-.78)
			av._turn("ArmR",-2.92+slam*2.55,.20,-.38)
			av._turn("ForearmR",-.24+.14*slam)
			av.position.y=.38*sin(PI*smoothstep(.20,.68,t))
	av._blend=1.
	av._flare=maxf(av._flare,.53+sin(PI*t)*.38)
	av._voice=smoothstep(.074,.21,t)*(1.-smoothstep(.65,.89,t))
	av.charge_expression(.48+.52*smoothstep(0.,.242,t) if t<.275 else 1.-smoothstep(.275,.48,t))
	if t>=.48: av.charge_expression(-1.)
