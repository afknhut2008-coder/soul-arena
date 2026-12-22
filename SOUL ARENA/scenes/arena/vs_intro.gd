extends CanvasLayer

# Dramatic 1.45s Fighting-Game "VS" Clash Screen (Guilty Gear / Street Fighter 6 style).
# Renders animated speedline shader backdrop, split-screen anime portraits, angled
# school nameplate ribbons, and a glowing metallic diamond-slash VS burst.

const ArtPack = preload("res://data/art_pack.gd")

var _active := false
var _elapsed := 0.0
const DURATION := 1.45
var _left_color := Color("45b4ff")
var _right_color := Color("f5b96e")
var _left_name := ""
var _right_name := ""
var _left_sub := ""
var _right_sub := ""
var _left_tex: Texture2D
var _right_tex: Texture2D
var _bg_rect: ColorRect
var _bg_mat: ShaderMaterial
var _canvas: Control


class _Drawer extends Control:
	var host
	func _draw() -> void:
		if host:
			host._render(self)


func _ready() -> void:
	layer = 45
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_mat = ShaderMaterial.new()
	_bg_mat.shader = preload("res://scenes/arena/vs_clash.gdshader")
	_bg_rect.material = _bg_mat
	add_child(_bg_rect)
	_canvas = _Drawer.new()
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_canvas.host = self
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	visible = false
	set_process(false)


func play(left_profile: Dictionary, right_profile: Dictionary, boss_label := "") -> void:
	if DisplayServer.get_name() == "headless":
		return
	_left_color = left_profile.color
	_right_color = Color("ffd166") if not boss_label.is_empty() else right_profile.color
	_left_name = left_profile.school
	_left_sub = left_profile.name
	_right_name = "BOSS" if not boss_label.is_empty() else right_profile.school
	_right_sub = boss_label if not boss_label.is_empty() else right_profile.name
	_left_tex = ArtPack.portrait(left_profile.id)
	_right_tex = ArtPack.portrait("boss") if not boss_label.is_empty() else ArtPack.portrait(right_profile.id)
	_elapsed = 0.0
	_active = true
	visible = true
	set_process(true)
	_sync_shader()
	_canvas.queue_redraw()


func stop() -> void:
	_active = false
	visible = false
	set_process(false)


func _sync_shader() -> void:
	if not is_instance_valid(_bg_mat):
		return
	var t := clampf(_elapsed / DURATION, 0.0, 1.0)
	var enter := smoothstep(0.0, 0.16, t)
	var fade := 1.0 - smoothstep(0.76, 1.0, t)
	var impact := exp(-pow((t - 0.18) * 14.0, 2.0))
	_bg_mat.set_shader_parameter("left_col", _left_color)
	_bg_mat.set_shader_parameter("right_col", _right_color)
	_bg_mat.set_shader_parameter("time_sec", _elapsed)
	_bg_mat.set_shader_parameter("fade", fade)
	_bg_mat.set_shader_parameter("impact", impact)
	_bg_mat.set_shader_parameter("slide_norm", (1.0 - enter) * 0.42)


func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta
	if _elapsed >= DURATION:
		stop()
		return
	_sync_shader()
	_canvas.queue_redraw()


