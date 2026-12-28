class_name SummonPedestalPreview
extends SubViewport
## Phase 1 Summon Gate Lobby: live 3D SubViewport preview of the selected Champion,
## rotating slowly on a lit summoning pedestal, rendered behind the lobby's dark translucent
## fantasy UI cards. Reuses ChampionVisualBuilder so the preview always matches the in-combat
## silhouette exactly. Mobile/Compatibility renderer safe: tiny fixed-size offscreen viewport,
## one small DirectionalLight3D + one rim PointLight3D, no shadows.

var _champion_root: Node3D
var _pedestal_mesh: MeshInstance3D
var _rim_light: OmniLight3D
var _current_champion_id: String = ""
var _spin: float = 0.0


func _ready() -> void:
	if not (get_parent() is SubViewportContainer and (get_parent() as SubViewportContainer).stretch):
		size = Vector2i(360, 420)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	transparent_bg = true
	msaa_3d = Viewport.MSAA_DISABLED
	_build_scene()


func _process(delta: float) -> void:
	_spin += delta * 0.55
	if _champion_root != null:
		_champion_root.rotation.y = _spin


func show_champion(champ_id: String) -> void:
	if champ_id == _current_champion_id:
		return
	_current_champion_id = champ_id
	var champ: Dictionary = ChampionRegistry.get_champion(champ_id)
	ChampionVisualBuilder.build(_champion_root, champ)
	if _rim_light != null:
		_rim_light.light_color = champ.get("accent_color", Color(0.6, 0.8, 1.0)) as Color


func _build_scene() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.0, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.46, 0.52, 0.72)
	env.ambient_light_energy = 0.55
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	world_env.environment = env
	add_child(world_env)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 1.35, 3.1)
	cam.look_at_from_position(cam.position, Vector3(0.0, 1.05, 0.0), Vector3.UP)
	cam.fov = 38.0
	cam.current = true
	add_child(cam)

	# Key light (warm, from upper-front) + rim light (cool/accent, from behind) for a clean
	# "lit summoning pedestal" presentation look without needing real-time shadows.
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	key.light_energy = 1.15
	key.light_color = Color(1.0, 0.96, 0.88)
	key.shadow_enabled = false
	add_child(key)

	_rim_light = OmniLight3D.new()
	_rim_light.position = Vector3(0.0, 1.6, -1.6)
	_rim_light.light_energy = 3.2
	_rim_light.omni_range = 4.5
	_rim_light.light_color = Color(0.5, 0.82, 1.0)
	add_child(_rim_light)

	# Summoning pedestal: glowing stone disc + thin rune-ring the Champion stands on.
	_pedestal_mesh = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.85
	cm.bottom_radius = 0.95
	cm.height = 0.22
	cm.radial_segments = 28
	_pedestal_mesh.mesh = cm
	_pedestal_mesh.position = Vector3(0.0, -0.11, 0.0)
	var ped_mat := ShaderMaterial.new()
	ped_mat.shader = load("res://assets/shaders/toon_cel.gdshader") as Shader
	ped_mat.set_shader_parameter("albedo_color", Color(0.14, 0.14, 0.22))
	ped_mat.set_shader_parameter("shadow_tint", Color(0.06, 0.06, 0.12))
	ped_mat.set_shader_parameter("emission_color", Color(0.42, 0.72, 1.0))
	ped_mat.set_shader_parameter("emission_energy", 0.9)
	ped_mat.set_shader_parameter("rim_strength", 0.30)
	_pedestal_mesh.material_override = ped_mat
	add_child(_pedestal_mesh)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.62
	tm.outer_radius = 0.72
	tm.rings = 32
	tm.ring_segments = 5
	ring.mesh = tm
	ring.position = Vector3(0.0, -0.005, 0.0)
	ring.scale = Vector3(1.0, 0.25, 1.0)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color = Color(0.55, 0.85, 1.0, 0.85)
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = ring_mat
	add_child(ring)

	_champion_root = Node3D.new()
	_champion_root.name = "ChampionRoot"
	add_child(_champion_root)
