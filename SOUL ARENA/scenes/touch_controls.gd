extends Control

const STICK_RADIUS := 94.0
const BUTTON_RADIUS := 58.0
const Settings = preload("res://data/settings.gd")
const Meta = preload("res://data/meta.gd")
const ArtPack = preload("res://data/art_pack.gd")
const ACTIONS := ["Nhảy", "Né", "Đỡ", "ĐÁNH", "Mạnh", "Chiêu 1", "Chiêu 2", "Chiêu cuối"]
const KEY_HINTS := ["Space", "Shift", "L", "J", "K", "U", "I", "O"]
const ACTION_RADII := [40.0, 46.0, 45.0, 66.0, 49.0, 50.0, 50.0, 55.0]
const STICK := 8
var locked:=false
var tap_guard:=false
var attack := -1
var skill_ready := true
var finished := false
var show_fps:=false
var bo3_mode := false
var round_scores := Vector2i.ZERO
var stage_banner := ""
var intro_text := ""
var intro_timer := 0.0
var _kb_guard:=false
var _pad_guard:=false
var _kb_moving:=false
var _using_kb:=false
var _pad_lt:=false
var _pad_rt:=false
const DuelState = preload("res://scenes/arena/duel.gd")
var duel: DuelState
var me:
	get: return duel.cpu if is_instance_valid(duel) and duel.online and duel.local_slot==1 else duel
const MOUSE := -10
const INK := Color("07182dd9")
const RIM := Color("cdf0ffb0")
const GLOW := Color("71deff")

var movement := Vector2.ZERO
var guard := false
var jump_requested := false
var dodge_requested := false
var assist_requested := false
var tag_requested := false
var dodge_buffer:=0.
var jump_buffer:=0.
var attack_age:=0.
var cooldown := 0.0
var _owners := {}


# Fixed ring buffer shared by both players. Text for all legal damage
# values is prepared at load rather than formatted every render frame.
const POPS:=12
static var _digits:=PackedStringArray()
var _spots:=PackedVector3Array()
var _age:=PackedFloat32Array()
var _values:=PackedInt32Array()
var _inks:=PackedColorArray()
var _fonts:=PackedInt32Array()
var _next_pop:=0
var _last_health:=[1.,1.]
var _chip:=[1.,1.]
var _chip_hold:=[0.,0.]
var _hit_shake:=[0.,0.]
var _hud_clock:=0.0

func damage_number(at:Vector3,damage:int,guarded:bool,heavy:bool,tint:Color)->void:
	if _age.is_empty(): return
	var i:=_next_pop
	_next_pop=(i+1)%POPS
	_spots[i]=at+Vector3.UP*1.83
	_age[i]=0.
	_values[i]=clampi(damage,0,_digits.size()-1)
	_fonts[i]=18 if guarded else (32 if heavy else 24)
	_inks[i]=Color("bcd9ed") if guarded else tint.lerp(Color.WHITE,.38)

func clear_numbers()->void:
	_age.fill(1.)

func _process(dt:float)->void:
	if not is_visible_in_tree(): return
	_hud_clock += dt
	if is_instance_valid(duel):
		for i in 2:
			var side_ref = me if i == 0 else me.foe
			var cap_hp := float(maxi(1, side_ref.max_hp_limit))
			var health:float = side_ref.hp / cap_hp
			if health<_last_health[i]:
				_chip_hold[i]=.18
				_hit_shake[i]=.28
			elif health>_last_health[i]:
				_chip[i]=health
				_chip_hold[i]=0.
			_last_health[i]=health
			_chip_hold[i]=maxf(0.,_chip_hold[i]-dt)
			_hit_shake[i]=maxf(0.,_hit_shake[i]-dt)
			if _chip_hold[i]<=0.:
				_chip[i]=move_toward(_chip[i],health,dt*(.16+4.*absf(_chip[i]-health)))
	for i in POPS:
		if _age[i]<.64: _age[i]+=dt
	if intro_timer > 0.0:
		intro_timer = maxf(0.0, intro_timer - dt)
	if not finished and not locked and not _owners.has(STICK):
		var kb:=Vector2.ZERO
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): kb.x-=1.0
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): kb.x+=1.0
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): kb.y-=1.0
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): kb.y+=1.0
		var joy:=Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))
		if joy.length()>0.18: kb+=joy
		if Input.is_joy_button_pressed(0,JOY_BUTTON_DPAD_LEFT): kb.x-=1.0
		if Input.is_joy_button_pressed(0,JOY_BUTTON_DPAD_RIGHT): kb.x+=1.0
		if Input.is_joy_button_pressed(0,JOY_BUTTON_DPAD_UP): kb.y-=1.0
		if Input.is_joy_button_pressed(0,JOY_BUTTON_DPAD_DOWN): kb.y+=1.0
		if kb.length_squared()>0.01:
			movement=kb.limit_length()
			_kb_moving=true
			_using_kb=true
		elif _kb_moving:
			movement=Vector2.ZERO
			_kb_moving=false
		var lt:=Input.get_joy_axis(0,JOY_AXIS_TRIGGER_LEFT)>0.5
		var rt:=Input.get_joy_axis(0,JOY_AXIS_TRIGGER_RIGHT)>0.5
		if lt and not _pad_lt:
			attack=3
			attack_age=0.
			_using_kb=true
		if rt and not _pad_rt:
			attack=4
			attack_age=0.
			_using_kb=true
		_pad_lt=lt
		_pad_rt=rt

func _draw_numbers()->void:
	var cam:=get_viewport().get_camera_3d()
	if not cam: return
	for i in POPS:
		if _age[i]>=.64 or cam.is_position_behind(_spots[i]): continue
		var t:=_age[i]/.64
		var pos:=cam.unproject_position(_spots[i])
		var dir:=1. if pos.x>size.x*.47 else -1.
		pos+=Vector2(dir*(39.+24.*t)-45.,-14.-67.*t-15.*sin(t*PI))
		var ink:=_inks[i]
		ink.a=1.-smoothstep(.58,1.,t)
		var pixels:=_fonts[i]+roundi(5.*(1.-smoothstep(.0,.21,t)))
		draw_string_outline(ThemeDB.fallback_font,pos,_digits[_values[i]],HORIZONTAL_ALIGNMENT_CENTER,90,pixels,5,Color(Color("111829"),ink.a))
		draw_string(ThemeDB.fallback_font,pos,_digits[_values[i]],HORIZONTAL_ALIGNMENT_CENTER,90,pixels,ink)

func _ready() -> void:
	Settings.load_config()
	show_fps = Settings.show_fps
	_spots.resize(POPS)
	_age.resize(POPS)
	_values.resize(POPS)
	_inks.resize(POPS)
	_fonts.resize(POPS)
	clear_numbers()
	if _digits.is_empty():
		for n in 401: _digits.append("−"+str(n))
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(clear_input)


