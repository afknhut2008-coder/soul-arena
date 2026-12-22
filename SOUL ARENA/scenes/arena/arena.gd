extends Node3D

const OrbitCamera = preload("res://scenes/arena/orbit_camera.gd")
const Fighter = preload("res://scenes/arena/fighter.gd")
const Settings = preload("res://data/settings.gd")
const ArtPack = preload("res://data/art_pack.gd")

var budget:=preload("res://scenes/arena/frame_budget.gd").new()
var orbit: OrbitCamera
var fighter: Fighter
var _floor_material := ShaderMaterial.new()
var _skyline := ShaderMaterial.new()
var _energy_material: StandardMaterial3D
const TouchControls = preload("res://scenes/touch_controls.gd")
var controls: TouchControls
const Duel = preload("res://scenes/arena/duel.gd")
var duel: Duel
var _pillars: Array[MeshInstance3D] = []
var _arena_rings: Array[MeshInstance3D] = []
var _manual_turn := 0.0
var _previous_yaw := 0.0
var _first_frame := true
var _hud_time:=0.
var cut=preload("res://scenes/arena/finale.gd").new()
const CUES:={
	"hcmut":preload("res://data/audio/hcmut.wav"),
	"ussh":preload("res://data/audio/ussh.wav"),
	"hcmus":preload("res://data/audio/hcmus.wav"),
	"uit":preload("res://data/audio/uit.wav"),
	"uth":preload("res://data/audio/hcmut.wav"),
	"uel":preload("res://data/audio/hcmus.wav"),
	"parry":preload("res://data/audio/parry.wav"),
	"clash":preload("res://data/audio/clash.wav")}
const HITS:={
	"whoosh":preload("res://data/audio/neon_whoosh.wav"),
	"hit1":preload("res://data/audio/neon_hit1.wav"),
	"hit2":preload("res://data/audio/neon_hit2.wav"),
	"hit3":preload("res://data/audio/neon_hit3.wav"),
	"parry":preload("res://data/audio/neon_parry.wav"),
	"break":preload("res://data/audio/neon_break.wav"),
	"glitch":preload("res://data/audio/neon_glitch.wav"),
	"ultimate":preload("res://data/audio/neon_ultimate.wav"),
	"fight":preload("res://data/audio/fight_gong.wav"),
	"ko_slam":preload("res://data/audio/ko_slam.wav"),
	"pickup":preload("res://data/audio/pickup_chime.wav"),
	"tag":preload("res://data/audio/tag_whoosh.wav"),
"swing":preload("res://data/audio/swing.wav"),"jab":preload("res://data/audio/jab.wav"),"smash":preload("res://data/audio/smash.wav"),"guard":preload("res://data/audio/guard.wav")}
var channels:Array[AudioStreamPlayer]=[]
var next_channel:=0
var pulse:=OmniLight3D.new()
var decay:=0.
var gain:=0.
var accent_left:=0.
var accent_duration:=0.
var accent_tint:=Color.WHITE
var cue:=AudioStreamPlayer.new()
var bgm:=AudioStreamPlayer.new()
const SCORE=preload("res://data/audio/arena_bgm.wav")
const BGM_TRACKS := [
	preload("res://data/audio/bgm_night.wav"),
	preload("res://data/audio/bgm_hoda.wav"),
	preload("res://data/audio/bgm_cyber.wav"),
	preload("res://data/audio/bgm_boss.wav"),
]
var _bgm_index := -1
var replay = preload("res://scenes/arena/ko_replay.gd").new()
var tap_time:=0.
var _cover:=CanvasLayer.new()
var warming:=false
var sky_paint:ShaderMaterial
var environment:Environment
var portrait := preload("res://scenes/arena/resonance.gd").new()
var stage_theme := 0
var _key_light: DirectionalLight3D
var _kicker_light: DirectionalLight3D
var _flash_layer := CanvasLayer.new()
var _flash_mat := ShaderMaterial.new()
var _ko_layer := CanvasLayer.new()
var _ko_banner: Control
var _impact_left := 0.0
var _impact_dur := 0.06
var _shock_left := 0.0
var _shock_dur := 0.28
var _shock_center := Vector2(0.5, 0.5)
var _shock_tint := Color("71deff")
var _ko_drama := 0.0
var _ko_tint := Color.WHITE
var _victory_cam := false
var _crack_pos := Vector2.ZERO
var _crack_left := 0.0
var _crack_radius := 2.0
var _crack_color := Color("45b4ff")
var _deadline_blend := 0.0
var _energy_target := Color("45b4ff")
var _pillar_dark_mat: StandardMaterial3D
var _pillar_trim_mat: StandardMaterial3D
var _motes: MultiMeshInstance3D
var _mote_mat: ShaderMaterial
var _mote_seeds: Array[Vector4] = []
var _mote_clock := 0.0
var _spotlights: Array[MeshInstance3D] = []
var _spotlight_mat: ShaderMaterial
var _holo_root: Node3D
var _holoboard: Label3D
var _holo_sub: Label3D
var _holo_panel: MeshInstance3D
var _sky_ref: Sky
var _pano_mat: PanoramaSkyMaterial
var _day_sky_mat: ProceduralSkyMaterial
var _skyline_mesh: MultiMeshInstance3D
var _bkb6_props: Node3D
var _gym_props: Node3D


class _KoBurst extends Control:
	var host
	func _draw() -> void:
		if host:
			host._draw_ko_burst(self)


