extends Node
const Address=preload("res://net/address.gd")
const Match=preload("res://net/versus.gd")
const Server=preload("res://net/room_server.gd")
signal waiting(code:String)
signal paired(slot:int,one:int,two:int)
signal failed(reason:String)
var ws:WebSocketPeer
var host
var phase:="idle"
var arena
var slot:=0
var code:=""
const PROTO:="v10"
const CLOUD:="wss://soul-arena-rooms-v1.afknhut2008.workers.dev"
var cloud:=false
var quick_mode:=false
var quick_join_delay:=0.0
var quick_code:=""
var pending_frame:=PackedByteArray()
var remote_input:=0
var host_style:=0
var retries:=0
var hello:=""
var start:=0
var last:=0
var ping_stamp:=0
var ping:=0
var voted:=false
var remote_vote:=false
var frames:Array[PackedByteArray]=[]
var sent_bits:=-1
var sent_at:=0
var received:=0
var stalls:=0
var buffered:=false

func close()->void:
	if ws:
		if ws.get_ready_state()==WebSocketPeer.STATE_OPEN:
			ws.send_text("bye")
			ws.poll()
		ws.close()
		ws=null
	if is_instance_valid(host):
		host.listener.stop()
		host.queue_free()
	host=null
	phase="idle"
	quick_mode=false
	quick_join_delay=0.0
	quick_code=""
	frames.clear()
	code=""
	ping=0
	arena=null

func _fail(text:String)->void:
	close()
	failed.emit(text)

func connect_room(style:int,create:bool,address:String,key:String,lan:=false)->void:
	close()
	var url:=Address.endpoint(address)
	key=key.strip_edges().to_upper().replace("-","").replace(" ","")
	var preset_key := key if (create and not lan and key.length() == 6 and key.is_valid_int()) else ""
	if create:
		key=""
		if lan:
			var ip:=Address.local_ip()
			if ip=="" or OS.has_feature("web"):
				_fail("Hãy bật Wi-Fi trên điện thoại tạo phòng.")
				return
			host=Server.new()
			add_child(host)
			key=Crypto.new().generate_random_bytes(12).hex_encode()
			if host.serve("*",Address.PORT,ip,key)!=OK:
				_fail("Cổng phòng đang bận. Thử tạo lại.")
				return
			url=Address.DEFAULT
	elif key.length()==10 and Address.decode(key)!="":
		url="ws://%s:%d"%[Address.decode(key),Address.PORT]
	elif key.length()!=6 or not key.is_valid_int():
		_fail("Mã phòng gồm 6 chữ số hoặc 10 ký tự Wi-Fi.")
		return
	if url=="":
		_fail("Nhập địa chỉ máy chủ ws:// hoặc wss://")
		return
	cloud=not lan and url==CLOUD and key.length()!=10
	if cloud:
		host_style=style
		if create: key = preset_key if preset_key != "" else str(100000+Crypto.new().generate_random_bytes(4).decode_u32(0)%900000)
		url=CLOUD+"/room/"+key+("/c/" if create else "/j/")+str(style)+"?v="+PROTO
	hello="%s|%s|%d|%s"%[PROTO,"c" if create else "j",style,key]
	ws=WebSocketPeer.new()
	ws.inbound_buffer_size=65536
	ws.outbound_buffer_size=8192
	if ws.connect_to_url(url)!=OK:
		_fail("Không mở được địa chỉ máy chủ.")
		return
	phase="connecting"
	last=Time.get_ticks_msec()
	ping_stamp=0

func connect_quick(style:int)->void:
	close()
	cloud=true
	quick_mode=true
	host_style=style
	var url:=CLOUD+"/quick/"+str(style)+"?v="+PROTO
	ws=WebSocketPeer.new()
	ws.inbound_buffer_size=8192
	ws.outbound_buffer_size=4096
	if ws.connect_to_url(url)!=OK:
		_fail("Không mở được ghép trận nhanh.")
		return
	phase="connecting"
	last=Time.get_ticks_msec()
	ping_stamp=0

func swap_style(new_style:int)->void:
	if phase=="ended" and ws and ws.get_ready_state()==WebSocketPeer.STATE_OPEN:
		ws.send_text("swap|%d"%clampi(new_style,0,5))

func vote()->void:
	if phase=="ended" and not voted:
		voted=true
		ws.send_text("ready")

func _ready_after_render(peer:WebSocketPeer)->void:
	if OS.has_feature("web"):
		# Arena._prime draws the effects behind a cover. Wait for that draw
		# and the first visible frame before starting the server countdown.
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	if ws!=peer or phase!="loading" or peer.get_ready_state()!=WebSocketPeer.STATE_OPEN:
		return
	last=Time.get_ticks_msec()
	if peer.send_text("ready")!=OK:
		_fail("Không gửi được tín hiệu sẵn sàng. Hãy vào lại phòng.")

