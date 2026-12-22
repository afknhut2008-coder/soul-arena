extends Camera3D

# Isolate the player and two screen-space bands from the arena for a combo close-up.
const AURA = preload("res://scenes/arena/resonance.gdshader")
const ACCENTS := {
	"hcmut": Color("2689ff"), "ussh": Color("ff3768"),
	"hcmus": Color("00cacc"), "uit": Color("ae3aff"),
	"uth": Color("00e8b2"), "uel": Color("f59d3d")
}
var _passes: Array[ShaderMaterial] = []

func _ready() -> void:
	cull_mask = 2
	fov = 34.0
	near = 0.04
	for foreground in [false, true]:
		var card := MeshInstance3D.new()
		card.mesh = QuadMesh.new()
		card.layers = 2
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		card.position.z = -1.0 if foreground else -6.0
		var paint := ShaderMaterial.new()
		paint.shader = AURA
		paint.set_shader_parameter("veil", foreground)
		paint.render_priority = 8 if foreground else -8
		card.material_override = paint
		add_child(card)
		_passes.append(paint)
	visible = false

func compose(avatar: Node3D, school: Dictionary, t: float) -> void:
	visible = true
	if not current:
		make_current()
	var rig: Skeleton3D = avatar.rig
	var frame := rig.global_transform * rig.get_bone_global_pose(avatar.joints.Head)
	var dir := 1.0 if school.id in ["hcmut","uit"] else -1.0
	var angle := dir*lerpf(0.66,0.065,smoothstep(0.0,0.92,t))
	if school.id == "hcmut":
		# Wide mechanical cuffs frame both cheeks during the double-arm wind-up.
		angle = 0.18 - 0.24*t
	var rise := smoothstep(0.,.78,t)
	var target := frame * Vector3(0.0 if school.id=="hcmut" else .067-.035*rise,.044+.044*rise,.043)
	var distance := lerpf(1.38,.842,sqrt(t))
	global_position = target + frame.basis * (Vector3(0,0,distance).rotated(Vector3.UP,angle) + Vector3.UP*(0.105-0.118*t))
	look_at(target,Vector3.UP)
	rotate_object_local(Vector3.BACK,dir*(0.17-0.23*t))
	for paint in _passes:
		paint.set_shader_parameter("tint",school.color)
		paint.set_shader_parameter("accent",ACCENTS.get(school.id, school.color))
		paint.set_shader_parameter("style",mini(3, maxi(0, ACCENTS.keys().find(str(school.get("base", school.id))))))
		paint.set_shader_parameter("progress",t)
	avatar.charge_expression(t)

func finish(camera: Camera3D) -> void:
	if visible:
		visible = false
		camera.make_current()

