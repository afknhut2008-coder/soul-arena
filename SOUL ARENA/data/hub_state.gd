extends RefCounted

const Meta = preload("res://data/meta.gd")
const Roster = preload("res://data/roster.gd")

const SAVE_PATH := "user://hub_state.cfg"

const GEAR_SLOTS := [
	{"id": "weapon", "name": "Vũ Khí Đặc Trưng", "stat": "Sát thương", "cp": 48, "desc": "Tăng uy lực đòn đánh & hào quang 3D khi đạt +5/+8"},
	{"id": "uniform", "name": "Áo Đồng Phục", "stat": "Sinh lực", "cp": 36, "desc": "Tăng sức bền và Lực chiến tổng"},
	{"id": "bag", "name": "Balo Sinh Viên", "stat": "Nộ & Năng lượng", "cp": 32, "desc": "Tăng khả năng tích Nộ & phục hồi"},
	{"id": "card", "name": "Thẻ Sinh Viên ĐHQG", "stat": "Phòng thủ", "cp": 28, "desc": "Giảm áp lực choáng & mở uy tín học thuật"},
]

const PETS := [
	{"id": "cat", "name": "Mèo Mướp KTX", "rarity": "R", "cost_coins": 0, "cost_gems": 0, "cp": 90, "bonus": "+10% Xu sau mỗi trận", "color": Color("ffb86b"), "desc": "Hoàng thượng ký túc xá, cực thân thiện với sinh viên."},
	{"id": "duck", "name": "Vịt Vàng Hồ Đá", "rarity": "SR", "cost_coins": 1200, "cost_gems": 0, "cp": 150, "bonus": "+20% tốc độ AFK Hồ Đá", "color": Color("ffd95c"), "desc": "Linh vật bờ Hồ Đá, mang lại bình yên mùa thi."},
	{"id": "owl", "name": "Cú Đêm Deadline", "rarity": "SR", "cost_coins": 0, "cost_gems": 120, "cp": 195, "bonus": "+15% EXP sau mỗi trận", "color": Color("b896ff"), "desc": "Chuyên gia thức trắng đêm chạy đồ án cùng chủ."},
	{"id": "drone", "name": "Drone Bách Khoa", "rarity": "SSR", "cost_coins": 2800, "cost_gems": 80, "cp": 270, "bonus": "+8% tỉ lệ đập đồ Xưởng Lab", "color": Color("54d9ff"), "desc": "Thiết bị bay không người lái tự chế từ FabLab."},
	{"id": "dragon", "name": "Rồng Học Bổng", "rarity": "UR", "cost_coins": 0, "cost_gems": 320, "cp": 420, "bonus": "+25% Xu & EXP toàn bộ chế độ", "color": Color("ff7676"), "desc": "Truyền thuyết GPA 4.0 xuất hiện mỗi mùa xét học bổng."},
]

const EXPEDITION_STAGES := [
	{"idx": 0, "school_idx": 0, "stage": 0, "hard": false, "name": "Chặng 1 · Cơ sở Dĩ An (HCMUT)", "boss": "Bách Khoa · Tòa H6", "rec_cp": 480, "coins": 420, "gems": 25, "stones": 3},
	{"idx": 1, "school_idx": 1, "stage": 1, "hard": false, "name": "Chặng 2 · Đại lộ Nhân Văn (USSH)", "boss": "Nhân Văn · Hội trường", "rec_cp": 560, "coins": 520, "gems": 30, "stones": 4},
	{"idx": 2, "school_idx": 2, "stage": 1, "hard": false, "name": "Chặng 3 · Viện Tự Nhiên (HCMUS)", "boss": "KHTN · Phòng Thí Nghiệm", "rec_cp": 660, "coins": 640, "gems": 35, "stones": 5},
	{"idx": 3, "school_idx": 3, "stage": 2, "hard": true, "name": "Chặng 4 · Khu Công Nghệ Cao (UIT)", "boss": "UIT · Phòng Máy Chủ", "rec_cp": 780, "coins": 780, "gems": 45, "stones": 6},
	{"idx": 4, "school_idx": 4, "stage": 0, "hard": true, "name": "Chặng 5 · Tuyến Cảng Cát Lái (UTH)", "boss": "UTH · Bến Container", "rec_cp": 920, "coins": 940, "gems": 55, "stones": 7},
	{"idx": 5, "school_idx": 5, "stage": 2, "hard": true, "name": "Chặng 6 · Quốc lộ 1K (UEL)", "boss": "UEL · Sàn Giao Dịch", "rec_cp": 1100, "coins": 1200, "gems": 80, "stones": 10},
]

