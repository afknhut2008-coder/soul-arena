extends RefCounted

# Optional AAA 2D Art Pack loader for SOUL ARENA (v1 + v2):
# - v1: portraits, Ultimate Cut-Ins, 360-degree panorama skyboxes, metallic game logo, S/A/B/C rank badges
# - v2: metallic VS & KO emblems, per-school Skill 1 / Skill 2 / Ultimate touch button icons
# Gracefully returns null if an asset hasn't been dropped into assets/art/ yet.

const BASE := "res://assets/art/"
const EXTS := [".png", ".webp", ".jpg", ".jpeg"]
const SKY_FILES := ["stage_0_night", "stage_1_hoda", "stage_2_cyber"]

static var _cache: Dictionary = {}


static func _load_any(rel_stem: String) -> Texture2D:
	if _cache.has(rel_stem):
		return _cache[rel_stem]
	for ext in EXTS:
		var full: String = BASE + rel_stem + ext
		if ResourceLoader.exists(full):
			var res := load(full)
			if res is Texture2D:
				_cache[rel_stem] = res
				return res
	_cache[rel_stem] = null
	return null


static func portrait(id: String) -> Texture2D:
	return _load_any("portraits/" + id)


static func cutin(id: String) -> Texture2D:
	var c := _load_any("cutins/" + id)
	return c if c != null else portrait(id)


static func skybox(stage_idx: int) -> Texture2D:
	if stage_idx < 0 or stage_idx >= SKY_FILES.size():
		return null
	return _load_any("skyboxes/" + SKY_FILES[stage_idx])


static func logo() -> Texture2D:
	return _load_any("ui/logo")


static func vs_emblem() -> Texture2D:
	return _load_any("ui/vs_emblem")


static func ko_emblem() -> Texture2D:
	return _load_any("ui/ko_emblem")


static func skill_icon(school_id: String, slot: String) -> Texture2D:
	# slot: "skill1", "skill2", or "ult"
	return _load_any("icons/%s_%s" % [school_id, slot])


static func rank_badge(rank_letter: String) -> Texture2D:
	var key := rank_letter.to_lower().strip_edges()
	if key not in ["s", "a", "b", "c"]:
		return null
	return _load_any("ui/rank_" + key)


static func hub_map() -> Texture2D:
	return _load_any("hub/campus_map")


static func hcmut_campus_map() -> Texture2D:
	return _load_any("hub/hcmut_campus_map")


static func hcmut_skybox(stage_idx: int) -> Texture2D:
	if stage_idx == 3:
		return _load_any("skyboxes/stage_3_bkb6")
	if stage_idx == 4:
		return _load_any("skyboxes/stage_4_gym")
	return null
