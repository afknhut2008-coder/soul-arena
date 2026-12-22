extends Node3D

const PULSE = preload("res://scenes/arena/pulse.gdshader")
const AZURE := Color("208dff")
const AMBER := Color("ff8c19")
const CRIMSON := Color("ff3426")
const LILAC := Color("a443ff")
const MINT := Color("00fce4")

var _mesh := ImmediateMesh.new()
var _shader := ShaderMaterial.new()
var _age := 0.0
var jet_actor: Node3D
var _duration := 0.56
var _eye: Vector3
var _origin: Vector3
var _impact: Vector3
var _tint: Color
var _lamp: OmniLight3D
var _force := 0.0
var active:=false
var glyph:Label3D
var surface:MeshInstance3D

var energy:=preload("res://scenes/arena/energy_hit.gd").new()
func reserve()->void:
	add_child(energy)
	surface=MeshInstance3D.new()
	surface.mesh=_mesh
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.extra_cull_margin=5.
	add_child(surface)
	_shader.shader=PULSE
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		_lamp=OmniLight3D.new()
		_lamp.hide()
		add_child(_lamp)
	retire()

# These instances have immutable geometry. Reset only animation state,
# transform and uniforms instead of re-emitting each spark on a hit.
var reaction_kind:=""
func replay()->void:
	_age=0.
	if reaction_kind in ["parry","fracture"]:
		get_parent().arena.accent(to_global(_impact),_tint,.52 if reaction_kind=="fracture" else .34)
		_energy_frame(0.)
	visible=true
	active=true
	_shader.set_shader_parameter("age",0.)
	if glyph: glyph.show()
	if _lamp and _force>0.:
		_lamp.visible=true
		_lamp.light_energy=_force
	reset_physics_interpolation()
	set_process(true)

func retire()->void:
	active=false
	visible=false
	set_process(false)
	jet_actor=null
	if glyph: glyph.visible=false
	if _lamp: _lamp.visible=false
	var owner_side=get_parent()
	if owner_side._warning==self: owner_side._warning=null
	if owner_side._barrier==self: owner_side._barrier=null

var _rng := RandomNumberGenerator.new()

func launch(kind: String, color: Color, start: Vector3, target: Vector3, hit: bool, school := "", move := 0) -> void:
	reaction_kind=kind
	_mesh.clear_surfaces()
	visible=true
	active=true
	_age=0.
	_force=0.
	_shader.shader=PULSE
	_shader.set_shader_parameter("age",0.)
	set_process(true)
	_origin = to_local(start)
	_impact = to_local(target)
	_tint = color
	if not energy.get_parent(): add_child(energy)
	energy.hide()
	_eye = to_local(get_viewport().get_camera_3d().global_position)
	_shader.set_shader_parameter("origin", _origin)
	_shader.set_shader_parameter("impact", _impact)
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _shader)
	match kind:
		"parry","fracture","ink","clash","deadline","rollback":
			_duration=.65
			match kind:
				"parry":
					_impact=Vector3(0,1.4,.93)
					_reaction(school)
					_star(_impact,1.26,WHITE,4)
					_arc(_impact,1.25,color,.103,21,0.,true)
					if school=="uit":
						if not glyph:
							glyph=Label3D.new()
							add_child(glyph)
						glyph.visible=true
						glyph.billboard=BaseMaterial3D.BILLBOARD_ENABLED
						glyph.text="403 FORBIDDEN"
						glyph.font_size=42
						glyph.pixel_size=.0058
						glyph.position=_impact+Vector3.UP*.79
						glyph.modulate=Color("e6baff")
					elif school=="uth":
						if not glyph:
							glyph=Label3D.new()
							add_child(glyph)
						glyph.visible=true
						glyph.billboard=BaseMaterial3D.BILLBOARD_ENABLED
						glyph.text="PORT LOCKED"
						glyph.font_size=42
						glyph.pixel_size=.0058
						glyph.position=_impact+Vector3.UP*.79
						glyph.modulate=Color("52ffd8")
					elif school=="uel":
						if not glyph:
							glyph=Label3D.new()
							add_child(glyph)
						glyph.visible=true
						glyph.billboard=BaseMaterial3D.BILLBOARD_ENABLED
						glyph.text="PHẢN BIỆN!"
						glyph.font_size=42
						glyph.pixel_size=.0058
						glyph.position=_impact+Vector3.UP*.79
						glyph.modulate=Color("ffd066")
				"fracture":
					_mechanics(2)
					_nodes(_impact,.93)
				"ink":
					_seal_mark(_impact,1.05,.0)
					_petals(_impact,38)
				"clash":
					_impact=Vector3(_impact.x*.5,1.38,_impact.z*.5)
					_arc(_impact,1.23,color,.133,21,.16,true)
					for j in 11:
						var sign_y:=1. if j%2 else -1.
						var p:=_impact+Vector3(.24*sin(j*5.),sign_y*(1.+sin(.42*j)),.16*j)
						_band([_impact,p,p+Vector3(.0,.61*sign_y,.86)],.06+j*.009,color,7,float(j),true)
					_zap(_impact,_impact+Vector3(0,2.,1.7),color)
				"deadline":
					_arc(Vector3.UP*.11,1.32,color,.18,2)
					_origin=Vector3.UP*1.35
					_charge()
				"rollback":
					_phase_trail()
					_pixels(_origin,24)
			_shader.set_shader_parameter("impact",_impact)
		"form":
			_duration=[.32,.43,.56,.71][move]
			# The live contact mesh already connects hand and chest on a hit.
			if hit:
				_arc(_impact,.34,_tint,.085,2,0.,true,12,.27,2.4)
			else:
				match school:
					"hcmut": _mechanics(move)
					"ussh": _brush(move)
					"hcmus": _optics(move)
					"uit": _compile(move)
					"uth": _logistics(move)
					"uel": _economics(move)
		"block":
			_duration=.37
			_impact=Vector3(0,1.27,.93)
			_reaction(school)
		"dash","arrival":
			_duration=.46
			_dash(school,kind=="arrival")
		"grid":
			_duration=.48
			_impact=Vector3.UP*1.2
			_nodes(_impact,.94)
			_pixels(_impact,19)
		"warning":
			_duration = 0.65
			_arc(Vector3.UP*0.085, 2.65, CRIMSON, 0.13, 10)
			_arc(Vector3.UP*0.09, 2.54, AMBER, 0.036, 10)
		"charge":
			_duration = 0.235
			_charge()
		"hcmut":
			_duration = 0.77
			_shockwave()
		"ussh":
			_duration = 1.04
			_seal()
			_brush(3)
		"uel":
			_duration = 0.92
			_candlestick_wave()
		"hcmus":
			_duration = 0.73
			_spectrum()
			_shard(_origin,_impact,.14,MINT)
		"uit":
			_duration = 0.60
			_pulse()
			_pixels(_impact,22)
		"uth":
			_duration = 0.68
			_express_lane()
		"freight_rush":
			_duration = 0.56
			_express_lane()
		"cargo_drop":
			_duration = 0.64
			_cargo_drop_fx()
		"cargo_boom":
			_duration = 0.72
			_cargo_boom_fx()
		"candle_pillar":
			_duration = 0.52
			_candle_pillar_fx()
		"contract_stamp":
			_duration = 0.62
			_contract_stamp_fx()
		"contract_breach":
			_duration = 0.68
			_contract_breach_fx()
		"anchor":
			_duration = 0.52
			_anchor_tether()
		"scales_burst":
			_duration = 0.62
			_scales_verdict()
		"magnet":
			_duration = 0.47
			_coil()
		"petals":
			_duration = 2.4
			_lotus()
		"reprise":
			_duration = .56
			_seal()
			_finisher()
		"well":
			_duration = 1.58
			_gravity()
			_lightwell()
		"phase":
			_duration = .51
			_phase_trail()
		"echo":
			_duration = 0.48
			_arc(_impact, 0.63, MINT, 0.15, 5, 1.3, true, 6)
			_arc(_impact, 0.48, LILAC, 0.12, 5, -1.2, true, 6)
		"finish":
			_duration = 0.42
			_star(_impact, 1.26, _tint, 4)
			_finisher()
	if hit and kind not in ["ink","fracture","rollback","form"]:
		_burst(_duration > 0.5,school if kind=="form" or kind==school or kind=="finish" else "",move)
	_mesh.surface_end()
	if kind in ["fracture","parry","hcmut","ussh","hcmus","uit","uth","uel","clash","finish"]:
		energy.colorize(color)
		_energy_frame(0.)
	if not surface:
		surface=MeshInstance3D.new()
		surface.mesh = _mesh
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		surface.extra_cull_margin = 5.0
		add_child(surface)
	if kind not in ["warning","finish"] and not hit and not OS.has_feature("mobile") and not OS.has_feature("web"):
		if not _lamp:
			_lamp = OmniLight3D.new()
			add_child(_lamp)
		_lamp.visible=true
		_lamp.light_color = _tint
		_lamp.position = (_origin if kind in ["dash","arrival"] else _origin.lerp(_impact,0.74)) + Vector3.UP*0.36
		_lamp.omni_range = 3.6
		_force = 1.32 if _duration > 0.5 else 0.52
		_lamp.light_energy = _force

