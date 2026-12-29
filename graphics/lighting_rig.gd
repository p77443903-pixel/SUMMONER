class_name LightingRig
extends Node3D
## MODULE 01 PASS 1 — Three-Point Cinematic Lighting + IBL + selective Bloom rig.
## Godot equivalent of src/graphics/LightingRig.js. Applied per-arena by ArenaManager:
##  - Key:   warm gold (day) or biome sun with 2048 shadow map / tight shadow frustum.
##  - Fill:  hemisphere-style cool ambient directional fill (no shadows).
##  - Rim:   camera-relative back/rim light for crisp anime-3D silhouette pop.
##  - IBL:   procedural gradient sky used as Sky ambient + reflection/radiance source.
##  - Bloom: ACES Filmic tone mapping + high-threshold selective glow (0.85).

const EXPOSURE := 1.15
const BLOOM_THRESHOLD := 0.85
const BLOOM_INTENSITY := 0.45
const RIM_BASE_PITCH_DEG := -26.0

@export var world_environment: WorldEnvironment
@export var sun_light: DirectionalLight3D
@export var fill_light: DirectionalLight3D
@export var rim_light: DirectionalLight3D
@export var camera_rig: ThirdPersonCamera

var current_biome: Dictionary = {}


func _ready() -> void:
	_configure_rig_nodes()
	_configure_environment()


func _process(_delta: float) -> void:
	_update_rim_orientation()


func _configure_rig_nodes() -> void:
	if sun_light != null:
		sun_light.shadow_enabled = true
		sun_light.shadow_blur = 1.15
		sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun_light.directional_shadow_max_distance = 62.0
		sun_light.directional_shadow_fade_start = 0.82
		sun_light.shadow_bias = 0.04
		sun_light.shadow_normal_bias = 1.2
	if fill_light != null:
		fill_light.shadow_enabled = false
		fill_light.light_energy = 0.26
		fill_light.light_specular = 0.15
	if rim_light != null:
		rim_light.shadow_enabled = false
		rim_light.light_energy = 0.62
		rim_light.light_specular = 0.35
	_update_rim_orientation()


func _configure_environment() -> void:
	if world_environment == null or world_environment.environment == null:
		return
	var env: Environment = world_environment.environment

	# Sky radiance feeds both IBL ambient and metallic/pbr reflections (PMREM equivalent).
	if env.sky != null:
		env.sky.radiance_size = Sky.RADIANCE_SIZE_128
		env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
		if not (env.sky.sky_material is ShaderMaterial):
			var sky_mat := ShaderMaterial.new()
			sky_mat.shader = load("res://assets/shaders/sky_gradient.gdshader") as Shader
			env.sky.sky_material = sky_mat

	# Renderer / tone mapping / IBL.
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = EXPOSURE
	env.tonemap_white = 1.08

	# Selective bloom: high HDR threshold so only emissive runes/blades/molten veins bloom.
	env.glow_enabled = true
	env.glow_hdr_threshold = BLOOM_THRESHOLD
	env.glow_hdr_scale = 2.0
	env.glow_intensity = BLOOM_INTENSITY
	env.glow_strength = 1.0
	env.glow_bloom = 0.025
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN

	env.fog_enabled = true
	env.fog_sky_affect = 0.35
	env.fog_aerial_perspective = 0.40

	# Subtle cinematic grade.
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.10


