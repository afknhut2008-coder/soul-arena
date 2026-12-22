extends Control

signal action_requested(action: String, payload: Variant)

const HubState = preload("res://data/hub_state.gd")
const ArtPack = preload("res://data/art_pack.gd")
const Roster = preload("res://data/roster.gd")
const Modals = preload("res://scenes/hub/hub_modals.gd")

const MAP_W := 2560.0
const MAP_H := 1440.0

const GOLD := Color("ffd97d")
const BLUE := Color("76d4ff")
const GREEN := Color("62e8a4")
const RED := Color("ff655b")
const PURPLE := Color("c7a4ff")
const TEXT := Color("f6faff")
const MUTED := Color("b4cbe6")

# 8 clearly distinct landmarks — color-coded by role with circular icon medallions & zero overlap!
const LANDMARKS := [
	{"id": "arena", "icon": "⚔", "title": "ĐẤU ONLINE", "sub": "PvP 1v1 · 2v2", "u": 0.495, "v": 0.625, "hu": 0.495, "hv": 0.455, "hw": 0.25, "hh": 0.27, "bg": Color("7a1e18f5"), "accent": Color("ffd95c"), "primary": true},
	{"id": "hall", "icon": "★", "title": "Bảng Vàng", "sub": "Top Thật", "u": 0.498, "v": 0.262, "hu": 0.498, "hv": 0.172, "hw": 0.21, "hh": 0.15, "bg": Color("47330ff0"), "accent": Color("ffe28a"), "primary": false},
	{"id": "hoda", "icon": "◈", "title": "Hồ Đá", "sub": "Câu Cá · AFK", "u": 0.224, "v": 0.302, "hu": 0.220, "hv": 0.200, "hw": 0.24, "hh": 0.17, "bg": Color("0b4a42f0"), "accent": Color("58f5cb"), "primary": false},
	{"id": "guild", "icon": "⚑", "title": "KTX · CLB", "sub": "6 Trường Online", "u": 0.196, "v": 0.635, "hu": 0.196, "hv": 0.485, "hw": 0.22, "hh": 0.27, "bg": Color("15386ef0"), "accent": Color("7ed4ff"), "primary": false},
	{"id": "market", "icon": "✦", "title": "Chợ Đêm", "sub": "Quay Rương · Shop", "u": 0.285, "v": 0.778, "hu": 0.280, "hv": 0.775, "hw": 0.23, "hh": 0.15, "bg": Color("61330ef0"), "accent": Color("ffbe55"), "primary": false},
	{"id": "dungeon", "icon": "★", "title": "HCMUT Dĩ An", "sub": "Bản đồ 4K · Leo ải", "u": 0.790, "v": 0.308, "hu": 0.790, "hv": 0.200, "hw": 0.22, "hh": 0.18, "bg": Color("0e4691f4"), "accent": Color("5ce2ff"), "primary": false},
	{"id": "forge", "icon": "⚙", "title": "Xưởng Lab", "sub": "Đập Đồ · Pet", "u": 0.795, "v": 0.562, "hu": 0.795, "hv": 0.462, "hw": 0.22, "hh": 0.17, "bg": Color("3b1b6af0"), "accent": Color("cfa3ff"), "primary": false},
	{"id": "expedition", "icon": "➤", "title": "Ga Metro", "sub": "Mời Bạn · Web", "u": 0.748, "v": 0.768, "hu": 0.750, "hv": 0.720, "hw": 0.28, "hh": 0.17, "bg": Color("124a30f0"), "accent": Color("62e8a4"), "primary": false},
]

var selected_school := 0
var _map_clip: Control
var _map_canvas: Control
var _map_tex: TextureRect
var _fx_layer: Control
var _landmark_nodes: Dictionary = {}
var _pan_offset := Vector2.ZERO
var _dragging := false
var _drag_moved := false
var _drag_start := Vector2.ZERO
var _pan_start := Vector2.ZERO
var _time := 0.0
var _petals: Array[Dictionary] = []

# HUD refs
var _avatar_tex: TextureRect
var _lv_lbl: Label
var _name_lbl: Label
var _cp_lbl: Label
var _online_lbl: Label
var _exp_fill: ColorRect
var _exp_lbl: Label
var _coins_lbl: Label
var _gems_lbl: Label
var _mail_badge: Label
var _quest_badge: Label
var _callout_btn: Button
var _chat_panel: PanelContainer
var _chat_bar: Button
var _chat_list: VBoxContainer
var _chat_input: LineEdit
var _chat_tab := "all"
var _chat_tabs: Dictionary = {}
var _modal_layer: Control
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_time := 0.0
var _arena_ref = null
var _lobby_ref = null


