class_name ProCombatCamera
extends Node3D

# The parent owns the gameplay yaw (also used for the joystick). All lens
# offsets, shake and roll are local to its child and cannot steer the actor.
const BASE_FOV:=44.
const HIT_END:=.405
var _yaw_speed:=0.
var _pitch_speed:=0.
var _radius_speed:=0.
var _center:=Vector3.ZERO
var _velocity:=Vector3.ZERO
var _size:=Vector2.ZERO
var _safe_center:=0.
var _half_frame:=0.
var _hit_age:=1.
var _impact_roll:=0.
var _focus:=Vector3.ZERO
var _lock_on:=false
var _punch:=0.
var _roll:=0.
var _clearance:=0.
var _bias:=0.
var _framed:=false


var enabled := false
var manual:=0.
var filming:=false
var distance:=4.6
var yaw := -0.40
var pitch := -0.28

var _touch_index := -1
var _mouse_drag := false
var _camera: Camera3D
var _gallery_tween: Tween
var _kick := 0.0
var _shake_time := 0.0
var _toward:=1.
# Closed-form critically damped spring. One update returns position and velocity.
static func spring(x:float,v:float,target:float,k:float,dt:float)->Vector2:
	var h:=x-target
	var c:=v+k*h
	var e:=exp(-k*dt)
	return Vector2(target+(h+c*dt)*e,(v-k*c*dt)*e)

func strike(axis:Vector3,force:float,degrees:float,point:=Vector3.INF)->void:
	if not enabled or filming: return
	impact(force,axis)
	var side:=1. if _toward>=0. else -1.
	_hit_age=0.
	_lock_on=point.is_finite()
	if _lock_on: _focus=point
	_impact_roll=side*deg_to_rad(clampf(degrees,-4.5,4.5))
	_punch=1. if degrees!=0. else .52

func punch_out()->void:
	strike(global_basis.x,.069,2.7)


func _ready() -> void:
	_camera = Camera3D.new()
	_camera.cull_mask = 1
	_camera.position.z = 6.4
	_camera.fov = 49.0
	add_child(_camera)
	_camera.make_current()
	_apply_rotation()


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or filming:
		return
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse_drag = event.pressed
	elif event is InputEventMouseMotion and _mouse_drag:
		_orbit(event.relative)
	elif event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_orbit(event.relative)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed and event.index == _touch_index:
		_touch_index = -1
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_mouse_drag = false


func reset_view() -> void:
	if _gallery_tween:
		_gallery_tween.kill()
	_kick = 0
	_yaw_speed=0.
	_pitch_speed=0.
	_radius_speed=0.
	_velocity=Vector3.ZERO
	_hit_age=1.
	_lock_on=false
	_framed=false
	_size=Vector2.ZERO
	_roll=0.
	_clearance=0.
	_bias=0.
	_camera.position.x=0.
	_camera.rotation.z=0.
	_camera.h_offset = 0
	_camera.v_offset = 0
	manual=0.
	filming=false
	distance=4.6
	_camera.fov=44.0 if enabled else 49.
	_camera.position.z = distance if enabled else 3.5
	yaw = -0.40
	pitch = -0.134 if enabled else -0.28
	_touch_index = -1
	_mouse_drag = false
	_apply_rotation()


func frame_uniform(view := 0, animate := false) -> void:
	var distance: float = [2.52,1.02,3.90][view]
	var target: float = [1.44,1.98,.96][view]
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var lateral := distance*0.355 + (aspect-1.778)*distance*0.105
	var aim := Vector3.UP*target - basis.x*lateral
	if _gallery_tween:
		_gallery_tween.kill()
	if not animate:
		_camera.position.z = distance
		position = aim
		return
	_gallery_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_gallery_tween.tween_property(self,"position",aim,.32)
	_gallery_tween.tween_property(_camera,"position:z",distance,.32)


func gameplay_camera() -> Camera3D:
	return _camera