func clear_input() -> void:
	_owners.clear()
	movement = Vector2.ZERO
	guard = false
	_kb_guard = false
	_pad_guard = false
	_kb_moving = false
	_pad_lt = false
	_pad_rt = false
	tap_guard=false
	jump_requested = false
	dodge_requested = false
	assist_requested = false
	tag_requested = false
	dodge_buffer=0.
	jump_buffer=0.
	attack_age=0.
	attack = -1
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		clear_input()


func button_radius() -> float:
	return BUTTON_RADIUS * Settings.button_scale


func button_radius_for(index: int) -> float:
	var r: float = ACTION_RADII[clampi(index, 0, ACTION_RADII.size() - 1)]
	return r * Settings.button_scale


func stick_center() -> Vector2:
	return Vector2(158, size.y - 150)


func button_center(index: int) -> Vector2:
	# Ergonomic right-thumb arc: huge primary ĐÁNH at bottom-right rest, orbiting Heavy/Skills/Dodge/Guard/Jump/Ultimate with zero overlaps!
	var base: Vector2 = [
		Vector2(52, 224),   # 0: Nhảy (compact outer right)
		Vector2(246, 98),   # 1: Né / Truy kích (lower-left of ĐÁNH)
		Vector2(352, 134),  # 2: Đỡ / Phản xung (outer lower-left)
		Vector2(118, 128),  # 3: ĐÁNH (BIGGEST primary thumb center!)
		Vector2(236, 204),  # 4: Mạnh (orange heavy breaker)
		Vector2(146, 268),  # 5: Chiêu 1 (cyan primary skill)
		Vector2(264, 320),  # 6: Chiêu 2 (violet tech skill)
		Vector2(124, 398),  # 7: Chiêu cuối (hero ultimate crest)
	][index]
	if is_equal_approx(Settings.button_scale, 1.0):
		return size - base
	var anchor := Vector2(118.0, 128.0)
	var scaled := anchor + (base - anchor) * Settings.button_scale
	return size - scaled


func _handle_key(event: InputEventKey) -> bool:
	var code := event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if event.pressed and not event.echo and code == KEY_F3:
		show_fps = not show_fps
		Settings.show_fps = show_fps
		Settings.save_config()
		queue_redraw()
		return true
	if code in [KEY_L, KEY_C]:
		if event.pressed and not event.echo:
			_kb_guard = true
			guard = true
			tap_guard = true
			_using_kb = true
			queue_redraw()
			return true
		elif not event.pressed:
			_kb_guard = false
			if not _owners.has(2):
				guard = _pad_guard
			queue_redraw()
			return true
		return true
	if not event.pressed or event.echo:
		return false
	match code:
		KEY_SPACE:
			jump_requested = true
		KEY_SHIFT, KEY_H:
			dodge_requested = true
		KEY_J, KEY_Z:
			attack = 0
			attack_age = 0.0
		KEY_K, KEY_X:
			attack = 1
			attack_age = 0.0
		KEY_U, KEY_1:
			attack = 2
			attack_age = 0.0
		KEY_I, KEY_2:
			attack = 3
			attack_age = 0.0
		KEY_O, KEY_R, KEY_3:
			attack = 4
			attack_age = 0.0
		KEY_T, KEY_4:
			assist_requested = true
		KEY_G, KEY_5:
			tag_requested = true
		_:
			return false
	_using_kb = true
	queue_redraw()
	return true


func _handle_joypad(event: InputEventJoypadButton) -> bool:
	if event.button_index == JOY_BUTTON_LEFT_SHOULDER:
		if event.pressed:
			_pad_guard = true
			guard = true
			tap_guard = true
			_using_kb = true
		else:
			_pad_guard = false
			if not _owners.has(2):
				guard = _kb_guard
		queue_redraw()
		return true
	if not event.pressed:
		return false
	match event.button_index:
		JOY_BUTTON_A:
			jump_requested = true
		JOY_BUTTON_B:
			dodge_requested = true
		JOY_BUTTON_X:
			attack = 0
			attack_age = 0.0
		JOY_BUTTON_Y:
			attack = 1
			attack_age = 0.0
		JOY_BUTTON_RIGHT_SHOULDER:
			attack = 2
			attack_age = 0.0
		JOY_BUTTON_BACK, JOY_BUTTON_LEFT_STICK:
			attack = 4
			attack_age = 0.0
		_:
			return false
	_using_kb = true
	queue_redraw()
	return true


func _input(event: InputEvent) -> void:
	if finished or locked:
		return
	if event is InputEventKey:
		if _handle_key(event):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton:
		if _handle_joypad(event):
			get_viewport().set_input_as_handled()
		return
	var key := MOUSE
	var down := false
	var drag := false
	if event is InputEventScreenTouch:
		key = event.index
		down = event.pressed and not event.canceled
		_using_kb = false
	elif event is InputEventScreenDrag:
		key = event.index
		drag = true
		_using_kb = false
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseMotion:
			drag = true
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			down = event.pressed
		else:
			return
	else:
		return

	var point: Vector2 = event.position - global_position
	if down:
		if Rect2(18,80,minf(350,size.x*.30)+28,110).has_point(point):
			show_fps=not show_fps
			Settings.show_fps=show_fps
			Settings.save_config()
			get_viewport().set_input_as_handled()
			queue_redraw()
			return
		var target := _hit(point)
		if target == -1:
			return
		if not _owners.has(target):
			_owners[target] = key
			match target:
				0: jump_requested = true
				1: dodge_requested = true
				2:
					guard=true
					tap_guard=true
				3, 4, 5, 6, 7:
					attack = target - 3
					attack_age=0.
				9:
					assist_requested = true
				10:
					tag_requested = true
	elif not _owners.values().has(key):
		return
	if _owners.get(STICK) == key:
		var axis := (point - stick_center()) / STICK_RADIUS
		movement = axis.limit_length() if axis.length() > 0.12 else Vector2.ZERO
	if not down and not drag:
		var action = _owners.find_key(key)
		_owners.erase(action)
		if action == STICK:
			movement = Vector2.ZERO
		if action == 2:
			guard = _kb_guard or _pad_guard
	get_viewport().set_input_as_handled()
	queue_redraw()


func _tag_button_center(slot: int) -> Vector2:
	# slot 0 = Assist ("Hỗ trợ"), slot 1 = Tag ("Đổi") — cleanly outside the main right-thumb arc!
	var base: Vector2 = Vector2(368.0, 256.0) if slot == 0 else Vector2(252.0, 434.0)
	if is_equal_approx(Settings.button_scale, 1.0):
		return size - base
	var anchor := Vector2(118.0, 128.0)
	return size - (anchor + (base - anchor) * Settings.button_scale)


func _hit(point: Vector2) -> int:
	if point.distance_to(stick_center()) <= STICK_RADIUS + 30:
		return STICK
	for index in ACTIONS.size():
		if point.distance_to(button_center(index)) <= button_radius_for(index) + 6.0:
			return index
	if is_instance_valid(duel) and is_instance_valid(duel.tag) and duel.tag.enabled:
		var tag_r := 44.0 * Settings.button_scale + 6.0
		if point.distance_to(_tag_button_center(0)) <= tag_r:
			return 9
		if point.distance_to(_tag_button_center(1)) <= tag_r:
			return 10
	return -1


