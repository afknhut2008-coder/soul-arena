extends "res://scenes/arena/strike_fx.gd"

# One local, shader-animated batch per sequence. Z points from caster to target.
var lite:=OS.has_feature("mobile") or OS.has_feature("web") or OS.has_environment("ARENA_MOBILE")
var stamp:MeshInstance3D
var style:int
var reach_z:=0.
var plane:=Vector3.BACK
var draw_side:=1.
const REFERENCE:=Vector3(0.,1.27,2.7)

func start(who,point:Vector3,lens:Vector3)->void:
	set_process(false)
	style=who.player.avatar._identity
	global_transform=who.player.global_transform
	# Build the school batch once. Keep radial geometry circular when
	# changing reach; only connecting trails should stretch.
	if not surface:
		_build_batch()
		add_child(energy)
		energy.colorize(_tint)
	_impact=to_local(point)+Vector3.UP*1.27
	reach_z=maxf(.12,_impact.z)
	draw_side=1. if to_local(lens).x>=0. else -1.
	surface.scale.x=draw_side
	_shader.set_shader_parameter("travel",_impact-REFERENCE)
	_lamp.position=_impact
	reset_physics_interpolation()
	animate(0.)

func _build_batch()->void:
	_impact=REFERENCE
	_origin=Vector3(0,1.36,.6)
	_eye=Vector3(5.,2.32,1.44)
	draw_side=1. if _eye.x>0. else -1.
	reach_z=maxf(1.2,_impact.z)
	plane=Vector3.BACK*draw_side
	_tint=[ICE,Color("ff7922"),MINT,Color("b560ff"),Color("00e8b2"),Color("3b82ff")][style]
	_rng.seed=63890+style
	_shader.shader=preload("res://scenes/arena/final_burst.gdshader")
	_shader.set_shader_parameter("center",_impact)
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_shader)
	match style:
		0: _rail()
		1: _stamp()
		2: _singularity()
		3: _crash()
		4: _container_drop()
		5: _verdict()
	if not lite: _apex()
	_detonate()
	_mesh.surface_end()
	if not surface:
		surface=MeshInstance3D.new()
		surface.mesh=_mesh
		surface.extra_cull_margin=8.
		surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(surface)
		_lamp=OmniLight3D.new()
		_lamp.omni_range=6.
		_lamp.visible=not lite
		add_child(_lamp)
	_lamp.light_color=_tint

func _stroke(a:Vector3,b:Vector3,w:float,c:Color,mode:int,key:=0.,taper:=false)->void:
	_band([a,a.lerp(b,.5),b],w,c,mode,key,taper)

func _rail()->void:
	var base:=Vector3(0,.10,reach_z*.45)
	for i in range(-6,7,3 if lite else 2):
		for dir in [Vector3.BACK,Vector3.RIGHT]:
			var pos:Vector3=base+dir*i*.53
			var crossdir:Vector3=dir.cross(Vector3.UP)*3.18
			_stroke(pos-crossdir,pos+crossdir,.017,ICE,3)
	for dir in [Vector3.BACK,Vector3.RIGHT,Vector3.UP]:
		var end:Vector3=base+dir*(3.8 if dir!=Vector3.UP else 4.25)
		_stroke(base-dir*2.5,end,.098,ICE,3)
		var lateral:Vector3=_eye.normalized().cross(dir).normalized()
		for side in [-1.,1.]:
			_stroke(end,end-dir*.34+lateral*side*.17,.092,WHITE,3)
		for j in range(0,11,3):
			var mid:Vector3=base+dir*(j*.31)
			_stroke(mid-lateral*.069,mid+lateral*.069,.021,ICE,3)
	for i in 2:
		var f:=float(i)
		var hub:=Vector3(0,1.38,.73+f*(reach_z+.43))
		_arc(hub,.43+f*.95,ICE,.126,1,f,true)
		_arc(hub,.50+f*.95,WHITE,.026,1,f,true,48,-.7,4.56)
	for i in (2 if lite else 4):
		var path:=PackedVector3Array()
		for j in 30:
			var f:=j/29.
			var a:=i*.62832+f*4.1
			path.append(Vector3(cos(a),sin(a),0)*(.18+f*.55)*_rng.randf_range(.71,1.21)+Vector3(0,1.38,.68+f*(reach_z+1.8)))
		_band(path,.068,ICE if i%2 else AZURE,2,i*.11,true)
	_stroke(_origin,Vector3(0,1.36,reach_z+2.75),.65,ICE,2,0,true)
	_stroke(_origin,Vector3(0,1.36,reach_z+2.1),.32,WHITE,2,.33,true)