func setup(school_idx: int, arena_node = null, lobby_node = null) -> void:
	selected_school = school_idx
	_arena_ref = arena_node
	_lobby_ref = lobby_node
	HubState.load_state()
	name = "CampusHub"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_init_petals()
	_build_map_layer()
	_build_hud()
	_modal_layer = Control.new()
	_modal_layer.name = "ModalLayer"
	_modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_layer)
	_build_toast()
	if is_instance_valid(_lobby_ref) and _lobby_ref.has_signal("updated"):
		if not _lobby_ref.updated.is_connected(refresh_hud):
			_lobby_ref.updated.connect(refresh_hud)
	resized.connect(_layout_map)
	call_deferred("_layout_map")
	refresh_hud()


func _init_petals() -> void:
	_petals.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026035
	for i in 14:
		_petals.append({
			"u": rng.randf(),
			"v": rng.randf(),
			"vu": rng.randf_range(0.011, 0.025),
			"vv": rng.randf_range(0.008, 0.020),
			"sz": rng.randf_range(3.0, 5.2),
			"phase": rng.randf() * TAU,
			"col": Color("ff6542cc") if i % 2 == 0 else Color("c98cffcc"),
		})


func _build_map_layer() -> void:
	_map_clip = Control.new()
	_map_clip.name = "MapClip"
	_map_clip.clip_contents = true
	_map_clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_clip.gui_input.connect(_on_map_gui_input)
	add_child(_map_clip)

	_map_canvas = Control.new()
	_map_canvas.name = "MapCanvas"
	_map_canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	_map_clip.add_child(_map_canvas)

	_map_tex = TextureRect.new()
	_map_tex.name = "CampusMapTexture"
	_map_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_map_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_map_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tex := ArtPack.hub_map()
	if tex != null:
		_map_tex.texture = tex
	else:
		var fallback := ColorRect.new()
		fallback.color = Color("284836")
		fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_map_canvas.add_child(fallback)
	_map_canvas.add_child(_map_tex)

	_fx_layer = Control.new()
	_fx_layer.name = "CampusAmbientFX"
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_layer.draw.connect(_draw_ambient_fx)
	_map_canvas.add_child(_fx_layer)

	for lm in LANDMARKS:
		var id: String = lm.id
		# Forgiving transparent building hitbox
		var hit := Button.new()
		hit.name = "Hit_" + id
		hit.flat = true
		hit.mouse_filter = Control.MOUSE_FILTER_PASS
		hit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		var hv := StyleBoxFlat.new()
		hv.bg_color = Color(1.0, 0.96, 0.78, 0.16)
		hv.border_color = Color(lm.accent.r, lm.accent.g, lm.accent.b, 0.65)
		hv.set_border_width_all(2)
		hv.set_corner_radius_all(18)
		hit.add_theme_stylebox_override("hover", hv)
		hit.add_theme_stylebox_override("pressed", hv)
		hit.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		hit.pressed.connect(_on_landmark_tap.bind(id))
		_map_canvas.add_child(hit)

		# Color-coded floating landmark tag with circular left icon medallion — instantly readable at a glance!
		var rib := Button.new()
		rib.name = "Landmark_" + id
		rib.mouse_filter = Control.MOUSE_FILTER_PASS
		var is_hero: bool = bool(lm.primary)
		var is_feat: bool = (id == "dungeon")
		rib.custom_minimum_size = Vector2(182.0 if is_hero else (164.0 if is_feat else 148.0), 54.0 if is_hero else 46.0)
		var bg_norm: Color = lm.bg
		var bg_hov := bg_norm.lightened(0.16)
		var st_norm := Modals.style_box(bg_norm, lm.accent, 3 if is_hero else 2, 24 if is_hero else 16, 8.0, 4.0)
		st_norm.shadow_color = Color(0, 0, 0, 0.65)
		st_norm.shadow_size = 8 if is_hero else 6
		st_norm.shadow_offset = Vector2(0, 3)
		var st_hov := Modals.style_box(bg_hov, Color.WHITE, 3 if is_hero else 2, 24 if is_hero else 16, 8.0, 4.0)
		rib.add_theme_stylebox_override("normal", st_norm)
		rib.add_theme_stylebox_override("hover", st_hov)
		rib.add_theme_stylebox_override("pressed", st_hov)
		rib.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		rib.pressed.connect(_on_landmark_tap.bind(id))
		_map_canvas.add_child(rib)

		var hrow := HBoxContainer.new()
		hrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hrow.alignment = BoxContainer.ALIGNMENT_CENTER
		hrow.add_theme_constant_override("separation", 8)
		hrow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hrow.offset_left = 7.0
		hrow.offset_right = -10.0
		rib.add_child(hrow)

		var ic_wrap := PanelContainer.new()
		ic_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic_wrap.custom_minimum_size = Vector2(36.0 if is_hero else 30.0, 36.0 if is_hero else 30.0)
		ic_wrap.add_theme_stylebox_override("panel", Modals.style_box(lm.accent, Color.WHITE if is_hero else lm.accent.lightened(0.25), 1, 18, 0.0, 0.0))
		hrow.add_child(ic_wrap)
		var ic_lbl := Modals.make_label(str(lm.icon), 18 if is_hero else 15, Color("0d1626"))
		ic_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ic_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ic_wrap.add_child(ic_lbl)

		var rcol := VBoxContainer.new()
		rcol.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rcol.alignment = BoxContainer.ALIGNMENT_CENTER
		rcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rcol.add_theme_constant_override("separation", -1)
		hrow.add_child(rcol)

		var tl := Modals.make_label(lm.title, 16 if is_hero else 14, GOLD if is_hero else Color.WHITE)
		rcol.add_child(tl)
		var sl := Modals.make_label(lm.sub, 11, Color("ffeeb8") if is_hero else lm.accent.lightened(0.22))
		rcol.add_child(sl)

		var badge := Label.new()
		badge.name = "Badge_" + id
		badge.visible = false
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_font_size_override("font_size", 11)
		badge.add_theme_color_override("font_color", Color.WHITE)
		badge.add_theme_stylebox_override("normal", Modals.style_box(RED, Color("ffe3c2"), 1, 9, 6.0, 2.0))
		rib.add_child(badge)

		_landmark_nodes[id] = {"hit": hit, "ribbon": rib, "badge": badge, "data": lm}


