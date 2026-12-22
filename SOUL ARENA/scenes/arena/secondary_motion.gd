extends RefCounted

# Angular spring chains in the anchor's local frame. The skin keeps the rest
# lengths, so stretching a strand cannot make it detach from its root.
const DT := 1.0 / 120.0
const COUNT := 5
const GROUPS := ["Bangs", "Pony", "Bow", "Cord", "CoatR", "CoatL", "SleeveR", "SleeveL", "PleatR", "PleatL", "CodeR", "CodeL"]
class Chain:
	var name: String
	var side: float
	var bones := PackedInt32Array()
	var deflection := PackedVector3Array()
	var speed := PackedVector3Array()
	var rate: float
	var limit: Vector3
	var thigh_id := -1
	var drive := Vector3.ZERO

var chains: Array[Chain] = []
var clock := 0.0
var _ready := false
var _position := Vector3.ZERO
var _speed := Vector3.ZERO
var _head := Basis.IDENTITY
var _hips := Basis.IDENTITY
var _accumulator := 0.0

func bind(joints: Dictionary) -> void:
	chains.clear()
	for key: String in GROUPS:
		if not joints.has(key+"0"):
			continue
		var c := Chain.new()
		c.name = key
		c.side = (-1.0 if key.ends_with("R") else 1.0)
		c.thigh_id = joints.ThighR if c.side<0. else joints.ThighL
		c.rate = 24.0
		c.limit = Vector3(.94,.51,.69)
		if key == "Bangs":
			c.rate = 38.0
			c.limit = Vector3(.17,.104,.162)
		elif key.begins_with("Pleat"):
			c.rate = 33.0
			c.limit = Vector3(.45,.22,.27)
		elif key.begins_with("Coat"):
			c.rate = 27.0
			c.limit = Vector3(.94,.45,.38)
		elif key == "Bow" or key.begins_with("Code"):
			c.rate = 20.5
		for j in COUNT:
			c.bones.append(joints[key+str(j)])
		c.deflection.resize(COUNT)
		c.speed.resize(COUNT)
		chains.append(c)
	reset()

func reset() -> void:
	_ready = false
	_accumulator = 0.
	_speed = Vector3.ZERO
	for c in chains:
		c.deflection.fill(Vector3.ZERO)
		c.speed.fill(Vector3.ZERO)

func update(dt: float, rig: Skeleton3D, joints: Dictionary, breeze: float, phase: float, gait: float) -> void:
	if dt <= 0.0:
		return
	dt = minf(.05,dt)
	var head := rig.global_basis * rig.get_bone_global_pose(joints.Head).basis
	var pelvis := rig.global_transform * rig.get_bone_global_pose(joints.Pelvis)
	var hips := pelvis.basis
	if not _ready or _position.distance_squared_to(pelvis.origin)>2.25:
		_ready = true
		_position = pelvis.origin
		_head = head
		_hips = hips
		_speed = Vector3.ZERO
	var vel := ((pelvis.origin-_position)/dt).limit_length(12.)
	_position = pelvis.origin
	var inertia := hips.inverse()*(vel-_speed).limit_length(9.)
	_speed = _speed.lerp(vel,1.-exp(-dt*13.))
	var flow := hips.inverse()*_speed
	var turn := clampf(_hips.z.cross(hips.z).y/dt,-10.,10.)
	# Tail and cloth receive the rotational impulse even on a planted pivot.
	var nod := _head.z.cross(head.z)/dt
	var spin := clampf(nod.y,-10.,10.)
	_head = head
	_hips = hips
	clock += dt
	var gravity := head.inverse()*Vector3.DOWN
	var hang := hips.inverse()*Vector3.DOWN
	var draft := clampf(.073*flow.z+.046*inertia.z+.021*flow.y+.029*inertia.y,-.22,.77)
	var across := clampf(-.048*flow.x-.044*inertia.x,-.48,.48)
	for c in chains:
		var s := c.side
		var wind := .085*breeze+.041*sin(clock*3.12+s*.74)
		var flutter := s*gait*sin(phase-.7)
		match c.name:
			"Bangs":
				# The crown is pinned. Bias away from the forehead on impact.
				c.drive = Vector3(clampf(-.021-.12*draft+gravity.z*.069-.005*nod.x,-.151,.037),-.007*spin,.047*breeze-.012*spin+.21*across)
			"Pony","Bow":
				var free := 1.16 if c.name=="Bow" else .79
				wind+=.012*turn
				var lift := .055+draft-.64*gravity.z+.38*absf(spin)*.09
				c.drive = Vector3(maxf(-.098,lift)+wind*.26,-.035*spin,across+gravity.x*.62+.057*spin+wind*1.36)*free
			"Cord":
				c.drive = Vector3(.035+draft+wind,-.021*turn,-.081+wind+across+.043*turn)
			"CoatL","CoatR":
				c.drive = Vector3(maxf(-.055,draft+.059+.06*flutter+wind*.51+.012*absf(turn)),-.044*turn+wind*.38,s*.048+.027*turn+across*.51+wind*.63)
			"SleeveL","SleeveR":
				var thigh := rig.get_bone_pose_rotation(c.thigh_id).get_euler().x
				c.drive = Vector3(minf(.015,.65*thigh-.14*absf(draft)-.05),-.024*turn,s*(.04+.064*absf(flutter))+across*.61+wind*.44)
			"PleatL","PleatR":
				var leg := rig.get_bone_pose_rotation(c.thigh_id).get_euler().x
				c.drive = Vector3(.55*leg+.35*draft+wind*.52,-.019*turn,s*(.058+.079*absf(flutter))+across*.36+wind*.39)
			"CodeL","CodeR":
				c.drive = Vector3(.089+.35*draft+.135*sin(clock*3.3+s),-.048*turn+s*wind,across+wind+.054*turn)
		if c.name != "Bangs" and c.name != "Pony" and c.name != "Bow":
			c.drive+=Vector3(-hang.z*.29,0.,hang.x*.33)
		c.drive = c.drive.clamp(-c.limit,c.limit)
	_accumulator += dt
	while _accumulator >= DT:
		_accumulator -= DT
		for c in chains:
			var parent := c.drive
			for i in COUNT:
				# Damped, semi-implicit integration. Angles here are absolute
				# offsets from bind in the parent anchor, not Euler sums.
				var a := c.deflection[i]
				var rate := c.rate*(1.-i*.055)
				var goal := parent*.68+c.drive*.32
				var v := c.speed[i]+((goal-a)*rate*rate-1.54*rate*c.speed[i])*DT
				var result := (a+DT*v).clamp(-c.limit,c.limit)
				c.speed[i] = v
				c.deflection[i] = result
				parent = result
	for c in chains:
		var last := Quaternion.IDENTITY
		for i in COUNT:
			var q := Quaternion.from_euler(c.deflection[i]*(.19+.2025*i))
			rig.set_bone_pose_rotation(c.bones[i],last.inverse()*q)
			last = q