const DAILY_QUESTS := [
	{"id": "play_match", "title": "Giao hữu tại Nhà Văn Hóa", "desc": "Hoàn thành 1 trận đấu 3D bất kỳ", "goal": 1, "coins": 320, "gems": 15, "exp": 30, "stones": 2},
	{"id": "win_match", "title": "Chiến thắng Đấu Trường", "desc": "Giành chiến thắng 1 trận bất kỳ", "goal": 1, "coins": 480, "gems": 25, "exp": 45, "stones": 3},
	{"id": "claim_hoda", "title": "Hóng gió bờ Hồ Đá", "desc": "Thu hoạch thưởng AFK Hồ Đá 1 lần", "goal": 1, "coins": 260, "gems": 10, "exp": 25, "stones": 1},
	{"id": "enhance_gear", "title": "Độ đồ tại Xưởng Lab", "desc": "Cường hóa trang bị 1 lần", "goal": 1, "coins": 360, "gems": 20, "exp": 35, "stones": 2},
	{"id": "buy_market", "title": "Dạo Chợ Đêm Làng ĐH", "desc": "Mua 1 vật phẩm tại Chợ Đêm", "goal": 1, "coins": 300, "gems": 20, "exp": 25, "stones": 2},
	{"id": "play_special", "title": "Thử sức Liên Minh / Sinh Tồn", "desc": "Chơi 1 trận Sinh Tồn, 2v2 Tag hoặc Viễn Chinh", "goal": 1, "coins": 550, "gems": 35, "exp": 55, "stones": 4},
]

const MARKET_ITEMS := [
	{"id": "stones_pack", "name": "Túi 5 Đá Cường Hóa", "desc": "Nguyên liệu nâng cấp trang bị tại Xưởng Lab", "price_coins": 320, "price_gems": 0, "reward": {"stones": 5}},
	{"id": "exp_book", "name": "Đề Cương Ôn Tủ (+120 EXP)", "desc": "Nhận ngay 120 EXP tăng Cấp Sinh Viên", "price_coins": 450, "price_gems": 0, "reward": {"exp": 120}},
	{"id": "coffee_afk", "name": "Cà Phê Sữa Đá (+2h AFK)", "desc": "Nhận ngay 2 giờ Xu & EXP Hồ Đá tức thì", "price_coins": 0, "price_gems": 25, "reward": {"afk_hours": 2}},
	{"id": "mega_stones", "name": "Rương 15 Đá Cường Hóa", "desc": "Gói ưu đãi cực hời cho dân đập đồ", "price_coins": 0, "price_gems": 45, "reward": {"stones": 15}},
	{"id": "coin_bag", "name": "Bao Lì Xì Học Bổng (+1.500 Xu)", "desc": "Đổi Ngọc lấy Xu Căn Tin nhanh", "price_coins": 0, "price_gems": 30, "reward": {"coins": 1500}},
	{"id": "gold_unlock", "name": "Vé Mở Lễ Phục Hoàng Kim", "desc": "Mở khóa ngay ngoại trang Hoàng Kim cho 6 trường", "price_coins": 0, "price_gems": 220, "reward": {"gold_skin": true}},
]

static var _loaded := false
static var player_id := ""
static var player_name := "Tân Sinh Viên"
static var level := 1
static var exp := 0
static var coins := 500
static var gems := 60
static var stones := 6
static var club_school := 0
static var club_checkin_date := ""
static var school_scores: Dictionary = {"hcmut": 0, "ussh": 0, "hcmus": 0, "uit": 0, "uth": 0, "uel": 0}

static var gear_levels: Dictionary = {"weapon": 1, "uniform": 1, "bag": 0, "card": 0}
static var owned_pets: Array = ["cat"]
static var pet_levels: Dictionary = {"cat": 1}
static var active_pet := "cat"

static var hoda_last_unix: int = 0
static var fishing_date := ""
static var fishing_left := 3
static var dkhp_date := ""
static var dkhp_left := 2
static var lab_date := ""
static var lab_left := 3
static var cafe_buff_id := "" # "" | "rage" | "coins"
static var cafe_buff_matches := 0
static var expedition_stars: Dictionary = {} # stage_idx_str -> 1..3
static var quest_date := ""
static var quest_progress: Dictionary = {}
static var quest_claimed: Dictionary = {}
static var market_date := ""
static var market_bought: Dictionary = {}

static var mails: Array = []
static var chat_log: Array = [] # Array of {"tab": "sys"|"world", "text": String}
static var total_wins := 0
static var total_matches := 0

# Live Online Lobby state (synced via Cloudflare Durable Object — 100% real players only!)
static var online_connected := false
static var online_count := 1
static var lobby_ping_ms := -1
static var online_board: Array = []


