class_name IslandTerrain
extends Node3D
## Procedural continuous fantasy island terrain with biome vertex colors & trimesh collision.
## Exposes static height/biome queries so every prop, path, enemy, and pickup sits grounded.

const ISLAND_HALF_SIZE := 62.0
const GRID_RESOLUTION := 96
const WATER_LEVEL := -1.5
const BOUNDARY_RADIUS := 51.0

# Region centers matching LocationZone markers across the island.
const FOREST_CENTER := Vector2(0.0, 30.0)
const VILLAGE_CENTER := Vector2(-22.0, 4.0)
const DEMON_CENTER := Vector2(24.0, 6.0)
const MOUNTAIN_CENTER := Vector2(-20.0, -26.0)
const TEMPLE_CENTER := Vector2(10.0, -28.0)

# Path polylines connecting all five regions seamlessly.
const PATH_SEGMENTS: Array = [
	# Forest -> Bridge -> Village
	[Vector2(0.0, 32.0), Vector2(-6.0, 23.0)],
	[Vector2(-6.0, 23.0), Vector2(-12.0, 16.0)],
	[Vector2(-12.0, 16.0), Vector2(-22.0, 4.0)],
	# Forest -> Demon Territory
	[Vector2(0.0, 32.0), Vector2(12.0, 22.0)],
	[Vector2(12.0, 22.0), Vector2(24.0, 6.0)],
	# Village -> Central Crossroad -> Temple
	[Vector2(-22.0, 4.0), Vector2(-4.0, -6.0)],
	[Vector2(-4.0, -6.0), Vector2(10.0, -16.0)],
	[Vector2(10.0, -16.0), Vector2(10.0, -28.0)],
	# Village -> Mountain Switchback -> Summit
	[Vector2(-22.0, 4.0), Vector2(-28.0, -9.0)],
	[Vector2(-28.0, -9.0), Vector2(-14.0, -17.0)],
	[Vector2(-14.0, -17.0), Vector2(-20.0, -26.0)],
	# Mountain -> Temple Ridge Pass
	[Vector2(-20.0, -26.0), Vector2(-4.0, -27.0)],
	[Vector2(-4.0, -27.0), Vector2(10.0, -28.0)],
	# Demon Territory -> Temple Ascent
	[Vector2(24.0, 6.0), Vector2(22.0, -10.0)],
	[Vector2(22.0, -10.0), Vector2(14.0, -20.0)],
	[Vector2(14.0, -20.0), Vector2(10.0, -28.0)],
]

@export var terrain_material: ShaderMaterial

var _static_body: StaticBody3D
var _mesh_instance: MeshInstance3D


func _ready() -> void:
	build_terrain()


func build_terrain() -> void:
	if _mesh_instance != null:
		return

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var step: float = (ISLAND_HALF_SIZE * 2.0) / float(GRID_RESOLUTION)
	var heights := PackedFloat32Array()
	var colors := PackedColorArray()
	var stride: int = GRID_RESOLUTION + 1
	heights.resize(stride * stride)
	colors.resize(stride * stride)

	for gz: int in range(stride):
		var z: float = -ISLAND_HALF_SIZE + float(gz) * step
		for gx: int in range(stride):
			var x: float = -ISLAND_HALF_SIZE + float(gx) * step
			var idx: int = gz * stride + gx
			var h: float = get_height_at(x, z)
			heights[idx] = h
			colors[idx] = get_biome_color(x, z, h)

	for gz: int in range(GRID_RESOLUTION):
		for gx: int in range(GRID_RESOLUTION):
			var i00: int = gz * stride + gx
			var i10: int = gz * stride + (gx + 1)
			var i01: int = (gz + 1) * stride + gx
			var i11: int = (gz + 1) * stride + (gx + 1)

			var x0: float = -ISLAND_HALF_SIZE + float(gx) * step
			var x1: float = x0 + step
			var z0: float = -ISLAND_HALF_SIZE + float(gz) * step
			var z1: float = z0 + step

			var v00 := Vector3(x0, heights[i00], z0)
			var v10 := Vector3(x1, heights[i10], z0)
			var v01 := Vector3(x0, heights[i01], z1)
			var v11 := Vector3(x1, heights[i11], z1)

			# Upward-facing winding (CCW viewed from above in Godot right-handed coords).
			st.set_color(colors[i00])
			st.add_vertex(v00)
			st.set_color(colors[i10])
			st.add_vertex(v10)
			st.set_color(colors[i01])
			st.add_vertex(v01)

			st.set_color(colors[i10])
			st.add_vertex(v10)
			st.set_color(colors[i11])
			st.add_vertex(v11)
			st.set_color(colors[i01])
			st.add_vertex(v01)

	st.generate_normals()
	var array_mesh: ArrayMesh = st.commit()

	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.name = "IslandTerrainMesh"
	_mesh_instance.mesh = array_mesh
	if terrain_material != null:
		_mesh_instance.material_override = terrain_material
	else:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://assets/shaders/toon_vertex_color.gdshader")
		_mesh_instance.material_override = mat
	_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(_mesh_instance)

	_static_body = StaticBody3D.new()
	_static_body.name = "IslandTerrainCollider"
	_static_body.collision_layer = 1
	_static_body.collision_mask = 0
	var col_shape := CollisionShape3D.new()
	col_shape.shape = array_mesh.create_trimesh_shape()
	_static_body.add_child(col_shape)
	add_child(_static_body)


