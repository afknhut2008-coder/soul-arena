extends RefCounted

const HubState = preload("res://data/hub_state.gd")
const Meta = preload("res://data/meta.gd")
const Roster = preload("res://data/roster.gd")
const ArtPack = preload("res://data/art_pack.gd")

const BG_DARK := Color("09162cf4")
const CARD_BG := Color("122545ef")
const CARD_HI := Color("1c3a6af6")
const GOLD := Color("ffd97d")
const BLUE := Color("76d4ff")
const GREEN := Color("62e8a4")
const RED := Color("ff7a70")
const PURPLE := Color("c19eff")
const TEXT := Color("f5f9ff")
const MUTED := Color("b4cae6")


static func style_box(bg: Color, border: Color, bw := 1, radius := 12, pad_x := 16.0, pad_y := 10.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


static func make_label(txt: String, sz: int, col: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = txt
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func make_btn(caption: String, primary := false, accent := BLUE, min_h := 50.0) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(104.0, min_h)
	b.add_theme_font_size_override("font_size", 17 if primary else 15)
	var fg := Color("0b1626") if primary else TEXT
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_disabled_color", Color("7a8ea8"))
	if primary:
		b.add_theme_stylebox_override("normal", style_box(accent, accent.lightened(0.25), 2, 11, 16.0, 9.0))
		b.add_theme_stylebox_override("hover", style_box(accent.lightened(0.14), Color.WHITE, 2, 11, 16.0, 9.0))
		b.add_theme_stylebox_override("pressed", style_box(accent.darkened(0.14), accent, 2, 11, 16.0, 9.0))
	else:
		b.add_theme_stylebox_override("normal", style_box(CARD_BG, Color("466ba0"), 1, 11, 14.0, 9.0))
		b.add_theme_stylebox_override("hover", style_box(CARD_HI, accent, 2, 11, 14.0, 9.0))
		b.add_theme_stylebox_override("pressed", style_box(Color("162e54"), accent, 2, 11, 14.0, 9.0))
	b.add_theme_stylebox_override("disabled", style_box(Color("121e31aa"), Color("2e3e55"), 1, 11, 14.0, 9.0))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


static func create_modal_shell(hub: Node, title_txt: String, subtitle_txt: String, on_close: Callable, width := 780.0, height := 500.0) -> Dictionary:
	var dim := ColorRect.new()
	dim.name = "HubModalOverlay"
	dim.color = Color(0.02, 0.05, 0.11, 0.76)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			on_close.call()
	)
	hub._modal_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "HubModalPanel"
	var vp: Vector2 = hub._modal_layer.get_viewport_rect().size
	var w := minf(width, maxf(560.0, vp.x - 42.0))
	var h := minf(height, maxf(390.0, vp.y - 36.0))
	panel.custom_minimum_size = Vector2(w, h)
	panel.add_theme_stylebox_override("panel", style_box(BG_DARK, GOLD, 2, 18, 22.0, 16.0))
	center.add_child(panel)

	var root_col := VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 10)
	panel.add_child(root_col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	root_col.add_child(head)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	head.add_child(title_box)
	title_box.add_child(make_label(title_txt, 24, GOLD))
	if not subtitle_txt.is_empty():
		title_box.add_child(make_label(subtitle_txt, 14, MUTED, true))

	var close_btn := make_btn("✕ Đóng", false, RED, 42.0)
	close_btn.custom_minimum_size = Vector2(96.0, 42.0)
	close_btn.pressed.connect(on_close)
	head.add_child(close_btn)

	var tab_slot := HBoxContainer.new()
	tab_slot.add_theme_constant_override("separation", 8)
	tab_slot.visible = false
	root_col.add_child(tab_slot)

	var sep := ColorRect.new()
	sep.color = Color(1.0, 0.85, 0.49, 0.25)
	sep.custom_minimum_size = Vector2(0, 2)
	root_col.add_child(sep)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_col.add_child(scroll)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)

	return {"overlay": dim, "body": body, "tabs": tab_slot, "panel": panel}