func _render(c: Control) -> void:
	var sz := c.size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return
	_sync_shader()
	var t := clampf(_elapsed / DURATION, 0.0, 1.0)
	var enter := smoothstep(0.0, 0.16, t)
	var fade := 1.0 - smoothstep(0.76, 1.0, t)
	var impact := exp(-pow((t - 0.18) * 14.0, 2.0))
	var slide := (1.0 - enter) * sz.x * 0.45
	var skew := sz.x * 0.07
	var mid := sz.x * 0.5
	var band_top := sz.y * 0.14
	var band_bot := sz.y * 0.86

	# Draw anime splash portraits with dark kinetic rim silhouette + slam scale bounce!
	var pop := 1.0 + 0.055 * impact
	var p_h := (band_bot - band_top) * 1.02 * pop
	if _left_tex != null:
		var aspect := float(_left_tex.get_width()) / maxf(1.0, float(_left_tex.get_height()))
		var p_w := minf(sz.x * 0.45, p_h * aspect)
		var pos := Vector2(sz.x * 0.24 - p_w * 0.5 - slide, band_bot - p_h)
		c.draw_texture_rect(_left_tex, Rect2(pos + Vector2(-10.0, 4.0), Vector2(p_w, p_h)), false, Color(_left_color.r * 0.25, _left_color.g * 0.25, _left_color.b * 0.35, 0.55 * fade))
		c.draw_texture_rect(_left_tex, Rect2(pos, Vector2(p_w, p_h)), false, Color(1.0, 1.0, 1.0, fade))
	if _right_tex != null:
		var aspect := float(_right_tex.get_width()) / maxf(1.0, float(_right_tex.get_height()))
		var p_w := minf(sz.x * 0.45, p_h * aspect)
		var pos := Vector2(sz.x * 0.76 - p_w * 0.5 + slide, band_bot - p_h)
		c.draw_texture_rect(_right_tex, Rect2(pos + Vector2(10.0, 4.0), Vector2(p_w, p_h)), false, Color(_right_color.r * 0.25, _right_color.g * 0.25, _right_color.b * 0.35, 0.55 * fade))
		c.draw_texture_rect(_right_tex, Rect2(pos, Vector2(p_w, p_h)), false, Color(1.0, 1.0, 1.0, fade))

	# Crisp outer metallic trim lines + diagonal plasma divider
	c.draw_line(Vector2(0.0, band_top), Vector2(sz.x, band_top), Color(_left_color.lerp(Color.WHITE, 0.35), 0.92 * fade), 3.5, true)
	c.draw_line(Vector2(0.0, band_bot), Vector2(sz.x, band_bot), Color(_right_color.lerp(Color.WHITE, 0.35), 0.92 * fade), 3.5, true)
	c.draw_line(Vector2(mid + skew, band_top - 26.0), Vector2(mid - skew, band_bot + 26.0), Color(1.0, 0.97, 0.86, (0.9 + 0.1 * impact) * fade), 5.0 + 8.0 * impact, true)

	# Guilty Gear style skewed nameplate ribbons behind school names
	var f := ThemeDB.fallback_font
	var l_ribbon := PackedVector2Array([
		Vector2(-slide, band_bot - 108.0),
		Vector2(sz.x * 0.38 - slide, band_bot - 108.0),
		Vector2(sz.x * 0.35 - slide, band_bot - 10.0),
		Vector2(-slide, band_bot - 10.0),
	])
	c.draw_colored_polygon(l_ribbon, Color(0.03, 0.06, 0.14, 0.80 * fade))
	c.draw_line(Vector2(14.0 - slide, band_bot - 102.0), Vector2(6.0 - slide, band_bot - 16.0), Color(_left_color, 0.95 * fade), 7.0, true)
	c.draw_string_outline(f, Vector2(36.0 - slide, band_bot - 52.0), _left_name, HORIZONTAL_ALIGNMENT_LEFT, mid - 80.0, 52, 10, Color(0.02, 0.05, 0.12, fade))
	c.draw_string(f, Vector2(36.0 - slide, band_bot - 52.0), _left_name, HORIZONTAL_ALIGNMENT_LEFT, mid - 80.0, 52, Color(_left_color.lerp(Color.WHITE, 0.38), fade))
	c.draw_string_outline(f, Vector2(38.0 - slide, band_bot - 22.0), _left_sub, HORIZONTAL_ALIGNMENT_LEFT, mid - 80.0, 22, 6, Color(0.02, 0.05, 0.12, fade))
	c.draw_string(f, Vector2(38.0 - slide, band_bot - 22.0), _left_sub, HORIZONTAL_ALIGNMENT_LEFT, mid - 80.0, 22, Color(0.92, 0.96, 1.0, fade))

	var r_ribbon := PackedVector2Array([
		Vector2(sz.x * 0.65 + slide, band_top + 10.0),
		Vector2(sz.x + slide, band_top + 10.0),
		Vector2(sz.x + slide, band_top + 108.0),
		Vector2(sz.x * 0.62 + slide, band_top + 108.0),
	])
	c.draw_colored_polygon(r_ribbon, Color(0.03, 0.06, 0.14, 0.80 * fade))
	c.draw_line(Vector2(sz.x - 14.0 + slide, band_top + 16.0), Vector2(sz.x - 6.0 + slide, band_top + 102.0), Color(_right_color, 0.95 * fade), 7.0, true)
	c.draw_string_outline(f, Vector2(mid + 36.0 + slide, band_top + 66.0), _right_name, HORIZONTAL_ALIGNMENT_RIGHT, mid - 72.0, 52, 10, Color(0.02, 0.05, 0.12, fade))
	c.draw_string(f, Vector2(mid + 36.0 + slide, band_top + 66.0), _right_name, HORIZONTAL_ALIGNMENT_RIGHT, mid - 72.0, 52, Color(_right_color.lerp(Color.WHITE, 0.38), fade))
	c.draw_string_outline(f, Vector2(mid + 36.0 + slide, band_top + 96.0), _right_sub, HORIZONTAL_ALIGNMENT_RIGHT, mid - 72.0, 22, 6, Color(0.02, 0.05, 0.12, fade))
	c.draw_string(f, Vector2(mid + 36.0 + slide, band_top + 96.0), _right_sub, HORIZONTAL_ALIGNMENT_RIGHT, mid - 72.0, 22, Color(0.92, 0.96, 1.0, fade))

	# Center metallic Diamond-Slash VS Emblem (auto-uses ArtPack.vs_emblem() if supplied!)
	var ctr := Vector2(mid, sz.y * 0.5)
	var vs_scale := 1.0 + 0.42 * impact
	var r_out := 66.0 * vs_scale
	if t > 0.14 and t < 0.55:
		var ring_t := clampf((t - 0.14) / 0.41, 0.0, 1.0)
		var ring_r := lerpf(42.0, 195.0, smoothstep(0.0, 1.0, ring_t))
		c.draw_arc(ctr, ring_r, 0.0, TAU, 48, Color(1.0, 0.94, 0.68, (1.0 - ring_t) * 0.85 * fade), 4.5 * (1.0 - ring_t * 0.6), true)
	var vs_tex := ArtPack.vs_emblem()
	if vs_tex != null:
		var vw := 210.0 * vs_scale
		var vh := vw / maxf(0.4, float(vs_tex.get_width()) / maxf(1.0, float(vs_tex.get_height())))
		c.draw_texture_rect(vs_tex, Rect2(ctr - Vector2(vw, vh) * 0.5, Vector2(vw, vh)), false, Color(1.0, 1.0, 1.0, fade))
	else:
		var dia_outer := PackedVector2Array([
			ctr + Vector2(0.0, -r_out * 1.12),
			ctr + Vector2(r_out * 1.24, 0.0),
			ctr + Vector2(0.0, r_out * 1.12),
			ctr + Vector2(-r_out * 1.24, 0.0),
		])
		var dia_inner := PackedVector2Array([
			ctr + Vector2(0.0, -r_out * 0.92),
			ctr + Vector2(r_out * 1.02, 0.0),
			ctr + Vector2(0.0, r_out * 0.92),
			ctr + Vector2(-r_out * 1.02, 0.0),
		])
		c.draw_colored_polygon(dia_outer, Color(1.0, 0.86, 0.42, 0.92 * fade))
		c.draw_colored_polygon(dia_inner, Color(0.04, 0.08, 0.18, 0.96 * fade))
		c.draw_line(ctr + Vector2(-r_out * 1.75, r_out * 0.32), ctr + Vector2(r_out * 1.75, -r_out * 0.32), Color(0.45, 0.88, 1.0, (0.45 + 0.55 * impact) * fade), 3.0, true)
		var vs_size := roundi(76.0 * vs_scale)
		var vs_pos := Vector2(mid - 110.0, sz.y * 0.5 + vs_size * 0.35)
		c.draw_string_outline(f, vs_pos + Vector2(0.0, 4.0), "VS", HORIZONTAL_ALIGNMENT_CENTER, 220.0, vs_size, 16, Color(0.02, 0.05, 0.12, fade))
		c.draw_string_outline(f, vs_pos, "VS", HORIZONTAL_ALIGNMENT_CENTER, 220.0, vs_size, 8, Color(0.95, 0.58, 0.12, fade))
		c.draw_string(f, vs_pos, "VS", HORIZONTAL_ALIGNMENT_CENTER, 220.0, vs_size, Color(1.0, 0.97, 0.80, fade))
