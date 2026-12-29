class_name PBRMaterialFactory
extends RefCounted
## MODULE 01 PASS 1 — Procedural PBR material pipeline.
## Godot equivalent of src/graphics/PBRTextures.js: every surface gets procedural albedo,
## bump-like normal perturbation, roughness variation and selective emissive pattern through
## one mobile-safe spatial shader (no bitmap imports, GL Compatibility friendly).

const SHADER_PATH := "res://assets/shaders/pbr_procedural.gdshader"

const ROYAL_IVORY := "royal_ivory"
const ROYAL_GOLD := "royal_gold"
const DIVINE_SAPPHIRE := "divine_sapphire"
const TEMPLE_STONE := "temple_stone"
const GILDED_BRICK := "gilded_brick"
const OBSIDIAN_MOLTEN := "obsidian_molten"

const PRESET_KEYS: Array[String] = [
	ROYAL_IVORY,
	ROYAL_GOLD,
	DIVINE_SAPPHIRE,
	TEMPLE_STONE,
	GILDED_BRICK,
	OBSIDIAN_MOLTEN,
]

## Locked Module 01 palette + material response values.
const PRESETS: Dictionary = {
	ROYAL_IVORY: {
		"pattern": 0.0,
		"base_color": Color(0.9725, 0.9647, 0.9412, 1.0), # #F8F6F0
		"accent_color": Color(0.68, 0.64, 0.54, 1.0),
		"emissive_color": Color(0.23, 0.51, 0.96, 1.0),
		"emissive_energy": 0.0,
		"roughness_base": 0.35,
		"roughness_variation": 0.10,
		"metallic": 0.15,
		"bump_strength": 0.36,
		"tile_scale": 3.0,
		"world_xz": false,
	},
	ROYAL_GOLD: {
		"pattern": 1.0,
		"base_color": Color(0.8314, 0.6431, 0.2745, 1.0), # #D4A446
		"accent_color": Color(1.0, 0.9412, 0.7216, 1.0),
		"emissive_color": Color(0.0, 0.0, 0.0, 1.0),
		"emissive_energy": 0.0,
		"roughness_base": 0.25,
		"roughness_variation": 0.10,
		"metallic": 0.88,
		"bump_strength": 0.52,
		"tile_scale": 2.4,
		"world_xz": false,
	},
	DIVINE_SAPPHIRE: {
		"pattern": 2.0,
		"base_color": Color(0.1137, 0.3059, 0.8471, 1.0), # #1D4ED8
		"accent_color": Color(0.3765, 0.6471, 0.9804, 1.0), # #60A5FA
		"emissive_color": Color(0.2314, 0.5098, 0.9647, 1.0), # #3B82F6
		"emissive_energy": 2.2,
		"roughness_base": 0.18,
		"roughness_variation": 0.05,
		"metallic": 0.20,
		"bump_strength": 0.40,
		"tile_scale": 2.2,
		"world_xz": false,
	},
	TEMPLE_STONE: {
		"pattern": 3.0,
		"base_color": Color(0.62, 0.58, 0.51, 1.0),
		"accent_color": Color(0.30, 0.27, 0.23, 1.0),
		"emissive_color": Color(0.24, 0.88, 1.0, 1.0),
		"emissive_energy": 0.0,
		"roughness_base": 0.85,
		"roughness_variation": 0.07,
		"metallic": 0.0,
		"bump_strength": 0.70,
		"tile_scale": 1.3,
		"world_xz": false,
	},
	GILDED_BRICK: {
		"pattern": 4.0,
		"base_color": Color(0.56, 0.47, 0.34, 1.0),
		"accent_color": Color(0.8314, 0.6431, 0.2745, 1.0),
		"emissive_color": Color(0.0, 0.0, 0.0, 1.0),
		"emissive_energy": 0.0,
		"roughness_base": 0.68,
		"roughness_variation": 0.10,
		"metallic": 0.25,
		"bump_strength": 0.58,
		"tile_scale": 1.15,
		"world_xz": false,
	},
	OBSIDIAN_MOLTEN: {
		"pattern": 5.0,
		"base_color": Color(0.0706, 0.0784, 0.1098, 1.0), # #12141C
		"accent_color": Color(0.48, 0.10, 0.07, 1.0),
		"emissive_color": Color(0.8627, 0.1490, 0.1490, 1.0), # #DC2626
		"emissive_energy": 2.4,
		"roughness_base": 0.35,
		"roughness_variation": 0.12,
		"metallic": 0.70,
		"bump_strength": 0.58,
		"tile_scale": 1.0,
		"world_xz": false,
	},
}

static var _shader: Shader = null
static var _preset_cache: Dictionary = {}


static func get_shader() -> Shader:
	if _shader == null:
		_shader = load(SHADER_PATH) as Shader
	return _shader


static func get_preset(preset_key: String) -> ShaderMaterial:
	## Shared cached preset material (for GOD armour, weapons, altar and Gold Arena assets).
	if not _preset_cache.has(preset_key):
		_preset_cache[preset_key] = create(preset_key)
	return _preset_cache[preset_key] as ShaderMaterial


static func create(preset_key: String, overrides: Dictionary = {}) -> ShaderMaterial:
	## Create a fresh procedural PBR material from a preset with optional shader-parameter overrides.
	var data: Dictionary = PRESETS.get(preset_key, PRESETS[TEMPLE_STONE]) as Dictionary
	var mat := ShaderMaterial.new()
	mat.shader = get_shader()
	for key: String in data.keys():
		mat.set_shader_parameter(key, data[key])
	for key: String in overrides.keys():
		mat.set_shader_parameter(key, overrides[key])
	mat.set_meta("pbr_preset", preset_key)
	return mat


static func get_preset_keys() -> Array[String]:
	return PRESET_KEYS.duplicate()