static func _add_tabs(tab_bar: HBoxContainer, names: Array, active_idx: int, on_pick: Callable) -> void:
	tab_bar.visible = true
	for i in names.size():
		var act := (i == active_idx)
		var b := make_btn(str(names[i]), act, GOLD if act else BLUE, 42.0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx: int = i
		b.pressed.connect(func(): on_pick.call(idx))
		tab_bar.add_child(b)


static func _row_card(parent: Control, border := Color("426596")) -> HBoxContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", style_box(CARD_BG, border, 1, 13, 16.0, 12.0))
	parent.add_child(p)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	p.add_child(row)
	return row


static func open_landmark(hub, id: String, tab := 0) -> void:
	hub.close_modal()
	match id:
		"arena":
			_modal_arena(hub, tab)
		"dungeon":
			_modal_pve(hub, tab)
		"hoda":
			_modal_hoda(hub, tab)
		"forge":
			_modal_forge(hub, tab)
		"expedition":
			_modal_metro_invite(hub)
		"market":
			_modal_market(hub, tab)
		"guild":
			_modal_guild(hub)
		"hall":
			_modal_hall(hub)
		"mail":
			_modal_mail(hub)
		"quests":
			_modal_quests(hub)
		"bag":
			_modal_forge(hub, 0)
		"pet":
			_modal_forge(hub, 1)
		"profile":
			_modal_profile(hub)


# 1. ĐẤU TRƯỜNG ONLINE (Nhà Văn Hóa) — Tab 0: PvP Online, Tab 1: Đấu Máy & 2v2
static func _modal_arena(hub, tab := 0) -> void:
	var f: Dictionary = Roster.FIGHTERS[hub.selected_school]
	var status_txt := ("● Trực tuyến (%d đang Online)" % HubState.online_count) if HubState.online_connected else "● Máy chủ Cloudflare v10 sẵn sàng"
	var m := create_modal_shell(hub, "ĐẤU TRƯỜNG ONLINE · NHÀ VĂN HÓA", "Trường đang chọn: %s (%s)  ·  %s" % [f.school, f.name, status_txt], hub.close_modal)
	_add_tabs(m.tabs, ["★ Đấu Online 1v1", "⚔ Đấu Máy & 2v2 Tag"], tab, func(i): open_landmark(hub, "arena", i))
	var body: VBoxContainer = m.body

	if tab == 0:
		# Quick Match
		var r1 := _row_card(body, GREEN)
		var c1 := VBoxContainer.new()
		c1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c1.add_theme_constant_override("separation", 4)
		r1.add_child(c1)
		c1.add_child(make_label("Ghép Trận Nhanh Online (1v1)", 19, GREEN))
		c1.add_child(make_label("1 chạm tự động tìm đối thủ thật trên Android & Web toàn quốc.", 14, MUTED, true))
		var b1 := make_btn("Tìm Trận Ngay ›", true, GREEN, 54.0)
		b1.custom_minimum_size.x = 186.0
		b1.pressed.connect(func(): hub.trigger_action("quick_online"))
		r1.add_child(b1)

		# Create / Join Room with friend
		var r2 := _row_card(body, BLUE)
		var c2 := VBoxContainer.new()
		c2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c2.add_theme_constant_override("separation", 4)
		r2.add_child(c2)
		c2.add_child(make_label("Đấu Bạn Bè · Tạo Mã Phòng 6 Số", 19, BLUE))
		c2.add_child(make_label("Tạo phòng riêng gửi mã 6 số hoặc Link Web qua Zalo để bạn bè vào chiến ngay!", 14, MUTED, true))
		var b2 := make_btn("Mở Sảnh Phòng ›", true, BLUE, 54.0)
		b2.custom_minimum_size.x = 186.0
		b2.pressed.connect(func(): hub.trigger_action("online_direct"))
		r2.add_child(b2)

		# Switch Fighter shortcut
		var r3 := _row_card(body, Color("3c5c8a"))
		var c3 := VBoxContainer.new()
		c3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r3.add_child(c3)
		c3.add_child(make_label("Đổi Trường Đại Học & Trang Phục 3D", 17, TEXT))
		c3.add_child(make_label("Đang chọn: %s · Bấm để xem mô hình 3D 6 trường, chọn sân & buff." % f.school, 14, MUTED, true))
		var b3 := make_btn("Đổi Trường ›", false, GOLD, 48.0)
		b3.custom_minimum_size.x = 160.0
		b3.pressed.connect(func(): hub.trigger_action("roster"))
		r3.add_child(b3)
	else:
		var modes := [
			["Liên Minh 2v2 · Tag-Team", "Lập tổ đội 2 trường! Gọi Hỗ trợ (T), Đổi người (G) hồi máu xanh & Chiêu cuối liên ngành ×1.22.", "Chọn đội 2v2 ›", true, GREEN, "tag"],
			["Đấu Nhanh 1v1 Với Máy", "Chọn độ khó, đấu BO3, bật Sự kiện Giảng đường (Cà phê / Đề cương / Vòng bo).", "Chọn trường ›", true, BLUE, "roster"],
			["Luyện Tập & 18 Thử Thách Combo", "Phòng tập 100% Nộ và chinh phục thử thách chuỗi chiêu riêng của từng trường.", "Vào tập luyện ›", false, GOLD, "roster"],
		]
		for md in modes:
			var row := _row_card(body, md[4] if md[3] else Color("3c5c8a"))
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_theme_constant_override("separation", 4)
			row.add_child(col)
			col.add_child(make_label(md[0], 18, TEXT))
			col.add_child(make_label(md[1], 14, MUTED, true))
			var btn := make_btn(md[2], md[3], md[4], 50.0)
			btn.custom_minimum_size.x = 175.0
			var act: String = md[5]
			btn.pressed.connect(func(): hub.trigger_action(act))
			row.add_child(btn)


# 2. HCMUT DĨ AN 3D & LEO ẢI PvE (Tòa H6/UIT) — 3 Tab rõ ràng: Khám Phá 3D, Viễn Chinh, Leo Tháp Boss
static func _modal_pve(hub, tab := 0) -> void:
	var m := create_modal_shell(hub, "HCMUT CƠ SỞ DĨ AN 3D · MỞ RỘNG & LEO ẢI PvE", "Đi bộ 3D gặp người chơi Online tại Bách Khoa Dĩ An hoặc chinh phục các chế độ PvE!", hub.close_modal, 810.0, 520.0)
	_add_tabs(m.tabs, ["➤ Đi Bộ HCMUT 3D", "★ Viễn Chinh (%d/18★)" % HubState.total_expedition_stars(), "⚡ Leo Tháp & Sinh Tồn"], tab, func(i): open_landmark(hub, "dungeon", i))
	var body: VBoxContainer = m.body

	if tab == 0:
		var hero := _row_card(body, BLUE)
		var hc := VBoxContainer.new()
		hc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hc.add_theme_constant_override("separation", 5)
		hero.add_child(hc)
		hc.add_child(make_label("Bản Đồ Mở Rộng 3D · ĐH Bách Khoa Cơ Sở Dĩ An (26ha)", 20, GOLD))
		hc.add_child(make_label("Dựng theo Virtual Tour HCMUT: Đại lộ cây xanh 2 làn, Tòa BK.B1 (Săn Tín Chỉ 00:00), Cafeteria BK.B1 (Buff Đồ Ăn), Tòa BK.B2/B3 (Nối Mạch Lab), Tòa BK.B6 (Sân 3D mới) & Nhà Thi Đấu Đa Năng (Đấu Online 1v1).", 14, TEXT, true))
		hc.add_child(make_label("★ Gặp người chơi Online 3D thời gian thực, vẫy tay & chạm thách đấu Solo 1v1 ngay trên Đại lộ!", 14, GREEN, true))
		var go_3d := make_btn("Bước Vào HCMUT 3D ›", true, BLUE, 58.0)
		go_3d.custom_minimum_size.x = 215.0
		go_3d.pressed.connect(func(): hub.trigger_action("campus_3d"))
		hero.add_child(go_3d)

		var quick_row := _row_card(body, GOLD)
		var qc := VBoxContainer.new()
		qc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		quick_row.add_child(qc)
		qc.add_child(make_label("2 Sân Đấu 3D Mới Mở Khóa: Quảng Trường BK.B6 & Nhà Thi Đấu Đa Năng", 17, GOLD))
		qc.add_child(make_label("Bạn có thể chọn trực tiếp 2 sân mới này ở màn Chọn Nhân Vật hoặc đi bộ tới tận nơi trong map 3D!", 14, MUTED, true))
	elif tab == 1:
		for st in HubState.EXPEDITION_STAGES:
			var idx: int = int(st.idx)
			var stars: int = int(HubState.expedition_stars.get(str(idx), 0))
			var unlocked: bool = idx == 0 or int(HubState.expedition_stars.get(str(idx - 1), 0)) > 0
			var star_str := "★★★".substr(0, stars) + "☆☆☆".substr(0, 3 - stars)
			var row := _row_card(body, GOLD if stars == 3 else (BLUE if unlocked else Color("283850")))
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_theme_constant_override("separation", 3)
			row.add_child(col)
			col.add_child(make_label("%s   %s" % [st.name, star_str], 17, GOLD if stars == 3 else (TEXT if unlocked else MUTED)))
			col.add_child(make_label("Khuyến nghị CP %d  ·  Thưởng: +%d Xu, +%d Ngọc, +%d Đá" % [int(st.rec_cp), int(st.coins), int(st.gems), int(st.stones)], 14, MUTED, true))
			var b := make_btn("Khóa" if not unlocked else ("Đánh lại" if stars > 0 else "Khiêu chiến ›"), unlocked and stars == 0, GREEN if stars == 0 else BLUE, 48.0)
			b.custom_minimum_size.x = 156.0
			b.disabled = not unlocked
			b.pressed.connect(func(): hub.trigger_action("expedition", idx))
			row.add_child(b)
	else:
		var best_surv := 0
		for v in Meta.survival_best.values():
			best_surv = maxi(best_surv, int(v))
		var r1 := _row_card(body, GOLD)
		var c1 := VBoxContainer.new()
		c1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c1.add_theme_constant_override("separation", 4)
		r1.add_child(c1)
		c1.add_child(make_label("Bảo Vệ Khóa Luận · Arcade (5 Trận + Boss Hội Đồng)", 18, GOLD))
		c1.add_child(make_label("Vượt 4 trường + Boss 1400 HP để mở Lễ Phục Hoàng Kim. Đã qua: %d/6 trường." % Meta.arcade_ranks.size(), 14, MUTED, true))
		var b1 := make_btn("Leo Tháp ngay ›", true, GOLD, 52.0)
		b1.custom_minimum_size.x = 175.0
		b1.pressed.connect(func(): hub.trigger_action("arcade"))
		r1.add_child(b1)

		var r2 := _row_card(body, PURPLE)
		var c2 := VBoxContainer.new()
		c2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c2.add_theme_constant_override("separation", 4)
		r2.add_child(c2)
		c2.add_child(make_label("Chạy Deadline Xuyên Đêm · Sinh Tồn Roguelite", 18, PURPLE))
		c2.add_child(make_label("1 thanh máu leo ải vô tận · Chọn 1/3 Thẻ nâng cấp sau mỗi thắng lợi · Kỷ lục: %d ải." % best_surv, 14, MUTED, true))
		var b2 := make_btn("Chạy Deadline ›", true, PURPLE, 52.0)
		b2.custom_minimum_size.x = 175.0
		b2.pressed.connect(func(): hub.trigger_action("survival"))
		r2.add_child(b2)


# 3. HỒ ĐÁ · CÂU CÁ (MINIGAME) & TREO MÁY AFK (KHÔNG PHẢI ĐÁNH NHAU!)
static func _modal_hoda(hub, tab := 0) -> void:
	var p := HubState.hoda_pending()
	var m := create_modal_shell(hub, "HỒ ĐÁ LÀNG ĐẠI HỌC · THƯ GIÃN & CÂU CÁ", "Khu vực giải trí không chiến đấu — Câu cá nhận Ngọc & thu hoạch AFK mỗi ngày!", hub.close_modal, 740.0, 470.0)
	_add_tabs(m.tabs, ["◈ Câu Cá Hồ Đá (%d/3 lượt)" % HubState.fishing_left, "★ Treo Máy AFK (+%d Xu)" % int(p.coins)], tab, func(i): open_landmark(hub, "hoda", i))
	var body: VBoxContainer = m.body

	if tab == 0:
		var info := make_label("Chạm nút GIẬT CẦN khi chấm sáng chạy vào vùng VÀNG (Rùa Thần +28 Ngọc) hoặc XANH (Cá Chép +280 Xu)!", 15, TEXT, true)
		body.add_child(info)

		var bar_panel := PanelContainer.new()
		bar_panel.add_theme_stylebox_override("panel", style_box(Color("0a2335"), GREEN, 2, 14, 14.0, 14.0))
		body.add_child(bar_panel)

		var bar_ctrl := Control.new()
		bar_ctrl.custom_minimum_size = Vector2(560.0, 62.0)
		bar_panel.add_child(bar_ctrl)

		var state := {"pos": 0.15, "dir": 1.0, "active": HubState.fishing_left > 0}
		bar_ctrl.draw.connect(func():
			var w := bar_ctrl.size.x
			var h := bar_ctrl.size.y
			bar_ctrl.draw_rect(Rect2(0, 14, w, h - 28), Color("0e3652"), true)
			# Green good zone: 0.30..0.70
			bar_ctrl.draw_rect(Rect2(w * 0.30, 14, w * 0.40, h - 28), Color("28a86b"), true)
			# Gold bullseye zone: 0.45..0.55
			bar_ctrl.draw_rect(Rect2(w * 0.45, 10, w * 0.10, h - 20), Color("ffd452"), true)
			# Moving bobber cursor
			var cx := float(state.pos) * w
			bar_ctrl.draw_rect(Rect2(cx - 5.0, 4.0, 10.0, h - 8.0), Color.WHITE, true)
			bar_ctrl.draw_circle(Vector2(cx, h * 0.5), 9.0, Color("ff5c5c"))
		)

		var ticker := Node.new()
		bar_ctrl.add_child(ticker)
		# Use a lightweight Timer-like process via hub signal or process on bar_ctrl
		bar_ctrl.set_script(preload("res://scenes/hub/fishing_bar.gd"))
		bar_ctrl.bar_state = state

		var res_lbl := make_label("Còn %d / 3 lượt câu hôm nay · Vùng Vàng: Rùa Thần (+28 Ngọc) · Vùng Xanh: Cá Chép (+280 Xu)" % HubState.fishing_left, 15, GOLD, true)
		res_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(res_lbl)

		var cast_btn := make_btn("GIẬT CẦN CÂU NGAY!" if HubState.fishing_left > 0 else "Hết lượt câu hôm nay ✓", HubState.fishing_left > 0, GOLD, 56.0)
		cast_btn.disabled = HubState.fishing_left <= 0
		cast_btn.pressed.connect(func():
			var pos: float = float(state.pos)
			var q := 2 if absf(pos - 0.5) <= 0.058 else (1 if absf(pos - 0.5) <= 0.21 else 0)
			var out := HubState.resolve_fishing(q)
			if not out.ok:
				hub.show_toast(str(out.reason), RED)
				return
			hub.play_fx("parry" if q >= 2 else ("pickup" if q == 1 else "hit2"))
			hub.show_toast("%s — %s" % [out.catch, out.desc], out.color)
			hub.sync_online()
			hub.refresh_hud()
			open_landmark(hub, "hoda", 0)
		)
		body.add_child(cast_btn)
	else:
		var card := _row_card(body, GREEN)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 6)
		card.add_child(col)
		var pet_bonus := " (Vịt Vàng Hồ Đá +20%!)" if HubState.active_pet == "duck" else ""
		col.add_child(make_label("Thời gian tích lũy:  %d phút / 720 phút%s" % [int(p.minutes), pet_bonus], 18, TEXT))
		col.add_child(make_label("Phần thưởng đang chờ:  +%d Xu   ·   +%d EXP   ·   +%d Đá Rèn" % [int(p.coins), int(p.exp), int(p.stones)], 17, GOLD, true))
		var btn := make_btn("Thu hoạch thưởng Hồ Đá ngay!" if p.ready else "Chưa đủ 1 phút tích lũy...", p.ready, GREEN, 54.0)
		btn.disabled = not p.ready
		btn.pressed.connect(func():
			var res := HubState.claim_hoda()
			if not res.is_empty():
				hub.play_fx("pickup")
				hub.show_toast("Thu hoạch Hồ Đá: +%d Xu · +%d EXP!" % [int(res.coins), int(res.exp)], GREEN)
				hub.sync_online()
				hub.refresh_hud()
				open_landmark(hub, "hoda", 1)
		)
		body.add_child(btn)


