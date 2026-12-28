class_name IslandWorld
extends Node3D
## Assembles the five connected fantasy island regions, props, water, boundary, and interactables.

const PLAYER_SPAWN_XZ := Vector2(0.0, 34.0)

@export var terrain: IslandTerrain
@export var world_environment: WorldEnvironment
@export var sun_light: DirectionalLight3D

var temple_gate: TempleGate
var interactables: Array[Interactable] = []
var enemy_spawn_points: PackedVector3Array = PackedVector3Array()
var player_spawn_position: Vector3 = Vector3.ZERO
var region_markers: Array[Dictionary] = []

var _props_root: Node3D
var _interactables_root: Node3D
var _built: bool = false


func _ready() -> void:
	build_world()


func build_world() -> void:
	if _built:
		return
	_built = true

	if terrain == null:
		terrain = IslandTerrain.new()
		terrain.name = "IslandTerrain"
		add_child(terrain)
	terrain.build_terrain()

	player_spawn_position = _grounded(PLAYER_SPAWN_XZ.x, PLAYER_SPAWN_XZ.y, 0.35)

	_props_root = Node3D.new()
	_props_root.name = "EnvironmentProps"
	add_child(_props_root)

	_interactables_root = Node3D.new()
	_interactables_root.name = "Interactables"
	add_child(_interactables_root)

	_setup_region_markers()
	_build_ocean()
	_build_world_boundary()
	_build_ancient_forest()
	_build_abandoned_village()
	_build_demon_territory()
	_build_mountain_region()
	_build_ancient_temple()
	_build_grass_multimesh()
	_setup_enemy_spawns()


func reset_interactables() -> void:
	for item: Interactable in interactables:
		if is_instance_valid(item):
			item.reset_state()


func get_interactable_map_points() -> Array[Dictionary]:
	var pts: Array[Dictionary] = []
	for item: Interactable in interactables:
		if not is_instance_valid(item):
			continue
		if item is TempleGate:
			pts.append({
				"pos": Vector2(item.global_position.x, item.global_position.z),
				"kind": "gate_open" if (item as TempleGate).is_open else "gate",
			})
		elif not item._is_consumed:
			if item is TreasureChest:
				pts.append({"pos": Vector2(item.global_position.x, item.global_position.z), "kind": "chest"})
			elif item is CollectibleItem and (item as CollectibleItem).item_type == CollectibleItem.ItemType.ANCIENT_SEAL:
				pts.append({"pos": Vector2(item.global_position.x, item.global_position.z), "kind": "seal"})
			elif item is HealthPickup:
				pts.append({"pos": Vector2(item.global_position.x, item.global_position.z), "kind": "heal"})
	return pts


func _grounded(x: float, z: float, y_offset: float = 0.0) -> Vector3:
	return Vector3(x, IslandTerrain.get_height_at(x, z) + y_offset, z)


func _setup_region_markers() -> void:
	region_markers = [
		{"name": "FOREST", "pos": IslandTerrain.FOREST_CENTER, "color": Color(0.36, 0.86, 0.44)},
		{"name": "VILLAGE", "pos": IslandTerrain.VILLAGE_CENTER, "color": Color(0.88, 0.78, 0.50)},
		{"name": "DEMON", "pos": IslandTerrain.DEMON_CENTER, "color": Color(0.95, 0.30, 0.36)},
		{"name": "PEAK", "pos": IslandTerrain.MOUNTAIN_CENTER, "color": Color(0.76, 0.84, 0.96)},
		{"name": "TEMPLE", "pos": IslandTerrain.TEMPLE_CENTER, "color": Color(0.96, 0.82, 0.34)},
	]


func _build_ocean() -> void:
	var ocean := MeshInstance3D.new()
	ocean.name = "OceanPlane"
	var pm := PlaneMesh.new()
	pm.size = Vector2(260.0, 260.0)
	pm.subdivide_width = 36
	pm.subdivide_depth = 36
	ocean.mesh = pm
	ocean.position = Vector3(0.0, IslandTerrain.WATER_LEVEL, 0.0)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/stylized_water.gdshader") as Shader
	ocean.material_override = mat
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_props_root.add_child(ocean)