func apply_biome(d: Dictionary) -> void:
	## Apply per-arena sky, fog, key/fill/rim colors and tone-mapped glow.
	current_biome = d
	if d.is_empty():
		return
	_configure_environment()
	if world_environment != null and world_environment.environment != null:
		# Bright realms override the default exposure so characters and effects stay readable.
		world_environment.environment.tonemap_exposure = float(d.get("exposure", EXPOSURE))

	var env: Environment = world_environment.environment if world_environment != null else null
	if env != null:
		var sky_top: Color = d.get("sky_top", Color(0.10, 0.28, 0.78)) as Color
		var sky_horizon: Color = d.get("sky_horizon", Color(0.94, 0.84, 0.72)) as Color
		var ground_col: Color = d.get("ground_color", Color(0.42, 0.58, 0.86)) as Color
		var sun_col: Color = d.get("sun_color", Color(1.0, 0.90, 0.68)) as Color
		var ambient_col: Color = d.get("ambient_color", Color(0.62, 0.72, 0.94)) as Color
		var accent_col: Color = d.get("accent_color", Color(0.24, 0.88, 1.0)) as Color

		if env.sky != null and env.sky.sky_material is ShaderMaterial:
			var sm := env.sky.sky_material as ShaderMaterial
			# West horizon = gold/sapphire sacred light; East = obsidian crimson border.
			var west_col: Color = sky_horizon.lerp(Color(1.0, 0.86, 0.56), 0.55).lerp(accent_col, 0.12)
			var east_col: Color = Color(0.30, 0.06, 0.08, 1.0).lerp(sky_top, 0.30)
			sm.set_shader_parameter("zenith_color", sky_top)
			sm.set_shader_parameter("horizon_color", sky_horizon.lerp(Color(0.56, 0.48, 0.50), 0.28))
			sm.set_shader_parameter("west_color", west_col)
			sm.set_shader_parameter("east_color", east_col)
			sm.set_shader_parameter("ground_color", ground_col)
			sm.set_shader_parameter("sun_glow_color", sun_col.lerp(Color(1.0, 0.95, 0.82), 0.35))
			sm.set_shader_parameter("energy", 1.05)

		# IBL ambient from sky, with per-biome energy budget.
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = 1.0
		env.ambient_light_energy = clampf(float(d.get("ambient_energy", 0.40)) * 1.35, 0.28, 0.92)

		# Biome-reactive exponential fog.
		env.fog_enabled = true
		env.fog_light_color = d.get("fog_color", Color(0.84, 0.84, 0.96)) as Color
		env.fog_density = float(d.get("fog_density", 0.0009)) + 0.0004
		env.fog_sky_affect = 0.35
		env.fog_aerial_perspective = 0.40

		# Selective bloom is locked to the Module 01 card: threshold 0.85, strength 0.45.
		env.glow_enabled = true
		env.glow_hdr_threshold = BLOOM_THRESHOLD
		env.glow_intensity = BLOOM_INTENSITY
		env.glow_hdr_scale = 2.0
		env.glow_bloom = 0.04
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN

		# Ambient fill light color mirrors the hemisphere sky/ground fill.
		if fill_light != null:
			fill_light.light_color = ambient_col.lerp(sky_horizon, 0.22)
			fill_light.light_energy = clampf(0.18 + float(d.get("ambient_energy", 0.32)) * 0.24, 0.20, 0.36)
			fill_light.shadow_enabled = false

		if rim_light != null:
			rim_light.light_color = accent_col.lerp(Color(1.0, 0.90, 0.74), 0.45)
			rim_light.light_energy = clampf(0.52 + float(d.get("glow_intensity", 0.55)) * 0.20, 0.52, 0.76)
			rim_light.shadow_enabled = false

	if sun_light != null:
		var sun_color: Color = d.get("sun_color", Color(1.0, 0.90, 0.68)) as Color
		sun_light.light_color = sun_color
		sun_light.light_energy = float(d.get("sun_energy", 0.80))
		sun_light.rotation_degrees = Vector3(float(d.get("sun_rot_x", -30.0)), float(d.get("sun_rot_y", -32.0)), 0.0)
		if fill_light != null:
			fill_light.rotation_degrees = Vector3(-18.0, float(d.get("sun_rot_y", -32.0)) + 152.0, 0.0)
	_update_rim_orientation()


func _update_rim_orientation() -> void:
	if rim_light == null:
		return
	var yaw: float = camera_rig.yaw if camera_rig != null else 0.0
	# Opposite the camera so the back edge of armour/capes catches a crisp warm-sapphire rim.
	rim_light.rotation_degrees = Vector3(RIM_BASE_PITCH_DEG, rad_to_deg(yaw) + 180.0 - 18.0, 0.0)