# 4. XƯỞNG LAB · ĐỘ ĐỒ & PET (Gom gọn Trang bị + Túi đồ + Pet vào 2 Tab!)
static func _modal_forge(hub, tab := 0) -> void:
	var m := create_modal_shell(hub, "XƯỞNG LAB & TIỆM PHOTO · ĐỘ ĐỒ & PET", "Xu: %d  ·  Ngọc: %d  ·  Đá Cường Hóa: %d  ·  Lực chiến: %d" % [HubState.coins, HubState.gems, HubState.stones, HubState.combat_power()], hub.close_modal, 800.0, 520.0)
	_add_tabs(m.tabs, ["⚙ Cường Hóa 4 Trang Bị", "❖ Linh Vật Pet (%d/5)" % HubState.owned_pets.size()], tab, func(i): open_landmark(hub, "forge", i))
	var body: VBoxContainer = m.body

	if tab == 0:
		for slot in HubState.GEAR_SLOTS:
			var info := HubState.enhance_cost(slot.id)
			var row := _row_card(body, GOLD if int(info.level) >= 5 else Color("426596"))
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_theme_constant_override("separation", 3)
			row.add_child(col)
			col.add_child(make_label("%s  +%d   (+%d CP/cấp)" % [slot.name, int(info.level), int(slot.cp)], 18, GOLD if int(info.level) >= 5 else TEXT))
			if not info.maxed:
				col.add_child(make_label("Chi phí: %d Xu · %d Đá  |  Tỉ lệ: %d%%" % [int(info.coins), int(info.stones), int(info.rate)], 14, BLUE))
			else:
				col.add_child(make_label("Đã đạt cấp tối đa +12!", 14, GREEN))
			var b := make_btn("Max +12" if info.maxed else "Đập lên +%d" % (int(info.level) + 1), not info.maxed, GOLD, 48.0)
			b.custom_minimum_size.x = 160.0
			b.disabled = info.maxed
			b.pressed.connect(func():
				var res := HubState.try_enhance(slot.id)
				if not res.ok:
					hub.show_toast(str(res.reason), RED)
					return
				if res.success:
					hub.play_fx("parry")
					hub.show_toast("★ Thành công! %s +%d (CP: %d)" % [res.slot_name, int(res.new_level), HubState.combat_power()], GOLD)
					hub.sync_online()
				else:
					hub.play_fx("hit2")
					hub.show_toast("Đập đồ thất bại — giữ nguyên +%d!" % int(res.new_level), RED)
				hub.refresh_hud()
				open_landmark(hub, "forge", 0)
			)
			row.add_child(b)
	else:
		for p in HubState.PETS:
			var owned: bool = p.id in HubState.owned_pets
			var equipped: bool = HubState.active_pet == p.id
			var plv: int = int(HubState.pet_levels.get(p.id, 1))
			var row := _row_card(body, p.color if equipped else (Color("4a70a4") if owned else Color("2a3a54")))
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_theme_constant_override("separation", 3)
			row.add_child(col)
			var tag := " · ĐANG DÙNG" if equipped else (" · Lv.%d" % plv if owned else "")
			col.add_child(make_label("[%s] %s%s" % [p.rarity, p.name, tag], 17, p.color))
			col.add_child(make_label("%s  (+%d CP)" % [p.bonus, int(p.cp) + (plv - 1) * 38], 14, MUTED, true))
			var btns := HBoxContainer.new()
			btns.add_theme_constant_override("separation", 8)
			row.add_child(btns)
			if owned:
				var up_cost := 240 + plv * 180
				var up := make_btn("Tăng cấp (%d Xu)" % up_cost if plv < 10 else "Max", false, GOLD, 44.0)
				up.disabled = plv >= 10
				up.pressed.connect(func():
					var r := HubState.upgrade_pet(p.id)
					if not r.ok:
						hub.show_toast(str(r.reason), RED)
					else:
						hub.play_fx("pickup")
						hub.show_toast("%s lên Cấp %d!" % [p.name, int(r.level)], GOLD)
						hub.sync_online()
						hub.refresh_hud()
						open_landmark(hub, "forge", 1)
				)
				btns.add_child(up)
				var eq := make_btn("Đang dùng" if equipped else "Trang bị", not equipped, GREEN, 44.0)
				eq.disabled = equipped
				eq.pressed.connect(func():
					HubState.unlock_or_equip_pet(p.id)
					hub.refresh_hud()
					open_landmark(hub, "forge", 1)
				)
				btns.add_child(eq)
			else:
				var parts: Array[String] = []
				if int(p.cost_coins) > 0:
					parts.append("%d Xu" % int(p.cost_coins))
				if int(p.cost_gems) > 0:
					parts.append("%d Ngọc" % int(p.cost_gems))
				var buy := make_btn("Mua · " + " + ".join(parts), true, p.color, 44.0)
				buy.pressed.connect(func():
					var r := HubState.unlock_or_equip_pet(p.id)
					if not r.ok:
						hub.show_toast(str(r.reason), RED)
					else:
						hub.play_fx("parry")
						hub.show_toast("★ Chiêu mộ thành công %s!" % p.name, p.color)
						hub.sync_online()
						hub.refresh_hud()
						open_landmark(hub, "forge", 1)
				)
				btns.add_child(buy)