func _ready() -> void:
	var atmosphere := WorldEnvironment.new()
	atmosphere.environment = Environment.new()
	var sky := Sky.new()
	_sky_ref = sky
	_pano_mat = PanoramaSkyMaterial.new()
	_pano_mat.filter = true
	_day_sky_mat = ProceduralSkyMaterial.new()
	_day_sky_mat.sky_top_color = Color("1f7de0")
	_day_sky_mat.sky_horizon_color = Color("c2e4ff")
	_day_sky_mat.ground_bottom_color = Color("3c6b3a")
	_day_sky_mat.ground_horizon_color = Color("99cb8f")
	var sunset := ShaderMaterial.new()
	sky_paint=sunset
	sunset.shader = preload("res://scenes/arena/dusk_lite.gdshader") if budget.enabled else preload("res://scenes/arena/dusk.gdshader")
	if budget.enabled:
		sky.radiance_size=Sky.RADIANCE_SIZE_32
		atmosphere.environment.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	sky.sky_material = sunset
	atmosphere.environment.sky = sky
	atmosphere.environment.background_mode = Environment.BG_SKY
	atmosphere.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	atmosphere.environment.tonemap_exposure = 0.79
	atmosphere.environment.glow_enabled = true
	atmosphere.environment.glow_intensity = 0.47
	atmosphere.environment.glow_hdr_threshold = 1.15
	atmosphere.environment.adjustment_enabled = not budget.enabled
	atmosphere.environment.adjustment_contrast = 1.065
	atmosphere.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.environment.ambient_light_color = Color("b9cbeb")
	atmosphere.environment.ambient_light_energy = 0.47
	# The mobile skyline shades distance per vertex instead of fogging every pixel.
	atmosphere.environment.fog_enabled = not budget.enabled
	atmosphere.environment.fog_light_color = Color("555a8c")
	atmosphere.environment.fog_density = 0.007
	atmosphere.environment.fog_sky_affect = 0.055
	Settings.load_config()
	environment=atmosphere.environment
	add_child(atmosphere)
	budget.setup(get_viewport(),environment)
	budget.set_quality_mode(Settings.quality)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, -51, 0)
	key.light_color = Color("ffedd7")
	key.light_energy = 0.95
	key.shadow_enabled = not budget.enabled
	_key_light = key
	add_child(key)
	var kicker := DirectionalLight3D.new()
	kicker.rotation_degrees = Vector3(-18, 145, 0)
	kicker.light_color = Color("6eacff")
	kicker.light_energy = 0.84
	kicker.light_specular = 0.1
	_kicker_light = kicker
	add_child(kicker)
	if not budget.enabled:
		var fill := DirectionalLight3D.new()
		fill.rotation_degrees = Vector3(-22,64,0)
		fill.light_color = Color("ffb79c")
		fill.light_energy = .24
		fill.light_specular = .08
		add_child(fill)

	_build_platform()
	fighter = Fighter.new()
	fighter.name = "Fighter"
	fighter.rotation.y = -0.20
	add_child(fighter)
	orbit = OrbitCamera.new()
	orbit.name = "OrbitCamera"
	orbit.position.y = 1.12
	add_child(orbit)
	add_child(portrait)
	add_child(cut)
	add_child(cue)
	add_child(replay)
	_flash_layer.layer = 0
	add_child(_flash_layer)
	var flash_rect := ColorRect.new()
	flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_mat.shader = preload("res://scenes/arena/impact_flash.gdshader")
	flash_rect.material = _flash_mat
	_flash_layer.add_child(flash_rect)
	_flash_layer.hide()
	_ko_layer.layer = 25
	add_child(_ko_layer)
	_ko_banner = _KoBurst.new()
	_ko_banner.host = self
	_ko_banner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ko_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ko_layer.add_child(_ko_banner)
	_ko_layer.hide()
	_cover.layer=80
	add_child(_cover)
	var matte:=ColorRect.new()
	matte.color=Color("091126")
	matte.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_cover.add_child(matte)
	matte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cover.hide()
	add_child(bgm)
	bgm.stream=SCORE
	bgm.volume_db=-20.
	pulse.shadow_enabled=false
	for i in 5:
		var track:=AudioStreamPlayer.new()
		add_child(track)
		channels.append(track)
	pulse.visible=false
	pulse.omni_range=4.25
	add_child(pulse)


func present(data: Dictionary, interactive: bool, opponent:Dictionary={},slot:=0) -> void:
	accent_left=0.
	warming=false
	_cover.hide()
	orbit.gameplay_camera().cull_mask=1
	if not cut.active: cut.overlay.hide()
	for batch in cut.bursts.values(): batch.hide()
	clear_cut()
	portrait.finish(orbit.gameplay_camera())
	if is_instance_valid(duel):
		fighter.avatar._rival = null
		remove_child(duel)
		duel.queue_free()
		duel = null
	controls = null
	budget.set_fighting(interactive)
	if interactive and DisplayServer.get_name()!="headless":
		if not bgm.playing: bgm.play()
	elif bgm.playing: bgm.stop()
	fighter.avatar.showcase = not interactive
	fighter.reset_motion()
	for pillar in _pillars:
		pillar.visible = true
	fighter.apply_profile(data)
	_energy_material.albedo_color = data.color
	_energy_material.emission = data.color
	_energy_target = data.color
	_floor_material.set_shader_parameter("glow_tint", data.color)
	_floor_material.set_shader_parameter("crack", Vector4.ZERO)
	_crack_left = 0.0
	_ko_drama = 0.0
	_victory_cam = false
	_impact_left = 0.0
	_shock_left = 0.0
	_deadline_blend = 0.0
	_flash_layer.hide()
	_ko_layer.hide()
	if is_instance_valid(replay):
		replay.clear()
	bgm.pitch_scale = 1.0
	select_bgm(false)
	set_stage_theme(stage_theme)
	_skyline.set_shader_parameter("gallery",not interactive)
	orbit.enabled = interactive
	orbit.reset_view()
	if not interactive:
		if is_instance_valid(_holoboard):
			_holoboard.text = "SOUL ARENA · CYBER"
		if is_instance_valid(_holo_sub):
			_holo_sub.text = "ĐẤU TRƯỜNG SỐ 3D"
		fighter.avatar.rig.get_node("Costume").lod_bias=1.
		orbit.yaw = -0.34
		orbit.position = Vector3(-1.15, 1.38, -0.40)
		orbit.rotation.x = -0.055
		orbit.rotation.y = orbit.yaw
	else:
		orbit.position = Vector3(0, 1.12, 0)
		_first_frame = true
		_manual_turn = 0.0
		_previous_yaw = orbit.yaw
		fighter.rotation.y = orbit.yaw + PI
		duel = Duel.new() if opponent.is_empty() else preload("res://net/versus.gd").new()
		add_child(duel)
		duel.setup(fighter, data,opponent)
		if not opponent.is_empty():
			duel.local_slot=slot
			duel.configure()
			if slot==1: orbit.yaw=PI-.35
		duel.warm_sign()
		duel.cpu.warm_sign()
		for actor in [fighter,duel.rival]:
			actor.impact_camera=orbit
			actor.avatar.relics.warm(actor.avatar)
		if budget.enabled:
			for actor in [fighter,duel.rival]:
				actor.avatar.rig.get_node("Costume").lod_bias=.57
		fighter.reset_physics_interpolation()
		duel.rival.reset_physics_interpolation()
		for side in [duel,duel.cpu]:
			side.reserve_effects()
		if DisplayServer.get_name()!="headless":
			_prime(duel)

