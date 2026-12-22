extends "res://scenes/arena/combatant.gd"

const Competitor = preload("res://scenes/arena/combatant.gd")
const Meta = preload("res://data/meta.gd")
const MODES := ["Đứng yên", "Di chuyển", "Phản công"]
var cpu := Competitor.new()
var trial_index := -1
var trial_step := 0
var trial_cleared := false
var trial_banner := 0.0
var boss_name := ""
var rival_hp: int:
	get: return cpu.hp
	set(value): cpu.hp=value
var practice_mode := -1
var over := false
var online:=false
var hard:=false
var _observed:=-1
var _repeats:=0
var _seen_attack:=-1.
var _reaction:=-1.
var _read_delay:=0.
var _punish:=false
var reads:=0
var elapsed_time:=0.
var _drill_time := 0.
var _recover := 0.
var rng := RandomNumberGenerator.new()
var _orders: Array[int] = []
var _rest := 1.05
var _defend := false
var _sidestep := 0.
var _evade := false
const CLOSE_END:=.45
const DETONATE:=1.15
const FILM:=1.55
const RETURN_TIME:=.35
var _bait_cd:=0.
var _escape_cd:=0.
var _exposed:=0.
var _tempo:=0.
var _last_swing:=0.
var _rapid:=0
var _circled:=false
var _counter_ready:=false
var _final_scale:=1.
var caster:Competitor
var film_time:=0.
var target_start:=Vector3.ZERO
var strike_point:=Vector3.ZERO
var final_guard:=false
var final_hit:=false
var parry_time:=0.
var clash_time:=0.
var clash_count:=0
var warning_time:=-1.
var _wall:=0.
var _step:=0.
var stop_left:=0.

# Consume only the frozen fraction of the last tick, even at 30/120 Hz.
func step_duration(wall:float)->float:
	return maxf(0.,wall-stop_left)*speed()
var _final_buffer:=0.
var _clash_axis:=Vector3.ZERO
const CampusEvents = preload("res://scenes/arena/campus_events.gd")
const TagTeam = preload("res://scenes/arena/tag_team.gd")
var chaos: Node3D
var tag: Node3D

func setup(actor: Fighter, data: Dictionary, opponent: Dictionary={}) -> void:
	var bot:=Fighter.new()
	bot.avatar.showcase=false
	bot.simulate=simulate
	add_child(bot)
	add_child(cpu)
	if opponent.is_empty():
		var idx:=Roster.FIGHTERS.find(data)
		opponent=Roster.FIGHTERS[(idx+1)%4 if idx<4 else (idx+1)%Roster.FIGHTERS.size()]
	if not simulate:
		bot.apply_profile(opponent)
	bot.simulate=simulate
	actor.simulate=simulate
	link(actor,bot,cpu,data,get_parent(),true)
	cpu.link(bot,actor,self,opponent,get_parent(),false)
	cpu.simulate=simulate
	chaos = CampusEvents.new()
	add_child(chaos)
	chaos.setup(self)
	tag = TagTeam.new()
	add_child(tag)
	_start_positions()


func configure_chaos(on: bool) -> void:
	if is_instance_valid(chaos):
		chaos.enabled = on
		chaos.reset()


func configure_tag_team(p0_partner: Dictionary, p1_partner: Dictionary) -> void:
	if is_instance_valid(tag):
		tag.setup(self, p0_partner, p1_partner)

func _start_positions() -> void:
	var line:=player.basis.z*1.39-player.basis.x*1.58
	rival.position=line
	player.rotation.y=atan2(line.x,line.z)
	rival.rotation.y=player.rotation.y+PI

func set_training(mode: int) -> void:
	practice_mode=mode
	reset_drill()

func start_trial(index: int) -> void:
	trial_index = index
	trial_step = 0
	trial_cleared = false
	trial_banner = 0.0
	set_training(0)