func _draw() -> void:
	if is_instance_valid(duel):
		var p0_tex := ArtPack.portrait(me.profile.id)
		var p1_tex := ArtPack.portrait("boss") if not duel.boss_name.is_empty() else ArtPack.portrait(me.foe.profile.id)
		var has_p := p0_tex != null or p1_tex != null
		var p_pad := 78.0 if has_p else 0.0
		var width := minf(312.0 if has_p else 350.0, size.x * (0.265 if has_p else 0.30))
		var left := Vector2(32.0 + p_pad, 104.0)
		var r_bar_x := size.x - width - 32.0 - p_pad
		var l_panel := Rect2(18.0, 80.0, width + 28.0 + p_pad, 118.0)
		var r_h := 116.0 if duel.practice_mode >= 0 else 86.0
		var r_panel := Rect2(size.x - width - 46.0 - p_pad, 21.0, width + 28.0 + p_pad, r_h)
		draw_rect(l_panel, Color("081530b8"))
		draw_rect(r_panel, Color("081530b8"))
		var l_accent: Color = Color("ff4d4d") if me.deadline else me.profile.color
		var r_accent: Color = Color("ffd166") if not duel.boss_name.is_empty() else (Color("ff4d4d") if me.foe.deadline else me.foe.profile.color)
		draw_rect(Rect2(l_panel.position, Vector2(4.0, l_panel.size.y)), l_accent)
		draw_rect(Rect2(Vector2(r_panel.end.x - 4.0, r_panel.position.y), Vector2(4.0, r_panel.size.y)), r_accent)
		if p0_tex != null:
			_draw_hud_portrait(Rect2(26.0, 88.0, 70.0, 102.0), p0_tex, me, 0, l_accent)
		if p1_tex != null:
			_draw_hud_portrait(Rect2(r_panel.end.x - 78.0, 26.0, 70.0, r_h - 10.0), p1_tex, me.foe, 1, r_accent)
		_meter(left,width,me.hp,me.profile.school,Color("62e0a1"),me.max_hp_limit)
		if duel.practice_mode<0:
			var sec:=floori(duel.elapsed_time)
			var center:=Vector2(size.x*.5,48.)
			var tint:=Color("c7eeff")
			draw_rect(Rect2(center-Vector2(62,26),Vector2(124,52)),Color("081530d2"))
			draw_string(ThemeDB.fallback_font,center+Vector2(-62,10),"%02d:%02d"%[sec/60,sec%60],HORIZONTAL_ALIGNMENT_CENTER,124,30,tint)
			if bo3_mode:
				for p in 2:
					var px := center.x - 94.0 + p * 20.0
					var filled := p < round_scores.x
					draw_circle(Vector2(px, 48.0), 7.0, Color("62e0a1") if filled else Color("2b3c5e"))
					draw_arc(Vector2(px, 48.0), 7.0, 0.0, TAU, 16, RIM, 1.5)
					var ex := center.x + 74.0 + p * 20.0
					var efilled := p < round_scores.y
					draw_circle(Vector2(ex, 48.0), 7.0, Color("ff896e") if efilled else Color("2b3c5e"))
					draw_arc(Vector2(ex, 48.0), 7.0, 0.0, TAU, 16, RIM, 1.5)
			if not stage_banner.is_empty():
				draw_string_outline(ThemeDB.fallback_font, Vector2(size.x * 0.5 - 220, 90), stage_banner, HORIZONTAL_ALIGNMENT_CENTER, 440, 17, 4, INK)
				draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.5 - 220, 90), stage_banner, HORIZONTAL_ALIGNMENT_CENTER, 440, 17, Color("ffd97d"))
		_posture(left,width,me)
		_posture(Vector2(r_bar_x,46),width,me.foe)
		_draw_numbers()
		_readable(me)
		_readable(me.foe)
		_status(left+Vector2.DOWN*38,width,me)
		_status(Vector2(r_bar_x,84),width,me.foe)
		_meter(left+Vector2.DOWN*70,width,roundi(me.energy),"Năng lượng",Color("68cfff"))
		var foe_label: String = duel.boss_name if not duel.boss_name.is_empty() else (me.foe.profile.school+(" · P2" if me==duel else " · P1") if duel.online else me.foe.profile.school+" · AI")
		_meter(Vector2(r_bar_x,46),width,me.foe.hp,foe_label,Color("ff896e"),me.foe.max_hp_limit)
		if duel.trial_index >= 0:
			_draw_trial_box()
		if intro_timer > 0.0 and not intro_text.is_empty():
			var alpha := smoothstep(0.0, 0.35, intro_timer)
			var box_rect := Rect2(size.x * 0.5 - 300.0, size.y * 0.5 - 115.0, 600.0, 52.0)
			draw_rect(box_rect, Color(0.03, 0.08, 0.18, 0.78 * alpha))
			draw_string(ThemeDB.fallback_font, box_rect.position + Vector2(12.0, 34.0), intro_text, HORIZONTAL_ALIGNMENT_CENTER, 576.0, 21, Color(1.0, 0.94, 0.76, alpha))
		if duel.practice_mode >= 0:
			var stats := "Chuỗi  ×%d     Kỷ lục  ×%d" % [duel.combo,duel.best_combo]
			draw_string(ThemeDB.fallback_font,Vector2(r_bar_x,121),stats,HORIZONTAL_ALIGNMENT_LEFT,width,21,GLOW)
		if is_instance_valid(duel.tag) and duel.tag.enabled:
			_draw_tag_hud(l_panel, r_panel)
		if show_fps:
			var budget=duel.arena.budget
			var reading:="%.0f FPS  ·  3D %d%%"%[budget.fps,roundi(budget.scale*100.)]
			draw_rect(Rect2(18,227,238,36),INK)
			draw_string(ThemeDB.fallback_font,Vector2(30,252),reading,HORIZONTAL_ALIGNMENT_LEFT,216,21,GLOW if budget.fps>=55 else Color("ffb377"))
		var bonus:String=me.bonus_hint()
		if not bonus.is_empty():
			draw_string_outline(ThemeDB.fallback_font,Vector2(32,216),bonus,HORIZONTAL_ALIGNMENT_LEFT,width,21,5,INK)
			draw_string(ThemeDB.fallback_font,Vector2(32,216),bonus,HORIZONTAL_ALIGNMENT_LEFT,width,21,me.profile.color)
		if duel.warning_time>0.:
			draw_string_outline(ThemeDB.fallback_font,Vector2(size.x/2-165,149),"NÉ  ·  CHIÊU CUỐI",HORIZONTAL_ALIGNMENT_CENTER,330,23,6,INK)
			draw_string(ThemeDB.fallback_font,Vector2(size.x/2-165,149),"NÉ  ·  CHIÊU CUỐI",HORIZONTAL_ALIGNMENT_CENTER,330,23,Color("ff976c"))
		if not me.message.is_empty():
			draw_string_outline(ThemeDB.fallback_font,Vector2(size.x/2-240,114),me.message,HORIZONTAL_ALIGNMENT_CENTER,480,22,6,INK)
			draw_string(ThemeDB.fallback_font,Vector2(size.x/2-240,114),me.message,HORIZONTAL_ALIGNMENT_CENTER,480,22,Color.WHITE)
		# Kinetic Anime Combo & Style Rank Badge (B -> A -> S -> SS -> SSS) cleanly below right HP bar!
		if me.combo >= 2 and duel.practice_mode < 0:
			_draw_combo_badge(Vector2(size.x - 168.0, 148.0), me)
	if finished or locked:
		return
	if Settings.hide_touch_on_kb and _using_kb:
		return
	var s := Settings.button_scale
	var origin := stick_center()
	draw_circle(origin, STICK_RADIUS, Color("0619327a"), true, -1, true)
	draw_arc(origin, STICK_RADIUS, 0, TAU, 56, Color("84d8ffaa"), 2.5, true)
	for i in 4:
		var direction := Vector2.UP.rotated(i * PI / 2)
		draw_line(origin + direction * 74, origin + direction * 86, Color("bcebffb8"), 3.5, true)
	var knob := origin + movement * 66
	draw_circle(knob, 35, Color("66d8ffc0"), true, -1, true)
	draw_arc(knob, 35, 0, TAU, 36, Color.WHITE, 2.2, true)
	var show_hints := not OS.has_feature("mobile")
	var pulse := 0.5 + 0.5 * sin(_hud_clock * 11.0)
	for i in ACTIONS.size():
		var center := button_center(i)
		var r := button_radius_for(i)
		var rs := r / 50.0
		if i == 7:
			_ultimate(center, r)
			if show_hints:
				draw_string(ThemeDB.fallback_font, center + Vector2(-42, -r - 6), "[" + KEY_HINTS[i] + "]", HORIZONTAL_ALIGNMENT_CENTER, 84, 13, Color("ffe8a3d8"))
			continue
		if i == 2 and is_instance_valid(duel) and me.can_burst():
			draw_circle(center, r + (7.0 + 5.0 * pulse) * s, Color(1.0, 0.56, 0.17, 0.22 + 0.18 * pulse))
			draw_circle(center, r, Color("5a1e2e"))
			draw_arc(center, r, 0.0, TAU, 48, Color("ffd166"), 3.5, true)
			draw_string(ThemeDB.fallback_font, center + Vector2(-50, -2), "PHẢN", HORIZONTAL_ALIGNMENT_CENTER, 100, roundi(19 * s), Color.WHITE)
			draw_string(ThemeDB.fallback_font, center + Vector2(-50, 19 * s), "XUNG", HORIZONTAL_ALIGNMENT_CENTER, 100, roundi(18 * s), Color("ffd166"))
			continue
		if i == 1 and is_instance_valid(duel) and me.can_chase():
			# LAO TRUY KÍCH (Chase Dash) golden glow prompt!
			draw_circle(center, r + (7.0 + 5.0 * pulse) * s, Color(1.0, 0.85, 0.28, 0.24 + 0.20 * pulse))
			draw_circle(center, r, Color("3c2b0af0"))
			draw_arc(center, r, 0.0, TAU, 48, Color("ffe169"), 3.5, true)
			draw_string(ThemeDB.fallback_font, center + Vector2(-50, -3), "⚡", HORIZONTAL_ALIGNMENT_CENTER, 100, roundi(22 * s), Color("fff099"))
			draw_string(ThemeDB.fallback_font, center + Vector2(-54, 21 * s), "TRUY KÍCH", HORIZONTAL_ALIGNMENT_CENTER, 108, roundi(14 * s), Color("ffe169"))
			continue
		var active: bool = _owners.has(i) or (i == 2 and (_kb_guard or _pad_guard))
		var tech: bool = i == 6 and is_instance_valid(duel)
		var sk1: bool = i == 5 and is_instance_valid(duel)
		var unavail: bool = (sk1 and not skill_ready) or (tech and (me.energy < duel.TECH_COST or me.tech_cooldown > 0.0)) or (i == 4 and is_instance_valid(duel) and me.heavy_cd > 0.0)
		# Distinct color-coded fill & rim per combat role — NEVER 8 identical navy circles!
		var fill_col := INK
		var rim_col := RIM
		var fg_col := Color.WHITE
		var rim_w := 2.4
		match i:
			3: # ĐÁNH — Hero Primary Attack (Warm Gold-Crimson Glow!)
				fill_col = Color("ffd97d") if active else Color("2a1622e8")
				rim_col = Color("ffe078")
				fg_col = Color("180d14") if active else Color("fff6db")
				rim_w = 3.6
			4: # MẠNH — Heavy Guard Breaker (Coral-Orange!)
				fill_col = Color("ff8052") if active else Color("38170ee6")
				rim_col = Color("ff8254")
				fg_col = Color("180c08") if active else Color("ffd4c2")
				rim_w = 3.0
			5: # CHIÊU 1 — Primary Skill (Vibrant Cyan!)
				fill_col = Color("54e2ff") if active else Color("0a2a42e8")
				rim_col = Color("52e5ff")
				fg_col = Color("061826") if active else Color("d8f8ff")
				rim_w = 3.0
			6: # CHIÊU 2 — Signature Tech (Vibrant School/Violet!)
				var sc_col: Color = me.profile.color if tech else Color("c48aff")
				fill_col = sc_col if active else Color(sc_col.r * 0.22, sc_col.g * 0.16, sc_col.b * 0.34, 0.92)
				rim_col = sc_col.lerp(Color("d6a4ff"), 0.35)
				fg_col = Color("0d0a1a") if active else Color.WHITE
				rim_w = 3.0
			1: # NÉ — Dodge (Emerald-Mint!)
				fill_col = Color("4cf0c5") if active else Color("082e29e4")
				rim_col = Color("4bf2c4")
				fg_col = Color("041b17") if active else Color("ccfff0")
				rim_w = 2.6
			2: # ĐỠ — Guard / Parry (Steel-Blue Shield!)
				fill_col = Color("76b8ff") if active else Color("0d2342e4")
				rim_col = Color("76b8ff")
				fg_col = Color("071529") if active else Color("d4e9ff")
				rim_w = 2.6
			0: # NHẢY — Compact Jump (Crisp Frosted Sky!)
				fill_col = Color("a6e0ff") if active else Color("0a1f36d6")
				rim_col = Color("9ad8ffc8")
				fg_col = Color("071526") if active else Color("dcf3ff")
				rim_w = 2.0
		if unavail and not active:
			fill_col = Color("0c1524cc")
			rim_col = Color("465872a8")
			fg_col = Color("7889a3")
		# Soft luminous halo behind ready primary attack & ready skills
		if i == 3 and not active:
			draw_circle(center, r + 4.0 * s, Color(1.0, 0.84, 0.42, 0.14 + 0.08 * pulse))
		elif (sk1 or tech) and not unavail and not active:
			draw_circle(center, r + 3.0 * s, Color(rim_col.r, rim_col.g, rim_col.b, 0.14))
		draw_circle(center, r, fill_col, true, -1, true)
		if i == 3 and not active:
			draw_arc(center, r - 5.0 * s, 0.0, TAU, 48, Color(1.0, 0.92, 0.68, 0.36), 1.4, true)
		draw_arc(center, r, 0, TAU, 44, rim_col, rim_w, true)
		if tech and me.tech_cooldown > 0.0:
			draw_arc(center, r - 3.5 * s, -PI * 0.5, TAU * me.tech_cooldown / maxf(0.1, me.delay(5)) - PI * 0.5, 48, me.profile.color, 4.0, true)
		if sk1 and me.skill_cooldown > 0.0:
			draw_arc(center, r - 3.5 * s, -PI * 0.5, TAU * me.skill_cooldown / maxf(0.1, me.delay(4)) - PI * 0.5, 48, Color("52e5ff"), 4.0, true)
		if i == 4 and is_instance_valid(duel) and me.heavy_cd > 0.0:
			draw_arc(center, r - 3.5 * s, -PI * 0.5, TAU * me.heavy_cd / maxf(0.1, me.delay(3)) - PI * 0.5, 40, Color("ff8254"), 3.5, true)
		if i == 1 and cooldown > 0.0:
			draw_arc(center, r - 3.5 * s, -PI * 0.5, TAU * cooldown - PI * 0.5, 44, Color("4bf2c4"), 4.0, true)
		var icon := center - Vector2(0, 11.0 * rs)
		var color := fg_col
		match i:
			3: # Bold primary attack anime sword + dynamic slash arc!
				var sc_i := 1.18 * rs
				draw_arc(icon + Vector2(2, 2) * sc_i, 17.5 * sc_i, -PI * 0.92, -PI * 0.12, 20, Color("ffe58f"), 3.0, true)
				draw_line(icon + Vector2(-12, 12) * sc_i, icon + Vector2(14, -14) * sc_i, color, 5.2, true)
				draw_line(icon + Vector2(-9, 1) * sc_i, icon + Vector2(-1, 9) * sc_i, Color("ffd966"), 4.2, true)
				draw_line(icon + Vector2(-15, 15) * sc_i, icon + Vector2(-7, 7) * sc_i, Color("ffd966"), 4.6, true)
			4: # Heavy double-slash breaker
				for j in 2:
					var dx := (j - 0.5) * 11.0 * rs
					draw_line(icon + Vector2(dx - 8.0 * rs, 11.0 * rs), icon + Vector2(dx + 8.0 * rs, -11.0 * rs), color, 4.8, true)
			6:
				if tech and me.tech_cooldown > 0.0:
					draw_string(ThemeDB.fallback_font, icon + Vector2(-36, 8), "%.1f" % me.tech_cooldown, HORIZONTAL_ALIGNMENT_CENTER, 72, roundi(20 * s), Color.WHITE)
				elif tech:
					var ic2 := ArtPack.skill_icon(me.profile.id, "skill2")
					if ic2 != null:
						var isz := 36.0 * rs
						draw_texture_rect(ic2, Rect2(icon - Vector2(isz * 0.5, isz * 0.5), Vector2(isz, isz)), false, Color.WHITE if not unavail else Color(0.5, 0.5, 0.58, 0.78))
					else:
						match me.profile.id:
							"hcmut":
								draw_arc(icon, 11 * rs, 0, PI, 20, color, 4.2, true)
								for side in [-11.0 * rs, 11.0 * rs]:
									draw_line(icon + Vector2(side, 0), icon + Vector2(side, -12 * rs), color, 4.2, true)
							"ussh":
								for j in 6:
									draw_circle(icon + Vector2.UP.rotated(j * TAU / 6.0) * 8.5 * rs, 5.0 * rs, color, false, 2, true)
							"hcmus":
								for j in 3:
									var points := PackedVector2Array()
									for k in 25:
										points.append(icon + Vector2(15.0 * rs * cos(k * PI / 12.0), 6.0 * rs * sin(k * PI / 12.0)).rotated(j * PI / 3.0))
									draw_polyline(points, color, 2, true)
							"uit":
								for j in 3:
									var v := icon + Vector2((j * 9 - 12) * rs, 0)
									draw_polyline([v + Vector2(0, -10 * rs), v + Vector2(8 * rs, 0), v + Vector2(0, 10 * rs)], color, 2.8, true)
							"uth":
								draw_rect(Rect2(icon + Vector2(-13, -8) * rs, Vector2(26, 16) * rs), color, false, 2.8)
								draw_line(icon + Vector2(-4, -8) * rs, icon + Vector2(-4, 8) * rs, color, 2, true)
								draw_line(icon + Vector2(4, -8) * rs, icon + Vector2(4, 8) * rs, color, 2, true)
							"uel":
								draw_line(icon + Vector2(-13, -3) * rs, icon + Vector2(13, -3) * rs, color, 2.8, true)
								draw_line(icon + Vector2(0, -12) * rs, icon + Vector2(0, 12) * rs, color, 2.8, true)
								draw_arc(icon + Vector2(-9, 4) * rs, 5 * rs, 0, PI, 14, color, 2.5, true)
								draw_arc(icon + Vector2(9, 4) * rs, 5 * rs, 0, PI, 14, color, 2.5, true)
			5:
				if sk1 and me.skill_cooldown > 0.0:
					draw_string(ThemeDB.fallback_font, icon + Vector2(-36, 8), "%.1f" % me.skill_cooldown, HORIZONTAL_ALIGNMENT_CENTER, 72, roundi(20 * s), Color.WHITE)
				else:
					var ic1 := ArtPack.skill_icon(me.profile.id, "skill1") if is_instance_valid(duel) else null
					if ic1 != null:
						var isz := 36.0 * rs
						draw_texture_rect(ic1, Rect2(icon - Vector2(isz * 0.5, isz * 0.5), Vector2(isz, isz)), false, Color.WHITE if skill_ready else Color(0.5, 0.5, 0.58, 0.78))
					else:
						draw_polyline([icon + Vector2.UP * 14 * rs, icon + Vector2.RIGHT * 9 * rs, icon + Vector2.DOWN * 14 * rs, icon + Vector2.LEFT * 9 * rs, icon + Vector2.UP * 14 * rs], color, 3, true)
			0:
				draw_polyline([icon + Vector2(-12, 1) * rs, icon + Vector2(0, -11) * rs, icon + Vector2(12, 1) * rs], color, 3.5, true)
				draw_line(icon + Vector2.UP * 9 * rs, icon + Vector2.DOWN * 10 * rs, color, 3.5, true)
			1:
				for x in [-9.0, 3.0]:
					var p := icon + Vector2(x * rs, 0)
					draw_polyline([p + Vector2(-2, -10) * rs, p + Vector2(8, 0) * rs, p + Vector2(-2, 10) * rs], color, 3.5, true)
			2:
				var shield := PackedVector2Array([Vector2(0, -12), Vector2(12, -8), Vector2(10, 5), Vector2(0, 13), Vector2(-10, 5), Vector2(-12, -8), Vector2(0, -12)])
				for j in shield.size():
					shield[j] = shield[j] * rs + icon
				draw_polyline(shield, color, 2.8, true)
		var lbl_sz := roundi((21 if i == 3 else (14 if i == 0 else 16)) * s)
		draw_string(ThemeDB.fallback_font, center + Vector2(-54, 24.0 * rs), ACTIONS[i], HORIZONTAL_ALIGNMENT_CENTER, 108, lbl_sz, color)
		if show_hints:
			draw_string(ThemeDB.fallback_font, center + Vector2(-34, -r + 14.0), KEY_HINTS[i], HORIZONTAL_ALIGNMENT_CENTER, 68, 11, Color("d4eeffb8"))
	if is_instance_valid(duel) and is_instance_valid(duel.tag) and duel.tag.enabled:
		_draw_tag_buttons(s, show_hints)


