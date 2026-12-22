extends Node

const Arena = preload("res://scenes/arena/arena.gd")
const ArenaScene = preload("res://scenes/arena/arena.tscn")
const Roster = preload("res://data/roster.gd")
const Settings = preload("res://data/settings.gd")
const Meta = preload("res://data/meta.gd")
const HubState = preload("res://data/hub_state.gd")
const ArtPack = preload("res://data/art_pack.gd")
const CampusHub = preload("res://scenes/hub/campus_hub.gd")
const HcmutCampus = preload("res://scenes/campus/hcmut_campus.gd")
const VsIntro = preload("res://scenes/arena/vs_intro.gd")
const TEXT := Color("f2f7ff")
const MUTED := Color("abc0dd")
const BLUE := Color("81d5ff")
const GOLD := Color("ffd97d")
const WEB_SHARE_URL := "https://afknhut2008-coder.github.io/soul-arena/"

enum Page { MENU, ROSTER, ARENA, ONLINE, SETTINGS, GUIDE, CAMPUS }
var session
var lobby
var net_label:Label
var online_status:Label
var net_url:LineEdit
var net_code:LineEdit
var net_form:VBoxContainer
var net_choice:=false
var arcade_choice:=false
var survival_choice:=false
var tag_choice:=false
var versus:=[]
var hard:=false
var bo3_enabled:=false
var chaos_enabled:=false
var bo3_scores:=Vector2i.ZERO
var stage_theme:=0
var perk_id:=0
var skin_id:=0
var trial_active:=-1
var swap_pick:=0

# Survival Roguelite ("Chạy Deadline Xuyên Đêm") state
var survival_running:=false
var survival_wave:=1
var survival_hp:=1000
var survival_max_hp:=1000
var survival_mods:Dictionary={}
var _survival_rng:=RandomNumberGenerator.new()

# 2v2 Tag-Team ("Liên Minh Nhóm Đồ Án") state
var tag_running:=false
var tag_partner:=4
var _partner_btn:Button

# Ga Metro Expedition ("Ải Viễn Chinh 6 Trường") state
var expedition_stage:=-1
var _hub: Control
var _campus: Node

# Arcade "Bảo Vệ Khóa Luận" 5-stage ladder state
var arcade_running:=false
var arcade_stage:=0
var arcade_opponents:Array[int]=[]
var arcade_total_time:=0.0
var arcade_hp_sum:=0.0
var arcade_parries:=0
var arcade_breaks:=0

var page: Page = Page.MENU
var selected := 0
var training := false
var training_mode := 0
var arena: Arena
var vs_intro: CanvasLayer
var _root: Control
var _screen: Control
var _title: Label
var _subtitle: Label
var _progress_hint: Label
var _roster_portrait: TextureRect
var _cards: Array[Button] = []
var _view := 0
var _view_buttons: Array[Button] = []


func _ready() -> void:
	if OS.has_feature("room_server") or "--rooms" in OS.get_cmdline_user_args():
		add_child(preload("res://net/headless.gd").new())
		set_process(false)
		return
	Settings.load_config()
	Meta.load_progress()
	HubState.load_state()
	session=preload("res://net/session.gd").new()
	add_child(session)
	lobby=preload("res://net/lobby.gd").new()
	add_child(lobby)
	session.waiting.connect(_waiting)
	session.paired.connect(_paired)
	session.failed.connect(_online)
	arena = ArenaScene.instantiate()
	add_child(arena)
	vs_intro = VsIntro.new()
	add_child(vs_intro)
	var overlay := CanvasLayer.new()
	add_child(overlay)
	_root = Control.new()
	_root.name = "Interface"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(_root)
	get_viewport().size_changed.connect(_fit_safe_area)
	_fit_safe_area()
	_show_menu()
	if OS.has_feature("web"):
		var room_arg = JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('room') || ''")
		if room_arg is String and room_arg.length() == 6 and room_arg.is_valid_int():
			_online()
			net_code.text = room_arg
			_request_room(false, false)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if page == Page.MENU and is_instance_valid(_hub):
			_hub.close_modal()
			get_viewport().set_input_as_handled()
		elif page == Page.CAMPUS and is_instance_valid(_campus):
			if _campus.has_open_modal():
				_campus.close_modal()
			else:
				_show_menu()
			get_viewport().set_input_as_handled()
		elif page != Page.MENU:
			_show_menu()
			get_viewport().set_input_as_handled()


func _show_menu() -> void:
	session.close()
	versus=[]
	net_choice=false
	arcade_choice=false
	survival_choice=false
	tag_choice=false
	arcade_running=false
	survival_running=false
	tag_running=false
	expedition_stage=-1
	bo3_scores=Vector2i.ZERO
	trial_active=-1
	_change_page(Page.MENU)
	arena.set_stage_theme(stage_theme)
	arena.present(Roster.FIGHTERS[selected], false)
	arena.fighter.avatar.apply_skin(_effective_skin(false))
	_hub = CampusHub.new()
	_screen.add_child(_hub)
	_hub.setup(selected, arena, lobby)
	_hub.action_requested.connect(_on_hub_action)


func _on_hub_action(action: String, payload: Variant = null) -> void:
	match action:
		"roster":
			_show_roster()
		"arcade":
			arcade_choice = true
			_show_roster()
		"survival":
			survival_choice = true
			_show_roster()
		"tag":
			tag_choice = true
			_show_roster()
		"online":
			net_choice = true
			_show_roster()
		"online_direct":
			_online()
		"quick_online":
			_online()
			net_form.visible = false
			online_status.text = "Đang tìm đối thủ Online toàn quốc…"
			session.connect_quick(selected)
		"guide":
			_show_guide()
		"settings":
			_show_settings()
		"campus_3d":
			_show_campus()
		"expedition":
			_start_expedition(int(payload))


func _show_campus() -> void:
	session.close()
	versus = []
	_change_page(Page.CAMPUS)
	arena.visible = false
	arena.set_physics_process(false)
	_campus = HcmutCampus.new()
	_screen.add_child(_campus)
	_campus.setup(selected, _effective_skin(false), arena, lobby)
	_campus.action_requested.connect(_on_campus_action)


func _on_campus_action(action: String, payload: Variant = null) -> void:
	match action:
		"hub":
			_show_menu()
		"fight_bkb6":
			stage_theme = 3
			_enter_arena(false)
		"tag_bkb6":
			stage_theme = 3
			_start_tag()
		"online_bkb6":
			stage_theme = 3
			_on_hub_action("quick_online")
		"fight_gym":
			stage_theme = 4
			_enter_arena(false)
		"online_gym":
			stage_theme = 4
			_on_hub_action("quick_online")
		"room_gym":
			stage_theme = 4
			_online()
		"host_room_code":
			stage_theme = 4
			_online()
			net_form.visible = false
			online_status.text = "Đang tạo phòng mời đấu 1v1…"
			session.connect_room(selected, true, session.CLOUD, str(payload), false)
		"join_room_code":
			stage_theme = 4
			_online()
			net_code.text = str(payload)
			_request_room(false, false)


func _start_expedition(stage_idx: int) -> void:
	training = false
	arcade_running = false
	survival_running = false
	tag_running = false
	trial_active = -1
	bo3_scores = Vector2i.ZERO
	expedition_stage = clampi(stage_idx, 0, HubState.EXPEDITION_STAGES.size() - 1)
	_show_arena()


func _effective_skin(allow_preview: bool) -> int:
	if skin_id == 2 and not Meta.gold_unlocked and not allow_preview:
		return 0
	return skin_id


