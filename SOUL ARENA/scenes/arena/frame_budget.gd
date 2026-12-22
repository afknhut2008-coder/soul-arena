extends RefCounted

# One slow frame on scene entry must not keep reducing resolution. Measure
# elapsed wall time in windows and require several stable seconds to step up.
const LEVELS:=[1.,.85,.72,.60]
const Settings=preload("res://data/settings.gd")
var enabled:=OS.has_feature("mobile") or OS.has_feature("web") or OS.has_environment("ARENA_MOBILE")
var quality_override:=0 # 0=Auto, 1=Low, 2=Medium, 3=High
var level:=0
var good:=0.
var bad:=0.
var elapsed:=0.
var frames:=0
var last:=0
var fps:=0.
var cooldown:=1.
var view:Viewport
var world:Environment
var scale:=1.
var fighting:=false
var display
var heat:=-1
var floor_level:=0
var poll_in:=0.
var cooled:=0.
var warm:=0.
var heat_limit:=60
var refresh_guard:=false

func connect_android()->void:
	if not Engine.has_singleton("AndroidRuntime"): return
	var runtime=Engine.get_singleton("AndroidRuntime")
	display=JavaClassWrapper.wrap("org.soularena.mobile.ArenaDisplay")
	if display:
		display.attach(runtime.getActivity())
		print("ArenaDisplay connected, thermal ",display.thermal())

# Hold the lower workload through transient dips in reported heat.
func thermal_sample(status:int,seconds:float)->bool:
	heat=status
	var old_floor:=floor_level
	var old_cap:=heat_limit
	var required:=clampi(status-1,0,3)
	if required>=floor_level:
		floor_level=required
		cooled=0.
	else:
		cooled+=seconds
		if cooled>=24.:
			floor_level-=1
			cooled=0.
	warm=warm+seconds if status>=3 else maxf(0.,warm-seconds*2.)
	if status>=4: heat_limit=30
	elif warm>=12.: heat_limit=45
	elif floor_level<2 and warm<=0.: heat_limit=60
	elif heat_limit==30 and status<4: heat_limit=45
	if level<floor_level:
		level=floor_level
		good=0.
		bad=0.
		return true
	return old_cap!=heat_limit or old_floor!=floor_level

func setup(viewport:Viewport,env:Environment)->void:
	view=viewport
	world=env
	if enabled:
		if OS.has_feature("mobile") and not OS.has_feature("web"):
			Engine.max_fps=60
		view.msaa_3d=Viewport.MSAA_DISABLED
		if OS.has_feature("android"): connect_android()
		view.size_changed.connect(apply_quality)
		apply_quality()

func cap()->int:
	if not fighting: return 30
	if heat_limit<60: return heat_limit
	# On a 60 Hz surface Android schedules a frame callback. A second
	# 16.7ms sleep can miss a slot. Use a safety ceiling when callbacks exceed 60 Hz.
	return 0 if display and not refresh_guard and absf(DisplayServer.screen_get_refresh_rate()-60.)<1. else 60

func set_fighting(active:bool)->void:
	if not OS.has_feature("android"): return
	fighting=active
	Engine.max_fps=cap()
	if active: print("ArenaDisplay refresh ",DisplayServer.screen_get_refresh_rate()," engine cap ",Engine.max_fps)
	# A menu sample must not count as a slow window on the next round.
	last=0
	frames=0
	elapsed=0.
	bad=0.
	good=0.
	cooldown=1.
	# Start in a measured mobile budget before the first combo.
	level=maxi(floor_level,2) if active else floor_level
	apply_quality()

func set_quality_mode(mode:int)->void:
	quality_override=clampi(mode,0,3)
	if quality_override==1: level=3
	elif quality_override==2: level=maxi(floor_level,1)
	elif quality_override==3: level=floor_level
	if is_instance_valid(view) and is_instance_valid(world):
		apply_quality()

func apply_quality()->void:
	# Budget the 3D render target only. Canvas controls stay full resolution.
	var effective_level:=level
	if quality_override==1: effective_level=3
	elif quality_override==2: effective_level=maxi(floor_level,1)
	elif quality_override==3: effective_level=floor_level
	var pixels:=float(view.get_visible_rect().size.x)*view.get_visible_rect().size.y if OS.has_feature("android") else float(view.get_texture().get_height())*view.get_texture().get_width()
	var target_px:=1360.*765. if OS.has_feature("android") else 1920.*1080.
	var base:=clampf(sqrt(target_px/maxf(pixels,1.)),.56 if OS.has_feature("android") else .85,1.)
	if quality_override==1:
		scale=minf(base,.58)
	elif quality_override==3 and floor_level==0:
		scale=1.
	else:
		scale=minf(base,LEVELS[effective_level])
	view.scaling_3d_scale=scale
	view.mesh_lod_threshold=[2.25,3.,4.,5.][effective_level]
	if quality_override==1:
		world.glow_enabled=false
	elif quality_override==3 and not OS.has_feature("mobile") and not OS.has_feature("web"):
		world.glow_enabled=true
	else:
		world.glow_enabled=effective_level<2 and not OS.has_feature("mobile") and not OS.has_feature("web")

func measure(can_change:bool)->void:
	var now:=Time.get_ticks_usec()
	if last>0:
		var seconds:=(now-last)*.000001
		if display:
			poll_in-=seconds
			if poll_in<=0.:
				poll_in=2.
				var changed:=thermal_sample(display.thermal(),2.)
				if changed or Engine.max_fps!=cap():
					Engine.max_fps=cap()
					apply_quality()
					print("ArenaDisplay heat ",heat," cap ",Engine.max_fps," scale ",scale)
		if seconds>0. and seconds<.25 and window(seconds,enabled and can_change and quality_override==0):
			apply_quality()
	last=now

func window(dt:float,adapt:bool)->bool:
	elapsed+=dt
	frames+=1
	cooldown=maxf(0.,cooldown-dt)
	if elapsed<.65: return false
	fps=frames/elapsed
	if fighting and fps>63. and not refresh_guard:
		refresh_guard=true
		Engine.max_fps=cap()
	var delta:=elapsed
	elapsed=0.
	frames=0
	if not adapt or cooldown>0.:
		bad=0.
		good=0.
		return false
	bad=bad+delta if fps<heat_limit*.95 else 0.
	good=good+delta if fps>58.8 else 0.
	if bad>=1.25 and level<LEVELS.size()-1:
		level+=1
	elif good>=6. and level>floor_level:
		level-=1
	else:
		return false
	cooldown=1.5
	good=0.
	bad=0.
	return true