# Submit the actual materials once behind an opaque canvas. A hidden 3D
# node would be culled, so hide only after the renderer consumes the frame.
func _prime(match_state:Duel)->void:
	warming=true
	_cover.show()
	cut.overlay.show()
	cut.grade.set_shader_parameter("phase",.48)
	cut.grade.set_shader_parameter("aspect",get_viewport().get_visible_rect().size.aspect())
	var normal:=orbit.gameplay_camera()
	var saved_mask:=normal.cull_mask
	normal.cull_mask=3
	portrait.global_transform=normal.global_transform
	portrait.show()
	pulse.show()
	for side in [match_state,match_state.cpu]:
		# Decode each fighter's banner before the first cinematic frame.
		ArtPack.cutin(side.profile.id)
		var av=side.player.avatar
		av.status(side)
		var batch=cut.prepare(side)
		batch.start(side,side.rival.global_position,normal.global_position)
		batch.show()
		batch.animate(.706)
		side._seal.show()
		side._seal.pixel_size=.002
		side._seal.position=side.player.position+Vector3.UP*.08
		av.relics._snapshot(av)
		av.relics.shield.show()
		for marker in av.status_nodes: marker.show()
		for trail in av.ribbons:
			trail.history.fill(side.player.position+Vector3.UP)
			trail.material.set_shader_parameter("points",trail.history)
			trail.material.set_shader_parameter("last",2)
			trail.show()
		side.arc.fire(3,true)
		for ring in side._baked.values(): ring.show()
		side.player.footprints.emit_at(side.player.global_position,1.,false,.5)
		side.player.footprints.shield_sparks(side.player.global_position+Vector3.UP)
	await RenderingServer.frame_post_draw
	if not is_inside_tree(): return
	if not is_instance_valid(match_state) or match_state!=duel: return
	normal.cull_mask=saved_mask
	for side in [match_state,match_state.cpu]:
		var av=side.player.avatar
		if side._seal_clock<=0.: side._seal.hide()
		av.relics.reset(av)
		av.relics.shield.hide()
		for marker in av.status_nodes: marker.hide()
		for trail in av.ribbons: trail.clear()
		side.arc.clear()
		for ring in side._baked.values():
			if not ring.active: ring.hide()
		side.player.footprints.clear()
	if not cut.active:
		for b in cut.bursts.values():
			if is_instance_valid(b): b.hide()
		cut.overlay.hide()
	if not portrait.current: portrait.hide()
	if decay<=0.: pulse.hide()
	_cover.hide()
	warming=false


func _physics_process(delta: float) -> void:
	if not is_instance_valid(controls):
		return
	if warming or duel.over or duel.online:
		return
	# Slow both fighters on the same local clock. Input, menu and app clocks remain live.
	var wall_dt:=delta
	controls.dodge_buffer=Duel.INPUT_WINDOW if controls.dodge_requested else maxf(0.,controls.dodge_buffer-wall_dt)
	controls.jump_buffer=Duel.INPUT_WINDOW if controls.jump_requested else maxf(0.,controls.jump_buffer-wall_dt)
	controls.dodge_requested=false
	controls.jump_requested=false
	delta=duel.step_duration(wall_dt)
	if delta<=0.:
		if controls.tap_guard and duel.burst():
			controls.tap_guard=false
			tap_time=0.
			controls.attack=-1
			_present_duel(wall_dt)
			return
		# Preserve the touch requests until the first unfrozen frame.
		if controls.attack>=0: controls.attack_age+=wall_dt
		duel.tick(0.,-1,wall_dt)
		_present_duel(wall_dt)
		return
	if duel.locked():
		controls.clear_input()
		duel.tick(delta,-1,wall_dt)
		_present_duel(wall_dt)
		return
	controls.dodge_requested=controls.dodge_buffer>0. and duel.may_evade() and fighter.cooldown<=delta and fighter.height==0. and fighter.dodge_time<=0.
	controls.jump_requested=controls.jump_buffer>0. and fighter.height==0. and fighter.dodge_time<=0.
	var axis := controls.movement
	var direction := Vector3(axis.x, 0, axis.y).rotated(Vector3.UP, orbit.yaw)
	var turn := angle_difference(_previous_yaw, orbit.yaw)
	_manual_turn = .72 if absf(turn) > .0001 else maxf(0., _manual_turn - wall_dt)
	var gap_to_enemy:=duel.rival.position-fighter.position
	gap_to_enemy.y=0.
	var tracking:=_manual_turn<=0. and gap_to_enemy.length_squared()<31.36 and gap_to_enemy.length_squared()>.005
	if tracking and not axis.is_zero_approx() and duel._kind<0 and not duel.immobilized() and fighter.dodge_time<=0.:
		fighter.rotation.y=rotate_toward(fighter.rotation.y,atan2(gap_to_enemy.x,gap_to_enemy.z),delta*13.)
	if axis.is_zero_approx() and fighter.dodge_time <= 0 and not fighter.reaction.locked():
		fighter.rotation.y += turn
		# Keep a nearby opponent in front after a cross-up. Swipes and
		# movement take priority and attacks keep their committed direction.
		if _manual_turn <= 0. and duel._kind == -1 and not duel.immobilized() and not controls.dodge_requested:
			var gap := duel.rival.position - fighter.position
			gap.y = 0.
			if gap.length_squared() > .005 and gap.length_squared() < 31.36:
				fighter.rotation.y = rotate_toward(fighter.rotation.y, atan2(gap.x,gap.z), 11.*delta)
	_previous_yaw = orbit.yaw
	var rolling:=fighter.reaction.can_roll() and controls.dodge_buffer>0. and direction.length_squared()>.01
	if controls.tap_guard and duel.burst():
		controls.tap_guard=false
		tap_time=0.
		controls.attack=-1
	if duel.immobilized() and not rolling:
		direction = Vector3.ZERO
		controls.jump_requested = false
		controls.dodge_requested = false
	if rolling:
		controls.dodge_requested=true
		controls.dodge_buffer=0.
		controls.jump_requested=false
	if not duel.may_jump(): controls.jump_requested=false
	if controls.jump_requested and not controls.guard: duel.cancel_launch()
	if controls.tap_guard:
		tap_time=.15
	if controls.attack>=0 or controls.dodge_requested or controls.jump_requested:
		tap_time=0.
	var defending:=controls.guard or tap_time>.00001
	tap_time=maxf(0.,tap_time-wall_dt)
	controls.tap_guard=false
	if (defending or controls.dodge_requested) and duel._kind >= 0:
		fighter.avatar.relax()
	fighter.advance(delta, direction, controls.jump_requested, controls.dodge_requested, defending and not duel.immobilized(),tracking,wall_dt)
	if fighter.dodge_time>0.: controls.dodge_buffer=0.
	if controls.jump_requested and (fighter.height>0. or fighter._gather>0.): controls.jump_buffer=0.
	controls.jump_requested = false
	controls.dodge_requested = false
	if controls.assist_requested:
		controls.assist_requested = false
		if is_instance_valid(duel.tag):
			duel.tag.trigger_assist(0)
	if controls.tag_requested:
		controls.tag_requested = false
		if is_instance_valid(duel.tag):
			duel.tag.trigger_tag(0, false)
	duel.tick(delta, controls.attack, wall_dt)
	if controls.attack>=0:
		if controls.attack==4: duel._final_buffer=maxf(0.,duel._final_buffer-controls.attack_age)
		elif duel._queued>=0: duel._queue_time-=controls.attack_age
	controls.attack_age=0.
	controls.attack = -1
	_present_duel(wall_dt)

func clear_cut()->void:
	if is_instance_valid(controls):
		controls.clear_numbers()
		controls.show()
	if is_instance_valid(controls): controls.clear_input()
	for channel in channels: channel.stop()
	if decay>0.: _light_frame(1.)
	tap_time=0.
	cue.stop()
	orbit.filming=false
	cut.finish(orbit.gameplay_camera())
	environment.tonemap_exposure=.79
	_grade(0.,Color.WHITE)