func _show_roster() -> void:
	_change_page(Page.ROSTER)
	_cards.clear()
	bo3_scores = Vector2i.ZERO
	arcade_running = false
	survival_running = false
	tag_running = false
	expedition_stage = -1
	trial_active = -1
	_partner_btn = null
	var content := _left_panel(568.0, 26)
	var menu := _button("‹  Làng Đại Học", "BackToMenu", false)
	menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	content.add_child(menu)
	menu.pressed.connect(_show_menu)
	var heading := "Bảo vệ Khóa luận · Chọn trường" if arcade_choice else ("Chạy Deadline · Sinh tồn" if survival_choice else ("Liên minh 2v2 · Chọn đội" if tag_choice else ("Đấu 1v1 · Chọn trường" if net_choice else "Chọn nhân vật")))
	content.add_child(_label(heading, 34, TEXT))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	content.add_child(grid)
	for index in Roster.FIGHTERS.size():
		var data: Dictionary = Roster.FIGHTERS[index]
		var card := _button("%s · %s" % [data.school, data.name], data.id, false)
		var ptex := ArtPack.portrait(data.id)
		if ptex != null:
			card.icon = ptex
			card.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			card.expand_icon = true
			card.custom_minimum_size = Vector2(242, 54)
		else:
			card.custom_minimum_size = Vector2(242, 46)
		card.add_theme_font_size_override("font_size", 17)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.pressed.connect(_select_fighter.bind(index))
		grid.add_child(card)
		_cards.append(card)
	var bio_row := HBoxContainer.new()
	bio_row.add_theme_constant_override("separation", 12)
	content.add_child(bio_row)
	_roster_portrait = TextureRect.new()
	_roster_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_roster_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_roster_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_roster_portrait.custom_minimum_size = Vector2(76.0, 86.0)
	_roster_portrait.visible = false
	bio_row.add_child(_roster_portrait)
	var bio_col := VBoxContainer.new()
	bio_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bio_col.add_theme_constant_override("separation", 2)
	bio_row.add_child(bio_col)
	_title = _label("", 22, TEXT)
	bio_col.add_child(_title)
	_subtitle = _label("", 16, MUTED)
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bio_col.add_child(_subtitle)
	_progress_hint = _label("", 15, GOLD)
	content.add_child(_progress_hint)
	var start := _button("Vào đấu trường   ›", "EnterArena", true)
	content.add_child(start)
	start.pressed.connect(_enter_arena.bind(false))
	var train_row := HBoxContainer.new()
	train_row.add_theme_constant_override("separation", 8)
	content.add_child(train_row)
	var train := _button("Luyện combo · 100% Nộ", "Practice", false)
	train.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	train.add_theme_font_size_override("font_size", 16)
	train_row.add_child(train)
	train.pressed.connect(_enter_arena.bind(true))
	var trial_btn := _button("Thử thách Combo", "ComboTrials", false)
	trial_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trial_btn.add_theme_font_size_override("font_size", 16)
	train_row.add_child(trial_btn)
	trial_btn.pressed.connect(_start_combo_trial)

	if net_choice:
		start.visible=false
		train_row.visible=false
		var rooms:=_button("Phòng đấu 1v1 & Ghép nhanh   ›","Rooms",true)
		content.add_child(rooms)
		rooms.pressed.connect(_online)
		var invite:=_label("Tạo mã, nhập mã hoặc Ghép trận nhanh",16,MUTED)
		content.add_child(invite)
	elif arcade_choice:
		start.visible=false
		train_row.visible=false
		var go_arcade := _button("Bắt đầu Leo tháp (5 trận + Boss)   ›", "StartArcade", true)
		content.add_child(go_arcade)
		go_arcade.pressed.connect(_start_arcade)
		var desc := _label("Vượt 4 trường + Boss Hội Đồng Chấm Đồ Án để mở Lễ Phục Hoàng Kim", 15, GOLD)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(desc)
	elif survival_choice:
		start.visible=false
		train_row.visible=false
		var go_surv := _button("Bắt đầu Sinh tồn Roguelite   ›", "StartSurvival", true)
		content.add_child(go_surv)
		go_surv.pressed.connect(_start_survival)
		var sdesc := _label("1 thanh máu xuyên đêm · Sau mỗi trận thắng chọn 1/3 Thẻ nâng cấp Roguelite!", 15, GOLD)
		sdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(sdesc)
	elif tag_choice:
		start.visible=false
		train_row.visible=false
		if tag_partner == selected:
			tag_partner = (selected + 1) % Roster.FIGHTERS.size()
		_partner_btn = _button("", "PartnerPick", false)
		_partner_btn.add_theme_font_size_override("font_size", 17)
		content.add_child(_partner_btn)
		_partner_btn.pressed.connect(func():
			tag_partner = (tag_partner + 1) % Roster.FIGHTERS.size()
			if tag_partner == selected:
				tag_partner = (tag_partner + 1) % Roster.FIGHTERS.size()
			_refresh_partner_btn()
		)
		var go_tag := _button("Vào đấu 2v2 Tag-Team   ›", "StartTag", true)
		content.add_child(go_tag)
		go_tag.pressed.connect(_start_tag)
		var tdesc := _label("Gọi Hỗ trợ (T) tung chiêu ghép combo · Đổi người (G) hồi máu xanh · Đồ Án Liên Ngành ×1.22 ST", 14, BLUE)
		tdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(tdesc)

	_add_roster_options()
	_view = 0
	_add_gallery()
	_select_fighter(selected)


func _add_roster_options() -> void:
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_END
	bar.add_theme_constant_override("separation", 6)
	_screen.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bar.offset_left = -690.0
	bar.offset_right = -20.0
	bar.offset_top = 14.0
	bar.offset_bottom = 50.0
	var stage_btn := _compact_button("Sân: " + Meta.STAGES[stage_theme].name, "StagePick")
	bar.add_child(stage_btn)
	stage_btn.pressed.connect(func():
		stage_theme = (stage_theme + 1) % Meta.STAGES.size()
		arena.set_stage_theme(stage_theme)
		stage_btn.text = "Sân: " + Meta.STAGES[stage_theme].name
	)
	var skin_btn := _compact_button("", "SkinPick")
	var refresh_skin := func():
		var locked := skin_id == 2 and not Meta.gold_unlocked
		skin_btn.text = "Áo: " + Meta.SKINS[skin_id].name + (" (Thử)" if locked else "")
	refresh_skin.call()
	bar.add_child(skin_btn)
	skin_btn.pressed.connect(func():
		skin_id = (skin_id + 1) % Meta.SKINS.size()
		refresh_skin.call()
		arena.fighter.avatar.apply_skin(skin_id)
	)
	if not net_choice:
		var perk_btn := _compact_button("Buff: " + Meta.PERKS[perk_id].name, "PerkPick")
		bar.add_child(perk_btn)
		perk_btn.pressed.connect(func():
			perk_id = (perk_id + 1) % Meta.PERKS.size()
			perk_btn.text = "Buff: " + Meta.PERKS[perk_id].name
		)
		var chaos_btn := _compact_button("Sự kiện: Bật" if chaos_enabled else "Sự kiện: Tắt", "ChaosPick")
		bar.add_child(chaos_btn)
		chaos_btn.pressed.connect(func():
			chaos_enabled = not chaos_enabled
			chaos_btn.text = "Sự kiện: Bật" if chaos_enabled else "Sự kiện: Tắt"
		)
	if not net_choice and not arcade_choice and not survival_choice:
		var difficulty := _compact_button("AI · Khó" if hard else "AI · Chuẩn", "Difficulty")
		bar.add_child(difficulty)
		difficulty.pressed.connect(func():
			hard = not hard
			difficulty.text = "AI · Khó" if hard else "AI · Chuẩn"
		)
		var fmt := _compact_button("BO3" if bo3_enabled else "1 Hiệp", "Format")
		bar.add_child(fmt)
		fmt.pressed.connect(func():
			bo3_enabled = not bo3_enabled
			fmt.text = "BO3" if bo3_enabled else "1 Hiệp"
		)