func _energy_frame(t:float)->void:
	var fracture:=reaction_kind=="fracture"
	var end:=to_global(_impact)
	var start:=to_global(_origin)
	if fracture or reaction_kind=="parry":
		start=end-global_basis.z*.76-Vector3.UP*.36
	energy.draw_hit(start,end,t,1.85,fracture and _age<2./60.)

func _process(delta: float) -> void:
	if is_instance_valid(jet_actor):
		# Follow both moving gauntlets throughout the boost.
		var mid:Vector3=jet_actor.avatar.hand(false).lerp(jet_actor.avatar.hand(true),.5)
		global_position=mid-Vector3.UP*1.31
	_age += delta * (0.31 if get_parent().closeup() >= 0.0 else 1.0)
	var t := minf(1.0, _age/_duration)
	_shader.set_shader_parameter("age", t)
	if energy.visible: _energy_frame(t)
	if _lamp:
		_lamp.light_energy = _force * pow(1.0-t, 3)
	if t >= 1:
		retire()

# Each band shares a single batch, including its soft outer glow and core.
func _band(points: PackedVector3Array, width: float, color: Color, mode: int, seed := 0.0, taper := false, velocity := Vector3.UP) -> void:
	_mesh.surface_set_color(color)
	_mesh.surface_set_uv2(Vector2(mode,seed))
	_mesh.surface_set_tangent(Plane(velocity, 1.0))
	_mesh.surface_set_normal(Vector3.BACK)
	var last := points.size()-1
	var previous := Vector3.ZERO
	for i in range(last+1):
		var tangent := points[mini(last,i+1)] - points[maxi(0,i-1)]
		var side := tangent.cross(_eye-points[i]).normalized()*width
		if taper:
			side *= 0.04 + sin(PI*i/last)
		if i > 0:
			if side.dot(previous) < 0:
				side = -side
			var a := points[i-1]
			var b := points[i]
			var u := float(i-1)/last
			var v := float(i)/last
			_vertex(a-previous,u,-1)
			_vertex(a+previous,u,1)
			_vertex(b+side,v,1)
			_vertex(a-previous,u,-1)
			_vertex(b+side,v,1)
			_vertex(b-side,v,-1)
		previous = side

func _vertex(point: Vector3, u: float, v: float) -> void:
	_mesh.surface_set_uv(Vector2(u,v))
	_mesh.surface_add_vertex(point)

func _arc(center: Vector3, r: float, color: Color, width: float, mode: int, spin := 0.0, vertical := false, count := 36, start := 0.0, span := TAU) -> void:
	var path := PackedVector3Array()
	for i in range(count+1):
		var a := start + span*i/count
		var v := _screen_right(center)*cos(a)+Vector3.UP*sin(a) if vertical and mode==21 else (Vector3(cos(a),sin(a),0) if vertical else Vector3(cos(a),0,sin(a)))
		path.append(center+v*r)
	_band(path,width,color,mode,spin)

func _star(center: Vector3, radius: float, color: Color, mode: int) -> void:
	var toward := (_eye-center).normalized()
	var right := Vector3.UP.cross(toward).normalized()
	for i in 4:
		var axis := right.rotated(toward, i*PI/4.0)*radius
		if i%2 == 1:
			axis *= 0.34
		_band([center-axis,center,center+axis],0.07*radius,color,mode,0,true)
	_band([center-right*radius*0.29,center,center+right*radius*0.29],radius*0.43,color,mode,0,true)

