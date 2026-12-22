extends Control

signal action_requested(action: String, payload: Variant)

const Roster = preload("res://data/roster.gd")
const HubState = preload("res://data/hub_state.gd")
const ArtPack = preload("res://data/art_pack.gd")
const Modals = preload("res://scenes/hub/hub_modals.gd")
const Minigames = preload("res://scenes/campus/hcmut_minigames.gd")

const MAP_W := 2560.0
const MAP_H := 1440.0
const MAP_ZOOM := 1.03

const GOLD := Color("ffd97d")
const BLUE := Color("76d4ff")
const GREEN := Color("62e8a4")
const RED := Color("ff6b63")
const TEXT := Color("f5f9ff")
const MUTED := Color("b4cae6")

const EMOTES := [
	"Chạy deadline thôi!",
	"Solo 1v1 không bạn ơi?",
	"BK.B6 đẹp xỉu luôn!",
	"Ghé Cafeteria BK.B1 không?",
	"Qua môn hết nha anh em!",
]

# Exact normalized (u, v) entrance plazas measured directly on HCMUT-Di-An-Map-4K.png!
# Vector3 stores (u, 0.0, v) so Minigames.teleport_to(z.spawn) & tests stay 100% compatible.
const ZONES := [
	{"id": "bkb1", "short": "BK.B1", "title": "Tòa BK.B1 · Săn Tín Chỉ", "desc": "Minigame Đăng ký học phần 00:00 (15 giây chốt 5 môn!)", "pos": Vector3(0.228, 0.0, 0.785), "spawn": Vector3(0.228, 0.0, 0.785), "radius": 0.072, "accent": Color("ffd97d")},
	{"id": "cafe", "short": "CAFE", "title": "Cafeteria BK.B1 · Đồ Uống & Buff", "desc": "Cơm sườn BK, Cà phê sữa đá (+Nộ / +Xu 3 trận) & Trà đào", "pos": Vector3(0.115, 0.0, 0.468), "spawn": Vector3(0.115, 0.0, 0.468), "radius": 0.068, "accent": Color("62e8a4")},
	{"id": "bkb23", "short": "B2-B3", "title": "Tòa BK.B2 / BK.B3 · Phòng Lab", "desc": "Minigame Nối Mạch Điện 25s chế tạo +5 Đá Cường Hóa", "pos": Vector3(0.365, 0.0, 0.395), "spawn": Vector3(0.365, 0.0, 0.395), "radius": 0.075, "accent": Color("76d4ff")},
	{"id": "bkb6", "short": "BK.B6", "title": "Tòa BK.B6 (H6) · Quảng Trường 3D", "desc": "Sân đấu 3D Skybox 360° ngay trước tòa nhà BK.B6!", "pos": Vector3(0.815, 0.0, 0.635), "spawn": Vector3(0.815, 0.0, 0.635), "radius": 0.085, "accent": Color("38b6ff")},
	{"id": "gym", "short": "GYM", "title": "Nhà Thi Đấu Đa Năng · Đấu Online", "desc": "Đấu trường sàn gỗ 360° trong nhà · Ghép nhanh & Solo 1v1!", "pos": Vector3(0.452, 0.0, 0.195), "spawn": Vector3(0.452, 0.0, 0.195), "radius": 0.078, "accent": Color("ff9e6b")},
]

# Color-coded clickable pins placed cleanly above each real HCMUT Di An building (distinct color per role!)
const PINS := [
	{"label": "★ BK.B1 · Săn Tín Chỉ", "u": 0.215, "v": 0.455, "zone": "bkb1", "bg": Color("6b3b0cf2"), "accent": Color("ffd97d")},
	{"label": "◈ Cafeteria BK.B1", "u": 0.095, "v": 0.340, "zone": "cafe", "bg": Color("0b4a3df2"), "accent": Color("62e8a4")},
	{"label": "⚙ BK.B2 · Lab", "u": 0.262, "v": 0.275, "zone": "bkb23", "bg": Color("3b1b6ef2"), "accent": Color("cfa3ff")},
	{"label": "⚙ BK.B3 · Lab", "u": 0.345, "v": 0.165, "zone": "bkb23", "bg": Color("3b1b6ef2"), "accent": Color("cfa3ff")},
	{"label": "⚔ Nhà Thi Đấu · PvP", "u": 0.448, "v": 0.098, "zone": "gym", "bg": Color("7d1e1af5"), "accent": Color("ffd95c")},
	{"label": "⚔ BK.B6 · Đấu 3D", "u": 0.780, "v": 0.285, "zone": "bkb6", "bg": Color("0e4a9ef4"), "accent": Color("5ce2ff")},
]

var selected_school := 0
var skin_id := 0
var _arena_ref = null
var _lobby_ref = null

var _map_clip: Control
var _map_canvas: Control
var _map_tex: TextureRect
var _world_fx: Control
var _pin_nodes: Array[Dictionary] = []

