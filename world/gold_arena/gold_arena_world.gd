class_name GoldArenaWorld
extends RefCounted
## MODULE 01 — Dedicated Gold Arena world builder (isolated from ArenaBuilder's shared template).
##
## STEP 0 = geometry placeholder only: six flat biome-tinted region slabs at their authoritative
## GoldArenaConfig positions, landmark signposts, and a walkable GOD Temple stair + altar marker
## at the Gold Arena start point. NO legacy ArenaBuilder.build_arena() rings, boundary wall,
## shared spawn layout or shared realm decoration is used here.
##
## PASS 3 replaces this placeholder with the full terrain, landmarks, roads, temple sequence,
## NPC settlements, streaming, LODs and MultiMesh vegetation.

const STEP0_PLACEHOLDER := true


static func build(root: Node3D, data: Dictionary) -> void:
	for child: Node in root.get_children():
		root.remove_child(child)
		child.queue_free()
	root.set_meta("gold_arena_world", true)
	root.set_meta("placeholder", STEP0_PLACEHOLDER)

	var regions: Dictionary = data.get("regions", GoldArenaConfig.REGIONS) as Dictionary
	for rid: String in GoldArenaConfig.REGION_ORDER:
		var region: Dictionary = regions.get(rid, GoldArenaConfig.get_region(rid)) as Dictionary
		if region.is_empty():
			continue
		_build_region_slab(root, region)

	_build_god_temple_placeholder(root, data)


static func _build_region_slab(root: Node3D, region: Dictionary) -> void:
	var rid: String = region["id"] as String
	var center: Vector3 = region["center"] as Vector3
	var size: Vector2 = region["size"] as Vector2
	var base: Color = region["base_color"] as Color

	var body := StaticBody3D.new()
	body.name = "Region_%s" % rid
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector3(center.x, -0.5, center.z)
	body.set_meta("region_id", rid)
	body.set_meta("placeholder", STEP0_PLACEHOLDER)
	root.add_child(body)

	var mesh := BoxMesh.new()
	mesh.size = Vector3(size.x, 1.0, size.y)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(base.r, base.g, base.b, 1.0)
	mat.roughness = float(region.get("roughness_base", 0.85))
	mat.metallic = float(region.get("metallic", 0.0))
	var mi := MeshInstance3D.new()
	mi.name = "Slab"
	mi.mesh = mesh
	mi.material_override = mat
	body.add_child(mi)

	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, 1.0, size.y)
	var col := CollisionShape3D.new()
	col.name = "SlabCollider"
	col.shape = shape
	body.add_child(col)

	var region_label := _make_label((region.get("name", rid) as String).to_upper(), 128, 0.05)
	region_label.name = "RegionLabel"
	region_label.position = Vector3(0.0, 7.0, 0.0)
	region_label.modulate = (region.get("emissive_color", Color(1.0, 1.0, 1.0, 1.0)) as Color).lightened(0.35)
	body.add_child(region_label)

	var accent: Color = region.get("emissive_color", Color(1.0, 1.0, 1.0, 1.0)) as Color
	for lm_var: Variant in region.get("landmarks", []) as Array:
		var lm := lm_var as Dictionary
		var lpos: Vector2 = lm.get("pos", Vector2.ZERO) as Vector2
		_build_landmark_marker(body, lm, Vector3(lpos.x - center.x, 0.0, lpos.y - center.z), accent, rid)


static func _build_landmark_marker(parent: Node3D, lm: Dictionary, local_pos: Vector3, accent: Color, region_id: String) -> void:
	var marker := MeshInstance3D.new()
	marker.name = "Landmark_%s" % str(lm.get("id", "unknown"))
	marker.set_meta("landmark_id", str(lm.get("id", "")))
	marker.set_meta("region_id", region_id)
	marker.set_meta("placeholder", STEP0_PLACEHOLDER)
	var pillar := BoxMesh.new()
	pillar.size = Vector3(0.8, 4.0, 0.8)
	marker.mesh = pillar
	var mat := StandardMaterial3D.new()
	mat.albedo_color = accent.darkened(0.25)
	mat.roughness = 0.45
	mat.metallic = 0.35
	mat.emission_enabled = true
	mat.emission = accent
	mat.emission_energy_multiplier = 0.6
	marker.material_override = mat
	marker.position = local_pos + Vector3(0.0, 2.0, 0.0)
	parent.add_child(marker)

	var label := _make_label(str(lm.get("name", "")), 64, 0.035)
	label.position = Vector3(0.0, 3.2, 0.0)
	marker.add_child(label)