func _charge() -> void:
	for i in 15:
		var d := Vector3(cos(i*2.4),sin(i*2.4),_rng.randf_range(-0.6,0.6)).normalized()
		_band([_origin+d*0.16,_origin+d*0.41,_origin+d*0.78],0.025,_tint,11,0,true)
	_arc(_origin,0.39,_tint,0.069,11,0,true)

# Work in the camera plane of the contact point. The leading edge and
# fading wake share a ribbon, uploaded just once per strike.
func _wake(school:String,move:int)->void:
	var view:=(_eye-_impact).normalized()
	var x:=_screen_right(_impact)
	if x.z<0.: x=-x
	var y:=view.cross(x).normalized()
	if y.y<0.: y=-y
	var scale_fx:=1. if move>=3 else .76
	var c:=_impact+view*.15
	match school:
		"hcmut":
			# Two shock fronts with lightning escaping along the punch axis.
			for flank in [-1.,1.]:
				var path:=PackedVector3Array()
				for k in 23:
					var u:=k/22.
					var p:=Vector2(1.1-.97*u*u,u*1.39)
					path.append(c+(x*p.x+y*flank*p.y)*scale_fx)
				_band(path,.21,Color("20cbff"),23,.13,true)
				_zap(path[13],path[13]+(x*.69+y*flank*.35)*scale_fx,AZURE)
		"ussh", "uel":
			# A receding vermilion brush with a second golden filament.
			for layer in 2:
				var path:=PackedVector3Array()
				for k in 29:
					var a:=-1.78+3.31*k/28.
					path.append(c+(x*(1.11*cos(a)-.29+.22*sin(a))+y*(1.32*sin(a)+.26*cos(a)))*scale_fx*(1.+layer*.125))
				_band(path,.29 if layer==0 else .058,Color("ff3410") if layer==0 else GOLD,24,.13*layer,true)
		"hcmus":
			# A fan of refracting glass planes, each with a sharp spine.
			for k in 5:
				var a:=(k-2)*.49
				var d:=(x*cos(a)+y*sin(a))*scale_fx*(1.68-.12*absf(k-2))
				_band([c+.12*d,c+.63*d,c+d],.157,Color.from_hsv(.38+.09*k,.89,1.),25,.042*absf(k-2),true)
		"uit", "uth":
			# Offset fragments trail the two edges of a crossing cut.
			for k in 2:
				var d:=(x+y*(.83 if k==0 else -.86))*scale_fx
				_band([c-d,c-d*.54,c,c+d*.61,c+d*1.18],.203,Color("24e8d8") if school=="uth" else (Color("c254ff") if k==0 else Color("6f55ff")),26,.097*k,true)

func _burst(strong: bool,school:String,move:int) -> void:
	_star(_impact, 0.86 if strong else 0.52, _tint, 4)
	var forward:=Vector3(_impact.x,0.,_impact.z).normalized()
	if forward.is_zero_approx(): forward=Vector3.BACK
	var radial:=forward.cross(Vector3.UP)
	if strong and not school.is_empty():
		_wake(school,move)
	else:
		var ring:=PackedVector3Array()
		for j in 25:
			var angle:=TAU*j/24.
			ring.append(_impact+(Vector3.UP*cos(angle)+radial*sin(angle))*(.74 if strong else .43))
		_band(ring,.044 if strong else .027,_tint,4)
	for i in (19 if strong else 11):
		var direction := Vector3(_rng.randf_range(-1,1),_rng.randf_range(-0.6,1.5),_rng.randf_range(-1,1)).normalized()
		direction=(direction+forward*(.84 if i%4 else -.27)).normalized()
		var speed := _rng.randf()
		var p := _impact + direction*0.065
		var ink := _tint if i%3 else Color("ffca59")
		_band([p,p+direction*0.055,p+direction*(0.089+0.33*speed)],0.02+speed*0.019,ink,3,speed,true,direction)

func _finisher() -> void:
	var normal := (_eye-_impact).normalized()
	var right := Vector3.UP.cross(normal).normalized()
	for i in 16:
		var direction := right.rotated(normal, (i+_rng.randf_range(-0.28,0.28))*TAU/16)
		var tip := _rng.randf_range(0.72,1.64)
		var color := _tint if i%3 else Color("ffe6a5")
		var start := _impact+direction*0.14
		_band([start,start+direction*0.19,start+direction*tip],0.057 if i%2 else 0.105,color,4,0.0,true)
	for i in 2:
		var sweep := PackedVector3Array()
		for j in 26:
			var t := j/25.0
			var v := right.rotated(normal, (t-0.64)*0.71+i*PI)
			sweep.append(_impact + v*t*2.11 - normal*t*0.68)
		_band(sweep,0.178,_tint,4,0.0,true)

func _shockwave() -> void:
	var hub := Vector3.UP*0.09
	_arc(hub, 2.96, AZURE, 0.21, 2, 0.42)
	_arc(hub, 2.78, MINT, 0.036, 2)
	_arc(hub, 1.88, AMBER, 0.063, 2)
	_arc(hub, 1.70, AZURE, 0.105, 2, -0.6, false, 6)
	var teeth := PackedVector3Array()
	for i in 12:
		var start := TAU*i/12
		for j in 4:
			var a := start+j*TAU/48
			teeth.append(hub+Vector3(cos(a),0,sin(a))*(2.26 if j in [0,3] else 2.58))
		var radial := Vector3(cos(start),0,sin(start))
		_band([hub+radial*1.93,hub+radial*2.17],0.047,AZURE,2,0.7)
		var base := hub+radial*1.4
		var up := (radial*0.48+Vector3.UP).normalized()
		_band([base,base+up*0.29,base+up*_rng.randf_range(0.41,1.4)],0.083,AMBER if i%3==0 else AZURE,3,0.26,true,up)
	teeth.append(teeth[0])
	_band(teeth,0.081,AZURE,2,0.7)
	for j in 2:
		var bolt := PackedVector3Array()
		for i in 14:
			var p := _origin.lerp(_impact,i/13.0)
			p += Vector3(_rng.randf_range(-0.13,0.13),_rng.randf_range(-0.15,0.15),0)
			bolt.append(p)
		_band(bolt,0.041,AZURE,7)