var _player_uv := Vector2(0.545, 0.620) # Start cleanly on open central boulevard lane between BK.B1 and BK.B6!
var _walk_target := Vector2(-1.0, -1.0)
var _auto_open_zone := ""
var _tap_ring_uv := Vector2.ZERO
var _tap_ring_time := 0.0
var _player_moving := false
var _player_facing := 1.0
var _player_emote := ""
var _bubble_time := 0.0
var _emote_idx := 0
var _time := 0.0
var _net_send_cd := 0.0
var _cam_center_uv := Vector2(0.500, 0.460)

var _online_actors: Dictionary = {} # peer_id -> {"uv": Vector2, "target": Vector2, "school": String, "name": String, "emote": String, "moving": bool, "data": Dictionary}
var _leaves: Array[Dictionary] = []
var _dust: Array[Dictionary] = []
var _dust_cd := 0.0

# HUD refs
var _hud_root: Control
var _modal_layer: Control
var _loc_lbl: Label
var _online_lbl: Label
var _coins_lbl: Label
var _action_btn: Button
var _duel_btn: Button
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_time := 0.0
var _invite_panel: PanelContainer
var _invite_lbl: Label
var _invite_code := ""

var _joy_canvas: Control
var _joy_touch := -1
var _joy_origin := Vector2.ZERO
var _joy_vec := Vector2.ZERO
var _near_zone: Dictionary = {}
var _near_peer: Dictionary = {}


func setup(school_idx: int, skin: int, arena_node = null, lobby_node = null) -> void:
	selected_school = clampi(school_idx, 0, Roster.FIGHTERS.size() - 1)
	skin_id = skin
	_arena_ref = arena_node
	_lobby_ref = lobby_node
	HubState.load_state()
	name = "HcmutCampus4K"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_init_ambient()
	_build_map_layer()
	_build_hud()
	if is_instance_valid(_lobby_ref):
		if _lobby_ref.has_signal("campus_peers_changed") and not _lobby_ref.campus_peers_changed.is_connected(_sync_peers):
			_lobby_ref.campus_peers_changed.connect(_sync_peers)
		if _lobby_ref.has_signal("updated") and not _lobby_ref.updated.is_connected(refresh_hud):
			_lobby_ref.updated.connect(refresh_hud)
		if _lobby_ref.has_signal("duel_invited") and not _lobby_ref.duel_invited.is_connected(_on_duel_invited):
			_lobby_ref.duel_invited.connect(_on_duel_invited)
		_broadcast_pos(true)
		_sync_peers()
	resized.connect(_layout_map)
	call_deferred("_layout_map")
	refresh_hud()


func _exit_tree() -> void:
	if is_instance_valid(_lobby_ref) and _lobby_ref.has_method("send_campus_leave"):
		_lobby_ref.send_campus_leave()


func _init_ambient() -> void:
	_leaves.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026045
	for i in 18:
		_leaves.append({
			"u": rng.randf(),
			"v": rng.randf(),
			"vu": rng.randf_range(0.008, 0.018),
			"vv": rng.randf_range(0.005, 0.014),
			"sz": rng.randf_range(2.6, 4.6),
			"phase": rng.randf() * TAU,
			"col": Color("ffd97db8") if i % 3 == 0 else (Color("ff6e4ab8") if i % 3 == 1 else Color("79e888a8")),
		})


func _build_map_layer() -> void:
	_map_clip = Control.new()
	_map_clip.name = "HcmutMapClip"
	_map_clip.clip_contents = true
	_map_clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_clip.gui_input.connect(_on_map_input)
	add_child(_map_clip)

	_map_canvas = Control.new()
	_map_canvas.name = "HcmutMapCanvas"
	_map_canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	_map_clip.add_child(_map_canvas)

	_map_tex = TextureRect.new()
	_map_tex.name = "HcmutMapTexture"
	_map_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_map_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_map_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tex := ArtPack.hcmut_campus_map()
	if tex != null:
		_map_tex.texture = tex
	else:
		var fb := ColorRect.new()
		fb.color = Color("3a6e44")
		fb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_map_canvas.add_child(fb)
	_map_canvas.add_child(_map_tex)

	_world_fx = Control.new()
	_world_fx.name = "HcmutWorldFX"
	_world_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_world_fx.draw.connect(_draw_world)
	_map_canvas.add_child(_world_fx)

	# Color-coded pins placed cleanly above each real HCMUT Di An building!
	for p in PINS:
		var btn := Button.new()
		btn.text = str(p.label)
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		btn.add_theme_font_size_override("font_size", 14)
		btn.add_theme_color_override("font_color", Color.WHITE)
		btn.add_theme_color_override("font_hover_color", GOLD)
		var pbg: Color = p.bg
		var pacc: Color = p.accent
		var st := Modals.style_box(pbg, pacc, 2, 12, 12.0, 5.0)
		st.shadow_color = Color(0, 0, 0, 0.58)
		st.shadow_size = 6
		st.shadow_offset = Vector2(0, 2)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", Modals.style_box(pbg.lightened(0.16), Color.WHITE, 2, 12, 12.0, 5.0))
		btn.add_theme_stylebox_override("pressed", Modals.style_box(pbg.darkened(0.12), GOLD, 2, 12, 12.0, 5.0))
		btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var zid: String = str(p.zone)
		btn.pressed.connect(func(): _walk_and_open_zone(zid))
		_map_canvas.add_child(btn)
		_pin_nodes.append({"btn": btn, "u": float(p.u), "v": float(p.v), "zone": zid})