static func load_state() -> void:
	if _loaded:
		return
	_loaded = true
	Meta.load_progress()
	var now_unix := int(Time.get_unix_time_from_system())
	var today := Time.get_date_string_from_system()
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		player_id = str(cfg.get_value("profile", "id", ""))
		player_name = str(cfg.get_value("profile", "name", "Tân Sinh Viên"))
		level = maxi(1, int(cfg.get_value("profile", "level", 1)))
		exp = maxi(0, int(cfg.get_value("profile", "exp", 0)))
		coins = maxi(0, int(cfg.get_value("economy", "coins", 500)))
		gems = maxi(0, int(cfg.get_value("economy", "gems", 60)))
		stones = maxi(0, int(cfg.get_value("economy", "stones", 6)))
		club_school = clampi(int(cfg.get_value("club", "school", 0)), 0, Roster.FIGHTERS.size() - 1)
		club_checkin_date = str(cfg.get_value("club", "checkin_date", ""))
		var saved_scores = cfg.get_value("club", "scores_real_v1", null)
		if saved_scores is Dictionary and not saved_scores.is_empty():
			school_scores = saved_scores
		else:
			school_scores = {"hcmut": 0, "ussh": 0, "hcmus": 0, "uit": 0, "uth": 0, "uel": 0}
		var saved_gear = cfg.get_value("gear", "levels", null)
		if saved_gear is Dictionary:
			for slot in GEAR_SLOTS:
				gear_levels[slot.id] = int(saved_gear.get(slot.id, gear_levels.get(slot.id, 0)))
		var saved_pets = cfg.get_value("pet", "owned", null)
		if saved_pets is Array and not saved_pets.is_empty():
			owned_pets = saved_pets
		var saved_plv = cfg.get_value("pet", "levels", null)
		if saved_plv is Dictionary:
			pet_levels = saved_plv
		active_pet = str(cfg.get_value("pet", "active", "cat"))
		hoda_last_unix = int(cfg.get_value("afk", "hoda_unix", now_unix - 1800))
		fishing_date = str(cfg.get_value("afk", "fishing_date", ""))
		fishing_left = clampi(int(cfg.get_value("afk", "fishing_left", 3)), 0, 5)
		dkhp_date = str(cfg.get_value("hcmut", "dkhp_date", ""))
		dkhp_left = clampi(int(cfg.get_value("hcmut", "dkhp_left", 2)), 0, 4)
		lab_date = str(cfg.get_value("hcmut", "lab_date", ""))
		lab_left = clampi(int(cfg.get_value("hcmut", "lab_left", 3)), 0, 5)
		cafe_buff_id = str(cfg.get_value("hcmut", "cafe_buff_id", ""))
		cafe_buff_matches = clampi(int(cfg.get_value("hcmut", "cafe_buff_matches", 0)), 0, 5)
		expedition_stars = cfg.get_value("expedition", "stars", {})
		quest_date = str(cfg.get_value("quests", "date", ""))
		quest_progress = cfg.get_value("quests", "progress", {})
		quest_claimed = cfg.get_value("quests", "claimed", {})
		market_date = str(cfg.get_value("market", "date", ""))
		market_bought = cfg.get_value("market", "bought", {})
		mails = cfg.get_value("mail", "items", [])
		total_wins = int(cfg.get_value("stats", "wins", 0))
		total_matches = int(cfg.get_value("stats", "matches", 0))
	else:
		# First-time welcome state: 30 minutes AFK ready at Ho Da + 2 starter mails!
		hoda_last_unix = now_unix - 1800
		fishing_date = today
		fishing_left = 3
		mails = [
			{
				"id": "starter_pack",
				"title": "Túi Tân Thủ Làng Đại Học",
				"sender": "Ban Quản Lý ĐHQG",
				"body": "Chào mừng bạn nhập học tại SOUL ARENA! Nhận ngay hành trang khởi nghiệp để nâng cấp trang bị và chinh phục 6 trường.",
				"coins": 1000, "gems": 120, "stones": 10, "exp": 45, "claimed": false,
			},
			{
				"id": "welcome_030",
				"title": "Quà Khai Trương Làng Đại Học Online",
				"sender": "Hội Sinh Viên",
				"body": "Đấu Trường Online, Câu Cá Hồ Đá, Chợ Đêm Rương Quà và Ga Metro đã mở cửa! Tặng thêm Xu & Ngọc trải nghiệm ngay.",
				"coins": 500, "gems": 60, "stones": 5, "exp": 25, "claimed": false,
			},
		]
	if player_id.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		player_id = "sv_%d_%d" % [now_unix % 1000000, rng.randi_range(1000, 9999)]
	if fishing_date != today:
		fishing_date = today
		fishing_left = 3
	if dkhp_date != today:
		dkhp_date = today
		dkhp_left = 2
	if lab_date != today:
		lab_date = today
		lab_left = 3
	if quest_date != today:
		quest_date = today
		quest_progress = {}
		quest_claimed = {}
	if market_date != today:
		market_date = today
		market_bought = {}
	if chat_log.is_empty():
		push_chat("sys", "Chào mừng đến Làng Đại Học SOUL ARENA! Mở Thư để nhận Túi Tân Thủ.")
		push_chat("sys", "Chat Thế Giới chỉ hiển thị tin nhắn từ người chơi Online thật.")
	save_state()