func _build_hud() -> void:
	var hud := Control.new()
	hud.name = "HubHUD"
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)

	# 1. TOP-LEFT: Spacious, Bold Mobile Profile Card + Live Online Status
	var prof_btn := Button.new()
	prof_btn.name = "ProfileCard"
	prof_btn.add_theme_stylebox_override("normal", Modals.style_box(Color("09172ee8"), GOLD, 2, 16, 10.0, 8.0))
	prof_btn.add_theme_stylebox_override("hover", Modals.style_box(Color("13294ef4"), Color.WHITE, 2, 16, 10.0, 8.0))
	prof_btn.add_theme_stylebox_override("pressed", Modals.style_box(Color("0d2040f4"), GOLD, 2, 16, 10.0, 8.0))
	prof_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	prof_btn.pressed.connect(func(): open_modal("profile"))
	hud.add_child(prof_btn)
	prof_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	prof_btn.offset_left = 12.0
	prof_btn.offset_top = 10.0
	prof_btn.offset_right = 318.0
	prof_btn.offset_bottom = 92.0

	var prof_row := HBoxContainer.new()
	prof_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prof_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prof_row.offset_left = 8.0
	prof_row.offset_right = -10.0
	prof_row.offset_top = 6.0
	prof_row.offset_bottom = -6.0
	prof_row.add_theme_constant_override("separation", 10)
	prof_btn.add_child(prof_row)

	var av_wrap := PanelContainer.new()
	av_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	av_wrap.custom_minimum_size = Vector2(62.0, 62.0)
	av_wrap.add_theme_stylebox_override("panel", Modals.style_box(Color("172f54"), GOLD, 2, 12, 2.0, 2.0))
	prof_row.add_child(av_wrap)

	_avatar_tex = TextureRect.new()
	_avatar_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_avatar_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_avatar_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_avatar_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	av_wrap.add_child(_avatar_tex)

	_lv_lbl = Label.new()
	_lv_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lv_lbl.add_theme_font_size_override("font_size", 11)
	_lv_lbl.add_theme_color_override("font_color", Color.WHITE)
	_lv_lbl.add_theme_stylebox_override("normal", Modals.style_box(Color("d9483b"), GOLD, 1, 8, 5.0, 1.0))
	prof_btn.add_child(_lv_lbl)
	_lv_lbl.position = Vector2(4.0, 56.0)

	var pcol := VBoxContainer.new()
	pcol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pcol.add_theme_constant_override("separation", 2)
	prof_row.add_child(pcol)

	var top_line := HBoxContainer.new()
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_line.add_theme_constant_override("separation", 6)
	pcol.add_child(top_line)
	_name_lbl = Modals.make_label("Tân Sinh Viên", 17, TEXT)
	_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_line.add_child(_name_lbl)
	_online_lbl = Modals.make_label("● Online", 11, GREEN)
	top_line.add_child(_online_lbl)

	_cp_lbl = Modals.make_label("Lực chiến 704", 15, GOLD)
	pcol.add_child(_cp_lbl)

	var exp_bg := ColorRect.new()
	exp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	exp_bg.color = Color("061020dd")
	exp_bg.custom_minimum_size = Vector2(0, 16.0)
	pcol.add_child(exp_bg)
	_exp_fill = ColorRect.new()
	_exp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_exp_fill.color = Color("43b8ff")
	_exp_fill.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	exp_bg.add_child(_exp_fill)
	_exp_lbl = Modals.make_label("EXP 0/45", 11, Color.WHITE)
	_exp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_exp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_exp_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	exp_bg.add_child(_exp_lbl)

	# Sleek GameLogo crest right below ProfileCard on open green corner
	var logo_tex := ArtPack.logo()
	if logo_tex != null:
		var logo_rect := TextureRect.new()
		logo_rect.name = "GameLogo"
		logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		logo_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		logo_rect.texture = logo_tex
		logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hud.add_child(logo_rect)
		logo_rect.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		logo_rect.offset_left = 14.0
		logo_rect.offset_top = 96.0
		logo_rect.offset_right = 152.0
		logo_rect.offset_bottom = 138.0

	# 2. TOP-RIGHT: ONLY 2 Big Clean Currency Pills + Thư & Cài đặt
	var tr_col := VBoxContainer.new()
	tr_col.name = "TopRightHUD"
	tr_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr_col.add_theme_constant_override("separation", 8)
	hud.add_child(tr_col)
	tr_col.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tr_col.offset_left = -310.0
	tr_col.offset_top = 10.0
	tr_col.offset_right = -12.0
	tr_col.offset_bottom = 112.0

	var curr_row := HBoxContainer.new()
	curr_row.alignment = BoxContainer.ALIGNMENT_END
	curr_row.add_theme_constant_override("separation", 8)
	curr_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr_col.add_child(curr_row)
	_coins_lbl = _currency_pill(curr_row, "●", GOLD, "Xu")
	_gems_lbl = _currency_pill(curr_row, "◆", BLUE, "Ngọc")

	var util_row := HBoxContainer.new()
	util_row.alignment = BoxContainer.ALIGNMENT_END
	util_row.add_theme_constant_override("separation", 8)
	util_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr_col.add_child(util_row)

	var mail_wrap := Control.new()
	mail_wrap.custom_minimum_size = Vector2(106.0, 42.0)
	util_row.add_child(mail_wrap)
	var mail_btn := _mini_top_btn("✦  Thư", GOLD, Color("4f310eef"))
	mail_btn.name = "MailBtn"
	mail_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mail_btn.pressed.connect(func(): open_modal("mail"))
	mail_wrap.add_child(mail_btn)
	_mail_badge = Label.new()
	_mail_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mail_badge.add_theme_font_size_override("font_size", 12)
	_mail_badge.add_theme_color_override("font_color", Color.WHITE)
	_mail_badge.add_theme_stylebox_override("normal", Modals.style_box(RED, Color.WHITE, 1, 9, 5.0, 1.0))
	mail_wrap.add_child(_mail_badge)
	_mail_badge.position = Vector2(82.0, -7.0)

	var set_btn := _mini_top_btn("☰  Cài đặt", BLUE, Color("142b4fee"))
	set_btn.custom_minimum_size = Vector2(114.0, 42.0)
	set_btn.pressed.connect(func(): trigger_action("settings"))
	util_row.add_child(set_btn)

	# 3. BOTTOM-CENTER URGENT REWARD PILL (only shown when urgent reward is waiting -> keeps lower plaza clutter-free!)
	_callout_btn = Button.new()
	_callout_btn.name = "CalloutPill"
	_callout_btn.add_theme_font_size_override("font_size", 14)
	_callout_btn.add_theme_color_override("font_color", Color("fff8dc"))
	_callout_btn.add_theme_stylebox_override("normal", Modals.style_box(Color("6e3f0cf2"), GOLD, 2, 18, 16.0, 6.0))
	_callout_btn.add_theme_stylebox_override("hover", Modals.style_box(Color("8f5312f8"), Color.WHITE, 2, 18, 16.0, 6.0))
	_callout_btn.add_theme_stylebox_override("pressed", Modals.style_box(Color("522e08f8"), GOLD, 2, 18, 16.0, 6.0))
	_callout_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_callout_btn.pressed.connect(_on_callout_pressed)
	hud.add_child(_callout_btn)
	_callout_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_callout_btn.offset_left = -165.0
	_callout_btn.offset_right = 165.0
	_callout_btn.offset_top = -50.0
	_callout_btn.offset_bottom = -12.0

	# 4. BOTTOM-LEFT: Compact 1-line Chat Bar by default (tap to expand World Chat!)
	_build_chat_box(hud)

	# 5. BOTTOM-RIGHT: ONLY 4 BIG, CRYSTAL-CLEAR THUMB BUTTONS (zero duplication with map!)
	_build_bottom_dock(hud)


