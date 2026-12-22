extends Node3D

# Shared attack rules for a single side. Both sides use the same range tests,
# timings, block rules, damage falloff and energy economy.
const Fighter = preload("res://scenes/arena/fighter.gd")
const FX = preload("res://scenes/arena/strike_fx.gd")
const Roster = preload("res://data/roster.gd")
const Data = preload("res://data/combat_data.gd")
const RULES := Data.RULES
const MAX_HP:int = RULES.maxHp
const INPUT_WINDOW:float = RULES.windows.inputBufferMs*.001
const GLINT:float = RULES.windows.heavyGlintMs*.001
const FRACTURE:float = RULES.stun.breakDurationMs*.001
var posture:=0.
var quiet:=0.
var heavy_cd:=0.
var light_cd:=0.
var final_cd:=0.
var alert:=""
var alert_time:=0.
var glint:=0.
var _flashed:=false
var _escape_to:=Vector3.ZERO
var _escape_left:=0.
var _seal:Sprite3D
var _seal_clock:=0.
var _seal_final:=false
const SIGNS := {"hcmut":preload("res://data/decals/hcmut.png"),"ussh":preload("res://data/decals/ussh.png"),"hcmus":preload("res://data/decals/hcmus.png"),"uit":preload("res://data/decals/uit.png"),"uth":preload("res://data/decals/uth.png"),"uel":preload("res://data/decals/uel.png")}
const FINALS := {"hcmut":"Nghiệm thu động lực học","ussh":"Bút chiến thiên thu","hcmus":"Kỳ dị quang phổ","uit":"System Crash · Blue Screen","uth":"Siêu Cảng Biển · Container Drop","uel":"Phán Quyết Tối Cao · Cán Cân"}
var marks:=0
var spectrum:=false
var deadline:=false
var submitted:=false
var parries:=0
var damage_dealt:=0
var perfect_dodges:=0
var guard_breaks:=0
var bursts_used:=0
var ultimates_used:=0
var perk_id:=0
var max_hp_limit:=MAX_HP
var boss_mode:=false
var speed_boost:=0.0
var survival_mods:Dictionary={}
var director
var _piercing:=false
var _break_guard:=false
const SKILL_COST := 35.0
const TECH_COST := 25.0
func delay(index:int)->float:
	var perk_cd:=1.10 if (perk_id==3 and index in [4,5]) else 1.0
	var surv_cd:float=float(survival_mods.get("cd_mul",1.0)) if index in [4,5] else 1.0
	return Data.CD[profile.id][index]*(RULES.deadline.cooldown if deadline else 1.)*perk_cd*surv_cd
const BLOCKED := .08
const TECHS := {"hcmut":"Khóa từ","ussh":"Hồi văn","hcmus":"Giếng hấp dẫn","uit":"Dịch pha","uth":"Thả Kiện Container","uel":"Hợp Đồng Ràng Buộc"}
const TECH_RANGE := {"hcmut":5.5,"ussh":2.65,"hcmus":5.4,"uit":4.6,"uth":5.4,"uel":5.6}
const SKILLS := {"hcmut":"Chấn động cơ khí","ussh":"Ấn thư phong","hcmus":"Lăng kính hội tụ","uit":"Xung liên hoàn","uth":"Tuyến Cảng Cao Tốc","uel":"Sóng Biểu Đồ Nến"}
const REACH := {"hcmut":3.1,"ussh":3.9,"hcmus":5.4,"uit":4.3,"uth":4.6,"uel":4.8}
# Each row uses three normal stages, a heavy, a primary and a secondary.
const MOVES := {
	"hcmut":["Đấm Vector F","Móc mô-men xoắn","Xung lượng Δp","Cộng hưởng dao động"],
	"ussh":["Khai đề · Phẩy bút","Chuyển ý · Hồi phong","Điểm nhãn · Đóng ấn","Nguyệt trảm thi ca"],
	"hcmus":["Tia khúc xạ","Giao thoa sóng","Sụp đổ hàm sóng","Tán sắc quang phổ"],
	"uit":["Quick Compile","Recursive Slash","Stack Overflow","Null Pointer Break"],
	"uth":["Tiếp nhận đơn","Quét Mỏ Neo","Bốc Xếp Xoay","Hạ Tải Siêu Trọng"],
	"uel":["Khởi Kiện","Sóng Nến Tăng","Cân Bằng Thị Trường","Búa Phán Quyết"]}
const RANGE := {"hcmut":[2.52,2.51,2.87,2.94],"ussh":[2.66,2.9,2.88,3.36],"hcmus":[3.19,3.3,3.51,4.28],"uit":[2.68,2.82,3.06,3.69],"uth":[2.72,2.88,3.12,3.75],"uel":[2.68,2.92,2.96,3.44]}
const POWER := Data.POWER
const LENGTH := Data.LENGTH
const CONTACT := Data.CONTACT

var player: Fighter
var rival: Fighter
var foe
var arena
var profile: Dictionary
var human := true
var simulate := false
var hp := MAX_HP
var combo := 0
var best_combo := 0
var energy := 65.0
var rage := 0.
var pressure := 0.
var tech_cooldown := 0.
var skill_cooldown := 0.
var message := ""
var _message_time := 0.
var _kind := -1
var move_id := 0
var _stage := 0
var _queued := -1
var _queue_time := 0.
var _chain_time := 0.
var _elapsed := 0.
var _duration := 0.
var _heavy_streak := 0
var _heavy_window := 0.
var _peak := .34
var _struck := false
var _signature := false
var _snare := 0.
var _echo := 0.
var _ward := 0.
var _barrier: FX
var _warning: FX
var _effects:Array[FX]=[]
var _baked:Dictionary={}
var arc
var _center: Vector3
var _pulses := 0
var _interval := 0.
var _buff := 0.
var _phase_time := 0.
var _phase_from: Vector3
var _phase_to: Vector3
var _phase_yaw := 0.
var _pull := 0.
var _pull_from: Vector3
var _pull_to: Vector3
var _dashing := false
var _last_burst := false
var _windup := 0.
var _counter_time := 1.8
# Enhanced combat flow: Phantom Counter (Perfect Dodge buff), Chase Dash (after launch/knockback), magnetic melee lunge!
var _phantom_counter := 0.
var _chase_window := 0.
var _chase_left := 0.
var _chase_from := Vector3.ZERO
var _chase_to := Vector3.ZERO
var _lunge_left := 0.
var _lunge_dir := Vector3.ZERO
var _combo_finisher := false
var _chase_boost := 0.
# UTH Logistics unique state: Deployable 3D Shipping Container & Armored Freight Rush
var _freight_time := 0.
var _freight_dir := Vector3.ZERO
var _freight_hit := false
var _cargo_time := 0.
var _cargo_pos := Vector3.ZERO
var _cargo_node: Node3D
# UEL Economics-Law unique state: 3-Wave Travelling Candlestick Chart & 5s Binding Legal Contract
var _candle_waves := 0
var _candle_cd := 0.
var _candle_origin := Vector3.ZERO
var _candle_dir := Vector3.ZERO
var _contract_time := 0. # Active binding contract placed on foe
var _contract_ring: Node3D
var _contract_tax_cd := 0.

func link(actor: Fighter, target: Fighter, other, data: Dictionary, stage, is_human: bool) -> void:
	player = actor
	rival = target
	profile = data
	human = is_human
	director=self if human else other
	arena = stage
	foe = other