func _present_duel(delta:float)->void:
	controls.locked=duel.locked()
	if controls.locked: tap_time=0.
	var local=duel.cpu if duel.online and duel.local_slot==1 else duel
	controls.skill_ready = local.energy >= duel.SKILL_COST and local.skill_cooldown<=0.
	controls.finished = duel.over
	_hud_time-=delta
	if _hud_time<=0. or duel.over or duel.locked():
		controls.queue_redraw()
		_hud_time=1./30. if budget.enabled else 0.
	if controls.cooldown != local.player.cooldown:
		controls.cooldown = local.player.cooldown
		if controls.cooldown<=0.: controls.queue_redraw()
	orbit.track(local.player,local.rival,delta,_first_frame,controls)
	_previous_yaw=orbit.yaw
	_first_frame=false
	for side in [duel,duel.cpu]:
		side.player.avatar.status(side)
		if side.player._landing_shake:
			side.player._landing_shake=false
			orbit.impact(.062,side.player.reaction.axis)
	orbit.filming=duel.caster!=null
	if orbit.filming:
		portrait.finish(orbit.gameplay_camera())
		for pillar in _pillars: pillar.visible=false
		if not cut.active:
			accent_left=0.
			controls.clear_input()
			controls.clear_numbers()
			controls.hide()
			play_cue(duel.caster.profile.id)
		cut.compose(duel,orbit.gameplay_camera())
		_grade(smoothstep(.0,.18,cut.intensity),cut.color)
		environment.tonemap_exposure=lerpf(.79,.60,cut.intensity)
		return
	if cut.active:
		controls.show()
		_grade(0.,Color.WHITE)
	cut.finish(orbit.gameplay_camera())
	environment.tonemap_exposure=.87 if duel.deadline or duel.cpu.deadline else .79
	var progress := duel.closeup()
	if progress >= 0.0:
		portrait.compose(fighter.avatar,duel.profile,progress)
	else:
		portrait.finish(orbit.gameplay_camera())
	var eye := orbit.gameplay_camera().global_position
	var show_pillars := stage_theme < 3
	for pillar in _pillars:
		if not show_pillars:
			pillar.visible = false
			continue
		var point := Vector2(pillar.position.x, pillar.position.z)
		var closest := Geometry2D.get_closest_point_to_segment(point, Vector2(eye.x, eye.z), Vector2(orbit.position.x, orbit.position.z))
		pillar.visible = point.distance_to(closest) > 1.12


func _build_platform() -> void:
	var dark := _material(Color("233450"))
	var trim := _material(Color("526781"))
	_pillar_dark_mat = dark
	_pillar_trim_mat = trim
	_floor_material.shader = preload("res://scenes/arena/platform_lite.gdshader") if budget.enabled else preload("res://scenes/arena/platform.gdshader")
	_energy_material = _material(Color("45b4ff"))
	_energy_material.emission_enabled = true
	_energy_material.emission_energy_multiplier = 0.68
	_cylinder(9.8, 0.56, Vector3(0, -0.71, 0), dark)
	_cylinder(8.9, 0.38, Vector3(0, -0.26, 0), _floor_material)
	_cylinder(2.55, 0.10, Vector3(0, -0.04, 0), _floor_material)
	_arena_rings.append(_ring(2.18, 0.012, 0.019, _energy_material))
	_arena_rings.append(_ring(5.70, 0.017, -0.066, trim))
	_arena_rings.append(_ring(8.38, 0.038, -0.062, _energy_material))
	_arena_rings.append(_ring(8.64, 0.046, 0.32, trim))
	_arena_rings.append(_ring(8.64, 0.012, 0.22, _energy_material))
	for index in range(12):
		var angle := TAU * index / 12.0
		var outward := Vector3(sin(angle), 0, cos(angle))
		var h := 2.75 if index%3 == 0 else 1.16
		var column := _box(Vector3(0.54,h,0.53),outward*8.12+Vector3.UP*(h*0.5-0.07),dark)
		column.rotation.y = angle
		_pillars.append(column)
		var stripe := _box(Vector3(0.066,h-0.39,0.03),outward*7.85+Vector3.UP*h*0.5,_energy_material)
		stripe.rotation.y = angle
		_pillars.append(stripe)
		var cap := _box(Vector3(0.55,0.066,0.55),outward*8.12+Vector3.UP*(h-0.19),trim)
		cap.rotation.y = angle
		_pillars.append(cap)
	_skyline.shader = preload("res://scenes/arena/skyline_lite.gdshader") if budget.enabled else preload("res://scenes/arena/skyline.gdshader")
	var towers := MultiMesh.new()
	towers.transform_format = MultiMesh.TRANSFORM_3D
	towers.mesh = BoxMesh.new()
	const BLOCKS := 96
	towers.instance_count = BLOCKS+24
	var rng := RandomNumberGenerator.new()
	rng.seed = 524
	for index in BLOCKS:
		var angle := TAU * index / BLOCKS
		var radius := rng.randf_range(20,46)
		var top := rng.randf_range(-2,6) + (4.5 if index%11==0 else 0.0)
		var scale_xyz := Vector3(rng.randf_range(1.3,4.5),top+14.0,rng.randf_range(1.7,3.4))
		var center := Vector3(sin(angle)*radius,top-scale_xyz.y/2,cos(angle)*radius)
		towers.set_instance_transform(index,Transform3D(Basis(Vector3.UP,angle+0.3).scaled_local(scale_xyz),center))
		if index%8==0:
			var cap := Vector3(scale_xyz.x*0.67,0.64+0.58*sin(angle*3.0),scale_xyz.z*0.76)
			var base := Vector3(center.x,top+cap.y*.5,center.z)
			var mount := Basis(Vector3.UP,angle+0.3)
			towers.set_instance_transform(BLOCKS+index/4,Transform3D(mount.scaled_local(cap),base))
			var mast := Vector3(.064,1.32+.57*cos(angle*5.),.064)
			towers.set_instance_transform(BLOCKS+index/4+1,Transform3D(mount.scaled_local(mast),base+Vector3.UP*(cap.y+mast.y)*.5))
	var backdrop := MultiMeshInstance3D.new()
	backdrop.multimesh = towers
	backdrop.material_override = _skyline
	backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_skyline_mesh = backdrop
	add_child(backdrop)
	_build_ambient_motes()
	_build_holoboard()


