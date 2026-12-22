extends RefCounted

# Per-side shoulder pitch/yaw/roll, elbow flexion. Angles are relative to
# the skinned rig's down-facing rest arms. R is the fighter's own right.
const Curves=preload("res://scenes/arena/motion_curves.gd")
const Mocap=preload("res://scenes/arena/mocap_player.gd")

static func stance(v, left: bool, beat: float, step: float, air: float) -> void:
	var s:=1. if left else -1.
	var side:="L" if left else "R"
	var idle:Vector4
	var run:Vector4
	var block:Vector4
	var evade:Vector4
	var jump:Vector4
	var wrist:=0.
	match v._role:
		"hcmut":
			idle=Vector4(-.91 if left else -.72,-s*.12,s*.26,-1.97+.14*s+.12*beat)
			run=Vector4(-.28-step*s*.92,-s*.23,s*.31,-1.48-.25*step*s)
			block=Vector4(-.81,-.4*s,.075*s,-1.58+.09*s)
			evade=Vector4(.95,-s*.12,s*.46,-.14)
			jump=Vector4(-1.32+.98*s,-s*.35,.32*s,-1.36)
			wrist=-.084
		"ussh":
			idle=Vector4(-.89,-.34,.38,-.72+.09*beat) if left else Vector4(.06,.53,-.41,-1.72-.09*beat)
			run=Vector4(-.62-step*.37,-.25,.34,-1.05) if left else Vector4(.43+step*.5,.33,-.58,-.57)
			block=Vector4(-1.23+.25*s,-.29*s,.19*s,-.6-.25*s)
			evade=Vector4(-.64,-.49,.15,-1.43) if left else Vector4(.98,.4,-1.1,-.32)
			jump=Vector4(-.95+.67*s,-s*.32,1.07*s,-.56)
			wrist=-.57 if left else .19
		"hcmus":
			idle=Vector4(-.34,-.04,.42,-1.34+.081*beat) if left else Vector4(.06-.07*beat,.33,-.21,-.68)
			run=Vector4(-.41-.16*step,.05,.44,-1.29) if left else Vector4(.53+.25*step,.24,-.39,-.26)
			block=Vector4(-1.41,-.24,.15,-.19) if left else Vector4(-.2,.73,-.17,-2.15)
			evade=Vector4(-1.14,-s*.46,-.21*s,-1.08+.15*s)
			jump=Vector4(-.21-.97*s,.1,s*.86,-.72-.23*s)
			wrist=.35 if left else -.16
		"uth":
			# Maritime-Logistics courier guard: left wrist compass forward, right anchor hook ready low
			idle=Vector4(-.74,-.20,.32,-1.45+.08*beat) if left else Vector4(.18,.28,-.36,-1.18-.08*beat)
			run=Vector4(-.45-step*.55,-.24,.34,-1.32) if left else Vector4(.68+step*.42,.26,-.48,-.48)
			block=Vector4(-.92,-.38,.12,-1.62) if left else Vector4(-.88,.42,-.18,-1.52)
			evade=Vector4(1.12,-.18,.34,-.22) if left else Vector4(-1.26,.28,-.46,-.18)
			jump=Vector4(-1.05+.72*s,-s*.28,.45*s,-1.05)
			wrist=-.14 if left else .22
		"uel":
			# Economics-Law sovereign poise: left palm holds floating Scales aloft, right hand holds Gavel poised
			idle=Vector4(-.68,-.18,.36,-1.12+.06*beat) if left else Vector4(-.18,.32,-.26,-1.28-.06*beat)
			run=Vector4(-.52-step*.22,-.16,.38,-1.18) if left else Vector4(.44+step*.34,.28,-.42,-.46)
			block=Vector4(-1.18,-.26,.16,-.72) if left else Vector4(-.96,.48,-.14,-1.54)
			evade=Vector4(-.78,-.42,.22,-1.25) if left else Vector4(.86,.36,-.88,-.34)
			jump=Vector4(-.64+.58*s,-s*.24,.92*s,-.52)
			wrist=.22 if left else -.14
		_:
			idle=Vector4(.14+.35*s,-s*.11,s*(.58+.054*beat),-.84+.34*s)
			run=Vector4(.89+.29*s*step,-s*.28,s*.55,-.33-.14*s)
			block=Vector4(-1.04+.14*s,-s*.68,-s*.17,-.9-.23*s)
			evade=Vector4(1.46,-.2,.26,-.2) if left else Vector4(-1.57,.34,-.44,-.13)
			jump=Vector4(-.41+.72*s,-.31*s,1.23*s,-.31)
			wrist=.23*s
	var arm:=idle.lerp(run,v._weight*(1.-.86*v.strafe)).lerp(block,.36*v.strafe).lerp(jump,air).lerp(block,v._guard).lerp(evade,v._dash)
	var shoulder:=deg_to_rad(Curves.peak("idle")[Curves.SHOULDER])*beat
	v._turn("Arm"+side,arm.x+v._impact*.78-shoulder,arm.y,arm.z+s*(v._impact*.42+shoulder))
	v._turn("Forearm"+side,arm.w,-s*.11,-s*.086)
	var open_palm:bool=left and v._role in ["ussh","hcmus"]
	var curl:float=(.12+.04*beat if open_palm else -.075*v._guard)
	v._turn("Hand"+side,wrist+curl+s*v._wrist_lag,-s*.27+.07*beat,-s*v._guard*.19)