func _compact_button(caption: String, identifier: String) -> Button:
	var btn := _button(caption, identifier, false)
	btn.custom_minimum_size = Vector2(78, 34)
	btn.add_theme_font_size_override("font_size", 13)
	var pad := btn.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
	pad.content_margin_left = 10.0
	pad.content_margin_right = 10.0
	pad.content_margin_top = 4.0
	pad.content_margin_bottom = 4.0
	btn.add_theme_stylebox_override("normal", pad)
	return btn


func _add_gallery() -> void:
	_view_buttons.clear()
	var bar := HBoxContainer.new()
	_screen.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	bar.offset_left = -516.0
	bar.offset_right = -24.0
	bar.offset_top = -72.0
	bar.offset_bottom = -20.0
	bar.add_theme_constant_override("separation",6)
	for i in 3:
		var button := _button(["Đồng phục", "Cận mặt", "Toàn thân"][i],"View%d"%i,false)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		bar.add_child(button)
		_view_buttons.append(button)
		button.pressed.connect(_gallery_view.bind(i))
	var hint := _label("‹  Vuốt ngang để xoay  ›",15,Color("cde4ffcc"))
	_screen.add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.offset_left = -310
	hint.offset_right = -28
	hint.offset_top = -100
	hint.offset_bottom = -76
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _gallery_view(index: int) -> void:
	arena.orbit.frame_uniform(index,index != _view)
	_view = index
	for i in _view_buttons.size():
		_view_buttons[i].add_theme_stylebox_override("normal",_card_style(Roster.FIGHTERS[selected].color,i==index))


func _unhandled_input(event: InputEvent) -> void:
	if page != Page.ROSTER:
		return
	if event is InputEventScreenDrag:
		arena.fighter.rotate_y(event.relative.x*0.009)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		arena.fighter.rotate_y(event.relative.x*0.009)


func _select_fighter(index: int) -> void:
	selected = clampi(index, 0, Roster.FIGHTERS.size() - 1)
	var data: Dictionary = Roster.FIGHTERS[selected]
	arena.set_stage_theme(stage_theme)
	arena.present(data, false)
	arena.fighter.avatar.apply_skin(skin_id)
	_title.text = "%s · %s" % [data.school, data.name]
	_gallery_view(_view)
	_title.add_theme_color_override("font_color", data.color)
	if is_instance_valid(_roster_portrait):
		var ptex := ArtPack.portrait(data.id)
		_roster_portrait.texture = ptex
		_roster_portrait.visible = ptex != null
	var passives := [
		"Tích 3 nấc Piston rồi dùng Mạnh để phá đỡ tức thì",
		"Dùng Mạnh để kích nổ Ấn mực và làm chậm 25%",
		"Dùng chiêu để đổi pha Hút và Tán sắc xuyên đỡ",
		"Đủ 3 Glitch, dùng Mạnh hoặc chiêu để kéo lùi thời gian",
		"Thả Kiện Container 3D trên sân · Lao Hỏa Tốc hoặc Mạnh để kích nổ hất tung (+18 ST)",
		"Gắn Hợp Đồng 5s đánh thuế NL địch · Búa Phán Quyết kích nổ Quật Ngã & thuế 10% Nộ",
	]
	_subtitle.text = passives[selected]
	var rank: String = str(Meta.arcade_ranks.get(data.id, "—"))
	var cleared := Meta.trial_clear_count(data.id)
	var best_wave := int(Meta.survival_best.get(data.id, 0))
	_progress_hint.text = "Khóa luận: Hạng %s  ·  Combo: %d/3  ·  Sinh tồn: Ải %d" % [rank, cleared, best_wave]
	if tag_partner == selected:
		tag_partner = (selected + 1) % Roster.FIGHTERS.size()
	_refresh_partner_btn()
	for card_index in _cards.size():
		var card := _cards[card_index]
		card.add_theme_stylebox_override("normal", _card_style(data.color, card_index == selected))


func _enter_arena(practice: bool) -> void:
	training = practice
	arcade_running = false
	survival_running = false
	tag_running = false
	expedition_stage = -1
	trial_active = -1
	bo3_scores = Vector2i.ZERO
	_show_arena()


func _start_combo_trial() -> void:
	training = true
	arcade_running = false
	survival_running = false
	tag_running = false
	expedition_stage = -1
	trial_active = 0
	bo3_scores = Vector2i.ZERO
	_show_arena()


func _refresh_partner_btn() -> void:
	if not is_instance_valid(_partner_btn):
		return
	var p: Dictionary = Roster.FIGHTERS[tag_partner]
	_partner_btn.text = "Đồng đội 2v2:  %s · %s   (Bấm để đổi)   ›" % [p.school, p.name]
	var ptex := ArtPack.portrait(p.id)
	if ptex != null:
		_partner_btn.icon = ptex
		_partner_btn.expand_icon = true


func _start_survival() -> void:
	training = false
	arcade_running = false
	tag_running = false
	expedition_stage = -1
	survival_running = true
	survival_wave = 1
	survival_max_hp = 1000
	survival_hp = 1000
	survival_mods = {
		"dmg_mul": 1.0,
		"dmg_taken": 1.0,
		"cd_mul": 1.0,
		"energy_mul": 1.0,
		"vamp_ult": 0.0,
		"thunder_heavy": 0,
		"parry_heal": 0,
		"rage_start": 0.0,
		"speed_mul": 1.0,
	}
	_survival_rng.randomize()
	trial_active = -1
	bo3_scores = Vector2i.ZERO
	_show_arena()


func _start_tag() -> void:
	training = false
	arcade_running = false
	survival_running = false
	expedition_stage = -1
	tag_running = true
	trial_active = -1
	bo3_scores = Vector2i.ZERO
	if tag_partner == selected:
		tag_partner = (selected + 1) % Roster.FIGHTERS.size()
	_show_arena()


func _start_arcade() -> void:
	training = false
	survival_running = false
	tag_running = false
	expedition_stage = -1
	arcade_running = true
	arcade_stage = 0
	arcade_total_time = 0.0
	arcade_hp_sum = 0.0
	arcade_parries = 0
	arcade_breaks = 0
	trial_active = -1
	bo3_scores = Vector2i.ZERO
	arcade_opponents.clear()
	for i in Roster.FIGHTERS.size():
		if i != selected and arcade_opponents.size() < 3:
			arcade_opponents.append(i)
	arcade_opponents.append(selected) # Stage 4: mirror duel
	arcade_opponents.append((selected + 2) % Roster.FIGHTERS.size()) # Stage 5: Boss
	_show_arena()