# 5. CHỢ ĐÊM · QUAY RƯƠNG MAY MẮN & SĂN DEAL (KHÔNG PHẢI ĐÁNH NHAU!)
static func _modal_market(hub, tab := 0) -> void:
	var m := create_modal_shell(hub, "CHỢ ĐÊM LÀNG ĐẠI HỌC · RƯƠNG QUÀ & DEAL NGÀY", "Xu Căn Tin: %d   ·   Ngọc Học Bổng: %d   ·   Đá Cường Hóa: %d" % [HubState.coins, HubState.gems, HubState.stones], hub.close_modal, 780.0, 500.0)
	_add_tabs(m.tabs, ["✦ Quay Rương May Mắn", "★ Săn Deal Hôm Nay"], tab, func(i): open_landmark(hub, "market", i))
	var body: VBoxContainer = m.body

	if tab == 0:
		var c1 := _row_card(body, GOLD)
		var i1 := VBoxContainer.new()
		i1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		i1.add_theme_constant_override("separation", 4)
		c1.add_child(i1)
		i1.add_child(make_label("Rương Sinh Viên · Quay Thử Vận May", 19, GOLD))
		i1.add_child(make_label("Trúng ngẫu nhiên: +32 Ngọc Học Bổng, 6 Đá Cường Hóa, +140 EXP hoặc +520 Xu Lì Xì!", 14, MUTED, true))
		var b1 := make_btn("Mở · 280 Xu", true, GOLD, 54.0)
		b1.custom_minimum_size.x = 170.0
		b1.pressed.connect(func():
			var r := HubState.open_chest(0)
			if not r.ok:
				hub.show_toast(str(r.reason), RED)
			else:
				hub.play_fx("pickup")
				hub.show_toast(str(r.prize), r.color)
				hub.sync_online()
				hub.refresh_hud()
				open_landmark(hub, "market", 0)
		)
		c1.add_child(b1)

		var c2 := _row_card(body, BLUE)
		var i2 := VBoxContainer.new()
		i2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		i2.add_theme_constant_override("separation", 4)
		c2.add_child(i2)
		i2.add_child(make_label("Rương Học Bổng VIP · Quà Cực Hiếm", 19, BLUE))
		i2.add_child(make_label("Cơ hội nổ LỄ PHỤC HOÀNG KIM, Jackpot +70 Ngọc + 10 Đá, hoặc 16 Đá Cường Hóa!", 14, MUTED, true))
		var b2 := make_btn("Mở · 45 Ngọc", true, BLUE, 54.0)
		b2.custom_minimum_size.x = 170.0
		b2.pressed.connect(func():
			var r := HubState.open_chest(1)
			if not r.ok:
				hub.show_toast(str(r.reason), RED)
			else:
				hub.play_fx("parry")
				hub.show_toast(str(r.prize), r.color)
				hub.sync_online()
				hub.refresh_hud()
				open_landmark(hub, "market", 0)
		)
		c2.add_child(b2)
	else:
		for it in HubState.MARKET_ITEMS:
			var bought := bool(HubState.market_bought.get(it.id, false))
			var row := _row_card(body, Color("2d4261") if bought else GOLD)
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_theme_constant_override("separation", 3)
			row.add_child(col)
			col.add_child(make_label(it.name, 17, MUTED if bought else TEXT))
			col.add_child(make_label(it.desc, 14, MUTED, true))
			var price_txt := ("%d Xu" % int(it.price_coins)) if int(it.price_coins) > 0 else ("%d Ngọc" % int(it.price_gems))
			var b := make_btn("Đã mua" if bought else "Mua · " + price_txt, not bought, GOLD if int(it.price_coins) > 0 else BLUE, 46.0)
			b.custom_minimum_size.x = 156.0
			b.disabled = bought
			b.pressed.connect(func():
				var res := HubState.buy_market_item(it.id)
				if not res.ok:
					hub.show_toast(str(res.reason), RED)
					return
				hub.play_fx("pickup")
				hub.show_toast("Đã mua [%s] thành công!" % it.name, GREEN)
				hub.sync_online()
				hub.refresh_hud()
				open_landmark(hub, "market", 1)
			)
			row.add_child(b)


