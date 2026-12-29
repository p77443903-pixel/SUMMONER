extends SceneTree
## MODULE 01 PASS 1 acceptance suite:
##  - AAA graphics engine upgrade (sky IBL shader, ACES 1.15, selective bloom 0.85/0.45,
##    2048 shadows / tight frustum, three-point LightingRig, biome-reactive fog/sky)
##  - Procedural PBR material pipeline (Royal Ivory, Royal Gold, Divine Sapphire,
##    Weathered Temple Stone, Obsidian & Molten Demon Plate)
##  - Raycast third-person camera anti-clipping (terrain/walls/enemies)
##  - Mobile-friendly HUD (Captain panel + Divine Energy + Covenant 4/4 rail, thumbstick,
##    bottom-center Quick-Share radial wheel, bottom-right combat arc, hidden debug buttons)

var _passed: int = 0
var _failed: int = 0
var _main: Node = null


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", label)
	else:
		_failed += 1
		print("  [FAIL] ", label)


func _init() -> void:
	call_deferred("_run_all")


func _frames(n: int = 3) -> void:
	for i: int in range(n):
		await physics_frame


func _approx(a: float, b: float, eps: float = 0.02) -> bool:
	return absf(a - b) <= eps


func _color_approx(a: Color, b: Color, eps: float = 0.02) -> bool:
	return absf(a.r - b.r) <= eps and absf(a.g - b.g) <= eps and absf(a.b - b.b) <= eps