func _build_world_boundary() -> void:
	var boundary := StaticBody3D.new()
	boundary.name = "WorldBoundary"
	boundary.collision_layer = 1
	boundary.collision_mask = 0
	var segments: int = 24
	var r: float = IslandTerrain.BOUNDARY_RADIUS
	var seg_len: float = (TAU * r / float(segments)) + 1.2
	for i: int in range(segments):
		var angle: float = (float(i) / float(segments)) * TAU
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(seg_len, 28.0, 1.5)
		col.shape = bs
		col.position = Vector3(cos(angle) * r, 8.0, sin(angle) * r)
		col.rotation.y = -angle + PI * 0.5
		boundary.add_child(col)
	add_child(boundary)


func _build_ancient_forest() -> void:
	var tree_spots: Array = [
		[-12.0, 36.0, 1.15], [-16.5, 31.0, 1.25], [-9.5, 29.0, 0.95],
		[-4.5, 38.5, 1.1], [6.5, 38.0, 1.2], [11.5, 30.0, 1.05],
		[15.5, 35.0, 1.18], [18.5, 27.5, 1.0], [5.5, 24.0, 0.9],
		[-19.0, 23.0, 1.12], [-2.5, 21.5, 0.85], [14.0, 41.0, 1.28],
		[-9.0, 42.5, 1.15], [3.0, 43.0, 1.05], [20.5, 32.0, 1.1],
	]
	for t: Array in tree_spots:
		_spawn_tree(float(t[0]), float(t[1]), FantasyTree.Variant.FOREST, float(t[2]))

	var rock_spots: Array = [
		[-7.0, 33.5, 1.05], [8.5, 32.0, 0.95], [13.5, 37.5, 1.15], [-14.0, 26.5, 1.0],
	]
	for r: Array in rock_spots:
		_spawn_rock(float(r[0]), float(r[1]), StylizedRock.Style.MOSS, float(r[2]))

	var bush_spots: Array = [
		[-3.8, 33.5, true], [4.2, 32.2, true], [-7.5, 25.5, false],
		[6.8, 28.0, true], [9.2, 36.2, false], [-11.5, 32.5, false],
		[2.8, 26.0, false], [-5.5, 36.5, true],
	]
	for b: Array in bush_spots:
		_spawn_bush(float(b[0]), float(b[1]), bool(b[2]), 1.0)

	# Forest Seal Chest (Seal #1) in sunlit eastern forest grove.
	_spawn_chest(10.8, 34.5, -0.7, true, "Forest Grove Seal", 2, 20.0)
	# Starter Health Orb & Spirit Shard along forest trail.
	_spawn_health_orb(-4.6, 26.2, 35.0)
	_spawn_collectible(-7.8, 21.0, CollectibleItem.ItemType.SPIRIT_SHARD, "Moss Shard")


