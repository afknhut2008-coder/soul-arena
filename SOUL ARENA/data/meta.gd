extends RefCounted

const PROGRESS_PATH := "user://progress.cfg"

const STAGES := [
	{"id": 0, "name": "Đêm Đô thị", "desc": "Sân thượng neon · Ánh trăng"},
	{"id": 1, "name": "Hoàng hôn Hồ Đá", "desc": "Làng Đại học · Chiều tà vàng cam"},
	{"id": 2, "name": "Hội trường Cyber", "desc": "Đấu trường số · Bảng điểm 3D"},
	{"id": 3, "name": "Quảng trường BK.B6", "desc": "HCMUT Cơ sở Dĩ An · Nắng ban ngày"},
	{"id": 4, "name": "Nhà Thi Đấu Đa Năng", "desc": "HCMUT Dĩ An · Sân gỗ bóng rổ trong nhà"},
]

const PERKS := [
	{"id": 0, "name": "Tiêu chuẩn", "desc": "Cân bằng gốc chuẩn thi đấu 1v1"},
	{"id": 1, "name": "Cà phê Sữa Đá", "desc": "+20% hồi Năng lượng · +10% nhận Choáng"},
	{"id": 2, "name": "Qua Môn Thần Chưởng", "desc": "+30 ms Parry & Né · −5% ST Thường"},
	{"id": 3, "name": "Ôn Tủ Trúng Đề", "desc": "+10% ST Mạnh & Cuối · +10% hồi kỹ năng"},
]

const SKINS := [
	{"id": 0, "name": "Polo Gốc", "desc": "Đồng phục chính thức của trường"},
	{"id": 1, "name": "Thể Dục", "desc": "Trang phục năng động · Mở sẵn"},
	{"id": 2, "name": "Lễ Phục Hoàng Kim", "desc": "Đen ánh kim · Thắng Bảo Vệ Khóa Luận để mở"},
]

# Combo trials per school. Move IDs: 0,1,2=Light1-3, 3=Heavy, 4=Skill1, 5=Skill2, 6=Ultimate
const MOVE_LABELS := ["Thường 1", "Thường 2", "Thường 3", "Mạnh", "Chiêu 1", "Chiêu 2", "Chiêu cuối"]

const TRIALS := {
	"hcmut": [
		{"name": "Cơ bản · Chuỗi Vector", "steps": [0, 1, 2, 3]},
		{"name": "Trung cấp · Chấn Động", "steps": [0, 1, 4]},
		{"name": "Nâng cao · Đồ Án Cơ Khí", "steps": [5, 3, 6]},
	],
	"ussh": [
		{"name": "Cơ bản · Tứ Tuyệt Bút", "steps": [0, 1, 2, 3]},
		{"name": "Trung cấp · Ấn Thư Phong", "steps": [0, 1, 4]},
		{"name": "Nâng cao · Thiên Thu", "steps": [0, 3, 6]},
	],
	"hcmus": [
		{"name": "Cơ bản · Quang Phổ", "steps": [0, 1, 2, 3]},
		{"name": "Trung cấp · Hội Tụ", "steps": [0, 1, 4]},
		{"name": "Nâng cao · Hố Đen Kỳ Dị", "steps": [5, 4, 6]},
	],
	"uit": [
		{"name": "Cơ bản · Biên Dịch Nhanh", "steps": [0, 1, 2, 3]},
		{"name": "Trung cấp · Xung Liên Hoàn", "steps": [0, 1, 4]},
		{"name": "Nâng cao · Màn Hình Xanh", "steps": [5, 3, 6]},
	],
	"uth": [
		{"name": "Cơ bản · Dây Chuyền Cảng", "steps": [0, 1, 2, 3]},
		{"name": "Trung cấp · Lao Cao Tốc", "steps": [0, 1, 4]},
		{"name": "Nâng cao · Thả & Nổ Container", "steps": [5, 4, 6]},
	],
	"uel": [
		{"name": "Cơ bản · Sóng Nến Tăng", "steps": [0, 1, 2, 3]},
		{"name": "Trung cấp · Phiên Bùng Nổ", "steps": [0, 1, 4]},
		{"name": "Nâng cao · Vi Phạm Hợp Đồng", "steps": [5, 3, 6]},
	],
}