func _build_hud() -> void:
	_hud_root = Control.new()
	_hud_root.name = "CampusHUD"
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_root)

	# Virtual Joystick overlay (bottom-left touch pad)
	_joy_canvas = Control.new()
	_joy_canvas.name = "CampusJoy"
	_joy_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_joy_canvas.draw.connect(_draw_joystick)
	_hud_root.add_child(_joy_canvas)

	# TOP-LEFT: Back to Làng Đại Học + Location + Online Status
	var tl := HBoxContainer.new()
	tl.add_theme_constant_override("separation", 8)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(tl)
	tl.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	tl.offset_left = 12.0
	tl.offset_top = 10.0
	tl.offset_right = 560.0
	tl.offset_bottom = 66.0

	var back := Modals.make_btn("‹ Làng Đại Học", false, BLUE, 46.0)
	back.name = "BackToHubBtn"
	back.custom_minimum_size = Vector2(148.0, 46.0)
	back.pressed.connect(func(): trigger_action("hub"))
	tl.add_child(back)

	var info_box := PanelContainer.new()
	info_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_box.add_theme_stylebox_override("panel", Modals.style_box(Color("09172eeb"), GOLD, 2, 14, 14.0, 6.0))
	tl.add_child(info_box)
	var icol := VBoxContainer.new()
	icol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icol.add_theme_constant_override("separation", 0)
	info_box.add_child(icol)
	_loc_lbl = Modals.make_label("HCMUT Cơ sở Dĩ An · Đại Lộ Trung Tâm", 15, GOLD)
	icol.add_child(_loc_lbl)
	var sub_row := HBoxContainer.new()
	sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_row.add_theme_constant_override("separation", 12)
	icol.add_child(sub_row)
	_online_lbl = Modals.make_label("● 1 Online", 12, GREEN)
	sub_row.add_child(_online_lbl)
	_coins_lbl = Modals.make_label("● 500 Xu", 12, TEXT)
	sub_row.add_child(_coins_lbl)

	# TOP-RIGHT: Virtual Tour Quick Directory Button (Warm Gold accent!)
	var dir_top := Modals.make_btn("➤ Bản đồ 5 Khu", true, GOLD, 46.0)
	dir_top.name = "DirectoryTopBtn"
	dir_top.pressed.connect(func(): Minigames.open_zone(self, "directory"))
	_hud_root.add_child(dir_top)
	dir_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	dir_top.offset_left = -188.0
	dir_top.offset_top = 10.0
	dir_top.offset_right = -12.0
	dir_top.offset_bottom = 56.0

	# BOTTOM-RIGHT: Context Action (Enter Zone / Solo Online Peer) + Emote + Quick Fight (ZERO duplicate buttons!)
	var br := VBoxContainer.new()
	br.add_theme_constant_override("separation", 8)
	br.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(br)
	br.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	br.offset_left = -290.0
	br.offset_top = -172.0
	br.offset_right = -14.0
	br.offset_bottom = -14.0

	_duel_btn = Modals.make_btn("⚔ Solo 1v1", true, RED, 50.0)
	_duel_btn.visible = false
	_duel_btn.pressed.connect(_challenge_near_peer)
	br.add_child(_duel_btn)

	_action_btn = Modals.make_btn("Vào Khu Vực ›", true, GOLD, 54.0)
	_action_btn.name = "EnterZoneBtn"
	_action_btn.visible = false
	_action_btn.pressed.connect(_activate_near_zone)
	br.add_child(_action_btn)

	var util_row := HBoxContainer.new()
	util_row.alignment = BoxContainer.ALIGNMENT_END
	util_row.add_theme_constant_override("separation", 8)
	br.add_child(util_row)

	var emote_btn := Modals.make_btn("✦ Vẫy tay", false, GOLD, 48.0)
	emote_btn.custom_minimum_size = Vector2(108.0, 48.0)
	emote_btn.add_theme_stylebox_override("normal", Modals.style_box(Color("4f310eef"), GOLD, 2, 12, 10.0, 6.0))
	emote_btn.pressed.connect(_trigger_emote)
	util_row.add_child(emote_btn)

	var fight_btn := Modals.make_btn("⚔ Đấu Online", true, RED, 48.0)
	fight_btn.custom_minimum_size = Vector2(126.0, 48.0)
	fight_btn.pressed.connect(func(): Minigames.open_zone(self, "gym"))
	util_row.add_child(fight_btn)

	# Bottom-center crisp control hint
	var hint := Modals.make_label("Chạm sân để chạy tới  ·  Chạm ghim màu để vào tòa nhà  ·  100% Người chơi Online thật", 12, Color(0.96, 0.99, 1.0, 0.90))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_stylebox_override("normal", Modals.style_box(Color("08162ac8"), BLUE, 1, 14, 14.0, 5.0))
	_hud_root.add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.offset_left = -265.0
	hint.offset_right = 265.0
	hint.offset_top = -38.0
	hint.offset_bottom = -10.0

	# Full-screen modal layer (bleeds edge-to-edge on mobile!)
	_modal_layer = Control.new()
	_modal_layer.name = "CampusModalLayer"
	_modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_layer)

	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", Modals.style_box(Color("0a1d3af5"), GOLD, 2, 14, 18.0, 10.0))
	add_child(_toast_panel)
	_toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_left = -270.0
	_toast_panel.offset_right = 270.0
	_toast_panel.offset_top = 74.0
	_toast_panel.offset_bottom = 122.0
	_toast_lbl = Modals.make_label("", 15, GOLD)
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_panel.add_child(_toast_lbl)

	# Incoming Live 1v1 Duel Invite Banner
	_invite_panel = PanelContainer.new()
	_invite_panel.visible = false
	_invite_panel.add_theme_stylebox_override("panel", Modals.style_box(Color("160e2af6"), GOLD, 2, 16, 16.0, 12.0))
	add_child(_invite_panel)
	_invite_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_invite_panel.offset_left = -250.0
	_invite_panel.offset_right = 250.0
	_invite_panel.offset_top = 128.0
	_invite_panel.offset_bottom = 224.0
	var ivc := VBoxContainer.new()
	ivc.add_theme_constant_override("separation", 8)
	_invite_panel.add_child(ivc)
	_invite_lbl = Modals.make_label("Lời mời Solo 1v1!", 16, GOLD)
	_invite_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ivc.add_child(_invite_lbl)
	var ivr := HBoxContainer.new()
	ivr.alignment = BoxContainer.ALIGNMENT_CENTER
	ivr.add_theme_constant_override("separation", 10)
	ivc.add_child(ivr)
	var acc := Modals.make_btn("Chấp Nhận Chiến!", true, GREEN, 42.0)
	acc.pressed.connect(func():
		_invite_panel.visible = false
		if _invite_code.length() == 6:
			trigger_action("join_room_code", _invite_code)
	)
	ivr.add_child(acc)
	var dec := Modals.make_btn("Để sau", false, RED, 42.0)
	dec.pressed.connect(func(): _invite_panel.visible = false)
	ivr.add_child(dec)