func _text(msg:String,now:int)->void:
	var fields:=msg.split("|")
	if fields.size()==2 and fields[0]=="err":
		if cloud and fields[1]=="collision" and retries<4:
			retries+=1
			connect_room(host_style,true,CLOUD,"")
			return
		var info:={"invalid":"Mã phòng không đúng hoặc đã hết hạn.","full":"Phòng đã đủ hai người.","left":"Bạn đấu đã rời phòng.","timeout":"Phòng hết thời gian chờ.","busy":"Máy chủ đã đầy.","slow":"Kết nối quá chậm.","version":"Hai máy cần cùng phiên bản game."}
		_fail(info.get(fields[1],"Không thể vào phòng."))
	elif msg=="q":
		var rtt := clampi(now-ping_stamp, 1, 999)
		ping = rtt if ping <= 0 else roundi(lerpf(float(ping), float(rtt), 0.35))
	elif msg=="queued" and quick_mode:
		phase="waiting"
		waiting.emit("GHÉP NHANH")
	elif fields.size()==3 and fields[0]=="matched" and quick_mode:
		var mcode:String=fields[1]
		var role:String=fields[2]
		var s:=host_style
		close()
		if role=="q":
			# Race-free quick-match room: both players connect simultaneously, first gets slot 0, second slot 1!
			ws=WebSocketPeer.new()
			ws.inbound_buffer_size=65536
			ws.outbound_buffer_size=8192
			cloud=true
			host_style=s
			ws.connect_to_url(CLOUD+"/quickroom/"+mcode+"/"+str(s)+"?v="+PROTO)
			phase="connecting"
			last=Time.get_ticks_msec()
			ping_stamp=0
		elif role=="c":
			ws=WebSocketPeer.new()
			ws.inbound_buffer_size=65536
			ws.outbound_buffer_size=8192
			cloud=true
			host_style=s
			ws.connect_to_url(CLOUD+"/room/"+mcode+"/c/"+str(s)+"?v="+PROTO)
			phase="connecting"
			last=Time.get_ticks_msec()
			ping_stamp=0
		else:
			quick_code=mcode
			quick_join_delay=0.35
			host_style=s
	elif phase in ["connecting","hello"] and fields.size()==2 and fields[0]=="room":
		retries=0
		code=fields[1].left(10)
		phase="waiting"
		waiting.emit(code)
	elif phase in ["waiting","ended"] and fields.size()==4 and fields[0]=="load":
		slot=int(fields[1])
		var a:=int(fields[2])
		var b:=int(fields[3])
		if slot not in [0,1] or a not in range(6) or b not in range(6):
			_fail("Dữ liệu phòng không hợp lệ.")
			return
		phase="loading"
		frames.clear()
		pending_frame.clear()
		remote_input=0
		received=0
		stalls=0
		buffered=false
		sent_bits=-1
		voted=false
		remote_vote=false
		var peer:=ws
		paired.emit(slot,a,b)
		_ready_after_render(peer)
	elif phase=="loading" and msg=="count":
		phase="count"
		start=now
	elif phase=="count" and msg=="go":
		phase="live"
	elif phase=="ended" and msg=="vote" and not voted:
		remote_vote=true

