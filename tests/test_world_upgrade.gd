extends SceneTree
## Full Acceptance Test Suite for v0.8.0-world-upgrade (400m Battle Royale World Upgrade)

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


func _run_all() -> void:
	print("\n=== SUMMONER v0.8.0 WORLD UPGRADE ACCEPTANCE TEST ===")
	var main_scene := load("res://scenes/main/main.tscn") as PackedScene
	_assert(main_scene != null, "Main scene loads cleanly")
	_main = main_scene.instantiate()
	root.add_child(_main)
	await _frames(4)

	var arena_mgr: ArenaManager = _main.get("arena_manager") as ArenaManager
	var fighter: PlayerFighter = _main.get("fighter") as PlayerFighter
	var hud: BattleHUD = _main.get("hud") as BattleHUD
	var lobby: SummonGateLobby = _main.get("lobby") as SummonGateLobby
	var audio: AudioManager = _main.get("audio") as AudioManager
	var playzone: PlayzoneManager = _main.get("playzone") as PlayzoneManager
	var inventory: InventorySystem = _main.get("inventory") as InventorySystem
	var gfx: GraphicsSettings = _main.get("gfx_settings") as GraphicsSettings

	_assert(lobby != null and lobby.visible, "Summon Gate Lobby intact & visible on startup")
	_assert(audio != null and audio.get_loaded_count() >= 23, "AudioManager loaded %d/23 SFX" % (audio.get_loaded_count() if audio != null else 0))
	_assert(audio != null and audio.get_loaded_ambience_count() == 5, "AudioManager loaded all 5 realm ambience beds")

	# 1. Verify all 5 400m x 400m worlds, POIs, distinct enemy rosters, Boss, chests, traps, wildlife.
	var seen_boss_names: Dictionary = {}
	var seen_archetypes: Dictionary = {}
	for aid: String in ArenaRegistry.ORDER:
		_main.call("enter_arena", "aurelius", aid)
		await _frames(4)
		var r: float = float(arena_mgr.current_arena_data.get("radius", 0.0))
		_assert(r >= 200.0, "%s is 400m x 400m (radius=%.0f)" % [aid, r])
		var pois: Array = arena_mgr.current_arena_data.get("pois", []) as Array
		_assert(pois.size() >= 6, "%s has %d named POIs" % [aid, pois.size()])
		_assert(arena_mgr.active_mobs.size() == 9, "%s spawned 8 patrol/compound mobs + 1 Boss (%d)" % [aid, arena_mgr.active_mobs.size()])
		var boss: SentinelEnemy = arena_mgr.get_boss_mob()
		_assert(boss != null, "%s has living Arena Boss (%s)" % [aid, boss.mob_display_name if boss != null else "NONE"])
		if boss != null:
			seen_boss_names[boss.mob_display_name] = true
		for m: SentinelEnemy in arena_mgr.active_mobs:
			seen_archetypes[m.archetype_id] = true
		_assert(arena_mgr.active_chests.size() >= 8, "%s has %d varied loot containers" % [aid, arena_mgr.active_chests.size()])
		_assert(arena_mgr.active_traps.size() >= 5, "%s has %d interactive traps" % [aid, arena_mgr.active_traps.size()])
		_assert(arena_mgr.active_wildlife.size() >= 6, "%s has %d wildlife entities" % [aid, arena_mgr.active_wildlife.size()])
		_assert(audio.current_ambience_arena == aid, "%s switched AudioManager ambience bed" % aid)

	_assert(seen_boss_names.size() == 5, "All 5 arenas have unique Boss names (%d)" % seen_boss_names.size())
	_assert(seen_archetypes.size() >= 8, "Distinct enemy archetypes used across realms (%d unique)" % seen_archetypes.size())

	# 2. Verify all 25 Champion x Arena combinations stay selectable and load cleanly.
	var combos_ok: int = 0
	for cid: String in ChampionRegistry.ORDER:
		for aid: String in ArenaRegistry.ORDER:
			var info: Dictionary = ChampionRegistry.get_matchup_info(cid, aid)
			if info.has("damage_multiplier") and float(info["damage_multiplier"]) >= 1.0:
				combos_ok += 1
	_assert(combos_ok == 25, "All 25 Champion x Arena matchup combos valid")

	# 3. Loot chest opening, inventory update, damage bonus, weapon swap, medkit.
	_main.call("enter_arena", "vance", "military_forest")
	await _frames(3)
	var base_dmg: float = fighter.get_effective_damage()
	var test_chest: ArenaLootChest = arena_mgr.active_chests[0]
	var loot: Dictionary = test_chest.open_chest(fighter)
	await _frames(2)
	_assert(test_chest.is_opened and loot.has("weapon"), "Loot chest opens & yields weapon")
	_assert(inventory.weapons.size() >= 2, "Inventory collected new weapon (%d total)" % inventory.weapons.size())
	_assert(fighter.get_effective_damage() > base_dmg, "Collected weapon increases Fighter effective damage (%.1f -> %.1f)" % [base_dmg, fighter.get_effective_damage()])
	var eq_before: String = inventory.get_equipped_weapon()["name"] as String
	inventory.cycle_weapon()
	var eq_after: String = inventory.get_equipped_weapon()["name"] as String
	_assert(eq_before != eq_after, "Weapon swap cycles equipment cleanly")
	fighter.health_component.take_damage(50.0, Vector3.ZERO)
	var hp_low: float = fighter.health_component.current_health
	var used_med: bool = inventory.use_medkit(fighter)
	_assert(used_med and fighter.health_component.current_health > hp_low, "Medkit heals player HP")

	# 4. Interactive trap triggers on BOTH player and enemy!
	var trap: ArenaTrap = arena_mgr.active_traps[0]
	var hp_before_trap: float = fighter.health_component.current_health
	fighter.health_component._invulnerability_timer = 0.0
	fighter.invuln_timer = 0.0
	fighter.shield_timer = 0.0
	fighter.is_dashing = false
	var triggered_p: bool = trap.trigger_now(fighter)
	_assert(triggered_p and fighter.health_component.current_health < hp_before_trap, "Trap activates and damages player")
	var mob: SentinelEnemy = arena_mgr.active_mobs[0]
	var mob_hp_before: float = mob.health_component.current_health
	var trap2: ArenaTrap = arena_mgr.active_traps[1]
	var triggered_e: bool = trap2.trigger_now(mob)
	_assert(triggered_e and mob.health_component.current_health < mob_hp_before, "Trap activates and damages enemy")

	# 5. Boss defeat spawns mythic boss_reward chest!
	var boss_mob: SentinelEnemy = arena_mgr.get_boss_mob()
	var chests_before_boss: int = arena_mgr.active_chests.size()
	boss_mob.health_component.take_damage(9999.0, Vector3.ZERO)
	await _frames(3)
	_assert(arena_mgr.active_chests.size() == chests_before_boss + 1, "Boss defeat drops Mythic boss_reward chest")

	# 6. Minimap, Tactical Map overlay & Playzone banners/shrinking/damage!
	var detect_anchor: Vector3 = arena_mgr.active_mobs[0].global_position + Vector3(0.0, 0.0, 8.0)
	var detected: Array[Dictionary] = arena_mgr.get_detected_enemies(detect_anchor, 68.0)
	_assert(detected.size() > 0, "Fair radar detection reports nearby/alerted enemies (%d)" % detected.size())
	_assert(hud.minimap != null and hud.tactical_map != null, "Live BattleMinimap & TacticalMapOverlay present")
	var opened_map: bool = hud.toggle_tactical_map()
	_assert(opened_map and hud.tactical_map.visible, "Tactical map toggles open")
	hud.toggle_tactical_map()
	_assert(not hud.tactical_map.visible, "Tactical map toggles closed")

	var banner_seen := {"val": ""}
	playzone.zone_event_banner.connect(func(txt: String, _c: Color) -> void: banner_seen["val"] = txt)
	playzone.grace_remaining = 0.05
	playzone.current_radius = 190.0
	playzone.target_radius = 140.0
	playzone._process(0.1)
	_assert(playzone.is_shrinking and banner_seen["val"] == "PLAYZONE SHRINKING", "Playzone emits PLAYZONE SHRINKING banner")
	fighter.global_position = Vector3(195.0, 0.35, 0.0)
	fighter.health_component._invulnerability_timer = 0.0
	var hp_pre_zone: float = fighter.health_component.current_health
	playzone._process(1.1)
	_assert(fighter.health_component.current_health < hp_pre_zone, "Playzone deals periodic damage outside safe zone")

	# 7. Graphics settings presets cycle cleanly (LOW / MED / HIGH).
	var p0: int = gfx.current_preset
	gfx.cycle_preset(arena_mgr.sun_light, arena_mgr.world_environment.environment, null, null)
	_assert(gfx.current_preset != p0, "GraphicsSettings cycles presets cleanly")

	# 8. Return to lobby restores Summon Gate and stops ambience cleanly.
	_main.call("return_to_lobby")
	await _frames(2)
	_assert(lobby.visible and not hud.visible, "Return to Lobby cleanly restores Summon Gate")

	print("\nRESULT: %d PASSED, %d FAILED" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