func _show_arena() -> void:
	_change_page(Page.ARENA)
	var data: Dictionary = Roster.FIGHTERS[selected]
	arena.set_stage_theme(stage_theme)
	if versus.is_empty():
		if arcade_running:
			var opp_idx := arcade_opponents[clampi(arcade_stage, 0, arcade_opponents.size() - 1)]
			var opp: Dictionary = Roster.FIGHTERS[opp_idx]
			arena.present(data, true)
			arena.duel.cpu.profile = opp
			arena.duel.rival.apply_profile(opp)
			arena.duel.hard = arcade_stage >= 2
			arena.duel.perk_id = perk_id
			arena.fighter.avatar.apply_skin(_effective_skin(false))
			if arcade_stage == 4:
				arena.duel.configure_boss("HỘI ĐỒNG CHẤM ĐỒ ÁN", 1400)
		elif survival_running:
			var opp_idx := (selected + survival_wave) % Roster.FIGHTERS.size()
			var opp: Dictionary = Roster.FIGHTERS[opp_idx]
			arena.present(data, true)
			arena.duel.cpu.profile = opp
			arena.duel.rival.apply_profile(opp)
			arena.duel.hard = survival_wave >= 3
			arena.duel.perk_id = perk_id
			arena.duel.survival_mods = survival_mods.duplicate()
			arena.duel.max_hp_limit = survival_max_hp
			arena.duel.hp = clampi(survival_hp, 1, survival_max_hp)
			var r_start: float = float(survival_mods.get("rage_start", 0.0))
			if r_start > 0.0:
				arena.duel.charge(r_start, true)
			arena.fighter.avatar.apply_skin(_effective_skin(false))
			if survival_wave % 5 == 0:
				arena.duel.configure_boss("HỘI ĐỒNG XUYÊN ĐÊM · ẢI %d" % survival_wave, 1150 + survival_wave * 45)
			else:
				var wave_hp := 860 + survival_wave * 65
				arena.duel.cpu.max_hp_limit = wave_hp
				arena.duel.cpu.hp = wave_hp
		elif tag_running:
			var opp_idx := (selected + 1) % Roster.FIGHTERS.size()
			if opp_idx == tag_partner:
				opp_idx = (opp_idx + 1) % Roster.FIGHTERS.size()
			var ai_partner := (opp_idx + 2) % Roster.FIGHTERS.size()
			if ai_partner == opp_idx:
				ai_partner = (opp_idx + 1) % Roster.FIGHTERS.size()
			var opp: Dictionary = Roster.FIGHTERS[opp_idx]
			arena.present(data, true)
			arena.duel.cpu.profile = opp
			arena.duel.rival.apply_profile(opp)
			arena.duel.hard = hard
			arena.duel.perk_id = perk_id
			arena.fighter.avatar.apply_skin(_effective_skin(false))
			arena.duel.configure_tag_team(Roster.FIGHTERS[tag_partner], Roster.FIGHTERS[ai_partner])
		elif expedition_stage >= 0:
			var st: Dictionary = HubState.EXPEDITION_STAGES[expedition_stage]
			arena.set_stage_theme(int(st.stage))
			var opp: Dictionary = Roster.FIGHTERS[int(st.school_idx)]
			arena.present(data, true)
			arena.duel.cpu.profile = opp
			arena.duel.rival.apply_profile(opp)
			arena.duel.hard = bool(st.hard)
			arena.duel.perk_id = perk_id
			arena.fighter.avatar.apply_skin(_effective_skin(false))
			var ehp := 920 + expedition_stage * 85
			arena.duel.cpu.max_hp_limit = ehp
			arena.duel.cpu.hp = ehp
		else:
			arena.present(data, true)
			arena.duel.hard = hard
			arena.duel.perk_id = perk_id
			arena.fighter.avatar.apply_skin(_effective_skin(training))
		if not training:
			arena.duel.configure_chaos(chaos_enabled)
			if HubState.cafe_buff_id == "rage" and HubState.cafe_buff_matches > 0:
				arena.duel.charge(25.0, true)
	else:
		arena.present(Roster.FIGHTERS[versus[0]],true,Roster.FIGHTERS[versus[1]],session.slot)
		swap_pick = versus[session.slot]
		session.arena=arena
		net_label=_label("",22,BLUE)
		_screen.add_child(net_label)
		net_label.position=Vector2(224,39)
	arena.controls = preload("res://scenes/touch_controls.gd").new()
	arena.controls.duel = arena.duel
	arena.controls.bo3_mode = bo3_enabled and versus.is_empty() and not training and not arcade_running and not survival_running and not tag_running
	arena.controls.round_scores = bo3_scores
	if arcade_running:
		arena.controls.stage_banner = "BOSS · BẢO VỆ KHÓA LUẬN (5/5)" if arcade_stage == 4 else "BẢO VỆ KHÓA LUẬN · TRẬN %d/5" % (arcade_stage + 1)
	elif survival_running:
		arena.controls.stage_banner = "CHẠY DEADLINE · ẢI %d%s" % [survival_wave, " · BOSS HỘI ĐỒNG" if survival_wave % 5 == 0 else ""]
	elif tag_running:
		arena.controls.stage_banner = "LIÊN MINH 2v2  ·  %s + %s" % [data.school, Roster.FIGHTERS[tag_partner].school]
	elif expedition_stage >= 0:
		arena.controls.stage_banner = "VIỄN CHINH  ·  " + str(HubState.EXPEDITION_STAGES[expedition_stage].name)
	if versus.is_empty() and not training:
		var qkey: String = "boss" if ((arcade_running and arcade_stage == 4) or (survival_running and survival_wave % 5 == 0)) else data.id
		arena.controls.intro_text = Meta.QUOTES.get(qkey, {}).get("intro", "")
		arena.controls.intro_timer = 2.0
		arena.sound("fight", 1.0)
		if is_instance_valid(vs_intro):
			vs_intro.play(data, arena.duel.cpu.profile, arena.duel.boss_name)
	elif not versus.is_empty() and is_instance_valid(vs_intro):
		vs_intro.play(Roster.FIGHTERS[versus[0]], Roster.FIGHTERS[versus[1]], "")
	_screen.add_child(arena.controls)
	var back := _button("‹  Làng Đại Học", "BackToMenu", false)
	_screen.add_child(back)
	back.position = Vector2(32, 28)
	back.pressed.connect(_show_menu)
	if training:
		if trial_active >= 0:
			arena.duel.start_trial(trial_active)
			var next_trial := _button("Bài %d/3  ›" % (trial_active + 1), "NextTrial", false)
			next_trial.position = Vector2(216, 28)
			_screen.add_child(next_trial)
			next_trial.pressed.connect(func():
				trial_active = (trial_active + 1) % Meta.TRIALS[data.id].size()
				arena.duel.start_trial(trial_active)
				next_trial.text = "Bài %d/3  ›" % (trial_active + 1)
			)
		else:
			arena.duel.set_training(training_mode)
			var mode := _button("", "TrainingMode", false)
			mode.position = Vector2(216,28)
			_screen.add_child(mode)
			mode.text = "AI · " + arena.duel.MODES[training_mode]
			mode.pressed.connect(func():
				training_mode = (training_mode+1)%arena.duel.MODES.size()
				arena.duel.set_training(training_mode)
				mode.text = "AI · " + arena.duel.MODES[training_mode]
			)
		var reset := _button("Tập lại", "ResetDrill", false)
		reset.position = Vector2(450,28)
		_screen.add_child(reset)
		reset.pressed.connect(arena.duel.reset_drill)
	var hud := VBoxContainer.new()
	hud.name = "BottomFighterHud"
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hud.offset_top = -78
	hud.offset_bottom = -16
	var name_label := _label("%s · %s" % [data.school, data.name], 21, data.color)
	name_label.add_theme_color_override("font_outline_color", Color("0a1a34"))
	name_label.add_theme_constant_override("outline_size", 5)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(name_label)
	var hint := _label("Chiêu 1: %s (35 NL)   ·   Chiêu 2: %s (25 NL)" % [arena.duel.SKILLS[data.id],arena.duel.TECHS[data.id]], 14, TEXT)
	hint.add_theme_color_override("font_outline_color",Color("0a1a34"))
	hint.add_theme_constant_override("outline_size",4)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(hint)