static func save_state() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("profile", "id", player_id)
	cfg.set_value("profile", "name", player_name)
	cfg.set_value("profile", "level", level)
	cfg.set_value("profile", "exp", exp)
	cfg.set_value("economy", "coins", coins)
	cfg.set_value("economy", "gems", gems)
	cfg.set_value("economy", "stones", stones)
	cfg.set_value("club", "school", club_school)
	cfg.set_value("club", "checkin_date", club_checkin_date)
	cfg.set_value("club", "scores_real_v1", school_scores)
	cfg.set_value("gear", "levels", gear_levels)
	cfg.set_value("pet", "owned", owned_pets)
	cfg.set_value("pet", "levels", pet_levels)
	cfg.set_value("pet", "active", active_pet)
	cfg.set_value("afk", "hoda_unix", hoda_last_unix)
	cfg.set_value("afk", "fishing_date", fishing_date)
	cfg.set_value("afk", "fishing_left", fishing_left)
	cfg.set_value("hcmut", "dkhp_date", dkhp_date)
	cfg.set_value("hcmut", "dkhp_left", dkhp_left)
	cfg.set_value("hcmut", "lab_date", lab_date)
	cfg.set_value("hcmut", "lab_left", lab_left)
	cfg.set_value("hcmut", "cafe_buff_id", cafe_buff_id)
	cfg.set_value("hcmut", "cafe_buff_matches", cafe_buff_matches)
	cfg.set_value("expedition", "stars", expedition_stars)
	cfg.set_value("quests", "date", quest_date)
	cfg.set_value("quests", "progress", quest_progress)
	cfg.set_value("quests", "claimed", quest_claimed)
	cfg.set_value("market", "date", market_date)
	cfg.set_value("market", "bought", market_bought)
	cfg.set_value("mail", "items", mails)
	cfg.set_value("stats", "wins", total_wins)
	cfg.set_value("stats", "matches", total_matches)
	cfg.save(SAVE_PATH)


static func exp_needed(lv := -1) -> int:
	var cur := level if lv < 0 else lv
	return 45 + (cur - 1) * 35


static func academic_title() -> String:
	if level >= 15:
		return "Giáo Sư Làng ĐH"
	if level >= 10:
		return "Thủ Khoa Danh Dự"
	if level >= 7:
		return "Sinh Viên Năm 4"
	if level >= 5:
		return "Sinh Viên Năm 3"
	if level >= 3:
		return "Sinh Viên Năm 2"
	return "Sinh Viên Năm 1"


static func combat_power() -> int:
	load_state()
	var cp := 420 + (level - 1) * 65
	for slot in GEAR_SLOTS:
		cp += int(gear_levels.get(slot.id, 0)) * int(slot.cp)
	for p in PETS:
		if p.id in owned_pets:
			var plv := int(pet_levels.get(p.id, 1))
			cp += int(p.cp) + (plv - 1) * 38
	cp += total_expedition_stars() * 25
	cp += Meta.arcade_ranks.size() * 90
	var best_surv := 0
	for v in Meta.survival_best.values():
		best_surv = maxi(best_surv, int(v))
	cp += best_surv * 20
	return cp


static func add_exp(amount: int) -> int:
	load_state()
	if amount <= 0:
		return 0
	var mult := 1.0
	if active_pet == "owl":
		mult = 1.15
	elif active_pet == "dragon":
		mult = 1.25
	var gained := roundi(float(amount) * mult)
	exp += gained
	var leveled := 0
	while exp >= exp_needed():
		exp -= exp_needed()
		level += 1
		leveled += 1
		gems += 20
		coins += 200
		push_chat("sys", "★ Chúc mừng %s lên Cấp %d (%s)! Thưởng +200 Xu & +20 Ngọc!" % [player_name, level, academic_title()])
	save_state()
	return leveled


static func push_chat(tab: String, text: String) -> void:
	chat_log.append({"tab": tab, "text": text})
	if chat_log.size() > 36:
		chat_log.remove_at(0)


static func unread_mail_count() -> int:
	load_state()
	var n := 0
	for m in mails:
		if not bool(m.get("claimed", false)):
			n += 1
	return n


static func claim_mail(mail_id: String) -> Dictionary:
	load_state()
	for i in mails.size():
		var m: Dictionary = mails[i]
		if str(m.get("id", "")) == mail_id and not bool(m.get("claimed", false)):
			m["claimed"] = true
			mails[i] = m
			coins += int(m.get("coins", 0))
			gems += int(m.get("gems", 0))
			stones += int(m.get("stones", 0))
			add_exp(int(m.get("exp", 0)))
			push_chat("sys", "Đã nhận thư [%s]!" % str(m.get("title", "")))
			save_state()
			return m
	return {}