func record_trial_hit(move_slot: int) -> void:
	if trial_index < 0 or trial_cleared:
		return
	var list: Array = Meta.TRIALS.get(profile.id, [])
	if trial_index >= list.size():
		return
	var steps: Array = list[trial_index].steps
	if trial_step < steps.size() and int(steps[trial_step]) == move_slot:
		trial_step += 1
		if trial_step >= steps.size():
			trial_cleared = true
			trial_banner = 2.6
			Meta.mark_trial_cleared(profile.id, trial_index)
			flash("HOÀN THÀNH THỬ THÁCH!")
			if not simulate and arena.has_method("play_cue"):
				arena.play_cue("parry")
				if arena.has_method("trigger_impact_frame"):
					arena.trigger_impact_frame(profile.color, .06)
	elif int(steps[0]) == move_slot:
		trial_step = 1
	else:
		trial_step = 0

func configure_boss(label: String, boss_hp := 1400) -> void:
	boss_name = label
	hard = true
	cpu.boss_mode = true
	cpu.max_hp_limit = boss_hp
	cpu.hp = boss_hp
	if not simulate:
		rival.avatar.apply_skin(2)
		if arena.has_method("select_bgm"):
			arena.select_bgm(true)

func reset_drill() -> void:
	_observed=-1
	_repeats=0
	_seen_attack=-1.
	_reaction=-1.
	_read_delay=0.
	_bait_cd=1.3
	_escape_cd=0.
	_exposed=0.
	_tempo=0.
	_last_swing=0.
	_rapid=0
	_circled=false
	_counter_ready=false
	_punish=false
	reads=0
	stop_left=0.
	caster=null
	film_time=0.
	_final_buffer=0.
	clash_count=0
	clash_time=0.
	parry_time=0.
	warning_time=-1.
	if not simulate and arena.has_method("clear_cut"):
		arena.clear_cut()
	clear_state()
	cpu.clear_state()
	if trial_index >= 0:
		trial_step = 0
		trial_cleared = false
	if practice_mode>=0: rage=100.
	over=false
	elapsed_time=0.
	_recover=0.
	_drill_time=0.
	_orders.clear()
	_rest=1.05
	_defend=false
	_evade=false
	_sidestep=0.
	player.reset_motion()
	player.rotation.y=arena.orbit.yaw+PI if not simulate else PI
	rival.reset_motion()
	_start_positions()
	if not simulate:
		player.reset_physics_interpolation()
		rival.reset_physics_interpolation()
	if is_instance_valid(chaos):
		chaos.reset()
	if is_instance_valid(tag):
		tag.reset()

func result() -> String:
	if hp==rival_hp:
		return "Hòa"
	return "Chiến thắng" if hp>rival_hp else "Thất bại"