func _process(_delta: float) -> void:
	if page != Page.ARENA:
		return
	if arena.duel.online:
		net_label.text=session.banner()
		net_label.add_theme_color_override("font_color", session.ping_color())
		arena.controls.locked=session.phase!="live" or arena.duel.locked()
	if not training and _screen.has_node("BottomFighterHud"):
		var b_hud := _screen.get_node("BottomFighterHud") as Control
		b_hud.modulate.a = clampf(1.0 - (arena.duel.elapsed_time - 2.6) / 0.9, 0.0, 1.0)
	var cinematic:=arena.portrait.visible or arena.duel.caster!=null
	_screen.modulate.a = 0.0 if cinematic else 1.0
	_screen.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED if cinematic else Control.MOUSE_BEHAVIOR_INHERITED
	if not arena.duel.over or _screen.has_node("Rematch") or _screen.has_node("DraftPanel"):
		return
	var local_side = arena.duel.cpu if arena.duel.online and session.slot == 1 else arena.duel
	var enemy_side = local_side.foe
	var won: bool = local_side.hp > enemy_side.hp
	var hp_ratio := float(local_side.hp) / float(maxi(1, local_side.max_hp_limit))
	if survival_running and won:
		Meta.record_survival_wave(local_side.profile.id, survival_wave)
		HubState.record_battle_reward(true, "survival", hp_ratio, -1)
		survival_hp = mini(survival_max_hp, local_side.hp + 120)
		_show_survival_draft()
		return
	var result := arena.duel.result() + "  ·  KO"
	if arena.duel.online and session.slot == 1:
		result = result.replace("Thất bại", "WIN").replace("Chiến thắng", "Thất bại").replace("WIN", "Chiến thắng")

	var extra_banner := ""
	var match_rank := ""
	var rematch_caption := result + "   ·   Đấu lại"
	var is_bo3_next := false
	var is_arcade_next := false
	var is_arcade_clear := false
	var is_expedition_next := false

	var mode_tag := "expedition" if expedition_stage >= 0 else ("arcade" if arcade_running else ("survival" if survival_running else ("tag" if tag_running else ("online" if arena.duel.online else "duel"))))
	var rew := {}
	if not training:
		rew = HubState.record_battle_reward(won, mode_tag, hp_ratio, expedition_stage)
		if is_instance_valid(lobby):
			lobby.sync_profile()
			lobby.add_school_score(Roster.FIGHTERS[HubState.club_school].id, 30 if won else 10)

	if expedition_stage >= 0:
		if won:
			var stars_str := "★★★".substr(0, int(rew.get("stars", 1)))
			extra_banner = "%s  THÔNG QUAN!  +%d Xu · +%d Ngọc · +%d Đá" % [stars_str, int(rew.get("coins", 0)), int(rew.get("gems", 0)), int(rew.get("stones", 0))]
			if expedition_stage + 1 < HubState.EXPEDITION_STAGES.size():
				is_expedition_next = true
				rematch_caption = result + "   ·   Chặng %d ›" % (expedition_stage + 2)
			else:
				rematch_caption = result + "   ·   Về Làng Đại Học"
		else:
			extra_banner = "Thử lại chặng Viễn Chinh · +%d Xu · +%d EXP" % [int(rew.get("coins", 0)), int(rew.get("exp", 0))]
			rematch_caption = result + "   ·   Đánh lại chặng này"
	elif survival_running and not won:
		var best_w := Meta.record_survival_wave(local_side.profile.id, maxi(0, survival_wave - 1))
		extra_banner = "DỪNG BƯỚC TẠI ẢI %d  ·  KỶ LỤC: %d ẢI" % [survival_wave, best_w]
		rematch_caption = result + "   ·   Chạy lại từ Ải 1"
	elif bo3_enabled and not arena.duel.online and not training and not arcade_running and not tag_running:
		if won: bo3_scores.x += 1
		else: bo3_scores.y += 1
		arena.controls.round_scores = bo3_scores
		if bo3_scores.x < 2 and bo3_scores.y < 2:
			is_bo3_next = true
			extra_banner = "Tỷ số BO3:  %d – %d" % [bo3_scores.x, bo3_scores.y]
			rematch_caption = result + "   ·   Hiệp tiếp theo"
		else:
			extra_banner = "CHUNG CUỘC BO3:  %d – %d" % [bo3_scores.x, bo3_scores.y]
	elif arcade_running:
		arcade_total_time += arena.duel.elapsed_time
		arcade_hp_sum += hp_ratio
		arcade_parries += local_side.parries
		arcade_breaks += local_side.guard_breaks
		if won and arcade_stage < 4:
			is_arcade_next = true
			extra_banner = "Vượt trận %d/5 · Chuẩn bị đối thủ kế tiếp!" % (arcade_stage + 1)
			rematch_caption = result + "   ·   Trận %d/5" % (arcade_stage + 2)
		elif won and arcade_stage == 4:
			is_arcade_clear = true
			var rank := Meta.record_arcade_clear(local_side.profile.id, arcade_total_time, arcade_hp_sum / 5.0, arcade_parries, arcade_breaks)
			match_rank = rank
			extra_banner = "BẢO VỆ THÀNH CÔNG!  ·  HẠNG %s  ·  Mở Lễ Phục Hoàng Kim" % rank
			rematch_caption = result + "   ·   Leo lại Arcade"
		else:
			extra_banner = "Dừng bước ở trận %d/5" % (arcade_stage + 1)
			rematch_caption = result + "   ·   Thử lại trận này"
	elif not rew.is_empty():
		var gem_txt := (" · +%d Ngọc" % int(rew.gems)) if int(rew.gems) > 0 else ""
		var lv_txt := "  ★ LÊN CẤP %d!" % HubState.level if int(rew.leveled) > 0 else ""
		extra_banner = "Thưởng Làng ĐH: +%d Xu · +%d EXP · +%d Đá%s%s" % [int(rew.coins), int(rew.exp), int(rew.stones), gem_txt, lv_txt]

	_build_result_card(local_side, enemy_side, result, won, extra_banner, match_rank)
	var rematch := _button(rematch_caption, "Rematch", true)
	rematch.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_screen.add_child(rematch)
	rematch.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	rematch.offset_left = -225.0
	rematch.offset_right = 225.0
	rematch.offset_top = 132.0
	rematch.offset_bottom = 186.0
	if arena.duel.online:
		rematch.pressed.connect(func():
			session.vote()
			rematch.disabled=true
			rematch.text="Đang chờ bạn đấu…"
		)
		var swap_btn := _button("Đổi trường: " + Roster.FIGHTERS[swap_pick].school + "  ›", "SwapOnline", false)
		swap_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		_screen.add_child(swap_btn)
		swap_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		swap_btn.offset_left = -165.0
		swap_btn.offset_right = 165.0
		swap_btn.offset_top = 195.0
		swap_btn.offset_bottom = 242.0
		swap_btn.pressed.connect(func():
			swap_pick = (swap_pick + 1) % Roster.FIGHTERS.size()
			swap_btn.text = "Đổi trường: " + Roster.FIGHTERS[swap_pick].school + "  ›"
			session.swap_style(swap_pick)
		)
	else:
		if is_expedition_next:
			rematch.pressed.connect(func(): _start_expedition(expedition_stage + 1))
		elif expedition_stage >= 0 and won:
			rematch.pressed.connect(_show_menu)
		elif is_bo3_next:
			rematch.pressed.connect(_show_arena)
		elif is_arcade_next:
			rematch.pressed.connect(func():
				arcade_stage += 1
				_show_arena()
			)
		elif is_arcade_clear:
			rematch.pressed.connect(_start_arcade)
		elif arcade_running:
			rematch.pressed.connect(_show_arena)
		elif survival_running:
			rematch.pressed.connect(_start_survival)
		else:
			rematch.pressed.connect(func():
				bo3_scores = Vector2i.ZERO
				_show_arena()
			)
		var has_rep: bool = is_instance_valid(arena.replay) and arena.replay.has_replay()
		if has_rep:
			var rep_btn := _button("▶ Xem lại pha KO (0.45×)", "KoReplayBtn", false)
			rep_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
			_screen.add_child(rep_btn)
			rep_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
			rep_btn.offset_left = -265.0
			rep_btn.offset_right = -10.0
			rep_btn.offset_top = 195.0
			rep_btn.offset_bottom = 242.0
			rep_btn.pressed.connect(func():
				_screen.visible = false
				arena.replay.start_playback(arena, func():
					if is_instance_valid(_screen):
						_screen.visible = true
				)
			)
		var change := _button("Đổi nhân vật", "ChangeAfterMatch", false)
		change.alignment = HORIZONTAL_ALIGNMENT_CENTER
		_screen.add_child(change)
		change.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		change.offset_left = 10.0 if has_rep else -140.0
		change.offset_right = 265.0 if has_rep else 140.0
		change.offset_top = 195.0
		change.offset_bottom = 242.0
		change.pressed.connect(_show_roster)