func _currency_pill(parent: Control, sym: String, col: Color, suffix: String) -> Label:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", Modals.style_box(Color("09162ce8"), col, 2, 16, 12.0, 6.0))
	parent.add_child(p)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	p.add_child(row)
	row.add_child(Modals.make_label(sym, 16, col))
	var val := Modals.make_label("0", 16, TEXT)
	row.add_child(val)
	row.add_child(Modals.make_label(suffix, 13, MUTED))
	return val


func _mini_top_btn(txt: String, border: Color, bg := Color("122a52ee")) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(96.0, 42.0)
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_stylebox_override("normal", Modals.style_box(bg, border, 2, 13, 12.0, 6.0))
	b.add_theme_stylebox_override("hover", Modals.style_box(bg.lightened(0.14), Color.WHITE, 2, 13, 12.0, 6.0))
	b.add_theme_stylebox_override("pressed", Modals.style_box(bg.darkened(0.12), border, 2, 13, 12.0, 6.0))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


func _build_chat_box(hud: Control) -> void:
	# Collapsed sleek 1-line bar by default -> leaves Chợ Đêm completely visible & readable!
	_chat_bar = Button.new()
	_chat_bar.name = "ChatBar"
	_chat_bar.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_chat_bar.clip_text = true
	_chat_bar.add_theme_font_size_override("font_size", 13)
	_chat_bar.add_theme_color_override("font_color", TEXT)
	_chat_bar.add_theme_stylebox_override("normal", Modals.style_box(Color("09162ce6"), BLUE, 2, 14, 12.0, 8.0))
	_chat_bar.add_theme_stylebox_override("hover", Modals.style_box(Color("142b52f4"), GOLD, 2, 14, 12.0, 8.0))
	_chat_bar.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_chat_bar.pressed.connect(func():
		_chat_bar.visible = false
		_chat_panel.visible = true
	)
	hud.add_child(_chat_bar)
	_chat_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_chat_bar.offset_left = 12.0
	_chat_bar.offset_right = 290.0
	_chat_bar.offset_top = -56.0
	_chat_bar.offset_bottom = -12.0

	# Expandable Live World Chat Drawer
	_chat_panel = PanelContainer.new()
	_chat_panel.name = "ChatPanel"
	_chat_panel.visible = false
	_chat_panel.add_theme_stylebox_override("panel", Modals.style_box(Color("091529f2"), GOLD, 2, 14, 10.0, 8.0))
	hud.add_child(_chat_panel)
	_chat_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_chat_panel.offset_left = 12.0
	_chat_panel.offset_right = 370.0
	_chat_panel.offset_top = -230.0
	_chat_panel.offset_bottom = -12.0

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_chat_panel.add_child(col)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 5)
	col.add_child(tabs)
	for pair in [["all", "Tất cả"], ["world", "Thế giới"], ["sys", "Hệ thống"]]:
		var tb := Button.new()
		tb.text = pair[1]
		tb.add_theme_font_size_override("font_size", 13)
		tb.custom_minimum_size = Vector2(74.0, 28.0)
		tb.pressed.connect(func():
			_chat_tab = pair[0]
			_refresh_chat()
		)
		tabs.add_child(tb)
		_chat_tabs[pair[0]] = tb

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(sp)

	var min_btn := Button.new()
	min_btn.text = "Thu gọn"
	min_btn.custom_minimum_size = Vector2(68.0, 28.0)
	min_btn.add_theme_font_size_override("font_size", 12)
	min_btn.add_theme_stylebox_override("normal", Modals.style_box(Color("162a48"), RED, 1, 8, 6.0, 2.0))
	min_btn.pressed.connect(func():
		_chat_panel.visible = false
		_chat_bar.visible = true
	)
	tabs.add_child(min_btn)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(sc)
	_chat_list = VBoxContainer.new()
	_chat_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_list.add_theme_constant_override("separation", 3)
	sc.add_child(_chat_list)

	var in_row := HBoxContainer.new()
	in_row.add_theme_constant_override("separation", 6)
	col.add_child(in_row)
	_chat_input = LineEdit.new()
	_chat_input.placeholder_text = "Nhắn chat Online toàn server..."
	_chat_input.max_length = 90
	_chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_input.custom_minimum_size.y = 36.0
	_chat_input.add_theme_font_size_override("font_size", 14)
	_chat_input.add_theme_stylebox_override("normal", Modals.style_box(Color("0d1c33"), BLUE, 1, 8, 8.0, 4.0))
	_chat_input.text_submitted.connect(_send_chat)
	in_row.add_child(_chat_input)
	var send_b := Button.new()
	send_b.text = "Gửi"
	send_b.custom_minimum_size = Vector2(56.0, 36.0)
	send_b.add_theme_font_size_override("font_size", 14)
	send_b.add_theme_stylebox_override("normal", Modals.style_box(Color("1e4f91"), BLUE, 1, 8, 8.0, 4.0))
	send_b.pressed.connect(func(): _send_chat(_chat_input.text))
	in_row.add_child(send_b)