func tick(dt: float, request: int, wall_dt: float=-1.) -> void:
	if over:
		return
	if _recover>0.:
		stop_left=0.
		_recover-=dt
		if _recover<=0.:
			reset_drill()
		return
	if practice_mode<0:
		elapsed_time+=wall_dt if wall_dt>=0. else dt
	_step=dt
	_wall=wall_dt if wall_dt>=0. else dt
	player.remember()
	rival.remember()
	parry_time=maxf(0.,parry_time-_wall)
	stop_left=maxf(0.,stop_left-_wall)
	if dt<=0.:
		_queue_time-=_wall
		_final_buffer=maxf(0.,_final_buffer-_wall)
		return
	if clash_time>0.:
		clash_time=maxf(0.,clash_time-_wall)
		if clash_time<.00001:
			clash_time=0.
			_separate()
		return
	if caster!=null:
		_film(_wall)
		if caster!=null: return
	else:
		_drill_time+=dt
		if request==4:
			_final_buffer=INPUT_WINDOW
			request=-1
		if _final_buffer>0.:
			_final_buffer-=_wall
			if _kind<0 and not immobilized() and player.dodge_time<=0.:
				_final_buffer=0.
				if _cast(self): return
		act(dt,request)
		if rival_hp>0 and hp>0 and not locked():
			if practice_mode<0:
				_opponent(dt)
			else:
				_drill(dt)
		if is_instance_valid(chaos):
			chaos.step(dt)
		if is_instance_valid(tag):
			tag.step(dt)
		if not simulate and practice_mode<0 and is_instance_valid(arena) and is_instance_valid(arena.replay):
			arena.replay.record(self,_wall)
	if rival_hp<=0 or hp<=0:
		if practice_mode<0 and is_instance_valid(tag) and tag.enabled:
			if hp<=0: tag.try_rescue_ko(0)
			if rival_hp<=0: tag.try_rescue_ko(1)
	if rival_hp<=0 or hp<=0:
		_signature=false
		if practice_mode>=0:
			_recover=.8
			_say("Chuẩn bị lượt tập mới")
		else:
			over=true
			if not simulate and arena.has_method("trigger_ko_drama"):
				var winner_side = self if hp > rival_hp else cpu
				arena.trigger_ko_drama(winner_side.profile.color, winner_side.player.position)
	if trial_index >= 0 and not trial_cleared and combo == 0 and trial_step > 0:
		trial_step = 0
	if trial_banner > 0.0:
		trial_banner = maxf(0.0, trial_banner - _wall)

func _face(direction: Vector3,dt: float) -> void:
	if not rival.reaction.locked() and direction.length_squared()>.001:
		rival.rotation.y=rotate_toward(rival.rotation.y,atan2(direction.x,direction.z),dt*11.)

func _drill(dt: float) -> void:
	var gap:=player.position-rival.position
	var planar:=Vector3(gap.x,0,gap.z)
	cpu._fields(dt)
	cpu._chain_time=maxf(0.,cpu._chain_time-dt)
	if cpu._chain_time==0.:
		cpu._break_chain()
	# Pause the drill's committed counter during a ward touch, then resume
	# the same telegraph. A heavy interruption still cancels the action.
	if _windup>0. and _ward>0. and rival.reaction.mode==Fighter.Reaction.LIGHT:
		rival.advance(dt,Vector3.ZERO,false,false,false,true)
		return
	if _windup>0. and (cpu.immobilized() or _phase_time>0.):
		_windup=0.
		cpu.glint=0.
		_counter_time=.74
		if is_instance_valid(cpu._warning):
			cpu._warning.retire()
		if not simulate:
			rival.avatar.relax()
	if practice_mode==0 or cpu.immobilized() or _phase_time>0.:
		rival.advance(dt,Vector3.ZERO,false,false,false)
		return
	_face(planar,dt)
	if practice_mode==1:
		var radial:=planar.normalized()
		var sideways:=Vector3(radial.z,0,-radial.x)
		rival.advance(dt,radial*clampf((planar.length()-2.1)*.65,-.42,.62)+sideways*cos(_drill_time*1.6)*.42,false,false,false,true)
		return
	var walk:=planar.normalized()*.43 if planar.length()>1.95 and _windup<=0 else Vector3.ZERO
	rival.advance(dt,walk,false,false,false,true)
	if _windup>0.:
		_windup-=dt
		cpu.telegraph(_windup)
		if not simulate:
			rival.avatar.perform(3,1.-maxf(0.,_windup)/.65,.98)
		if _windup<=0.:
			if not simulate:
				rival.avatar.relax()
			cpu.glint=0.
			cpu.move_id=3
			var hit:=planar.length()<2.75 and player.dodge_time<=0. and player.height<.95
			cpu._effect("form",hit)
			if hit:
				cpu.deal(POWER[cpu.profile.id][3],true,true)
			elif player.dodge_time>0. and rival.position.distance_to(player.dodge_origin)<2.75: perfect_evade()
			_counter_time=2.1
	elif combo>0:
		_counter_time=minf(_counter_time,.35)
	else:
		_counter_time-=dt
		if _counter_time<=0. and planar.length()<2.4:
			_windup=.65
			cpu._flashed=false
			cpu._warning=cpu._effect("warning",false)