const QUOTES := {
	"hcmut": {
		"intro": "Đo lực xong rồi — chuẩn bị nghiệm thu nhé!",
		"win": "Đạt chuẩn kỹ thuật! Chấm 10 điểm thực hành.",
	},
	"ussh": {
		"intro": "Mực đã mài xong, để tôi viết kết bài cho bạn.",
		"win": "Văn hay chữ tốt — kết thúc gọn gàng!",
	},
	"hcmus": {
		"intro": "Xác suất bạn né được bài toán này chỉ còn 3%.",
		"win": "Định lý đã được chứng minh hoàn hảo.",
	},
	"uit": {
		"intro": "Build xanh rồi — chuẩn bị nhận Blue Screen đi!",
		"win": "0 bug, 0 warning. GG EZ!",
	},
	"uth": {
		"intro": "Đơn hàng đã chốt tuyến — chuẩn bị nhận Container hỏa tốc!",
		"win": "Thông quan đúng hạn — giao hàng chuẩn từng giây!",
	},
	"uel": {
		"intro": "Thị trường mở phiên — mời bạn đối chất trước Cán Cân Công Lý.",
		"win": "Đáo hạn lãi kép — phán quyết chung thẩm thuộc về UEL!",
	},
	"boss": {
		"intro": "HỘI ĐỒNG CHẤM ĐỒ ÁN: Trình bày bảo vệ ngay!",
		"win": "Hội đồng bảo lưu kết quả — hẹn kỳ sau bảo vệ lại.",
	},
}

const SURVIVAL_CARDS := [
	{"id": "vamp_ult", "name": "Hút Máu Đồ Án", "tag": "HỒI PHỤC", "desc": "Chiêu Cuối hồi HP bằng 40% sát thương gây ra", "color": Color("ff6b9d")},
	{"id": "thunder_heavy", "name": "Đòn Mạnh Gọi Sét", "tag": "BÙNG NỔ", "desc": "Đòn Mạnh gây thêm +22 sát thương & +15 Choáng", "color": Color("51daff")},
	{"id": "parry_heal", "name": "Phản Đòn Tái Tạo", "tag": "PHẢN CÔNG", "desc": "Mỗi lần Phản đòn chuẩn hồi ngay +140 HP & +15% Nộ", "color": Color("62e0a1")},
	{"id": "combo_fury", "name": "Cuồng Nộ Liên Hoàn", "tag": "SÁT THƯƠNG", "desc": "+14% sát thương toàn bộ đòn đánh (cộng dồn)", "color": Color("ff976c")},
	{"id": "turbo_cd", "name": "Tăng Tốc Tư Duy", "tag": "KỸ NĂNG", "desc": "Giảm 30% hồi chiêu Kỹ năng & +25% hồi Năng lượng", "color": Color("b798ff")},
	{"id": "vitality", "name": "Thể Lực Xuyên Đêm", "tag": "SINH TỒN", "desc": "+180 Máu tối đa & hồi ngay +260 HP lập tức", "color": Color("ffd97d")},
	{"id": "rage_start", "name": "Bùng Nổ Nhập Trận", "tag": "CHIÊU CUỐI", "desc": "Khởi đầu mỗi ải tiếp theo với +55% Nộ sẵn sàng", "color": Color("ffb347")},
	{"id": "iron_guard", "name": "Giáp Tinh Thần", "tag": "PHÒNG THỦ", "desc": "Giảm 22% sát thương nhận vào & +15% tốc độ chạy", "color": Color("00e8b2")},
]

static var _loaded := false
static var gold_unlocked := false
static var arcade_ranks: Dictionary = {} # school_id -> "S"/"A"/"B"/"C"
static var arcade_times: Dictionary = {} # school_id -> float seconds
static var cleared_trials: Dictionary = {} # "school_id:idx" -> true
static var survival_best: Dictionary = {} # school_id -> int best waves cleared