func _build_bottom_dock(hud: Control) -> void:
	# 4 distinct color-coded vertical icon-over-label quick tiles (NO identical dark boxes!)
	var dock_row := HBoxContainer.new()
	dock_row.name = "BottomDock"
	dock_row.add_theme_constant_override("separation", 8)
	dock_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(dock_row)
	dock_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	dock_row.offset_left = -396.0
	dock_row.offset_right = -12.0
	dock_row.offset_top = -68.0
	dock_row.offset_bottom = -10.0

	var items := [
		["campus_3d", "➤", "HCMUT 4K", Color("104c9cf2"), Color("5ee4ff")],
		["roster", "⚔", "Tướng 3D", Color("6e2418f2"), Color("ffb36b")],
		["quests", "★", "Nhiệm Vụ", Color("114c36f2"), Color("62e8a4")],
		["pet", "❖", "Đồ & Pet", Color("3e1d6ef2"), Color("d4a6ff")],
	]
	for it in items:
		var wrap := Control.new()
		wrap.custom_minimum_size = Vector2(90.0, 56.0)
		dock_row.add_child(wrap)
		var b := Button.new()
		b.name = "Dock_" + it[0]
		b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var bg_c: Color = it[3]
		var rim_c: Color = it[4]
		var st_n := Modals.style_box(bg_c, rim_c, 2, 14, 4.0, 4.0)
		st_n.shadow_color = Color(0, 0, 0, 0.55)
		st_n.shadow_size = 6
		st_n.shadow_offset = Vector2(0, 2)
		b.add_theme_stylebox_override("normal", st_n)
		b.add_theme_stylebox_override("hover", Modals.style_box(bg_c.lightened(0.16), Color.WHITE, 2, 14, 4.0, 4.0))
		b.add_theme_stylebox_override("pressed", Modals.style_box(bg_c.darkened(0.12), GOLD, 2, 14, 4.0, 4.0))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var key: String = it[0]
		b.pressed.connect(func():
			if key in ["roster", "guide", "campus_3d"]:
				trigger_action(key)
			else:
				open_modal(key)
		)
		wrap.add_child(b)

		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", -1)
		col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(col)
		var ic := Modals.make_label(it[1], 19, rim_c.lightened(0.2))
		ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(ic)
		var lb := Modals.make_label(it[2], 12, Color.WHITE)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(lb)

		if key == "quests":
			_quest_badge = Label.new()
			_quest_badge.visible = false
			_quest_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_quest_badge.add_theme_font_size_override("font_size", 11)
			_quest_badge.add_theme_color_override("font_color", Color.WHITE)
			_quest_badge.add_theme_stylebox_override("normal", Modals.style_box(RED, Color.WHITE, 1, 8, 5.0, 1.0))
			wrap.add_child(_quest_badge)
			_quest_badge.position = Vector2(70.0, -7.0)


