class_name PropMaterials
extends RefCounted
## Shared cached cel/toon ShaderMaterials to minimize draw-state overhead on Android.

static var _cache: Dictionary = {}
static var _toon_shader: Shader


static func get_toon(
	key: String,
	albedo: Color,
	shadow: Color = Color(0.36, 0.40, 0.58, 1.0),
	emission: Color = Color(0.0, 0.0, 0.0, 1.0),
	emission_energy: float = 0.0,
	rim_color: Color = Color(0.82, 0.92, 1.0, 1.0),
	rim_strength: float = 0.14
) -> ShaderMaterial:
	if _cache.has(key):
		return _cache[key] as ShaderMaterial

	if _toon_shader == null:
		_toon_shader = load("res://assets/shaders/toon_cel.gdshader") as Shader

	var mat := ShaderMaterial.new()
	mat.shader = _toon_shader
	mat.set_shader_parameter("albedo_color", albedo)
	mat.set_shader_parameter("shadow_tint", shadow)
	mat.set_shader_parameter("emission_color", emission)
	mat.set_shader_parameter("emission_energy", emission_energy)
	mat.set_shader_parameter("rim_color", rim_color)
	mat.set_shader_parameter("rim_strength", rim_strength)
	_cache[key] = mat
	return mat


static func bark() -> ShaderMaterial:
	return get_toon("bark", Color(0.34, 0.23, 0.16), Color(0.20, 0.13, 0.14), Color.BLACK, 0.0, Color(0.75, 0.65, 0.55), 0.08)


static func forest_leaf_a() -> ShaderMaterial:
	return get_toon("forest_leaf_a", Color(0.20, 0.56, 0.26), Color(0.14, 0.34, 0.28), Color.BLACK, 0.0, Color(0.68, 0.95, 0.58), 0.20)


static func forest_leaf_b() -> ShaderMaterial:
	return get_toon("forest_leaf_b", Color(0.28, 0.66, 0.30), Color(0.16, 0.38, 0.30), Color.BLACK, 0.0, Color(0.78, 0.98, 0.62), 0.22)


static func alpine_leaf() -> ShaderMaterial:
	return get_toon("alpine_leaf", Color(0.18, 0.42, 0.36), Color(0.12, 0.24, 0.34), Color.BLACK, 0.0, Color(0.72, 0.90, 0.95), 0.22)


static func blossom_bush() -> ShaderMaterial:
	return get_toon("blossom_bush", Color(0.30, 0.60, 0.34), Color(0.18, 0.36, 0.32), Color.BLACK, 0.0, Color(0.82, 0.98, 0.72), 0.18)


static func stone_moss() -> ShaderMaterial:
	return get_toon("stone_moss", Color(0.46, 0.48, 0.50), Color(0.28, 0.32, 0.44), Color.BLACK, 0.0, Color(0.78, 0.86, 0.95), 0.10)


static func stone_granite() -> ShaderMaterial:
	return get_toon("stone_granite", Color(0.44, 0.46, 0.54), Color(0.26, 0.29, 0.44), Color.BLACK, 0.0, Color(0.80, 0.88, 1.0), 0.14)


static func stone_temple() -> ShaderMaterial:
	return get_toon("stone_temple", Color(0.60, 0.54, 0.44), Color(0.36, 0.35, 0.46), Color.BLACK, 0.0, Color(0.92, 0.86, 0.70), 0.12)


static func village_wall() -> ShaderMaterial:
	return get_toon("village_wall", Color(0.66, 0.60, 0.50), Color(0.40, 0.38, 0.44), Color.BLACK, 0.0, Color(0.90, 0.86, 0.74), 0.10)


static func wood_timber() -> ShaderMaterial:
	return get_toon("wood_timber", Color(0.42, 0.28, 0.17), Color(0.24, 0.16, 0.15), Color.BLACK, 0.0, Color(0.80, 0.68, 0.52), 0.08)


static func wood_plank() -> ShaderMaterial:
	return get_toon("wood_plank", Color(0.48, 0.33, 0.20), Color(0.28, 0.20, 0.18), Color.BLACK, 0.0, Color(0.82, 0.70, 0.54), 0.08)


static func roof_slate() -> ShaderMaterial:
	return get_toon("roof_slate", Color(0.32, 0.34, 0.46), Color(0.18, 0.20, 0.34), Color.BLACK, 0.0, Color(0.72, 0.82, 0.96), 0.14)


static func gold_trim() -> ShaderMaterial:
	return get_toon("gold_trim", Color(0.90, 0.72, 0.28), Color(0.56, 0.40, 0.16), Color(0.88, 0.66, 0.18), 0.18, Color(1.0, 0.95, 0.72), 0.25)


static func obsidian() -> ShaderMaterial:
	return get_toon("obsidian", Color(0.15, 0.13, 0.19), Color(0.10, 0.08, 0.14), Color.BLACK, 0.0, Color(0.85, 0.24, 0.34), 0.26)


static func demon_ember() -> ShaderMaterial:
	return get_toon("demon_ember", Color(0.96, 0.24, 0.28), Color(0.52, 0.10, 0.16), Color(0.98, 0.26, 0.20), 1.4, Color(1.0, 0.68, 0.42), 0.35)


static func cyan_rune() -> ShaderMaterial:
	return get_toon("cyan_rune", Color(0.28, 0.90, 1.0), Color(0.16, 0.46, 0.72), Color(0.22, 0.84, 1.0), 1.15, Color(0.92, 1.0, 1.0), 0.40)


static func emerald_glow() -> ShaderMaterial:
	return get_toon("emerald_glow", Color(0.28, 0.94, 0.56), Color(0.14, 0.52, 0.34), Color(0.20, 0.88, 0.48), 1.0, Color(0.88, 1.0, 0.90), 0.35)


static func mushroom_glow() -> ShaderMaterial:
	return get_toon("mushroom_glow", Color(0.52, 0.88, 1.0), Color(0.24, 0.42, 0.68), Color(0.32, 0.78, 1.0), 0.95, Color(0.92, 0.98, 1.0), 0.30)