static func hoda_pending() -> Dictionary:
	load_state()
	var now_unix := int(Time.get_unix_time_from_system())
	var elapsed_min := clampi((now_unix - hoda_last_unix) / 60, 0, 720)
	var pet_mul := 1.2 if active_pet == "duck" else 1.0
	var c_per_min := (7.0 + float(level - 1) * 1.4) * pet_mul
	var e_per_min := (2.4 + float(level - 1) * 0.35) * pet_mul
	var out_coins := roundi(float(elapsed_min) * c_per_min)
	var out_exp := roundi(float(elapsed_min) * e_per_min)
	var out_stones := elapsed_min / 60
	return {
		"minutes": elapsed_min,
		"coins": out_coins,
		"exp": out_exp,
		"stones": out_stones,
		"ready": elapsed_min >= 1,
	}


static func claim_hoda() -> Dictionary:
	var p := hoda_pending()
	if not p.ready:
		return {}
	hoda_last_unix = int(Time.get_unix_time_from_system())
	coins += int(p.coins)
	stones += int(p.stones)
	add_exp(int(p.exp))
	add_quest_progress("claim_hoda", 1)
	push_chat("sys", "Thu hoạch Hồ Đá (%d phút): +%d Xu, +%d EXP%s!" % [p.minutes, p.coins, p.exp, (" & +%d Đá" % p.stones if p.stones > 0 else "")])
	save_state()
	return p


static func enhance_cost(slot_id: String) -> Dictionary:
	var lv := int(gear_levels.get(slot_id, 0))
	var rate := clampi(100 - maxi(0, lv - 2) * 8 + (8 if active_pet == "drone" else 0), 35, 100)
	return {
		"level": lv,
		"maxed": lv >= 12,
		"coins": 160 + lv * 130,
		"stones": 2 + lv,
		"rate": rate,
	}


static func try_enhance(slot_id: String) -> Dictionary:
	load_state()
	var info := enhance_cost(slot_id)
	if info.maxed:
		return {"ok": false, "reason": "Đã đạt cấp tối đa +12!"}
	if coins < int(info.coins):
		return {"ok": false, "reason": "Không đủ Xu Căn Tin (%d Xu)!" % info.coins}
	if stones < int(info.stones):
		return {"ok": false, "reason": "Không đủ Đá Cường Hóa (%d viên)!" % info.stones}
	coins -= int(info.coins)
	stones -= int(info.stones)
	add_quest_progress("enhance_gear", 1)
	var roll := randi() % 100
	var succeeded: bool = roll < int(info.rate)
	var slot_name := slot_id
	for s in GEAR_SLOTS:
		if s.id == slot_id:
			slot_name = s.name
	if succeeded:
		gear_levels[slot_id] = int(info.level) + 1
		var new_lv: int = int(gear_levels[slot_id])
		push_chat("sys", "★ %s cường hóa [%s] lên +%d thành công! (Lực chiến: %d)" % [player_name, slot_name, new_lv, combat_power()])
		save_state()
		return {"ok": true, "success": true, "new_level": new_lv, "slot_name": slot_name}
	else:
		push_chat("sys", "Cường hóa [%s] +%d thất bại — trang bị giữ nguyên cấp." % [slot_name, int(info.level) + 1])
		save_state()
		return {"ok": true, "success": false, "new_level": int(info.level), "slot_name": slot_name}


static func add_quest_progress(quest_id: String, delta := 1) -> void:
	load_state()
	quest_progress[quest_id] = int(quest_progress.get(quest_id, 0)) + delta
	save_state()


static func claimable_quest_count() -> int:
	load_state()
	var n := 0
	for q in DAILY_QUESTS:
		if not bool(quest_claimed.get(q.id, false)) and int(quest_progress.get(q.id, 0)) >= int(q.goal):
			n += 1
	return n


static func claim_quest(quest_id: String) -> Dictionary:
	load_state()
	for q in DAILY_QUESTS:
		if q.id == quest_id:
			if bool(quest_claimed.get(quest_id, false)) or int(quest_progress.get(quest_id, 0)) < int(q.goal):
				return {}
			quest_claimed[quest_id] = true
			coins += int(q.coins)
			gems += int(q.gems)
			stones += int(q.stones)
			add_exp(int(q.exp))
			push_chat("sys", "Hoàn thành nhiệm vụ [%s]: +%d Xu, +%d Ngọc!" % [q.title, q.coins, q.gems])
			save_state()
			return q
	return {}


static func buy_market_item(item_id: String) -> Dictionary:
	load_state()
	if bool(market_bought.get(item_id, false)):
		return {"ok": false, "reason": "Đã mua món này hôm nay!"}
	for it in MARKET_ITEMS:
		if it.id == item_id:
			if coins < int(it.price_coins):
				return {"ok": false, "reason": "Không đủ Xu Căn Tin!"}
			if gems < int(it.price_gems):
				return {"ok": false, "reason": "Không đủ Ngọc Học Bổng!"}
			coins -= int(it.price_coins)
			gems -= int(it.price_gems)
			market_bought[item_id] = true
			var r: Dictionary = it.reward
			if r.has("stones"):
				stones += int(r.stones)
			if r.has("coins"):
				coins += int(r.coins)
			if r.has("exp"):
				add_exp(int(r.exp))
			if r.has("afk_hours"):
				var hrs := int(r.afk_hours)
				coins += hrs * (420 + (level - 1) * 80)
				add_exp(hrs * (140 + (level - 1) * 20))
			if r.has("gold_skin"):
				Meta.gold_unlocked = true
				Meta.save_progress()
			add_quest_progress("buy_market", 1)
			push_chat("sys", "Đã mua [%s] tại Chợ Đêm Làng ĐH!" % it.name)
			save_state()
			return {"ok": true, "item": it}
	return {"ok": false, "reason": "Không tìm thấy vật phẩm!"}