func _build_toast() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", Modals.style_box(Color("0b1d38f5"), GOLD, 2, 14, 20.0, 10.0))
	add_child(_toast_panel)
	_toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_left = -280.0
	_toast_panel.offset_right = 280.0
	_toast_panel.offset_top = 86.0
	_toast_panel.offset_bottom = 136.0
	_toast_lbl = Modals.make_label("", 16, GOLD)
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_panel.add_child(_toast_lbl)


func show_toast(msg: String, col := GOLD) -> void:
	if not is_instance_valid(_toast_panel):
		return
	_toast_lbl.text = msg
	_toast_lbl.add_theme_color_override("font_color", col)
	_toast_panel.visible = true
	_toast_time = 3.0


func play_fx(sfx: String) -> void:
	if is_instance_valid(_arena_ref) and _arena_ref.has_method("sound"):
		_arena_ref.sound(sfx, 1.05)


func sync_online() -> void:
	if is_instance_valid(_lobby_ref) and _lobby_ref.has_method("sync_profile"):
		_lobby_ref.sync_profile()


func push_school_score(school_id: String, pts: int) -> void:
	if is_instance_valid(_lobby_ref) and _lobby_ref.has_method("add_school_score"):
		_lobby_ref.add_school_score(school_id, pts)


func get_share_url() -> String:
	if OS.has_feature("web"):
		var href = JavaScriptBridge.eval("window.location.origin + window.location.pathname")
		if href is String and not href.is_empty():
			return href
	return "https://afknhut2008-coder.github.io/soul-arena/"


func open_modal(id: String, tab := 0) -> void:
	Modals.open_landmark(self, id, tab)


func close_modal() -> void:
	if not is_instance_valid(_modal_layer):
		return
	for ch in _modal_layer.get_children():
		ch.queue_free()


func trigger_action(action: String, payload: Variant = null) -> void:
	close_modal()
	action_requested.emit(action, payload)