func clear_state() -> void:
	if arc: arc.clear()
	for fx in _effects: fx.retire()
	for fx in _baked.values(): fx.retire()
	hp = max_hp_limit
	posture=0.
	quiet=0.
	player.broken=0.
	alert_time=0.
	_escape_left=0.
	glint=0.
	heavy_cd=0.
	light_cd=0.
	final_cd=0.
	_seal_clock=0.
	if _seal: _seal.hide()
	marks=0
	spectrum=false
	deadline=false
	submitted=false
	parries=0
	damage_dealt=0
	perfect_dodges=0
	guard_breaks=0
	bursts_used=0
	ultimates_used=0
	_piercing=false
	_break_guard=false
	combo = 0
	energy = 100.
	rage = 0.
	pressure = 0.
	_kind = -1
	_heavy_streak = 0
	_heavy_window = 0.
	_queued = -1
	_stage = 0
	_echo = 0.
	tech_cooldown = 0.
	skill_cooldown = 0.
	_pull = 0.
	_ward = 0.
	_pulses = 0
	_phase_time = 0.
	_buff = 0.
	_signature = false
	_struck = false
	_snare = 0.
	_chain_time = 0.
	_dashing = false
	_windup = 0.
	_counter_time = 1.8
	_phantom_counter = 0.
	_chase_window = 0.
	_chase_left = 0.
	_lunge_left = 0.
	_combo_finisher = false
	_chase_boost = 0.
	_freight_time = 0.
	_freight_hit = false
	_cargo_time = 0.
	if is_instance_valid(_cargo_node): _cargo_node.visible = false
	_candle_waves = 0
	_candle_cd = 0.
	_contract_time = 0.
	_contract_tax_cd = 0.
	speed_boost = 0.0
	if is_instance_valid(_contract_ring): _contract_ring.visible = false
	_say("")

func bonus_hint() -> String:
	if player.broken>0.: return "Choáng  ·  %.1f s"%player.broken
	if player.stun>0.: return "Hở sườn  ·  %.1f s"%player.stun
	if player.slowed>0.: return "Chậm 25%%  ·  %.1f s"%player.slowed
	if _freight_time>0.: return "Lao Hỏa Tốc · Bọc Giáp"
	if _cargo_time>0.: return "Kiện Container  ·  %.1f s"%_cargo_time
	if _contract_time>0.: return "Hợp Đồng Ràng Buộc  ·  %.1f s"%_contract_time
	if foe and foe._contract_time>0.: return "Bị Đánh Thuế  ·  %.1f s"%foe._contract_time
	if _phantom_counter>0.0:
		return "⚡ Phản công +35%%  ·  %.1f s" % _phantom_counter
	if _ward>0.0:
		return "Phản đòn  ·  %.1f s" % _ward
	if _buff>0.0:
		return "Đòn kế +25  ·  %.1f s" % _buff
	if _snare>0.:
		return "Trúng ấn  ·  %.1f s" % _snare
	return ""

func _say(value: String) -> void:
	message = value
	_message_time = 1.02

func flash(label:String)->void:
	alert=label
	alert_time=.88

func warm_sign()->void:
	if simulate: return
	if not _seal:
		_seal=Sprite3D.new()
		_seal.axis=Vector3.AXIS_Y
		_seal.shaded=false
		_seal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_seal.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(_seal)
		_seal.hide()
	_seal.texture=SIGNS[profile.id]

func show_sign(final:bool)->void:
	if simulate: return
	warm_sign()
	_seal.position=player.position if not final else rival.position
	_seal.position.y=.045
	_seal_final=final
	_seal_clock=1.
	_seal.show()
	_seal.reset_physics_interpolation()

func _process(delta:float)->void:
	if _seal_clock<=0.: return
	_seal_clock=maxf(0.,_seal_clock-delta/(1.18 if _seal_final else .53))
	var t:=1.-_seal_clock
	_seal.pixel_size=(.0058 if _seal_final else .003)*(.45+.55*smoothstep(0.,.24,t))
	_seal.rotation.y=player.rotation.y+(.35 if profile.id=="ussh" else -.45)*t
	_seal.modulate.a=1.-smoothstep(.36,1.,t)
	if _seal_clock<=0.: _seal.hide()

func recover_posture()->void:
	if player.broken>0.:
		player.stun=0.
	player.broken=0.
	posture=0.

func strain(points:float,shatter:=false)->void:
	if hp<=0 or player.broken>0.: return
	if perk_id==1: points*=1.10
	quiet=RULES.stun.regenDelayMs*.001
	posture=minf(RULES.stun.max,posture+points)
	if not shatter and posture<RULES.stun.max: return
	posture=RULES.stun.max
	stagger(FRACTURE)
	player.reaction.clear()
	player.broken=FRACTURE
	player._gather=0.
	player._lift=minf(0.,player._lift)
	_snare=0.
	_clear_ward()
	if foe: foe.guard_breaks+=1
	flash("PHÁ GIÁP!" if shatter else "CHOÁNG!")
	director.parry_time=maxf(.20,director.parry_time)
	if not simulate:
		arena.sound("break",1.)
		if arena.has_method("vibrate"): arena.vibrate(46)
		if arena.has_method("trigger_impact_frame"): arena.trigger_impact_frame(foe.profile.color if foe else profile.color,.065)
		if arena.has_method("trigger_shockwave"): arena.trigger_shockwave(player.global_position+Vector3.UP*1.1,foe.profile.color if foe else profile.color,.30)
		if arena.has_method("trigger_floor_crack"): arena.trigger_floor_crack(player.position,foe.profile.color if foe else profile.color,2.35)
		_effect("fracture",false)
		var axis:Vector3=(player.position-rival.position).normalized()
		arena.orbit.strike(axis,.126,4.5,player.position+Vector3.UP*1.3-axis*.29)

func perfect_evade()->void:
	var pve_grace := 0.040 if (human and not director.online) else 0.0
	var dodge_win:=RULES.windows.dodgeMs*.001+(0.030 if perk_id==2 else 0.0)+pve_grace
	if player.dodge_time<=0. or player.dodge_used or player.dodge_age>dodge_win+.000001: return
	player.dodge_used=true
	perfect_dodges+=1
	energy=minf(100.,energy+25.)
	charge(14.,true)
	_phantom_counter=2.4
	director.parry_time=.40
	flash("⚡ NÉ HOÀN HẢO · +35% PHẢN CÔNG!")
	# Finish the existing dash behind the attacker instead of snapping across.
	var rear:=rival.position-rival.basis.z*1.16
	var target:=Vector2(rear.x,rear.z).limit_length(Fighter.LIMIT)
	_escape_to=Vector3(target.x,player.position.y,target.y)
	if _escape_to.distance_to(rival.position)>.79 and _escape_to.distance_to(player.position)<4.75:
		_escape_left=maxf(.14,player.dodge_time)
		player.dodge_time=_escape_left
	_face_back()
	if not simulate:
		player.avatar.relics.split(false)
		_effect("dash",false)
		arena.sound("parry",1.32)
		arena.sound("whoosh",.72)
		if arena.has_method("vibrate"): arena.vibrate(38)
		if arena.has_method("accent"): arena.accent(player.global_position+Vector3.UP*1.2,Color("4ee6ff"),.40)
		if arena.has_method("trigger_shockwave"): arena.trigger_shockwave(player.global_position+Vector3.UP*1.1,Color("4ee6ff"),.30)

func can_chase()->bool:
	if _chase_window<=0. or hp<=0 or foe.hp<=0 or immobilized(): return false
	var dist:=player.position.distance_to(rival.position)
	return dist>=1.65 and dist<=6.5

func combo_grade()->String:
	if combo>=14: return "SSS"
	if combo>=10: return "SS"
	if combo>=7: return "S"
	if combo>=5: return "A"
	if combo>=3: return "B"
	return ""

func _face_back()->void:
	var d:=rival.position-player.position
	if d.length_squared()>.001: player.rotation.y=atan2(d.x,d.z)

func can_burst()->bool:
	return hp>0 and foe.hp>0 and foe.combo>=2 and player.stun<=0. and energy>=50. and player.reaction.mode in [Fighter.Reaction.LIGHT,Fighter.Reaction.STUMBLE,Fighter.Reaction.AIR]

