extends RefCounted

const HubState = preload("res://data/hub_state.gd")
const Modals = preload("res://scenes/hub/hub_modals.gd")

const GOLD := Color("ffd97d")
const BLUE := Color("76d4ff")
const GREEN := Color("62e8a4")
const RED := Color("ff7a70")
const TEXT := Color("f5f9ff")
const MUTED := Color("b4cae6")

const REQUIRED_COURSES := [
	"Giải Tích 1 (MT1003)",
	"Vật Lý Đại Cương (PH1003)",
	"Kỹ Thuật Lập Trình (CO1027)",
	"Đại Số Tuyến Tính (MT1007)",
	"Cấu Trúc Dữ Liệu (CO2003)",
]
const TRAP_COURSES := [
	"Lớp Hết Slot (0/80)",
	"Trùng Lịch Thí Nghiệm",
	"Nhóm Đã Khóa Cổng",
	"Môn Chưa Mở Đăng Ký",
]


static func open_zone(campus, zone_id: String) -> void:
	campus.close_modal()
	match zone_id:
		"bkb1":
			_modal_dkhp(campus)
		"cafe":
			_modal_cafeteria(campus)
		"bkb23":
			_modal_lab_circuit(campus)
		"bkb6":
			_modal_bkb6(campus)
		"gym":
			_modal_gym(campus)
		"directory":
			_modal_directory(campus)


static func _make_shell(campus, title_txt: String, sub_txt: String, w := 760.0, h := 480.0) -> Dictionary:
	return Modals.create_modal_shell(campus, title_txt, sub_txt, campus.close_modal, w, h)