func show_toast(msg: String, col := GOLD) -> void:
	if not is_instance_valid(_toast_panel):
		return
	_toast_lbl.text = msg
	_toast_lbl.add_theme_color_override("font_color", col)
	_toast_panel.visible = true
	_toast_time = 3.2


func play_fx(sfx: String) -> void:
	if is_instance_valid(_arena_ref) and _arena_ref.has_method("sound"):
		_arena_ref.sound(sfx, 1.05)


func sync_online() -> void:
	if is_instance_valid(_lobby_ref) and _lobby_ref.has_method("sync_profile"):
		_lobby_ref.sync_profile()


func refresh_hud() -> void:
	HubState.load_state()
	if is_instance_valid(_online_lbl):
		var peers_n := _online_actors.size() + 1
		var ping_str := (" · %dms" % HubState.lobby_ping_ms) if HubState.lobby_ping_ms > 0 else ""
		if HubState.online_connected:
			_online_lbl.text = "● %d Online (%d ở HCMUT%s)" % [maxi(HubState.online_count, peers_n), peers_n, ping_str]
			_online_lbl.add_theme_color_override("font_color", GREEN if (HubState.lobby_ping_ms <= 0 or HubState.lobby_ping_ms < 85) else GOLD)
		else:
			_online_lbl.text = "● Đang kết nối Online…"
			_online_lbl.add_theme_color_override("font_color", MUTED)
	if is_instance_valid(_coins_lbl):
		_coins_lbl.text = "● %d Xu  ·  ◆ %d Ngọc" % [HubState.coins, HubState.gems]


func close_modal() -> void:
	if not is_instance_valid(_modal_layer):
		return
	for ch in _modal_layer.get_children():
		ch.queue_free()


func has_open_modal() -> bool:
	return is_instance_valid(_modal_layer) and _modal_layer.get_child_count() > 0


func trigger_action(action: String, payload: Variant = null) -> void:
	close_modal()
	action_requested.emit(action, payload)


func teleport_to(pos: Vector3) -> void:
	_player_uv = Vector2(clampf(pos.x, 0.05, 0.95), clampf(pos.z, 0.08, 0.93))
	_walk_target = Vector2(-1.0, -1.0)
	_auto_open_zone = ""
	_cam_center_uv = _player_uv
	_layout_map()
	play_fx("tag")