func burst()->bool:
	if not can_burst(): return false
	bursts_used+=1
	director.stop_left=0.
	energy-=50.
	_interrupt()
	player.reaction.clear()
	player.reaction.invulnerable=.32
	_snare=0.
	_pull=0.
	_phase_time=0.
	foe._echo=0.
	foe._pulses=0
	foe.stagger(.32)
	_face_back()
	_effect("clash",true)
	_effect("parry",false)
	_push(2.55)
	foe._push(.65)
	flash("PHẢN XUNG")
	if not simulate:
		arena.play_cue("clash")
		if arena.has_method("trigger_shockwave"): arena.trigger_shockwave(player.global_position+Vector3.UP*1.1,profile.color,.26)
		arena.orbit.punch_out()
	return true

func telegraph(remaining:float)->void:
	if remaining>GLINT+.00001 or remaining<=0.: return
	glint=remaining
	if not _flashed and not simulate:
		arena.sound("parry",1.74)
	_flashed=true

func _interrupt() -> void:
	glint=0.
	if not simulate and _kind!=-1:
		player.avatar.relax()
	_kind = -1
	_signature = false
	_queued = -1
	_windup = 0.
	_counter_time = maxf(_counter_time,.74)
	if is_instance_valid(_warning):
		_warning.retire()

func _in_range(distance: float, directional: bool) -> bool:
	var gap := rival.position-player.position
	return gap.length()<=distance and (not directional or gap.length_squared()<.04 or player.basis.z.dot(gap.normalized())>.20)

func reach(move: int) -> float:
	return _reach_base(move)*(1.23 if profile.id=="hcmus" and spectrum else 1.)

func _reach_base(move: int) -> float:
	if move==5:
		return TECH_RANGE[profile.id]
	if move==4:
		return REACH[profile.id]
	return RANGE[profile.id][move]

func _begin(kind: int) -> void:
	if kind not in [0,1,2,3] or player.guarding or player.dodge_time>0. or immobilized():
		return
	if (kind==1 and heavy_cd>0.) or (kind==0 and _stage==2 and light_cd>0.): return
	if kind>=2:
		var cd := tech_cooldown if kind==3 else skill_cooldown
		var cost := TECH_COST if kind==3 else SKILL_COST
		if cd>0.:
			_say("Hồi chiêu  ·  %.1f s"%cd)
			return
		if energy<cost:
			_say("Cần %d năng lượng"%int(cost))
			return
		if kind==3 and player.height>0.:
			_say("Cần tiếp đất")
			return
		if kind==3 and profile.id not in ["ussh","uel","uth"] and not _in_range(reach(5),true):
			_say("Hướng về đối thủ và đến gần hơn")
			return
		energy-=cost
		if kind==2:
			skill_cooldown = delay(4)
		else:
			tech_cooldown = delay(5)
	if foe and foe._contract_time>0. and foe._contract_tax_cd<=0.:
		foe._tax_contract(8.)
	_kind = kind
	_break_guard=kind==1 and profile.id=="hcmut" and marks==3
	_flashed=false
	move_id = _stage if kind==0 else kind+2
	if kind==1: heavy_cd=delay(3)
	if move_id==2: light_cd=delay(2)
	if kind!=0:
		_stage=0
	_signature = human and not director.online and kind==2 and combo>=2 and _in_range(REACH[profile.id],profile.id!="hcmut")
	_duration = LENGTH[profile.id][move_id]
	# Earliest contact leaves at least 45 ms to gather and 80 ms to drive.
	_peak = maxf(CONTACT[profile.id][move_id],.125/_duration)
	if kind==1:
		# Preserve the data recovery and allow a full 12-tick warning.
		var extra:=maxf(0.,GLINT-_duration*_peak)
		_peak=(_duration*_peak+extra)/(_duration+extra)
		_duration+=extra
		telegraph(_duration*_peak)
	# Repeated heavies need a longer recovery, never a slower opening.
	# A different attack or a short pause restores the original cadence.
	_heavy_streak = mini(3, _heavy_streak + 1) if kind == 1 else 0
	if _heavy_streak >= 3:
		var contact := _duration * _peak
		_duration += .24
		_peak = contact / _duration
	_heavy_window = _duration + .55 if kind == 1 else 0.
	_elapsed = 0.
	_struck = false
	var gap := rival.position-player.position
	if gap.length()<5.6 and player.basis.z.dot(gap.normalized())>.2:
		var yaw := atan2(gap.x,gap.z)
		if not simulate:
			player.avatar.rotation.y -= angle_difference(player.rotation.y,yaw)
		player.rotation.y = yaw
	# Smooth magnetic micro-step forward on melee swings when closing mid-range gap (2.25m..3.85m)!
	var planar_gap := Vector3(gap.x, 0.0, gap.z)
	if kind in [0, 1] and profile.id != "hcmus" and planar_gap.length() > 2.25 and planar_gap.length() < 3.85:
		_lunge_dir = planar_gap.normalized()
		_lunge_left = minf(0.11, _duration * _peak * 0.85)
	else:
		_lunge_left = 0.0
	if not simulate:
		arena.sound("whoosh",1.21 if move_id<2 else .84)
	if not simulate and profile.id=="uit" and move_id==1:
		player.avatar.relics.split(true)
	if kind==2:
		if not _signature:
			_effect("charge",false)
		_say(SKILLS[profile.id])
	elif kind==3:
		_say(TECHS[profile.id])
	else:
		_say(MOVES[profile.id][move_id])

func immobilized() -> bool:
	return player.reaction.locked() or _phase_time>0. or _pull>0. or _snare>0. or player.stun>0.

func may_evade() -> bool:
	return _kind<0 or (_struck and _phase_time<=0. and _pull<=0.)

func may_jump() -> bool:
	return _kind<0 or (_struck and rival.reaction.mode==Fighter.Reaction.AIR and _phase_time<=0.)

func cancel_launch() -> void:
	if _kind>=0 and may_jump():
		_interrupt()

func act(dt: float, request: int) -> void:
	var e_mul:float=(1.20 if perk_id==1 else 1.0)*float(survival_mods.get("energy_mul",1.0))
	energy = minf(100.,energy+dt*3.15*e_mul)
	charge(dt*1.15*(1.25 if boss_mode else 1.0))
	_heavy_window = maxf(0., _heavy_window-dt)
	if _heavy_window<=0.:
		_heavy_streak = 0
	pressure=maxf(0.,pressure-dt*1.1)
	_chain_time = maxf(0.,_chain_time-dt)
	if _chain_time<=0.:
		_break_chain()
	_message_time-=dt
	if _message_time<=0.:
		message=""
	_fields(dt)
	if player.dodge_time>0. and not _dashing:
		if can_chase():
			# LAO TRUY KÍCH (Chase Dash): rocket straight to the launched/knocked-back opponent!
			var cdir := rival.position - player.position
			cdir.y = 0.0
			var c_norm := cdir.normalized() if cdir.length_squared() > 0.01 else player.basis.z
			var raw_dst := rival.position - c_norm * 1.15
			var clamped := Vector2(raw_dst.x, raw_dst.z).limit_length(Fighter.LIMIT)
			_chase_from = player.position
			_chase_to = Vector3(clamped.x, player.position.y, clamped.y)
			_chase_left = 0.18
			player.dodge_time = 0.18
			player.cooldown = 0.62
			_chase_window = 0.0
			_chase_boost = 1.45
			energy = minf(100., energy + 10.)
			_face_back()
			flash("⚡ LAO TRUY KÍCH!")
			_effect("dash", false)
			if not simulate:
				player.avatar.relics.split(false)
				arena.sound("tag", 1.18)
				if arena.has_method("trigger_shockwave"): arena.trigger_shockwave(player.global_position + Vector3.UP * 1.1, Color("ffd97d"), 0.22)
		else:
			_effect("dash",false)
		if foe and foe._contract_time>0. and foe._contract_tax_cd<=0.:
			foe._tax_contract(8.)
	if _dashing and player.dodge_time<=0. and profile.id=="hcmus":
		_effect("arrival",false)
	_dashing=player.dodge_time>0.
	if request>=0:
		_queued=request
		_queue_time=INPUT_WINDOW
	else:
		_queue_time-=director._wall if director._wall>0. else dt
	if _queue_time<=0.:
		_queued=-1
	if player.dodge_time>0. or player.guarding or player.reaction.locked() or _snare>0. or _pull>0. or player.stun>0.:
		if _kind>=0:
			_interrupt()
		return
	# Fluid Hit-Confirm Combo Cancel: cancel Light recovery into next Light/Heavy/Skill, or Heavy recovery into Skill!
	if _kind>=0 and _struck and combo>0 and _queued>=0 and _duration>0.01:
		var prog := _elapsed / _duration
		var can_light_cancel := _kind == 0 and move_id < 2 and prog >= _peak + 0.14 and (_queued != 1 or heavy_cd <= 0.)
		var can_heavy_cancel := _kind == 1 and prog >= _peak + 0.18 and _queued in [2, 3]
		if can_light_cancel or can_heavy_cancel:
			var nxt := _queued
			var is_finisher := combo >= 2 and nxt in [1, 2, 3]
			_queued = -1
			_kind = -1
			_begin(nxt)
			if _kind >= 0:
				_combo_finisher = is_finisher
				return
	if _kind==-1 and _queued>=0:
		if _queued==1 and heavy_cd>0.: return
		_begin(_queued)
		_queued=-1
	if _kind<0:
		return
	_elapsed+=dt
	if move_id==3 and not _struck: telegraph(_duration*_peak-_elapsed)
	var t:=minf(1.,_elapsed/_duration)
	if not simulate:
		player.avatar.perform(move_id,t,_peak,_duration)
	if not _struck and t>=_peak:
		_struck=true
		glint=0.
		_impact()
	if t>=1.:
		_kind=-1