func _body(red:bool)->void:
	if stamp: return
	stamp=MeshInstance3D.new()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scenes/arena/phenomenon.gdshader")
	mat.set_shader_parameter("seal",red)
	if red:
		var box:=BoxMesh.new()
		box.size=Vector3(2.16,1.78,2.16)
		stamp.mesh=box
	else:
		var sheet:=QuadMesh.new()
		sheet.size=Vector2(4.45,4.45)
		stamp.mesh=sheet
	stamp.material_override=mat
	stamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stamp)

func _stamp()->void:
	_body(true)
	var gold:=Color("ffb02c")
	for i in 3:
		_arc(Vector3(0,.11+.038*i,reach_z),.95+i*.52,gold,.071,5,.46*i)
	for j in 4:
		var top:=Vector3(0,2.83+.105*j,reach_z)
		_arc(top,.73-.106*j,gold,.086,4,0,true)
		_arc(top,.73-.106*j,gold,.065,4)
	for i in 12:
		var a:=i*TAU/12.
		var dir:=Vector3(cos(a),0,sin(a))
		var p:=Vector3(0,0,reach_z)+dir*1.69
		_stroke(p+Vector3.UP*.14,p+Vector3.UP*(2.95+sin(a*7.)),.14,CRIMSON if i%2 else gold,4,.0,true)
	for side in [-1.,1.]:
		var path:=PackedVector3Array()
		for j in 43:
			var f:=j/42.
			path.append(Vector3(0,4.7*f,reach_z)+Vector3(cos(f*6.),0,sin(f*6.))*side*(1.3+f*.74))
		_band(path,.245,CRIMSON,5,side*.56,true)
		_band(path,.047,gold,5,side*.56,true)
	for i in 28:
		var a:=i*TAU/28.
		var v:=Vector3(cos(a),0,sin(a))
		var q:=Vector3(0,.12,reach_z)
		_stroke(q+v*1.58,q+v*1.83,.057,gold,5,.46)

func _singularity()->void:
	_body(false)
	for i in (6 if lite else 18):
		var a:=i*2.4
		var path:=PackedVector3Array()
		for j in 17:
			var f:=j/16.
			var dir:=plane*cos(a+f*1.84)+Vector3.UP*sin(a+f*1.84)
			path.append(_impact+dir*(.86+f*3.32)+Vector3.RIGHT*(sin(a*3.)*f))
		_band(path,.045+.058*absf(sin(a)),Color.from_hsv(fmod(i*.137,1.),.77,1.),6,float(i)*.377,true)
	for i in 19:
		var a:=i*2.4
		var v:Vector3=(plane*cos(a)+Vector3.UP*sin(a)+Vector3.RIGHT*sin(i*4.2)*.33).normalized()
		var col:=Color.from_hsv(i/19.,.89,1.)
		var far_point:=_impact+v*_rng.randf_range(1.82,5.42)
		var across:=v.cross(_eye).normalized()*.13
		_band([_impact,far_point.lerp(_impact,.65)+across,far_point],.134,col,12,0,true)
		_band([_impact,far_point.lerp(_impact,.66)-across,far_point],.08,col,12,0,true)
		_stroke(_impact,far_point,.068,WHITE,12)