func _walk_and_open_zone(zone_id: String) -> void:
	for z in ZONES:
		if str(z.id) == zone_id:
			var dst := Vector2(z.pos.x, z.pos.z)
			if _player_uv.distance_to(dst) <= float(z.radius):
				Minigames.open_zone(self, zone_id)
			else:
				_walk_target = dst
				_auto_open_zone = zone_id
				_tap_ring_uv = dst
				_tap_ring_time = 0.75
			return


func _trigger_emote() -> void:
	_player_emote = EMOTES[_emote_idx % EMOTES.size()]
	_emote_idx += 1
	_bubble_time = 3.5
	play_fx("pickup")
	_broadcast_pos(false, _player_emote)


func _activate_near_zone() -> void:
	if not _near_zone.is_empty():
		Minigames.open_zone(self, str(_near_zone.id))


func _challenge_near_peer() -> void:
	if _near_peer.is_empty():
		return
	var code := str(100000 + (randi() % 900000))
	if is_instance_valid(_lobby_ref):
		_lobby_ref.send_campus_invite(str(_near_peer.id), code, Roster.FIGHTERS[selected_school].school)
	show_toast("Đã gửi lời mời Solo 1v1 tới %s (Mã %s)!" % [str(_near_peer.name), code], GOLD)
	trigger_action("host_room_code", code)


func _on_duel_invited(code: String, from_name: String, from_school: String) -> void:
	_invite_code = code
	if is_instance_valid(_invite_lbl) and is_instance_valid(_invite_panel):
		_invite_lbl.text = "⚔ %s (%s) mời bạn Solo 1v1 ngay!" % [from_name, from_school]
		_invite_panel.visible = true
		play_fx("fight")


func _broadcast_pos(enter := false, emote := "") -> void:
	if not is_instance_valid(_lobby_ref):
		return
	var wx := (_player_uv.x - 0.5) * 80.0
	var wz := (_player_uv.y - 0.5) * 90.0
	_lobby_ref.send_campus_move(wx, wz, _player_facing, _player_moving, Roster.FIGHTERS[selected_school].id, enter, emote)


func _sync_peers() -> void:
	if not is_instance_valid(_lobby_ref):
		return
	var peers: Dictionary = _lobby_ref.campus_peers
	for pid in _online_actors.keys():
		if not peers.has(pid):
			_online_actors.erase(pid)
	for pid in peers.keys():
		if pid == HubState.player_id:
			continue
		var p: Dictionary = peers[pid]
		var target := Vector2(clampf(float(p.get("x", 0.0)) / 80.0 + 0.5, 0.05, 0.95), clampf(float(p.get("z", 20.0)) / 90.0 + 0.5, 0.08, 0.93))
		if not _online_actors.has(pid):
			_online_actors[pid] = {
				"uv": target,
				"target": target,
				"school": str(p.get("school", "hcmut")),
				"name": str(p.get("name", "Sinh Viên")),
				"emote": str(p.get("emote", "")),
				"moving": bool(p.get("moving", false)),
				"data": p,
			}
		else:
			var rec: Dictionary = _online_actors[pid]
			rec.target = target
			rec.moving = bool(p.get("moving", false))
			rec.data = p
			var em := str(p.get("emote", ""))
			if not em.is_empty():
				rec.emote = em
	refresh_hud()


func _on_map_input(ev: InputEvent) -> void:
	if has_open_modal():
		return
	var vsz := get_viewport_rect().size
	var joy_zone := Rect2(0.0, vsz.y - 210.0, 210.0, 210.0)
	if ev is InputEventScreenTouch:
		if ev.pressed:
			if joy_zone.has_point(ev.position) and _joy_touch == -1:
				_joy_touch = ev.index
				_joy_origin = ev.position
				_joy_vec = Vector2.ZERO
				_walk_target = Vector2(-1.0, -1.0)
				_auto_open_zone = ""
			else:
				_set_tap_walk(ev.position)
		elif ev.index == _joy_touch:
			_joy_touch = -1
			_joy_vec = Vector2.ZERO
	elif ev is InputEventScreenDrag and ev.index == _joy_touch:
		_joy_vec = (ev.position - _joy_origin).limit_length(66.0) / 66.0
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		if not joy_zone.has_point(ev.position):
			_set_tap_walk(ev.position)


func _set_tap_walk(screen_pos: Vector2) -> void:
	if not is_instance_valid(_map_canvas) or _map_canvas.size.x <= 1.0:
		return
	var local: Vector2 = screen_pos - _map_canvas.global_position
	var uv := Vector2(clampf(local.x / _map_canvas.size.x, 0.06, 0.94), clampf(local.y / _map_canvas.size.y, 0.12, 0.92))
	_walk_target = uv
	_auto_open_zone = ""
	_tap_ring_uv = uv
	_tap_ring_time = 0.65