func _break_chain() -> void:
	combo=0
	_stage=0
	_chain_time=0.

static func falloff(n: int) -> float:
	return RULES.comboScaling.table[clampi(n-1,0,RULES.comboScaling.table.size()-1)]

# All sources, including delayed pulses, use the same scaling and guard test.
func deal(raw: int, can_counter:=true, direct:=false, pulse:=-1,source:=-1,load_points:=-1.) -> bool:
	if rival.dodge_time>0. and hp>0 and foe.hp>0: foe.perfect_evade()
	if rival.reaction.protected() or rival.dodge_time>0. or foe.hp<=0 or hp<=0:
		_break_chain()
		return false
	var pve_parry_grace := 0.025 if (foe.human and not director.online and director.practice_mode < 0) else 0.0
	var parry_win:=RULES.windows.parryMs*.001+(0.030 if foe.perk_id==2 else 0.0)+pve_parry_grace
	if can_counter and rival.guarding and not rival.parry_used and rival.guard_age<=parry_win+1e-6:
		rival.parry_used=true
		foe.parries+=1
		foe.charge(15.,true)
		var p_heal:int=int(foe.survival_mods.get("parry_heal",0))
		if p_heal>0:
			foe.hp=mini(foe.max_hp_limit,foe.hp+p_heal)
			foe.charge(15.,true)
		foe._effect("parry",false)
		foe.show_sign(false)
		foe.flash("PHẢN ĐÒN +%d HP"%p_heal if p_heal>0 else "PHẢN ĐÒN")
		if not simulate:
			arena.sound("parry",1.)
			if arena.has_method("vibrate"): arena.vibrate(44)
			if arena.has_method("trigger_impact_frame"): arena.trigger_impact_frame(foe.profile.color,.055)
			if arena.has_method("tint_arena_energy"): arena.tint_arena_energy(foe.profile.color)
			var contact:Vector3=rival.global_position+Vector3.UP*1.39+rival.basis.z*.52
			arena.orbit.strike((rival.position-player.position).normalized(),.086,-3.6,contact)
		director.parry_time=.25
		director.notice("PHẢN ĐÒN  ·  "+foe.profile.school)
		stagger(.65)
		strain(35.)
		return false
	if can_counter and foe._ward>0. and _in_range(3.25,false):
		foe.reprise()
		_break_chain()
		return false
	var breaker:=direct and pulse<0 and move_id==3 and _break_guard and rival.guarding
	if direct and pulse<0 and move_id==3 and _break_guard: marks=0
	var blocked := rival.guarding and not breaker
	var damp:=BLOCKED
	if profile.id=="hcmus" and (_piercing if direct else spectrum):
		damp+=.30*(1.-BLOCKED)
	if not blocked and direct and profile.id=="ussh" and move_id==3:
		raw+=marks*4
	if not blocked and direct and profile.id=="uth" and move_id==3 and marks>=3:
		raw+=18
		marks=0
		rival.slowed=maxf(rival.slowed,1.4)
		skill_cooldown*=.70
		tech_cooldown*=.70
		flash("GIAO HÀNG HỎA TỐC!")
	var contract_breach: bool = not blocked and direct and profile.id=="uel" and move_id==3 and _contract_time>0.
	if contract_breach:
		_contract_time=0.
		if is_instance_valid(_contract_ring): _contract_ring.visible=false
		raw+=24
		var stolen: float = minf(16.,foe.energy)
		foe.energy=maxf(0.,foe.energy-stolen)
		energy=minf(100.,energy+stolen)
		foe.strain(25.)
		_effect("contract_breach",true)
		if not simulate:
			if arena.has_method("trigger_impact_frame"): arena.trigger_impact_frame(Color("ffc145"),.055)
			if arena.has_method("trigger_shockwave"): arena.trigger_shockwave(rival.global_position+Vector3.UP*1.15,Color("ffc145"),.28)
		flash("VI PHẠM HỢP ĐỒNG!")
	var strike_id:=source if source>=0 else (5 if pulse>=0 else move_id)
	var perk_dmg:=1.0
	if perk_id==2 and strike_id in [0,1,2]: perk_dmg=0.95
	elif perk_id==3 and strike_id==3: perk_dmg=1.10
	var thunder_lvl:int=int(survival_mods.get("thunder_heavy",0))
	if not blocked and strike_id==3 and thunder_lvl>0:
		raw+=22*thunder_lvl
		foe.strain(15.*thunder_lvl)
	var phantom_hit: bool = not blocked and direct and _phantom_counter > 0.0
	if phantom_hit:
		_phantom_counter = 0.0
		raw = roundi(float(raw) * 1.35)
		foe.strain(18.)
		flash("⚡ PHẢN CÔNG CHỚP NHOÁNG!")
		if not simulate:
			if arena.has_method("trigger_impact_frame"): arena.trigger_impact_frame(Color("4ee6ff"), .055)
			if arena.has_method("trigger_shockwave"): arena.trigger_shockwave(rival.global_position + Vector3.UP * 1.15, Color("4ee6ff"), .26)
			arena.sound("parry", 1.24)
	var finisher_hit: bool = not blocked and direct and _combo_finisher
	if direct:
		_combo_finisher = false
	if finisher_hit:
		raw = roundi(float(raw) * 1.15)
		charge(6., true)
		flash("★ KẾT LIỄU CHUỖI! +15%")
		if not simulate:
			if arena.has_method("trigger_shockwave"): arena.trigger_shockwave(rival.global_position + Vector3.UP * 1.15, Color("ffd97d"), .24)
	var air_slam: bool = not blocked and direct and (_chase_boost > 0.0 or (rival.height > 0.24 and combo >= 2))
	if air_slam:
		_chase_boost = 0.0
		raw = roundi(float(raw) * 1.20)
		foe.strain(16.)
		flash("⚡ ĐẬP KHÔNG TRUNG! +20%")
		if not simulate:
			if arena.has_method("trigger_impact_frame"): arena.trigger_impact_frame(Color("ffd97d"), .050)
			if arena.has_method("trigger_shockwave"): arena.trigger_shockwave(rival.global_position + Vector3.UP * 1.0, Color("ffd97d"), .26)
			if arena.has_method("trigger_floor_crack"): arena.trigger_floor_crack(rival.position, profile.color, 2.15)
	var normal_ai_scale := 0.82 if (not human and not director.online and not director.hard and not boss_mode and director.practice_mode < 0) else 1.0
	var surv_dmg:float=float(survival_mods.get("dmg_mul",1.0))*float(foe.survival_mods.get("dmg_taken",1.0))*normal_ai_scale
	var amount := maxi(1,roundi(raw*falloff(combo+1)*(damp if blocked else 1.)*(RULES.deadline.damage if deadline else 1.)*perk_dmg*surv_dmg))
	var hp_before:int=foe.hp
	foe.wound(amount)
	damage_dealt+=hp_before-foe.hp
	charge(amount*.034*(1.25 if boss_mode else 1.0))
	foe.charge(amount*.043*(1.25 if foe.boss_mode else 1.0))
	# Field ticks can overlap a different attack. Attribute the freeze to the
	# opening pulse only, independently of the move currently being animated.
	var strike:=strike_id
	var ending:bool=foe.player.broken>0. and (strike==3 or foe.hp<=0)
	if ending: foe.recover_posture()
	var weight:=0. if blocked else (1. if direct and strike>=3 and pulse<=0 else (.66 if direct and strike==2 else .33))
	var solid:=weight>.5 or (direct and not blocked and pulse<0)
	if solid:
		director.stop_left=maxf(director.stop_left,.055 if weight>.9 else .035)
	var axis:=(rival.position-player.position).normalized()
	var level:=Fighter.Reaction.LIGHT
	if blocked: level=Fighter.Reaction.BLOCK
	elif contract_breach: level=Fighter.Reaction.DOWN
	elif direct and strike==2 and profile.id=="hcmus": level=Fighter.Reaction.AIR
	elif direct and (strike==2 or strike==3) and not breaker: level=Fighter.Reaction.AIR
	elif weight>.9: level=Fighter.Reaction.STUMBLE
	# UTH Freight Rush carries Super Armor against light pokes!
	var armored:bool = foe._freight_time>0. and not blocked and strike<3 and not contract_breach
	if direct and strike==5 and profile.id=="ussh" and not blocked:
		level=Fighter.Reaction.LIGHT
	if (not blocked and not armored) or foe.hp<=0: foe._interrupt()
	if rival.broken<=0. and (not armored or foe.hp<=0): rival.react(level,axis,foe.hp<=0)
	if not simulate:
		rival.avatar.hit(blocked,axis,weight)
		if direct and not blocked and strike<4 and arc:
			arc.fire(strike,weight>.5)
		if is_instance_valid(arena.controls):
			arena.controls.damage_number(rival.global_position,amount,blocked,weight>.5,profile.color)
		if solid:
			player.avatar._freeze=director.stop_left
			rival.avatar._freeze=director.stop_left
		if weight>.5:
			var tilt:=4.1 if strike==3 else (2.6 if strike==2 else 3.2)
			arena.orbit.strike(axis,.016+.078*weight,tilt)
		elif direct and not blocked and pulse<0:
			arena.orbit.strike(axis,.04,0.)
		else:
			arena.orbit.impact(.016+.078*weight,axis)
		arena.sound("guard" if blocked else ("hit3" if weight>.5 else ("hit2" if strike==1 else "hit1")),1.06 if weight<.85 else .92)
		if arena.has_method("vibrate"):
			arena.vibrate(32 if weight>.85 else (18 if weight>.45 else 11))
		if weight>.5:
			arena.illuminate(rival.global_position+Vector3.UP*1.32-axis*.47,profile.color,weight)
			if strike>=3 and arena.has_method("trigger_floor_crack"):
				arena.trigger_floor_crack(rival.position,profile.color,1.95 if strike==3 else 1.65)
			if arena.has_method("tint_arena_energy"):
				arena.tint_arena_energy(profile.color)
		if blocked:
			foe._effect("block",false)
	if not ending:
		var load_value:float=load_points if load_points>=0. else Data.POSTURE[profile.id][strike]
		foe.strain(load_value*((1.25 if strike==3 else .6) if blocked else 1.),breaker)
	if blocked:
		if direct and strike>=2 and pulse<=0 and rival.broken<=0.:
			_push(.48)
			foe._push(.42)
		_break_chain()
		return false
	if direct:
		_passive()
	foe.pressure=minf(5.,foe.pressure+1.)
	foe._break_chain()
	combo+=1
	best_combo=maxi(best_combo,combo)
	if combo >= 4:
		charge(2.5, true)
	_chain_time=1.35
	if direct and not blocked and (level == Fighter.Reaction.AIR or level == Fighter.Reaction.DOWN or strike >= 3):
		_chase_window = 1.30
	if human and director.has_method("record_trial_hit"):
		director.record_trial_hit(strike)
	return true