func _show_survival_draft() -> void:
	var panel := PanelContainer.new()
	panel.name = "DraftPanel"
	var box := _style(Color("071226f2"), GOLD)
	box.set_border_width_all(2)
	box.content_margin_left = 22.0
	box.content_margin_right = 22.0
	box.content_margin_top = 18.0
	box.content_margin_bottom = 18.0
	panel.add_theme_stylebox_override("panel", box)
	_screen.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -410.0
	panel.offset_right = 410.0
	panel.offset_top = -185.0
	panel.offset_bottom = 185.0
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	var head := _label("VƯỢT ẢI %d!  ·  CHỌN 1 THẺ NÂNG CẤP ROGUELITE" % survival_wave, 24, GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var sub := _label("Máu mang sang Ải %d: %d/%d HP (+120 HP hồi sau trận)" % [survival_wave + 1, survival_hp, survival_max_hp], 15, MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(row)
	var cards := Meta.draft_survival_cards(_survival_rng, 3)
	for idx in cards.size():
		var c: Dictionary = cards[idx]
		var btn := _button("[%s]\n%s\n\n%s" % [c.tag, c.name, c.desc], "DraftCard%d" % idx, false)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.add_theme_font_size_override("font_size", 16)
		btn.add_theme_stylebox_override("normal", _card_style(c.color, true))
		row.add_child(btn)
		btn.pressed.connect(_pick_survival_card.bind(c.id))


func _pick_survival_card(card_id: String) -> void:
	match card_id:
		"vamp_ult":
			survival_mods["vamp_ult"] = float(survival_mods.get("vamp_ult", 0.0)) + 0.40
		"thunder_heavy":
			survival_mods["thunder_heavy"] = int(survival_mods.get("thunder_heavy", 0)) + 1
		"parry_heal":
			survival_mods["parry_heal"] = int(survival_mods.get("parry_heal", 0)) + 140
		"combo_fury":
			survival_mods["dmg_mul"] = float(survival_mods.get("dmg_mul", 1.0)) * 1.14
		"turbo_cd":
			survival_mods["cd_mul"] = maxf(0.45, float(survival_mods.get("cd_mul", 1.0)) * 0.70)
			survival_mods["energy_mul"] = float(survival_mods.get("energy_mul", 1.0)) * 1.25
		"vitality":
			survival_max_hp += 180
			survival_hp = mini(survival_max_hp, survival_hp + 260)
		"rage_start":
			survival_mods["rage_start"] = minf(100.0, float(survival_mods.get("rage_start", 0.0)) + 55.0)
		"iron_guard":
			survival_mods["dmg_taken"] = maxf(0.45, float(survival_mods.get("dmg_taken", 1.0)) * 0.78)
			survival_mods["speed_mul"] = minf(1.45, float(survival_mods.get("speed_mul", 1.0)) * 1.15)
	arena.sound("pickup", 1.15)
	survival_wave += 1
	_show_arena()


func _change_page(destination: Page) -> void:
	var was_campus := is_instance_valid(_campus)
	page = destination
	if was_campus:
		_campus = null
		if is_instance_valid(arena):
			arena.visible = true
			arena.set_physics_process(true)
			if is_instance_valid(arena.orbit):
				arena.orbit.gameplay_camera().make_current()
	if is_instance_valid(vs_intro):
		vs_intro.stop()
	if is_instance_valid(arena) and is_instance_valid(arena.replay):
		arena.replay.stop(false)
	if is_instance_valid(_screen):
		_root.remove_child(_screen)
		_screen.queue_free()
	_screen = Control.new()
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_screen)
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _fit_safe_area() -> void:
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not OS.has_feature("mobile"):
		return
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var screen_size := Vector2(DisplayServer.screen_get_size())
	if not safe.has_area():
		return
	var inverse_stretch := get_viewport().get_stretch_transform().affine_inverse()
	var leading := inverse_stretch.basis_xform(safe.position)
	var trailing := inverse_stretch.basis_xform(screen_size - safe.end)
	_root.offset_left = maxf(0, leading.x)
	_root.offset_top = maxf(0, leading.y)
	_root.offset_right = -maxf(0, trailing.x)
	_root.offset_bottom = -maxf(0, trailing.y)


func _left_panel(width: float, padding: int) -> VBoxContainer:
	var backdrop := TextureRect.new()
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0, 0.60, 1])
	gradient.colors = PackedColorArray([Color("07101fee"), Color("081222db"), Color("07101f00")])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 320
	texture.height = 1
	backdrop.texture = texture
	_screen.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	backdrop.offset_right = width + 185.0

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	center.offset_left = padding
	center.offset_right = width
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.custom_minimum_size.x = width - padding - 30.0
	column.add_theme_constant_override("separation", 8)
	center.add_child(column)
	return column


func _button(caption: String, identifier: String, primary: bool) -> Button:
	var control := Button.new()
	control.name = identifier
	control.text = caption
	control.custom_minimum_size = Vector2(150, 54 if primary else 48)
	control.alignment = HORIZONTAL_ALIGNMENT_LEFT
	control.add_theme_font_size_override("font_size", 21 if primary else 18)
	var foreground := Color("101a2a") if primary else TEXT
	control.add_theme_color_override("font_color", foreground)
	control.add_theme_color_override("font_hover_color", foreground)
	control.add_theme_color_override("font_focus_color", foreground)
	control.add_theme_color_override("font_pressed_color", foreground)
	control.add_theme_stylebox_override("normal", _style(BLUE, BLUE) if primary else _card_style(BLUE, false))
	control.add_theme_stylebox_override("hover", _style(Color("bbeaff"), BLUE) if primary else _card_style(BLUE, true))
	control.add_theme_stylebox_override("pressed", _style(Color("62aed9"), BLUE) if primary else _card_style(BLUE, true))
	control.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, Color("f3f9ff")))
	return control


func _card_style(accent: Color, active: bool) -> StyleBoxFlat:
	return _style(Color("203863ee") if active else Color("13223bec"), accent if active else Color("355077"))


func _style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	return style


