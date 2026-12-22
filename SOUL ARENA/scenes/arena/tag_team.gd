extends Node3D

# 2v2 Tag-Team & Assist System ("Liên Minh Nhóm Đồ Án" — Dragon Ball FighterZ style).
# Each team carries an active fighter + reserve partner with recoverable blue HP,
# 3D summoned Assist Attacks, seamless mid-combo Tag Swaps, and Auto-Tag KO Rescue!

const Fighter = preload("res://scenes/arena/fighter.gd")
const TAG_COOLDOWN := 5.0
const ASSIST_COOLDOWN := 6.5
const BLUE_REGEN_PER_SEC := 18.0

var duel
var simulate := false
var enabled := false

# Per-team state: index 0 = player team, index 1 = enemy/AI team
var partners: Array[Dictionary] = [{}, {}]
var partner_hp: Array[int] = [1000, 1000]
var partner_max_hp: Array[int] = [1000, 1000]
var partner_blue_hp: Array[float] = [1000.0, 1000.0]
var tag_cd: Array[float] = [0.0, 0.0]
var assist_cd: Array[float] = [0.0, 0.0]
var assist_timer: Array[float] = [0.0, 0.0]
var assist_struck: Array[bool] = [false, false]
var _assist_actors: Array[Fighter] = []
var _ai_think := 2.4


func setup(d, p0_partner: Dictionary, p1_partner: Dictionary) -> void:
	duel = d
	simulate = d.simulate
	enabled = true
	partners = [p0_partner, p1_partner]
	partner_max_hp = [d.max_hp_limit, d.cpu.max_hp_limit]
	partner_hp = [partner_max_hp[0], partner_max_hp[1]]
	partner_blue_hp = [float(partner_max_hp[0]), float(partner_max_hp[1])]
	tag_cd = [0.0, 0.0]
	assist_cd = [0.0, 0.0]
	assist_timer = [0.0, 0.0]
	assist_struck = [false, false]
	_ai_think = 2.6
	if not simulate:
		_build_assist_actors()


func _build_assist_actors() -> void:
	for a in _assist_actors:
		if is_instance_valid(a):
			a.queue_free()
	_assist_actors.clear()
	for i in 2:
		var actor := Fighter.new()
		actor.simulate = false
		actor.visible = false
		add_child(actor)
		actor.avatar.showcase = false
		actor.apply_profile(partners[i])
		_assist_actors.append(actor)


func reset() -> void:
	if not enabled:
		return
	partner_hp = [partner_max_hp[0], partner_max_hp[1]]
	partner_blue_hp = [float(partner_max_hp[0]), float(partner_max_hp[1])]
	tag_cd = [0.0, 0.0]
	assist_cd = [0.0, 0.0]
	assist_timer = [0.0, 0.0]
	assist_struck = [false, false]
	for a in _assist_actors:
		if is_instance_valid(a):
			a.visible = false


func can_assist(idx: int) -> bool:
	return enabled and partner_hp[idx] > 0 and assist_cd[idx] <= 0.0 and assist_timer[idx] <= 0.0 and duel.caster == null and not duel.over


func can_tag(idx: int) -> bool:
	var side = duel if idx == 0 else duel.cpu
	return enabled and partner_hp[idx] > 0 and tag_cd[idx] <= 0.0 and duel.caster == null and not duel.over and side.hp > 0


func trigger_assist(idx: int) -> bool:
	if not can_assist(idx):
		return false
	var side = duel if idx == 0 else duel.cpu
	var prof: Dictionary = partners[idx]
	assist_cd[idx] = ASSIST_COOLDOWN
	assist_timer[idx] = 0.72
	assist_struck[idx] = false
	side.flash("HỖ TRỢ · " + prof.school + "!")
	if not simulate and idx < _assist_actors.size() and is_instance_valid(_assist_actors[idx]):
		var actor := _assist_actors[idx]
		actor.apply_profile(prof)
		var right_v: Vector3 = side.player.basis.x * (1.25 if idx == 0 else -1.25)
		var spawn_p: Vector3 = side.player.position + right_v - side.player.basis.z * 0.45
		var planar := Vector2(spawn_p.x, spawn_p.z).limit_length(Fighter.LIMIT - 0.3)
		actor.position = Vector3(planar.x, 0.0, planar.y)
		var look_d: Vector3 = side.rival.position - actor.position
		look_d.y = 0.0
		if look_d.length_squared() > 0.01:
			actor.rotation.y = atan2(look_d.x, look_d.z)
		actor.visible = true
		actor.reset_physics_interpolation()
		duel.arena.sound("tag", 1.12)
		duel.arena.illuminate(actor.global_position + Vector3.UP * 1.2, prof.color, 0.95)
		if duel.arena.has_method("vibrate"):
			duel.arena.vibrate(22)
	return true