func _draw_combo_badge(origin: Vector2, side) -> void:
	var grade: String = side.combo_grade()
	var gcol := Color("62e8a4")
	if grade == "SSS": gcol = Color("ff5ee6")
	elif grade == "SS": gcol = Color("ff8c42")
	elif grade == "S": gcol = Color("ffd95c")
	elif grade == "A": gcol = Color("52e5ff")
	var pop := 1.0 + 0.14 * sin(_hud_clock * 16.0)
	var box := Rect2(origin.x - 16.0, origin.y - 26.0, 166.0, 62.0)
	draw_rect(box, Color("07152bd8"))
	draw_rect(box, gcol, false, 2.2)
	var hit_txt := "×%d  HITS" % int(side.combo)
	draw_string_outline(ThemeDB.fallback_font, origin + Vector2(-6.0, 2.0), hit_txt, HORIZONTAL_ALIGNMENT_LEFT, 118.0, roundi(23.0 * minf(1.12, pop)), 5, INK)
	draw_string(ThemeDB.fallback_font, origin + Vector2(-6.0, 2.0), hit_txt, HORIZONTAL_ALIGNMENT_LEFT, 118.0, roundi(23.0 * minf(1.12, pop)), Color.WHITE)
	if not grade.is_empty():
		draw_string_outline(ThemeDB.fallback_font, origin + Vector2(96.0, 6.0), grade, HORIZONTAL_ALIGNMENT_CENTER, 52.0, 29, 6, INK)
		draw_string(ThemeDB.fallback_font, origin + Vector2(96.0, 6.0), grade, HORIZONTAL_ALIGNMENT_CENTER, 52.0, 29, gcol)
	# Draining combo freshness bar
	var ratio := clampf(float(side._chain_time) / 1.35, 0.0, 1.0)
	draw_rect(Rect2(origin.x - 6.0, origin.y + 18.0, 144.0, 6.0), Color("1a2a44"))
	draw_rect(Rect2(origin.x - 6.0, origin.y + 18.0, 144.0 * ratio, 6.0), gcol)