# 1. TÒA BK.B1 — Minigame Săn Tín Chỉ 00:00 (15 giây chọn 5 môn bắt buộc!)
static func _modal_dkhp(campus) -> void:
	var m := _make_shell(campus, "TÒA BK.B1 · SĂN TÍN CHỈ 00:00 (HCMUT)", "Còn %d / 2 lượt hôm nay · Bấm chọn đúng 5 môn Bắt Buộc thật nhanh, tránh ô bẫy!" % HubState.dkhp_left, 780.0, 500.0)
	var body: VBoxContainer = m.body

	if HubState.dkhp_left <= 0:
		body.add_child(Modals.make_label("Bạn đã hoàn tất đăng ký học phần hôm nay! Hãy quay lại BK.B1 vào ngày mai.", 17, GOLD, true))
		return

	var status_lbl := Modals.make_label("Đã chốt: 0 / 5 môn  ·  Lỗi: 0  ·  Thời gian: 15.0s", 17, BLUE)
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(status_lbl)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	body.add_child(grid)

	var entries: Array[Dictionary] = []
	for c in REQUIRED_COURSES:
		entries.append({"name": c, "good": true})
	for t in TRAP_COURSES:
		entries.append({"name": t, "good": false})
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in range(entries.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp := entries[i]
		entries[i] = entries[j]
		entries[j] = tmp

	var st := {"hits": 0, "mistakes": 0, "time": 15.0, "done": false}
	var finish := func():
		if st.done:
			return
		st.done = true
		var res := HubState.resolve_dkhp(int(st.hits), int(st.mistakes))
		if res.ok:
			campus.play_fx("parry" if res.perfect else "pickup")
			campus.show_toast("%s · %s" % [res.title, res.desc], GOLD if res.perfect else GREEN)
			campus.sync_online()
			campus.refresh_hud()
		campus.close_modal()

	var timer := Timer.new()
	timer.wait_time = 0.1
	timer.autostart = true
	timer.timeout.connect(func():
		if st.done:
			timer.stop()
			return
		st.time = maxf(0.0, float(st.time) - 0.1)
		status_lbl.text = "Đã chốt: %d / 5 môn  ·  Lỗi: %d  ·  Còn lại: %.1fs" % [int(st.hits), int(st.mistakes), float(st.time)]
		if float(st.time) <= 0.0:
			timer.stop()
			finish.call()
	)
	m.overlay.add_child(timer)

	for item in entries:
		var is_good: bool = bool(item.good)
		var b := Modals.make_btn(str(item.name), false, BLUE, 64.0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(func():
			if st.done or b.disabled:
				return
			b.disabled = true
			if is_good:
				st.hits = int(st.hits) + 1
				b.text = "✓ " + str(item.name)
				b.add_theme_stylebox_override("disabled", Modals.style_box(Color("154d38"), GREEN, 2, 11, 10.0, 6.0))
				campus.play_fx("pickup")
				if int(st.hits) >= 5:
					timer.stop()
					finish.call()
			else:
				st.mistakes = int(st.mistakes) + 1
				b.text = "✕ " + str(item.name)
				b.add_theme_stylebox_override("disabled", Modals.style_box(Color("521a20"), RED, 2, 11, 10.0, 6.0))
				campus.play_fx("hit2")
			status_lbl.text = "Đã chốt: %d / 5 môn  ·  Lỗi: %d  ·  Còn lại: %.1fs" % [int(st.hits), int(st.mistakes), float(st.time)]
		)
		grid.add_child(b)


# 2. CAFETERIA BK.B1 — Đồ ăn sinh viên & Buff chiến đấu
static func _modal_cafeteria(campus) -> void:
	var buff_txt := "Chưa có buff (Mua đồ ăn bên dưới để tăng sức mạnh cho 3 trận kế tiếp!)"
	if HubState.cafe_buff_matches > 0:
		var bname := "Cơm Sườn BK (+25% Nộ đầu trận)" if HubState.cafe_buff_id == "rage" else "Cà Phê Sữa Đá (+35% Xu thưởng)"
		buff_txt = "Buff đang bật: %s · còn %d trận" % [bname, HubState.cafe_buff_matches]
	var m := _make_shell(campus, "CAFETERIA BK.B1 · TIẾP SỨC SINH VIÊN", "Xu Căn Tin: %d  ·  %s" % [HubState.coins, buff_txt], 760.0, 450.0)
	var body: VBoxContainer = m.body

	var menu := [
		["com_suon", "Cơm Sườn Bách Khoa Đặc Biệt", "Bắt đầu 3 trận đấu kế tiếp với +25% Nộ sẵn sàng (+20 EXP).", "Mua · 180 Xu", GOLD],
		["cafe_sua", "Cà Phê Sữa Đá Thức Đêm", "Tăng +35% Xu Căn Tin nhận được trong 3 trận đấu kế tiếp (+20 EXP).", "Mua · 200 Xu", BLUE],
		["tra_dao", "Trà Đào Dĩ An Giải Nhiệt", "Hồi ngay +2 lượt Câu Cá Hồ Đá để đi săn Rùa Thần (+15 EXP).", "Mua · 150 Xu", GREEN],
	]
	for it in menu:
		var row := Modals._row_card(body, it[4])
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 3)
		row.add_child(col)
		col.add_child(Modals.make_label(it[1], 18, it[4]))
		col.add_child(Modals.make_label(it[2], 14, MUTED, true))
		var btn := Modals.make_btn(it[3], true, it[4], 50.0)
		btn.custom_minimum_size.x = 160.0
		var iid: String = it[0]
		btn.pressed.connect(func():
			var r := HubState.buy_cafeteria(iid)
			if not r.ok:
				campus.show_toast(str(r.reason), RED)
				return
			campus.play_fx("pickup")
			campus.show_toast(str(r.msg), it[4])
			campus.sync_online()
			campus.refresh_hud()
			open_zone(campus, "cafe")
		)
		row.add_child(btn)


# 3. TÒA BK.B2 & BK.B3 — Minigame Nối Mạch Phòng Lab 25s (3x3 interactive rotating circuit!)
static func _modal_lab_circuit(campus) -> void:
	var m := _make_shell(campus, "PHÒNG LAB BK.B2 / BK.B3 · NỐI MẠCH ĐIỆN 25s", "Còn %d / 3 lượt hôm nay · Chạm từng ô để xoay 90°, nối nguồn TRÁI → PHẢI nhận +5 Đá Cường Hóa!" % HubState.lab_left, 740.0, 505.0)
	var body: VBoxContainer = m.body

	if HubState.lab_left <= 0:
		body.add_child(Modals.make_label("Phòng thí nghiệm BK.B2/B3 đã hết lượt hôm nay! Hẹn gặp lại vào ngày mai.", 17, GOLD, true))
		return

	var info_lbl := Modals.make_label("NGUỒN ĐIỆN (Ô Giữa Trái)  ───▶  ĐỘNG CƠ (Ô Giữa Phải)   |   Còn: 25.0s", 16, BLUE)
	info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(info_lbl)

	# Tile types: 0 = Straight (L-R at rot 0), 1 = Corner (U-R at rot 0), 2 = T-junction (L-U-R at rot 0)
	# Guaranteed solvable 3x3 layout (row 1 col 0 -> row 1 col 2) with scrambled initial rotations!
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var kinds: Array[int] = [1, 0, 1, 2, 2, 2, 1, 0, 1]
	var rots: Array[int] = []
	for i in 9:
		rots.append((rng.randi() % 3) + 1)
	# Ensure not already solved on spawn
	rots[3] = 1
	rots[4] = 3
	rots[5] = 1

	var tile_ports := func(kind: int, rot: int) -> int:
		# Bitmask: 1=Up, 2=Right, 4=Down, 8=Left
		var base := 10 if kind == 0 else (3 if kind == 1 else 11)
		var mask := base
		for _r in (rot % 4):
			var nxt := 0
			if mask & 1: nxt |= 2
			if mask & 2: nxt |= 4
			if mask & 4: nxt |= 8
			if mask & 8: nxt |= 1
			mask = nxt
		return mask

	var tile_glyph := func(kind: int, rot: int) -> String:
		var r := rot % 4
		if kind == 0:
			return "━━━" if (r % 2 == 0) else "┃"
		elif kind == 1:
			return ["┗━", "┏━", "━┓", "━┛"][r]
		return ["┻", "┣", "┳", "┫"][r]

	var center := CenterContainer.new()
	body.add_child(center)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	center.add_child(grid)

	var st := {"time": 25.0, "done": false}
	var btns: Array[Button] = []

	var check_circuit := func() -> bool:
		var visited: Array[bool] = [false, false, false, false, false, false, false, false, false]
		var q: Array[int] = []
		if tile_ports.call(kinds[3], rots[3]) & 8:
			visited[3] = true
			q.append(3)
		while not q.is_empty():
			var cur: int = q.pop_front()
			var p: int = tile_ports.call(kinds[cur], rots[cur])
			var r := cur / 3
			var c := cur % 3
			var nbrs := [[r - 1, c, 1, 4], [r, c + 1, 2, 8], [r + 1, c, 4, 1], [r, c - 1, 8, 2]]
			for nb in nbrs:
				var nr: int = nb[0]
				var nc: int = nb[1]
				if nr >= 0 and nr < 3 and nc >= 0 and nc < 3 and (p & int(nb[2])):
					var ni := nr * 3 + nc
					if not visited[ni] and (tile_ports.call(kinds[ni], rots[ni]) & int(nb[3])):
						visited[ni] = true
						q.append(ni)
		for i in 9:
			var g: String = tile_glyph.call(kinds[i], rots[i])
			var prefix := "IN " if i == 3 else ("OUT " if i == 5 else "")
			btns[i].text = prefix + g
			var lit := visited[i]
			btns[i].add_theme_color_override("font_color", Color("09162c") if lit else TEXT)
			btns[i].add_theme_stylebox_override("normal", Modals.style_box(GREEN if lit else Color("142848"), GOLD if i in [3, 5] else (GREEN if lit else BLUE), 2, 12, 6.0, 6.0))
			btns[i].add_theme_stylebox_override("hover", Modals.style_box(GREEN.lightened(0.1) if lit else Color("1e3c6b"), Color.WHITE, 2, 12, 6.0, 6.0))
		return visited[5] and bool(tile_ports.call(kinds[5], rots[5]) & 2)

	var timer := Timer.new()
	timer.wait_time = 0.1
	timer.autostart = true
	timer.timeout.connect(func():
		if st.done:
			timer.stop()
			return
		st.time = maxf(0.0, float(st.time) - 0.1)
		info_lbl.text = "NGUỒN ĐIỆN (IN Trái)  ───▶  ĐỘNG CƠ (OUT Phải)   |   Còn: %.1fs" % float(st.time)
		if float(st.time) <= 0.0:
			st.done = true
			timer.stop()
			var r := HubState.resolve_lab_circuit(false)
			if r.ok:
				campus.show_toast("%s · %s" % [r.title, r.desc], RED)
				campus.refresh_hud()
			campus.close_modal()
	)
	m.overlay.add_child(timer)

	for i in 9:
		var b := Button.new()
		b.custom_minimum_size = Vector2(108.0, 74.0)
		b.add_theme_font_size_override("font_size", 22)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var idx: int = i
		b.pressed.connect(func():
			if st.done:
				return
			rots[idx] = (rots[idx] + 1) % 4
			campus.play_fx("tag")
			if check_circuit.call():
				st.done = true
				timer.stop()
				var res := HubState.resolve_lab_circuit(true)
				if res.ok:
					campus.play_fx("parry")
					campus.show_toast("%s · %s" % [res.title, res.desc], GOLD)
					campus.sync_online()
					campus.refresh_hud()
				campus.close_modal()
		)
		grid.add_child(b)
		btns.append(b)
	check_circuit.call()


# 4. TÒA BK.B6 (H6) — Sân Đấu 3D Mới #1: Quảng Trường BK.B6
static func _modal_bkb6(campus) -> void:
	var m := _make_shell(campus, "TÒA BK.B6 (H6) · QUẢNG TRƯỜNG ĐẤU 3D MỚI", "Đấu trường ngoài trời ngay trước tòa nhà mái xanh biểu tượng của Bách Khoa Dĩ An!", 740.0, 410.0)
	var body: VBoxContainer = m.body
	var entries := [
		["Đấu Nhanh 1v1 · Sân Quảng Trường BK.B6", "Chiến đấu 3D ngay trước tòa BK.B6 ban ngày nắng rực!", "Vào Sân BK.B6 ›", true, BLUE, "fight_bkb6"],
		["Liên Minh 2v2 Tag · Sân BK.B6", "Gọi đồng đội hỗ trợ và đổi người ngay giữa khuôn viên Bách Khoa!", "Đấu 2v2 BK.B6 ›", true, GREEN, "tag_bkb6"],
		["Ghép Trận Online 1v1", "Tìm đối thủ người thật trên Web & Android (sân BK.B6)!", "Tìm Đối Thủ ›", false, GOLD, "online_bkb6"],
	]
	for e in entries:
		var row := Modals._row_card(body, e[4] if e[3] else Color("426596"))
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(Modals.make_label(e[0], 18, TEXT))
		col.add_child(Modals.make_label(e[1], 14, MUTED, true))
		var b := Modals.make_btn(e[2], e[3], e[4], 50.0)
		b.custom_minimum_size.x = 175.0
		var act: String = e[5]
		b.pressed.connect(func(): campus.trigger_action(act))
		row.add_child(b)


# 5. NHÀ THI ĐẤU ĐA NĂNG — Sân Đấu 3D Trong Nhà & Đấu Online 1v1
static func _modal_gym(campus) -> void:
	var m := _make_shell(campus, "NHÀ THI ĐẤU ĐA NĂNG HCMUT · SÂN GỖ 3D TRONG NHÀ", "Đấu trường thể thao trong nhà với sàn bóng rổ, bảng điểm và khán đài cổ vũ!", 740.0, 410.0)
	var body: VBoxContainer = m.body
	var entries := [
		["Ghép Trận Nhanh Online (1v1 · Nhà Thi Đấu)", "1 chạm ghép người chơi thật ngay tại sàn gỗ Nhà Thi Đấu Đa Năng!", "Ghép Nhanh ›", true, GREEN, "online_gym"],
		["Tạo Phòng 6 Số · Mời Bạn Vào Nhà Thi Đấu", "Tạo mã phòng hoặc Link Web gửi bạn bè đấu 1v1 trực tiếp!", "Mở Sảnh Phòng ›", true, BLUE, "room_gym"],
		["Đấu Tập / Đấu Máy Tại Nhà Thi Đấu", "Vào ngay sân gỗ 3D trong nhà HCMUT luyện tay & nhận thưởng!", "Vào Sân Ngay ›", false, GOLD, "fight_gym"],
	]
	for e in entries:
		var row := Modals._row_card(body, e[4] if e[3] else Color("426596"))
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(Modals.make_label(e[0], 18, TEXT))
		col.add_child(Modals.make_label(e[1], 14, MUTED, true))
		var b := Modals.make_btn(e[2], e[3], e[4], 50.0)
		b.custom_minimum_size.x = 175.0
		var act: String = e[5]
		b.pressed.connect(func(): campus.trigger_action(act))
		row.add_child(b)


# 6. BẢN ĐỒ & DỊCH CHUYỂN NHANH (Giống menu Virtual Tour HCMUT Dĩ An!)
static func _modal_directory(campus) -> void:
	var m := _make_shell(campus, "BẢN ĐỒ CƠ SỞ DĨ AN · DỊCH CHUYỂN NHANH", "Chạm bất kỳ tòa nhà nào để dịch chuyển 3D tới ngay trước cửa tòa đó!", 720.0, 480.0)
	var body: VBoxContainer = m.body
	for z in campus.ZONES:
		var row := Modals._row_card(body, z.accent)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(Modals.make_label(z.title, 18, z.accent))
		col.add_child(Modals.make_label(z.desc, 14, MUTED, true))
		var b := Modals.make_btn("Đi tới ›", false, z.accent, 46.0)
		b.custom_minimum_size.x = 128.0
		var pos: Vector3 = z.spawn
		b.pressed.connect(func():
			campus.teleport_to(pos)
			campus.close_modal()
		)
		row.add_child(b)
