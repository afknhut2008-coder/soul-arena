extends Node3D

# Two reusable footprint quads per fighter. World-anchored, never dragged by a dash.
const LIMIT := 3
var slots:Array[MeshInstance3D] = []
var ages := PackedFloat32Array()
var next := 0
var tint := Color.WHITE

func _ready() -> void:
	if get_parent().simulate:
		set_process(false)
		return
	top_level = true
	global_transform = Transform3D.IDENTITY
	ages.resize(LIMIT)
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.,2.)
	for i in LIMIT:
		var part := MeshInstance3D.new()
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://scenes/arena/footwork.gdshader")
		if i==2:
			var burst:=QuadMesh.new()
			burst.size=Vector2(2.,2.)
			part.mesh=burst
			paint.set_shader_parameter("guard",true)
		else:
			part.mesh = plane
		part.material_override = paint
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
		slots.append(part)
	clear()

func clear() -> void:
	for part in slots: part.visible = false
	set_process(false)

func emit_at(point:Vector3, size:float, scrape:bool, strength:float) -> void:
	var part := slots[next]
	ages[next] = 0.
	next = (next+1)%2
	part.position = point+Vector3.UP*.032
	part.scale = Vector3(size,1.,size)
	var mat:ShaderMaterial = part.material_override
	mat.set_shader_parameter("phase",0.)
	mat.set_shader_parameter("scrape",scrape)
	mat.set_shader_parameter("strength",strength)
	mat.set_shader_parameter("tint",Color("ffad51") if scrape else tint)
	part.visible = true
	set_process(true)

func shield_sparks(at:Vector3) -> void:
	var part:=slots[2]
	ages[2]=0.
	part.position=at
	var paint:ShaderMaterial=part.material_override
	paint.set_shader_parameter("phase",0.)
	paint.set_shader_parameter("tint",tint)
	part.visible=true
	set_process(true)

func _process(dt:float) -> void:
	var alive := false
	for i in LIMIT:
		if not slots[i].visible: continue
		ages[i] += dt/.32
		if ages[i]>=1.:
			slots[i].visible = false
		else:
			alive = true
			slots[i].material_override.set_shader_parameter("phase",ages[i])
	if not alive: set_process(false)