# 6. GA METRO · MỜI BẠN ONLINE & CHIA SẺ WEB
static func _modal_metro_invite(hub) -> void:
	var live_txt := ("● Máy chủ Online đang hoạt động (%d người trực tuyến)" % HubState.online_count) if HubState.online_connected else "● Kết nối Máy chủ Cloudflare v10 (Chơi chéo Android & Web)"
	var m := create_modal_shell(hub, "GA METRO SỐ 13 · MỜI BẠN ONLINE & LINK WEB", live_txt, hub.close_modal, 760.0, 440.0)
	var body: VBoxContainer = m.body

	var r1 := _row_card(body, GREEN)
	var c1 := VBoxContainer.new()
	c1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c1.add_theme_constant_override("separation", 4)
	r1.add_child(c1)
	c1.add_child(make_label("Tạo Phòng 1v1 & Gửi Link Chơi Ngay", 19, GREEN))
	c1.add_child(make_label("Tạo mã phòng 6 số gửi qua Zalo / Messenger — bạn bè bấm link Web hoặc mở APK vào đấu ngay!", 14, MUTED, true))
	var b1 := make_btn("Tạo / Nhập Phòng ›", true, GREEN, 52.0)
	b1.custom_minimum_size.x = 185.0
	b1.pressed.connect(func(): hub.trigger_action("online_direct"))
	r1.add_child(b1)

	var r2 := _row_card(body, BLUE)
	var c2 := VBoxContainer.new()
	c2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c2.add_theme_constant_override("separation", 4)
	r2.add_child(c2)
	c2.add_child(make_label("Ghép Trận Nhanh Online (Cross-Platform)", 19, BLUE))
	c2.add_child(make_label("Đấu trực tiếp giữa điện thoại Android và trình duyệt Web trên cùng server.", 14, MUTED, true))
	var b2 := make_btn("Ghép Nhanh ›", true, BLUE, 52.0)
	b2.custom_minimum_size.x = 185.0
	b2.pressed.connect(func(): hub.trigger_action("quick_online"))
	r2.add_child(b2)

	var r3 := _row_card(body, GOLD)
	var c3 := VBoxContainer.new()
	c3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c3.add_theme_constant_override("separation", 4)
	r3.add_child(c3)
	c3.add_child(make_label("Chia Sẻ Game Cho Bạn Bè", 18, GOLD))
	var share_url: String = str(hub.get_share_url())
	c3.add_child(make_label("Link chơi trực tiếp trên trình duyệt: " + share_url, 14, MUTED, true))
	var b3 := make_btn("Sao Chép Link", false, GOLD, 48.0)
	b3.custom_minimum_size.x = 165.0
	b3.pressed.connect(func():
		DisplayServer.clipboard_set(share_url)
		hub.play_fx("pickup")
		hub.show_toast("Đã sao chép Link Web — dán gửi Zalo/Messenger ngay!", GOLD)
	)
	r3.add_child(b3)