# Choose a committed string only at the start of an exchange. No access to
# the player's queued command, and no retroactive guard on the impact frame.
# Only use an attack once its animation is visible. Do not inspect the
# input buffer, and never cancel an attack in order to parry.
func _scout(dt:float,distance:float)->void:
	_read_delay=maxf(0.,_read_delay-dt)
	if _kind<0:
		_seen_attack=-1.
		_reaction=-1.
		return
	if _seen_attack<0. or _elapsed<_seen_attack or _observed!=_kind:
		# Estimate cadence only from visible starts. Pausing or delaying a
		# follow-up makes the prediction expire and exposes the early dodge.
		var gap:=elapsed_time-_last_swing
		_rapid=mini(4,_rapid+1) if gap<.90 else 0
		_tempo=lerpf(_tempo,gap,.65) if _rapid>1 else gap
		_last_swing=elapsed_time
		_circled=false
		_repeats=mini(4,_repeats+1) if _observed==_kind else 0
		_observed=_kind
		_reaction=(rng.randf_range(.16,.285)-.013*_repeats) if hard else (rng.randf_range(.28,.44)-.010*_repeats)
	_seen_attack=_elapsed
	if _reaction<0.: return
	_reaction-=dt
	if _reaction>0. or _read_delay>0. or cpu._kind!=-1 or cpu.immobilized() or rival.dodge_time>0.: return
	if _struck:
		if distance<cpu.reach(0) and _duration-_elapsed>.12 and (hard or rng.randf()<.45): _punish=true
		return
	var read_chance := (.58 + .11 * _repeats) if hard else (.28 + .06 * _repeats)
	if distance>reach(move_id)+.28 or rng.randf()>read_chance: return
	reads+=1
	_read_delay=rng.randf_range(.82,1.42) if hard else rng.randf_range(1.45,2.25)
	_orders.clear()
	_defend=true
	var ev_chance := (.74 if _break_guard else .34) if hard else (.36 if _break_guard else .15)
	_evade=rival.cooldown<=0. and rival.position.length()<5. and rng.randf()<ev_chance
	_sidestep=(-.83 if rng.randf()<.5 else .83)
	_rest=maxf(_rest,maxf(.24,_duration*_peak-_elapsed+.14))
	_punish=hard or rng.randf()<.45

func _plan() -> void:
	var roll:=rng.randf()
	var id:String=cpu.profile.id
	var spell:=cpu.skill_cooldown<=0. and cpu.energy>=SKILL_COST
	var technique:=cpu.tech_cooldown<=0. and cpu.energy>=TECH_COST
	if hard and _punish:
		_punish=false
		if spell and roll<.67: _orders.assign([2,0,0])
		elif technique and id in ["uit","hcmut","hcmus"]: _orders.assign([3,0,1])
		else: _orders.assign([0,0,0])
	elif hard and id=="hcmut" and cpu.marks==3: _orders.assign([1,0])
	elif hard and id=="ussh" and cpu.marks>=2: _orders.assign([1,0,0])
	elif hard and id=="uit" and cpu.marks>=3: _orders.assign([1,0])
	elif technique and roll<.19:
		_orders.assign([3,0,1] if id!="hcmus" else [3,1])
	elif spell and roll<.48:
		_orders.assign([0,0,2] if id!="hcmus" else [2,0,1])
	elif roll<.72:
		_orders.assign([0,0,0])
	elif roll<.88:
		_orders.assign([1,0])
	else:
		_orders.assign([0,1,1])

