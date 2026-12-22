extends MeshInstance3D

# One reusable view-facing strip from the animated weapon to the victim.
# Both attachment points follow the rendered skeleton through launch/recoil.
var source
var victim
var paint:=ShaderMaterial.new()
var life:=0.
var elapsed:=0.
var move:=0
var start:=Vector3.ZERO
var stop:=Vector3.ZERO
var energy:=preload("res://scenes/arena/energy_hit.gd").new()

func setup(side)->void:
	add_child(energy)
	energy.colorize(side.profile.color)
	source=side.player.avatar
	victim=side.rival.avatar
	mesh=QuadMesh.new()
	custom_aabb=AABB(Vector3(-12.,-5.,-12.),Vector3(24.,14.,24.))
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paint.shader=preload("res://scenes/arena/contact_arc.gdshader")
	paint.render_priority=7
	paint.set_shader_parameter("tint",side.profile.color)
	paint.set_shader_parameter("school",source._identity)
	material_override=paint
	process_priority=5
	clear()

func clear()->void:
	hide()
	set_process(false)

func fire(index:int,heavy:bool)->void:
	move=index
	life=.305 if heavy else .172
	elapsed=0.
	paint.set_shader_parameter("power",1. if heavy else .62)
	start=source.origin_for(move)
	stop=chest()
	if index==3:
		var side=get_parent()
		side.arena.accent(stop,side.profile.color,.34)
	show()
	set_process(true)
	_process(0.)

func chest()->Vector3:
	var spine:Transform3D=victim.rig.global_transform*victim.rig.get_bone_global_pose(victim.joints.Chest)
	return spine*Vector3(0.,.036,.092)

func _process(dt:float)->void:
	elapsed+=dt
	if elapsed>=life:
		clear()
		return
	start=source.origin_for(move)
	stop=chest()
	paint.set_shader_parameter("hand",start)
	paint.set_shader_parameter("contact",stop)
	paint.set_shader_parameter("phase",elapsed/life)
	energy.draw_hit(start,stop,elapsed/life,1.42 if move==3 else 1.05,false)