func _seal() -> void:
	var ground := Vector3(_impact.x,0.08,_impact.z)
	_arc(ground,1.07,CRIMSON,0.16,1,0.62)
	_arc(ground,0.91,AMBER,0.057,1,-0.62,false,8)
	for j in 3:
		var curl := PackedVector3Array()
		for i in 48:
			var t := i/47.0
			var theta := j*TAU/3.0+t*5.75
			var radius := 1.08-0.43*t
			curl.append(ground+Vector3(radius*cos(theta),2.2*t,radius*sin(theta)))
		_band(curl,0.123 if j==0 else 0.069,AMBER if j==1 else CRIMSON,1,2.1,true)
	_arc(_impact,1.19,AMBER,0.05,5,-0.5,true)
	_arc(_impact,1.08,CRIMSON,0.085,5,0.55,true,4,PI/4)
	for j in 12:
		var a := TAU*j/12
		var p := _impact+Vector3(cos(a),sin(a),0)*1.05
		_arc(p,0.075,AMBER,0.028,5,-0.5,true,4,a)
		var petal := Vector3(cos(a),0.45,sin(a)).normalized()
		_band([p,p+petal*0.083+Vector3.UP*0.054,p+petal*0.17],0.065,CRIMSON,8,0.14,true,petal)

func _spectrum() -> void:
	var center := _origin.lerp(_impact,0.39)
	_band([_origin,center],0.16,MINT,7)
	for i in 7:
		var a := i*TAU/7
		var tint := Color.from_hsv(float(i)/7.0,0.96,1.0)
		var d := Vector3(cos(a),sin(a),0)
		var lens := center+d*1.02
		_band([_origin,lens,_impact],0.088,tint,7,a)
		_star(lens,0.25,tint,0)
		var shard := _impact+d*1.27
		_band([shard-d*0.21,shard,shard+d*0.42],0.116,tint,5,0.7,true)
	_arc(center,0.76,MINT,0.063,0,0,true,3,0.52)
	_arc(center,0.77,Color("71aaff"),0.040,0,0,true,3,-0.52)
	_arc(_impact,1.28,Color("43eabb"),0.035,5,0.70,true,7)

func _pulse() -> void:
	var gap := _impact-_origin
	for i in 9:
		var direction := Vector3(cos(i*2.4),sin(i*2.4),0)
		var a := _origin+gap*0.19 + direction*0.35
		var b := a+gap*0.26
		var c := b+direction*0.39
		var d := c+gap*0.40
		var color := MINT if i%3==0 else LILAC
		_band([_origin,a,b,c,d,_impact],0.045,color,7,float(i))
		_arc(d,0.068,color,0.033,0,0,true,4,PI/4)
	for i in 18:
		var a := i*TAU/18
		var p := Vector3(cos(a),0,sin(a))
		var height := _rng.randf_range(0.38,2.43)
		var base := _impact+p*1.12-Vector3.UP*1.0
		var color := MINT if i%4==0 else LILAC
		_band([base,base+Vector3.UP*height],0.042,color,6,1.1)
		_arc(base+Vector3.UP*height,0.067,color,0.037,6,1.1,true,4,PI/4)
	_arc(_impact-Vector3.UP,1.20,LILAC,0.078,6,1.1,false,6)


func _coil() -> void:
	var axis := (_impact-_origin).normalized()
	var right := axis.cross(Vector3.UP).normalized()
	for j in 3:
		var path := PackedVector3Array()
		for i in 67:
			var t := float(i)/66.0
			var off := right.rotated(axis,TAU*(j/3.0+t*2.65))
			path.append(_origin.lerp(_impact,t)+off*(.15+.25*t))
		_band(path,.068,AMBER if j==0 else AZURE,12)
	_band([_origin,_impact],.14,MINT,12)
	for i in 3:
		_arc(_impact-axis*(.24*i),.62-.08*i,AZURE if i!=1 else AMBER,.058,12,0,true,8)

func _lotus() -> void:
	var foot := Vector3.UP*.11
	for j in 8:
		var path := PackedVector3Array()
		for i in 33:
			var a := i*TAU/32.
			var h := .5-.5*cos(a)
			var r := .52+sin(h*2.2)*.61
			var angle := j*PI*.25+.33*sin(a)
			path.append(foot+Vector3(cos(angle)*r,h*(1.24 if j%2==0 else 1.83),sin(angle)*r))
		_band(path,.057,AMBER if j%2 else CRIMSON,13,1.85)
		var petal := Vector3(cos(j*PI*.25),0,sin(j*PI*.25))
		_star(foot+petal*1.12+Vector3.UP*(1.24 if j%2==0 else 1.83),.16,AMBER,13)
	_arc(foot,1.05,AMBER,.067,13,-1.1)
	_arc(foot,1.26,CRIMSON,.052,13,-1.1,false,8)
	_arc(foot,1.26,AMBER,.037,13,1.1,false,8,PI/8)

func _gravity() -> void:
	var hub := _impact-Vector3.UP*.46
	for j in 3:
		var track := PackedVector3Array()
		for i in 65:
			var a := i*TAU/64.
			var d := Vector3(cos(a)*1.63,sin(a)*1.12,sin(a)*.48)
			track.append(hub+d.rotated(Vector3.UP,j*TAU/3.))
		_band(track,.054,MINT if j==1 else AZURE,14,2.64)
		_star(track[j*15],.38,AMBER,14)
	var ground := Vector3(_impact.x,.11,_impact.z)
	_arc(ground,1.82,MINT,.078,14,-.8)
	for i in 5:
		var spiral := PackedVector3Array()
		for j in 49:
			var t := j/48.
			var a := i*TAU/5.+t*4.98
			spiral.append(ground+Vector3(cos(a)*(1.8-t*1.61),.78*t*t,sin(a)*(1.8-t*1.61)))
		_band(spiral,.084,MINT if i%2 else AZURE,14,5.41,true)