func _opponent(dt: float) -> void:
	var delta:=player.position-rival.position
	delta.y=0.
	var distance:=delta.length()
	var forward:=delta.normalized()
	var side:=Vector3(forward.z,0,-forward.x)
	var walk:=Vector3.ZERO
	var command:=-1
	var guard:=false
	var dash:=false
	var corner:=rival.position.length()>Fighter.LIMIT-1.3
	_escape_cd=maxf(0.,_escape_cd-dt)
	_bait_cd=maxf(0.,_bait_cd-dt)
	if rival.reaction.can_roll() and (corner or hard):
		walk=(-rival.position.normalized()+side*_sidestep).normalized() if corner else side
		dash=true
		_orders.clear()
		_rest=.25
		_defend=true
	var want_burst := (corner or combo>=3 or cpu.posture>35. or (_rapid>=1 and combo>=2)) if hard else (combo>=5 or cpu.posture>72.)
	if cpu.can_burst() and _escape_cd<=0. and want_burst:
		cpu.burst()
		_escape_cd=5.5 if hard else 9.5
		_orders.clear()
		_rest=.65 if hard else 1.15
	if cpu.rage>=100. and not cpu.submitted and rival.dodge_time<=0. and not cpu.immobilized() and cpu._kind<0 and distance<=5.6:
		if warning_time<0.:
			warning_time=.76
			cpu._effect("warning",false)
		warning_time-=dt
		_face(forward,dt)
		rival.advance(dt,Vector3.ZERO,false,false,false,true,_wall)
		cpu._fields(dt)
		if hp<=0 or cpu.immobilized(): return
		if warning_time<=0.:
			warning_time=-1.
			if player.dodge_time>0.:
				cpu.rage=94.
				notice("NÉ THÀNH CÔNG")
			elif _cast(cpu): return
		return
	warning_time=-1.
	_scout(dt,distance)
	if not cpu.immobilized() and rival.dodge_time<=0.:
		_face(forward,dt)
		if cpu._kind==-1:
			_exposed=maxf(0.,_exposed-dt)
			if hard and _bait_cd<=0. and _rest<=0. and _orders.is_empty() and distance<cpu.reach(0)+.45:
				_bait_cd=rng.randf_range(2.7,4.3)
				_rest=rng.randf_range(.32,.68)
				_sidestep=signf(_sidestep)*.6
				_defend=corner or rng.randf()<.62
				_evade=false
				_punish=_kind==1
			var pressing:=_rapid>0 and elapsed_time-_last_swing<1.12
			if _counter_ready:
				_counter_ready=false
				_rest=0.
				_orders.clear()
				if hard and distance<=cpu.reach(3) and rng.randf()<.25:
					_orders.assign([1] if cpu.heavy_cd<=0. else [0,0])
				else:
					_orders.assign([0,0])
			if pressing and _exposed<=0. and _rest<=0. and _orders.is_empty() and not _circled and distance<3.1 and cpu.posture>25.:
				_circled=true
				_orders.clear()
				_rest=.52
				_defend=true
				_punish=true
				_sidestep=1. if side.dot(rival.position)<0. else -1.
			if _rest<=0. and cpu.pressure>=(1.15 if hard else 2.0) and distance<4.0:
				# Retreat under sustained pressure. A fresh approach or a
				# delayed hit can catch the end of this visible guard.
				cpu.pressure=0.
				_rest=(4.8 if cpu.profile.id=="hcmus" else 4.35) if hard else 2.2
				_defend=hard or rng.randf()<.55
				_evade=rng.randf()<((.62 if cpu.profile.id=="hcmus" else .42) if hard else .20)
				_sidestep=rng.randf_range(-.56,.56)
			if _rest<=0. and _orders.is_empty():
				_plan()
			if _rest>0.:
				_rest=maxf(0.,_rest-dt)
				guard=(_defend or corner) and _rest>.08 and distance<4.6
				dash=_evade and rival.cooldown<=0. and distance<3.24 and rival.position.length()<5.3
				_evade=false
				if _exposed>0.:
					guard=false
					dash=false
				# Circle back to neutral after a string. A lateral dash exits a corner.
				if _exposed<=0. and _rest>.32 and _defend and rival.cooldown<=0. and distance<2.95:
					var anticipated:=elapsed_time-_last_swing>=_tempo-.09
					dash=not pressing or anticipated or corner or cpu.posture>=40. or dash
				if dash:
					walk=side*signf(_sidestep)*.68+forward*(.83 if corner else -.82)
					if corner:
						var inward:=-rival.position.normalized()
						walk=(inward*.74+side*(1. if inward.dot(side)>=0. else -1.)*.84).normalized()
				elif pressing and _rest>.20 and distance<=3.95 and _exposed<=0.:
					guard=true
					walk=(side*signf(_sidestep)*.62-forward*.77).normalized()
				elif pressing and _rest>.48 and distance>3.95:
					# Run tangentially along the rim instead of backing into it.
					guard=false
					var tangent:=side*(1. if side.dot(rival.position)<0. else -1.)
					walk=(tangent*(1. if corner else .44)-forward*(.26 if corner else 1.)).normalized()
				elif _rest>.48 and not corner and distance>3.95:
					guard=false
					walk=(side*signf(_sidestep)*.54-forward*clampf((4.6-distance)*1.3,-.55,1.)).limit_length(1.)
				elif corner:
					walk=side*signf(_sidestep)*.53-rival.position.normalized()*.38
				elif hard and _bait_cd>2.4 and distance<cpu.reach(0)+.2:
					walk=side*_sidestep-forward*.63
				elif hard and rival.position.length()>5.4:
					walk=-rival.position.normalized()*.79
				elif hard and cpu.profile.id=="hcmus" and distance<2.65:
					walk=side*_sidestep-forward*.82
				elif distance>2.58:
					walk=forward*.68
				else:
					walk=side*_sidestep-forward*(.55 if cpu.profile.id=="hcmus" else .16)
			else:
				var kind:=_orders[0]
				var slot:=cpu._stage if kind==0 else kind+2
				if distance>cpu.reach(slot)-.24:
					walk=forward*.75
				elif rival.basis.z.dot(forward)>.40 or distance<.12:
					command=_orders.pop_front()
					if _orders.is_empty():
						_rest=rng.randf_range(4.4,5.6) if hard else rng.randf_range(2.6,3.8)
						_defend=hard or rng.randf()<.45
						_sidestep=rng.randf_range(-.43,.43)
						_evade=rng.randf()<(.30 if hard else .14)
		elif cpu._kind==0 and distance>2.21:
			walk=forward*.37
	if command==1:
		_exposed=.18 if hard else .24
		_orders.clear()
		_rest=rng.randf_range(5.0,6.1)
		_defend=true
		_evade=false
	var held:=rival.guarding
	rival.advance(dt,walk,false,dash,guard,true,_wall)
	if rival.parry_used and _rapid>0 and player.stun>.38 and not _counter_ready:
		_counter_ready=true
	if rival.guarding and not held:
		# Most planned defensive stances are held blocks, not precision taps.
		# Normal AI parries rarely (14%) so players feel rewarded for clean offense; Hard AI stays sharp!
		var parry_rate := (.52 if _rapid>=1 else .35) if hard else .14
		rival.parry_used=rng.randf()>parry_rate
	cpu.act(dt,command)