# Key poses and arcs are authored for each attack. xyz = lean, torso yaw,
# side bend. w = forward weight shift. A continuous spin is applied at
# the pelvis rather than interpolating through a quaternion discontinuity.


static func attack(v, move: int, t: float, peak: float, duration:=.55) -> void:
	# Lead with the hips. A heavy can hold its wind-up, but the last part
	# of the strike always accelerates into the authored contact frame.
	var contact:=peak*duration
	var track:Dictionary=Curves.tracks[Curves.ATTACKS[clampi(move,0,2)]]
	var start:=contact-minf(.001*track.snap_ms,contact*.55)
	var gather:=minf(start,.001*track.anticipation_ms)
	var seconds:=t*duration
	var wind:=1.-pow(2.,-10.*smoothstep(0.,gather,seconds)) if seconds<gather else 1.
	var x:=clampf((seconds-start)/maxf(.005,contact-start),0.,1.)
	var drive:=smoothstep(start-.028,contact-.012,seconds)
	var fire:=Curves.expo(x)
	var whip:=fire-smoothstep(.05,.98,x)
	var hold:=contact+.001*float(track.pose_hold_ms)
	var over:=hold+.001*float(track.overshoot_ms)
	var release:=smoothstep(hold,duration,seconds) if peak<.9 else 0.
	var follow:=smoothstep(hold,over,seconds)*(1.-smoothstep(over,maxf(duration,over+.01),seconds))
	var clock_ms:float=track.anticipation_ms*minf(1.,seconds/maxf(.001,gather))+track.snap_ms*x
	if seconds>contact:
		clock_ms+=minf(seconds-contact,over-contact)*1000.+track.recovery_ms*clampf((seconds-over)/maxf(.001,duration-over),0.,1.)
	Curves.sample(track,clock_ms,v.curve_pose)
	var pose:PackedFloat32Array=v.curve_pose
	var arc:=sin(PI*fire)
	var sweep:=smoothstep(peak*.42,minf(1.,peak+.21),t)
	var force:=fire*(1.-release)
	var w:=wind*(1.-release)
	var left:Vector4
	var right:Vector4
	var spine:Vector4
	var lower:=0.
	var rotation:=0.
	var kick:=0.
	var hanging:=0.
	var grip:=0.
	var recoil:=Vector4(-.21,.33,-.25,-1.82)
	var chamber:=Vector4(.36,-.33,.39,-1.66)
	var cast:=Vector4(-1.51,.01,.19,-.12)
	var lift:=Vector4(-2.49,.12,.44,-.24)
	match v._role:
		"hcmut":
			# Lead jab, rear hook, piston, driving cross, seismic slam, magnet pull.
			match move:
				0:
					left=chamber.lerp(Vector4(-1.47,.26,.16,-.09),fire)
					right=recoil
					spine=Vector4(.19,.25,0.,-.04).lerp(Vector4(.23,-.54,-.09,.15),fire)
				1:
					left=Vector4(-.34,-.3,.29,-1.9)
					right=Vector4(.38,.2,-.98,-1.49).lerp(Vector4(-1.34,-.65,-.52,-.73),fire)
					right.z-=arc*.62
					spine=Vector4(.26,-.55,-.15,-.07).lerp(Vector4(.25,1.04,.11,.16),fire)
					lower=.064
				2:
					left=Vector4(-.52,-.43,.48,-1.97).lerp(Vector4(.55,-.31,.49,-1.43),fire)
					right=Vector4(.76,.7,-.46,-1.82).lerp(Vector4(-1.34,-.61,-.14,-.066),fire)
					spine=Vector4(.03,-.82,.21,-.11).lerp(Vector4(.48,.82,-.21,.24),fire)
					lower=.109-.055*fire
				3:
					left=Vector4(-.32,-.21,.3,-1.72)
					right=Vector4(.87,.24,-.43,-1.18).lerp(Vector4(-1.78,-.46,-.14,-.095),fire)
					spine=Vector4(.42,-.61,-.19,-.08).lerp(Vector4(.38,.78,.05,.36),fire)
					lower=.16-.071*fire
				4:
					left=lift.lerp(Vector4(-.67,.06,.29,-.21),fire)
					right=Vector4(-2.58,.05,-.53,-.36).lerp(Vector4(-.73,.15,-.28,-.12),fire)
					spine=Vector4(-.11,-.08,.05,-.07).lerp(Vector4(.91,.11,-.06,.18),fire)
					lower=.132*fire
				_:
					var tug:=smoothstep(peak,.74,t)
					left=chamber.lerp(cast,fire).lerp(Vector4(-.32,-.36,.59,-1.48),tug)
					right=recoil.lerp(Vector4(-1.52,.06,-.15,-.07),fire).lerp(Vector4(.53,.33,-.56,-1.79),tug)
					spine=Vector4(.13+.29*fire-.56*tug,.61-.47*fire-.81*tug,0.,.18*fire-.31*tug)
					lower=.08
		"ussh":
			# A palm paints across the opponent, then the right leg draws a
			# circle. The finishing seal has two distinct, stacked palms.
			grip=-.52
			match move:
				0:
					left=Vector4(-.19,.76,1.15,-.44).lerp(Vector4(-1.61,-.44,.12,-.21),fire)
					right=Vector4(.12,.33,-.4,-1.68)
					spine=Vector4(.04,.51,-.12,-.052).lerp(Vector4(.16,-.43,.1,.14),fire)
				1:
					left=Vector4(-.34,.21,1.09,-.41)
					right=Vector4(-.63,.25,-.83,-.82)
					kick=fire*(1.-smoothstep(peak+.11,.9,t))
					rotation=-TAU*(.50*smoothstep(.03,peak-.04,t)+.50*smoothstep(peak+.092,.99,t))
					spine=Vector4(-.16,.14,-.28*fire,.06)
				2:
					left=chamber.lerp(Vector4(-1.65,-.16,.23,-.13),fire)
					right=recoil.lerp(Vector4(-1.17,.05,-.17,-.14),fire)
					spine=Vector4(-.11,.67,-.06,-.07).lerp(Vector4(.29,.03,.045,.22),fire)
					lower=.091*fire
				3:
					left=Vector4(-.31,.37,1.17,-.51).lerp(Vector4(-2.19,-.55,.41,-.16),fire)
					left.z+=.42*arc
					right=Vector4(-.41,.33,-.27,-1.31).lerp(Vector4(.57,.41,-1.34,-.12),fire)
					spine=Vector4(.28,.76,-.24,-.06).lerp(Vector4(-.04,-.85,.23,.15),fire)
				4:
					left=Vector4(-.66,-.64,.21,-1.37).lerp(Vector4(-1.71,.22,.36,-.18),fire)
					right=Vector4(-1.58,.21,-.23,-.62).lerp(Vector4(-.09,.49,-1.24,-.23),fire)
					spine=Vector4(.02,.89,-.08,-.08).lerp(Vector4(.14,-.6,.08,.15),fire)
					lower=.06*arc
				_:
					left=lift.lerp(Vector4(-1.16,-.32,.96,-.81),sweep)
					right=Vector4(-.07,.15,-1.04,-.24).lerp(Vector4(-.65,.43,-.24,-1.22),sweep)
					spine=Vector4(.12-.19*fire,-.48+.91*sweep,.17*arc,.03)
					lower=.105*(1.-fire)
		"hcmus":
			# Wrist flick, interfering waves, gravity pinch, fan, focus, well.
			grip=.39-.8*fire
			match move:
				0:
					left=Vector4(-.21,-.15,.72,-1.82).lerp(Vector4(-1.15,.31,.22,-.61),fire)
					right=Vector4(.14,.14,-.25,-.47)
					spine=Vector4(.04,.32,0.,0.).lerp(Vector4(.02,-.47,.075,.06),fire)
				1:
					left=Vector4(-1.35,-.44,.04,-.81).lerp(Vector4(-1.87,.62,.61,-.13),fire)
					right=Vector4(-1.51,.47,-.11,-.43).lerp(Vector4(-1.11,-.45,-.87,-.19),fire)
					spine=Vector4(.06,-.41,.06,.04).lerp(Vector4(.1,.58,-.15,.1),fire)
				2:
					left=Vector4(-2.06,.19,.74,-.22).lerp(Vector4(-1.52,-.26,.1,-.32),fire)
					right=Vector4(-.59,.19,-1.24,-.33).lerp(Vector4(-1.19,.21,-.09,-.26),fire)
					spine=Vector4(-.13,-.16,-.07,-.06).lerp(Vector4(.27,.11,.08,.079),fire)
					lower=.052*fire
				3:
					left=Vector4(-1.49,-.38,.09,-.88).lerp(Vector4(-1.93,.8,.56,-.21),fire)
					right=Vector4(-.36,.7,-.16,-1.75).lerp(Vector4(-1.55,-.75,-.7,-.09),fire)
					spine=Vector4(.15,.43,.06,-.02).lerp(Vector4(-.16,-.05,-.11,.06),fire)
					hanging=.071*fire
				4:
					left=Vector4(-.46,-.35,.22,-1.88).lerp(Vector4(-1.42,.08,.19,-.22),fire)
					right=Vector4(-1.1,.36,-.48,-1.22).lerp(Vector4(-1.78,.24,-.24,-.19),fire)
					spine=Vector4(.14,.29,.11,-.08).lerp(Vector4(.11,-.16,.02,.14),fire)
				_:
					left=lift.lerp(Vector4(-.96,.16,.47,-.19),fire)
					right=Vector4(.11,.42,-.54,-.68).lerp(Vector4(-.66,-.12,-1.26,-.14),fire)
					spine=Vector4(-.11,-.27,-.19,-.05).lerp(Vector4(.37,.46,.12,.086),fire)
					hanging=.095*(1.-fire)
		"uth":
			# Logistics / Maritime: dispatch jab, cargo-hook sweep, spinning container ram, overhead anchor drop, rail-dash surge, anchor tether pull
			match move:
				0:
					left=chamber.lerp(Vector4(-1.52,.20,.14,-.08),fire)
					right=recoil
					spine=Vector4(.20,.30,-.04,-.05).lerp(Vector4(.28,-.58,-.08,.18),fire)
				1:
					left=Vector4(-.48,-.32,.34,-1.72)
					right=Vector4(.45,.28,-.92,-1.24).lerp(Vector4(-1.46,-.62,-.38,-.24),fire)
					right.z-=arc*.56
					spine=Vector4(.24,-.60,-.12,-.08).lerp(Vector4(.34,.96,.12,.20),fire)
					lower=.08
				2:
					rotation=TAU*smoothstep(.02,.92,t)
					left=Vector4(-.82,-.28,.62,-.95)
					right=Vector4(-.52,.18,-1.38,-.22)
					spine=Vector4(.36,-.45+.75*sweep,.18,.18)
					lower=.115
				3:
					# Heavy: Overhead Cargo-Anchor Slam ("Hạ tải siêu trọng")
					left=Vector4(-1.68,-.18,.34,-.82).lerp(Vector4(.42,-.26,.54,-1.35),fire)
					right=Vector4(-2.72,.14,-.44,-.38).lerp(Vector4(-.54,-.18,-.22,-.10),fire)
					spine=Vector4(-.18,-.42,.08,-.10).lerp(Vector4(.78,.68,-.12,.28),fire)
					lower=.175*fire
				4:
					# Skill 1: Armored Express Freight Charge — low aerodynamic shoulder ram!
					left=Vector4(-.72,-.58,.24,-1.88).lerp(Vector4(-1.12,-.72,.12,-1.65),fire)
					right=Vector4(.86,.35,-.68,-.82).lerp(Vector4(.64,.42,-.92,-.54),fire)
					spine=Vector4(.42,-.48,-.12,-.08).lerp(Vector4(.68,.55,.14,.38),fire)
					lower=.21
				_:
					# Skill 2: Radio Call-Down Cargo Drop — left hand touches comm-headset, right hand signals drop!
					left=Vector4(-1.95,-.32,.22,-2.05)
					right=Vector4(-2.72,.18,-.42,-.28).lerp(Vector4(-1.18,-.14,-.28,-.12),fire)
					spine=Vector4(-.14,-.22,.06,-.04).lerp(Vector4(.24,.36,-.08,.12),fire)
					lower=.06*fire
		"uel":
			# Economics & Law: crisp gavel jab, rising bullish slash, dual-balance palm seal, high-to-low Gavel Verdict, candlestick surge, scales counter ward
			grip=-.24
			match move:
				0:
					left=Vector4(-.72,-.22,.38,-1.08)
					right=Vector4(-.22,.44,-.36,-1.62).lerp(Vector4(-1.58,-.24,-.14,-.14),fire)
					spine=Vector4(.08,-.42,-.06,-.04).lerp(Vector4(.18,.48,.08,.14),fire)
				1:
					# Rising diagonal Bullish Trendline Slash ("Sóng Nến Tăng")
					left=Vector4(-.48,-.18,.52,-1.18)
					right=Vector4(.56,.52,-.74,-.52).lerp(Vector4(-2.22,-.48,-.38,-.14),fire)
					spine=Vector4(.24,-.68,-.18,-.06).lerp(Vector4(-.12,.76,.16,.16),fire)
					lower=.06*(1.-fire)
				2:
					# Dual-hand Contractual Seal ("Ký kết điều khoản")
					left=Vector4(-.84,-.52,.36,-1.48).lerp(Vector4(-1.54,.12,.18,-.16),fire)
					right=Vector4(-.84,.52,-.36,-1.48).lerp(Vector4(-1.54,-.12,-.18,-.16),fire)
					spine=Vector4(-.08,.12,0.,-.06).lerp(Vector4(.32,0.,0.,.24),fire)
					lower=.095*fire
				3:
					# Heavy: Authoritative Overhead Judicial Gavel Verdict ("Búa Phán Quyết")
					left=Vector4(-1.05,-.22,.48,-.92)
					right=Vector4(-2.82,.16,-.32,-.36).lerp(Vector4(-.48,-.24,-.16,-.10),fire)
					spine=Vector4(-.22,-.36,.10,-.08).lerp(Vector4(.72,.52,-.08,.24),fire)
					lower=.16*fire
				4:
					# Skill 1: Bullish Candlestick Surge ("Sóng Biểu Đồ Nến")
					left=Vector4(-.42,-.28,.46,-1.32).lerp(Vector4(-1.82,.26,.42,-.18),fire)
					right=Vector4(.32,.48,-.64,-.84).lerp(Vector4(-1.98,-.34,-.44,-.14),fire)
					spine=Vector4(.26,.42,-.10,-.08).lerp(Vector4(-.14,-.48,.12,.22),fire)
					lower=.08*(1.-fire)
				_:
					# Skill 2: Legal Subpoena / "Objection!" pointing pose stamping Binding Contract!
					left=Vector4(-1.38,-.22,.46,-.84)
					right=Vector4(-.35,.52,-.48,-1.75).lerp(Vector4(-1.58,.08,-.12,-.06),fire)
					spine=Vector4(-.08,-.42,.04,-.06).lerp(Vector4(.22,.46,-.06,.18),fire)
					lower=.06*fire
		_:
			# Right-hand diagonal, double rotating cut, thrust, pass-through
			# draw, dual discharge, and a low pivot through the opponent.
			match move:
				0:
					right=Vector4(-2.24,-.54,-.84,-.23).lerp(Vector4(-1.22,.6,-.12,-.11),fire)
					left=Vector4(.65,-.39,.75,-.35)
					spine=Vector4(.16,-.83,-.28,-.09).lerp(Vector4(.43,.7,.17,.19),fire)
				1:
					rotation=TAU*smoothstep(.0,.96,t)
					right=Vector4(-.45,-.08,-1.47,-.15)
					left=Vector4(-1.65,.31,.62,-.31).lerp(Vector4(.46,.37,1.28,-.16),sweep)
					spine=Vector4(.26,-.4+.65*sweep,.21,.12)
					lower=.104
				2:
					right=Vector4(.97,.24,-.65,-.44).lerp(Vector4(-1.24,-.56,-.21,-.025),fire)
					left=Vector4(-1.34,-.24,.22,-.37).lerp(Vector4(1.16,.21,.52,-.24),fire)
					spine=Vector4(.33,-.67,.19,-.12).lerp(Vector4(.57,.73,-.13,.29),fire)
					lower=.094
				3:
					left=Vector4(-1.2,-.69,.15,-.87).lerp(Vector4(-1.66,.56,1.11,-.09),sweep)
					right=Vector4(-.44,.67,-.18,-1.5).lerp(Vector4(-.66,-.43,-1.19,-.16),sweep)
					spine=Vector4(.49+.21*arc,.93-1.9*sweep,.17,.26*fire)
					lower=.169
				4:
					left=Vector4(-1.07,-.63,.04,-.97).lerp(Vector4(-1.58,.35,.76,-.21),fire)
					right=Vector4(-1.73,.58,-.11,-.73).lerp(Vector4(-1.23,-.49,-.65,-.16),fire)
					spine=Vector4(.3,-.34,.12,-.08).lerp(Vector4(.42,.18,-.07,.19),fire)
				_:
					left=Vector4(-1.19,-.38,.32,-.31).lerp(Vector4(.88,.28,.75,-.14),sweep)
					right=Vector4(.83,.12,-.79,-.25).lerp(Vector4(-1.34,-.39,-.28,-.04),sweep)
					spine=Vector4(.33+arc*.45,.61-1.18*sweep,-.27*arc,.12)
					lower=.145
	var lead:=(-1. if move==0 or v._role=="ussh" else 1.)
	var thrust:float=[1.,.72,.42,.91,.95,.78][v._identity]
	spine.w+=thrust*(-.049*(1.-drive)+.079*drive+.038*follow)
	spine.x+=thrust*(-.084*(1.-drive)+.081*follow)
	spine.y+=lead*(.23*(drive-1.)+.118*follow)
	var load_leg:=sin(PI*drive)*w
	var r:=release-1.
	var back:=1.+2.70158*r*r*r+1.70158*r*r
	var bounce:=sin(PI*release)*w+maxf(0.,back-1.)*1.26
	var style:float=[1.,.76,.44,.87,.92,.80][v._identity]
	spine.y+=lead*style*(.18*load_leg-.115*bounce)
	spine.x+=deg_to_rad(pose[Curves.PITCH])*.32-.084*bounce
	spine.y+=lead*deg_to_rad(pose[Curves.TWIST])*.29
	var use_mocap: bool = Mocap.ensure_loaded() and not v.mocap_ids.is_empty()
	var spinning: bool = absf(rotation) > 0.1
	if use_mocap and not spinning:
		var mc_clip := "jab"
		var mc_peak := 0.40
		var mc_mir := false
		match move:
			0:
				mc_clip = "jab"
				mc_peak = 0.40
				mc_mir = (v._role == "uit")
			1:
				mc_clip = "cross"
				mc_peak = 0.44
			2:
				mc_clip = "cross"
				mc_peak = 0.44
				mc_mir = (v._role == "ussh")
			3:
				mc_clip = "heavy"
				mc_peak = 0.44
				mc_mir = (v._role == "ussh")
			4:
				mc_clip = "heavy" if v._role in ["hcmut", "uit"] else "skill"
				mc_peak = 0.44
			_:
				mc_clip = "skill"
				mc_peak = 0.45
		var mc_u: float = (t / maxf(0.05, peak)) * mc_peak if t <= peak else mc_peak + ((t - peak) / maxf(0.05, 1.0 - peak)) * (1.0 - mc_peak)
		Mocap.apply(mc_clip, clampf(mc_u, 0.0, 1.0), true, v.rig, v.mocap_ids, w * 0.86, w * 0.72, w * 0.48, w * 0.90, 0.0, false, mc_mir, 0.02, w * 0.82)
	var torso_w := w * 0.42 if (use_mocap and not spinning) else w
	var arm_w := w * 0.76 if (use_mocap and not spinning) else w
	var leg_scale := 0.22 if (use_mocap and not spinning) else 1.0
	v._blend=torso_w
	var hips:Vector3=v.rig.get_bone_pose_position(v.joints.Pelvis)
	hips.z+=spine.w*w*(0.65 if use_mocap else 1.0)
	hips.y+=pose[Curves.HEIGHT]*.32*w*leg_scale
	hips.y-=.064*(1.-drive)*style*w*leg_scale
	hips.y+=(hanging-lower*leg_scale)*w-style*(.042*load_leg+.018*bounce)*leg_scale
	hips.x+=lead*style*(.032*load_leg-.027*follow)*w*leg_scale
	v.rig.set_bone_pose_position(v.joints.Pelvis,hips)
	var pivot:float=(spine.y*.24+lead*deg_to_rad(pose[Curves.YAW])*.36)*w
	var base_pq: Quaternion = v.rig.get_bone_pose_rotation(v.joints.Pelvis)
	if spinning:
		v.rig.set_bone_pose_rotation(v.joints.Pelvis,Quaternion(Vector3.UP,rotation+pivot))
	elif use_mocap:
		v.rig.set_bone_pose_rotation(v.joints.Pelvis,(Quaternion(Vector3.UP,pivot*0.42)*base_pq).normalized())
	else:
		v.rig.set_bone_pose_rotation(v.joints.Pelvis,Quaternion(Vector3.UP,rotation+pivot))
	v._turn("Spine",spine.x,spine.y*.33,spine.z)
	v._turn("Chest",-.046*arc,spine.y*.43,-spine.z*.34)
	v._turn("Head",-spine.x*.79,-spine.y*.83+deg_to_rad(pose[Curves.HEAD])*.25,-spine.z*.52)
	v._blend=w
	v._turn("Sash",.46*fire,-spine.y,spine.y*.48)
	for i in 2:
		var side:="L" if i==0 else "R"
		var s:=1. if i==0 else -1.
		var a:=left if side=="L" else right
		var extension:=smoothstep(-1.37,-.15,a.w)
		var trail:=extension*style
		var lift_angle:=deg_to_rad(pose[Curves.SHOULDER])*.32
		v._blend=arm_w
		v._turn("Arm"+side,a.x-(.095*follow+lift_angle)*trail,a.y+s*.068*bounce,a.z)
		v._turn("Forearm"+side,a.w-trail*(.62*whip+.19*bounce),-s*.09,-s*.043)
		v._turn("Hand"+side,grip+trail*(.42*whip-.13*follow)+s*v._wrist_lag,-s*(.26+.37*fire),s*arc*.39)
		if v._role=="ussh" and move==1 and side=="R":
			v._blend=w
			v._turn("ThighR",1.6*kick-.23*(1.-kick),0.,-.34)
			v._turn("CalfR",1.2-1.13*kick)
			v._turn("FootR",.21,.42,-.34)
		else:
			var upper:int=v.joints["Thigh"+side]
			var lower_bone:int=v.joints["Calf"+side]
			# Advance the striking foot and pivot on the rear foot.
			var plant:=1. if s*lead<0. else -.38
			var step_in:=style*plant*drive*(1.-smoothstep(.18,.85,release))
			var angle:=lower*1.49+.13*load_leg+.07*(1.-drive)+deg_to_rad(pose[Curves.KNEE])*.12
			var stride:=step_in*(.51 if move==3 and v._identity==0 else .24)
			var raise:=maxf(0.,plant)*(.22*load_leg+.13*bounce)
			var lw := w * leg_scale
			v.rig.set_bone_pose_rotation(upper,Quaternion(Vector3.UP,-pivot*.78*leg_scale)*v.rig.get_bone_pose_rotation(upper)*Quaternion(Vector3.RIGHT,(spine.w-angle-stride-raise)*lw))
			v.rig.set_bone_pose_rotation(lower_bone,v.rig.get_bone_pose_rotation(lower_bone)*Quaternion(Vector3.RIGHT,(angle*2.+raise*1.55)*lw))
			v._blend=lw
			v._turn("Foot"+side,-spine.w-angle+stride-raise*.55,-pivot*.22+s*.14)
	if v._identity==0 and move==3 and force>.01 and is_instance_valid(v._rival):
		# Aim the gloved fist in the shoulder parent's space, even during a launch.
		var arm:int=v.joints.ArmR
		var shoulder:Vector3=v.rig.get_bone_global_pose(arm).origin
		var target:Vector3=v.rig.to_local(v._rival.global_position+Vector3.UP*1.4)
		var parent_basis:Basis=v.rig.get_bone_global_pose(v.rig.get_bone_parent(arm)).basis
		var current:Vector3=parent_basis.inverse()*(v.rig.to_local(v.hand(false))-shoulder)
		var desired:Vector3=parent_basis.inverse()*(target-shoulder)
		if desired.length_squared()>.01:
			var align:=Quaternion(current.normalized(),desired.normalized())
			var q:Quaternion=v.rig.get_bone_pose_rotation(arm)
			v.rig.set_bone_pose_rotation(arm,q.slerp(align*q,force).normalized())
	v._focus=maxf(v._focus,minf(1.,w*1.17))
	if move>=2:
		v._voice=maxf(v._voice,force)
	if move>=3:
		v._flare=maxf(v._flare,w*(.62+.32*arc))
	v._blend=1.