func _unhandled_key_input(ev: InputEvent) -> void:
	if has_open_modal():
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_F or ev.keycode == KEY_ENTER:
			_activate_near_zone()
		elif ev.keycode == KEY_V:
			_trigger_emote()


func _layout_map() -> void:
	if not is_inside_tree() or not is_instance_valid(_map_canvas) or not is_instance_valid(_map_clip):
		return
	var view := get_viewport_rect().size
	if view.x <= 1.0 or view.y <= 1.0:
		view = size
	_map_clip.global_position = Vector2.ZERO
	_map_clip.size = view
	if is_instance_valid(_modal_layer):
		_modal_layer.global_position = Vector2.ZERO
		_modal_layer.size = view
	var sc := maxf(view.x / MAP_W, view.y / MAP_H) * MAP_ZOOM
	var mw := MAP_W * sc
	var mh := MAP_H * sc
	_map_canvas.size = Vector2(mw, mh)
	# Smooth camera follow centered near player, clamped cleanly to 4K map bounds!
	var desired := view * 0.5 - Vector2(_cam_center_uv.x * mw, _cam_center_uv.y * mh)
	desired.x = clampf(desired.x, view.x - mw, 0.0)
	desired.y = clampf(desired.y, view.y - mh, 0.0)
	_map_canvas.position = desired

	for pin in _pin_nodes:
		var btn: Button = pin.btn
		var bsz := btn.get_combined_minimum_size()
		btn.size = bsz
		btn.position = Vector2(float(pin.u) * mw - bsz.x * 0.5, float(pin.v) * mh - bsz.y * 0.5)


func _process(delta: float) -> void:
	_time += delta
	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0 and is_instance_valid(_toast_panel):
			_toast_panel.visible = false
	if _bubble_time > 0.0:
		_bubble_time -= delta
		if _bubble_time <= 0.0:
			_player_emote = ""
	if _tap_ring_time > 0.0:
		_tap_ring_time = maxf(0.0, _tap_ring_time - delta)

	# Movement input (Joystick + WASD + Tap-to-Walk)
	var mv := _joy_vec
	if not has_open_modal():
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): mv.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): mv.y += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): mv.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): mv.x += 1.0
	else:
		mv = Vector2.ZERO
	if mv.length_squared() > 0.01:
		_walk_target = Vector2(-1.0, -1.0)
		_auto_open_zone = ""
		if mv.length() > 1.0:
			mv = mv.normalized()
	elif _walk_target.x >= 0.0 and not has_open_modal():
		var to_t := _walk_target - _player_uv
		if to_t.length() < 0.014:
			_walk_target = Vector2(-1.0, -1.0)
			if not _auto_open_zone.is_empty():
				var zid := _auto_open_zone
				_auto_open_zone = ""
				Minigames.open_zone(self, zid)
		else:
			mv = to_t.normalized()

	_player_moving = mv.length_squared() > 0.01
	if _player_moving:
		var spd := Vector2(0.145, 0.24)
		_player_uv += Vector2(mv.x * spd.x, mv.y * spd.y) * delta
		_player_uv.x = clampf(_player_uv.x, 0.06, 0.94)
		_player_uv.y = clampf(_player_uv.y, 0.13, 0.92)
		if absf(mv.x) > 0.05:
			_player_facing = 1.0 if mv.x > 0.0 else -1.0
		_dust_cd -= delta
		if _dust_cd <= 0.0:
			_dust_cd = 0.14
			_dust.append({"uv": _player_uv + Vector2(0.0, 0.008), "t": 0.45})

	# Update dust puffs & leaves
	for i in range(_dust.size() - 1, -1, -1):
		_dust[i].t = float(_dust[i].t) - delta
		if float(_dust[i].t) <= 0.0:
			_dust.remove_at(i)
	for lf in _leaves:
		lf.u = fmod(float(lf.u) + float(lf.vu) * delta, 1.04)
		lf.v = fmod(float(lf.v) + float(lf.vv) * delta, 1.04)

	# Smoothly glide camera follow over the 4K illustration
	_cam_center_uv = _cam_center_uv.lerp(_player_uv, clampf(delta * 4.2, 0.0, 1.0))
	_layout_map()

	# Smoothly interpolate live real online players (ZERO fake NPCs!)
	for rec in _online_actors.values():
		rec.uv = rec.uv.lerp(rec.target, clampf(delta * 10.5, 0.0, 1.0))

	# Check proximity to 5 HCMUT landmarks & online peers
	_near_zone = {}
	var best_zd := 99.0
	for z in ZONES:
		var zd := _player_uv.distance_to(Vector2(z.pos.x, z.pos.z))
		if zd <= float(z.radius) and zd < best_zd:
			best_zd = zd
			_near_zone = z
	if is_instance_valid(_action_btn):
		_action_btn.visible = not _near_zone.is_empty()
		if not _near_zone.is_empty():
			_action_btn.text = "Vào " + str(_near_zone.short) + " ›"
	if is_instance_valid(_loc_lbl):
		_loc_lbl.text = ("HCMUT · " + str(_near_zone.title)) if not _near_zone.is_empty() else "HCMUT Cơ sở Dĩ An · Đại Lộ Trung Tâm"

	_near_peer = {}
	var best_pd := 0.095
	for rec in _online_actors.values():
		var pd := _player_uv.distance_to(rec.uv)
		if pd < best_pd:
			best_pd = pd
			_near_peer = rec.data
	if is_instance_valid(_duel_btn):
		_duel_btn.visible = not _near_peer.is_empty()
		if not _near_peer.is_empty():
			_duel_btn.text = "⚔ Solo với " + str(_near_peer.get("name", "Bạn"))

	# Broadcast live online position ~12x/sec when walking for silky-smooth online movement!
	_net_send_cd -= delta
	if _net_send_cd <= 0.0:
		_net_send_cd = 0.08 if _player_moving else 1.8
		_broadcast_pos(false)

	if is_instance_valid(_world_fx):
		_world_fx.queue_redraw()
	if is_instance_valid(_joy_canvas):
		_joy_canvas.queue_redraw()