func _impact() -> void:
	if move_id==3 and director.try_clash(self):
		return
	_piercing=spectrum
	if rival.dodge_time>0.:
		var v:=rival.dodge_origin-player.position
		if v.length()<=reach(move_id) and (player.basis.z.dot(v.normalized())>.2 or (move_id==4 and profile.id=="hcmut")):
			foe.perfect_evade()
	if _kind==3:
		_technique()
		if profile.id=="hcmus": spectrum=not spectrum
		return
	var special:=_kind==2
	# UTH Skill 1: Armored Express Freight Rush (4.0m high-speed surge + Cargo detonation!)
	if special and profile.id=="uth":
		var dir:=rival.position-player.position
		dir.y=0.
		_freight_dir = dir.normalized() if dir.length_squared()>.04 else player.basis.z
		_freight_time = 0.28
		_freight_hit = false
		_effect("freight_rush",false)
		if not simulate:
			player.avatar.relics.split(false)
			arena.sound("whoosh",.76)
		return
	# UEL Skill 1: 3-Wave Travelling Bullish Candlestick Surge (1.8m -> 3.1m -> 4.4m)
	if special and profile.id=="uel":
		var dir:=rival.position-player.position
		dir.y=0.
		_candle_dir = dir.normalized() if dir.length_squared()>.04 else player.basis.z
		_candle_origin = player.position
		_candle_waves = 3
		_candle_cd = 0.0
		_say("Sóng Biểu Đồ Nến  ·  3 Phiên")
		return
	var aimed:=_in_range(reach(move_id),not(special and profile.id=="hcmut"))
	var connected:=aimed and rival.dodge_time<=0. and not rival.reaction.protected()
	if aimed and not connected and foe.profile.id=="hcmut" and _in_range(3.25,false):
		foe.marks=mini(3,foe.marks+1)
	if special and profile.id=="hcmus": spectrum=not spectrum
	var shape:String=profile.id if special else "form"
	# The mechanical uppercut now follows the wrist and target directly.
	# A floor helix at a fixed distance obscured the actual point of contact.
	if not (connected and profile.id=="hcmut" and move_id==3 and arc):
		_effect(shape,connected)
	if not connected:
		_break_chain()
		return
	var amount:int=POWER[profile.id][move_id]
	if special and profile.id in ["uit","uth"]: amount-=roundi(amount*.25)
	var empowered:=not special and _buff>0.
	if empowered:
		amount+=roundi(POWER[profile.id][5]*.2)
		_buff=0.
	var before:int=foe.hp
	if not deal(amount,true,true,-1,-1,Data.POSTURE[profile.id][4]*.75 if special and profile.id in ["uit","uth"] else -1.):
		return
	if not special:
		_stage=(move_id+1)%3 if _kind==0 else 0
		energy=minf(100.,energy+4.)
		_say("%s  ·  ×%d  ·  −%d"%[MOVES[profile.id][move_id],combo,before-foe.hp])
		if empowered:
			_effect("echo",true)
	else:
		_say("%s  ·  ×%d"%[SKILLS[profile.id],combo])
	match profile.id:
		"hcmut":
			if move_id>=2:
				rival.reaction.slide=1.52 if move_id==4 else (1.12 if move_id==2 else .63)
		"ussh":
			if special:
				foe._snare=.85
				foe._interrupt()
		"uel":
			if move_id==3:
				rival.reaction.slide=.72
		"hcmus":
			if move_id==2:
				# Converge in the air without adding a second horizontal push.
				foe.pull_toward(player.position,1.20)
		"uit":
			if move_id==2 and not simulate:
				rival.avatar.relics._glitch=.155
			if move_id==3:
				_cross()
			if special:
				_echo=.24
		"uth":
			if move_id>=2:
				rival.reaction.slide=1.18 if move_id==3 else .88
			if move_id==3 and _cargo_time>0. and rival.position.distance_to(_cargo_pos)<=2.8:
				_detonate_cargo()