func impact(strength: float, axis:=Vector3.RIGHT) -> void:
	_toward=clampf(axis.dot(global_basis.x),-1.,1.)
	_shake_time = 0.0
	_kick = strength


func _lens(delta:float)->float:
	_hit_age=minf(1.,_hit_age+delta)
	var t:=_hit_age
	# Tighten inside hitstop, then give the knockback room on release.
	var squeeze:=smoothstep(0.,.033,t)*(1.-smoothstep(.034,.124,t))
	var rebound:=smoothstep(.034,.124,t)*(1.-smoothstep(.124,HIT_END,t))
	var wish:=_impact_roll*smoothstep(0.,.069,t)*(1.-smoothstep(.082,.41,t))
	_roll=lerpf(_roll,wish,1.-exp(-delta*58.))
	_camera.rotation.z=_roll
	var focus_amount:=smoothstep(.0,.068,t)*(1.-smoothstep(.085,.345,t)) if _lock_on else 0.
	_camera.fov=BASE_FOV+_punch*(4.*rebound-3.*squeeze)
	if _kick>0.:
		_shake_time+=delta
		var shake:=_kick*exp(-_shake_time*14.)*(1.-smoothstep(.125,.255,_shake_time))
		_camera.h_offset=_toward*shake*(sin(_shake_time*54.)+.28*sin(_shake_time*28.))
		_camera.v_offset=.53*shake*sin(_shake_time*37.)
		if _shake_time>=.255: _kick=0.
	return focus_amount