# 7. KTX KHU B · CLB & ĐẠI CHIẾN 6 TRƯỜNG ONLINE
static func _modal_guild(hub) -> void:
	var my_school: Dictionary = Roster.FIGHTERS[HubState.club_school]
	var m := create_modal_shell(hub, "KTX KHU B · HỘI SINH VIÊN & ĐẠI CHIẾN 6 TRƯỜNG", "Trường đại diện: %s  ·  Điểm trường được đồng bộ Online toàn server!" % my_school.school, hub.close_modal, 780.0, 505.0)
	var body: VBoxContainer = m.body

	var top_row := _row_card(body, GOLD)
	var tc := VBoxContainer.new()
	tc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tc.add_theme_constant_override("separation", 4)
	top_row.add_child(tc)
	tc.add_child(make_label("CLB Đại Diện: %s (%s)" % [my_school.school, my_school.name], 18, GOLD))
	tc.add_child(make_label("Điểm danh ngày: +350 Xu · +15 Ngọc · +30 EXP · +45 điểm trường Online!", 14, MUTED, true))
	var act_col := HBoxContainer.new()
	act_col.add_theme_constant_override("separation", 8)
	top_row.add_child(act_col)
	var sw := make_btn("Đổi trường", false, BLUE, 46.0)
	sw.pressed.connect(func():
		HubState.club_school = (HubState.club_school + 1) % Roster.FIGHTERS.size()
		HubState.save_state()
		hub.sync_online()
		hub.refresh_hud()
		open_landmark(hub, "guild")
	)
	act_col.add_child(sw)
	var ci := make_btn("Điểm danh" if HubState.can_club_checkin() else "Đã điểm danh ✓", HubState.can_club_checkin(), GREEN, 46.0)
	ci.disabled = not HubState.can_club_checkin()
	ci.pressed.connect(func():
		var res := HubState.do_club_checkin()
		if res.ok:
			hub.play_fx("pickup")
			hub.push_school_score(Roster.FIGHTERS[HubState.club_school].id, 45)
			hub.show_toast("Điểm danh CLB: +350 Xu · +15 Ngọc · +45 điểm trường!", GREEN)
			hub.refresh_hud()
			open_landmark(hub, "guild")
	)
	act_col.add_child(ci)

	body.add_child(make_label("BXH ĐẠI CHIẾN 6 TRƯỜNG (100% ĐIỂM NGƯỜI CHƠI THẬT)", 15, BLUE))
	var standings := []
	for f in Roster.FIGHTERS:
		standings.append({"school": f.school, "id": f.id, "color": f.color, "score": int(HubState.school_scores.get(f.id, 0))})
	standings.sort_custom(func(a, b): return int(a.score) > int(b.score))
	for i in standings.size():
		var s: Dictionary = standings[i]
		var r := _row_card(body, GOLD if i == 0 and int(s.score) > 0 else (s.color if s.id == my_school.id else Color("2b4368")))
		r.add_child(make_label("#%d" % (i + 1), 18, GOLD if i == 0 and int(s.score) > 0 else TEXT))
		var nm := make_label("%s%s" % [s.school, "  (Trường của bạn)" if s.id == my_school.id else ""], 17, s.color)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(nm)
		r.add_child(make_label("%d điểm" % int(s.score), 17, GOLD if i == 0 and int(s.score) > 0 else TEXT))