func _push(amount: float) -> void:
	var before:=rival.position
	var dir:=rival.position-player.position
	dir.y=0.
	var pos:=(before+dir.normalized()*amount)
	var planar:=Vector2(pos.x,pos.z).limit_length(Fighter.LIMIT)
	rival.position=Vector3(planar.x,before.y,planar.y)
	if not simulate:
		rival.avatar.follow_push(rival.basis.inverse()*(before-rival.position))

func _cross() -> void:
	var axis:=rival.position-player.position
	axis.y=0.
	axis=axis.normalized() if not axis.is_zero_approx() else player.basis.z
	_phase_from=player.position
	for angle in [0.,PI*.48,-PI*.48,PI*.77,-PI*.77,PI]:
		_phase_to=rival.position+axis.rotated(Vector3.UP,angle)*1.18
		_phase_to.y=player.position.y
		if Vector2(_phase_to.x,_phase_to.z).length()<=Fighter.LIMIT:
			break
	if not simulate: player.avatar.relics.split(false)
	_phase_time=.19
	_phase_yaw=player.rotation.y
	_effect("phase",true)

func pull_toward(point: Vector3, separation: float) -> void:
	if player.broken>0.: return
	_interrupt()
	player.reaction.slide=0.
	_pull=.36
	_pull_from=player.position
	_pull_to=point.lerp(_pull_from,minf(1.,separation/maxf(.01,point.distance_to(_pull_from))))

func reprise() -> void:
	_clear_ward()
	deal(roundi(POWER[profile.id][5]*.75),false,false,-1,5,Data.POSTURE[profile.id][5]*.75)
	energy=minf(100.,energy+12.)
	_effect("reprise",true)
	_say("%s  ·  Phản đòn +12 NL" % TECHS[profile.id])

func _technique() -> void:
	if profile.id not in ["ussh","uel","uth"] and not _in_range(reach(5),true):
		_say("Ngoài tầm")
		return
	match profile.id:
		"hcmut":
			_effect("magnet",true)
			if deal(POWER.hcmut[5],true,true):
				foe.pull_toward(player.position,1.22)
		"ussh":
			_ward=2.4
			_barrier=_effect("petals",false)
			if _in_range(2.65,false):
				deal(roundi(POWER.ussh[5]*.25),true,true,-1,5,Data.POSTURE.ussh[5]*.25)
		"hcmus":
			_center=rival.position
			_pulses=4
			_interval=0.
			_effect("well",true)
		"uit":
			if deal(roundi(POWER[profile.id][5]*.8),true,true):
				_cross()
				_buff=2.
				foe._interrupt()
		"uth":
			# Deployable 3D Shipping Container! If one is already active and enemy is near, detonate it; else drop new one!
			if _cargo_time>0. and rival.position.distance_to(_cargo_pos)<=3.2:
				_detonate_cargo()
				return
			var target_pos:Vector3 = rival.position if _in_range(4.8,true) else player.position+player.basis.z*2.5
			var clamped:=Vector2(target_pos.x,target_pos.z).limit_length(Fighter.LIMIT-0.4)
			_cargo_pos=Vector3(clamped.x,0.,clamped.y)
			_cargo_time=7.0
			_show_cargo_prop()
			_spawn_at("cargo_drop",_cargo_pos+Vector3.UP*2.4,_cargo_pos+Vector3.UP*0.15)
			if rival.position.distance_to(_cargo_pos)<=1.95:
				deal(roundi(POWER.uth[5]*.85),true,true,-1,5,Data.POSTURE.uth[5]*.8)
			flash("THẢ KIỆN CONTAINER!")
		"uel":
			# Binding Legal Contract (Subpoena): stamps a 5s audit contract on rival!
			if not _in_range(reach(5),false):
				_say("Ngoài tầm Trát Tòa")
				return
			_contract_time=5.0
			_contract_tax_cd=0.0
			_show_contract_prop()
			_spawn_at("contract_stamp",rival.position+Vector3.UP*2.2,rival.position+Vector3.UP*1.1)
			deal(roundi(POWER.uel[5]*.45),true,true,-1,5,Data.POSTURE.uel[5]*.45)
			flash("HỢP ĐỒNG RÀNG BUỘC · 5s!")

func _clear_ward() -> void:
	_ward=0.
	if is_instance_valid(_barrier):
		_barrier.retire()