static func can_club_checkin() -> bool:
	load_state()
	return club_checkin_date != Time.get_date_string_from_system()


static func do_club_checkin() -> Dictionary:
	load_state()
	if not can_club_checkin():
		return {"ok": false}
	club_checkin_date = Time.get_date_string_from_system()
	var sc_id: String = Roster.FIGHTERS[club_school].id
	school_scores[sc_id] = int(school_scores.get(sc_id, 0)) + 45
	coins += 350
	gems += 15
	add_exp(30)
	push_chat("sys", "Điểm danh CLB %s: +350 Xu, +15 Ngọc & +45 điểm trường!" % Roster.FIGHTERS[club_school].school)
	save_state()
	return {"ok": true, "coins": 350, "gems": 15}


static func unlock_or_equip_pet(pet_id: String) -> Dictionary:
	load_state()
	for p in PETS:
		if p.id == pet_id:
			if pet_id in owned_pets:
				active_pet = pet_id
				save_state()
				return {"ok": true, "action": "equipped", "pet": p}
			if coins < int(p.cost_coins):
				return {"ok": false, "reason": "Cần %d Xu Căn Tin!" % p.cost_coins}
			if gems < int(p.cost_gems):
				return {"ok": false, "reason": "Cần %d Ngọc Học Bổng!" % p.cost_gems}
			coins -= int(p.cost_coins)
			gems -= int(p.cost_gems)
			owned_pets.append(pet_id)
			pet_levels[pet_id] = 1
			active_pet = pet_id
			push_chat("sys", "★ %s đã chiêu mộ Linh Vật [%s]!" % [player_name, p.name])
			save_state()
			return {"ok": true, "action": "unlocked", "pet": p}
	return {"ok": false, "reason": "Linh vật không tồn tại."}


static func upgrade_pet(pet_id: String) -> Dictionary:
	load_state()
	if not (pet_id in owned_pets):
		return {"ok": false, "reason": "Chưa sở hữu linh vật này!"}
	var lv := int(pet_levels.get(pet_id, 1))
	if lv >= 10:
		return {"ok": false, "reason": "Linh vật đã đạt cấp tối đa!"}
	var cost := 240 + lv * 180
	if coins < cost:
		return {"ok": false, "reason": "Cần %d Xu để huấn luyện!" % cost}
	coins -= cost
	pet_levels[pet_id] = lv + 1
	push_chat("sys", "Huấn luyện Linh Vật lên Cấp %d! (Lực chiến: %d)" % [lv + 1, combat_power()])
	save_state()
	return {"ok": true, "level": lv + 1}


static func total_expedition_stars() -> int:
	var s := 0
	for v in expedition_stars.values():
		s += int(v)
	return s


static func record_battle_reward(won: bool, mode: String, hp_ratio: float, expedition_idx := -1) -> Dictionary:
	load_state()
	total_matches += 1
	if won:
		total_wins += 1
	add_quest_progress("play_match", 1)
	if won:
		add_quest_progress("win_match", 1)
	if mode in ["survival", "tag", "expedition"]:
		add_quest_progress("play_special", 1)

	var base_coins := 220 if won else 95
	var base_exp := 36 if won else 16
	var base_stones := 2 if won else 1
	var base_gems := 10 if (won and mode in ["arcade", "survival", "tag"]) else 0
	var stars := 0
	var first_clear := false

	if expedition_idx >= 0 and expedition_idx < EXPEDITION_STAGES.size() and won:
		var st: Dictionary = EXPEDITION_STAGES[expedition_idx]
		stars = 3 if hp_ratio >= 0.6 else (2 if hp_ratio >= 0.25 else 1)
		var key := str(expedition_idx)
		var prev := int(expedition_stars.get(key, 0))
		first_clear = prev == 0
		if stars > prev:
			expedition_stars[key] = stars
		base_coins = int(st.coins) if first_clear else roundi(float(st.coins) * 0.45)
		base_stones = int(st.stones) if first_clear else maxi(2, int(st.stones) / 2)
		base_gems = int(st.gems) if first_clear else 5
		base_exp = 55 if first_clear else 32

	var coin_mul := 1.1 if active_pet == "cat" else (1.25 if active_pet == "dragon" else 1.0)
	if cafe_buff_id == "coins" and cafe_buff_matches > 0:
		coin_mul *= 1.35
	if cafe_buff_matches > 0:
		cafe_buff_matches -= 1
		if cafe_buff_matches <= 0:
			cafe_buff_id = ""
	var out_coins := roundi(float(base_coins) * coin_mul)
	coins += out_coins
	gems += base_gems
	stones += base_stones
	var sc_id: String = Roster.FIGHTERS[club_school].id
	school_scores[sc_id] = int(school_scores.get(sc_id, 0)) + (30 if won else 10)
	var leveled := add_exp(base_exp)
	save_state()
	return {
		"coins": out_coins,
		"gems": base_gems,
		"stones": base_stones,
		"exp": base_exp,
		"leveled": leveled,
		"stars": stars,
		"first_clear": first_clear,
	}