# Continue damping through the KO overlay even when simulation has stopped.
func _process(delta:float)->void:
	if enabled and not filming:
		var stage=get_parent()
		var live:bool=is_instance_valid(stage.duel) and not stage.duel.over
		if live:
			var turn_x:=0.0
			var turn_y:=0.0
			if Input.is_physical_key_pressed(KEY_Q): turn_x-=1.0
			if Input.is_physical_key_pressed(KEY_E): turn_x+=1.0
			var rx:=Input.get_joy_axis(0,JOY_AXIS_RIGHT_X)
			var ry:=Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y)
			if absf(rx)>0.18: turn_x+=rx
			if absf(ry)>0.18: turn_y+=ry
			if absf(turn_x)>0.01 or absf(turn_y)>0.01:
				_orbit(Vector2(turn_x,turn_y)*delta*340.0)
	if enabled and _framed and not filming and (_hit_age<.52 or _kick>0.):
		var stage=get_parent()
		if is_instance_valid(stage.duel) and stage.duel.over: _lens(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_touch_index = -1
		_mouse_drag = false


func _orbit(relative: Vector2) -> void:
	manual=2.2
	_yaw_speed=0.
	_pitch_speed=0.
	yaw = wrapf(yaw - relative.x * 0.006, -PI, PI)
	pitch = clampf(pitch - relative.y * 0.006, -1.14, -0.06)
	_apply_rotation()


func _apply_rotation() -> void:
	rotation = Vector3(pitch, yaw, 0)

# Work in logical canvas pixels. Avoid the actual button discs rather than
# assuming a 16:9 handset. On resize the same geometry is used as input.
func _measure(ui)->void:
	_size=ui.size
	if _size.x<1.: _size=get_viewport().get_visible_rect().size
	var left:float=ui.stick_center().x+ui.STICK_RADIUS+12.
	var right:=_size.x
	var btn_r:float=ui.button_radius() if ui.has_method("button_radius") else ui.BUTTON_RADIUS
	for i in ui.ACTIONS.size():
		right=minf(right,ui.button_center(i).x-btn_r-8.)
	_safe_center=(left+right)*.5
	_half_frame=maxf(120.,(right-left)*.5)

func _arc(diff:Vector3,gap:float,dt:float,first:bool)->void:
	manual=maxf(0.,manual-dt)
	if manual>0. or _touch_index>=0 or _mouse_drag: return
	# An unoriented line has two valid normals. Unwrap around the current
	# yaw, never around world zero. At a crossover keep the last good axis.
	if gap>.46:
		var angle:=atan2(-diff.z,diff.x)
		var error:=wrapf(angle-yaw,-PI*.5,PI*.5)
		if absf(error)>1.38 and absf(_yaw_speed)>.45 and error*_yaw_speed<0.:
			error-=signf(error)*PI
		var turn:=spring(0.,_yaw_speed,error*smoothstep(.006,.067,absf(error)),12.8,dt)
		var limit:=lerpf(1.14,3.8,smoothstep(.46,2.15,gap))
		yaw+=error if first else clampf(turn.x,-limit*dt,limit*dt)
		_yaw_speed=0. if first else clampf(turn.y,-limit,limit)
	else:
		_yaw_speed*=exp(-dt*24.)
	var edge:=Vector2(_center.x+basis.z.x*distance,_center.z+basis.z.z*distance).length()
	var desired:=-.108-.105*smoothstep(2.7,7.2,gap)-.087*smoothstep(7.15,8.8,edge)
	var y:=spring(pitch,_pitch_speed,desired,10.,dt)
	pitch=desired if first else y.x
	_pitch_speed=0. if first else y.y
	_apply_rotation()

# Distance required to fit both feet and head plus a shoulder margin. Bounded
# correction also protects a fighter during a teleport or a sudden jump.
func _fit(body,center:Vector3,lens:Basis,focal:float)->float:
	var local:Vector3=lens.transposed()*(body.position-center)
	var top:=local+lens.transposed()*Vector3.UP*2.29
	var fit:=0.
	for i in 2:
		var p:=top if i else local
		var w:=_half_frame-absf(_bias)*absf(p.z)/maxf(3.,distance)
		var edge:float=(absf(p.x)+.43)*focal/maxf(100.,w)
		var h:=maxf(.1,p.y if i else -p.y)
		var vertical:=h*focal/(_size.y*(.304 if i else .395))
		fit=maxf(fit,p.z+maxf(edge,vertical))
	return fit

func track(a,b,dt:float,first:bool,ui)->void:
	if _size!=ui.size: _measure(ui)
	first=first or not _framed
	_framed=true
	var focus:=_lens(dt)
	var diff:Vector3=b.position-a.position
	diff.y=0.
	var gap:=diff.length()
	var high:=maxf(a.height,b.height)
	var aim:Vector3=a.position.lerp(b.position,.45)
	aim.y=1.345+.46*high+.065*smoothstep(3.,7.,gap)
	if first or _center.distance_squared_to(aim)>23.:
		_center=aim
		_velocity=Vector3.ZERO
	else:
		var k:=19.
		var h:=_center-aim
		var c:=_velocity+k*h
		var decay:=exp(-k*dt)
		_center=aim+(h+c*dt)*decay
		_velocity=(_velocity-k*c*dt)*decay
	_arc(diff,gap,dt,first)
	var lens:=basis*_camera.basis
	_bias=_size.x*.5-_safe_center
	var focal:=_size.y*.5/tan(deg_to_rad(_camera.fov*.5))
	var base_focal:=_size.y*.5/tan(deg_to_rad(BASE_FOV*.5))
	var boom:=maxf(4.82+.46*high+.36*absf(diff.dot(basis.z)),(.55*gap+.64)*base_focal/_half_frame)
	var move:=spring(distance,_radius_speed,boom,16. if boom>distance else 9.,dt)
	distance=boom if first else move.x
	_radius_speed=0. if first else move.y
	var center:=_center
	if focus>0.:
		var offset:=(_focus-center).limit_length(.88)
		center+=offset*focus*.34
	var safe:=maxf(_fit(a,center,lens,focal),_fit(b,center,lens,focal))
	# Dampen the release of the fit constraint, so a sudden change of
	# direction does not make the lens bounce straight back in.
	var requested:=distance*(1.-.12*focus)
	_clearance=maxf(safe-requested,maxf(0.,_clearance-dt*4.8))
	var radius:=requested+_clearance
	position=center+lens.x*(_bias*radius/focal)
	_camera.position.z=radius