func _build_abandoned_village() -> void:
	# Walkable wooden plank bridge crossing the creek ravine between Forest and Village.
	var bridge := WoodenBridge.new()
	bridge.name = "VillageWoodenBridge"
	bridge.position = Vector3(-12.0, 0.14, 16.5)
	bridge.rotation.y = 0.56 # Aligns smoothly from Forest (-6,23) toward Village (-22,4).
	_props_root.add_child(bridge)

	# Three walk-in ruined cottages around a village square.
	var houses: Array = [
		[-27.5, 9.5, 1.35, 1.0],
		[-29.5, -1.5, 0.72, 0.95],
		[-15.0, -2.0, -1.85, 0.92],
	]
	for h: Array in houses:
		var house := RuinedHouse.new()
		house.house_scale = float(h[3])
		house.position = _grounded(float(h[0]), float(h[1]), -0.05)
		house.rotation.y = float(h[2])
		_props_root.add_child(house)

	# Broken village stone well centerpiece.
	var well := StaticBody3D.new()
	well.name = "VillageWell"
	well.collision_layer = 1
	well.collision_mask = 0
	well.position = _grounded(-21.5, 4.5, 0.0)
	var w_col := CollisionShape3D.new()
	var w_cyl := CylinderShape3D.new()
	w_cyl.radius = 1.25
	w_cyl.height = 1.2
	w_col.shape = w_cyl
	w_col.position = Vector3(0.0, 0.6, 0.0)
	well.add_child(w_col)
	var rim := MeshInstance3D.new()
	var r_mesh := CylinderMesh.new()
	r_mesh.top_radius = 1.25
	r_mesh.bottom_radius = 1.32
	r_mesh.height = 1.05
	r_mesh.radial_segments = 10
	rim.mesh = r_mesh
	rim.position = Vector3(0.0, 0.52, 0.0)
	rim.material_override = PropMaterials.stone_moss()
	well.add_child(rim)
	var water_cap := MeshInstance3D.new()
	var wc := CylinderMesh.new()
	wc.top_radius = 0.95
	wc.bottom_radius = 0.95
	wc.height = 0.1
	water_cap.mesh = wc
	water_cap.position = Vector3(0.0, 1.0, 0.0)
	water_cap.material_override = PropMaterials.cyan_rune()
	well.add_child(water_cap)
	_props_root.add_child(well)

	# Village environmental framing.
	_spawn_tree(-34.0, 12.0, FantasyTree.Variant.FOREST, 1.1)
	_spawn_tree(-35.5, 2.5, FantasyTree.Variant.FOREST, 1.0)
	_spawn_rock(-24.0, 14.5, StylizedRock.Style.MOSS, 1.0)
	_spawn_rock(-17.0, 10.5, StylizedRock.Style.MOSS, 0.8)
	_spawn_bush(-18.0, 6.0, false, 1.05)
	_spawn_bush(-25.0, 2.5, true, 0.95)

	# Hidden Village Treasure Chest inside ruined southern cottage!
	_spawn_chest(-26.8, 9.5, 1.35, false, "Abandoned Village Cache", 2, 25.0)
	_spawn_health_orb(-19.5, 4.2, 35.0)
	_spawn_collectible(-16.2, 11.2, CollectibleItem.ItemType.SPIRIT_SHARD, "Bridge Shard")


func _build_demon_territory() -> void:
	# Towering obsidian Demon Shrine archway overlooking the scorched basin.
	var shrine := DemonShrine.new()
	shrine.name = "DemonShrine"
	shrine.position = _grounded(31.5, 3.0, -0.1)
	shrine.rotation.y = -1.35
	_props_root.add_child(shrine)

	# Twisted corrupted trees framing Demon Territory.
	var c_trees: Array = [
		[19.0, 16.5, 1.1], [29.5, 15.0, 1.25], [35.5, 10.5, 1.2],
		[35.0, -4.5, 1.15], [27.5, -7.5, 1.05], [14.5, 6.0, 0.95],
		[22.5, 20.5, 1.0], [32.5, -11.0, 1.2],
	]
	for ct: Array in c_trees:
		var tree := CorruptedTree.new()
		tree.tree_scale = float(ct[2])
		tree.position = _grounded(float(ct[0]), float(ct[1]), -0.1)
		tree.rotation.y = float(ct[0]) * 0.4 + float(ct[1]) * 0.25
		_props_root.add_child(tree)

	var o_rocks: Array = [
		[24.5, 14.0, 1.2], [32.0, 9.5, 1.35], [26.0, -3.5, 1.1], [15.5, 1.5, 0.95], [36.5, 2.0, 1.4],
	]
	for r: Array in o_rocks:
		_spawn_rock(float(r[0]), float(r[1]), StylizedRock.Style.OBSIDIAN, float(r[2]))

	# Ancient Seal #2 guarded right in front of the Demon Shrine!
	_spawn_collectible(28.5, 3.8, CollectibleItem.ItemType.ANCIENT_SEAL, "Demon Shrine Seal")
	# Health Orb right before entering Demon Territory so players can recover.
	_spawn_health_orb(14.0, 15.0, 40.0)

	# Ambient rising crimson embers around the Demon Shrine (GL Compatibility safe CPUParticles3D).
	var embers := CPUParticles3D.new()
	embers.name = "DemonShrineEmbers"
	embers.amount = 24
	embers.lifetime = 2.8
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(8.0, 0.8, 8.0)
	embers.direction = Vector3(0.0, 1.0, 0.0)
	embers.spread = 22.0
	embers.gravity = Vector3(0.0, 0.55, 0.0)
	embers.initial_velocity_min = 0.7
	embers.initial_velocity_max = 1.6
	var e_mesh := BoxMesh.new()
	e_mesh.size = Vector3(0.18, 0.18, 0.18)
	var e_mat := StandardMaterial3D.new()
	e_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	e_mat.albedo_color = Color(1.0, 0.36, 0.24)
	e_mesh.material = e_mat
	embers.mesh = e_mesh
	embers.position = _grounded(25.0, 6.0, 0.8)
	embers.emitting = true
	_props_root.add_child(embers)