static func merge_world_chat(text: String) -> void:
	for e in chat_log:
		if str(e.text) == text:
			return
	push_chat("world", text)


static func resolve_fishing(quality: int) -> Dictionary:
	load_state()
	if fishing_left <= 0:
		return {"ok": false, "reason": "Hết lượt câu hôm nay! Quay lại vào ngày mai."}
	fishing_left -= 1
	var out: Dictionary
	if quality >= 2:
		coins += 240
		gems += 28
		stones += 3
		add_exp(40)
		out = {"ok": true, "catch": "Rùa Thần Hồ Đá (HIẾM!)", "desc": "+240 Xu · +28 Ngọc · +3 Đá · +40 EXP", "color": Color("ffd97d")}
		push_chat("sys", "★ %s câu trúng Rùa Thần Hồ Đá! (+28 Ngọc, +240 Xu)" % player_name)
	elif quality == 1:
		coins += 280
		stones += 2
		add_exp(25)
		out = {"ok": true, "catch": "Cá Chép Vàng Hồ Đá", "desc": "+280 Xu · +2 Đá · +25 EXP", "color": Color("62e8a4")}
		push_chat("sys", "%s câu được Cá Chép Vàng Hồ Đá (+280 Xu, +2 Đá)!" % player_name)
	else:
		coins += 75
		add_exp(12)
		out = {"ok": true, "catch": "Dép Tổ Ong Huyền Thoại", "desc": "+75 Xu an ủi · +12 EXP", "color": Color("82d4ff")}
	add_quest_progress("claim_hoda", 1)
	save_state()
	return out


static func resolve_dkhp(hits: int, mistakes: int) -> Dictionary:
	load_state()
	if dkhp_left <= 0:
		return {"ok": false, "reason": "Hết lượt Săn Tín Chỉ hôm nay! Quay lại ngày mai."}
	dkhp_left -= 1
	var perfect: bool = hits >= 5 and mistakes == 0
	var out_coins := 360 if perfect else (180 + hits * 28)
	var out_gems := 32 if perfect else (12 if hits >= 4 else 5)
	var out_exp := 60 if perfect else (20 + hits * 6)
	coins += out_coins
	gems += out_gems
	add_exp(out_exp)
	save_state()
	var title := "THÁNH ĐĂNG KÝ TÍN CHỈ!" if perfect else ("Trúng %d/5 môn bắt buộc!" % hits)
	if perfect:
		push_chat("sys", "★ %s chốt sạch 5/5 môn tại BK.B1 (HCMUT Dĩ An)! (+%d Xu, +%d Ngọc)" % [player_name, out_coins, out_gems])
	return {"ok": true, "title": title, "desc": "+%d Xu · +%d Ngọc · +%d EXP" % [out_coins, out_gems, out_exp], "perfect": perfect}


static func resolve_lab_circuit(solved: bool) -> Dictionary:
	load_state()
	if lab_left <= 0:
		return {"ok": false, "reason": "Phòng Lab BK.B2/B3 đã hết lượt thực hành hôm nay!"}
	lab_left -= 1
	if solved:
		stones += 5
		coins += 280
		add_exp(42)
		push_chat("sys", "★ %s hoàn thành mạch Lab BK.B2/B3 (+5 Đá Cường Hóa, +280 Xu)!" % player_name)
		save_state()
		return {"ok": true, "title": "THÔNG MẠCH 100%!", "desc": "+5 Đá Cường Hóa · +280 Xu · +42 EXP"}
	coins += 90
	add_exp(15)
	save_state()
	return {"ok": true, "title": "Hết giờ thực hành", "desc": "+90 Xu · +15 EXP an ủi"}