func refresh_hud() -> void:
	HubState.load_state()
	var f: Dictionary = Roster.FIGHTERS[clampi(selected_school, 0, Roster.FIGHTERS.size() - 1)]
	if is_instance_valid(_avatar_tex):
		_avatar_tex.texture = ArtPack.portrait(f.id)
	if is_instance_valid(_lv_lbl):
		_lv_lbl.text = "Lv.%d" % HubState.level
	if is_instance_valid(_name_lbl):
		_name_lbl.text = HubState.player_name
	if is_instance_valid(_online_lbl):
		if HubState.online_connected:
			var p_str := (" · %dms" % HubState.lobby_ping_ms) if HubState.lobby_ping_ms > 0 else ""
			_online_lbl.text = "● %d Online%s" % [HubState.online_count, p_str]
			var p_col := GREEN if (HubState.lobby_ping_ms <= 0 or HubState.lobby_ping_ms < 85) else (GOLD if HubState.lobby_ping_ms < 160 else RED)
			_online_lbl.add_theme_color_override("font_color", p_col)
		else:
			_online_lbl.text = "● Kết nối…"
			_online_lbl.add_theme_color_override("font_color", MUTED)
	if is_instance_valid(_cp_lbl):
		_cp_lbl.text = "Lực chiến %d" % HubState.combat_power()
	var need := maxi(1, HubState.exp_needed())
	var ratio := clampf(float(HubState.exp) / float(need), 0.0, 1.0)
	if is_instance_valid(_exp_fill):
		_exp_fill.anchor_right = ratio
		_exp_fill.offset_right = 0.0
	if is_instance_valid(_exp_lbl):
		_exp_lbl.text = "EXP %d/%d" % [HubState.exp, need]
	if is_instance_valid(_coins_lbl):
		_coins_lbl.text = str(HubState.coins)
	if is_instance_valid(_gems_lbl):
		_gems_lbl.text = str(HubState.gems)

	var unread := HubState.unread_mail_count()
	if is_instance_valid(_mail_badge):
		_mail_badge.visible = unread > 0
		_mail_badge.text = str(unread)
	var q_ready := HubState.claimable_quest_count()
	if is_instance_valid(_quest_badge):
		_quest_badge.visible = q_ready > 0
		_quest_badge.text = str(q_ready)

	var hoda := HubState.hoda_pending()
	if _landmark_nodes.has("hoda"):
		var hb: Label = _landmark_nodes["hoda"].badge
		if HubState.fishing_left > 0:
			hb.visible = true
			hb.text = "%d lượt câu!" % HubState.fishing_left
		elif hoda.ready and int(hoda.coins) >= 15:
			hb.visible = true
			hb.text = "+%d Xu" % int(hoda.coins)
		else:
			hb.visible = false
	if _landmark_nodes.has("dungeon"):
		var db: Label = _landmark_nodes["dungeon"].badge
		db.visible = true
		db.text = "BẢN ĐỒ 4K"
	if _landmark_nodes.has("guild"):
		var gb: Label = _landmark_nodes["guild"].badge
		gb.visible = HubState.can_club_checkin()
		gb.text = "Điểm danh"

	if is_instance_valid(_callout_btn):
		if unread > 0:
			_callout_btn.visible = true
			_callout_btn.text = "✦  Mở Thư nhận Túi Tân Thủ!"
		elif q_ready > 0:
			_callout_btn.visible = true
			_callout_btn.text = "★  %d Nhiệm vụ xong · Nhận quà!" % q_ready
		else:
			_callout_btn.visible = false

	_refresh_chat()


func _refresh_chat() -> void:
	if is_instance_valid(_chat_bar):
		var latest := "Chạm để mở Chat Online..."
		if not HubState.chat_log.is_empty():
			latest = str(HubState.chat_log[HubState.chat_log.size() - 1].text)
		_chat_bar.text = "◈ Chat Online: " + latest
	if not is_instance_valid(_chat_list):
		return
	for k in _chat_tabs.keys():
		var b: Button = _chat_tabs[k]
		var act: bool = (k == _chat_tab)
		b.add_theme_color_override("font_color", Color("0c1829") if act else MUTED)
		b.add_theme_stylebox_override("normal", Modals.style_box(GOLD if act else Color("11233e"), GOLD if act else Color("345075"), 1, 7, 6.0, 2.0))
	for ch in _chat_list.get_children():
		ch.queue_free()
	var shown := 0
	for i in range(HubState.chat_log.size() - 1, -1, -1):
		var entry: Dictionary = HubState.chat_log[i]
		if _chat_tab != "all" and str(entry.tab) != _chat_tab:
			continue
		var lbl := Modals.make_label(str(entry.text), 13, GOLD if entry.tab == "sys" else TEXT, true)
		_chat_list.add_child(lbl)
		_chat_list.move_child(lbl, 0)
		shown += 1
		if shown >= 8:
			break


func _send_chat(raw: String) -> void:
	var txt := raw.strip_edges()
	if txt.is_empty():
		return
	_chat_input.text = ""
	var sent_online := false
	if is_instance_valid(_lobby_ref) and _lobby_ref.has_method("send_chat"):
		sent_online = _lobby_ref.send_chat(txt)
	if not sent_online:
		var sc: String = Roster.FIGHTERS[HubState.club_school].school
		HubState.push_chat("world", "[%s] %s: %s" % [sc, HubState.player_name, txt])
		_refresh_chat()


func _on_callout_pressed() -> void:
	if HubState.unread_mail_count() > 0:
		open_modal("mail")
	elif HubState.claimable_quest_count() > 0:
		open_modal("quests")
	elif HubState.fishing_left > 0:
		open_modal("hoda", 0)
	else:
		open_modal("arena", 0)


