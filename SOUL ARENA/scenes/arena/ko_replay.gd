extends CanvasLayer

# Instant KO Replay — records the final 4.0 seconds of combat at 30 Hz in a
# zero-allocation ring buffer and plays it back at 0.45x cinematic slow-motion!

const CAPACITY := 120
const SAMPLE_DT := 1.0 / 30.0
const PLAYBACK_SPEED := 0.45

var _p1_pos := PackedVector3Array()
var _p1_rot := PackedFloat32Array()
var _p1_h := PackedFloat32Array()
var _p2_pos := PackedVector3Array()
var _p2_rot := PackedFloat32Array()
var _p2_h := PackedFloat32Array()
var _p1_move := PackedInt32Array()
var _p1_phase := PackedFloat32Array()
var _p2_move := PackedInt32Array()
var _p2_phase := PackedFloat32Array()
var _head := 0
var _count := 0
var _accum := 0.0

var playing := false
var _play_cursor := 0.0
var _arena
var _on_done: Callable
var _saved_state := {}
var _overlay: Control


class _ReplayHud extends Control:
	var host
	func _draw() -> void:
		if host:
			host._draw_hud(self)


func _ready() -> void:
	layer = 48
	_alloc()
	_overlay = _ReplayHud.new()
	_overlay.host = self
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)
	visible = false
	set_process(false)


func _alloc() -> void:
	_p1_pos.resize(CAPACITY)
	_p1_rot.resize(CAPACITY)
	_p1_h.resize(CAPACITY)
	_p2_pos.resize(CAPACITY)
	_p2_rot.resize(CAPACITY)
	_p2_h.resize(CAPACITY)
	_p1_move.resize(CAPACITY)
	_p1_phase.resize(CAPACITY)
	_p2_move.resize(CAPACITY)
	_p2_phase.resize(CAPACITY)


func clear() -> void:
	stop(false)
	_head = 0
	_count = 0
	_accum = 0.0


func has_replay() -> bool:
	return _count >= 12


func record(duel, dt: float) -> void:
	if playing or not is_instance_valid(duel):
		return
	_accum += dt
	if _accum < SAMPLE_DT:
		return
	_accum = fmod(_accum, SAMPLE_DT)
	var i := _head
	_p1_pos[i] = duel.player.position
	_p1_rot[i] = duel.player.rotation.y
	_p1_h[i] = duel.player.height
	_p2_pos[i] = duel.rival.position
	_p2_rot[i] = duel.rival.rotation.y
	_p2_h[i] = duel.rival.height
	_p1_move[i] = duel.move_id if duel._kind >= 0 else -1
	_p1_phase[i] = clampf(duel._elapsed / maxf(0.01, duel._duration), 0.0, 1.0) if duel._kind >= 0 else 0.0
	_p2_move[i] = duel.cpu.move_id if duel.cpu._kind >= 0 else -1
	_p2_phase[i] = clampf(duel.cpu._elapsed / maxf(0.01, duel.cpu._duration), 0.0, 1.0) if duel.cpu._kind >= 0 else 0.0
	_head = (_head + 1) % CAPACITY
	_count = mini(CAPACITY, _count + 1)


func start_playback(arena_node, on_done: Callable) -> bool:
	if not has_replay() or not is_instance_valid(arena_node) or not is_instance_valid(arena_node.duel):
		return false
	_arena = arena_node
	_on_done = on_done
	var d = _arena.duel
	_saved_state = {
		"p1_pos": d.player.position,
		"p1_rot": d.player.rotation.y,
		"p2_pos": d.rival.position,
		"p2_rot": d.rival.rotation.y,
		"cam_pos": _arena.orbit.position,
		"cam_yaw": _arena.orbit.yaw,
		"cam_pitch": _arena.orbit.pitch,
		"cam_dist": _arena.orbit.gameplay_camera().position.z,
	}
	playing = true
	_play_cursor = 0.0
	visible = true
	set_process(true)
	_overlay.queue_redraw()
	return true


func stop(invoke_callback := true) -> void:
	if not playing:
		return
	playing = false
	visible = false
	set_process(false)
	if is_instance_valid(_arena) and is_instance_valid(_arena.duel) and not _saved_state.is_empty():
		var d = _arena.duel
		d.player.position = _saved_state.p1_pos
		d.player.rotation.y = _saved_state.p1_rot
		d.rival.position = _saved_state.p2_pos
		d.rival.rotation.y = _saved_state.p2_rot
		_arena.orbit.position = _saved_state.cam_pos
		_arena.orbit.yaw = _saved_state.cam_yaw
		_arena.orbit.pitch = _saved_state.cam_pitch
		_arena.orbit.gameplay_camera().position.z = _saved_state.cam_dist
		_arena.orbit._apply_rotation()
	_saved_state.clear()
	if invoke_callback and _on_done.is_valid():
		_on_done.call()