func _run_all() -> void:
	print("\n=== SUMMONER MODULE 01 PASS 1 ACCEPTANCE TEST ===")

	# ---------------------------------------------------------------- 1. Renderer settings
	_assert(int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d", 0)) >= 1, "Project enables 3D MSAA antialiasing")
	_assert(int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size", 0)) == 2048, "Directional shadow map is 2048 (desktop)")
	_assert(int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size.mobile", 0)) == 2048, "Directional shadow map is 2048 (mobile)")

	var main_scene := load("res://scenes/main/main.tscn") as PackedScene
	_assert(main_scene != null, "Main scene loads cleanly")
	_main = main_scene.instantiate()
	root.add_child(_main)
	await _frames(4)

	var arena_mgr: ArenaManager = _main.get("arena_manager") as ArenaManager
	var fighter: PlayerFighter = _main.get("fighter") as PlayerFighter
	var hud: BattleHUD = _main.get("hud") as BattleHUD
	var camera_rig: ThirdPersonCamera = _main.get("camera_rig") as ThirdPersonCamera
	var inventory: InventorySystem = _main.get("inventory") as InventorySystem
	var gfx: GraphicsSettings = _main.get("gfx_settings") as GraphicsSettings
	var env_node: WorldEnvironment = _main.get_node_or_null("WorldEnvironment") as WorldEnvironment
	var sun: DirectionalLight3D = _main.get_node_or_null("SunLight") as DirectionalLight3D
	var fill: DirectionalLight3D = _main.get_node_or_null("FillLight") as DirectionalLight3D
	var rim: DirectionalLight3D = _main.get_node_or_null("RimLight") as DirectionalLight3D
	var rig: LightingRig = _main.get_node_or_null("LightingRig") as LightingRig

	# ---------------------------------------------------------------- 2. Environment / sky / bloom
	_assert(env_node != null and env_node.environment != null, "WorldEnvironment present")
	var env: Environment = env_node.environment
	_assert(env.background_mode == Environment.BG_SKY, "Sky background enabled")
	_assert(env.ambient_light_source == Environment.AMBIENT_SOURCE_SKY and env.ambient_light_sky_contribution >= 0.99, "IBL ambient sourced from procedural sky")
	_assert(env.reflected_light_source == Environment.REFLECTION_SOURCE_SKY, "IBL reflections sourced from procedural sky")
	_assert(env.tonemap_mode == Environment.TONE_MAPPER_ACES and _approx(env.tonemap_exposure, float(ArenaRegistry.get_arena("heaven_kingdom").get("exposure", 1.15)), 0.001), "ACES Filmic tonemapping at the realm exposure (default 1.15)")
	_assert(env.glow_enabled and _approx(env.glow_hdr_threshold, 0.85, 0.001) and _approx(env.glow_intensity, 0.45, 0.001), "Selective bloom threshold 0.85 / strength 0.45")
	_assert(env.fog_enabled, "Biome fog enabled")
	_assert(env_node.environment.sky != null and env_node.environment.sky.sky_material is ShaderMaterial, "Procedural gradient sky shader attached")
	var sky_mat := env.sky.sky_material as ShaderMaterial
	_assert(sky_mat.shader != null and sky_mat.shader.resource_path.ends_with("sky_gradient.gdshader"), "Sky uses sky_gradient.gdshader (gold/sapphire west -> ash -> obsidian crimson east)")
	var west: Color = sky_mat.get_shader_parameter("west_color") as Color
	var east: Color = sky_mat.get_shader_parameter("east_color") as Color
	_assert(west.r > west.b and west.r > 0.8, "West sky horizon leads with gold/sapphire daylight (got %s)" % west)
	_assert(east.r < 0.55 and east.g < 0.2, "East sky horizon is obsidian crimson (got %s)" % east)

	# ---------------------------------------------------------------- 3. Three-point lighting rig
	_assert(rig != null and sun != null and fill != null and rim != null, "LightingRig + key/fill/rim lights present")
	_assert(fill != null and not fill.shadow_enabled and fill.light_energy > 0.05, "Fill light is shadowless hemisphere-style bounce")
	_assert(rim != null and not rim.shadow_enabled and rim.light_energy > 0.2, "Rim backlight present for silhouette pop")
	_assert(sun != null and sun.shadow_enabled and sun.directional_shadow_max_distance <= 80.0, "Key sun casts 2048 shadows with tight frustum")

	# Biome-reactive sky/fog/sun across two arenas (routing through LightingRig.apply_biome).
	_main.call("enter_arena", "aurelius", "heaven_kingdom")
	await _frames(3)
	gfx.apply_preset(GraphicsSettings.Preset.MED, sun, env, camera_rig.camera, root)
	var heaven_fog: Color = env.fog_light_color
	var heaven_west: Color = sky_mat.get_shader_parameter("west_color") as Color
	var heaven_data: Dictionary = arena_mgr.current_arena_data
	_assert(_color_approx(heaven_fog, heaven_data["fog_color"] as Color), "Heaven Kingdom fog matches biome registry through LightingRig")
	_assert(_color_approx(sun.light_color, heaven_data["sun_color"] as Color), "Heaven Kingdom key light matches biome sun color")
	_assert(sun.directional_shadow_max_distance <= 62.5 and sun.shadow_enabled and env.fog_enabled, "MED preset keeps tight 62m shadow frustum on live arena")

	_main.call("enter_arena", "aurelius", "dark_haunted_world")
	await _frames(3)
	gfx.apply_preset(GraphicsSettings.Preset.MED, sun, env, camera_rig.camera, root)
	var dark_fog: Color = env.fog_light_color
	var dark_west: Color = sky_mat.get_shader_parameter("west_color") as Color
	var dark_data: Dictionary = arena_mgr.current_arena_data
	_assert(_color_approx(dark_fog, dark_data["fog_color"] as Color), "Dark Haunted World fog reacts to biome")
	_assert(not _color_approx(dark_fog, heaven_fog, 0.02) and not _color_approx(dark_west, heaven_west, 0.02), "Sky/fog palette changes between biomes")
	_assert(_approx(env.glow_hdr_threshold, 0.85, 0.001) and env.glow_intensity >= 0.36 and env.glow_intensity <= 0.60, "Selective bloom stays within budget per biome")

	# ---------------------------------------------------------------- 4. Procedural PBR pipeline
	var keys: Array[String] = PBRMaterialFactory.get_preset_keys()
	for req: String in [PBRMaterialFactory.ROYAL_IVORY, PBRMaterialFactory.ROYAL_GOLD, PBRMaterialFactory.DIVINE_SAPPHIRE, PBRMaterialFactory.TEMPLE_STONE, PBRMaterialFactory.OBSIDIAN_MOLTEN]:
		_assert(keys.has(req), "PBR preset registered: %s" % req)

	var ivory := PBRMaterialFactory.create(PBRMaterialFactory.ROYAL_IVORY)
	_assert(ivory is ShaderMaterial and ivory.shader.resource_path.ends_with("pbr_procedural.gdshader"), "Royal Ivory uses procedural PBR shader")
	_assert(_color_approx(ivory.get_shader_parameter("base_color") as Color, Color(0.973, 0.965, 0.941)), "Royal Ivory albedo #F8F6F0")
	_assert(_approx(float(ivory.get_shader_parameter("roughness_base")), 0.35, 0.001) and _approx(float(ivory.get_shader_parameter("metallic")), 0.15, 0.001), "Royal Ivory roughness .35 / metalness .15")

	var gold := PBRMaterialFactory.create(PBRMaterialFactory.ROYAL_GOLD)
	_assert(gold is ShaderMaterial and _color_approx(gold.get_shader_parameter("base_color") as Color, Color(0.831, 0.643, 0.275)), "Burnished Royal Gold albedo #D4A446")
	_assert(_approx(float(gold.get_shader_parameter("roughness_base")), 0.25, 0.001) and _approx(float(gold.get_shader_parameter("metallic")), 0.88, 0.001), "Royal Gold roughness .25 / metalness .88")

	var sapphire := PBRMaterialFactory.create(PBRMaterialFactory.DIVINE_SAPPHIRE)
	_assert(_color_approx(sapphire.get_shader_parameter("base_color") as Color, Color(0.114, 0.306, 0.847)), "Divine Sapphire base #1D4ED8")
	_assert(_color_approx(sapphire.get_shader_parameter("accent_color") as Color, Color(0.376, 0.647, 0.980)), "Divine Sapphire highlight #60A5FA")
	_assert(_color_approx(sapphire.get_shader_parameter("emissive_color") as Color, Color(0.231, 0.510, 0.965)) and _approx(float(sapphire.get_shader_parameter("emissive_energy")), 2.2, 0.001), "Divine Sapphire emissive #3B82F6 @ 2.2")

	var stone := PBRMaterialFactory.create(PBRMaterialFactory.TEMPLE_STONE)
	_assert(_approx(float(stone.get_shader_parameter("roughness_base")), 0.85, 0.001), "Weathered Temple Stone roughness .85")

	var obsidian := PBRMaterialFactory.create(PBRMaterialFactory.OBSIDIAN_MOLTEN)
	_assert(_color_approx(obsidian.get_shader_parameter("base_color") as Color, Color(0.071, 0.078, 0.110)), "Obsidian & Molten Demon Plate base #12141C")
	_assert(_approx(float(obsidian.get_shader_parameter("metallic")), 0.70, 0.001) and _approx(float(obsidian.get_shader_parameter("roughness_base")), 0.35, 0.001), "Obsidian metalness .7 / roughness .35")
	_assert(_color_approx(obsidian.get_shader_parameter("emissive_color") as Color, Color(0.863, 0.149, 0.149)), "Obsidian molten veins emissive crimson #DC2626")

	# Arena geometry actually uses the procedural PBR pipeline (floor stone + gold trim + sapphire accents).
	var geo: Node3D = arena_mgr.get_arena_geometry()
	var floor_body: Node = geo.get_node_or_null("ArenaFloor") if geo != null else null
	var floor_mesh: MeshInstance3D = null
	if floor_body != null:
		for c: Node in floor_body.get_children():
			if c is MeshInstance3D:
				floor_mesh = c as MeshInstance3D
				break
	var floor_mat: ShaderMaterial = floor_mesh.material_override as ShaderMaterial if floor_mesh != null else null
	_assert(floor_mat != null and floor_mat.shader != null and floor_mat.shader.resource_path.ends_with("pbr_procedural.gdshader"), "Arena floor renders with procedural PBR shader")
	_assert(floor_mat != null and str(floor_mat.get_meta("pbr_preset", "")) == PBRMaterialFactory.TEMPLE_STONE, "Arena floor uses Weathered Temple Stone preset")
	var pbr_used: Dictionary = {}
	if geo != null:
		for n: Node in geo.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.material_override is ShaderMaterial and (mi.material_override as ShaderMaterial).has_meta("pbr_preset"):
				pbr_used[str((mi.material_override as ShaderMaterial).get_meta("pbr_preset"))] = true
	_assert(pbr_used.has(PBRMaterialFactory.ROYAL_GOLD), "Arena trim uses Burnished Royal Gold PBR material")
	_assert(pbr_used.has(PBRMaterialFactory.DIVINE_SAPPHIRE), "Arena accents use emissive Divine Sapphire PBR material")

	# ---------------------------------------------------------------- 5. HUD redesign (back in a live match)
	_main.call("enter_arena", "aurelius", "heaven_kingdom")
	await _frames(3)
	gfx.apply_preset(GraphicsSettings.Preset.MED, sun, env, camera_rig.camera, root)
	_assert(hud.visible, "Battle HUD visible in live match")

	# Top-left Captain HP + XP/Divine Energy + Covenant 4/4 Squad Rail.
	_assert(hud.captain_panel != null and hud.captain_panel.is_visible_in_tree(), "Top-left Captain panel visible")
	_assert(hud.captain_panel.anchor_top == 0.0 and hud.captain_panel.anchor_left == 0.0, "Captain panel anchored top-left")
	_assert(hud.hp_bar.is_visible_in_tree() and hud.xp_bar.is_visible_in_tree(), "Captain HP bar and XP/Divine Energy bar visible")
	_assert(hud.xp_label != null and hud.xp_label.text.contains("DIVINE ENERGY"), "XP bar labelled Divine Energy")
	_assert(hud.covenant_rail != null and hud.covenant_rail.is_visible_in_tree() and hud.covenant_rail.get_child_count() == 4, "Divine Covenant 4/4 Squad Rail has 4 squad slots")
	_assert(hud.covenant_count_label.text == "4 / 4", "Covenant counter shows 4 / 4")
	hud.update_divine_energy(72.0, 100.0)
	_assert(hud.xp_bar.value == 72.0 and hud.xp_label.text.contains("72 / 100"), "Divine Energy bar updates live")
	hud.update_covenant_squad(2, 4, [])
	_assert(hud.covenant_count_label.text == "2 / 4", "Covenant rail count updates")
	hud.update_covenant_squad(4, 4, [])
	var cap_style := hud.captain_panel.get_theme_stylebox("panel") as StyleBoxFlat
	_assert(cap_style != null and _color_approx(cap_style.bg_color, Color(0.051, 0.075, 0.129)) and cap_style.bg_color.a < 0.95, "Captain panel uses translucent obsidian glass #0D1321")
	_assert(cap_style != null and _color_approx(cap_style.border_color, Color(0.831, 0.643, 0.275)) and cap_style.border_width_top == 1, "Captain panel has hairline gold border #D4A446")

	# Bottom-left responsive virtual thumbstick.
	_assert(hud.joystick != null and hud.joystick.is_visible_in_tree() and hud.joystick.anchor_left == 0.0 and hud.joystick.anchor_top == 1.0, "Virtual thumbstick anchored bottom-left")

	# Bottom-center one-thumb Divine Covenant Quick-Share Radial Wheel.
	var wheel: CovenantShareWheel = hud.share_wheel
	_assert(wheel != null and wheel.is_visible_in_tree() and wheel.anchor_left == 0.5 and wheel.anchor_top == 1.0, "Quick-Share radial wheel anchored bottom-center")
	_assert(wheel.SECTOR_IDS.size() == 3 and wheel.SECTOR_IDS.has("hp") and wheel.SECTOR_IDS.has("xp") and wheel.SECTOR_IDS.has("resources"), "Radial wheel has Share HP / Share XP / Send Resources sectors")
	var wc: Vector2 = wheel.size * 0.5
	var wr: float = minf(wheel.size.x, wheel.size.y) * 0.5
	_assert(wheel._sector_at(wc + Vector2(0.0, -wr * 0.62)) == 0, "Top wedge maps to Share HP")
	_assert(wheel._sector_at(wc + Vector2(wr * 0.55, wr * 0.32)) == 1, "Bottom-right wedge maps to Share XP")
	_assert(wheel._sector_at(wc + Vector2(-wr * 0.55, wr * 0.32)) == 2, "Bottom-left wedge maps to Send Resources")
	var share_hits := {"hp": 0, "xp": 0, "resources": 0}
	hud.share_hp_requested.connect(func() -> void: share_hits["hp"] += 1)
	hud.share_xp_requested.connect(func() -> void: share_hits["xp"] += 1)
	hud.send_resources_requested.connect(func() -> void: share_hits["resources"] += 1)
	_assert(wheel.trigger_sector("hp") and share_hits["hp"] == 1, "Share HP wedge emits HUD share_hp_requested")
	_assert(wheel.trigger_sector("xp") and share_hits["xp"] == 1, "Share XP wedge emits HUD share_xp_requested")
	_assert(wheel.trigger_sector("resources") and share_hits["resources"] == 1, "Send Resources wedge emits HUD send_resources_requested")
	_assert(hud.toast_label.visible and hud.toast_label.text.contains("COVENANT QUICK-SHARE"), "Quick-share gives on-screen feedback toast")

	# Bottom-right balanced combat arc.
	_assert(hud.combat_cluster != null and hud.combat_cluster.is_visible_in_tree() and hud.combat_cluster.anchor_left == 1.0 and hud.combat_cluster.anchor_top == 1.0, "Combat arc anchored bottom-right")
	_assert(hud.attack_button.is_visible_in_tree() and hud.attack_button.text == "ATTACK", "Attack button visible on combat arc")
	_assert(hud.swap_button.is_visible_in_tree() and hud.swap_button.text.contains("SWAP") and hud.swap_button.text.contains("SWORD") and hud.swap_button.text.contains("PISTOL"), "Weapon Swap button shows Sword <-> Dual Pistols")
	_assert(hud.defence_button.is_visible_in_tree() and hud.defence_button.text.contains("WARD") and hud.defence_button.text.contains("PARRY"), "Defence Ward / Parry button visible")
	_assert(hud.support_button.is_visible_in_tree() and hud.support_button.text.contains("PULSE"), "Support / Divine Pulse button visible")
	_assert(hud.dash_button.is_visible_in_tree() and hud.jump_button.is_visible_in_tree(), "Dash and Jump remain reachable")
	_assert(hud.skill_buttons.has("s1") and hud.skill_buttons.has("s2") and hud.skill_buttons.has("ult") and (hud.skill_buttons["s1"] as Button).is_visible_in_tree() and (hud.skill_buttons["ult"] as Button).is_visible_in_tree(), "Champion S1/S2/ULT ability slots visible")

	# Wired to existing systems (placeholder hooks).
	var weapon_label_before: String = hud.inv_weapon_label.text
	var arc: Array[Control] = [hud.attack_button, hud.swap_button, hud.dash_button, hud.jump_button, hud.defence_button, hud.support_button]
	var overlaps: int = 0
	for i: int in range(arc.size()):
		for j: int in range(i + 1, arc.size()):
			if arc[i].get_global_rect().intersects(arc[j].get_global_rect()):
				overlaps += 1
	_assert(overlaps == 0, "Combat arc buttons do not overlap (%d overlapping pairs)" % overlaps)
	hud.swap_button.pressed.emit()
	await _frames(1)
	_assert(hud.inv_weapon_label.text != weapon_label_before or int(inventory.get_summary().get("weapon_count", 1)) <= 1, "Weapon Swap button cycles Sword <-> Dual Pistols via existing inventory")
	var attack_seen := {"n": 0}
	hud.attack_requested.connect(func() -> void: attack_seen["n"] += 1)
	hud.attack_button.pressed.emit()
	_assert(attack_seen["n"] == 1, "Attack button emits attack_requested")
	hud.defence_button.pressed.emit()
	_assert(fighter.is_countering, "Defence Ward/Parry triggers Fighter parry stance (existing counterstance)")
	fighter.health_component.current_health = 40.0
	hud.support_button.pressed.emit()
	_assert(fighter.health_component.current_health > 40.0 and fighter.is_shielded, "Support / Divine Pulse heals allies + applies shield")

	# Exposed debug buttons removed from live gameplay HUD; they only live inside the gear panel.
	_assert(hud.gear_button != null and hud.gear_button.is_visible_in_tree(), "Single clean settings gear visible")
	_assert(hud.settings_panel != null and not hud.settings_panel.is_visible_in_tree(), "Settings panel collapsed by default")
	_assert(hud.motion_button != null and not hud.motion_button.is_visible_in_tree(), "MTN debug button hidden from live HUD")
	_assert(hud.gfx_button != null and not hud.gfx_button.is_visible_in_tree(), "GFX debug button hidden from live HUD")
	_assert(hud.audio_button != null and not hud.audio_button.is_visible_in_tree(), "SFX debug button hidden from live HUD")
	hud.toggle_settings_panel(true)
	_assert(hud.settings_panel.is_visible_in_tree() and hud.motion_button.is_visible_in_tree(), "Gear opens settings panel with MTN/GFX/SFX")
	hud.toggle_settings_panel(false)
	_assert(not hud.settings_panel.is_visible_in_tree(), "Settings panel closes again")
	_assert(hud.motion_button.text.begins_with("MTN:") and hud.gfx_button.text.begins_with("GFX:") and hud.audio_button.text.begins_with("SFX:"), "Legacy settings button labels preserved for persistence tests")

	# ---------------------------------------------------------------- 6. Raycast camera anti-clipping
	_assert(camera_rig != null and camera_rig.camera != null and camera_rig.spring_arm != null, "ThirdPersonCamera rig present")
	_assert((camera_rig.collision_mask & 1) != 0 and (camera_rig.collision_mask & 4) != 0, "Camera raycast mask covers World (terrain/walls/pillars) + Enemy/Boss layer")
	await _frames(12)
	var open_dist: float = camera_rig.current_distance
	_assert(open_dist > camera_rig.spring_length - 0.6, "Camera at full spring length when unobstructed (%.2f)" % open_dist)

	# Drop a physical wall directly behind the player along the camera boom.
	var back_dir: Vector3 = (camera_rig.spring_arm.global_transform.basis * Vector3.BACK).normalized()
	var wall := StaticBody3D.new()
	wall.name = "Pass1CameraTestWall"
	wall.collision_layer = 1
	wall.collision_mask = 0
	var wall_shape := CollisionShape3D.new()
	var wall_box := BoxShape3D.new()
	wall_box.size = Vector3(4.0, 6.0, 0.5)
	wall_shape.shape = wall_box
	wall.add_child(wall_shape)
	_main.add_child(wall)
	wall.global_position = camera_rig.global_position + back_dir * 2.3 + Vector3(0.0, 0.4, 0.0)
	await _frames(8)
	var blocked_dist: float = camera_rig.current_distance
	_assert(blocked_dist < camera_rig.spring_length - 0.6, "Camera raycast pulls forward immediately against wall behind player (%.2f < %.2f)" % [blocked_dist, camera_rig.spring_length])
	_assert(blocked_dist < 2.3, "Camera stays in front of the obstructing wall (%.2f)" % blocked_dist)

	wall.queue_free()
	await _frames(40)
	var recovered_dist: float = camera_rig.current_distance
	_assert(recovered_dist > blocked_dist + 0.4, "Camera smoothly eases back out after obstruction clears (%.2f -> %.2f)" % [blocked_dist, recovered_dist])

	# ---------------------------------------------------------------- 7. Independent core systems intact
	var champs: int = ChampionRegistry.ORDER.size()
	var arenas: int = ArenaRegistry.ORDER.size()
	_assert(champs == 5 and arenas == 5, "Character Selection (5) and Arena Selection (5) remain independent registries")

	print("\nRESULT: %d PASSED, %d FAILED" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