func _phase_trail() -> void:
	var axis := (_impact-_origin).normalized()
	var side := axis.cross(Vector3.UP).normalized()
	for i in 34:
		var base := _origin+side*_rng.randf_range(-.50,.50)+Vector3.UP*_rng.randf_range(-.84,1.06)
		var a := base.lerp(base+_impact-_origin,_rng.randf_range(.0,.57))
		var b := a+axis*_rng.randf_range(.4,1.74)
		var tint := LILAC if i%3 else MINT
		_band([a,b],.022+.046*_rng.randf(),tint,15,float(i))
		_band([b,b+Vector3.UP*.12],.072,tint,15,float(i))
	for p in [_origin,_impact]:
		for j in 2:
			var portal := PackedVector3Array()
			for k in 7:
				var angle := k*TAU/6.
				portal.append(p+side*sin(angle)*(.66+j*.12)+Vector3.UP*cos(angle)*(1.12+j*.12))
			_band(portal,.061,LILAC if j else MINT,0)


# Curves and glyphs below are in the attacker's local frame, +Z forward.
const ICE:=Color("4ae8ff")
const INDIGO:=Color("ab4dff")
const VERMILION:=Color("ff3c15")
const GOLD:=Color("ffad3d")
const WHITE:=Color("e4faff")

func _arrow(a:Vector3,b:Vector3,color:Color,width:float)->void:
	var axis:=(b-a).normalized()
	var side:=axis.cross(_eye-b).normalized()
	var foot:=b-axis*width*3.4
	_band([a,b],width*.71,color,7)
	_band([foot+side*width*1.95,b,foot-side*width*1.95],width,color,0)

func _zap(a:Vector3,b:Vector3,color:Color)->void:
	var p:=PackedVector3Array()
	for k in 14:
		var u:=k/13.
		var scatter:=Vector3(_rng.randf_range(-1.,1.),_rng.randf_range(-1.,1.),_rng.randf_range(-.5,.5))
		p.append(a.lerp(b,u)+scatter*sin(u*PI)*.128)
	_band(p,.037,color,7)

func _mechanics(move:int)->void:
	match move:
		0:
			_arrow(_origin-Vector3.BACK*.28,_impact,ICE,.082)
			# Vector components and a perpendicular F label at the glove.
			var q:=_origin+Vector3.UP*.22
			_band([q,q+Vector3.UP*.21,q+Vector3(.13,.21,0)],.025,ICE,0)
			_band([q+Vector3.UP*.10,q+Vector3(.095,.10,0)],.026,ICE,0)
			for s in [-1.,1.]:
				var v:=Vector3(s*.12,.11*s,0)
				_band([_origin+v,_impact+v],.027,AZURE,7)
		1:
			var middle:=_origin.lerp(_impact,.41)
			for j in 3:
				var path:=PackedVector3Array()
				for i in 35:
					var a:=i/34.*4.61-2.85
					path.append(middle+Vector3(.99*sin(a),.19*sin(a+.82)+.086*j,.65*cos(a)))
				_band(path,.15 if j==1 else .042,ICE if j==1 else AZURE,9,-1.,true)
				if j==1: _arrow(path[30],path[34],ICE,.063)
		2:
			for j in 4:
				var u:=(j+1)/4.
				_arc(_origin.lerp(_impact,u),.15+.65*u,ICE if j%2==1 else AZURE,.063,16,.4,true)
			for j in 12:
				var v:=Vector3(cos(j*PI/6),sin(j*PI/6),0)
				_band([_origin+v*.11,_origin.lerp(_impact,.69)+v*.49,_impact+v*.88],.058,ICE,7,0,true)
				if j%3==0:_zap(_impact+v*.52,_impact+v*1.22,ICE)
		3:
			var base:=Vector3(0,.095,1.27)
			for j in 2:
				_arc(base,1.28+j*.58,ICE if j else AZURE,.131,17,float(j))
			for j in 14:
				var v:=Vector3(cos(j*TAU/14.),0,sin(j*TAU/14.))
				_band([base+v*.55,base+v*1.36+Vector3.UP*.11,base+v*1.83],.047,ICE,17,0,true)
			for j in 3:
				var p:=PackedVector3Array()
				for k in 29:
					var u:=k/28.
					var a:=u*3.7+j*TAU/3.
					p.append(base+Vector3(cos(a)*.57,2.29*u,sin(a)*.54+.51*u))
				_band(p,.134,ICE if j==0 else AZURE,16,.43,true)
			_zap(base,_impact+Vector3.UP*.77,ICE)

func _field_lines()->void:
	var c:=Vector3.UP*.11
	for j in range(-3,4):
		var m:=j*.53
		_band([c+Vector3(m,0,-1.58),c+Vector3(m,0,1.58)],.012,ICE,2)
		_band([c+Vector3(-1.58,0,m),c+Vector3(1.58,0,m)],.012,ICE,2)
	for j in 6:
		var d:=Vector3(cos(j*PI/3),0,sin(j*PI/3))
		var path:=PackedVector3Array()
		for k in 31:
			var t:=k/30.
			path.append(c+(1.4*sin(t*PI))*d+Vector3.UP*1.66*t)
		_band(path,.047,ICE,2,.4,true)

func _screen_right(c:Vector3)->Vector3:
	var side:=Vector3.UP.cross(_eye-c)
	return side.normalized() if side.length_squared()>.001 else Vector3.RIGHT

func _seal_mark(c:Vector3,r:float,turn:float)->void:
	_arc(c,r,GOLD,.034*r+.018,21,turn,true,36)
	_arc(c,r*.86,VERMILION,.026*r+.018,21,turn,true,4,.7854)
	var x:=_screen_right(c)*r
	var y:=Vector3.UP*r
	for s in [-1.,1.]:
		_band([c+x*s*.08-y*.42,c+x*s*.08+y*.39,c+x*s*.42+y*.39,c+x*s*.42-y*.38],r*.061+.008,GOLD,21,turn)
		_band([c+x*s*.08,c+x*s*.41],.065*r+.008,GOLD,21,turn)
		_band([c+x*s*.12-y*.31,c+x*s*.29-y*.31,c+x*s*.29-y*.17],.046*r+.008,GOLD,21,turn)