func notice(label:String)->void:
	_say(label)

func speed()->float:
	if parry_time>0.: return .25
	return .31 if closeup()>=0. else 1.

func locked()->bool:
	return caster!=null or clash_time>0.

func try_clash(attacker:Competitor)->bool:
	var other:Competitor=attacker.foe
	if other._kind<0 or other._struck or other.move_id!=3 or attacker.move_id!=3: return false
	var lead:=other._duration*other._peak-other._elapsed
	# Player acts before CPU, so project both contact times to this tick.
	lead-=attacker._duration*attacker._peak-attacker._elapsed
	if attacker.human: lead-=_step
	if absf(lead)>RULES.windows.clashMs*.001+.000001 or other.immobilized() or other.player.dodge_time>0.: return false
	var delta:=rival.position-player.position
	if delta.length()>minf(reach(move_id),cpu.reach(cpu.move_id)): return false
	delta.y=0.
	var axis:=delta.normalized()
	if player.basis.z.dot(axis)<.65 or rival.basis.z.dot(axis)>-.65: return false
	_clash_axis=axis
	if not simulate:
		arena.play_cue("clash")
		if arena.has_method("trigger_impact_frame"): arena.trigger_impact_frame(profile.color.lerp(cpu.profile.color,.5),.062)
		if arena.has_method("trigger_shockwave"): arena.trigger_shockwave(player.position.lerp(rival.position,.5)+Vector3.UP*1.3,profile.color.lerp(cpu.profile.color,.5),.30)
		arena.illuminate(player.position.lerp(rival.position,.5)+Vector3.UP*1.36,profile.color.lerp(cpu.profile.color,.5),1.36)
		arena.orbit.strike(axis,.128,3.35)
	clash_time=.25
	clash_count+=1
	_orders.clear()
	_rest=.58
	for side in [self,cpu]:
		if not simulate:
			side.player.avatar.perform(side.move_id,side._peak,side._peak)
		side._effect("clash",true)
		side._interrupt()
		side._break_chain()
		side.player._velocity=Vector3.ZERO
	notice("ĐẤU LỰC")
	return true

