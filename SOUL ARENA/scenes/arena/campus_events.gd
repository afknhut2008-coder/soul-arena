extends Node3D

# Campus Chaos ("Sự Kiện Giảng Đường") — optional Arena Events & Pickups module.
# Spawns collectible 3D power-ups (Cà Phê Sữa Đá / Đề Cương Ôn Tủ) and activates
# a shrinking crimson "Vòng Bo Deadline" electric ring in the late match!

const PICKUP_INTERVAL := 15.5
const FIRST_SPAWN := 8.5
const PICKUP_RADIUS := 1.15
const RING_START_TIME := 34.0
const RING_MIN_RADIUS := 4.65
const RING_MAX_RADIUS := 6.85

var duel
var simulate := false
var enabled := false

var pickup_active := false
var pickup_type := 0 # 0 = Cà Phê Sữa Đá, 1 = Đề Cương Ôn Tủ
var pickup_pos := Vector3.ZERO
var _spawn_timer := FIRST_SPAWN
var _clock := 0.0
var ring_active := false
var ring_radius := RING_MAX_RADIUS
var _zap_cd := [0.0, 0.0]

var _pickup_root: Node3D
var _coffee_mesh: Node3D
var _scroll_mesh: Node3D
var _beacon_mesh: MeshInstance3D
var _beacon_mat: StandardMaterial3D
var _ring_mesh: MeshInstance3D
var _ring_mat: StandardMaterial3D


func setup(d) -> void:
	duel = d
	simulate = d.simulate
	if not simulate:
		_build_visuals()
	reset()


func reset() -> void:
	pickup_active = false
	pickup_type = 0
	_spawn_timer = FIRST_SPAWN
	_clock = 0.0
	ring_active = false
	ring_radius = RING_MAX_RADIUS
	_zap_cd = [0.0, 0.0]
	if is_instance_valid(_pickup_root):
		_pickup_root.visible = false
	if is_instance_valid(_ring_mesh):
		_ring_mesh.visible = false


func _build_visuals() -> void:
	_pickup_root = Node3D.new()
	_pickup_root.visible = false
	add_child(_pickup_root)

	# Vertical translucent pickup beacon beam
	var bm := CylinderMesh.new()
	bm.top_radius = 0.24
	bm.bottom_radius = 0.56
	bm.height = 4.2
	bm.radial_segments = 16
	bm.cap_top = false
	bm.cap_bottom = false
	_beacon_mat = StandardMaterial3D.new()
	_beacon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beacon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beacon_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beacon_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beacon_mat.albedo_color = Color(0.28, 0.92, 1.0, 0.30)
	_beacon_mesh = MeshInstance3D.new()
	_beacon_mesh.mesh = bm
	_beacon_mesh.material_override = _beacon_mat
	_beacon_mesh.position = Vector3(0.0, 2.1, 0.0)
	_beacon_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pickup_root.add_child(_beacon_mesh)

	# Type 0: Stylized 3D Cà Phê Sữa Đá cup!
	_coffee_mesh = Node3D.new()
	var cup := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.24
	cm.bottom_radius = 0.16
	cm.height = 0.52
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.albedo_color = Color("b66c34")
	cup.mesh = cm
	cup.material_override = cmat
	cup.position = Vector3(0.0, 0.85, 0.0)
	_coffee_mesh.add_child(cup)
	var foam := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 0.25
	fm.bottom_radius = 0.24
	fm.height = 0.10
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.albedo_color = Color("fff5e0")
	foam.mesh = fm
	foam.material_override = fmat
	foam.position = Vector3(0.0, 1.13, 0.0)
	_coffee_mesh.add_child(foam)
	var straw := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.028
	sm.bottom_radius = 0.028
	sm.height = 0.42
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color("00e89c")
	straw.mesh = sm
	straw.material_override = smat
	straw.position = Vector3(0.08, 1.32, 0.0)
	straw.rotation = Vector3(0.0, 0.0, -0.26)
	_coffee_mesh.add_child(straw)
	_pickup_root.add_child(_coffee_mesh)

	# Type 1: Stylized 3D Đề Cương Ôn Tủ golden tome!
	_scroll_mesh = Node3D.new()
	var book := MeshInstance3D.new()
	var bxm := BoxMesh.new()
	bxm.size = Vector3(0.46, 0.58, 0.14)
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color("ffd24a")
	book.mesh = bxm
	book.material_override = bmat
	book.position = Vector3(0.0, 0.96, 0.0)
	book.rotation = Vector3(0.24, 0.0, 0.18)
	_scroll_mesh.add_child(book)
	var halo := MeshInstance3D.new()
	var hm := TorusMesh.new()
	hm.inner_radius = 0.42
	hm.outer_radius = 0.48
	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.albedo_color = Color("fff2a6")
	halo.mesh = hm
	halo.material_override = hmat
	halo.position = Vector3(0.0, 0.96, 0.0)
	halo.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	_scroll_mesh.add_child(halo)
	_pickup_root.add_child(_scroll_mesh)

	# Shrinking Crimson Vòng Bo Deadline Ring
	var rm := TorusMesh.new()
	rm.inner_radius = 0.97
	rm.outer_radius = 1.03
	rm.rings = 48
	rm.ring_segments = 8
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ring_mat.albedo_color = Color(1.0, 0.22, 0.18, 0.85)
	_ring_mesh = MeshInstance3D.new()
	_ring_mesh.mesh = rm
	_ring_mesh.material_override = _ring_mat
	_ring_mesh.position = Vector3(0.0, 0.22, 0.0)
	_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring_mesh.visible = false
	add_child(_ring_mesh)