func _petals(c:Vector3,count:int)->void:
	for j in count:
		var dir:=Vector3(cos(j*2.4),_rng.randf_range(-.18,.86),sin(j*2.4)).normalized()
		var p:=c+dir*_rng.randf_range(.06,.68)
		_band([p,p+dir*.089+Vector3.UP*.059,p+dir*.21],.064,VERMILION if j%3 else GOLD,8,.12,true,dir)

func _brush(move:int)->void:
	var middle:=_origin.lerp(_impact,.56)
	if move==2:
		_seal_mark(_impact,.89,.32)
		_arc(_impact,.946,VERMILION,.19,21,-.36,true,4,PI*.25)
		_petals(_impact,23)
		return
	var layers:=3 if move==3 else 2
	var side:=_screen_right(middle)
	for j in layers:
		var path:=PackedVector3Array()
		for k in 33:
			var t:=k/32.
			var a:=(t-.5)*(4.8 if move==1 else 3.45)
			var q:Vector3
			if move==0:
				q=middle+side*(sin(a)*1.12)+Vector3.UP*(.52*sin(t*3.6-.58)+.064*j-.18)+Vector3.BACK*.19*cos(a)
			elif move==1:
				q=Vector3(sin(a)*1.36,1.27+.52*sin(a+.37)+.077*j,1.32+.89*cos(a))
			else:
				q=middle+side*(1.34*sin(a))+Vector3.UP*(.87*sin(a)+.62*cos(a+.22)+.064*j-.23)+Vector3.BACK*.31*cos(a)
			path.append(q)
		_band(path,.24 if j==0 else .053,VERMILION if j%2==0 else GOLD,22,.19,true)
		if j==1:
			for k in range(4,31,9):
				_seal_mark(path[k],.108 if move!=3 else .19,.25)
	_petals(middle,11 if move<3 else 18)

func _shard(a:Vector3,b:Vector3,r:float,color:Color)->void:
	var axis:=(b-a).normalized()
	var right:=axis.cross(_eye-b).normalized()
	var normal:=axis.cross(right)
	var mid:=a.lerp(b,.43)
	_band([a,mid,b],r*1.16,color,7,0,true)
	for i in 4:
		var point:=mid+(right*cos(i*PI*.5)+normal*sin(i*PI*.5))*r
		_band([a,point,b],.028,Color.from_hsv(.19*i+.18,.65,1.),7,float(i))
	_band([a,b],.023,WHITE,7)

func _optics(move:int)->void:
	var middle:=_origin.lerp(_impact,.57)
	match move:
		0:
			for i in 5:
				var delta:Vector3=_screen_right(middle)*.91+Vector3.UP*(.61+.068*i)
				_band([middle-delta,middle,middle+delta],.069,Color.from_hsv(i*.153,.85,1.),7,0,true)
			_shard(_origin,_impact,.097,MINT)
		1:
			for s in [-1.,1.]:
				var delta:Vector3=_screen_right(middle)*1.03+Vector3.UP*s*.85
				_shard(middle-delta,middle+delta,.143,MINT if s>0. else Color("b37dff"))
		2:
			_lightwell()
			_arc(_impact,.53,MINT,.13,5,.6,true)
			for i in 9:
				var d:=Vector3(cos(i*2.4),sin(i*2.4),.4*sin(i)).normalized()
				_shard(_impact+d*.13,_impact+d*1.08,.063,Color.from_hsv(i/9.,.74,1.))
		3:
			_arc(_origin,.62,MINT,.047,21,0,true,3,.524)
			_arc(_origin,.64,WHITE,.023,21,0,true)
			for i in range(-2,3):
				var off:=_screen_right(_impact)*(.42*i)+Vector3.UP*(i*.39+.34*cos(i*1.4))
				_shard(_origin+off*.21,_impact+off,.143,Color.from_hsv(.51+i*.194,.86,1.))
			_star(_origin,.73,MINT,4)

func _lightwell()->void:
	for j in 12:
		var axis:=Vector3(cos(j*2.4),sin(j*2.4),.35*sin(j))
		var p:=_impact+axis*1.55
		_band([p,p+axis*.11,p+axis*.24],.053,Color.from_hsv(j/12.,.68,1.),18,j*.6,true)

func _nodes(center:Vector3,r:float)->void:
	for i in 3:
		var path:=PackedVector3Array()
		for j in 7:
			var a:=TAU*j/6.
			path.append(center+Vector3(cos(a)*r,sin(a)*r,0).rotated(Vector3.UP,i*PI/3.))
		_band(path,.047,INDIGO if i!=1 else MINT,6,1.)
		for j in 6:
			var p:=path[j]
			_arc(p,.042,INDIGO,.018,6,1.,true,4,.7854)
			if i==0: _band([p,center],.018,INDIGO,6,1.)

func _pixels(c:Vector3,count:int)->void:
	for j in count:
		var dir:=Vector3(cos(j*2.4),_rng.randf_range(-.47,1.),sin(j*2.4)).normalized()
		var p:=c+dir*_rng.randf_range(.1,.95)
		var r:=_rng.randf_range(.036,.084)
		var tint:=MINT if j%5==0 else INDIGO
		var path:=PackedVector3Array()
		for k in 5:
			var a:=k*PI*.5+PI*.25
			path.append(p+r*(_screen_right(p)*cos(a)+Vector3.UP*sin(a)))
		_band(path,.021,tint,19,j*.39,false,dir)
		if j%3==1: _band([p,p+Vector3.RIGHT*r*4.],.028,tint,19,j*.39,false,dir)

func _compile(move:int)->void:
	for j in (2 if move==1 or move==3 else 1):
		var path:=PackedVector3Array()
		var side:=_screen_right(_impact)
		for k in 35:
			var t:=k/34.
			var a:=(t-.5)*3.
			var q:=_origin.lerp(_impact,.55)
			match move:
				0: q+=side*sin(a)*1.16+Vector3(0,-sin(a)*.89+.17*cos(a),.16*cos(a))
				1: q+=side*sin(a)*1.39+Vector3(0,(.23+sin(a)*.48)*(1.-2.*j),cos(a)*.62)
				2: q=_origin.lerp(_impact+Vector3.BACK*.68,t)+Vector3(.068*sin(t*13.),0,0)
				3: q=_origin.lerp(_impact+Vector3.BACK*1.3,t)+Vector3((1.-2.*j)*1.27*(t-.5),.96*(t-.5),0)
			path.append(q)
		_band(path,.245 if move==3 else .152,INDIGO,9,.21,true)
		for k in path.size(): path[k]+=Vector3.UP*.076
		_band(path,.029,WHITE,7,0,true)
	_pixels(_impact,23 if move==2 else 9)