static func buy_cafeteria(item_id: String) -> Dictionary:
	load_state()
	match item_id:
		"com_suon":
			if coins < 180:
				return {"ok": false, "reason": "Cần 180 Xu Căn Tin!"}
			coins -= 180
			cafe_buff_id = "rage"
			cafe_buff_matches = 3
			add_exp(20)
			push_chat("sys", "%s ăn Cơm Sườn tại Cafeteria BK.B1 (+25%% Nộ đầu trận trong 3 trận)!" % player_name)
			save_state()
			return {"ok": true, "msg": "Đã ăn Cơm Sườn BK! +25% Nộ khởi đầu trong 3 trận kế tiếp!"}
		"cafe_sua":
			if coins < 200:
				return {"ok": false, "reason": "Cần 200 Xu Căn Tin!"}
			coins -= 200
			cafe_buff_id = "coins"
			cafe_buff_matches = 3
			add_exp(20)
			push_chat("sys", "%s uống Cà Phê Sữa Đá BK.B1 (+35%% Xu thưởng trong 3 trận)!" % player_name)
			save_state()
			return {"ok": true, "msg": "Cà Phê Sữa Đá BK! +35% Xu thưởng trong 3 trận kế tiếp!"}
		"tra_dao":
			if coins < 150:
				return {"ok": false, "reason": "Cần 150 Xu Căn Tin!"}
			coins -= 150
			fishing_left = mini(5, fishing_left + 2)
			add_exp(15)
			save_state()
			return {"ok": true, "msg": "Trà Đào Dĩ An mát lạnh! Hồi ngay +2 lượt Câu Cá Hồ Đá!"}
	return {"ok": false, "reason": "Món không tồn tại!"}


static func open_chest(tier: int) -> Dictionary:
	load_state()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	if tier == 0:
		if coins < 280:
			return {"ok": false, "reason": "Cần 280 Xu Căn Tin để mở Rương Sinh Viên!"}
		coins -= 280
		add_quest_progress("buy_market", 1)
		var r := rng.randi() % 100
		if r < 22:
			gems += 32
			save_state()
			return {"ok": true, "prize": "TRÚNG LỚN · +32 Ngọc Học Bổng!", "color": Color("76d4ff")}
		elif r < 52:
			stones += 6
			save_state()
			return {"ok": true, "prize": "Túi 6 Đá Cường Hóa Xưởng Lab!", "color": Color("ffbe66")}
		elif r < 78:
			add_exp(140)
			save_state()
			return {"ok": true, "prize": "Đề Cương Trúng Tủ · +140 EXP!", "color": Color("62e8a4")}
		else:
			coins += 520
			save_state()
			return {"ok": true, "prize": "Lì Xì Chợ Đêm · +520 Xu Căn Tin!", "color": Color("ffd97d")}
	else:
		if gems < 45:
			return {"ok": false, "reason": "Cần 45 Ngọc Học Bổng để mở Rương Học Bổng!"}
		gems -= 45
		add_quest_progress("buy_market", 1)
		var r := rng.randi() % 100
		if r < 25 and not Meta.gold_unlocked:
			Meta.gold_unlocked = true
			Meta.save_progress()
			push_chat("sys", "★ %s mở Rương Học Bổng trúng LỄ PHỤC HOÀNG KIM!" % player_name)
			save_state()
			return {"ok": true, "prize": "CỰC HIẾM · Mở Khóa LỄ PHỤC HOÀNG KIM!", "color": Color("ffd97d")}
		elif r < 55:
			stones += 16
			coins += 400
			save_state()
			return {"ok": true, "prize": "Kho Báu Xưởng Lab · +16 Đá & +400 Xu!", "color": Color("ffbe66")}
		elif r < 80:
			coins += 1350
			add_exp(160)
			save_state()
			return {"ok": true, "prize": "Học Bổng Toàn Phần · +1.350 Xu & +160 EXP!", "color": Color("ffd97d")}
		else:
			stones += 10
			gems += 70
			save_state()
			return {"ok": true, "prize": "JACKPOT · +70 Ngọc & +10 Đá Cường Hóa!", "color": Color("76d4ff")}


static func leaderboard_rows() -> Array:
	load_state()
	# 100% REAL PLAYERS ONLY — ZERO FAKE NPC ENTRIES!
	var map_by_id: Dictionary = {}
	for o in online_board:
		if o is Dictionary and o.has("id"):
			var oid := str(o.id)
			if oid.begins_with("npc_"):
				continue
			var is_me := (oid == player_id)
			map_by_id[oid] = {
				"id": oid,
				"name": str(o.get("name", "Sinh Viên")) + (" (Bạn)" if is_me else ""),
				"school": str(o.get("school", "hcmut")).to_upper(),
				"cp": int(o.get("cp", 450)),
				"lv": int(o.get("lv", 1)),
				"wins": int(o.get("wins", 0)),
				"self": is_me,
				"live": true,
			}
	map_by_id[player_id] = {
		"id": player_id,
		"name": player_name + " (Bạn)",
		"school": Roster.FIGHTERS[club_school].school,
		"cp": combat_power(),
		"lv": level,
		"wins": total_wins,
		"self": true,
		"live": online_connected,
	}
	var rows: Array = map_by_id.values()
	rows.sort_custom(func(a, b): return int(a.cp) > int(b.cp))
	if rows.size() > 20:
		rows.resize(20)
	return rows