func _on_landmark_tap(id: String) -> void:
	if _drag_moved:
		return
	open_modal(id, 0)


func _on_map_gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_dragging = true
			_drag_moved = false
			_drag_start = ev.position
			_pan_start = _pan_offset
		else:
			_dragging = false
	elif ev is InputEventMouseMotion and _dragging:
		var delta: Vector2 = ev.position - _drag_start
		if delta.length() > 10.0:
			_drag_moved = true
		if _drag_moved:
			_pan_offset = _pan_start + delta
			_layout_map()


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
	var sc := maxf(view.x / MAP_W, view.y / MAP_H)
	var mw := MAP_W * sc
	var mh := MAP_H * sc
	var max_x := maxf(0.0, (mw - view.x) * 0.5)
	var max_y := maxf(0.0, (mh - view.y) * 0.5)
	_pan_offset.x = clampf(_pan_offset.x, -max_x, max_x)
	_pan_offset.y = clampf(_pan_offset.y, -max_y, max_y)
	_map_canvas.size = Vector2(mw, mh)
	_map_canvas.position = (view - Vector2(mw, mh)) * 0.5 + _pan_offset

	for id in _landmark_nodes.keys():
		var rec: Dictionary = _landmark_nodes[id]
		var d: Dictionary = rec.data
		var hit: Button = rec.hit
		var hw := float(d.hw) * mw
		var hh := float(d.hh) * mh
		hit.size = Vector2(hw, hh)
		hit.position = Vector2(float(d.hu) * mw - hw * 0.5, float(d.hv) * mh - hh * 0.5)

		var rib: Button = rec.ribbon
		var rsz := rib.get_combined_minimum_size()
		rib.size = rsz
		rib.position = Vector2(float(d.u) * mw - rsz.x * 0.5, float(d.v) * mh - rsz.y * 0.5)
		var badge: Label = rec.badge
		badge.position = Vector2(rsz.x - 28.0, -11.0)


func _process(delta: float) -> void:
	_time += delta
	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0 and is_instance_valid(_toast_panel):
			_toast_panel.visible = false
	for p in _petals:
		p.u = fmod(float(p.u) + float(p.vu) * delta, 1.04)
		p.v = fmod(float(p.v) + float(p.vv) * delta, 1.04)
	if is_instance_valid(_fx_layer):
		_fx_layer.queue_redraw()


func _draw_ambient_fx() -> void:
	var mw := _map_canvas.size.x
	var mh := _map_canvas.size.y
	if mw <= 1.0 or mh <= 1.0:
		return
	# Center Nha Van Hoa Online Arena breathing aura
	var center := Vector2(0.495 * mw, 0.435 * mh)
	var p1 := fmod(_time * 0.45, 1.0)
	_fx_layer.draw_arc(center, lerpf(mw * 0.03, mw * 0.105, p1), 0.0, TAU, 48, Color(0.46, 0.88, 1.0, (1.0 - p1) * 0.35), 2.5, true)
	var p2 := fmod(_time * 0.45 + 0.5, 1.0)
	_fx_layer.draw_arc(center, lerpf(mw * 0.03, mw * 0.105, p2), 0.0, TAU, 48, Color(1.0, 0.86, 0.48, (1.0 - p2) * 0.30), 2.0, true)

	# Ho Da shimmering water glints
	for i in 8:
		var phase := _time * 1.8 + float(i) * 0.85
		var alpha := (0.5 + 0.5 * sin(phase)) * 0.42
		var gx := (0.14 + float(i % 4) * 0.045 + sin(phase * 0.4) * 0.008) * mw
		var gy := (0.165 + float(i / 4) * 0.048) * mh
		_fx_layer.draw_line(Vector2(gx - 10.0, gy), Vector2(gx + 10.0, gy), Color(0.75, 1.0, 0.96, alpha), 2.0, true)

	# Cho Dem warm lights
	for i in 7:
		var tw := 0.45 + 0.55 * sin(_time * 3.1 + float(i) * 1.15)
		var lx := (0.195 + float(i) * 0.028) * mw
		var ly := (0.768 + (0.015 if i % 2 == 0 else -0.008)) * mh
		_fx_layer.draw_circle(Vector2(lx, ly), 3.0 + tw * 2.5, Color(1.0, 0.82, 0.35, tw * 0.45))

	# Metro viaduct energy pulse
	var mt := fmod(_time * 0.28, 1.0)
	var mp := Vector2(lerpf(0.61, 0.96, mt) * mw, lerpf(0.74, 0.65, mt) * mh)
	_fx_layer.draw_circle(mp, 5.5, Color(0.5, 0.9, 1.0, 0.55))

	# Floating red hoa phuong & purple bang lang petals
	for p in _petals:
		var px := float(p.u) * mw
		var py := float(p.v) * mh + sin(_time * 2.0 + float(p.phase)) * 6.0
		_fx_layer.draw_circle(Vector2(px, py), float(p.sz), p.col)