func _separate()->void:
	var mid:=(player.position+rival.position)*.5
	mid.y=0.
	mid=mid.limit_length(Fighter.LIMIT-1.96)
	for body in [player,rival]:
		var prev:Vector3=body.position
		body.position=mid+_clash_axis*(-1.95 if body==player else 1.95)
		body.position.y=prev.y
		if not simulate:
			body.avatar.follow_push(body.basis.inverse()*(prev-body.position))

func _cast(side:Competitor)->bool:
	if side.submitted or side.rage<100.:
		side._say("Đang hồi chiêu cuối" if side.submitted else "Cần 100% Nộ")
		return false
	if side.rival.reaction.protected() or side.player._gather>0. or side.player.guarding or side.player.height>0. or side.rival.dodge_time>0. or not side._in_range(5.6,false):
		side._say("Tiếp đất, thả Đỡ và áp sát")
		return false
	caster=side
	side.ultimates_used+=1
	final_guard=side.rival.guarding
	side.rage=0.
	side.submitted=true
	side.final_cd=side.delay(6)
	_final_scale=falloff(side.combo+1)
	_final_buffer=0.
	film_time=0.
	final_hit=false
	warning_time=-1.
	parry_time=0.
	target_start=side.rival.position
	strike_point=target_start
	var axis:=target_start-side.player.position
	axis.y=0.
	if axis.length_squared()<.001: axis=side.player.basis.z
	axis=axis.normalized()
	side.player.rotation.y=atan2(axis.x,axis.z)
	side.rival.rotation.y=side.player.rotation.y+PI
	if side.profile.id=="hcmus":
		strike_point=target_start.lerp(side.player.position,.32)
		strike_point.y=target_start.y
	for actor in [self,cpu]:
		actor._interrupt()
		actor._break_chain()
		actor.player._velocity=Vector3.ZERO
		actor._pull=0.
		actor._phase_time=0.
		actor._snare=0.
		actor._echo=0.
		actor._pulses=0
		actor._clear_ward()
		actor._say("")
	_orders.clear()
	_rest=.44
	return true

# Keep all existing school animation, shader and particle keys in sync
# with the authoritative impact tick, including on headless room hosts.
func film_phase()->float:
	if film_time<CLOSE_END: return .275*film_time/CLOSE_END
	if film_time<DETONATE: return lerpf(.275,.7,inverse_lerp(CLOSE_END,DETONATE,film_time))
	return lerpf(.7,1.,inverse_lerp(DETONATE,FILM,film_time))