static func get_height_at(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var dist_origin: float = p.length()

	# Base organic island coastline shape.
	var coast_warp: float = sin(x * 0.08) * 3.0 + cos(z * 0.09) * 3.2
	var eff_dist: float = dist_origin + coast_warp
	var island_mask: float = 1.0 - _smoothstep(44.0, 56.0, eff_dist)

	# Gentle rolling base relief.
	var base: float = 0.25 + sin(x * 0.075) * cos(z * 0.07) * 0.45 + sin((x + z) * 0.05) * 0.25

	# Region plateaus / elevations.
	# 1. Ancient Forest meadow (flat-ish sunlit overlook around spawn).
	var w_forest: float = _gaussian(p, FOREST_CENTER, 15.0)
	base = lerpf(base, 0.25, w_forest * 0.72)

	# 2. Abandoned Village flat clearing.
	var w_village: float = _gaussian(p, VILLAGE_CENTER, 13.0)
	base = lerpf(base, 0.40, w_village * 0.85)

	# 3. Demon Territory basin with jagged rim lift.
	var w_demon: float = _gaussian(p, DEMON_CENTER, 14.5)
	var demon_relief: float = 0.50 + absf(sin(x * 0.22 + z * 0.19)) * 0.32
	base = lerpf(base, demon_relief, w_demon * 0.82)

	# 4. Mountain Region climbable peak & ridge.
	var m_dist: float = p.distance_to(MOUNTAIN_CENTER)
	var m_bump: float = 8.0 * (1.0 - _smoothstep(5.0, 21.0, m_dist))
	# Flat summit overlook deck for viewpoint & chest.
	var summit_flat: float = 1.0 - _smoothstep(3.5, 6.5, m_dist)
	base += m_bump
	base = lerpf(base, 8.2, summit_flat * 0.92)

	# 5. Ancient Temple elevated courtyard & sanctum.
	var t_dist: float = p.distance_to(TEMPLE_CENTER)
	var t_plateau: float = 1.0 - _smoothstep(10.5, 19.5, t_dist)
	base = lerpf(base, 4.0, t_plateau * 0.92)
	# Also keep inner Boss Sanctum behind the temple gate flat.
	var s_dist: float = p.distance_to(Vector2(10.0, -39.0))
	var s_plateau: float = 1.0 - _smoothstep(7.5, 12.0, s_dist)
	base = lerpf(base, 4.0, s_plateau * 0.95)

	# Creek / stream ravine flowing between Forest and Abandoned Village (crossed by wooden bridge at -12,16).
	var creek_center_z: float = 16.5 + sin(x * 0.14) * 2.1
	var creek_band_x: float = 1.0 - _smoothstep(18.0, 32.0, absf(x + 12.0))
	var creek_depth: float = _gaussian_1d(z - creek_center_z, 3.0) * 1.95 * creek_band_x
	base -= creek_depth

	# Smooth walking slope along paths so climbing is natural and comfortable.
	var path_dist: float = get_min_path_distance(p)
	if path_dist < 4.0 and m_dist > 7.0:
		var path_w: float = (1.0 - _smoothstep(1.2, 4.0, path_dist)) * 0.35
		base = lerpf(base, maxf(base, 0.25 if z > 10.0 else base), path_w)

	# Drop off cleanly into ocean outside coastline.
	var ocean_floor: float = -4.2
	return lerpf(ocean_floor, base, island_mask)


static func get_biome_color(x: float, z: float, h: float) -> Color:
	var p := Vector2(x, z)

	var col_forest := Color(0.24, 0.56, 0.28)
	var col_meadow := Color(0.32, 0.62, 0.32)
	var col_village := Color(0.46, 0.44, 0.34)
	var col_demon_soil := Color(0.20, 0.13, 0.16)
	var col_demon_ash := Color(0.36, 0.14, 0.17)
	var col_mountain := Color(0.42, 0.44, 0.50)
	var col_snow_crest := Color(0.66, 0.70, 0.78)
	var col_temple := Color(0.68, 0.62, 0.50)
	var col_path := Color(0.58, 0.50, 0.36)
	var col_sand := Color(0.66, 0.60, 0.44)
	var col_stream := Color(0.26, 0.40, 0.44)

	var noise_mix: float = 0.5 + 0.5 * sin(x * 0.23) * cos(z * 0.19)
	var col: Color = col_forest.lerp(col_meadow, noise_mix * 0.6)

	# Village weathered earth.
	var w_village: float = _gaussian(p, VILLAGE_CENTER, 12.5)
	col = col.lerp(col_village, clampf(w_village * 1.15, 0.0, 0.88))

	# Demon Territory scorched crimson-obsidian soil.
	var w_demon: float = _gaussian(p, DEMON_CENTER, 13.8)
	var demon_col: Color = col_demon_soil.lerp(col_demon_ash, 0.5 + 0.5 * sin(x * 0.31 - z * 0.27))
	col = col.lerp(demon_col, clampf(w_demon * 1.35, 0.0, 0.96))

	# Mountain granite rock scaling by elevation & distance.
	var w_mountain: float = _gaussian(p, MOUNTAIN_CENTER, 14.5)
	var elev_rock: float = _smoothstep(3.2, 6.2, h)
	var m_col: Color = col_mountain.lerp(col_snow_crest, _smoothstep(6.8, 8.6, h) * 0.55)
	col = col.lerp(m_col, clampf(maxf(w_mountain * 0.95, elev_rock * 0.75), 0.0, 0.96))

	# Ancient Temple warm carved courtyard stone.
	var t_dist: float = minf(p.distance_to(TEMPLE_CENTER), p.distance_to(Vector2(10.0, -39.0)))
	var w_temple: float = 1.0 - _smoothstep(8.5, 14.5, t_dist)
	col = col.lerp(col_temple, clampf(w_temple, 0.0, 0.95))

	# Connecting dirt & stone paths.
	var pd: float = get_min_path_distance(p)
	var w_path: float = 1.0 - _smoothstep(1.3, 3.0, pd)
	if w_path > 0.01:
		var p_tint: Color = col_path.lerp(Color(0.50, 0.28, 0.26), w_demon * 0.55)
		p_tint = p_tint.lerp(Color(0.68, 0.64, 0.54), w_temple * 0.6)
		col = col.lerp(p_tint, w_path * 0.85)

	# Stream bed and shoreline beaches.
	if h < -0.35 and p.distance_to(Vector2(-12.0, 16.5)) < 24.0:
		col = col.lerp(col_stream, _smoothstep(-0.2, -1.2, h) * 0.8)
	if h < 0.05:
		col = col.lerp(col_sand, _smoothstep(0.1, -1.4, h) * 0.9)

	return col


static func get_min_path_distance(p: Vector2) -> float:
	var best: float = 999.0
	for seg: Array in PATH_SEGMENTS:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var ab: Vector2 = b - a
		var denom: float = ab.length_squared()
		var t: float = 0.0 if denom < 0.0001 else clampf((p - a).dot(ab) / denom, 0.0, 1.0)
		var closest: Vector2 = a + ab * t
		var d: float = p.distance_to(closest)
		if d < best:
			best = d
	return best


static func get_region_name_at(pos: Vector3) -> String:
	var p := Vector2(pos.x, pos.z)
	if p.distance_to(Vector2(10.0, -39.0)) < 8.5:
		return "BOSS SANCTUM"
	if p.distance_to(TEMPLE_CENTER) < 13.5:
		return "ANCIENT TEMPLE"
	if p.distance_to(MOUNTAIN_CENTER) < 15.0:
		return "MOUNTAIN REGION"
	if p.distance_to(DEMON_CENTER) < 16.5:
		return "DEMON TERRITORY"
	if p.distance_to(VILLAGE_CENTER) < 15.0:
		return "ABANDONED VILLAGE"
	return "ANCIENT FOREST"


static func _gaussian(p: Vector2, center: Vector2, sigma: float) -> float:
	var d2: float = p.distance_squared_to(center)
	return exp(-d2 / (2.0 * sigma * sigma))


static func _gaussian_1d(v: float, sigma: float) -> float:
	return exp(-(v * v) / (2.0 * sigma * sigma))


static func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	var t: float = clampf((x - edge0) / maxf(0.0001, edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