func _build_mountain_region() -> void:
	var pines: Array = [
		[-31.0, -17.0, 1.15], [-29.0, -25.0, 1.25], [-13.5, -34.0, 1.18],
		[-25.5, -34.5, 1.12], [-9.5, -18.5, 0.95], [-34.0, -9.5, 1.05],
	]
	for pt: Array in pines:
		_spawn_tree(float(pt[0]), float(pt[1]), FantasyTree.Variant.ALPINE, float(pt[2]))

	var boulders: Array = [
		[-28.0, -19.5, 1.35], [-12.5, -28.0, 1.25], [-23.5, -32.0, 1.5],
		[-16.0, -14.5, 1.1], [-32.0, -24.5, 1.3],
	]
	for b: Array in boulders:
		_spawn_rock(float(b[0]), float(b[1]), StylizedRock.Style.GRANITE, float(b[2]))

	# Dramatic summit vista crystal overlooking the whole island.
	var vista_crystal := MeshInstance3D.new()
	vista_crystal.name = "SummitVistaCrystal"
	var cm := SphereMesh.new()
	cm.radius = 0.95
	cm.height = 2.6
	cm.radial_segments = 4
	cm.rings = 2
	vista_crystal.mesh = cm
	vista_crystal.position = _grounded(-22.5, -29.2, 2.2)
	vista_crystal.material_override = PropMaterials.cyan_rune()
	vista_crystal.set_script(load("res://scenes/arenas/floating_crystal.gd"))
	_props_root.add_child(vista_crystal)

	# Ancient Seal #3 (Summit Peak Chest)!
	_spawn_chest(-18.8, -25.5, 0.5, true, "Mountain Summit Seal", 2, 25.0)
	_spawn_collectible(-25.8, -10.5, CollectibleItem.ItemType.SPIRIT_SHARD, "Ridge Shard")


func _build_ancient_temple() -> void:
	var temple_base_y: float = 4.0
	var temple := AncientTemple.new()
	temple.name = "AncientTemple"
	temple.position = Vector3(10.0, temple_base_y, -28.0)
	_props_root.add_child(temple)

	# Interactive locked Temple Gate mounted squarely in the temple facade opening.
	temple_gate = TempleGate.new()
	temple_gate.name = "TempleGate"
	temple_gate.position = Vector3(10.0, temple_base_y + 0.05, -31.5)
	_interactables_root.add_child(temple_gate)
	interactables.append(temple_gate)

	# Guiding golden/slate approach stepping stones up to the temple plaza.
	_spawn_collectible(10.0, -18.5, CollectibleItem.ItemType.SPIRIT_SHARD, "Temple Step Shard")
	_spawn_health_orb(4.2, -23.5, 40.0)

	# Future Boss Sanctum focal crystal waiting behind the locked gate.
	var boss_beacon := MeshInstance3D.new()
	boss_beacon.name = "BossSanctumBeacon"
	var bm := SphereMesh.new()
	bm.radius = 0.85
	bm.height = 2.4
	bm.radial_segments = 4
	bm.rings = 2
	boss_beacon.mesh = bm
	boss_beacon.position = Vector3(10.0, temple_base_y + 2.4, -39.5)
	boss_beacon.material_override = PropMaterials.gold_trim()
	boss_beacon.set_script(load("res://scenes/arenas/floating_crystal.gd"))
	_props_root.add_child(boss_beacon)


