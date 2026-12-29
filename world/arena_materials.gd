class_name ArenaMaterials
extends RefCounted
## Procedural PBR stone (tiles, cracks, roughness and bump variation) from NoiseTexture2D.
## The three textures are generated once and shared; realms only change the tint.

static var _albedo: NoiseTexture2D
static var _normal: NoiseTexture2D
static var _rough: NoiseTexture2D
static var _cache: Dictionary = {}


static func stone(tint: Color, tile_metres: float = 8.0, bump: float = 0.9) -> StandardMaterial3D:
	var key: String = "%s_%.1f_%.1f" % [tint.to_html(), tile_metres, bump]
	if _cache.has(key):
		return _cache[key] as StandardMaterial3D
	_ensure_textures()
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.albedo_texture = _albedo
	m.normal_enabled = true
	m.normal_texture = _normal
	m.normal_scale = bump
	m.roughness = 1.0
	m.roughness_texture = _rough
	m.metallic_specular = 0.35
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / tile_metres
	_cache[key] = m
	return m


static func _ensure_textures() -> void:
	if _albedo != null:
		return
	# Low-jitter cellular "distance2 - distance" gives flagstones with grooved grout lines.
	var tiles := _cellular(0.0125, 0.45, 7)
	var grout := Gradient.new()
	grout.offsets = PackedFloat32Array([0.0, 0.05, 0.11, 1.0])
	grout.colors = PackedColorArray([Color(0.48, 0.48, 0.48), Color(0.58, 0.58, 0.58), Color(0.88, 0.88, 0.88), Color(1.0, 1.0, 1.0)])
	_albedo = _texture(tiles, grout, false)

	var height := Gradient.new()
	height.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
	height.colors = PackedColorArray([Color.BLACK, Color(0.8, 0.8, 0.8), Color.WHITE])
	_normal = _texture(tiles, height, true)

	var grain := FastNoiseLite.new()
	grain.seed = 21
	grain.frequency = 0.02
	grain.fractal_octaves = 4
	var rough := Gradient.new()
	rough.offsets = PackedFloat32Array([0.0, 1.0])
	rough.colors = PackedColorArray([Color(0.55, 0.55, 0.55), Color.WHITE])
	_rough = _texture(grain, rough, false)


static func _cellular(freq: float, jitter: float, noise_seed: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = noise_seed
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.frequency = freq
	n.cellular_jitter = jitter
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	# No octaves: fractal cellular noise reads as stains instead of tiles.
	n.fractal_type = FastNoiseLite.FRACTAL_NONE
	# Domain warp breaks the straight edges into cracked stone.
	n.domain_warp_enabled = true
	n.domain_warp_amplitude = 3.0
	n.domain_warp_frequency = 0.04
	return n


static func _texture(noise: FastNoiseLite, ramp: Gradient, as_normal: bool) -> NoiseTexture2D:
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.noise = noise
	t.color_ramp = ramp
	t.as_normal_map = as_normal
	t.bump_strength = 6.0
	t.generate_mipmaps = true
	return t