func _build_ambient_motes() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(0.24, 0.24)
	mm.mesh = q
	var count := 28 if budget.enabled else 44
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	_mote_seeds.clear()
	for i in count:
		var ang := rng.randf() * TAU
		var rad := rng.randf_range(2.0, 9.0)
		var h := rng.randf_range(0.4, 5.2)
		var spd := rng.randf_range(0.45, 1.15)
		_mote_seeds.append(Vector4(ang, rad, h, spd))
	_mote_mat = ShaderMaterial.new()
	_mote_mat.shader = preload("res://scenes/arena/ambient_mote.gdshader")
	_mote_mat.set_shader_parameter("stage_theme", stage_theme)
	_mote_mat.set_shader_parameter("tint", Color(0.65, 0.86, 1.0, 0.72))
	_motes = MultiMeshInstance3D.new()
	_motes.multimesh = mm
	_motes.material_override = _mote_mat
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes)
	# Volumetric Cyber Coliseum Spotlights (Stage 2 only, zero shadow cost)
	_spotlight_mat = ShaderMaterial.new()
	_spotlight_mat.shader = preload("res://scenes/arena/spotlight.gdshader")
	var cone := CylinderMesh.new()
	cone.top_radius = 0.22
	cone.bottom_radius = 2.45
	cone.height = 11.5
	cone.radial_segments = 16
	cone.cap_top = false
	cone.cap_bottom = false
	_spotlights.clear()
	for i in 4:
		var ang := i * TAU * 0.25 + PI * 0.25
		var beam := MeshInstance3D.new()
		beam.mesh = cone
		beam.material_override = _spotlight_mat
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.position = Vector3(sin(ang) * 7.8, 5.4, cos(ang) * 7.8)
		beam.visible = false
		add_child(beam)
		_spotlights.append(beam)


func _build_holoboard() -> void:
	_holo_root = Node3D.new()
	_holo_root.position = Vector3(0.0, 4.7, -10.8)
	add_child(_holo_root)
	var panel_mat := StandardMaterial3D.new()
	panel_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	panel_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	panel_mat.albedo_color = Color(0.04, 0.12, 0.28, 0.62)
	var box := BoxMesh.new()
	box.size = Vector3(6.2, 1.75, 0.06)
	_holo_panel = MeshInstance3D.new()
	_holo_panel.mesh = box
	_holo_panel.material_override = panel_mat
	_holo_panel.position = Vector3.ZERO
	_holo_panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_holo_root.add_child(_holo_panel)
	_holoboard = Label3D.new()
	_holoboard.text = "SOUL ARENA · CYBER"
	_holoboard.font_size = 76
	_holoboard.modulate = Color("8de8ff")
	_holoboard.outline_size = 10
	_holoboard.outline_modulate = Color("041028")
	_holoboard.position = Vector3(0.0, 0.27, 0.08)
	_holo_root.add_child(_holoboard)
	_holo_sub = Label3D.new()
	_holo_sub.text = "ĐẤU TRƯỜNG SỐ 3D"
	_holo_sub.font_size = 44
	_holo_sub.modulate = Color("ffd97d")
	_holo_sub.outline_size = 6
	_holo_sub.outline_modulate = Color("041028")
	_holo_sub.position = Vector3(0.0, -0.39, 0.08)
	_holo_root.add_child(_holo_sub)
	_holo_root.visible = false
	_build_hcmut_stages()


func _build_hcmut_stages() -> void:
	# Stage 3 (BK.B6 Plaza) & Stage 4 (Multi-purpose Gym) render crisp procedural granite/maple directly on the exact floor mesh (zero shoe clipping!) + 4K 360° Astra panoramas!
	_bkb6_props = Node3D.new()
	_bkb6_props.visible = false
	add_child(_bkb6_props)
	# Sleek low Bách Khoa blue-white stone curb around Stage 3 plaza edge
	var m_curb := _material(Color("1c54a8"))
	m_curb.roughness = 0.45
	var b6_curb := MeshInstance3D.new()
	var b6_t := TorusMesh.new()
	b6_t.inner_radius = 8.42
	b6_t.outer_radius = 8.76
	b6_t.rings = 48
	b6_t.ring_segments = 6
	b6_curb.mesh = b6_t
	b6_curb.material_override = m_curb
	b6_curb.position = Vector3(0.0, -0.04, 0.0)
	b6_curb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bkb6_props.add_child(b6_curb)

	# Stage 4: Clean indoor sports sideline padding (royal blue + gold strip) hugging floor rim — ZERO floating sci-fi pillars or clipping pancake floors!
	_gym_props = Node3D.new()
	_gym_props.visible = false
	add_child(_gym_props)
	var m_pad := _material(Color("144088"))
	m_pad.roughness = 0.42
	var m_gold := _material(Color("f7d16c"))
	m_gold.roughness = 0.30
	m_gold.emission_enabled = true
	m_gold.emission = Color("ffd97d")
	m_gold.emission_energy_multiplier = 0.22
	var side_pad := MeshInstance3D.new()
	var pt := TorusMesh.new()
	pt.inner_radius = 8.48
	pt.outer_radius = 8.84
	pt.rings = 48
	pt.ring_segments = 6
	side_pad.mesh = pt
	side_pad.material_override = m_pad
	side_pad.position = Vector3(0.0, -0.02, 0.0)
	side_pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gym_props.add_child(side_pad)
	var gold_trim := MeshInstance3D.new()
	var gt := TorusMesh.new()
	gt.inner_radius = 8.38
	gt.outer_radius = 8.48
	gt.rings = 48
	gt.ring_segments = 6
	gold_trim.mesh = gt
	gold_trim.material_override = m_gold
	gold_trim.position = Vector3(0.0, 0.015, 0.0)
	gold_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gym_props.add_child(gold_trim)