func _draw_joystick() -> void:
	var sz := _joy_canvas.size
	var base := _joy_origin if _joy_touch != -1 else Vector2(86.0, sz.y - 86.0)
	_joy_canvas.draw_arc(base, 46.0, 0.0, TAU, 32, Color(0.48, 0.84, 1.0, 0.45), 2.5, true)
	_joy_canvas.draw_circle(base, 44.0, Color(0.05, 0.12, 0.24, 0.30))
	_joy_canvas.draw_circle(base + _joy_vec * 34.0, 18.0, Color(0.55, 0.88, 1.0, 0.78))


func _draw_world() -> void:
	var mw := _map_canvas.size.x
	var mh := _map_canvas.size.y
	if mw <= 1.0 or mh <= 1.0:
		return

	# 1. Glowing animated ground portal rings at all 5 building entrances!
	for i in ZONES.size():
		var z: Dictionary = ZONES[i]
		var pt := Vector2(float(z.pos.x) * mw, float(z.pos.z) * mh)
		var col: Color = z.accent
		var pulse := 0.5 + 0.5 * sin(_time * 3.2 + float(i))
		var rx := 26.0 + pulse * 6.0
		_draw_ellipse(pt, rx, rx * 0.52, Color(col.r, col.g, col.b, 0.22 + pulse * 0.16), Color(col.r, col.g, col.b, 0.90), 2.6)
		_draw_ellipse(pt, rx * 0.58, rx * 0.30, Color(1.0, 1.0, 1.0, 0.14), Color(1.0, 1.0, 1.0, 0.7), 1.5)

	# 2. Shimmering sparkles on BK.B6's circular garden fountain (0.885, 0.680)!
	var fpt := Vector2(0.885 * mw, 0.680 * mh)
	for k in 5:
		var ph := _time * 3.0 + float(k) * 1.25
		var a := 0.35 + 0.5 * sin(ph)
		_world_fx.draw_circle(fpt + Vector2(cos(ph) * 12.0, sin(ph) * 6.0), 3.0, Color(0.75, 0.96, 1.0, a))

	# 3. Tap-to-walk cyan destination ripple
	if _tap_ring_time > 0.0:
		var p := 1.0 - (_tap_ring_time / 0.75)
		var tp := Vector2(_tap_ring_uv.x * mw, _tap_ring_uv.y * mh)
		_draw_ellipse(tp, 12.0 + p * 26.0, (12.0 + p * 26.0) * 0.52, Color(0, 0, 0, 0), Color(0.46, 0.88, 1.0, (1.0 - p) * 0.9), 2.5)

	# 4. Footstep dust puffs
	for d in _dust:
		var dp := Vector2(float(d.uv.x) * mw, float(d.uv.y) * mh)
		var alpha := clampf(float(d.t) / 0.45, 0.0, 1.0) * 0.48
		_world_fx.draw_circle(dp, 5.0 + (1.0 - alpha) * 4.0, Color(1.0, 0.98, 0.92, alpha))

	# 5. Painter-sorted 2.5D Anime Character Tokens — 100% REAL Online Players + You (ZERO fake NPCs!)
	var actors: Array[Dictionary] = []
	for rec in _online_actors.values():
		var sc := Roster.FIGHTERS[0]
		for rf in Roster.FIGHTERS:
			if rf.id == str(rec.school):
				sc = rf
				break
		actors.append({"uv": rec.uv, "school": sc, "name": "[%s] %s" % [sc.school, str(rec.name)], "kind": "online", "moving": bool(rec.moving), "emote": str(rec.emote)})
	var my_sc: Dictionary = Roster.FIGHTERS[selected_school]
	actors.append({"uv": _player_uv, "school": my_sc, "name": "%s (Bạn)" % HubState.player_name, "kind": "self", "moving": _player_moving, "emote": _player_emote})

	actors.sort_custom(func(a, b): return float(a.uv.y) < float(b.uv.y))
	for a in actors:
		_draw_character_token(a, mw, mh)

	# 6. Drifting golden sunlight motes & red hoa phuong petals
	for lf in _leaves:
		var lx := float(lf.u) * mw
		var ly := float(lf.v) * mh + sin(_time * 2.0 + float(lf.phase)) * 5.0
		_world_fx.draw_circle(Vector2(lx, ly), float(lf.sz), lf.col)