func _film(real_dt:float)->void:
	film_time=minf(FILM,film_time+real_dt)
	var t:=film_phase()
	if not final_hit and caster.profile.id=="hcmus":
		caster.rival.position=target_start.lerp(strike_point,smoothstep(.30,.66,t))
	if final_hit:
		caster.rival.advance(real_dt,Vector3.ZERO,false,false,final_guard,true)
	if not final_hit and film_time>=DETONATE-.000001:
		final_hit=true
		var perk_ult:=1.10 if caster.perk_id==3 else 1.0
		var tag_synergy:=1.0
		var caster_idx:=0 if caster==self else 1
		if is_instance_valid(tag) and tag.enabled and tag.can_assist(caster_idx):
			tag_synergy=1.22
			tag.assist_cd[caster_idx]=tag.ASSIST_COOLDOWN
			caster.flash("ĐỒ ÁN LIÊN NGÀNH · ×1.22!")
		var surv_dmg:float=float(caster.survival_mods.get("dmg_mul",1.0))*float(caster.foe.survival_mods.get("dmg_taken",1.0))
		var raw:float=POWER[caster.profile.id][6]*_final_scale*(RULES.deadline.damage if caster.deadline else 1.)*perk_ult*tag_synergy*surv_dmg
		var ending:bool=caster.rival.broken>0.
		if ending: caster.foe.recover_posture()
		var damage:=roundi(raw*(BLOCKED if final_guard else 1.))
		var hp_before:int=caster.foe.hp
		caster.foe.wound(damage)
		caster.damage_dealt+=hp_before-caster.foe.hp
		var vamp:float=float(caster.survival_mods.get("vamp_ult",0.0))
		if vamp>0.01 and damage>0:
			var heal_amt:=roundi(damage*vamp)
			caster.hp=mini(caster.max_hp_limit,caster.hp+heal_amt)
			caster.flash("HÚT MÁU +%d HP"%heal_amt)
		caster.foe.charge(damage*.043*(1.25 if caster.foe.boss_mode else 1.0))
		if caster.human and not final_guard:
			record_trial_hit(6)
		var axis:Vector3=(caster.rival.position-caster.player.position).normalized()
		caster.rival.film_lock=true
		caster.rival.react(Fighter.Reaction.BLOCK if final_guard else Fighter.Reaction.DOWN,axis,caster.foe.hp<=0)
		if not simulate:
			caster.show_sign(true)
			arena.sound("ultimate",1.)
			if arena.has_method("vibrate"): arena.vibrate(72)
			if arena.has_method("trigger_impact_frame"): arena.trigger_impact_frame(caster.profile.color,.072)
			if arena.has_method("trigger_shockwave"): arena.trigger_shockwave(caster.rival.global_position+Vector3.UP*1.2,caster.profile.color,.38)
			if arena.has_method("trigger_floor_crack"): arena.trigger_floor_crack(caster.rival.position,caster.profile.color,2.9)
			if arena.has_method("tint_arena_energy"): arena.tint_arena_energy(caster.profile.color)
			caster.rival.avatar.hit(final_guard,axis)
			if is_instance_valid(arena.controls):
				arena.controls.damage_number(caster.rival.global_position,damage,final_guard,true,caster.profile.color)
			arena.illuminate(caster.rival.position+Vector3.UP*1.33,caster.profile.color,1.28)
		if not ending and caster.foe.hp>0:
			caster.foe.strain(Data.POSTURE[caster.profile.id][6]*(.6 if final_guard else 1.))
		notice(caster.profile.school+"   ·   −"+str(damage)+("   ĐỠ" if final_guard else ""))
	if t>=.999999:
		caster.rival.film_lock=false
		if not simulate: caster.player.avatar.relax()
		caster=null