func set_stage_theme(theme: int) -> void:
	stage_theme = clampi(theme, 0, 4)
	var sky_theme := 1 if stage_theme == 3 else (2 if stage_theme == 4 else clampi(stage_theme, 0, 2))
	for mat in [sky_paint, _skyline]:
		if mat:
			mat.set_shader_parameter("stage_theme", sky_theme)
	if _floor_material:
		_floor_material.set_shader_parameter("stage_theme", stage_theme)
	# Hide sci-fi pillars & elevated neon hover-rails on real-world HCMUT stages (Stages 3 & 4)!
	var is_scifi := stage_theme < 3
	for pillar in _pillars:
		pillar.visible = is_scifi
	for r_mesh in _arena_rings:
		r_mesh.visible = is_scifi
	if is_instance_valid(_bkb6_props):
		_bkb6_props.visible = (stage_theme == 3)
	if is_instance_valid(_gym_props):
		_gym_props.visible = (stage_theme == 4)
	if is_instance_valid(_sky_ref):
		if stage_theme >= 3:
			var hsky := ArtPack.hcmut_skybox(stage_theme)
			if hsky != null:
				_pano_mat.panorama = hsky
				_pano_mat.energy_multiplier = 1.08
				_sky_ref.sky_material = _pano_mat
			else:
				_sky_ref.sky_material = _day_sky_mat
			if is_instance_valid(_skyline_mesh):
				_skyline_mesh.visible = false
		else:
			var pano: Texture2D = ArtPack.skybox(stage_theme)
			if pano != null:
				_pano_mat.panorama = pano
				_pano_mat.energy_multiplier = 1.05
				_sky_ref.sky_material = _pano_mat
				if is_instance_valid(_skyline_mesh):
					_skyline_mesh.visible = false
			else:
				_sky_ref.sky_material = sky_paint
				if is_instance_valid(_skyline_mesh):
					_skyline_mesh.visible = true
	if is_instance_valid(_pillar_dark_mat) and is_instance_valid(_pillar_trim_mat):
		match stage_theme:
			1:
				_pillar_dark_mat.albedo_color = Color("5a3c2e")
				_pillar_trim_mat.albedo_color = Color("d89b62")
			2:
				_pillar_dark_mat.albedo_color = Color("141e38")
				_pillar_trim_mat.albedo_color = Color("64a6d8")
			3:
				_pillar_dark_mat.albedo_color = Color("1b5ec4")
				_pillar_trim_mat.albedo_color = Color("eef4fc")
			4:
				_pillar_dark_mat.albedo_color = Color("224b8a")
				_pillar_trim_mat.albedo_color = Color("ffd97d")
			_:
				_pillar_dark_mat.albedo_color = Color("233450")
				_pillar_trim_mat.albedo_color = Color("526781")
	if is_instance_valid(_key_light) and is_instance_valid(_kicker_light):
		match stage_theme:
			1:
				_key_light.light_color = Color("ffd2a1")
				_kicker_light.light_color = Color("ff8c59")
			2:
				_key_light.light_color = Color("d8f0ff")
				_kicker_light.light_color = Color("4ee6ff")
			3:
				_key_light.light_color = Color("fff7e8")
				_kicker_light.light_color = Color("82caff")
			4:
				_key_light.light_color = Color("fff2dd")
				_kicker_light.light_color = Color("6ec2ff")
			_:
				_key_light.light_color = Color("ffedd7")
				_kicker_light.light_color = Color("6eacff")
	if is_instance_valid(_mote_mat):
		_mote_mat.set_shader_parameter("stage_theme", sky_theme)
		var mote_cols := [Color(0.62, 0.86, 1.0, 0.72), Color(1.0, 0.78, 0.42, 0.84), Color(0.28, 0.94, 1.0, 0.85), Color(1.0, 0.96, 0.82, 0.40), Color(1.0, 0.94, 0.74, 0.34)]
		_mote_mat.set_shader_parameter("tint", mote_cols[stage_theme])
	var show_holo := stage_theme == 2
	if is_instance_valid(_holo_root):
		_holo_root.visible = show_holo
	for beam in _spotlights:
		beam.visible = show_holo
	select_bgm(is_instance_valid(duel) and not duel.boss_name.is_empty())


func select_bgm(is_boss := false) -> void:
	var want_idx := 3 if is_boss else (1 if stage_theme == 3 else (2 if stage_theme == 4 else clampi(stage_theme, 0, 2)))
	if want_idx == _bgm_index and bgm.stream != null:
		return
	_bgm_index = want_idx
	var was_playing := bgm.playing
	bgm.stream = BGM_TRACKS[want_idx]
	if was_playing and DisplayServer.get_name() != "headless":
		bgm.play()