func _reaction(school:String)->void:
	match school:
		"hcmut":
			for s in [-1.,1.]:
				_arrow(_impact,_impact+Vector3(s*.51,.13,.77),ICE,.105)
			_arc(_impact,.92,ICE,.061,5,.19,true,6)
		"ussh":
			_seal_mark(_impact,.71,.26)
			_petals(_impact,11)
		"hcmus":
			for i in 7:
				var ray:=Vector3(cos(i*TAU/7.),sin(i*TAU/7.),.58)
				_band([_impact,_impact+ray*.42,_impact+ray*1.26],.092,Color.from_hsv(i/7.,.88,1.),7,0,true)
		"uit":
			_nodes(_impact,.83)
			_pixels(_impact,16)
		"uth":
			_arc(_impact,.86,Color("00e8b2"),.075,5,.25,true,8)
			_arc(_impact,.52,Color("ff8432"),.055,5,-.25,true,4)
		"uel":
			_arc(_impact,.88,Color("3b82ff"),.075,5,.15,true,16)
			_band([_impact+Vector3(-.48,.22,0),_impact+Vector3(.48,.22,0)],.055,Color("ffc145"),4)
			_band([_impact+Vector3(0,-.42,0),_impact+Vector3(0,.42,0)],.055,Color("ffc145"),4)

func _logistics(move:int)->void:
	var teal:=Color("00e8b2")
	var ora:=Color("ff7e29")
	var side:=_screen_right(_impact)
	var mid:=_origin.lerp(_impact,.55)
	match move:
		0, 1:
			var path:=PackedVector3Array()
			for k in 25:
				var u:=k/24.
				var a:=(u-.5)*2.6
				path.append(mid+side*sin(a)*1.12+Vector3(0.,(u-.5)*(0.45 if move==0 else -0.62),cos(a)*.45))
			_band(path,.17,teal,9,.18,true)
			_band(path,.045,ora,7,.0,true)
		2:
			_arc(_origin.lerp(_impact,.4),1.28,teal,.14,5,.5)
			_arc(_origin.lerp(_impact,.4),1.05,ora,.065,5,-.5)
		_:
			# Heavy container drop shockwave
			_arc(Vector3(_impact.x,.12,_impact.z),1.55,teal,.16,2)
			_arc(Vector3(_impact.x,.18,_impact.z),1.15,ora,.085,2)
			_band([_impact+Vector3(0,1.65,0),_impact],.26,teal,7,0.,true)
			_star(_impact,.92,ora,4)

func _express_lane()->void:
	var teal:=Color("00e8b2")
	var ora:=Color("ff7e29")
	var dir:=(_impact-_origin).normalized()
	var side:=dir.cross(Vector3.UP).normalized()
	for s in [-1.,1.]:
		_band([_origin+side*s*.38,_impact+side*s*.38],.095,teal,7,s,true)
	for j in 5:
		var f:=0.2+0.18*j
		var p:=_origin.lerp(_impact,f)
		_band([p-side*.42-dir*.18,p+dir*.18,p+side*.42-dir*.18],.085,ora,7,float(j))
	_arc(_impact,1.25,teal,.14,2)
	_star(_impact,1.05,ora,4)

func _anchor_tether()->void:
	var teal:=Color("00e8b2")
	var ora:=Color("ff7e29")
	var path:=PackedVector3Array()
	for k in 19:
		var u:=k/18.
		path.append(_origin.lerp(_impact,u)+Vector3(0.,sin(u*PI)*.28,0.))
	_band(path,.095,ora,7,0.,false)
	_band(path,.042,WHITE,7,0.,false)
	_arc(_impact,.85,teal,.11,5,.4)
	_arc(_impact,.52,ora,.07,5,-.4,true)

func _economics(move:int)->void:
	var blu:=Color("3b82ff")
	var gld:=Color("ffc145")
	var ora:=Color("f0682c")
	var side:=_screen_right(_impact)
	var mid:=_origin.lerp(_impact,.55)
	match move:
		0, 1:
			var path:=PackedVector3Array()
			for k in 25:
				var u:=k/24.
				path.append(_origin.lerp(_impact,u)+side*(u-.5)*(0.85 if move==1 else 0.45)+Vector3(0.,(u-.35)*(1.05 if move==1 else 0.25),0.))
			_band(path,.16,blu,9,.15,true)
			_band(path,.05,gld,7,0.,true)
		2:
			_arc(_impact,.92,gld,.095,5,.2,true)
			_arc(_impact,.65,blu,.065,5,-.2)
		_:
			# Heavy Gavel Verdict slam!
			_band([_impact+Vector3(0,1.75,0),_impact],.24,gld,7,0.,true)
			_arc(Vector3(_impact.x,.12,_impact.z),1.52,blu,.15,2)
			_arc(Vector3(_impact.x,.16,_impact.z),1.05,ora,.08,2)
			_star(_impact,1.02,gld,4)

func _candlestick_wave()->void:
	var blu:=Color("3b82ff")
	var gld:=Color("ffc145")
	var ora:=Color("f0682c")
	var dir:=(_impact-_origin).normalized()
	var side:=dir.cross(Vector3.UP).normalized()
	# Ascending candlestick bars surging from UEL to target
	for i in 6:
		var f:=float(i+1)/6.
		var p:=_origin.lerp(_impact,f)+side*sin(i*1.7)*.24
		p.y=0.14
		var h:=0.65+0.26*i
		var col:=ora if i<2 else (blu if i<5 else gld)
		_band([p,p+Vector3.UP*h],.16,col,7,float(i)*.25)
		_band([p,p+Vector3.UP*(h+.38)],.035,WHITE,7,float(i)*.25)
	_band([_origin+Vector3(0,-.2,0),_impact+Vector3(0,.65,0)],.12,gld,7,0.,true)
	_arc(_impact,1.18,blu,.12,5,.3)

