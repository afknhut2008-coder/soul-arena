extends Node
const Match=preload("res://net/versus.gd")
const Address=preload("res://net/address.gd")
const Roster=preload("res://data/roster.gd")
var listener:=TCPServer.new()
var peers:=[]
var rooms:={}
var limit:=32
var lan_ip:=""
var owner_key:=""
var entropy:=Crypto.new()
var draining:=[]

func serve(bind_ip:String,port:int,private_ip:="",secret:="")->Error:
	lan_ip=private_ip
	owner_key=secret
	if lan_ip!="": limit=1
	return listener.listen(port,bind_ip)

func _exit_tree()->void:
	listener.stop()
	for u in peers: u.ws.close()

func _send(u,msg:String)->void:
	if u.ws.get_ready_state()==WebSocketPeer.STATE_OPEN:
		if u.ws.send_text(msg)!=OK: u.dead=true

func _drop(u,reason:String)->void:
	if u.dead: return
	_send(u,"err|"+reason)
	u.dead=true

func _new_code()->String:
	var n:=entropy.generate_random_bytes(4).decode_u32(0)
	if lan_ip!="": return Address.encode(lan_ip,n)
	return str(100000+n%900000)

func _reset_round(room)->void:
	if is_instance_valid(room.sim): room.sim.queue_free()
	var container:=Node3D.new()
	add_child(container)
	room.sim=container
	var one=Match.Fighter.new()
	one.simulate=true
	container.add_child(one)
	var d=Match.new()
	d.simulate=true
	container.add_child(d)
	var a=room.seats[0].style
	var b=room.seats[1].style
	d.setup(one,Roster.FIGHTERS[a],Roster.FIGHTERS[b])
	d.configure()
	room.duel=d
	room.stage="loading"
	room.since=Time.get_ticks_msec()
	for i in 2:
		var p=room.seats[i]
		p.ready=false
		p.bits=0
		_send(p,"load|%d|%d|%d"%[i,a,b])

func _command(u,msg:String)->void:
	if msg=="p":
		_send(u,"q")
		return
	if msg=="bye":
		u.dead=true
		return
	if u.room=="":
		var args:=msg.split("|")
		if args.size()!=4 or args[0]!="v10" or args[1] not in ["c","j"] or args[2] not in ["0","1","2","3","4","5"]:
			_drop(u,"version")
			return
		u.style=int(args[2])
		var code:=args[3]
		if args[1]=="c":
			if owner_key!="" and code!=owner_key:
				_drop(u,"invalid")
				return
			if rooms.size()>=limit:
				_drop(u,"busy")
				return
			code=_new_code()
			while rooms.has(code): code=_new_code()
			rooms[code]={"seats":[],"stage":"waiting","since":Time.get_ticks_msec(),"sim":null,"duel":null}
		if not rooms.has(code):
			_drop(u,"invalid")
			return
		var r=rooms[code]
		if r.seats.size()>=2:
			_drop(u,"full")
			return
		u.room=code
		r.seats.append(u)
		_send(u,"room|"+code)
		if r.seats.size()==2: _reset_round(r)
	elif msg.begins_with("swap|"):
		var r=rooms[u.room]
		if r.stage!="ended": return
		var nxt:=msg.get_slice("|",1)
		if nxt in ["0","1","2","3","4","5"]:
			u.style=int(nxt)
	elif msg=="ready":
		var r=rooms[u.room]
		if r.stage not in ["loading","ended"]: return
		u.ready=true
		if r.seats[0].ready and r.seats[1].ready:
			if r.stage=="ended":
				_reset_round(r)
			else:
				r.stage="count"
				r.delay=180
				r.since=Time.get_ticks_msec()
				for other in r.seats: _send(other,"count")
		elif r.stage=="ended":
			for other in r.seats: _send(other,"vote")

func _poll(u,now:int)->void:
	var ws:WebSocketPeer=u.ws
	ws.poll()
	if ws.get_ready_state()>=WebSocketPeer.STATE_CLOSING or now-u.last>9000 or (u.room=="" and now-u.joined>8000):
		u.dead=true
		return
	if ws.get_ready_state()!=WebSocketPeer.STATE_OPEN: return
	if now-u.window>=1000:
		u.window=now
		u.sent=0
	if ws.get_available_packet_count()>100 or ws.get_current_outbound_buffered_amount()>16384:
		_drop(u,"slow")
		return
	while ws.get_available_packet_count()>0 and not u.dead:
		var data:=ws.get_packet()
		u.sent+=1
		if u.sent>140 or data.size()>96:
			_drop(u,"slow")
			return
		u.last=now
		if ws.was_string_packet():
			_command(u,data.get_string_from_utf8())
		elif data.size()==4 and u.room!="" and rooms[u.room].stage=="live":
			var bits:=data.decode_u32(0)
			if not Match.valid(bits):
				_drop(u,"invalid")
				return
			# A release arriving in the same tick must not eat a short tap.
			var prev:int=u.bits
			u.bits=bits|(prev&0x680000)
			if not (bits&0x70000): u.bits|=prev&0x70000

func _physics_process(_delta:float)->void:
	var now:=Time.get_ticks_msec()
	if listener.is_connection_available():
		var tcp:=listener.take_connection()
		if peers.size()>=limit*2+6:
			tcp.disconnect_from_host()
		else:
			tcp.set_no_delay(true)
			var ws:=WebSocketPeer.new()
			ws.inbound_buffer_size=8192
			ws.outbound_buffer_size=32768
			if ws.accept_stream(tcp)==OK:
				peers.append({"ws":ws,"room":"","last":now,"joined":now,"window":now,"sent":0,"bits":0,"dead":false,"ready":false,"style":0})
	for i in range(draining.size()-1,-1,-1):
		var p=draining[i]
		p.ws.poll()
		p.wait-=1
		if p.wait<=0 or p.ws.get_ready_state()!=WebSocketPeer.STATE_OPEN:
			p.ws.close()
			draining.remove_at(i)
	for u in peers: _poll(u,now)
	for code in rooms.keys():
		var r=rooms[code]
		var a=r.seats[0]
		var b=r.seats[1] if r.seats.size()==2 else null
		if a.dead or (b!=null and b.dead) or (r.stage!="live" and now-r.since>(30000 if r.stage=="loading" else 300000)):
			for peer in r.seats: _drop(peer,"left" if a.dead or (b!=null and b.dead) else "timeout")
			if is_instance_valid(r.sim): r.sim.queue_free()
			rooms.erase(code)
			continue
		if r.stage=="count": r.delay-=1
		if r.stage=="count" and r.delay<=0:
			r.stage="live"
			for peer in r.seats: _send(peer,"go")
		if r.stage!="live": continue
		var d=r.duel
		d.step_net(a.bits,b.bits)
		var data:PackedByteArray=d.packet(a.bits,b.bits)
		for peer in r.seats:
			peer.bits=int(peer.bits)&Match.HOLD_MASK
			if peer.ws.send(data)!=OK: peer.dead=true
		if d.over:
			r.stage="ended"
			r.since=now
			a.ready=false
			b.ready=false
	for i in range(peers.size()-1,-1,-1):
		if peers[i].dead:
			if peers[i].ws.get_ready_state()==WebSocketPeer.STATE_OPEN:
				draining.append({"ws":peers[i].ws,"wait":24})
			peers.remove_at(i)