func _draw_hud_portrait(rect: Rect2, tex: Texture2D, side, idx: int, accent: Color) -> void:
	var shake_amt: float = _hit_shake[idx] / 0.28
	var jitter := Vector2(sin(_hud_clock * 92.0 + idx * 2.1) * 6.5, cos(_hud_clock * 78.0) * 3.5) * shake_amt
	var box := Rect2(rect.position + jitter, rect.size)
	var rage_ready: bool = side.rage >= 100.0 and not side.submitted
	var pulse := 0.5 + 0.5 * sin(_hud_clock * (12.0 if side.deadline else 7.0))
	# Backplate gradient tint
	var bg := Color(accent.r * 0.24, accent.g * 0.24, accent.b * 0.32, 0.92)
	if side.deadline:
		bg = bg.lerp(Color(0.55, 0.08, 0.12, 0.94), 0.45 + 0.35 * pulse)
	elif rage_ready:
		bg = bg.lerp(Color(0.65, 0.48, 0.12, 0.94), 0.35 + 0.30 * pulse)
	draw_rect(box, bg)
	# Blazing golden/crimson aura frame when 100% Rage or Deadline
	if rage_ready or side.deadline:
		var halo_col := Color(1.0, 0.30, 0.22, 0.32 + 0.28 * pulse) if side.deadline else Color(1.0, 0.84, 0.34, 0.28 + 0.28 * pulse)
		draw_rect(box.grow(3.5 + 2.0 * pulse), halo_col, false, 3.0)
	# Tightly framed upper-face portrait crop preserving aspect ratio
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	var src_w := tw * 0.78
	var src_h := minf(th * 0.78, src_w * (box.size.y / maxf(1.0, box.size.x)))
	var src := Rect2(tw * 0.11, th * 0.02, src_w, src_h)
	var tint_mod := Color.WHITE
	if shake_amt > 0.05:
		tint_mod = Color.WHITE.lerp(Color(1.0, 0.38, 0.34), shake_amt * 0.72)
	elif side.hp <= 0:
		tint_mod = Color(0.42, 0.44, 0.52, 0.85)
	draw_texture_rect_region(tex, box.grow(-2.0), src, tint_mod)
	# Crisp metallic frame border + corner glint on Full Rage
	var rim_col := Color("ff5c4d") if side.deadline else (Color("ffe078") if rage_ready else accent.lerp(Color.WHITE, 0.3))
	draw_rect(box, rim_col, false, 2.5 if (rage_ready or side.deadline) else 1.8)
	if rage_ready:
		_spark(box.position + Vector2(box.size.x - 6.0, 8.0), 8.0 + 3.0 * pulse, Color("ffe87d"), _hud_clock * 3.5)