func _physics_process(delta:float)->void:
	if quick_join_delay>0.0:
		quick_join_delay=maxf(0.0,quick_join_delay-delta)
		if quick_join_delay<=0.0 and quick_code!="":
			var c:=quick_code
			var s:=host_style
			quick_code=""
			connect_room(s,false,CLOUD,c)
		return
	if not ws: return
	var now:=Time.get_ticks_msec()
	var cur_ws:=ws
	cur_ws.poll()
	if cur_ws.get_ready_state()==WebSocketPeer.STATE_OPEN and phase=="connecting":
		phase="hello"
		if not cloud: cur_ws.send_text(hello)
	# Always drain queued packets BEFORE checking close state (catches "matched|..." / "err|..." sent right before close!)
	while ws==cur_ws and cur_ws.get_available_packet_count()>0:
		var data:=cur_ws.get_packet()
		now=Time.get_ticks_msec()
		last=now
		if cur_ws.was_string_packet():
			_text(data.get_string_from_utf8(),now)
		elif phase=="live":
			if cloud and slot==0:
				if data.size()!=4: continue
				var incoming:=data.decode_u32(0)
				if not Match.valid(incoming): continue
				var edges:=remote_input&0x680000
				if not (incoming&0x70000): edges|=remote_input&0x70000
				remote_input=incoming|edges
				continue
			if cloud and data.size() in [20,102]:
				frames.append(data.slice(0,10))
				frames.append(data.slice(10))
			else:
				frames.append(data)
			received+=1
			if frames.size()>420:
				_fail("Mạng gián đoạn quá lâu. Hãy vào lại phòng.")
				return
	if ws!=cur_ws or not ws: return
	if cur_ws.get_ready_state()>=WebSocketPeer.STATE_CLOSING and cloud:
		var reason:=cur_ws.get_close_reason()
		if reason in ["invalid","full","collision","left","version","slow","timeout"]:
			_text("err|"+reason,now)
			return
	if cur_ws.get_ready_state()>=WebSocketPeer.STATE_CLOSING:
		_fail("Mất kết nối. Kiểm tra Wi-Fi hoặc địa chỉ máy chủ.")
		return
	if cur_ws.get_ready_state()!=WebSocketPeer.STATE_OPEN:
		if now-last>20000:
			_fail("Mất kết nối. Kiểm tra Wi-Fi hoặc địa chỉ máy chủ.")
		return
	var ping_iv := 1000 if phase == "live" else 2200
	if now-ping_stamp>ping_iv:
		cur_ws.send_text("p")
		ping_stamp=now
	# Consume queued heartbeats and match events before checking inactivity.
	var timeout_ms:=30000 if phase in ["hello","loading","count"] else 8500
	if Time.get_ticks_msec()-last>timeout_ms:
		_fail("Mất kết nối. Kiểm tra Wi-Fi hoặc địa chỉ máy chủ.")
		return
	if phase!="live" or not is_instance_valid(arena): return
	var c=arena.controls
	var d=arena.duel
	var dir:=Vector3(c.movement.x,0,c.movement.y).rotated(Vector3.UP,arena.orbit.yaw)
	var bits:=Match.pack_input(Vector2(dir.x,dir.z),c.attack,c.jump_requested,c.dodge_requested,c.guard,c.tap_guard)
	if c.locked: bits=0
	c.attack=-1
	c.jump_requested=false
	c.dodge_requested=false
	c.tap_guard=false
	if cloud and slot==0:
		d.step_net(bits,remote_input)
		var packet:PackedByteArray=d.packet(bits,remote_input)
		remote_input&=Match.HOLD_MASK
		# Send steady 60 Hz 10-byte frames immediately (eliminates 16.6ms batch jitter & client stalls!)
		if cur_ws.send(packet)!=OK:
			_fail("Không gửi được dữ liệu trận đấu.")
			return
		arena._present_duel(Match.DT)
		if d.over:
			d.confirmed=true
			phase="ended"
		return
	# Send edges immediately, coalesce unchanged stick/guard frames.
	if bits!=sent_bits or bits&0x6f0000 or now-sent_at>=240:
		var data:=PackedByteArray()
		data.resize(4)
		data.encode_u32(0,bits)
		cur_ws.send(data)
		sent_bits=bits&Match.HOLD_MASK
		sent_at=now
	var want_buf := 2 if ping < 55 else (3 if ping < 140 else 4)
	if not buffered:
		if frames.size()<want_buf and not (frames.size()==1 and frames[0].size()==92 and frames[0][10]==1): return
		buffered=true
	if frames.is_empty():
		stalls+=1
		buffered=false
		return
	# Replay delayed inputs at full simulation fidelity. Skip the old VFX
	# when recovering from a shader stall, keeping the jitter cushion live.
	if frames.size()>14:
		for side in [d,d.cpu]:
			side.simulate=true
			side.player.simulate=true
		var ok:=true
		var n:=mini(48,frames.size()-want_buf)
		for j in n:
			if not d.replay(frames.pop_front()):
				ok=false
				break
		for side in [d,d.cpu]:
			side.simulate=false
			side.player.simulate=false
		if not ok:
			_fail("Trận đấu mất đồng bộ. Hãy vào lại phòng.")
			return
		if frames.size()>14: return
	# Smooth pacing: step 1 frame normally to preserve jitter cushion; gently catch up when above cushion!
	var count:=1 if frames.size()<want_buf+3 else (2 if frames.size()<want_buf+7 else mini(4,frames.size()-want_buf))
	for i in count:
		if not d.replay(frames.pop_front()):
			_fail("Trận đấu bị mất đồng bộ. Hãy tạo lại phòng.")
			return
		arena._present_duel(Match.DT)
		if d.confirmed:
			phase="ended"
			return

func ping_color()->Color:
	if ping <= 0: return Color("8ea8c7")
	if ping < 75: return Color("62e8a4")
	if ping < 145: return Color("ffd97d")
	return Color("ff7a70")

func banner()->String:
	if phase=="loading": return "Đợi đối thủ…"
	if phase=="count": return "Bắt đầu sau  %d"%maxi(1,3-int((Time.get_ticks_msec()-start)/1000))
	if phase=="ended" and remote_vote and not voted: return "Bạn đấu muốn tái đấu"
	if Time.get_ticks_msec()-last>650: return "Đang đồng bộ kết nối…"
	var q_txt := "Mượt" if ping < 75 else ("Ổn" if ping < 145 else "Chậm")
	return "P%d · %d ms (%s)"%[slot+1,ping,q_txt] if ping > 0 else ("P%d · Đang đo ping" % (slot + 1))