func _label(caption: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _space(parent: Control, height: float) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = height
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(spacer)


func _paired(_slot:int,a:int,b:int)->void:
	versus=[a,b]
	training=false
	arcade_running=false
	survival_running=false
	tag_running=false
	expedition_stage=-1
	_show_arena()


func _field(parent:Control,hint:String,limit:int)->LineEdit:
	var edit:=LineEdit.new()
	parent.add_child(edit)
	edit.placeholder_text=hint
	edit.max_length=limit
	edit.custom_minimum_size=Vector2(0,52)
	edit.add_theme_font_size_override("font_size",20)
	edit.add_theme_stylebox_override("normal",_style(Color("101d36"),Color("557799")))
	edit.add_theme_stylebox_override("focus",_style(Color("142442"),BLUE))
	edit.select_all_on_focus=true
	edit.expand_to_text_length=false
	return edit


func _online(error:="")->void:
	session.close()
	versus=[]
	_change_page(Page.ONLINE)
	arena.present(Roster.FIGHTERS[selected],false)
	arena.orbit.frame_uniform(2,false)
	var menu:=_left_panel(596.,36)
	var back:=_button("‹  Chọn lại nhân vật","ChangeFighter",false)
	menu.add_child(back)
	back.pressed.connect(func():
		session.close()
		net_choice=true
		_show_roster()
	)
	menu.add_child(_label("Đấu Online · 1v1",40,TEXT))
	var ping_txt := (" · %dms" % HubState.lobby_ping_ms) if HubState.lobby_ping_ms > 0 else ""
	var srv_txt := ("● Trực tuyến (%d Online%s)" % [HubState.online_count, ping_txt]) if HubState.online_connected else "● Máy chủ Cloudflare sẵn sàng"
	menu.add_child(_label(Roster.FIGHTERS[selected].school + "   ·   " + srv_txt, 17, Color("62e8a4") if HubState.online_connected else BLUE))
	net_form=VBoxContainer.new()
	net_form.add_theme_constant_override("separation",10)
	menu.add_child(net_form)
	var quick := _button("⚡ Tìm trận nhanh · Quick Match   ›", "QuickMatch", true)
	quick.add_theme_stylebox_override("normal", _style(Color("2fd68a"), Color("8ef7c5")))
	quick.add_theme_stylebox_override("hover", _style(Color("4ee8a3"), Color.WHITE))
	quick.add_theme_stylebox_override("pressed", _style(Color("1fb570"), Color("8ef7c5")))
	net_form.add_child(quick)
	quick.pressed.connect(func():
		if not net_form.visible: return
		net_form.visible = false
		online_status.text = "Đang ghép trận nhanh Online…"
		session.connect_quick(selected)
	)
	var create:=_button("★ Tạo phòng riêng (Mã 6 số · Gửi bạn bè)","CreateRoom",false)
	create.add_theme_stylebox_override("normal", _style(Color("173463ee"), GOLD))
	create.add_theme_stylebox_override("hover", _style(Color("234b8bf6"), Color.WHITE))
	net_form.add_child(create)
	create.pressed.connect(_request_room.bind(true,false))
	net_code=_field(net_form,"Nhập mã 6 số hoặc mã Wi-Fi từ bạn bè",200)
	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 8)
	net_form.add_child(join_row)
	var join:=_button("➤ Vào phòng","JoinRoom",false)
	join.add_theme_stylebox_override("normal", _style(Color("163a5cee"), BLUE))
	join.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_row.add_child(join)
	join.pressed.connect(_request_room.bind(false,false))
	net_code.text_submitted.connect(func(_t): _request_room(false,false))
	if not OS.has_feature("web"):
		var direct:=_button("Tạo cùng Wi-Fi","LocalRoom",false)
		direct.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		join_row.add_child(direct)
		direct.pressed.connect(_request_room.bind(true,true))
	net_url=_field(net_form,"Máy chủ",170)
	net_url.text=session.CLOUD
	net_url.hide()
	online_status=_label(error if error!="" else "Chọn Tìm trận nhanh hoặc tạo mã phòng gửi bạn bè.",17,Color("ffd699") if error!="" else MUTED)
	online_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	online_status.custom_minimum_size=Vector2(455,44)
	menu.add_child(online_status)


func _request_room(create:bool,lan:bool)->void:
	if not net_form.visible: return
	var invitation:=net_code.text.strip_edges()
	if not create and invitation.begins_with("wss://") and invitation.count("#")==1:
		net_url.text=invitation.get_slice("#",0)
		net_code.text=invitation.get_slice("#",1)
	if session.Address.endpoint(net_url.text)!="":
		var cfg:=ConfigFile.new()
		cfg.set_value("rooms","url",net_url.text.strip_edges())
		cfg.save("user://room.cfg")
	net_form.visible=false
	online_status.text="Đang kết nối…"
	session.connect_room(selected,create,net_url.text,net_code.text,lan)


func _waiting(code:String)->void:
	var menu=online_status.get_parent()
	if code == "GHÉP NHANH":
		online_status.text = "Đang chờ đối thủ ghép trận nhanh…"
		menu.add_child(_label("Khi có người chơi khác bấm Tìm trận nhanh, hai bên sẽ tự vào sân.", 16, BLUE))
		return
	online_status.text="Đang chờ bạn đấu…"
	menu.add_child(_label("MÃ PHÒNG     /     "+("WI-FI" if code.length()==10 else "MÁY CHỦ"),18,MUTED))
	menu.add_child(_label(code,49,TEXT))
	var can_invite:bool=not session.cloud and code.length()==6 and net_url.text.begins_with("wss://")
	var is_cloud_room:bool=session.cloud and code.length()==6
	var copy:=_button("Sao chép Link mời Web (?room=%s)" % code if is_cloud_room else ("Sao chép lời mời" if can_invite else "Sao chép mã"),"CopyCode",true)
	menu.add_child(copy)
	copy.pressed.connect(func():
		if is_cloud_room:
			var base: String = WEB_SHARE_URL
			if OS.has_feature("web"):
				var href = JavaScriptBridge.eval("window.location.origin + window.location.pathname")
				if href is String and not href.is_empty():
					base = href
			DisplayServer.clipboard_set(base + "?room=" + code)
			copy.text = "Đã sao chép Link mời bạn!"
		else:
			DisplayServer.clipboard_set(net_url.text.strip_edges()+"#"+code if can_invite else code)
			copy.text="Đã sao chép lời mời" if can_invite else "Đã sao chép mã"
	)
	menu.add_child(_label("Trận bắt đầu khi cả hai đã tải xong.",18,BLUE))