func _draw_character_token(a: Dictionary, mw: float, mh: float) -> void:
	var pt := Vector2(float(a.uv.x) * mw, float(a.uv.y) * mh)
	var is_self: bool = (str(a.kind) == "self")
	var is_online: bool = (str(a.kind) == "online")
	var sc: Dictionary = a.school
	var ring_col: Color = GOLD if is_self else (GREEN if is_online else sc.color)
	var rad := 26.0 if is_self else (23.0 if is_online else 18.0)
	var hop := absf(sin(_time * 11.5)) * 6.5 if bool(a.moving) else sin(_time * 2.8) * 1.5

	# Soft ground shadow + glowing indicator halo
	_draw_ellipse(pt + Vector2(0, 4.0), rad * 0.92, rad * 0.44, Color(0.02, 0.05, 0.12, 0.42), Color(ring_col.r, ring_col.g, ring_col.b, 0.85 if is_self else 0.55), 2.2 if is_self else 1.5)

	# Medallion center elevated above ground footpoint — crisp circular 1:1 anime face/collar crop!
	var ctr := pt + Vector2(0.0, -rad - 4.0 - hop)
	_world_fx.draw_circle(ctr, rad + 3.5, Color("071429"))
	_world_fx.draw_circle(ctr, rad + 1.5, ring_col)
	_world_fx.draw_circle(ctr, rad - 1.5, Color(sc.color.r * 0.28, sc.color.g * 0.32, sc.color.b * 0.42, 1.0))
	var ptex := ArtPack.portrait(str(sc.id))
	if ptex != null:
		var r_in := rad - 1.5
		var segs := 28
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		# Portrait texture is 720x960 (3:4); crop upper square u:[0.12..0.88] v:[0.04..0.61] for exact 1:1 face zoom!
		var u_mid := 0.50
		var v_mid := 0.325
		var u_rad := 0.38
		var v_rad := 0.285
		for k in segs:
			var ang := float(k) * TAU / float(segs)
			var ca := cos(ang)
			var sa := sin(ang)
			pts.append(ctr + Vector2(ca * r_in, sa * r_in))
			uvs.append(Vector2(u_mid + ca * u_rad, v_mid + sa * v_rad))
			cols.append(Color.WHITE)
		_world_fx.draw_polygon(pts, cols, uvs, ptex)
	else:
		_world_fx.draw_circle(ctr, rad - 2.0, sc.color)
	_world_fx.draw_arc(ctr, rad + 1.5, 0.0, TAU, 32, ring_col, 3.0 if is_self else 2.2, true)

	# Crisp overhead nametag pill
	var f := ThemeDB.fallback_font
	var fsz := 12 if is_self else 11
	var txt: String = str(a.name)
	var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x + 14.0
	var tag_rect := Rect2(ctr.x - tw * 0.5, ctr.y - rad - 24.0, tw, 18.0)
	_world_fx.draw_rect(tag_rect, Color(0.04, 0.09, 0.19, 0.86), true)
	_world_fx.draw_rect(tag_rect, ring_col, false, 1.2)
	_world_fx.draw_string(f, Vector2(tag_rect.position.x + 7.0, tag_rect.position.y + 13.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, GOLD if is_self else (GREEN if is_online else Color.WHITE))

	# Emote speech bubble above nametag
	var em: String = str(a.emote)
	if not em.is_empty():
		var ew := f.get_string_size(em, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 18.0
		var eb := Rect2(ctr.x - ew * 0.5, tag_rect.position.y - 26.0, ew, 22.0)
		_world_fx.draw_rect(eb, Color(1.0, 0.98, 0.92, 0.96), true)
		_world_fx.draw_rect(eb, GOLD, false, 1.8)
		_world_fx.draw_string(f, Vector2(eb.position.x + 9.0, eb.position.y + 15.5), em, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("0a1830"))


func _draw_ellipse(center: Vector2, rx: float, ry: float, fill: Color, stroke: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in 25:
		var ang := float(i) * TAU / 24.0
		pts.append(center + Vector2(cos(ang) * rx, sin(ang) * ry))
	if fill.a > 0.01:
		_world_fx.draw_colored_polygon(pts, fill)
	if stroke.a > 0.01 and width > 0.0:
		_world_fx.draw_polyline(pts, stroke, width, true)
