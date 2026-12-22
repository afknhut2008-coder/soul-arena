extends "res://scenes/arena/duel.gd"

# Same ordered 60 Hz simulation on the authority and both renderers.
# The host accepts only a quantized stick and button edges from either peer.
const DT:=1./60.
const HOLD_MASK:=0x10ffff
var frame:=0
var pending:=[0,0]
var attacks:=[0,0]
var jumps:=[0,0]
var dodges:=[0,0]
var taps:=[0,0]
var confirmed:=false
var local_slot:=0

func configure()->void:
	online=true
	player.position=Vector3(-1.07,.01,0.)
	rival.position=Vector3(1.07,.01,0.)
	player.rotation.y=PI/2.
	rival.rotation.y=-PI/2.
	player.reset_physics_interpolation()
	rival.reset_physics_interpolation()

static func pack_input(axis:Vector2,attack:int,jump:bool,dodge:bool,guard:bool,tap:bool)->int:
	var a:=axis.limit_length()
	return (roundi(a.x*127.)&255)|((roundi(a.y*127.)&255)<<8)|((attack+1)<<16)|(int(jump)<<19)|(int(guard)<<20)|(int(dodge)<<21)|(int(tap)<<22)

static func valid(bits:int)->bool:
	return bits>=0 and bits<1<<23 and ((bits>>16)&7)<=5

func _drive(s,id:int,bits:int,dt:float)->void:
	var body=s.player
	var walk:=Vector3(((bits+128)&255)-128,0,(((bits>>8)+128)&255)-128).limit_length(127.)/127.
	var gap:Vector3=s.rival.position-body.position
	if not s.immobilized() and s._kind==-1 and body.dodge_time<=0. and gap.length_squared()>.001:
		body.rotation.y=rotate_toward(body.rotation.y,atan2(gap.x,gap.z),dt*14.)
	var free:bool=not s.immobilized() and body.height==0. and body.dodge_time<=0.
	var evade:bool=free and s.may_evade() and dodges[id]>0 and body.cooldown<=dt
	var jump:bool=free and jumps[id]>0 and s.may_jump()
	var guard:bool=not s.immobilized() and (bits&0x100000!=0 or taps[id]>0)
	if body.reaction.can_roll() and dodges[id]>0 and walk.length_squared()>.01:
		evade=true
	elif s.immobilized(): walk=Vector3.ZERO
	if jump and not guard and not evade: s.cancel_launch()
	if not simulate and (evade or guard) and s._kind>=0: body.avatar.relax()
	body.advance(dt,walk,jump,evade,guard,true,DT)
	if evade: dodges[id]=0
	if jump and (body.height>0. or body._gather>0.): jumps[id]=0

func _execute(s,id:int,dt:float)->void:
	var wanted:int=pending[id]-1 if attacks[id]>0 else -1
	if wanted==4:
		if s._kind<0 and not s.immobilized() and s.player.dodge_time<=0.:
			attacks[id]=0
			if _cast(s): return
		wanted=-1
	elif wanted>=0:
		attacks[id]=0
	s.act(dt,wanted)

func step_net(first:int,second:int)->void:
	if over: return
	frame+=1
	var dt:=step_duration(DT)
	_wall=DT
	_step=dt
	elapsed_time=float(frame)*DT
	player.remember()
	rival.remember()
	parry_time=maxf(0.,parry_time-DT)
	stop_left=maxf(0.,stop_left-DT)
	if locked():
		if caster: _film(DT)
		else:
			clash_time=maxf(0.,clash_time-DT)
			if clash_time<.00001:
				clash_time=0.
				_separate()
		over=caster==null and (hp<=0 or rival_hp<=0)
		return
	for i in 2:
		var bits:=first if i==0 else second
		attacks[i]=maxi(0,attacks[i]-1)
		jumps[i]=maxi(0,jumps[i]-1)
		dodges[i]=maxi(0,dodges[i]-1)
		taps[i]=maxi(0,taps[i]-1)
		if bits&0x70000:
			pending[i]=(bits>>16)&7
			attacks[i]=10
			taps[i]=0
		if bits&0x80000: jumps[i]=10
		if bits&0x200000: dodges[i]=10
		if bits&0x400000:
			var actor=self if i==0 else cpu
			if actor.burst():
				taps[i]=0
				attacks[i]=0
			else: taps[i]=9
	if dt<=0.:
		_queue_time-=DT
		cpu._queue_time-=DT
		return
	_drive(self,0,first,dt)
	_drive(cpu,1,second,dt)
	_execute(self,0,dt)
	if not locked() and hp>0 and rival_hp>0: _execute(cpu,1,dt)
	over=hp<=0 or rival_hp<=0