# 8. BẢNG VÀNG THỦ KHOA ONLINE (Thư Viện Trung Tâm — 100% NGƯỜI CHƠI THẬT)
static func _modal_hall(hub) -> void:
	var ping_str := (" · %dms" % HubState.lobby_ping_ms) if HubState.lobby_ping_ms > 0 else ""
	var live_note := "Trực tuyến (%d Online%s)" % [HubState.online_count, ping_str] if HubState.online_connected else "Đang kết nối máy chủ Online…"
	var m := create_modal_shell(hub, "BẢNG VÀNG ONLINE THẬT · THƯ VIỆN TRUNG TÂM", "%s  ·  Thành tích bạn: %d thắng / %d trận" % [live_note, HubState.total_wins, HubState.total_matches], hub.close_modal, 760.0, 500.0)
	var body: VBoxContainer = m.body
	var rows := HubState.leaderboard_rows()
	for i in rows.size():
		var rdata: Dictionary = rows[i]
		var is_me := bool(rdata.self)
		var row := _row_card(body, GOLD if is_me else (GREEN if bool(rdata.get("live", false)) else Color("2b4368")))
		var rank_col := GOLD if i == 0 else (Color("d7e4f5") if i == 1 else (Color("f0ad75") if i == 2 else MUTED))
		var rk := make_label("TOP %d" % (i + 1), 16, rank_col)
		rk.custom_minimum_size.x = 72.0
		row.add_child(rk)
		var wins_n := int(rdata.get("wins", 0))
		var nm := make_label("%s  [%s · Lv.%d · %d thắng]" % [rdata.name, rdata.school, int(rdata.lv), wins_n], 16, GOLD if is_me else TEXT)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nm)
		row.add_child(make_label("CP %d" % int(rdata.cp), 17, GREEN if is_me else BLUE))
	if rows.size() <= 1:
		body.add_child(make_label("Bảng Vàng chỉ ghi nhận người chơi Online thật (không có tài khoản ảo). Rủ bạn bè cùng vào chơi để đua Top!", 14, MUTED, true))