func _scales_verdict()->void:
	var gld:=Color("ffc145")
	var blu:=Color("3b82ff")
	_arc(_impact,1.15,gld,.11,5,.25,true)
	_arc(_impact,.78,blu,.08,5,-.3)
	_band([_impact+Vector3(-.82,.35,0),_impact+Vector3(.82,.35,0)],.09,gld,4)
	_band([_impact+Vector3(0,-.55,0),_impact+Vector3(0,.72,0)],.09,WHITE,4)
	_star(_impact,1.12,gld,4)

func _cargo_drop_fx()->void:
	var teal:=Color("00e8b2")
	var ora:=Color("ff7e29")
	_band([_origin,_impact],.34,teal,7,0.,true)
	_band([_origin,_impact],.12,ora,7,0.,true)
	_arc(_impact,1.45,teal,.15,2)
	_arc(_impact+Vector3.UP*.08,1.02,ora,.08,2)
	_star(_impact,.88,ora,4)

func _cargo_boom_fx()->void:
	var teal:=Color("00e8b2")
	var ora:=Color("ff7e29")
	_band([_origin,_impact+Vector3.UP*1.2],.48,ora,7,0.,true)
	_band([_origin,_impact+Vector3.UP*1.5],.24,WHITE,7,0.,true)
	for i in 3:
		_arc(_origin+Vector3.UP*(.06*i),1.2+i*.68,ora if i%2==0 else teal,.16-.03*i,2)
	for j in 10:
		var a:=j*TAU/10.
		var d:=Vector3(cos(a),.55+_rng.randf()*.6,sin(a)).normalized()
		_band([_origin+d*.25,_origin+d*1.85],.11,teal if j%2==0 else ora,7,float(j),true)
	_star(_origin+Vector3.UP*.8,1.45,ora,4)

func _candle_pillar_fx()->void:
	var blu:=Color("3b82ff")
	var gld:=Color("ffc145")
	var ora:=Color("f0682c")
	var h:float = maxf(1.2, _impact.y - _origin.y)
	var col:Color = gld if h > 2.0 else (blu if h > 1.6 else ora)
	# Vertical glowing candlestick body + upper/lower wicks + base ripple
	_band([_origin,_origin+Vector3.UP*h],.32,col,7,0.,false)
	_band([_origin,_origin+Vector3.UP*(h+.55)],.065,WHITE,7,0.,true)
	_arc(_origin,1.05,col,.12,2)
	if h > 2.0:
		_star(_origin+Vector3.UP*h,1.15,gld,4)

func _contract_stamp_fx()->void:
	var gld:=Color("ffc145")
	var blu:=Color("3b82ff")
	_band([_origin,_impact],.18,gld,7,0.,true)
	_arc(_impact,1.08,gld,.11,5,.4)
	_arc(_impact,.82,blu,.09,5,-.4,true)
	_band([_impact+Vector3(-.68,.24,0),_impact+Vector3(.68,.24,0)],.07,gld,4)

func _contract_breach_fx()->void:
	var gld:=Color("ffc145")
	var ora:=Color("f0682c")
	var blu:=Color("3b82ff")
	_arc(_impact,1.55,gld,.18,2)
	_arc(_impact,1.18,blu,.11,5,.5,true)
	for j in 8:
		var a:=j*TAU/8.
		var d:=Vector3(cos(a),.35,sin(a)).normalized()
		_band([_impact+d*.2,_impact+d*1.65],.095,ora if j%2==0 else gld,7,float(j),true)
	_star(_impact,1.4,gld,4)

func _dash(school:String,arrival:bool)->void:
	match school:
		"hcmut":
			jet_actor=get_parent().player
			_duration=.23
			for s in [-1.,1.]:
				var p:=Vector3(.39*s,1.34,-.09)
				for j in 7:
					var dir:=Vector3(.29*sin(j),.2*cos(j),-1.)
					_band([p,p+dir*.47,p+dir*1.41],.11,ICE if j%2 else AZURE,7,j*.38,true)
				for j in 9:
					var dir:=Vector3(s*_rng.randf(),.46+_rng.randf()*.48,-.88)
					_band([Vector3.ZERO,dir*.15,dir*.27],.13,Color("ad9d85"),3,.04,true,dir)
		"ussh":
			for j in 3:
				var path:=PackedVector3Array()
				for k in 32:
					var t:=k/31.
					path.append(Vector3(sin(t*5.7+j*.37)*.47,.84+.33*cos(t*6.)+.064*j,t*2.76))
				_band(path,.147 if j==0 else .048,VERMILION if j!=1 else GOLD,7,0,true)
			_petals(Vector3(0,.64,.72),22)
		"uel":
			for j in 3:
				var path:=PackedVector3Array()
				for k in 20:
					var t:=k/19.
					path.append(Vector3((j-1)*.32,.55+.95*t+.18*sin(t*12.),t*2.55))
				_band(path,.11 if j==1 else .055,Color("ffc145") if j==1 else Color("3b82ff"),7,float(j),true)
			_arc(Vector3(0,.9,.5),0.72,Color("ffc145"),.06,5,.3,true)
		"hcmus":
			for j in 33:
				var p:=Vector3(sin(j*2.4)*.36,.16+j*.064,cos(j*2.4)*.33)
				var dir:=Vector3(sin(j*2.4),cos(j*1.56),.66)
				_band([p,p+dir*.07,p+dir*.19],.063,MINT if j%2 else ICE,19 if not arrival else 20,j*.72,true,dir)
		"uit":
			_pixels(Vector3(0,1.24,.78),24)
			for j in 11:
				var p:=Vector3(sin(j)*.39,.27+j*.135,cos(j*1.6)*.32)
				_band([p,p+Vector3.BACK*1.37,p+Vector3.BACK*2.73],.037,INDIGO,15,float(j),true)
		"uth":
			for j in 6:
				var z:=0.4+j*0.42
				var y:=0.32+0.18*j
				_band([Vector3(-.45,y,z-.22),Vector3(0.,y,z+.22),Vector3(.45,y,z-.22)],.085,Color("ff8432") if j%2==0 else Color("00e8b2"),7,float(j))
			for s in [-1.,1.]:
				_band([Vector3(s*.36,.6,0.),Vector3(s*.36,.6,2.6)],.07,Color("00e8b2"),7,s,true)