func vibrate(ms: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not Settings.haptics or not OS.has_feature("mobile"):
		return
	Input.vibrate_handheld(clampi(ms, 8, 120))


func tint_arena_energy(tint: Color) -> void:
	_energy_target = tint


func trigger_impact_frame(tint: Color, duration := 0.055) -> void:
	if DisplayServer.get_name() == "headless": return
	_impact_dur = duration
	_impact_left = duration
	_flash_mat.set_shader_parameter("tint", tint)
	_flash_mat.set_shader_parameter("ko_mode", 0.0)
	_flash_mat.set_shader_parameter("amount", 1.0)
	_flash_layer.show()


func trigger_shockwave(world_pos: Vector3, tint: Color, duration := 0.28) -> void:
	if DisplayServer.get_name() == "headless": return
	_shock_dur = duration
	_shock_left = duration
	_shock_tint = tint
	var cam := get_viewport().get_camera_3d()
	if cam and not cam.is_position_behind(world_pos):
		var sz := get_viewport().get_visible_rect().size
		if sz.x > 1.0 and sz.y > 1.0:
			var sp := cam.unproject_position(world_pos)
			_shock_center = Vector2(clampf(sp.x / sz.x, 0.1, 0.9), clampf(sp.y / sz.y, 0.1, 0.9))
		else:
			_shock_center = Vector2(0.5, 0.5)
	else:
		_shock_center = Vector2(0.5, 0.5)
	_flash_mat.set_shader_parameter("tint", tint)
	_flash_mat.set_shader_parameter("shock_center", _shock_center)
	_flash_mat.set_shader_parameter("shock", 0.0)
	_flash_mat.set_shader_parameter("shock_strength", 1.0)
	_flash_layer.show()


func trigger_floor_crack(pos: Vector3, tint: Color, radius := 2.0) -> void:
	if DisplayServer.get_name() == "headless": return
	_crack_pos = Vector2(pos.x, pos.z)
	_crack_radius = radius
	_crack_color = tint
	_crack_left = 3.6
	_floor_material.set_shader_parameter("crack_color", tint)
	_floor_material.set_shader_parameter("crack", Vector4(_crack_pos.x, _crack_pos.y, 1.0, _crack_radius))


func trigger_ko_drama(tint: Color, point: Vector3) -> void:
	if DisplayServer.get_name() == "headless": return
	_ko_drama = 1.05
	_ko_tint = tint
	_victory_cam = true
	sound("ko_slam", 1.0)
	vibrate(78)
	trigger_shockwave(point, tint, 0.38)
	_flash_mat.set_shader_parameter("tint", tint)
	_flash_mat.set_shader_parameter("ko_mode", 1.0)
	_flash_mat.set_shader_parameter("amount", 1.0)
	_flash_layer.show()
	_ko_layer.show()
	orbit.impact(0.15, orbit.global_basis.x)


func _draw_ko_burst(c: Control) -> void:
	if _ko_drama <= 0.18:
		return
	var sz := c.size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return
	var p := 1.0 - clampf((_ko_drama - 0.18) / 0.87, 0.0, 1.0)
	var enter := smoothstep(0.0, 0.14, p)
	var fade := 1.0 - smoothstep(0.68, 1.0, p)
	var pop := lerpf(1.75, 1.0, smoothstep(0.0, 0.18, p))
	var ctr := sz * 0.5
	var ring_r := lerpf(40.0, 320.0, smoothstep(0.0, 0.72, p))
	c.draw_arc(ctr, ring_r, 0.0, TAU, 56, Color(_ko_tint.lerp(Color.WHITE, 0.45), 0.75 * fade), 6.0 * (1.0 - p * 0.6), true)
	c.draw_line(ctr + Vector2(-sz.x * 0.55, 70.0), ctr + Vector2(sz.x * 0.55, -70.0), Color(1.0, 0.94, 0.72, 0.68 * fade * enter), 5.0, true)
	var ko_tex := ArtPack.ko_emblem()
	if ko_tex != null:
		var kw := 390.0 * pop
		var kh := kw / maxf(0.4, float(ko_tex.get_width()) / maxf(1.0, float(ko_tex.get_height())))
		c.draw_texture_rect(ko_tex, Rect2(ctr - Vector2(kw, kh) * 0.5, Vector2(kw, kh)), false, Color(1.0, 1.0, 1.0, fade))
	else:
		var f := ThemeDB.fallback_font
		var fsz := roundi(122.0 * pop)
		var pos := Vector2(ctr.x - 240.0, ctr.y + fsz * 0.34)
		c.draw_string_outline(f, pos + Vector2(0.0, 6.0), "K.O.", HORIZONTAL_ALIGNMENT_CENTER, 480.0, fsz, 22, Color(0.02, 0.04, 0.10, fade))
		c.draw_string_outline(f, pos, "K.O.", HORIZONTAL_ALIGNMENT_CENTER, 480.0, fsz, 10, Color(_ko_tint, fade))
		c.draw_string(f, pos, "K.O.", HORIZONTAL_ALIGNMENT_CENTER, 480.0, fsz, Color(1.0, 0.96, 0.82, fade))


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.73
	return material


func _box(size: Vector3, location: Vector3, material: Material) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return _geometry(shape, location, material)


func _cylinder(radius: float, height: float, location: Vector3, material: Material) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = height
	shape.radial_segments = 48
	_geometry(shape, location, material)


func _ring(radius: float, thickness: float, height: float, material: Material) -> MeshInstance3D:
	var shape := TorusMesh.new()
	shape.inner_radius = radius - thickness
	shape.outer_radius = radius + thickness
	shape.rings = 36 if budget.enabled else 48
	shape.ring_segments = 4 if budget.enabled else 8
	return _geometry(shape, Vector3.UP * height, material)


func _geometry(shape: Mesh, location: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.material_override = material
	if budget.enabled:
		instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position = location
	add_child(instance)
	return instance

func accent(point:Vector3,tint:Color,duration:float)->void:
	if warming or cut.active: return
	accent_duration=duration
	accent_left=duration
	accent_tint=tint
	illuminate(point,tint,1.08)

func _grade(amount:float,tint:Color)->void:
	for mat in [sky_paint,_skyline,_floor_material]:
		mat.set_shader_parameter("mood",amount)
		mat.set_shader_parameter("wash",tint)

func apply_settings()->void:
	budget.set_quality_mode(Settings.quality)
	if is_instance_valid(controls):
		controls.show_fps=Settings.show_fps
		controls.queue_redraw()
		orbit._size=Vector2.ZERO

func play_cue(id:String)->void:
	if DisplayServer.get_name()=="headless": return
	if Settings.sfx_volume<=0.005: return
	cue.stream=CUES[id]
	var base:=-7. if id in ["parry","clash"] else -3.
	cue.volume_db=Settings.gain_db(base,Settings.sfx_volume)
	cue.play()

func sound(id:String,pitch:float)->void:
	if DisplayServer.get_name()=="headless": return
	if Settings.sfx_volume<=0.005: return
	var audio:=channels[next_channel]
	next_channel=(next_channel+1)%channels.size()
	audio.stream=HITS[id]
	audio.pitch_scale=pitch
	var base:=-8. if id!="swing" else -12.
	audio.volume_db=Settings.gain_db(base,Settings.sfx_volume)
	audio.play()

func illuminate(point:Vector3,tint:Color,strength:float)->void:
	pulse.global_position=point
	pulse.light_color=tint
	decay=.203
	gain=strength
	_light_frame(0.)

func _process(delta:float)->void:
	var playing:=is_instance_valid(controls) and is_instance_valid(duel) and not duel.over
	if OS.has_feature("android") and budget.fighting!=playing:
		budget.set_fighting(playing)
	budget.measure(playing and not cut.active and not portrait.visible)
	if bgm.playing:
		var base_level:float=-27. if cut.active else (-16.5 if playing else -23.)
		var level:float=Settings.gain_db(base_level,Settings.bgm_volume)
		bgm.volume_db=move_toward(bgm.volume_db,level,delta*32.)
		var deadline_active := is_instance_valid(duel) and (duel.deadline or duel.cpu.deadline) and not duel.over
		bgm.pitch_scale = move_toward(bgm.pitch_scale, 1.06 if deadline_active else 1.0, delta * 0.25)
	var want_deadline := 1.0 if (is_instance_valid(duel) and (duel.deadline or duel.cpu.deadline) and not duel.over) else 0.0
	if absf(_deadline_blend - want_deadline) > 0.002:
		_deadline_blend = move_toward(_deadline_blend, want_deadline, delta * 1.4)
		for mat in [sky_paint, _skyline, _floor_material]:
			if mat: mat.set_shader_parameter("deadline", _deadline_blend)
	if is_instance_valid(_energy_material):
		if stage_theme == 2 and is_instance_valid(duel) and not duel.over:
			if duel.combo > duel.cpu.combo and duel.combo >= 2:
				_energy_target = duel.profile.color
			elif duel.cpu.combo > duel.combo and duel.cpu.combo >= 2:
				_energy_target = duel.cpu.profile.color
		var cur_col := _energy_material.albedo_color.lerp(_energy_target, clampf(delta * 4.5, 0.0, 1.0))
		_energy_material.albedo_color = cur_col
		_energy_material.emission = cur_col
		var beat_wave := pow(0.5 + 0.5 * sin(_mote_clock * 6.45), 3.0)
		_energy_material.emission_energy_multiplier = 0.68 + (0.36 * beat_wave if stage_theme == 0 else (0.28 * beat_wave if stage_theme == 2 else 0.08))
		_floor_material.set_shader_parameter("glow_tint", cur_col)
		_floor_material.set_shader_parameter("beat", beat_wave)
	if _crack_left > 0.0:
		_crack_left = maxf(0.0, _crack_left - delta)
		var strength := smoothstep(0.0, 1.2, _crack_left)
		_floor_material.set_shader_parameter("crack", Vector4(_crack_pos.x, _crack_pos.y, strength, _crack_radius))
	if _shock_left > 0.0:
		_shock_left = maxf(0.0, _shock_left - delta)
		var sp := 1.0 - (_shock_left / maxf(0.01, _shock_dur))
		_flash_mat.set_shader_parameter("shock", sp)
		_flash_mat.set_shader_parameter("shock_strength", (1.0 - smoothstep(0.35, 1.0, sp)))
		_flash_mat.set_shader_parameter("shock_center", _shock_center)
	else:
		_flash_mat.set_shader_parameter("shock_strength", 0.0)
	if _ko_drama > 0.0:
		_ko_drama = maxf(0.0, _ko_drama - delta)
		_flash_mat.set_shader_parameter("ko_mode", 1.0)
		_flash_mat.set_shader_parameter("tint", _ko_tint)
		_flash_mat.set_shader_parameter("time_sec", _mote_clock)
		_flash_mat.set_shader_parameter("amount", smoothstep(0.0, 0.35, _ko_drama))
		if is_instance_valid(_ko_banner):
			_ko_banner.queue_redraw()
		orbit.yaw = wrapf(orbit.yaw + delta * 0.58, -PI, PI)
		orbit._apply_rotation()
	elif _impact_left > 0.0:
		_impact_left = maxf(0.0, _impact_left - delta)
		_flash_mat.set_shader_parameter("ko_mode", 0.0)
		_flash_mat.set_shader_parameter("time_sec", _mote_clock)
		_flash_mat.set_shader_parameter("amount", clampf(_impact_left / maxf(0.01, _impact_dur), 0.0, 1.0))
	else:
		_flash_mat.set_shader_parameter("amount", 0.0)
	if _ko_drama <= 0.0 and _ko_layer.visible:
		_ko_layer.hide()
	if _ko_drama <= 0.0 and _impact_left <= 0.0 and _shock_left <= 0.0:
		if _flash_layer.visible:
			_flash_layer.hide()
	# Heroic Victory Camera slow orbit framing the winner cleanly after KO!
	if _victory_cam and is_instance_valid(duel) and duel.over and not cut.active:
		var winner_body: Node3D = fighter if duel.hp >= duel.cpu.hp else duel.rival
		if is_instance_valid(winner_body):
			var aim_pos: Vector3 = winner_body.global_position + Vector3(0.0, 1.28, 0.0)
			orbit.position = orbit.position.lerp(aim_pos, clampf(delta * 3.2, 0.0, 1.0))
			orbit.distance = lerpf(orbit.distance, 3.15, clampf(delta * 2.4, 0.0, 1.0))
			orbit.gameplay_camera().position.z = lerpf(orbit.gameplay_camera().position.z, orbit.distance, clampf(delta * 2.8, 0.0, 1.0))
			orbit.pitch = lerpf(orbit.pitch, -0.09, clampf(delta * 2.5, 0.0, 1.0))
			if _ko_drama <= 0.0:
				orbit.yaw = wrapf(orbit.yaw + delta * 0.22, -PI, PI)
			orbit._apply_rotation()
	_mote_clock += delta
	if is_instance_valid(_motes) and DisplayServer.get_name() != "headless":
		_mote_mat.set_shader_parameter("clock", _mote_clock)
		var mm := _motes.multimesh
		for i in _mote_seeds.size():
			var s := _mote_seeds[i]
			var pos: Vector3
			var sc := Vector3.ONE
			if stage_theme == 0:
				if i % 3 < 2:
					# Slanted cyberpunk rain streaks falling briskly
					var y_drop := 5.4 - fposmod(s.z + _mote_clock * 3.8 * s.w, 5.4)
					var drift := y_drop * 0.24
					pos = Vector3(cos(s.x) * s.y + drift, y_drop, sin(s.x) * s.y)
					sc = Vector3(0.42, 2.35, 1.0)
				else:
					var a0 := s.x + _mote_clock * 0.12 * s.w
					var y0 := fposmod(s.z + _mote_clock * 0.22 * s.w, 4.6) + 0.35
					pos = Vector3(cos(a0) * s.y, y0, sin(a0) * s.y)
					sc = Vector3(1.15, 1.15, 1.0)
			elif stage_theme == 1:
				# Makoto Shinkai sunset breeze: fluttering autumn leaves & golden bokeh
				var a1 := s.x + _mote_clock * 0.22 * s.w
				var sway := sin(_mote_clock * 1.9 + s.x * 3.0) * 0.45
				var y1 := 5.0 - fposmod(s.z + _mote_clock * 0.42 * s.w, 4.8)
				pos = Vector3(cos(a1) * s.y + sway, y1, sin(a1) * s.y)
				sc = Vector3(0.95, 0.95, 1.0) if i % 2 == 0 else Vector3(1.25, 1.25, 1.0)
			else:
				# Cyber E-Sports rising data sparks
				var a2 := s.x + _mote_clock * 0.24 * s.w
				var y2 := fposmod(s.z + _mote_clock * 0.55 * s.w, 5.0) + 0.25
				pos = Vector3(cos(a2) * s.y, y2, sin(a2) * s.y)
				sc = Vector3(0.88, 0.88, 1.0)
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(sc), pos))
	if stage_theme == 2:
		if is_instance_valid(_spotlight_mat):
			_spotlight_mat.set_shader_parameter("clock", _mote_clock)
			var spot_col := _energy_material.albedo_color if is_instance_valid(_energy_material) else Color("4ee6ff")
			_spotlight_mat.set_shader_parameter("tint", Color(spot_col.r, spot_col.g, spot_col.b, 0.14))
		for i in _spotlights.size():
			var beam := _spotlights[i]
			var ang := i * TAU * 0.25 + PI * 0.25
			var sweep := sin(_mote_clock * 0.65 + i * 1.57) * 0.34
			beam.rotation = Vector3(0.42 + sweep * 0.5, ang + sweep, 0.0)
		if is_instance_valid(_holo_root):
			# Keep Cyber Holoboard symmetrically framed behind arena center, never clipped by side HUD!
			var cam := orbit.gameplay_camera() if is_instance_valid(orbit) else null
			if cam:
				var fwd := -cam.global_basis.z
				fwd.y = 0.0
				if fwd.length_squared() > 0.001:
					fwd = fwd.normalized()
					_holo_root.position = Vector3(fwd.x * 10.6, 3.65, fwd.z * 10.6)
					_holo_root.scale = Vector3.ONE * 0.88
					_holo_root.look_at(Vector3(0.0, 3.65, 0.0), Vector3.UP)
					_holo_root.rotate_y(PI)
		if is_instance_valid(_holoboard) and is_instance_valid(duel):
			var sec := floori(duel.elapsed_time)
			var opp_tag: String = duel.boss_name if not duel.boss_name.is_empty() else duel.cpu.profile.school
			_holoboard.text = "%s  VS  %s" % [duel.profile.school, opp_tag]
			_holo_sub.text = "%02d:%02d   ·   %d  —  %d HP" % [sec / 60, sec % 60, duel.hp, duel.rival_hp]
	if accent_left>0.:
		accent_left=maxf(0.,accent_left-delta)
		if not cut.active:
			var attack:=smoothstep(0.,.042,accent_duration-accent_left)
			_grade(attack*smoothstep(0.,.16,accent_left),accent_tint)
	if decay>0.: _light_frame(delta)

func _light_frame(delta:float)->void:
	decay=maxf(0.,decay-delta)
	var power:=gain*pow(decay/.203,2.)
	pulse.visible=decay>0.
	if budget.enabled:
		_floor_material.set_shader_parameter("strike",Vector3(pulse.position.x,pulse.position.z,power))
		_floor_material.set_shader_parameter("strike_color",pulse.light_color)
	pulse.light_energy=power*(2.65 if budget.enabled else 4.8)
	if is_instance_valid(duel):
		for actor in [fighter,duel.rival]:
			actor.avatar.reflect_hit(pulse.global_position,pulse.light_color*power)