# Every sixth tick carries a checkpoint. A terminal checkpoint owns the
# result. Client messages never contain HP, cooldowns or world coordinates.
func packet(a:int,b:int)->PackedByteArray:
	var p:=PackedByteArray()
	p.resize(92 if over or frame%6==0 else 10)
	p.encode_u16(0,frame&65535)
	p.encode_u32(2,a)
	p.encode_u32(6,b)
	if p.size()==10: return p
	p[10]=int(over)
	for i in 2:
		var side=self if i==0 else cpu
		var base:=12+40*i
		var pos:Vector3=side.player.position
		p.encode_u16(base,side.hp)
		p[base+2]=side.marks
		p[base+3]=int(side.submitted)|(int(side.deadline)<<1)|(int(side.spectrum)<<2)
		p.encode_float(base+4,pos.x)
		p.encode_float(base+8,pos.y)
		p.encode_float(base+12,pos.z)
		p.encode_float(base+16,side.player.rotation.y)
		p.encode_float(base+20,side.energy)
		p.encode_float(base+24,side.rage)
		p.encode_half(base+28,side.tech_cooldown)
		p.encode_half(base+30,side.skill_cooldown)
		p.encode_half(base+32,side.posture)
		p.encode_half(base+34,side.player.broken)
		p.encode_half(base+36,side.player.stun)
		p.encode_half(base+38,side.final_cd)
	return p

func replay(p:PackedByteArray)->bool:
	if p.size() not in [10,92] or p.decode_u16(0)!=((frame+1)&65535): return false
	var a:=p.decode_u32(2)
	var b:=p.decode_u32(6)
	if not valid(a) or not valid(b): return false
	step_net(a,b)
	if p.size()==92:
		confirmed=p[10]==1
		for i in 2:
			var s=self if i==0 else cpu
			var base:=12+40*i
			s.hp=p.decode_u16(base)
			if absf(s.posture-p.decode_half(base+32))>.05: s.posture=p.decode_half(base+32)
			if absf(s.player.broken-p.decode_half(base+34))>.001: s.player.broken=p.decode_half(base+34)
			if absf(s.player.stun-p.decode_half(base+36))>.001: s.player.stun=p.decode_half(base+36)
			if absf(s.final_cd-p.decode_half(base+38))>.01: s.final_cd=p.decode_half(base+38)
			s.marks=p[base+2]
			s.submitted=bool(p[base+3]&1)
			s.deadline=bool(p[base+3]&2)
			s.spectrum=bool(p[base+3]&4)
			var pos:=Vector3(p.decode_float(base+4),p.decode_float(base+8),p.decode_float(base+12))
			if not pos.is_finite() or pos.length()>14.: return false
			s.player.position=pos
			s.player.rotation.y=p.decode_float(base+16)
			if absf(s.energy-p.decode_float(base+20))>.001: s.energy=p.decode_float(base+20)
			if absf(s.rage-p.decode_float(base+24))>.001: s.rage=p.decode_float(base+24)
			if absf(s.tech_cooldown-p.decode_half(base+28))>.005: s.tech_cooldown=p.decode_half(base+28)
			if absf(s.skill_cooldown-p.decode_half(base+30))>.005: s.skill_cooldown=p.decode_half(base+30)
	over=confirmed
	return true