## Walkable ivory stairs ascending west from PLAYER_SPAWN toward the GOD Temple altar marker.
static func _build_god_temple_placeholder(root: Node3D, data: Dictionary) -> void:
	var spawn: Vector3 = data.get("player_spawn", GoldArenaConfig.PLAYER_SPAWN) as Vector3
	var temple := Node3D.new()
	temple.name = "GODTemplePlaceholder"
	temple.set_meta("placeholder", STEP0_PLACEHOLDER)
	temple.set_meta("region_id", GoldArenaConfig.START_REGION_ID)
	temple.set_meta("landmark_id", GoldArenaConfig.START_LANDMARK_ID)
	root.add_child(temple)

	var ivory := PBRMaterialFactory.create(PBRMaterialFactory.ROYAL_IVORY, {
		"tile_scale": 1.6,
		"bump_strength": 0.35,
	})
	var gold := PBRMaterialFactory.create(PBRMaterialFactory.ROYAL_GOLD, {
		"tile_scale": 2.2,
		"bump_strength": 0.45,
	})
	var sapphire := PBRMaterialFactory.create(PBRMaterialFactory.DIVINE_SAPPHIRE, {
		"emissive_energy": 1.8,
	})

	# Grand ivory stairs: 5 steps rising westward (-X) from the spawn plaza.
	var step_count: int = 5
	var step_rise: float = 0.16
	var step_depth: float = 2.0
	var stair_width: float = 12.0
	for i: int in range(step_count):
		var top_y: float = step_rise * float(i + 1)
		var sx: float = spawn.x - 2.0 - step_depth * float(i)
		var sz: float = 5.0
		_add_box_solid(temple, "TempleStep_%d" % (i + 1), Vector3(sx, top_y - 0.5, spawn.z), Vector3(step_depth, 1.0, stair_width), ivory)

	# Temple landing platform at the top of the stairs.
	var landing_y: float = step_rise * float(step_count)
	var landing_depth: float = 16.0
	var landing_x: float = spawn.x - 10.0 - landing_depth * 0.5
	_add_box_solid(temple, "TempleLanding", Vector3(landing_x, landing_y - 0.5, spawn.z), Vector3(landing_depth, 1.0, 20.0), ivory)

	# Four royal columns guarding the plaza (placeholder for the temple façade).
	for side: float in [-1.0, 1.0]:
		for col_x: float in [spawn.x - 12.0, spawn.x - 26.0]:
			_add_box_solid(temple, "TempleColumn", Vector3(col_x, landing_y + 4.0, spawn.z + side * 8.5), Vector3(1.2, 8.0, 1.2), gold)

	# Central sapphire altar marker at the GOD Temple landmark position.
	var altar_pos: Vector3 = GoldArenaConfig.get_landmark_world_pos(GoldArenaConfig.START_REGION_ID, GoldArenaConfig.START_LANDMARK_ID)
	var altar_root := Node3D.new()
	altar_root.name = "SapphireAltarPlaceholder"
	altar_root.position = Vector3(altar_pos.x, landing_y, altar_pos.z)
	altar_root.set_meta("placeholder", STEP0_PLACEHOLDER)
	altar_root.set_meta("sequence_step", 3)
	temple.add_child(altar_root)
	_add_visual_box(altar_root, "AltarPedestal", Vector3(0.0, 0.6, 0.0), Vector3(3.2, 1.2, 3.2), gold)
	var crystal := MeshInstance3D.new()
	crystal.name = "SapphireCore"
	var prism := PrismMesh.new()
	prism.size = Vector3(1.1, 3.2, 1.1)
	crystal.mesh = prism
	crystal.material_override = sapphire
	crystal.position = Vector3(0.0, 2.8, 0.0)
	altar_root.add_child(crystal)
	var glow := OmniLight3D.new()
	glow.name = "AltarGlow"
	glow.light_color = Color(0.24, 0.62, 1.0)
	glow.light_energy = 1.6
	glow.omni_range = 14.0
	glow.position = Vector3(0.0, 3.0, 0.0)
	altar_root.add_child(glow)

	var temple_label := _make_label("GOD TEMPLE — START", 96, 36.0)
	temple_label.position = Vector3(altar_pos.x, landing_y + 8.5, altar_pos.z)
	temple.add_child(temple_label)


static func _add_box_solid(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	body.set_meta("placeholder", STEP0_PLACEHOLDER)
	parent.add_child(body)
	var box := BoxMesh.new()
	box.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = box
	mi.material_override = mat
	body.add_child(mi)
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	return body


static func _add_visual_box(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _make_label(text: String, font_size: int, pixel_size: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.pixel_size = pixel_size
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.outline_size = 12
	label.outline_modulate = Color(0.04, 0.05, 0.10, 0.9)
	label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	label.no_depth_test = false
	return label