func _build_result_card(local_side, enemy_side, headline: String, won: bool, extra := "", rank_override := "") -> void:
	var panel := PanelContainer.new()
	panel.name = "ResultPanel"
	var box := _style(Color("081429ee"), GOLD if won else Color("ff7b66"))
	box.set_border_width_all(2)
	box.content_margin_left = 22.0
	box.content_margin_right = 22.0
	box.content_margin_top = 14.0
	box.content_margin_bottom = 14.0
	panel.add_theme_stylebox_override("panel", box)
	_screen.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -295.0
	panel.offset_right = 295.0
	panel.offset_top = -228.0
	panel.offset_bottom = 118.0
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var rank_letter := rank_override
	if rank_letter.is_empty():
		var hp_ratio := float(local_side.hp) / float(maxi(1, local_side.max_hp_limit))
		if not won:
			rank_letter = "C"
		elif hp_ratio >= 0.65 or local_side.parries >= 2 or local_side.best_combo >= 6:
			rank_letter = "S"
		elif hp_ratio >= 0.35 or local_side.best_combo >= 4:
			rank_letter = "A"
		else:
			rank_letter = "B"
	var rank_tex := ArtPack.rank_badge(rank_letter)
	var title := _label(headline, 26, BLUE if won else Color("ff9776"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if rank_tex != null:
		var head_row := HBoxContainer.new()
		head_row.alignment = BoxContainer.ALIGNMENT_CENTER
		head_row.add_theme_constant_override("separation", 12)
		col.add_child(head_row)
		var badge_icon := TextureRect.new()
		badge_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		badge_icon.texture = rank_tex
		badge_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		badge_icon.custom_minimum_size = Vector2(70.0, 70.0)
		badge_icon.pivot_offset = Vector2(35.0, 35.0)
		head_row.add_child(badge_icon)
		head_row.add_child(title)
		if DisplayServer.get_name() != "headless":
			badge_icon.scale = Vector2(2.1, 2.1)
			var stamp := badge_icon.create_tween()
			stamp.tween_property(badge_icon, "scale", Vector2.ONE, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			arena.sound("parry" if rank_letter in ["S", "A"] else "hit3", 1.18 if rank_letter == "S" else 0.96)
	else:
		col.add_child(title)
	var sec := floori(arena.duel.elapsed_time)
	var foe_tag: String = arena.duel.boss_name if not arena.duel.boss_name.is_empty() else enemy_side.profile.school
	var subtitle := _label("Thời gian %02d:%02d  ·  %s vs %s" % [sec / 60, sec % 60, local_side.profile.school, foe_tag], 16, MUTED)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(subtitle)
	if not extra.is_empty():
		var banner := _label(extra, 16, GOLD)
		banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(banner)
	var badges := Meta.compute_badges(local_side, enemy_side, won, arena.duel.elapsed_time)
	var badge_lbl := _label("★  " + "   ·   ".join(badges), 16, GOLD)
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(badge_lbl)
	var rows := [
		["Sát thương", str(local_side.damage_dealt), str(enemy_side.damage_dealt)],
		["Chuỗi tối đa", "×%d" % local_side.best_combo, "×%d" % enemy_side.best_combo],
		["Phản đòn chuẩn", str(local_side.parries), str(enemy_side.parries)],
		["Né hoàn hảo", str(local_side.perfect_dodges), str(enemy_side.perfect_dodges)],
		["Phá giáp", str(local_side.guard_breaks), str(enemy_side.guard_breaks)],
	]
	for r in rows:
		var line := HBoxContainer.new()
		col.add_child(line)
		var left_val := _label(r[1], 18, local_side.profile.color)
		left_val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var mid := _label(r[0], 16, TEXT)
		mid.custom_minimum_size.x = 172.0
		mid.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var right_val := _label(r[2], 18, enemy_side.profile.color)
		right_val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.add_child(left_val)
		line.add_child(mid)
		line.add_child(right_val)
	var quote_key: String = local_side.profile.id if won else ("boss" if not arena.duel.boss_name.is_empty() else enemy_side.profile.id)
	var q: String = Meta.QUOTES.get(quote_key, {}).get("win", "")
	if not q.is_empty():
		var ql := _label("“" + q + "”", 15, Color("d4e6ff"))
		ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(ql)


func _show_settings() -> void:
	Settings.load_config()
	_change_page(Page.SETTINGS)
	arena.present(Roster.FIGHTERS[selected], false)
	var content := _left_panel(600.0, 34)
	var back := _button("‹  Làng Đại Học", "BackToMenu", false)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	content.add_child(back)
	back.pressed.connect(_show_menu)
	content.add_child(_label("Cài đặt", 42, TEXT))
	_setting_cycle(content, "Nhạc nền (BGM)", func() -> String: return "%d%%" % roundi(Settings.bgm_volume * 100.0), func() -> void:
		Settings.bgm_volume = 0.0 if Settings.bgm_volume >= 0.99 else snappedf(Settings.bgm_volume + 0.2, 0.1)
		Settings.save_config()
		arena.apply_settings()
	)
	_setting_cycle(content, "Hiệu ứng âm thanh (SFX)", func() -> String: return "%d%%" % roundi(Settings.sfx_volume * 100.0), func() -> void:
		Settings.sfx_volume = 0.0 if Settings.sfx_volume >= 0.99 else snappedf(Settings.sfx_volume + 0.2, 0.1)
		Settings.save_config()
		arena.apply_settings()
		if Settings.sfx_volume > 0.05: arena.sound("hit2", 1.0)
	)
	_setting_cycle(content, "Đồ họa 3D", func() -> String: return Settings.QUALITY_NAMES[Settings.quality], func() -> void:
		Settings.quality = (Settings.quality + 1) % Settings.QUALITY_NAMES.size()
		Settings.save_config()
		arena.apply_settings()
	)
	_setting_cycle(content, "Cỡ nút cảm ứng", func() -> String: return Settings.SCALE_NAMES[Settings.scale_index()], func() -> void:
		var nxt := (Settings.scale_index() + 1) % Settings.SCALE_VALUES.size()
		Settings.button_scale = Settings.SCALE_VALUES[nxt]
		Settings.save_config()
		arena.apply_settings()
	)
	_setting_cycle(content, "Hiển thị FPS & tỷ lệ 3D", func() -> String: return "Bật" if Settings.show_fps else "Tắt", func() -> void:
		Settings.show_fps = not Settings.show_fps
		Settings.save_config()
		arena.apply_settings()
	)
	_setting_cycle(content, "Ẩn nút ảo khi dùng phím", func() -> String: return "Bật" if Settings.hide_touch_on_kb else "Tắt", func() -> void:
		Settings.hide_touch_on_kb = not Settings.hide_touch_on_kb
		Settings.save_config()
		arena.apply_settings()
	)
	_setting_cycle(content, "Rung xúc giác (Haptics)", func() -> String: return "Bật" if Settings.haptics else "Tắt", func() -> void:
		Settings.haptics = not Settings.haptics
		Settings.save_config()
		if Settings.haptics: arena.vibrate(28)
	)
	var note := _label("Mọi thay đổi được lưu tự động và áp dụng ngay.", 16, MUTED)
	content.add_child(note)


func _setting_cycle(parent: Control, caption: String, getter: Callable, updater: Callable) -> void:
	var btn := _button("%s   ·   %s" % [caption, getter.call()], caption.replace(" ", ""), false)
	parent.add_child(btn)
	btn.pressed.connect(func():
		updater.call()
		btn.text = "%s   ·   %s" % [caption, getter.call()]
	)


func _show_guide() -> void:
	_change_page(Page.GUIDE)
	arena.present(Roster.FIGHTERS[selected], false)
	var content := _left_panel(680.0, 30)
	var back := _button("‹  Làng Đại Học", "BackToMenu", false)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	content.add_child(back)
	back.pressed.connect(_show_menu)
	content.add_child(_label("Hướng dẫn chiến đấu", 38, TEXT))
	var tips := [
		["Phản đòn chuẩn (150ms)", "Chạm Đỡ ngay trước khi đòn chạm -> Miễn sát thương, +15 Nộ, +35 Choáng địch + Impact Frame."],
		["Né hoàn hảo (150ms)", "Né sát thời điểm va chạm -> +20 Năng lượng, tự lướt ra sau lưng đối thủ."],
		["Phản Xung (50 NL)", "Khi đang trúng chuỗi ≥2 đòn, chạm Đỡ (PHẢN XUNG) ngay cả trong hitstop để hất văng đối thủ."],
		["Đấu Lực · Phá Giáp · Chạy Deadline", "Hai đòn Mạnh chạm nhau -> Đấu Lực. Thanh Choáng đầy -> Quỳ 1,2s. Dưới 30% HP bật Chạy Deadline (+12% ST, +20% Nộ, -25% hồi chiêu)."],
		["Bảo vệ Khóa luận · Buff · Thử thách", "Đánh 5 trận liên tiếp + Boss Hội Đồng 1400 HP để mở Lễ Phục Hoàng Kim; chọn 3 Sân đấu, 3 Buff Sinh Viên và 18 bài Thử thách Combo."],
		["Phím tắt PC / Web / Tay cầm", "WASD · J Thường · K Mạnh · L Đỡ · U Chiêu 1 · I Chiêu 2 · O Chiêu cuối · T Hỗ trợ · G Đổi 2v2 · Space Nhảy · Shift Né · Q/E Camera · F3 FPS."],
	]
	for item in tips:
		var head := _label(item[0], 18, BLUE)
		content.add_child(head)
		var body := _label(item[1], 15, TEXT)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size.x = 600.0
		content.add_child(body)