func _input(event: InputEvent) -> void:
	if not playing:
		return
	if event is InputEventScreenTouch and event.pressed:
		stop(true)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		stop(true)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER]:
		stop(true)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not playing or not is_instance_valid(_arena) or not is_instance_valid(_arena.duel):
		stop(true)
		return
	_play_cursor += (delta * PLAYBACK_SPEED) / SAMPLE_DT
	if _play_cursor >= float(_count - 1):
		stop(true)
		return
	var oldest := (_head - _count + CAPACITY) % CAPACITY
	var idx0 := floori(_play_cursor)
	var idx1 := mini(_count - 1, idx0 + 1)
	var frac := _play_cursor - float(idx0)
	var s0 := (oldest + idx0) % CAPACITY
	var s1 := (oldest + idx1) % CAPACITY
	var d = _arena.duel

	d.player.position = _p1_pos[s0].lerp(_p1_pos[s1], frac)
	d.player.rotation.y = lerp_angle(_p1_rot[s0], _p1_rot[s1], frac)
	d.rival.position = _p2_pos[s0].lerp(_p2_pos[s1], frac)
	d.rival.rotation.y = lerp_angle(_p2_rot[s0], _p2_rot[s1], frac)

	var m1 := _p1_move[s0]
	if m1 >= 0:
		d.player.avatar.perform(m1, lerpf(_p1_phase[s0], _p1_phase[s1], frac), 0.36)
	else:
		d.player.avatar.pose(0.0, lerpf(_p1_h[s0], _p1_h[s1], frac))
	var m2 := _p2_move[s0]
	if m2 >= 0:
		d.rival.avatar.perform(m2, lerpf(_p2_phase[s0], _p2_phase[s1], frac), 0.36)
	else:
		d.rival.avatar.pose(0.0, lerpf(_p2_h[s0], _p2_h[s1], frac))

	# Dramatic close-orbit cinematic slow-mo sweep tracking midpoint
	var mid: Vector3 = d.player.position.lerp(d.rival.position, 0.5) + Vector3(0.0, 1.15, 0.0)
	_arena.orbit.position = _arena.orbit.position.lerp(mid, clampf(delta * 6.0, 0.0, 1.0))
	_arena.orbit.yaw = wrapf(_arena.orbit.yaw + delta * 0.42, -PI, PI)
	_arena.orbit.pitch = lerpf(_arena.orbit.pitch, -0.14, clampf(delta * 4.0, 0.0, 1.0))
	_arena.orbit.gameplay_camera().position.z = lerpf(_arena.orbit.gameplay_camera().position.z, 3.65, clampf(delta * 4.0, 0.0, 1.0))
	_arena.orbit._apply_rotation()
	_overlay.queue_redraw()


func _draw_hud(c: Control) -> void:
	if not playing:
		return
	var sz := c.size
	var bar_h := sz.y * 0.095
	# Cinematic top & bottom letterbox bars
	c.draw_rect(Rect2(0.0, 0.0, sz.x, bar_h), Color(0.01, 0.02, 0.05, 0.92))
	c.draw_rect(Rect2(0.0, sz.y - bar_h, sz.x, bar_h), Color(0.01, 0.02, 0.05, 0.92))
	# Progress bar along bottom letterbox edge
	var pct := clampf(_play_cursor / maxf(1.0, float(_count - 1)), 0.0, 1.0)
	c.draw_rect(Rect2(0.0, sz.y - bar_h, sz.x * pct, 3.0), Color("ff5c5c"))
	# Blinking red REC / REPLAY pill
	var blink := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	var f := ThemeDB.fallback_font
	c.draw_circle(Vector2(38.0, bar_h * 0.5), 7.0, Color(1.0, 0.25, 0.25, 0.45 + 0.55 * blink))
	c.draw_string(f, Vector2(56.0, bar_h * 0.5 + 8.0), "REPLAY  ·  0.45×  ·  PHA KẾT LIỄU K.O.", HORIZONTAL_ALIGNMENT_LEFT, 520.0, 22, Color("fff3d4"))
	c.draw_string(f, Vector2(sz.x - 320.0, sz.y - bar_h * 0.5 + 7.0), "Chạm màn hình để quay lại", HORIZONTAL_ALIGNMENT_RIGHT, 290.0, 18, Color("a9c4e6"))
