extends SceneTree
## Comprehensive automated headless test suite for SUMMONER Milestone 2 (and Milestone 1 regression).

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== SUMMONER Milestone 2 Automated Tests ===")

	var main_packed := load("res://scenes/main/main.tscn") as PackedScene
	_assert(main_packed != null, "Main scene loads cleanly")
	if main_packed == null:
		_finish()
		return

	var main := main_packed.instantiate()
	root.add_child(main)
	await _wait_physics(12)

	var world := main.get_node_or_null("IslandWorld") as IslandWorld
	var player := main.get_node_or_null("Player") as PlayerController
	var spawner := main.get_node_or_null("EnemySpawner") as EnemySpawner
	var tracker := main.get_node_or_null("ExplorationTracker") as ExplorationTracker
	var gfx := main.get_node_or_null("GraphicsSettings") as GraphicsSettings
	var cam := main.get_node_or_null("ThirdPersonCamera") as ThirdPersonCamera
	var hud := main.get_node_or_null("HUD") as GameHUD

	_assert(world != null and player != null and spawner != null and tracker != null and gfx != null and cam != null and hud != null, "All core Milestone 2 nodes instantiated")
	if world == null or player == null or spawner == null or tracker == null or gfx == null or cam == null or hud == null:
		_finish()
		return

	# 1. Verify five-region terrain heightfield & world structure.
	var h_forest: float = IslandTerrain.get_height_at(IslandTerrain.FOREST_CENTER.x, IslandTerrain.FOREST_CENTER.y)
	var h_village: float = IslandTerrain.get_height_at(IslandTerrain.VILLAGE_CENTER.x, IslandTerrain.VILLAGE_CENTER.y)
	var h_demon: float = IslandTerrain.get_height_at(IslandTerrain.DEMON_CENTER.x, IslandTerrain.DEMON_CENTER.y)
	var h_mountain: float = IslandTerrain.get_height_at(IslandTerrain.MOUNTAIN_CENTER.x, IslandTerrain.MOUNTAIN_CENTER.y)
	var h_temple: float = IslandTerrain.get_height_at(IslandTerrain.TEMPLE_CENTER.x, IslandTerrain.TEMPLE_CENTER.y)
	_assert(h_mountain > h_forest + 5.5, "Mountain summit (%.2fm) rises high above Ancient Forest (%.2fm)" % [h_mountain, h_forest])
	_assert(h_temple > h_village + 2.5, "Ancient Temple plateau (%.2fm) elevated above Village (%.2fm)" % [h_temple, h_village])
	_assert(h_demon > IslandTerrain.WATER_LEVEL + 1.0, "Demon Territory sits cleanly above ocean level (%.2fm)" % h_demon)
	_assert(world.find_child("VillageWoodenBridge", true, false) != null, "Wooden bridge exists between Forest and Village")
	_assert(world.find_child("DemonShrine", true, false) != null, "Demon Shrine exists in Demon Territory")
	_assert(world.find_child("AncientTemple", true, false) != null, "Ancient Temple structure exists")
	_assert(world.temple_gate != null and not world.temple_gate.is_open, "Temple Gate exists and starts locked")
	_assert(world.find_child("OceanPlane", true, false) != null, "Stylized ocean plane surrounds island")
	_assert(world.find_child("WorldBoundary", true, false) != null, "World boundary wall prevents exiting island")
	_assert(world.find_child("ForestGrassMultiMesh", true, false) != null, "MultiMesh grass foliage exists")

	# 2. Movement & Jump on continuous island trimesh terrain.
	await _wait_physics(15)
	_assert(player.is_on_floor(), "Player stands cleanly on Ancient Forest terrain")
	var walk_start: Vector3 = player.global_position
	player.set_run_toggled(false)
	player.set_virtual_move(Vector2(0.0, -1.0))
	await _wait_physics(24)
	var walk_speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	_assert(walk_speed > 3.5 and walk_speed < 6.0 and player.global_position.z < walk_start.z - 0.8, "Walk works cleanly on terrain (speed %.2f)" % walk_speed)

	player.set_run_toggled(true)
	await _wait_physics(20)
	var run_speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	_assert(run_speed > walk_speed + 2.0, "Run speed (%.2f) exceeds walk speed (%.2f)" % [run_speed, walk_speed])

	player.set_virtual_move(Vector2.ZERO)
	player.set_run_toggled(false)
	await _wait_physics(12)
	var jump_base_y: float = player.global_position.y
	var max_y: float = jump_base_y
	player.trigger_jump()
	for _i: int in range(60):
		await physics_frame
		max_y = maxf(max_y, player.global_position.y)
	_assert(max_y > jump_base_y + 1.4 and player.is_on_floor(), "Jump and landing work cleanly on island terrain (delta %.2fm)" % (max_y - jump_base_y))

	# 3. Location discovery across all 5 regions.
	var region_pts: Array[Vector2] = [
		IslandTerrain.VILLAGE_CENTER,
		IslandTerrain.DEMON_CENTER,
		IslandTerrain.MOUNTAIN_CENTER,
		IslandTerrain.TEMPLE_CENTER,
	]
	for rp: Vector2 in region_pts:
		tracker.update_player_position(Vector3(rp.x, IslandTerrain.get_height_at(rp.x, rp.y) + 0.5, rp.y))
	_assert(tracker.discovered_areas.size() >= 5, "All 5 island regions discoverable (discovered %d)" % tracker.discovered_areas.size())

	# 4. Interactions: Chest, Health Pickup, Seal Collectible, and Locked->Unlocked Temple Gate.
	main.call("reset_world")
	await _wait_physics(6)
	# Test health pickup heals damaged player.
	player.health_component.take_damage(45.0)
	await _wait_physics(2)
	var hp_damaged: float = player.health_component.current_health
	player.global_position = Vector3(-4.6, IslandTerrain.get_height_at(-4.6, 26.2) + 0.3, 26.2)
	await _wait_physics(4)
	var healed_ok: bool = main.call("try_interact")
	_assert(healed_ok and player.health_component.current_health > hp_damaged, "Health pickup heals player (%.0f -> %.0f)" % [hp_damaged, player.health_component.current_health])

	# Test locked gate refuses to open with 0 seals.
	player.global_position = Vector3(10.0, 4.3, -29.0)
	await _wait_physics(4)
	_assert(hud.interact_button.visible and hud.interact_button.text.contains("LOCKED"), "HUD interact button shows LOCKED prompt near Temple Gate (got '%s')" % hud.interact_button.text)
	var early_open: bool = main.call("try_interact")
	_assert(not early_open and not world.temple_gate.is_open, "Locked Temple Gate refuses opening before 3 seals")

	# Collect Seal #1 (Forest Chest), Seal #2 (Demon Shrine), Seal #3 (Mountain Chest).
	player.global_position = Vector3(10.8, IslandTerrain.get_height_at(10.8, 34.5) + 0.3, 34.5)
	await _wait_physics(4)
	_assert(main.call("try_interact") and tracker.seals_collected == 1, "Forest Seal Chest opens and grants Seal 1/3")

	player.global_position = Vector3(28.5, IslandTerrain.get_height_at(28.5, 3.8) + 0.3, 3.8)
	await _wait_physics(4)
	_assert(main.call("try_interact") and tracker.seals_collected == 2, "Demon Shrine Seal grants Seal 2/3")

	player.global_position = Vector3(-18.8, IslandTerrain.get_height_at(-18.8, -25.5) + 0.3, -25.5)
	await _wait_physics(4)
	_assert(main.call("try_interact") and tracker.seals_collected == 3, "Mountain Summit Chest grants Seal 3/3")

	# Now unlock Temple Gate!
	player.global_position = Vector3(10.0, 4.3, -29.0)
	await _wait_physics(4)
	_assert(hud.interact_button.text == "UNSEAL GATE", "Gate prompt switches to UNSEAL GATE at 3/3 seals")
	_assert(main.call("try_interact") and world.temple_gate.is_open, "Temple Gate unlocks cleanly with 3/3 seals")

	# 5. Demon Territory enemy spawns & combat integration.
	main.call("reset_world")
	await _wait_physics(8)
	_assert(spawner.enemies.size() == 3, "Demon Territory spawns exactly 3 balanced Sentinels (got %d)" % spawner.enemies.size())
	var enemy0: SentinelEnemy = spawner.enemies[0]
	var dist_to_demon: float = Vector2(enemy0.global_position.x, enemy0.global_position.z).distance_to(IslandTerrain.DEMON_CENTER)
	_assert(dist_to_demon < 12.0, "Primary Sentinel relocated inside Demon Territory (dist %.1fm)" % dist_to_demon)
	_assert(not hud.enemy_panel.visible, "Enemy HP bar stays cleanly hidden while exploring far Forest")

	# Engage primary Sentinel in melee combat.
	var e_pos: Vector3 = enemy0.global_position
	player.global_position = e_pos + Vector3(0.0, 0.25, 1.8)
	player.visual_root.rotation.y = PI
	await _wait_physics(8)
	_assert(hud.enemy_panel.visible, "Nearest enemy HP bar appears when engaging Sentinel")
	var e_hp_before: float = enemy0.health_component.current_health
	player.trigger_attack()
	await _wait_physics(32)
	_assert(is_equal_approx(e_hp_before - enemy0.health_component.current_health, player.attack_damage), "Sword attack deals exact damage in Demon Territory (%.1f -> %.1f)" % [e_hp_before, enemy0.health_component.current_health])

	# 6. Out-of-bounds fall safety respawn.
	player.global_position = Vector3(0.0, -8.0, 0.0)
	await _wait_physics(4)
	_assert(player.global_position.y > -1.0, "Fall below world automatically respawns player safely (y=%.2f)" % player.global_position.y)

	# 7. Real Graphics Scalability preset cycling.
	var sun: DirectionalLight3D = world.sun_light
	main.call("_cycle_graphics") # MED -> HIGH
	_assert(gfx.current_preset == GraphicsSettings.Preset.HIGH and sun.shadow_enabled, "GFX cycles to HIGH with shadows enabled")
	main.call("_cycle_graphics") # HIGH -> LOW
	_assert(gfx.current_preset == GraphicsSettings.Preset.LOW and not sun.shadow_enabled, "GFX cycles to LOW disabling shadows for budget Android")
	main.call("_cycle_graphics") # LOW -> MED
	_assert(gfx.current_preset == GraphicsSettings.Preset.MED and sun.shadow_enabled, "GFX cycles cleanly back to MED")

	# 8. Clean world reset.
	main.call("reset_world")
	await _wait_physics(4)
	_assert(tracker.seals_collected == 0 and not world.temple_gate.is_open, "reset_world clears seals and relocks Temple Gate")
	_assert(spawner.get_living_count() == 3, "reset_world restores all 3 Demon Territory Sentinels")

	_finish()


func _wait_physics(frames: int) -> void:
	for _i: int in range(frames):
		await physics_frame


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % msg)
	else:
		_failed += 1
		printerr("[FAIL] %s" % msg)


func _finish() -> void:
	print("=== Results: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