func _slice_bar(at:Vector2, extent:float, direction:float, color:Color)->void:
	if extent<.02: return
	var tip:=at+Vector2.RIGHT*extent*direction
	var bevel:=Vector2(-7.*direction,10.)
	draw_colored_polygon(PackedVector2Array([at,tip,tip+bevel,at+bevel]),color)

func _meter(origin: Vector2, width: float, value: int, title: String, tint: Color, capacity:=100) -> void:
	draw_string(ThemeDB.fallback_font,origin,title+"   "+str(value)+"/"+str(capacity),HORIZONTAL_ALIGNMENT_LEFT,width,18,Color.WHITE)
	if capacity>100:
		var index:=int(origin.x>size.x*.5)
		var direction:=1. if index==0 else -1.
		var start:=origin+Vector2(7. if index==0 else width-7.,3.)
		var bar:=width-7.
		var fraction:=clampf(float(value)/capacity,0.,1.)
		var fill:=Color("ff4058") if fraction<.25 else tint
		var flash:=smoothstep(.115,.18,_chip_hold[index])
		_slice_bar(start,bar,direction,Color("273452"))
		_slice_bar(start,bar*_chip[index],direction,Color("f13258").lerp(Color.WHITE,flash))
		_slice_bar(start,bar*fraction,direction,fill.lerp(Color.WHITE,.34*flash))
		draw_line(start,start+Vector2.RIGHT*direction*bar*fraction,Color("ffffffaa"),1.4)
		return
	draw_rect(Rect2(origin+Vector2.DOWN*4,Vector2(width,8)),INK)
	draw_rect(Rect2(origin+Vector2.DOWN*4,Vector2(width*value/float(capacity),8)),tint)