func _fields(dt: float) -> void:
	alert_time=maxf(0.,alert_time-dt)
	light_cd=maxf(0.,light_cd-dt)
	heavy_cd=maxf(0.,heavy_cd-dt)
	if final_cd>0.:
		final_cd=maxf(0.,final_cd-dt)
		if final_cd==0.: submitted=false
	_phantom_counter = maxf(0., _phantom_counter - dt)
	_chase_window = maxf(0., _chase_window - dt)
	_chase_boost = maxf(0., _chase_boost - dt)
	if _chase_left > 0.:
		_chase_left = maxf(0., _chase_left - dt)
		var ct := 1.0 - smoothstep(0.0, 0.18, _chase_left)
		_slide(_chase_from.lerp(_chase_to, ct))
		player._dodge_direction = Vector3.ZERO
		_face_back()
	if _lunge_left > 0. and _kind >= 0 and not _struck:
		_lunge_left = maxf(0., _lunge_left - dt)
		if player.position.distance_to(rival.position) > 1.18:
			var lpos := player.position + _lunge_dir * (3.1 * dt)
			var lpl := Vector2(lpos.x, lpos.z).limit_length(Fighter.LIMIT)
			_slide(Vector3(lpl.x, player.position.y, lpl.y))
	if _escape_left>0.:
		_escape_left=maxf(0.,_escape_left-dt)
		var weight:float=1.-pow(_escape_left/maxf(.00001,_escape_left+dt),2.)
		_slide(player.position.lerp(_escape_to,weight))
		player._dodge_direction=Vector3.ZERO
		_face_back()
	elif player.dodge_used and player.dodge_time>0.: _face_back()
	if player.broken>0.:
		player.broken=maxf(0.,player.broken-dt)
		if player.broken<=.00001: recover_posture()
	elif quiet>0.: quiet=maxf(0.,quiet-dt)
	else: posture=maxf(0.,posture-dt*RULES.stun.regenPerSec)
	player.slowed=maxf(0.,player.slowed-dt)
	speed_boost=maxf(0.,speed_boost-dt)
	player.speed_scale=(1.22 if speed_boost>0. else 1.0)*float(survival_mods.get("speed_mul",1.0))
	player.stun=maxf(0.,player.stun-dt)
	skill_cooldown=maxf(0.,skill_cooldown-dt)
	tech_cooldown=maxf(0.,tech_cooldown-dt)
	_buff=maxf(0.,_buff-dt)
	_snare=maxf(0.,_snare-dt)
	if _ward>0.:
		_ward-=dt
		if _ward<=0.:
			_clear_ward()
		elif is_instance_valid(_barrier):
			_barrier.position=player.position
	if _echo>0.:
		_echo-=dt
		if _echo<=0. and _in_range(4.8,false) and deal(roundi(POWER[profile.id][4]*.25),true,false,-1,4,Data.POSTURE[profile.id][4]*.25):
			_effect("echo",true)
	if _pull>0.:
		_pull=maxf(0.,_pull-dt)
		_slide(_pull_from.lerp(_pull_to,1.-smoothstep(0.,.36,_pull)))
	if _phase_time>0.:
		_phase_time=maxf(0.,_phase_time-dt)
		var t:=1.-smoothstep(0.,.19,_phase_time)
		var gap:=rival.position-_phase_to
		_slide(_phase_from.lerp(_phase_to,t))
		player.rotation.y=lerp_angle(_phase_yaw,atan2(gap.x,gap.z),t)
		if _phase_time<=0.:
			_effect("grid",false)
	if _pulses>0 and foe.hp>0:
		_interval-=dt
		var gap:=_center-rival.position
		if gap.length()<1.82 and not rival.reaction.protected() and rival.dodge_time<=0. and not rival.guarding:
			rival.position+=gap*(1.-exp(-dt*2.9))
		if _interval<=0.:
			_pulses-=1
			_interval+=.42
			if gap.length()<1.82 and deal(floori(POWER.hcmus[5]*.25)+(1 if _pulses==0 else 0),true,true,3-_pulses,5,Data.POSTURE.hcmus[5]*.25):
				_say("Giếng hấp dẫn  ·  Nhịp %d/4"%(4-_pulses))
				if _pulses==0:
					_effect("finish",true)
	# UTH Armored Express Freight Rush (4.0m surge + Container detonation)
	if _freight_time>0.:
		_freight_time=maxf(0.,_freight_time-dt)
		var step_pos:=player.position+_freight_dir*(14.2*dt)
		var planar:=Vector2(step_pos.x,step_pos.z).limit_length(Fighter.LIMIT)
		_slide(Vector3(planar.x,player.position.y,planar.y))
		player.rotation.y=atan2(_freight_dir.x,_freight_dir.z)
		if not _freight_hit and player.position.distance_to(rival.position)<=2.15:
			_freight_hit=true
			if deal(POWER.uth[4],true,true,-1,4,Data.POSTURE.uth[4]):
				rival.reaction.slide=1.55
				_say("Tuyến Cảng Cao Tốc  ·  ×%d"%combo)
		if _cargo_time>0. and player.position.distance_to(_cargo_pos)<=1.85:
			_detonate_cargo()
	# UTH Active Deployable Shipping Container (Supply Zone regen + visual pulse)
	if _cargo_time>0.:
		_cargo_time=maxf(0.,_cargo_time-dt)
		if player.position.distance_to(_cargo_pos)<=2.55:
			energy=minf(100.,energy+dt*8.0)
		if is_instance_valid(_cargo_node):
			_cargo_node.visible=_cargo_time>0.
			_cargo_node.position=_cargo_pos+Vector3(0.,0.04*sin(_cargo_time*5.),0.)
			_cargo_node.rotation.y+=dt*0.95
	# UEL 3-Wave Travelling Candlestick Surge (1.8m -> 3.1m -> 4.4m)
	if _candle_waves>0 and foe.hp>0:
		_candle_cd-=dt
		if _candle_cd<=0.:
			var wave_idx:=3-_candle_waves # 0, 1, 2
			_candle_waves-=1
			_candle_cd+=0.17
			var dist:=1.4+1.4*wave_idx
			var raw_p:=_candle_origin+_candle_dir*dist
			var pl:=Vector2(raw_p.x,raw_p.z).limit_length(Fighter.LIMIT)
			var wpos:=Vector3(pl.x,0.,pl.y)
			_spawn_at("candle_pillar",wpos+Vector3.UP*0.1,wpos+Vector3.UP*(1.3+0.55*wave_idx))
			if not simulate:
				arena.sound("hit2" if wave_idx<2 else "hit3",0.95+0.12*wave_idx)
			if rival.position.distance_to(wpos)<=1.85:
				var dmg:=roundi(POWER.uel[4]*(0.30 if wave_idx<2 else 0.48))
				if deal(dmg,true,true,wave_idx,4,Data.POSTURE.uel[4]*0.34):
					if wave_idx==2 and rival.broken<=0.:
						rival.react(Fighter.Reaction.AIR,_candle_dir,foe.hp<=0)
					_say("Sóng Nến · Phiên %d/3"%[wave_idx+1])
	# UEL Binding Legal Contract (5s spinning ring on rival + transaction tax cooldown)
	_contract_tax_cd=maxf(0.,_contract_tax_cd-dt)
	if _contract_time>0.:
		_contract_time=maxf(0.,_contract_time-dt)
		if is_instance_valid(_contract_ring):
			_contract_ring.visible=_contract_time>0. and foe.hp>0
			_contract_ring.position=rival.position+Vector3(0.,1.18+0.08*sin(_contract_time*6.),0.)
			_contract_ring.rotation.y+=dt*2.4
	elif is_instance_valid(_contract_ring):
		_contract_ring.visible=false

func _tax_contract(amount:float)->void:
	_contract_tax_cd=0.55
	var tax: float = minf(amount,foe.energy)
	if tax<=0.5: return
	foe.energy=maxf(0.,foe.energy-tax)
	energy=minf(100.,energy+tax)
	foe.flash("THUẾ −%d NL"%int(round(tax)))
	if not simulate:
		arena.sound("parry",1.45)

func _detonate_cargo()->void:
	if _cargo_time<=0.: return
	var pos:=_cargo_pos
	_cargo_time=0.
	if is_instance_valid(_cargo_node): _cargo_node.visible=false
	_spawn_at("cargo_boom",pos+Vector3.UP*0.3,pos+Vector3.UP*2.2)
	if not simulate:
		arena.sound("break",1.12)
		if arena.has_method("trigger_impact_frame"): arena.trigger_impact_frame(profile.color,.055)
		if arena.has_method("trigger_shockwave"): arena.trigger_shockwave(pos+Vector3.UP*0.85,profile.color,.30)
		if arena.has_method("trigger_floor_crack"):
			arena.trigger_floor_crack(pos,profile.color,2.35)
		arena.orbit.impact(0.095,(pos-player.position).normalized())
	flash("KÍCH NỔ CONTAINER!")
	if rival.position.distance_to(pos)<=3.25:
		if deal(32,true,false,-1,5,24.):
			if rival.broken<=0.:
				rival.react(Fighter.Reaction.AIR,(rival.position-pos).normalized(),foe.hp<=0)

func _spawn_at(shape:String, from:Vector3, to:Vector3)->FX:
	if simulate: return null
	var fx:FX
	for slot in _effects:
		if not slot.active:
			fx=slot
			break
	if not fx:
		if _effects.size()<8:
			fx=FX.new()
			add_child(fx)
			_effects.append(fx)
		else:
			for slot in _effects:
				if slot!=_warning and slot!=_barrier and (not fx or slot._age>fx._age): fx=slot
			fx.retire()
	fx.position=player.position
	fx.rotation.y=player.rotation.y
	fx.reset_physics_interpolation()
	fx.launch(shape,profile.color,from,to,true,profile.id,move_id)
	return fx

