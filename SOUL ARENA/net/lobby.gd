extends Node

signal updated
signal campus_peers_changed
signal duel_invited(code: String, from_name: String, from_school: String)

const Session = preload("res://net/session.gd")
const HubState = preload("res://data/hub_state.gd")
const Roster = preload("res://data/roster.gd")

var ws: WebSocketPeer
var connected := false
var online_count := 1
var ping_ms := -1
var campus_peers: Dictionary = {} # peer_id -> Dictionary
var _reconnect_cd := 0.0
var _reconnect_backoff := 2.0
var _ping_cd := 0.0
var _ping_sent_ms := 0
var _synced := false


func _ready() -> void:
	# Skip live socket in headless automated tests so test suites stay instant & offline-safe
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_connect_lobby()


func _connect_lobby() -> void:
	if ws != null:
		ws.close()
	ws = WebSocketPeer.new()
	ws.inbound_buffer_size = 65536
	ws.outbound_buffer_size = 16384
	connected = false
	_synced = false
	var url := Session.CLOUD + "/lobby?v=" + Session.PROTO
	if ws.connect_to_url(url) != OK:
		_reconnect_cd = 8.0


func sync_profile() -> void:
	if not connected or ws == null or ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	HubState.load_state()
	var sc_id: String = Roster.FIGHTERS[HubState.club_school].id
	var payload := {
		"t": "sync",
		"id": HubState.player_id,
		"name": HubState.player_name,
		"school": sc_id,
		"cp": HubState.combat_power(),
		"lv": HubState.level,
		"wins": HubState.total_wins,
	}
	ws.send_text(JSON.stringify(payload))


func send_chat(text: String) -> bool:
	if not connected or ws == null or ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return false
	HubState.load_state()
	var sc_id: String = Roster.FIGHTERS[HubState.club_school].id
	ws.send_text(JSON.stringify({
		"t": "chat",
		"name": HubState.player_name,
		"school": sc_id,
		"text": text.strip_edges().left(110),
	}))
	return true


func add_school_score(school_id: String, pts: int) -> void:
	if not connected or ws == null or ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	ws.send_text(JSON.stringify({"t": "score", "school": school_id, "pts": pts}))


func send_campus_move(x: float, z: float, yaw: float, moving: bool, school_id: String, enter := false, emote := "") -> void:
	if not connected or ws == null or ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	HubState.load_state()
	ws.send_text(JSON.stringify({
		"t": "campus_move",
		"id": HubState.player_id,
		"name": HubState.player_name,
		"school": school_id,
		"x": snappedf(x, 0.002),
		"z": snappedf(z, 0.002),
		"yaw": snappedf(yaw, 0.04),
		"moving": moving,
		"enter": enter,
		"emote": emote,
	}))


func send_campus_leave() -> void:
	campus_peers.clear()
	if not connected or ws == null or ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	ws.send_text(JSON.stringify({"t": "campus_leave"}))


func send_campus_invite(target_id: String, code: String, from_school: String) -> void:
	if not connected or ws == null or ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	HubState.load_state()
	ws.send_text(JSON.stringify({
		"t": "campus_invite",
		"target": target_id,
		"code": code,
		"from_name": HubState.player_name,
		"from_school": from_school,
	}))


func _process(delta: float) -> void:
	if ws == null:
		_reconnect_cd -= delta
		if _reconnect_cd <= 0.0:
			_connect_lobby()
		return
	ws.poll()
	var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if not connected:
			connected = true
			_reconnect_backoff = 2.0
			HubState.online_connected = true
			_ping_sent_ms = Time.get_ticks_msec()
			ws.send_text("p")
			_ping_cd = 5.0
			sync_profile()
			updated.emit()
		_ping_cd -= delta
		if _ping_cd <= 0.0:
			_ping_cd = 5.0
			_ping_sent_ms = Time.get_ticks_msec()
			ws.send_text("p")
		while ws.get_available_packet_count() > 0:
			var raw := ws.get_packet().get_string_from_utf8()
			if raw == "q":
				if _ping_sent_ms > 0:
					var rtt := clampi(Time.get_ticks_msec() - _ping_sent_ms, 1, 999)
					ping_ms = rtt if ping_ms < 0 else roundi(lerpf(float(ping_ms), float(rtt), 0.45))
					HubState.lobby_ping_ms = ping_ms
					updated.emit()
				continue
			var parsed = JSON.parse_string(raw)
			if parsed is Dictionary:
				_handle_msg(parsed)
	elif st == WebSocketPeer.STATE_CLOSED:
		if connected:
			connected = false
			ping_ms = -1
			HubState.online_connected = false
			HubState.lobby_ping_ms = -1
			updated.emit()
		ws = null
		_reconnect_cd = _reconnect_backoff
		_reconnect_backoff = minf(10.0, _reconnect_backoff * 1.8)


func _handle_msg(msg: Dictionary) -> void:
	var kind := str(msg.get("t", ""))
	if kind == "state":
		online_count = maxi(1, int(msg.get("online", 1)))
		HubState.online_count = online_count
		var sc = msg.get("schools", null)
		if sc is Dictionary and not sc.is_empty():
			for k in sc.keys():
				HubState.school_scores[str(k)] = int(sc[k])
		var bd = msg.get("board", null)
		if bd is Array:
			HubState.online_board = bd
		var ch = msg.get("chat", null)
		if ch is Array and not ch.is_empty():
			for item in ch:
				if item is Dictionary and item.has("text"):
					HubState.merge_world_chat(str(item.text))
		updated.emit()
	elif kind == "online":
		online_count = maxi(1, int(msg.get("online", 1)))
		HubState.online_count = online_count
		updated.emit()
	elif kind == "schools":
		var sc = msg.get("schools", null)
		if sc is Dictionary:
			for k in sc.keys():
				HubState.school_scores[str(k)] = int(sc[k])
		updated.emit()
	elif kind == "chat":
		var item = msg.get("item", null)
		if item is Dictionary and item.has("text"):
			HubState.merge_world_chat(str(item.text))
			updated.emit()
	elif kind == "campus_peers":
		campus_peers.clear()
		var arr = msg.get("peers", [])
		if arr is Array:
			for p in arr:
				if p is Dictionary and p.has("id"):
					campus_peers[str(p.id)] = p
		campus_peers_changed.emit()
	elif kind == "campus_peer":
		var p = msg.get("peer", null)
		if p is Dictionary and p.has("id"):
			campus_peers[str(p.id)] = p
			campus_peers_changed.emit()
	elif kind == "campus_left":
		var pid := str(msg.get("id", ""))
		if campus_peers.has(pid):
			campus_peers.erase(pid)
			campus_peers_changed.emit()
	elif kind == "duel_invite":
		duel_invited.emit(str(msg.get("code", "")), str(msg.get("from_name", "Sinh Viên")), str(msg.get("from_school", "HCMUT")))