func _status(pos:Vector2,w:float,side)->void:
	var tint:Color=side.profile.color
	var name_text:String={"hcmut":"Piston","ussh":"Ấn mực","hcmus":"Tán sắc" if side.spectrum else "Hút","uit":"Glitch","uth":"Kiện","uel":"Cổ tức"}.get(side.profile.id,"Nội tại")
	draw_string(ThemeDB.fallback_font,pos,name_text,HORIZONTAL_ALIGNMENT_LEFT,75,15,tint)
	if side.profile.id!="hcmus":
		for i in 3:
			draw_rect(Rect2(pos+Vector2(59+i*13,-11),Vector2(10,11)),tint if i<side.marks else Color("495879"))
	else:
		for i in 5:
			draw_rect(Rect2(pos+Vector2(65+i*7,-11),Vector2(6,11)),Color.from_hsv(i*.18,.65,1.) if side.spectrum else Color("46efdf"))
	var label: String="%.1f s"%side.final_cd if side.submitted else "Nộ %d%%"%int(side.rage)
	draw_string(ThemeDB.fallback_font,pos+Vector2(112,0),label,HORIZONTAL_ALIGNMENT_LEFT,84,15,Color("ffdb90"))
	if side.deadline:
		draw_string(ThemeDB.fallback_font,pos+Vector2(176,0),"CHẠY DEADLINE",HORIZONTAL_ALIGNMENT_RIGHT,maxf(120.,w-176),13,Color("ff9976"))
	draw_rect(Rect2(pos+Vector2(0,5),Vector2(w,3)),Color("566280"))
	draw_rect(Rect2(pos+Vector2(0,5),Vector2(w*side.rage*.01,3)),Color("ffcc68"))

func _draw_tag_hud(l_panel: Rect2, r_panel: Rect2) -> void:
	var tag = duel.tag
	for idx in 2:
		var prof: Dictionary = tag.partners[idx]
		if prof.is_empty():
			continue
		var p_hp: int = tag.partner_hp[idx]
		var p_max: int = maxi(1, tag.partner_max_hp[idx])
		var p_blue: float = tag.partner_blue_hp[idx]
		var panel: Rect2 = l_panel if idx == 0 else r_panel
		var y := panel.end.y + 6.0
		var bw := 228.0
		var bx := panel.position.x if idx == 0 else (panel.end.x - bw)
		var rect := Rect2(bx, y, bw, 42.0)
		draw_rect(rect, Color("07132ad0"))
		draw_rect(rect, prof.color if p_hp > 0 else Color("4a5468"), false, 1.5)
		var tex := ArtPack.portrait(prof.id)
		var icon_x := bx + 4.0 if idx == 0 else (bx + bw - 38.0)
		if tex != null:
			var tw := float(tex.get_width())
			var th := float(tex.get_height())
			var src := Rect2(tw * 0.14, th * 0.02, tw * 0.72, th * 0.56)
			draw_texture_rect_region(tex, Rect2(icon_x, y + 4.0, 34.0, 34.0), src, Color.WHITE if p_hp > 0 else Color(0.4, 0.4, 0.46, 0.8))
		var tx := bx + 44.0 if idx == 0 else bx + 8.0
		var bar_w := bw - 52.0
		var label_txt: String = "%s · %d/%d" % [prof.school, p_hp, p_max] if p_hp > 0 else (prof.school + " · K.O.")
		draw_string(ThemeDB.fallback_font, Vector2(tx, y + 18.0), label_txt, HORIZONTAL_ALIGNMENT_LEFT, bar_w, 14, prof.color.lerp(Color.WHITE, 0.35) if p_hp > 0 else Color("8591a8"))
		# Recoverable blue HP bar + current green HP bar
		draw_rect(Rect2(tx, y + 25.0, bar_w, 9.0), Color("1d2942"))
		if p_hp > 0:
			draw_rect(Rect2(tx, y + 25.0, bar_w * clampf(p_blue / float(p_max), 0.0, 1.0), 9.0), Color("3c9aff"))
			draw_rect(Rect2(tx, y + 25.0, bar_w * clampf(float(p_hp) / float(p_max), 0.0, 1.0), 9.0), Color("62e0a1"))


func _draw_tag_buttons(s: float, show_hints: bool) -> void:
	var tag = duel.tag
	var prof: Dictionary = tag.partners[0]
	if prof.is_empty():
		return
	var r := 44.0 * s
	var labels := ["Hỗ trợ", "Đổi 2v2"]
	var keys := ["T", "G"]
	var cds: Array[float] = [tag.assist_cd[0], tag.tag_cd[0]]
	var max_cds: Array[float] = [tag.ASSIST_COOLDOWN, tag.TAG_COOLDOWN]
	var ready_arr: Array[bool] = [tag.can_assist(0), tag.can_tag(0)]
	for slot in 2:
		var c := _tag_button_center(slot)
		var is_ready := ready_arr[slot]
		var col: Color = prof.color if is_ready else Color("5c687a")
		draw_circle(c, r, INK, true, -1, true)
		draw_arc(c, r, 0.0, TAU, 36, col, 2.5 if is_ready else 1.5, true)
		if cds[slot] > 0.0:
			draw_arc(c, r - 4.0, -PI * 0.5, TAU * (cds[slot] / max_cds[slot]) - PI * 0.5, 36, prof.color, 3.5, true)
			draw_string(ThemeDB.fallback_font, c + Vector2(-34.0, 2.0), "%.1f" % cds[slot], HORIZONTAL_ALIGNMENT_CENTER, 68.0, roundi(19 * s), Color.WHITE)
		else:
			var badge: String = "⚡" if slot == 0 else "⇄"
			draw_string(ThemeDB.fallback_font, c + Vector2(-34.0, 2.0), badge, HORIZONTAL_ALIGNMENT_CENTER, 68.0, roundi(22 * s), col.lerp(Color.WHITE, 0.4))
		draw_string(ThemeDB.fallback_font, c + Vector2(-46.0, 22.0 * s), labels[slot], HORIZONTAL_ALIGNMENT_CENTER, 92.0, roundi(15 * s), Color.WHITE if is_ready else Color("7e8ca3"))
		if show_hints:
			draw_string(ThemeDB.fallback_font, c + Vector2(-24.0, -r + 14.0), keys[slot], HORIZONTAL_ALIGNMENT_CENTER, 48.0, 11, Color("cfe8ffc0"))