func spawn_pickup(force_type := -1) -> void:
	var ang: float = duel.rng.randf() * TAU
	var rad: float = duel.rng.randf_range(1.4, 3.8)
	pickup_pos = Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)
	pickup_type = force_type if force_type >= 0 else (duel.rng.randi() % 2)
	pickup_active = true
	if not simulate and is_instance_valid(_pickup_root):
		_pickup_root.position = pickup_pos
		_pickup_root.visible = true
		_coffee_mesh.visible = pickup_type == 0
		_scroll_mesh.visible = pickup_type == 1
		_beacon_mat.albedo_color = Color(0.25, 0.92, 0.78, 0.34) if pickup_type == 0 else Color(1.0, 0.82, 0.28, 0.36)
		duel.arena.sound("pickup", 0.85)
	duel.notice("☕ CÀ PHÊ SỮA ĐÁ RƠI GIỮA SÂN!" if pickup_type == 0 else "📄 ĐỀ CƯƠNG ÔN TỦ XUẤT HIỆN!")


func step(dt: float) -> void:
	if not enabled or not is_instance_valid(duel) or duel.over or duel.practice_mode >= 0:
		return
	_clock += dt
	for i in 2:
		_zap_cd[i] = maxf(0.0, _zap_cd[i] - dt)

	# 1. Collectible Spawning & Collection
	if not pickup_active:
		_spawn_timer -= dt
		if _spawn_timer <= 0.0:
			spawn_pickup()
			_spawn_timer = PICKUP_INTERVAL
	else:
		if not simulate and is_instance_valid(_pickup_root):
			_pickup_root.position = pickup_pos + Vector3(0.0, 0.14 * sin(_clock * 4.2), 0.0)
			_coffee_mesh.rotation.y = _clock * 2.1
			_scroll_mesh.rotation.y = _clock * 2.6
		var sides := [duel, duel.cpu]
		for side in sides:
			if side.hp <= 0:
				continue
			var d := Vector2(side.player.position.x - pickup_pos.x, side.player.position.z - pickup_pos.z).length()
			if d <= PICKUP_RADIUS:
				_collect(side)
				break

	# 2. Shrinking Vòng Bo Deadline Ring
	var want_ring: bool = duel.elapsed_time >= RING_START_TIME or duel.deadline or duel.cpu.deadline
	if want_ring:
		if not ring_active:
			ring_active = true
			duel.notice("🚨 VÒNG BO DEADLINE THU HẸP!")
		ring_radius = maxf(RING_MIN_RADIUS, ring_radius - dt * 0.095)
		if not simulate and is_instance_valid(_ring_mesh):
			_ring_mesh.visible = true
			_ring_mesh.scale = Vector3(ring_radius, 1.0, ring_radius)
			_ring_mat.albedo_color = Color(1.0, 0.22, 0.16, 0.65 + 0.28 * sin(_clock * 11.0))
		var sides := [duel, duel.cpu]
		for idx in 2:
			var side = sides[idx]
			if side.hp <= 0 or _zap_cd[idx] > 0.0:
				continue
			var planar := Vector2(side.player.position.x, side.player.position.z)
			if planar.length() > ring_radius - 0.12:
				_zap_cd[idx] = 1.15
				var inward := -planar.normalized()
				var safe_p := planar.normalized() * (ring_radius - 0.65)
				side.player.position.x = safe_p.x
				side.player.position.z = safe_p.y
				side.wound(32)
				side.flash("⚡ VÒNG BO −32!")
				if not simulate:
					side.player.react(side.Fighter.Reaction.STUMBLE, Vector3(inward.x, 0.0, inward.y), side.hp <= 0)
					duel.arena.sound("break", 1.35)
					duel.arena.illuminate(side.player.global_position + Vector3.UP * 1.1, Color("ff4433"), 1.0)
					if duel.arena.has_method("vibrate"):
						duel.arena.vibrate(32)


func _collect(side) -> void:
	pickup_active = false
	_spawn_timer = PICKUP_INTERVAL
	if is_instance_valid(_pickup_root):
		_pickup_root.visible = false
	if pickup_type == 0:
		side.hp = mini(side.max_hp_limit, side.hp + 180)
		side.speed_boost = maxf(side.speed_boost, 6.0)
		side.flash("☕ +180 HP · TĂNG TỐC!")
	else:
		side.charge(45.0, true)
		side.skill_cooldown = 0.0
		side.tech_cooldown = 0.0
		side.flash("📄 +45% NỘ · HỒI CHIÊU!")
	if not simulate:
		duel.arena.sound("pickup", 1.12)
		duel.arena.illuminate(side.player.global_position + Vector3.UP * 1.2, Color("62ffa8") if pickup_type == 0 else Color("ffd97d"), 1.15)
		if duel.arena.has_method("vibrate"):
			duel.arena.vibrate(24)