func trigger_tag(idx: int, forced := false) -> bool:
	if not enabled or partner_hp[idx] <= 0 or duel.caster != null:
		return false
	if not forced and tag_cd[idx] > 0.0:
		return false
	var side = duel if idx == 0 else duel.cpu
	var old_prof: Dictionary = side.profile
	var old_hp: int = maxi(0, side.hp)
	var old_max: int = side.max_hp_limit
	var new_prof: Dictionary = partners[idx]
	var new_hp: int = partner_hp[idx]
	var new_max: int = partner_max_hp[idx]

	# Swap active fighter with reserve partner
	partners[idx] = old_prof
	partner_hp[idx] = old_hp
	partner_max_hp[idx] = old_max
	# Outgoing wounded fighter gets recoverable blue HP while resting on bench!
	partner_blue_hp[idx] = minf(float(old_max), float(old_hp) + 220.0) if old_hp > 0 else 0.0

	side.profile = new_prof
	side.max_hp_limit = new_max
	side.hp = new_hp
	side.marks = 0
	side.deadline = side.hp > 0 and side.hp < roundi(side.max_hp_limit * side.RULES.deadline.belowHp)
	side.player.slowed = 0.0
	side.player.stun = 0.0
	side.player.broken = 0.0
	side.player.reaction.clear()
	side.player.reaction.invulnerable = 0.45 if forced else 0.25
	side._interrupt()
	side.player.apply_profile(new_prof)
	if not simulate:
		side.warm_sign()
		side.player.footprints.emit_at(side.player.global_position, 1.35, false, 1.0)
		duel.arena.sound("tag", 0.92 if forced else 1.04)
		duel.arena.illuminate(side.player.global_position + Vector3.UP * 1.25, new_prof.color, 1.25)
		if duel.arena.has_method("trigger_shockwave"):
			duel.arena.trigger_shockwave(side.player.global_position + Vector3.UP * 1.1, new_prof.color, 0.26)
		if duel.arena.has_method("vibrate"):
			duel.arena.vibrate(40 if forced else 26)
	tag_cd[idx] = TAG_COOLDOWN
	assist_timer[idx] = 0.0
	if idx < _assist_actors.size() and is_instance_valid(_assist_actors[idx]):
		_assist_actors[idx].visible = false
	side.flash(("ĐỔI NGƯỜI KHẨN CẤP · " if forced else "ĐỔI NGƯỜI · ") + new_prof.school + "!")
	if duel.has_method("notice"):
		duel.notice(("TIẾP SỨC 2v2 · " if forced else "TAG IN · ") + new_prof.school)
	return true


func try_rescue_ko(idx: int) -> bool:
	if not enabled or partner_hp[idx] <= 0:
		return false
	return trigger_tag(idx, true)


func step(dt: float) -> void:
	if not enabled or not is_instance_valid(duel) or duel.over or duel.caster != null:
		return
	for i in 2:
		tag_cd[i] = maxf(0.0, tag_cd[i] - dt)
		assist_cd[i] = maxf(0.0, assist_cd[i] - dt)
		# Passive Blue-HP recovery for resting teammate
		if partner_hp[i] > 0 and float(partner_hp[i]) < partner_blue_hp[i]:
			var next_hp: float = minf(partner_blue_hp[i], float(partner_hp[i]) + BLUE_REGEN_PER_SEC * dt)
			partner_hp[i] = mini(partner_max_hp[i], roundi(next_hp))
		# Active 3D Assist Attack timeline
		if assist_timer[i] > 0.0:
			assist_timer[i] = maxf(0.0, assist_timer[i] - dt)
			var progress: float = 1.0 - (assist_timer[i] / 0.72)
			var side = duel if i == 0 else duel.cpu
			var prof: Dictionary = partners[i]
			if not simulate and i < _assist_actors.size() and is_instance_valid(_assist_actors[i]):
				var actor := _assist_actors[i]
				actor.avatar.perform(4, clampf(progress * 1.15, 0.0, 1.0), 0.42, 0.62)
				if progress < 0.42:
					var dir: Vector3 = side.rival.position - actor.position
					dir.y = 0.0
					if dir.length() > 1.35:
						actor.position += dir.normalized() * 6.5 * dt
			if not assist_struck[i] and progress >= 0.42:
				assist_struck[i] = true
				_fire_assist_impact(side, prof)
			if assist_timer[i] <= 0.0 and i < _assist_actors.size() and is_instance_valid(_assist_actors[i]):
				_assist_actors[i].visible = false

	# Smart AI Tag-Team decisions (only in non-training vs AI matches)
	if duel.practice_mode < 0 and not duel.online:
		_ai_think -= dt
		if _ai_think <= 0.0:
			_ai_think = duel.rng.randf_range(2.2, 3.8)
			var cpu = duel.cpu
			var hp_ratio := float(cpu.hp) / float(maxi(1, cpu.max_hp_limit))
			var partner_ratio := float(partner_hp[1]) / float(maxi(1, partner_max_hp[1]))
			if hp_ratio < 0.34 and partner_ratio > 0.55 and can_tag(1):
				trigger_tag(1, false)
			elif can_assist(1) and cpu.player.position.distance_to(duel.player.position) <= 4.8:
				trigger_assist(1)


func _fire_assist_impact(side, prof: Dictionary) -> void:
	var dist: float = side.player.position.distance_to(side.rival.position)
	if not simulate:
		side._spawn_at(prof.id, side.player.position + Vector3.UP * 1.15, side.rival.position + Vector3.UP * 1.0)
		duel.arena.sound("hit3", 1.05)
	if dist <= 4.8:
		if side.deal(34, true, false, -1, 4, 22.0):
			match prof.id:
				"uth":
					if side.rival.broken <= 0.0:
						side.rival.react(Fighter.Reaction.AIR, (side.rival.position - side.player.position).normalized(), side.foe.hp <= 0)
				"uel":
					var drain := minf(16.0, side.foe.energy)
					side.foe.energy = maxf(0.0, side.foe.energy - drain)
					side.energy = minf(100.0, side.energy + drain)
				"ussh":
					side.rival.slowed = maxf(side.rival.slowed, 1.5)
				"hcmus":
					side.foe.pull_toward(side.player.position, 1.35)
				"uit":
					side.foe._interrupt()
				"hcmut":
					side.rival.reaction.slide = 1.25