func _build_grass_multimesh() -> void:
	# Batched MultiMeshInstance3D stylized grass tufts (1 draw call for Android!).
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var blade := PrismMesh.new()
	blade.size = Vector3(0.45, 0.72, 0.45)
	mm.mesh = blade

	var transforms: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261228
	for _i: int in range(180):
		var x: float = rng.randf_range(-38.0, 14.0)
		var z: float = rng.randf_range(-6.0, 42.0)
		var p := Vector2(x, z)
		if p.distance_to(IslandTerrain.DEMON_CENTER) < 16.0:
			continue
		if p.distance_to(IslandTerrain.TEMPLE_CENTER) < 14.0:
			continue
		if IslandTerrain.get_min_path_distance(p) < 2.2:
			continue
		var h: float = IslandTerrain.get_height_at(x, z)
		if h < 0.05 or h > 4.2:
			continue
		var sc: float = rng.randf_range(0.65, 1.35)
		var basis := Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3(sc, sc, sc))
		transforms.append(Transform3D(basis, Vector3(x, h + 0.28 * sc, z)))

	mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "ForestGrassMultiMesh"
	mmi.multimesh = mm
	mmi.material_override = PropMaterials.forest_leaf_b()
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 52.0
	_props_root.add_child(mmi)


func _setup_enemy_spawns() -> void:
	# Relocate existing Demon/Sentinel into Demon Territory + 2 balanced extra spawn points.
	enemy_spawn_points = PackedVector3Array([
		_grounded(20.5, 11.5, 0.3),
		_grounded(27.5, 1.5, 0.3),
		_grounded(18.5, -3.5, 0.3),
	])


func _spawn_tree(x: float, z: float, variant: FantasyTree.Variant, sc: float) -> void:
	var tree := FantasyTree.new()
	tree.variant = variant
	tree.tree_scale = sc
	tree.position = _grounded(x, z, -0.15)
	tree.rotation.y = (x * 0.47 + z * 0.31)
	_props_root.add_child(tree)


func _spawn_rock(x: float, z: float, style: StylizedRock.Style, sc: float) -> void:
	var rock := StylizedRock.new()
	rock.rock_style = style
	rock.rock_scale = sc
	rock.position = _grounded(x, z, -0.18)
	rock.rotation.y = (x * 0.8 + z * 0.6)
	_props_root.add_child(rock)


func _spawn_bush(x: float, z: float, mushroom: bool, sc: float) -> void:
	var bush := BushCluster.new()
	bush.include_mushroom = mushroom
	bush.cluster_scale = sc
	bush.position = _grounded(x, z, -0.05)
	bush.rotation.y = (x * 1.1 + z * 0.7)
	_props_root.add_child(bush)


func _spawn_chest(x: float, z: float, yaw: float, grants_seal: bool, reward_name: String, shards: int, heal_amt: float) -> void:
	var chest := TreasureChest.new()
	chest.grants_seal = grants_seal
	chest.reward_name = reward_name
	chest.shard_reward = shards
	chest.heal_reward = heal_amt
	chest.position = _grounded(x, z, 0.02)
	chest.rotation.y = yaw
	_interactables_root.add_child(chest)
	interactables.append(chest)


func _spawn_health_orb(x: float, z: float, heal_amt: float) -> void:
	var orb := HealthPickup.new()
	orb.heal_amount = heal_amt
	orb.position = _grounded(x, z, 0.05)
	_interactables_root.add_child(orb)
	interactables.append(orb)


func _spawn_collectible(x: float, z: float, item_type: CollectibleItem.ItemType, item_name: String) -> void:
	var item := CollectibleItem.new()
	item.item_type = item_type
	item.item_name = item_name
	item.position = _grounded(x, z, 0.05)
	_interactables_root.add_child(item)
	interactables.append(item)