func _crash()->void:
	for j in 7:
		var angle:=TAU*j/7.
		var dir:=Vector3(.27*sin(j*4.2),sin(angle),cos(angle))
		var bend:=Vector3(0,-cos(angle),sin(angle))
		var path:=PackedVector3Array()
		for k in 21:
			var u:=(k-10)/10.
			path.append(_impact+dir*u*3.62+bend*(.52*u*u-.24))
		_band(path,.34,INDIGO if j%2 else LILAC,7,j/7.,true)
		_band(path,.066,WHITE,7,j/7.,true)
	for j in range(-4,5):
		var f:=j/5.
		_arc(_impact+Vector3.UP*f*1.58,1.58*sqrt(1.-f*f),INDIGO if j%2 else ICE,.058,8,float(j))
	for j in (2 if lite else 6):
		var path:=PackedVector3Array()
		for k in 29:
			var a:=k*TAU/28.
			path.append(_impact+Vector3(cos(a),sin(a),0).rotated(Vector3.UP,j*PI/10.)*1.58)
		_band(path,.043,LILAC,8,j*.34)
	for j in (9 if lite else 20):
		var q:=_impact+Vector3(_rng.randf_range(-1.,1.),_rng.randf_range(-1.7,2.08),_rng.randf_range(-2.5,2.5))
		_stroke(q,q+plane*_rng.randf_range(.08,.86),.082,ICE if j%2 else LILAC,7,_rng.randf())

# The contour unfolds before contact and breaks apart with the hit.
# Keep the hero silhouette legible by leaving the core of the burst open.
func _apex()->void:
	var right:=_screen_right(_impact)
	var toward:=(_eye-_impact).normalized()
	var up:=toward.cross(right).normalized()
	match style:
		0:
			# Branching arcs wrapping the two sides of the accelerator.
			for i in 7:
				var a:=i*TAU/7.
				var axis:=Vector3(cos(a),sin(a),0)
				var cross_axis:=Vector3(-axis.y,axis.x,0)
				var path:=PackedVector3Array()
				for j in 14:
					var u:=j/13.
					path.append(_origin+Vector3.BACK*(reach_z+.78)*u+axis*(.26+1.13*sin(PI*u*.69)+_rng.randf_range(-.17,.17))+cross_axis*(.46*u+_rng.randf_range(-.2,.2)))
				_band(path,.126,Color("269cff"),13,i/7.,true)
				var fork:=path[8]
				_band([fork,fork+axis*.48+cross_axis*.16,fork+axis*.57+Vector3.BACK*.38,fork+axis*.96+Vector3.BACK*.68],.069,ICE,13,i/7.,true)
		1:
			# A floating lotus traced from the foot of the seal.
			for i in 12:
				var a:=TAU*i/12.
				var radial:=Vector3(cos(a),0,sin(a))
				var cross_axis:=radial.cross(Vector3.UP)
				var base:=Vector3(0,.11,reach_z)
				for s in [-1.,1.]:
					var path:=PackedVector3Array()
					for k in 10:
						var u:=k/9.
						var flare:=sin(u*PI)
						path.append(base+radial*(.31+2.48*u)+Vector3.UP*(.39*flare+u*u*(1.24 if i%2 else 2.12))+cross_axis*s*.51*flare)
					_band(path,.155 if s>0. else .093,Color("ff3216") if s>0. else Color("ffad29"),14,float(i%2),true)
		2:
			# Tilted orbital bands in two planes around the collapsing prism.
			for i in 3:
				var a:=.34+i*PI/3.
				var axis:=right*cos(a)+up*sin(a)
				var cross_axis:=toward.cross(axis)
				var path:=PackedVector3Array()
				for j in 49:
					var b:=TAU*j/48.
					path.append(_impact+axis*2.55*cos(b)+(cross_axis*.83+toward*1.48)*sin(b))
				_band(path,.112,[MINT,Color("ac62ff"),Color("ffb34c")][i],15,i/3.)
				for j in [0,24]:
					var p:=path[j]
					_band([p-axis*.28,p+cross_axis*.18,p+axis*.28,p-cross_axis*.18,p-axis*.28],.075,WHITE,15,i/3.)
		3:
			# Two crossing cuts fracture the wire cage into offset shards.
			for i in 2:
				var axis:=(right+up*(.72 if i==0 else -.78)).normalized()
				var cross_axis:=toward.cross(axis)
				for j in range(-2,3):
					var span:=3.65-.43*absf(j)
					var origin:=_impact+cross_axis*(.107*j)+toward*.44
					var middle:=origin+cross_axis*.23
					_band([origin-axis*span,middle-axis*span*.53,middle,middle+axis*span*.48,origin+axis*span],.31 if j==0 else .081,LILAC if j==0 else (ICE if j%2==0 else INDIGO),16,.42*i+absf(j)*.16,true)