static func _modal_mail(hub) -> void:
	var m := create_modal_shell(hub, "HỘP THƯ SINH VIÊN", "Nhận Túi Tân Thủ, quà cập nhật và phần thưởng sự kiện", hub.close_modal, 740.0, 460.0)
	var body: VBoxContainer = m.body
	for mail in HubState.mails:
		var claimed := bool(mail.get("claimed", false))
		var row := _row_card(body, Color("293a54") if claimed else GOLD)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 4)
		row.add_child(col)
		col.add_child(make_label("%s  (%s)" % [str(mail.get("title", "")), str(mail.get("sender", ""))], 18, MUTED if claimed else GOLD))
		col.add_child(make_label(str(mail.get("body", "")), 14, MUTED, true))
		col.add_child(make_label("Quà: +%d Xu · +%d Ngọc · +%d Đá · +%d EXP" % [int(mail.get("coins", 0)), int(mail.get("gems", 0)), int(mail.get("stones", 0)), int(mail.get("exp", 0))], 14, GREEN if not claimed else MUTED))
		var b := make_btn("Đã nhận ✓" if claimed else "Nhận quà", not claimed, GOLD, 48.0)
		b.custom_minimum_size.x = 136.0
		b.disabled = claimed
		var mid := str(mail.get("id", ""))
		b.pressed.connect(func():
			var res := HubState.claim_mail(mid)
			if not res.is_empty():
				hub.play_fx("pickup")
				hub.show_toast("Đã nhận [%s]!" % str(res.get("title", "")), GOLD)
				hub.sync_online()
				hub.refresh_hud()
				open_landmark(hub, "mail")
		)
		row.add_child(b)


static func _modal_quests(hub) -> void:
	var m := create_modal_shell(hub, "NHIỆM VỤ HÀNG NGÀY", "Hoàn thành mục tiêu mỗi ngày nhận Xu, Ngọc & EXP tăng Cấp nhanh", hub.close_modal, 780.0, 505.0)
	var body: VBoxContainer = m.body
	for q in HubState.DAILY_QUESTS:
		var prog := mini(int(q.goal), int(HubState.quest_progress.get(q.id, 0)))
		var done := prog >= int(q.goal)
		var claimed := bool(HubState.quest_claimed.get(q.id, false))
		var row := _row_card(body, GREEN if (done and not claimed) else Color("30496e"))
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 3)
		row.add_child(col)
		col.add_child(make_label("%s   (%d/%d)" % [q.title, prog, int(q.goal)], 18, MUTED if claimed else (GREEN if done else TEXT)))
		col.add_child(make_label("%s  ·  +%d Xu, +%d Ngọc, +%d EXP" % [q.desc, int(q.coins), int(q.gems), int(q.exp)], 14, MUTED, true))
		var b := make_btn("Đã nhận ✓" if claimed else ("Nhận quà" if done else "Chưa xong"), done and not claimed, GREEN, 46.0)
		b.custom_minimum_size.x = 142.0
		b.disabled = claimed or not done
		b.pressed.connect(func():
			var res := HubState.claim_quest(q.id)
			if not res.is_empty():
				hub.play_fx("pickup")
				hub.show_toast("Nhận thưởng: +%d Xu · +%d Ngọc!" % [int(q.coins), int(q.gems)], GREEN)
				hub.sync_online()
				hub.refresh_hud()
				open_landmark(hub, "quests")
		)
		row.add_child(b)


static func _modal_profile(hub) -> void:
	var f: Dictionary = Roster.FIGHTERS[hub.selected_school]
	var m := create_modal_shell(hub, "THẺ SINH VIÊN ONLINE", "%s  ·  Cấp %d  ·  Lực chiến %d  ·  %s" % [HubState.academic_title(), HubState.level, HubState.combat_power(), f.school], hub.close_modal, 700.0, 420.0)
	var body: VBoxContainer = m.body
	var row := _row_card(body, BLUE)
	var ptex := ArtPack.portrait(f.id)
	if ptex != null:
		var tr := TextureRect.new()
		tr.texture = ptex
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(92, 102)
		row.add_child(tr)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	row.add_child(col)
	col.add_child(make_label("Đổi tên hiển thị Online (Chat Thế Giới & Bảng Vàng):", 15, MUTED))
	var edit_row := HBoxContainer.new()
	edit_row.add_theme_constant_override("separation", 8)
	col.add_child(edit_row)
	var name_in := LineEdit.new()
	name_in.text = HubState.player_name
	name_in.max_length = 20
	name_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_in.custom_minimum_size.y = 46.0
	name_in.add_theme_font_size_override("font_size", 17)
	name_in.add_theme_stylebox_override("normal", style_box(Color("0e1c33"), BLUE, 1, 10, 12.0, 6.0))
	edit_row.add_child(name_in)
	var save_b := make_btn("Lưu tên", true, GOLD, 46.0)
	save_b.pressed.connect(func():
		var cleaned := name_in.text.strip_edges()
		if not cleaned.is_empty():
			HubState.player_name = cleaned
			HubState.save_state()
			hub.sync_online()
			hub.refresh_hud()
			hub.show_toast("Đã đổi tên Online thành [%s]!" % cleaned, GREEN)
	)
	edit_row.add_child(save_b)
	col.add_child(make_label("EXP: %d / %d  ·  Thắng: %d/%d trận  ·  Sao Viễn Chinh: %d/18★" % [HubState.exp, HubState.exp_needed(), HubState.total_wins, HubState.total_matches, HubState.total_expedition_stars()], 14, GOLD))
	var ch := make_btn("Đổi Trường Đại Học & Xem Mô Hình 3D ›", true, BLUE, 50.0)
	ch.pressed.connect(func(): hub.trigger_action("roster"))
	body.add_child(ch)
