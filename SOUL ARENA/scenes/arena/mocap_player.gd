extends RefCounted

# Runtime binary mocap clip player for SOUL ARENA's 17-bone humanoid skeleton.
# Loads res://data/mocap_bank.bin (baked by tools/retarget_mocap.py from CC0
# Quaternius UAL + any Mixamo .glb/.gltf clips dropped into assets/mocap/).

const BANK_PATH := "res://data/mocap_bank.bin"
const BONES: Array[String] = [
	"Pelvis", "Spine", "Chest", "Neck", "Head",
	"ArmL", "ForearmL", "HandL",
	"ArmR", "ForearmR", "HandR",
	"ThighL", "CalfL", "FootL",
	"ThighR", "CalfR", "FootR",
]
# Left <-> Right index swap table when mirroring a clip across the YZ plane.
const MIRROR_IDX: Array[int] = [
	0, 1, 2, 3, 4,
	8, 9, 10,
	5, 6, 7,
	14, 15, 16,
	11, 12, 13,
]
const BONE_COUNT := 17

static var _loaded := false
static var _clips: Dictionary = {}


static func ensure_loaded() -> bool:
	if _loaded:
		return not _clips.is_empty()
	_loaded = true
	var f := FileAccess.open(BANK_PATH, FileAccess.READ)
	if f == null:
		return false
	var magic := f.get_buffer(4).get_string_from_ascii()
	if magic != "SAMC":
		return false
	var _ver := f.get_16()
	var n_bones := f.get_16()
	var n_clips := f.get_16()
	if n_bones != BONE_COUNT:
		return false
	for _c in n_clips:
		var name_len := f.get_16()
		var clip_name := f.get_buffer(name_len).get_string_from_utf8()
		var duration := f.get_float()
		var loop := f.get_8() != 0
		var n_frames := f.get_16()
		var hips := PackedVector3Array()
		hips.resize(n_frames)
		var quats: Array[Quaternion] = []
		quats.resize(n_frames * BONE_COUNT)
		for fi in n_frames:
			hips[fi] = Vector3(f.get_float(), f.get_float(), f.get_float())
			var base_i := fi * BONE_COUNT
			for bi in BONE_COUNT:
				var qx := f.get_float()
				var qy := f.get_float()
				var qz := f.get_float()
				var qw := f.get_float()
				quats[base_i + bi] = Quaternion(qx, qy, qz, qw).normalized()
		_clips[clip_name] = {
			"duration": duration,
			"loop": loop,
			"n_frames": n_frames,
			"hips": hips,
			"quats": quats,
		}
	return not _clips.is_empty()


static func has_clip(clip_name: String) -> bool:
	ensure_loaded()
	return _clips.has(clip_name)


static func clip_names() -> Array:
	ensure_loaded()
	return _clips.keys()


static func clip_duration(clip_name: String) -> float:
	ensure_loaded()
	if not _clips.has(clip_name):
		return 0.0
	return float(_clips[clip_name]["duration"])


static func map_joints(joints: Dictionary) -> PackedInt32Array:
	var ids := PackedInt32Array()
	ids.resize(BONE_COUNT)
	for i in BONE_COUNT:
		ids[i] = int(joints.get(BONES[i], -1))
	return ids


static func apply(
	clip_name: String,
	time_val: float,
	normalized: bool,
	rig: Skeleton3D,
	ids: PackedInt32Array,
	weight: float,
	hip_weight: float = -1.0,
	arm_weight: float = -1.0,
	leg_weight: float = -1.0,
	yaw_offset: float = 0.0,
	apply_xz: bool = false,
	mirror: bool = false,
	pelvis_y_bias: float = 0.0,
	torso_weight: float = -1.0
) -> void:
	if weight <= 0.001 or rig == null or ids.size() < BONE_COUNT:
		return
	if not ensure_loaded() or not _clips.has(clip_name):
		return
	var clip: Dictionary = _clips[clip_name]
	var nf: int = clip["n_frames"]
	if nf < 2:
		return
	var dur: float = clip["duration"]
	var is_loop: bool = clip["loop"]
	var u: float
	if normalized:
		u = fposmod(time_val, 1.0) if is_loop else clampf(time_val, 0.0, 1.0)
	else:
		var t_sec: float = fposmod(time_val, dur) if is_loop else clampf(time_val, 0.0, dur)
		u = t_sec / maxf(0.0001, dur)

	var fpos := u * float(nf - 1)
	var f0 := clampi(int(floor(fpos)), 0, nf - 1)
	var f1 := mini(f0 + 1, nf - 1)
	var frac := fpos - float(f0)

	var w_torso: float = weight if torso_weight < 0.0 else clampf(torso_weight, 0.0, 1.0)
	var w_hip: float = weight if hip_weight < 0.0 else clampf(hip_weight, 0.0, 1.0)
	var w_arm: float = weight if arm_weight < 0.0 else clampf(arm_weight, 0.0, 1.0)
	var w_leg: float = weight if leg_weight < 0.0 else clampf(leg_weight, 0.0, 1.0)
	var yaw_q := Quaternion(Vector3.UP, yaw_offset) if absf(yaw_offset) > 0.0001 else Quaternion.IDENTITY

	# Blend Pelvis position
	var pelvis_id := ids[0]
	if pelvis_id >= 0 and w_hip > 0.001:
		var hips_arr: PackedVector3Array = clip["hips"]
		var sample_h: Vector3 = hips_arr[f0].lerp(hips_arr[f1], frac)
		if mirror:
			sample_h.x = -sample_h.x
		var cur_h: Vector3 = rig.get_bone_pose_position(pelvis_id)
		var target_y := maxf(0.14, sample_h.y + pelvis_y_bias)
		if apply_xz:
			var xz := Vector3(sample_h.x, 0.0, sample_h.z)
			if absf(yaw_offset) > 0.0001:
				xz = xz.rotated(Vector3.UP, yaw_offset)
			cur_h.x = lerpf(cur_h.x, cur_h.x + xz.x, w_hip)
			cur_h.z = lerpf(cur_h.z, cur_h.z + xz.z, w_hip)
		cur_h.y = lerpf(cur_h.y, target_y, w_hip)
		rig.set_bone_pose_position(pelvis_id, cur_h)

	# Blend 17 bone rotations
	var quats: Array[Quaternion] = clip["quats"]
	var base0 := f0 * BONE_COUNT
	var base1 := f1 * BONE_COUNT
	for bi in BONE_COUNT:
		var bone_id := ids[bi]
		if bone_id < 0:
			continue
		var bw: float
		if bi == 0:
			bw = weight
		elif bi <= 4:
			bw = w_torso
		elif bi <= 10:
			bw = w_arm
		else:
			bw = w_leg
		if bw <= 0.001:
			continue
		var src_i: int = MIRROR_IDX[bi] if mirror else bi
		var q: Quaternion = quats[base0 + src_i].slerp(quats[base1 + src_i], frac)
		if mirror:
			q = Quaternion(q.x, -q.y, -q.z, q.w)
		if bi == 0 and absf(yaw_offset) > 0.0001:
			q = yaw_q * q
		q = q.normalized()
		if bw >= 0.999:
			rig.set_bone_pose_rotation(bone_id, q)
		else:
			var cur_q: Quaternion = rig.get_bone_pose_rotation(bone_id)
			rig.set_bone_pose_rotation(bone_id, cur_q.slerp(q, bw).normalized())