func _container_drop()->void:
	# UTH Ultimate: Giant Holographic Maritime Compass + 3D Wireframe Super-Container Slam!
	var teal:=Color("00e8b2")
	var ora:=Color("ff7e29")
	var base:=Vector3(0.,.12,reach_z)
	# Concentric port compass radar rings on the floor
	for i in 3:
		_arc(base+Vector3.UP*(.04*i),1.05+i*.58,ora if i==1 else teal,.085,5,.4*i)
	# Cardinal shipping-lane arrows radiating outward
	for k in 8:
		var a:=k*TAU/8.
		var d:=Vector3(cos(a),0,sin(a))
		_stroke(base+d*.65,base+d*2.45,.075 if k%2==0 else .038,ora if k%2==0 else teal,3)
	# 3D Wireframe Shipping Container frame hovering & dropping onto impact point
	var hx:=1.25; var hy:=1.12; var hz:=1.85
	var c:=Vector3(0.,1.45,reach_z)
	var corners:=[
		c+Vector3(-hx,-hy,-hz), c+Vector3( hx,-hy,-hz), c+Vector3( hx, hy,-hz), c+Vector3(-hx, hy,-hz),
		c+Vector3(-hx,-hy, hz), c+Vector3( hx,-hy, hz), c+Vector3( hx, hy, hz), c+Vector3(-hx, hy, hz),
	]
	for e in [[0,1],[1,2],[2,3],[3,0],[4,5],[5,6],[6,7],[7,4],[0,4],[1,5],[2,6],[3,7]]:
		_stroke(corners[e[0]],corners[e[1]],.095,teal,4,0.,false)
	# High-vis orange X-braces on container doors + corrugated ribs
	_stroke(corners[0],corners[2],.065,ora,4)
	_stroke(corners[1],corners[3],.065,ora,4)
	_stroke(corners[4],corners[6],.065,ora,4)
	_stroke(corners[5],corners[7],.065,ora,4)
	for r in range(-2,3):
		var zf:=r*.68
		_stroke(c+Vector3(-hx,-hy,zf),c+Vector3(-hx,hy,zf),.042,WHITE,4)
		_stroke(c+Vector3( hx,-hy,zf),c+Vector3( hx,hy,zf),.042,WHITE,4)
	# Express rail trails from caster to impact
	for s in [-1.,1.]:
		_stroke(_origin+Vector3(s*.36,-.45,0),base+Vector3(s*.52,.08,.6),.12,ora,2,0.,true)