func _show_cargo_prop()->void:
	if simulate: return
	if not is_instance_valid(_cargo_node):
		_cargo_node=Node3D.new()
		var box_m:=MeshInstance3D.new()
		var bmesh:=BoxMesh.new()
		bmesh.size=Vector3(1.15,0.82,1.55)
		box_m.mesh=bmesh
		var bmat:=StandardMaterial3D.new()
		bmat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat.albedo_color=Color(0.0,0.78,0.60,0.34)
		bmat.cull_mode=BaseMaterial3D.CULL_DISABLED
		box_m.material_override=bmat
		box_m.position=Vector3(0.,0.44,0.)
		box_m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cargo_node.add_child(box_m)
		# High-vis orange corner rails & top beacon
		var frame_mat:=StandardMaterial3D.new()
		frame_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		frame_mat.albedo_color=Color("ff7e29")
		for sx: float in [-0.57,0.57]:
			for sz: float in [-0.77,0.77]:
				var post:=MeshInstance3D.new()
				var pm:=BoxMesh.new()
				pm.size=Vector3(0.07,0.86,0.07)
				post.mesh=pm
				post.material_override=frame_mat
				post.position=Vector3(sx,0.44,sz)
				post.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_cargo_node.add_child(post)
		var ring:=MeshInstance3D.new()
		var rm:=TorusMesh.new()
		rm.inner_radius=2.38
		rm.outer_radius=2.52
		ring.mesh=rm
		var rmat:=StandardMaterial3D.new()
		rmat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.albedo_color=Color(0.0,0.92,0.72,0.45)
		ring.material_override=rmat
		ring.position=Vector3(0.,0.04,0.)
		ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cargo_node.add_child(ring)
		add_child(_cargo_node)
	_cargo_node.position=_cargo_pos
	_cargo_node.visible=true

func _show_contract_prop()->void:
	if simulate: return
	if not is_instance_valid(_contract_ring):
		_contract_ring=Node3D.new()
		var tor:=MeshInstance3D.new()
		var tm:=TorusMesh.new()
		tm.inner_radius=0.72
		tm.outer_radius=0.80
		tor.mesh=tm
		var mat:=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color=Color(1.0,0.76,0.22,0.85)
		tor.material_override=mat
		tor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_contract_ring.add_child(tor)
		var tor2:=MeshInstance3D.new()
		var tm2:=TorusMesh.new()
		tm2.inner_radius=0.84
		tm2.outer_radius=0.89
		tor2.mesh=tm2
		var mat2:=StandardMaterial3D.new()
		mat2.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat2.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat2.albedo_color=Color(0.22,0.52,1.0,0.72)
		tor2.material_override=mat2
		tor2.rotation=Vector3(0.42,0.,0.35)
		tor2.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_contract_ring.add_child(tor2)
		add_child(_contract_ring)
	_contract_ring.position=rival.position+Vector3(0.,1.18,0.)
	_contract_ring.visible=true

func _slide(p: Vector3) -> void:
	player.position=Vector3(p.x,player.position.y,p.z)

func closeup() -> float:
	if not _signature or _kind!=2 or _struck or hp<=0 or foe.hp<=0:
		return -1.
	return minf(1.,_elapsed/(_duration*_peak))

func reserve_effects()->void:
	if simulate or not _effects.is_empty(): return
	arc=preload("res://scenes/arena/contact_arc.gd").new()
	add_child(arc)
	arc.setup(self)
	for i in 8:
		var slot:=FX.new()
		add_child(slot)
		slot.reserve()
		_effects.append(slot)
	for shape in ["fracture","parry","clash","block","deadline"]:
		var ring:=FX.new()
		add_child(ring)
		ring.reserve()
		ring.position=player.position
		ring.rotation.y=player.rotation.y
		var origin:=ring.to_global(Vector3(0.,1.26,0.))
		var target:=ring.to_global(Vector3(0.,1.38,2.2)) if shape=="clash" else origin
		ring.launch(shape,profile.color,origin,target,shape=="clash",profile.id,3)
		ring.retire()
		_baked[shape]=ring

func _effect(shape: String, hit: bool) -> FX:
	if simulate:
		return null
	if human and _signature and _struck:
		arena.portrait.finish(arena.orbit.gameplay_camera())
	if _baked.has(shape):
		var ring:FX=_baked[shape]
		ring.rotation.y=player.rotation.y
		ring.position=player.position
		if shape=="clash":
			ring.position=player.position.lerp(rival.position,.5)-ring.basis.z*1.10
		ring.replay()
		return ring
	var fx:FX
	for slot in _effects:
		if not slot.active:
			fx=slot
			break
	if not fx:
		if _effects.size()<8:
			fx=FX.new()
			add_child(fx)
			_effects.append(fx)
		else:
			# Never reclaim a live counter field or attack telegraph.
			for slot in _effects:
				if slot!=_warning and slot!=_barrier and (not fx or slot._age>fx._age): fx=slot
			fx.retire()
	fx.position=player.position
	fx.rotation.y=player.rotation.y
	var from:=player.avatar.origin_for(move_id)
	var to:=player.global_position+Vector3.UP*1.35+player.global_basis.z*reach(move_id)
	if hit:
		to=rival.global_position+Vector3.UP*1.38
	if shape=="fracture":
		from=player.position+Vector3.UP*1.26
		to=from
	if shape=="clash":
		to=rival.global_position+Vector3.UP*1.38
	if shape=="rollback":
		from=rival.position+Vector3.UP*1.12
		to=rival.previous_second()+Vector3.UP*1.12
	if shape=="phase":
		from=player.position+Vector3.UP*1.06
		to=_phase_to+Vector3.UP*1.12
	if shape=="petals":
		from=player.position+Vector3.UP
		to=from
	fx.reset_physics_interpolation()
	fx.launch(shape,profile.color,from,to,hit,profile.id,move_id)
	return fx


func charge(value:float,exact:=false)->void:
	if not submitted:
		rage=minf(100.,rage+value*(RULES.deadline.rage if deadline and not exact else 1.))

func wound(amount:int)->void:
	hp=maxi(0,hp-amount)
	if not deadline and hp>0 and hp<max_hp_limit*RULES.deadline.belowHp:
		deadline=true
		skill_cooldown*=RULES.deadline.cooldown
		tech_cooldown*=RULES.deadline.cooldown
		heavy_cd*=RULES.deadline.cooldown
		light_cd*=RULES.deadline.cooldown
		final_cd*=RULES.deadline.cooldown
		flash("CHẠY DEADLINE")
		_effect("deadline",false)

func stagger(seconds:float)->void:
	_interrupt()
	_escape_left=0.
	player.dodge_time=0.
	_break_chain()
	player.stun=maxf(player.stun,seconds)
	player.guarding=false
	player._velocity=Vector3.ZERO
	_phase_time=0.
	_pull=0.

func _passive()->void:
	match profile.id:
		"hcmut":
			if not _break_guard and _in_range(2.95,false):
				marks=mini(3,marks+1)
		"ussh":
			if move_id==3 and marks>0:
				_effect("ink",true)
				rival.slowed=1.5
				marks=0
			elif move_id!=3:
				marks=mini(3,marks+1)
		"hcmus":
			if move_id>=3 and not _piercing and _pulses==0:
				foe.pull_toward(player.position,maxf(1.45,player.position.distance_to(rival.position)-.68))
		"uit":
			marks=mini(3,marks+1)
			if marks==3:
				_effect("rollback",true)
				if rival.broken<=0.: foe.flash("LAG SPIKE")
				marks=0
				foe.stagger(.12)
				rival.position=rival.previous_second()
				rival.height=maxf(0.,rival.position.y-.01)
				rival._lift=0.
				if not simulate:
					arena.sound("glitch",1.)
					rival.avatar.relics._glitch=.20
		"uth":
			if move_id!=3:
				marks=mini(3,marks+1)
		"uel":
			if move_id==3 and marks>=3:
				marks=0
				var drained:=minf(18.,foe.energy)
				foe.energy=maxf(0.,foe.energy-drained)
				energy=minf(100.,energy+drained)
				var rage_tax: float = minf(10.,foe.rage)
				foe.rage=maxf(0.,foe.rage-rage_tax)
				charge(rage_tax,true)
				foe.strain(20.)
				_effect("scales_burst",true)
				flash("ĐÁO HẠN LÃI KÉP · THUẾ NỘ!")
			elif move_id!=3:
				marks=mini(3,marks+1)
