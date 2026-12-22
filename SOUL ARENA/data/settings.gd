extends RefCounted

const PATH := "user://settings.cfg"
const QUALITY_NAMES := ["Tự động", "Thấp", "Trung bình", "Cao"]
const SCALE_VALUES := [0.85, 1.0, 1.15]
const SCALE_NAMES := ["Nhỏ (85%)", "Chuẩn (100%)", "Lớn (115%)"]

static var _loaded := false
static var bgm_volume := 1.0
static var sfx_volume := 1.0
static var quality := 0 # 0=Auto, 1=Low, 2=Medium, 3=High
static var show_fps := false
static var button_scale := 1.0
static var hide_touch_on_kb := false
static var haptics := true

static func load_config() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	bgm_volume = clampf(float(cfg.get_value("audio", "bgm", 1.0)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx", 1.0)), 0.0, 1.0)
	quality = clampi(int(cfg.get_value("graphics", "quality", 0)), 0, 3)
	show_fps = bool(cfg.get_value("ui", "show_fps", false))
	var saved_scale := float(cfg.get_value("ui", "button_scale", 1.0))
	button_scale = clampf(saved_scale, 0.85, 1.15)
	hide_touch_on_kb = bool(cfg.get_value("ui", "hide_touch_on_kb", false))
	haptics = bool(cfg.get_value("feedback", "haptics", true))

static func save_config() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "bgm", bgm_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("graphics", "quality", quality)
	cfg.set_value("ui", "show_fps", show_fps)
	cfg.set_value("ui", "button_scale", button_scale)
	cfg.set_value("ui", "hide_touch_on_kb", hide_touch_on_kb)
	cfg.set_value("feedback", "haptics", haptics)
	cfg.save(PATH)

static func gain_db(base_db: float, linear: float) -> float:
	if linear <= 0.005:
		return -80.0
	return base_db + linear_to_db(linear)

static func scale_index() -> int:
	var best := 1
	var diff := 99.0
	for i in SCALE_VALUES.size():
		var d := absf(SCALE_VALUES[i] - button_scale)
		if d < diff:
			diff = d
			best = i
	return best
