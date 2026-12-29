class_name ChampionPreview
extends SubViewportContainer
## Live 3D preview of the selected Champion turning on a lit summoning pedestal.

var champion_id: String = ""

var _viewport: SubViewport
var _turntable: Node3D
var _holder: Node3D
var _rune_mat: ShaderMaterial
var _glow_light: OmniLight3D


func _init() -> void:
	name = "ChampionPreview"
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	add_child(_viewport)
	_build_stage()


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_turntable.rotation.y += delta * 0.7


func set_active(active: bool) -> void:
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if active else SubViewport.UPDATE_DISABLED
	set_process(active)


func show_champion(champ: Dictionary) -> void:
	var cid: String = champ["id"] as String
	if cid == champion_id:
		return
	champion_id = cid
	for child: Node in _holder.get_children():
		_holder.remove_child(child)
		child.queue_free()
	var model := Node3D.new()
	_holder.add_child(model)
	ChampionVisualBuilder.build(model, champ)
	_rune_mat.set_shader_parameter("rune_color", champ["accent_color"] as Color)
	_glow_light.light_color = champ["accent_color"] as Color


func _build_stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.6, 0.85)
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_viewport.add_child(world_env)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38.0, -30.0, 0.0)
	key.light_energy = 0.65
	_viewport.add_child(key)

	_glow_light = OmniLight3D.new()
	_glow_light.position = Vector3(0.0, 0.5, 1.2)
	_glow_light.omni_range = 4.5
	_glow_light.light_energy = 0.6
	_viewport.add_child(_glow_light)

	var camera := Camera3D.new()
	camera.fov = 38.0
	camera.position = Vector3(0.0, 1.8, 5.6)
	camera.rotation_degrees.x = -8.0
	_viewport.add_child(camera)

	var pedestal := CylinderMesh.new()
	pedestal.top_radius = 1.05
	pedestal.bottom_radius = 1.25
	pedestal.height = 0.34
	pedestal.radial_segments = 32
	var stone := MeshInstance3D.new()
	stone.mesh = pedestal
	stone.material_override = ArenaMaterials.stone(Color(0.45, 0.45, 0.6), 1.6)
	stone.position.y = -0.17
	_viewport.add_child(stone)

	_rune_mat = ShaderMaterial.new()
	_rune_mat.shader = load("res://assets/shaders/summon_rune.gdshader") as Shader
	_rune_mat.set_shader_parameter("intensity", 1.6)
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.3, 2.3)
	var rune := MeshInstance3D.new()
	rune.mesh = plane
	rune.material_override = _rune_mat
	rune.position.y = 0.02
	_viewport.add_child(rune)

	_turntable = Node3D.new()
	_viewport.add_child(_turntable)
	_holder = Node3D.new()
	_turntable.add_child(_holder)
