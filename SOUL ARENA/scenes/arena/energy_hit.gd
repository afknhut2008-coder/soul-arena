extends Node3D

# A pair of camera-facing meshes in world space, shared by successive strikes.
const SHADER=preload("res://scenes/arena/erode_vfx.gdshader")
const CLOUD=preload("res://assets/vfx/vfx_noise_erode.png")
const SLASH=preload("res://assets/vfx/vfx_slash_arc.png")
const STAR=preload("res://assets/vfx/vfx_impact_star.png")
var slash:MeshInstance3D
var spark:MeshInstance3D

func _ready()->void:
	slash=_part(SLASH,8)
	spark=_part(STAR,9)
	hide()

func _part(mask:Texture2D, order:int)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	var material:=ShaderMaterial.new()
	material.shader=SHADER
	material.render_priority=order
	material.set_shader_parameter("noise_tex",CLOUD)
	material.set_shader_parameter("mask_tex",mask)
	node.mesh=QuadMesh.new()
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override=material
	node.physics_interpolation_mode=PHYSICS_INTERPOLATION_MODE_OFF
	add_child(node)
	return node

func colorize(tint:Color)->void:
	for node in [slash,spark]:
		node.material_override.set_shader_parameter("edge_color",tint)
		node.material_override.set_shader_parameter("core_color",Color(1.,.98,.93))
		node.material_override.set_shader_parameter("emission_strength",1.32)

func draw_hit(start:Vector3, end:Vector3, t:float, size:float, ink:bool, contact:=true)->void:
	var lens:=get_viewport().get_camera_3d()
	if not lens: return
	show()
	var camera:=lens.global_basis
	var span:=camera.inverse()*(end-start)
	var angle:=atan2(span.y,span.x)
	var width:=maxf(.6*size,Vector2(span.x,span.y).length()*1.15)
	var facing:=camera*Basis(Vector3.BACK,angle)
	var center:=start.lerp(end,.50)+camera.z*.19
	var height:=minf(width*.56,size*.59)
	slash.global_transform=Transform3D(facing.scaled_local(Vector3(width,height,1.)),center)
	slash.material_override.set_shader_parameter("erosion_progress",t)
	spark.visible=contact
	if contact:
		var radius:=size*(.92+.45*smoothstep(0.,.3,t))
		spark.global_transform=Transform3D(camera.scaled_local(Vector3(radius,radius,1.)),end+camera.z*.39)
		spark.material_override.set_shader_parameter("erosion_progress",t)
		spark.material_override.set_shader_parameter("ink_frame",ink)