func _ultimate(c:Vector2, r:=55.0)->void:
	var s:=r/55.0
	var ready_now:bool=me.rage>=100. and not me.submitted
	var pulse:=0.5+0.5*sin(_hud_clock*10.0)
	var gold:=Color("ffe484") if ready_now else Color("9eb0cc")
	var accent:Color=Color("ff6a3d") if ready_now else Color("3c4c6b")
	if ready_now:
		draw_circle(c,r+(9.0+5.0*pulse)*s,Color(1.0,0.72,0.22,0.20+0.18*pulse))
		draw_circle(c,r,Color("3d1618f0"))
		draw_arc(c,r-5.0*s,0,TAU,48,Color("ffd866"),1.8,true)
	else:
		draw_circle(c,r,Color("0b1526cc"))
	draw_arc(c,r,0,TAU,56,gold if ready_now else accent,3.4 if ready_now else 2.0,true)
	if me.rage>0.: draw_arc(c,r,-PI/2,TAU*me.rage*.01-PI/2,56,gold,4.2,true)
	var ult_ic := ArtPack.skill_icon(me.profile.id, "ult") if is_instance_valid(duel) else null
	if ult_ic != null and ready_now:
		var isz := 42.0 * s
		draw_texture_rect(ult_ic, Rect2(c - Vector2(isz * 0.5, isz * 0.5 + 9.0 * s), Vector2(isz, isz)), false, Color.WHITE)
	else:
		var text: String="%.1f"%me.final_cd if me.submitted else ("%d%%"%int(me.rage) if not ready_now else "✦")
		draw_string(ThemeDB.fallback_font,c+Vector2(-48,-2),text,HORIZONTAL_ALIGNMENT_CENTER,96,roundi((27 if ready_now else 20)*s),gold)
	draw_string(ThemeDB.fallback_font,c+Vector2(-52,22*s),"Chiêu cuối",HORIZONTAL_ALIGNMENT_CENTER,104,roundi(15*s),gold)
	if ready_now:
		_spark(c+Vector2(cos(_hud_clock*2.5),sin(_hud_clock*2.5))*(r+2.0),8.5*s,Color("fff099"),_hud_clock*4.0)

func _posture(origin:Vector2,width:float,side)->void:
	var pos:=origin+Vector2.DOWN*15.
	var ratio:float=side.posture/side.RULES.stun.max
	var color:=Color("ffca59").lerp(Color("ff5545"),smoothstep(.55,1.,ratio))
	if side.player.broken>0.: color=Color.WHITE
	draw_rect(Rect2(pos,Vector2(width,5)),Color("412d3d"))
	if ratio>0.: draw_rect(Rect2(pos,Vector2(width*ratio,5)),color)
	for i in range(1,4):
		draw_line(pos+Vector2(width*.25*i,0.),pos+Vector2(width*.25*i,5.),INK,2.)
	if ratio>0.:
		draw_string(ThemeDB.fallback_font,origin+Vector2(width-110.,0.),"Choáng %d%%"%roundi(100.*ratio),HORIZONTAL_ALIGNMENT_RIGHT,110,16,color)

func _spark(at:Vector2,r:float,c:Color,angle:float)->void:
	var x:=Vector2.RIGHT.rotated(angle)*r
	var y:=x.orthogonal()
	draw_colored_polygon(PackedVector2Array([at+x,at+(x+y)*.16,at+y,at+(y-x)*.16,at-x,at-(x+y)*.16,at-y,at+(x-y)*.16]),c)

func _readable(side)->void:
	if side.glint<=0. and side.alert_time<=0. and side.player.broken<=0.: return
	var cam:=get_viewport().get_camera_3d()
	if not cam or cam.is_position_behind(side.player.global_position): return
	var av=side.player.avatar
	if side.glint>0.:
		var spot:=cam.unproject_position(av.origin_for(3))
		var t:float=1.-side.glint/side.GLINT
		var r:=26.+20.*sin(PI*t)
		draw_circle(spot,r*.78,Color(1.,.13,.03,.21))
		_spark(spot,r*1.22,Color("ff4933"),.25*t)
		_spark(spot,r,Color("ffe861"),.25*t)
		_spark(spot,r*.60,Color.WHITE,.25*t)
	var head:Vector3=av.rig.global_transform*av.rig.get_bone_global_pose(av.joints.Head).origin
	var p:=cam.unproject_position(head+Vector3.UP*.32)
	if side.player.broken>0.:
		var phase:float=side.player.broken*6.
		draw_arc(p,28.,PI+.18+sin(phase)*.2,TAU-.18,28,Color("ffc35599"),1.5,true)
		for i in 5:
			var a:=phase+i*TAU/5.
			var at:=p+Vector2(cos(a)*34.,sin(a)*10.)
			if side.profile.id=="uit":
				draw_rect(Rect2(at,Vector2(14,4)),Color("d599ff"))
				draw_rect(Rect2(at+Vector2(-5,5),Vector2(9,3)),Color("7affff"))
			else: _spark(at,7.+2.*sin(a),Color("ffe477"),a)
	if side.alert_time>0.:
		p.y=maxf(48.,p.y-34.-28.*(.88-side.alert_time))
		p.x=clampf(p.x,138.,size.x-138.)-138.
		var ink:=Color("191032")
		var color:=Color("ffdb74") if side.player.broken>0. else Color.WHITE
		color.a=smoothstep(0.,.19,side.alert_time)
		ink.a=color.a
		draw_string_outline(ThemeDB.fallback_font,p,side.alert,HORIZONTAL_ALIGNMENT_CENTER,276,24,6,ink)
		draw_string(ThemeDB.fallback_font,p,side.alert,HORIZONTAL_ALIGNMENT_CENTER,276,24,color)


func _draw_trial_box() -> void:
	var list: Array = Meta.TRIALS.get(duel.profile.id, [])
	if duel.trial_index < 0 or duel.trial_index >= list.size():
		return
	var trial: Dictionary = list[duel.trial_index]
	var steps: Array = trial.steps
	var origin := Vector2(20.0, 276.0)
	var h := 46.0 + steps.size() * 24.0
	draw_rect(Rect2(origin, Vector2(268.0, h)), Color("07152ed8"))
	draw_rect(Rect2(origin, Vector2(268.0, h)), Color("62e0a1") if duel.trial_cleared else GLOW, false, 2.0)
	var header: String = ("✓ " if duel.trial_cleared else "") + trial.name
	draw_string(ThemeDB.fallback_font, origin + Vector2(12.0, 24.0), header, HORIZONTAL_ALIGNMENT_LEFT, 244.0, 17, Color("62e0a1") if duel.trial_cleared else Color("ffd97d"))
	for i in steps.size():
		var done: bool = duel.trial_cleared or i < duel.trial_step
		var active: bool = not duel.trial_cleared and i == duel.trial_step
		var tag: String = ("✓ " if done else ("› " if active else "· ")) + str(Meta.MOVE_LABELS[int(steps[i])])
		var col := Color("62e0a1") if done else (Color.WHITE if active else Color("8fa5c7"))
		draw_string(ThemeDB.fallback_font, origin + Vector2(16.0, 50.0 + i * 24.0), tag, HORIZONTAL_ALIGNMENT_LEFT, 240.0, 16, col)