func _verdict()->void:
	# UEL Ultimate: Towering Golden Scales of Justice + Ascending Royal-Blue/Orange Candlestick Pillars!
	var blu:=Color("3b82ff")
	var gld:=Color("ffc145")
	var ora:=Color("f0682c")
	var base:=Vector3(0.,.12,reach_z)
	# Judicial seal rings
	for i in 3:
		_arc(base+Vector3.UP*(.04*i),1.0+i*.55,gld if i!=1 else blu,.078,5,.35*i)
	# Giant Golden Scales of Justice towering behind the target
	var sc:=base+Vector3(0.,2.25,0.)
	_stroke(base+Vector3.UP*.15,sc+Vector3.UP*1.55,.16,gld,4)
	_stroke(sc+Vector3(-2.1,.85,0),sc+Vector3(2.1,.85,0),.14,WHITE,4)
	for s: float in [-1.,1.]:
		var pan:=sc+Vector3(s*1.95,-.32,0.)
		_stroke(sc+Vector3(s*1.95,.85,0),pan+Vector3(-.45,0,0),.055,gld,4)
		_stroke(sc+Vector3(s*1.95,.85,0),pan+Vector3(.45,0,0),.055,gld,4)
		_arc(pan,.58,gld,.095,5,.2*s)
		_arc(pan,.38,blu,.055,5,.4*s)
	# Ascending Financial Candlestick Pillars surrounding the arena circle
	for i in 10:
		var a:=i*TAU/10.
		var h:=1.15+.24*i
		var p:=base+Vector3(cos(a)*1.95,0.,sin(a)*1.95)
		var col:=ora if i<3 else (blu if i<8 else gld)
		_stroke(p+Vector3.UP*.15,p+Vector3.UP*h,.18,col,4,.0,false)
		_stroke(p+Vector3.UP*.05,p+Vector3.UP*(h+.55),.045,WHITE,4)
	# Bullish trendline lightning arrow slicing diagonally upward through the verdict
	_stroke(_origin+Vector3(-.6,-.2,0),sc+Vector3(1.4,1.2,0),.14,gld,2,0.,true)

func _detonate()->void:
	for j in (9 if lite else 19):
		var dir:=Vector3(_rng.randf_range(-1,1),_rng.randf_range(-.37,1.46),_rng.randf_range(-1,1)).normalized()
		var p:=_impact+dir*.36
		_band([p,p+dir*.094,p+dir*_rng.randf_range(.21,.61)],.024+.068*_rng.randf(),WHITE if j%4==0 else _tint,10,_rng.randf(),true,dir)
	for i in 3:
		_arc(Vector3(0,.105+i*.05,reach_z),1.66+i*.8,_tint,.18 if i==0 else .052,11)
	for j in (3 if lite else 7):
		var a:=j*2.4
		var v:Vector3=plane*cos(a)+Vector3.UP*sin(a)
		_stroke(_impact,_impact+v*_rng.randf_range(1.4,3.18),.14,_tint,9,.0,true)

func animate(t:float)->void:
	_shader.set_shader_parameter("tick",t)
	if t>=.38 and t<.93:
		var path:=smoothstep(.38,.70,t)
		var tip:=_origin.lerp(_impact,path)
		tip.y+=sin(path*PI)*[.16,1.13,.52,-.36,.85,1.05][style]
		var fade:=smoothstep(.7,.93,t)
		var ink_end:=.70+.30*(2./60.)/(1.55-1.15)
		energy.draw_hit(to_global(_origin),to_global(tip),fade,3.26,t<ink_end,t>=.70)
	else:
		energy.hide()
	_lamp.light_energy=.75+3.8*exp(-pow((t-.706)*16.,2.))
	if stamp:
		stamp.material_override.set_shader_parameter("tick",t)
		if style==1:
			var f:=smoothstep(.41,.70,t)
			stamp.position=Vector3(0,1.23+4.55*(1.-f*f),reach_z)
			stamp.rotation=Vector3(-.08,.26+(1.-f)*.76,.04)
		else:
			stamp.position=_impact+Vector3.RIGHT*draw_side*.56
			stamp.look_at(get_viewport().get_camera_3d().global_position)
			stamp.scale=Vector3.ONE*(.36+.84*smoothstep(.26,.54,t)-.76*smoothstep(.62,.72,t))