static func load_progress() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(PROGRESS_PATH) != OK:
		return
	gold_unlocked = bool(cfg.get_value("unlocks", "gold_skin", false))
	arcade_ranks = cfg.get_value("arcade", "ranks", {})
	arcade_times = cfg.get_value("arcade", "times", {})
	cleared_trials = cfg.get_value("trials", "cleared", {})
	survival_best = cfg.get_value("survival", "best", {})

static func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("unlocks", "gold_skin", gold_unlocked)
	cfg.set_value("arcade", "ranks", arcade_ranks)
	cfg.set_value("arcade", "times", arcade_times)
	cfg.set_value("trials", "cleared", cleared_trials)
	cfg.set_value("survival", "best", survival_best)
	cfg.save(PROGRESS_PATH)

static func record_survival_wave(school_id: String, wave: int) -> int:
	load_progress()
	var old_best := int(survival_best.get(school_id, 0))
	if wave > old_best:
		survival_best[school_id] = wave
		save_progress()
		return wave
	return old_best

static func draft_survival_cards(rng: RandomNumberGenerator, count := 3) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for c in SURVIVAL_CARDS:
		pool.append(c)
	var picked: Array[Dictionary] = []
	while picked.size() < count and not pool.is_empty():
		var idx := rng.randi() % pool.size()
		picked.append(pool[idx])
		pool.remove_at(idx)
	return picked

static func mark_trial_cleared(school_id: String, idx: int) -> void:
	load_progress()
	cleared_trials["%s:%d" % [school_id, idx]] = true
	save_progress()

static func is_trial_cleared(school_id: String, idx: int) -> bool:
	load_progress()
	return bool(cleared_trials.get("%s:%d" % [school_id, idx], false))

static func trial_clear_count(school_id: String) -> int:
	var total := 0
	for i in TRIALS.get(school_id, []).size():
		if is_trial_cleared(school_id, i):
			total += 1
	return total

static func record_arcade_clear(school_id: String, total_time: float, avg_hp_ratio: float, total_parries: int, total_breaks: int) -> String:
	load_progress()
	gold_unlocked = true
	var score := avg_hp_ratio * 60.0 + float(mini(8, total_parries)) * 4.5 + float(mini(5, total_breaks)) * 4.0 + clampf((300.0 - total_time) * 0.14, 0.0, 24.0)
	var rank := "C"
	if score >= 80.0:
		rank = "S"
	elif score >= 62.0:
		rank = "A"
	elif score >= 45.0:
		rank = "B"
	var order := {"S": 4, "A": 3, "B": 2, "C": 1}
	var old_rank: String = str(arcade_ranks.get(school_id, ""))
	if order.get(rank, 0) > order.get(old_rank, 0):
		arcade_ranks[school_id] = rank
	var old_time: float = float(arcade_times.get(school_id, 9999.0))
	if total_time < old_time:
		arcade_times[school_id] = snappedf(total_time, 0.1)
	save_progress()
	return rank

static func compute_badges(local_side, enemy_side, won: bool, elapsed: float) -> Array[String]:
	var badges: Array[String] = []
	if won and local_side.hp >= local_side.MAX_HP:
		badges.append("Thủ Khoa Tuyệt Đối")
	if won and local_side.deadline:
		badges.append("Lật Kèo Deadline")
	elif won and local_side.hp >= roundi(local_side.MAX_HP * 0.7):
		badges.append("Out Trình")
	if local_side.parries >= 2:
		badges.append("Thánh Phản Đòn")
	if local_side.perfect_dodges >= 2:
		badges.append("Bóng Ma Né Chiêu")
	if local_side.guard_breaks >= 2:
		badges.append("Đập Vỡ Giáp")
	if local_side.best_combo >= 6:
		badges.append("Tay Nhanh Hơn Não")
	if won and elapsed > 0.0 and elapsed < 35.0:
		badges.append("Kết Liễu Chớp Nhoáng")
	if badges.is_empty():
		badges.append("Quyết Đấu Bền Bỉ" if won else "Sẵn Sàng Phục Thù")
	if badges.size() > 3:
		badges.resize(3)
	return badges

static func step_text(steps: Array) -> String:
	var parts: Array[String] = []
	for m in steps:
		parts.append(MOVE_LABELS[clampi(int(m), 0, MOVE_LABELS.size() - 1)])
	return " → ".join(parts)
