extends SceneTree
## MODULE 01 STEP 0 acceptance suite — isolated Gold Arena + GOD Character scaffold.
## Verifies:
##  - GoldArenaConfig locked geography (6 regions, exact directions, landmarks, gated Demon Territory)
##  - GOD Temple start point is unique (not the shared legacy spawn) and lies in the Sacred Lands
##  - GOD Temple 6-step sequence, 6 fortress zones, 3 fortress bosses, Final Demon Lord 4 phases
##  - GodCharacterConfig locked identity, sword + dual pistols, 3 pillars, animation categories, Covenant
##  - Isolation: the 5 legacy arenas in ArenaRegistry are untouched and still build via ArenaBuilder
##  - ArenaManager loads gold_arena through GoldArenaWorld (never the legacy template), no legacy
##    mobs/rivals, and the main scene skips the shrinking Playzone + faces the Gold Arena spawn yaw

const LEGACY_SPAWN := Vector3(0.0, 0.35, 38.0)

var _passed: int = 0
var _failed: int = 0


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


func _run_all() -> void:
	print("\n=== SUMMONER MODULE 01 STEP 0 ACCEPTANCE TEST ===")

	# ---------------------------------------------------------------- 1. Gold Arena geography
	_assert(GoldArenaConfig.ARENA_ID == "gold_arena", "Gold Arena id is isolated 'gold_arena'")
	_assert(GoldArenaConfig.REGION_ORDER.size() == 6, "Six Gold Arena regions defined")
	var expected_order: Array[String] = [
		"sacred_lands", "golden_kingdom", "frostfang_mountains",
		"grand_sea", "ashen_frontier", "demon_territory",
	]
	_assert(GoldArenaConfig.REGION_ORDER == expected_order, "Region order matches locked geography order")

	var expected_dirs: Dictionary = {
		"sacred_lands": "west",
		"golden_kingdom": "center",
		"frostfang_mountains": "north",
		"grand_sea": "south",
		"ashen_frontier": "east",
		"demon_territory": "far_east",
	}
	for rid: String in expected_dirs.keys():
		var region: Dictionary = GoldArenaConfig.get_region(rid)
		_assert((region.get("direction", "") as String) == (expected_dirs[rid] as String), "%s direction is %s" % [rid, expected_dirs[rid]])

	# Cardinal position sanity against the world axes (x = east+, z = south+, so north = -z).
	var sacred_c: Vector3 = (GoldArenaConfig.get_region("sacred_lands")["center"] as Vector3)
	var kingdom_c: Vector3 = (GoldArenaConfig.get_region("golden_kingdom")["center"] as Vector3)
	var frost_c: Vector3 = (GoldArenaConfig.get_region("frostfang_mountains")["center"] as Vector3)
	var sea_c: Vector3 = (GoldArenaConfig.get_region("grand_sea")["center"] as Vector3)
	var frontier_c: Vector3 = (GoldArenaConfig.get_region("ashen_frontier")["center"] as Vector3)
	var demon_c: Vector3 = (GoldArenaConfig.get_region("demon_territory")["center"] as Vector3)
	_assert(sacred_c.x < kingdom_c.x, "Sacred Lands lie WEST of Golden Kingdom")
	_assert(frost_c.z < kingdom_c.z, "Frostfang Mountains lie NORTH of Golden Kingdom")
	_assert(sea_c.z > kingdom_c.z, "Grand Sea lies SOUTH of Golden Kingdom")
	_assert(frontier_c.x > kingdom_c.x, "Ashen Frontier lies EAST of Golden Kingdom")
	_assert(demon_c.x > frontier_c.x, "Demon Territory lies FAR EAST beyond Ashen Frontier")
	_assert(GoldArenaConfig.FRONTIER_BARRIER_X >= frontier_c.x and GoldArenaConfig.FRONTIER_BARRIER_X <= demon_c.x, "Frontier barrier X separates Ashen Frontier from Demon Territory")

	# Region lookup by world position (centers map back to their own region).
	for rid: String in expected_order:
		var c: Vector3 = GoldArenaConfig.get_region(rid)["center"] as Vector3
		_assert(GoldArenaConfig.get_region_at(c) == rid, "get_region_at(%s center) resolves %s" % [rid, rid])
	_assert(GoldArenaConfig.get_region_at(Vector3(5000.0, 0.0, 5000.0)) == "", "Out-of-world position resolves to no region")

	# Landmark names (locked geography landmarks).
	var landmark_checks: Dictionary = {
		"sacred_lands": ["GOD Temple", "Luminous Forest", "Ancient Ruins", "Celestial Waterfalls", "Guardian Grounds"],
		"golden_kingdom": ["Royal Citadel", "Royal Palace", "Council Chambers", "Royal Streets", "Markets", "NPC Settlements"],
		"frostfang_mountains": ["Frostfang Peaks", "Glacier Basin", "Frozen River", "Mountain Pass", "Snow Forest", "Ice Caves"],
		"grand_sea": ["Sapphire Ocean", "Coastal Shoreline", "Islands", "Sea Cliffs"],
		"ashen_frontier": ["Golden Gate", "Western Bastion", "Eastern Watchtower", "Ashen Battlefield", "Demon Outpost"],
		"demon_territory": ["Demon King's Gate", "Bloodstone Courtyard", "Soul Prison", "Ritual Chamber", "Royal Treasure Vault", "Final Ascent — Throne Hall"],
	}
	for rid: String in landmark_checks.keys():
		var names: Array[String] = GoldArenaConfig.get_all_landmark_names(rid)
		var all_present: bool = true
		for want: String in (landmark_checks[rid] as Array[String]):
			if not names.has(want):
				all_present = false
		_assert(all_present, "%s contains all required landmarks (%d)" % [rid, names.size()])

	var sub_biomes: Array = GoldArenaConfig.get_region("demon_territory").get("sub_biomes", []) as Array
	var sub_names: Array[String] = []
	for sb_var: Variant in sub_biomes:
		sub_names.append(str((sb_var as Dictionary).get("name", "")))
	_assert(sub_names == ["Corrupted Wilds", "Infernal Wastes", "Demon Fortress Approach"], "Demon Territory sub-biomes in progression order")

	# Progression gating.
	_assert(GoldArenaConfig.is_gated_region("demon_territory"), "Demon Territory is progression-gated")
	for rid: String in ["sacred_lands", "golden_kingdom", "frostfang_mountains", "grand_sea", "ashen_frontier"]:
		_assert(not GoldArenaConfig.is_gated_region(rid), "%s is not gated" % rid)

	# ---------------------------------------------------------------- 2. GOD Temple start point
	_assert(GoldArenaConfig.PLAYER_SPAWN != LEGACY_SPAWN, "Gold Arena spawn is NOT the shared legacy spawn")
	_assert(GoldArenaConfig.get_region_at(GoldArenaConfig.PLAYER_SPAWN) == "sacred_lands", "Gold Arena spawn lies in the Sacred Lands")
	_assert(GoldArenaConfig.START_REGION_ID == "sacred_lands" and GoldArenaConfig.START_LANDMARK_ID == "god_temple", "Gold Arena start landmark is the GOD Temple")
	var spawn_dist: float = GoldArenaConfig.PLAYER_SPAWN.distance_to(GoldArenaConfig.get_landmark_world_pos("sacred_lands", "god_temple"))
	_assert(spawn_dist > 10.0 and spawn_dist < 120.0, "Spawn sits at the GOD Temple stairs apron (%.1fm from altar)" % spawn_dist)
	_assert(_approx(GoldArenaConfig.SPAWN_YAW, -PI * 0.5, 0.001), "Spawn yaw faces east (+X) toward Golden Kingdom")

	# GOD Temple 6-step sequence (locked order).
	var seq: Array = GoldArenaConfig.GOD_TEMPLE_SEQUENCE
	var seq_ids: Array[String] = []
	for step_var: Variant in seq:
		seq_ids.append(str((step_var as Dictionary).get("id", "")))
	_assert(seq.size() == 6, "GOD Temple sequence has 6 steps")
	_assert(seq_ids == ["squad_arrival", "gate_opens", "altar_activates", "god_power", "covenant_links", "supplies_and_depart"], "GOD Temple sequence order is locked 1..6")

	# Fortress zones, bosses and Final Demon Lord.
	_assert(GoldArenaConfig.FORTRESS_ZONES.size() == 6, "Six Demon Fortress zones defined")
	var boss_names: Array[String] = []
	for b_var: Variant in GoldArenaConfig.FORTRESS_BOSSES:
		boss_names.append(str((b_var as Dictionary).get("name", "")))
	_assert(boss_names == ["Dread Marshal", "Soul Matriarch", "Abyssal Dragon"], "Three fortress bosses: Dread Marshal, Soul Matriarch, Abyssal Dragon")
	_assert(GoldArenaConfig.FORTRESS_BOSSES.size() == 3, "Fortress boss roster size is 3")
	var dl: Dictionary = GoldArenaConfig.FINAL_DEMON_LORD
	var phase_names: Array[String] = []
	for p_var: Variant in dl.get("phases", []) as Array:
		phase_names.append(str((p_var as Dictionary).get("name", "")))
	_assert(phase_names == ["The Demon King", "Wrath of the Abyss", "The Fallen Throne", "True Demon Form"], "Final Demon Lord has the 4 locked phases")
	_assert(str(dl.get("objective", "")).to_lower().contains("not last-team-standing"), "Final Demon Lord is the victory objective (not last-team-standing)")
	_assert(bool(dl.get("phase_thresholds_configurable", false)) and bool(dl.get("rewards_configurable", false)), "Demon Lord thresholds/rewards stay configurable")

	# Arena data dictionary (legacy HUD/map compatible keys, but unique Gold values).
	var gd: Dictionary = GoldArenaConfig.get_arena_data()
	_assert(gd.get("id", "") == "gold_arena" and gd.get("module", "") == "module_01_gold_arena", "Gold arena data carries its own module identity")
	_assert(gd.get("player_spawn", Vector3.ZERO) == GoldArenaConfig.PLAYER_SPAWN, "Gold arena data exposes the GOD Temple spawn")
	_assert(gd.get("rivals_enabled", true) == false and gd.get("playzone_enabled", true) == false, "Gold Arena disables legacy shrinking Playzone and rival spawns")
	_assert((gd.get("pois", []) as Array).size() >= 30, "Gold arena data exposes all landmark POIs for maps")
	for key: String in ["name", "radius", "shape", "floor_color", "trim_color", "accent_color", "spawn_points", "sky_top", "sky_horizon", "ground_color", "sun_color", "ambient_color", "ambient_energy", "fog_color", "fog_density", "glow_intensity", "sun_energy", "sun_rot_x", "sun_rot_y"]:
		_assert(gd.has(key), "Gold arena data keeps HUD/map/LightingRig key '%s'" % key)
	for rid: String in GoldArenaConfig.REGION_ORDER:
		var atm: Dictionary = GoldArenaConfig.get_region_atmosphere(rid)
		_assert(atm.has("sky_top") and atm.has("fog_color") and atm.has("sun_color"), "%s has its own biome atmosphere" % rid)

	# ---------------------------------------------------------------- 3. GOD Character config (scaffold)
	_assert(GodCharacterConfig.CHAMPION_ID == "aurelius", "GOD upgrades the existing Aurelius slot (no new champion id yet)")
	var idn: Dictionary = GodCharacterConfig.IDENTITY
	_assert(str(idn.get("gender", "")) == "Male", "GOD locked gender: Male")
	_assert(str(idn.get("armour", "")).to_lower().contains("ivory") and str(idn.get("armour", "")).to_lower().contains("gold"), "GOD locked armour: layered ivory-white + burnished gold plate")
	_assert(str(idn.get("accent", "")).to_lower().contains("sapphire"), "GOD locked accent: glowing sapphire runes")
	_assert(str(idn.get("chest", "")).to_lower().contains("sapphire") and str(idn.get("chest", "")).to_lower().contains("core"), "GOD locked sapphire chest core")
	_assert(str(idn.get("cape", "")).to_lower().contains("split"), "GOD locked split royal cape")
	_assert(GodCharacterConfig.PALETTE.has("ivory") and GodCharacterConfig.PALETTE.has("gold") and GodCharacterConfig.PALETTE.has("sapphire"), "GOD palette ivory/gold/sapphire defined")
	var primary: Dictionary = GodCharacterConfig.get_weapon("primary")
	var secondary: Dictionary = GodCharacterConfig.get_weapon("secondary")
	_assert(str(primary.get("type", "")) == "sword", "GOD primary weapon is the royal longsword")
	_assert(str(secondary.get("type", "")) == "dual_pistols", "GOD secondary weapon is dual fantasy pistols")
	_assert(str(secondary.get("projectile", "")) == "sapphire_energy", "Pistols fire sapphire energy projectiles (not ballistic sci-fi rounds)")
	_assert(GodCharacterConfig.COMBAT_PILLARS == (["attack", "defence", "team_support"] as Array[String]), "GOD pillars: Attack, Defence, Team Support (balanced)")
	for cat: String in ["locomotion", "sword", "dual_pistols", "defence", "divine_powers", "victory_support"]:
		_assert(GodCharacterConfig.ANIMATION_CATEGORIES.has(cat), "Animation category '%s' defined" % cat)
	_assert(GodCharacterConfig.get_animation_count() == 39, "GOD animation scaffold covers all 39 required states")
	_assert(GodCharacterConfig.get_animation_count() == GodCharacterConfig.get_animation_count(), "Animation count deterministic")
	var rig: Dictionary = GodCharacterConfig.RIG_SPEC
	_assert(bool(rig.get("skeleton", false)) and bool(rig.get("animation_state_machine", false)), "GOD rig spec requires skeleton + animation state machine")
	_assert(bool(rig.get("root_motion_compatible", false)) and int(rig.get("lods", 0)) >= 3, "GOD rig spec: root motion compatible + 3 LODs")
	_assert((rig.get("weapon_sockets", []) as Array).size() == 4, "GOD weapon sockets: hand, back sheath, dual hip holsters")
	var cov: Dictionary = GodCharacterConfig.COVENANT
	_assert(int(cov.get("squad_size", 0)) == 4, "Divine Covenant squad size is 4")
	var sharing: Dictionary = cov.get("sharing", {}) as Dictionary
	_assert((sharing.get("captain_to_ally", []) as Array) == ["hp", "xp"], "Captain shares HP and XP")
	_assert((sharing.get("ally_to_captain", []) as Array) == ["potions", "mana", "loot"], "Allies can send potions, mana and loot")
	_assert(GodCharacterConfig.BALANCE_STATUS == "TBD_CONFIGURABLE", "GOD balance values are configurable (never hardcoded final)")

	# ---------------------------------------------------------------- 4. Isolation of legacy content
	_assert(ArenaRegistry.get_all_ids().size() == 5, "ArenaRegistry still exposes exactly the 5 preserved arenas")
	_assert(not ArenaRegistry.get_all_ids().has("gold_arena"), "gold_arena is NOT injected into the legacy ArenaRegistry")
	_assert(ChampionRegistry.get_all_ids().size() == 5, "ChampionRegistry still exposes exactly the 5 preserved champions")
	_assert((ChampionRegistry.get_champion("aurelius").get("name", "") as String).length() > 0, "Existing Aurelius champion data intact")
	var legacy_unchanged: bool = true
	for aid: String in ArenaRegistry.get_all_ids():
		var ad: Dictionary = ArenaRegistry.get_arena(aid)
		if (ad.get("player_spawn", Vector3.ZERO) as Vector3) != LEGACY_SPAWN:
			legacy_unchanged = false
		if (ad.get("spawn_points", []) as Array).size() != 9:
			legacy_unchanged = false
		if GoldArenaConfig.is_gold_arena(aid):
			legacy_unchanged = false
	_assert(legacy_unchanged, "All 5 legacy arenas keep their original shared spawn & 9 spawn points (untouched)")
	_assert(ArenaRegistry.has_reserved_slot("hell_realm"), "Reserved 'hell_realm' slot remains reserved")

	# ---------------------------------------------------------------- 5. ArenaManager standalone wiring
	var mgr := ArenaManager.new()
	root.add_child(mgr)
	await _frames(1)
	_assert(mgr.is_arena_unlocked("gold_arena"), "ArenaManager recognizes gold_arena as unlocked via the isolated module")
	_assert(not mgr.is_arena_unlocked("hell_realm"), "Reserved hell_realm stays locked in ArenaManager")

	var dummy := Node3D.new()
	root.add_child(dummy)
	mgr.load_arena("gold_arena", dummy, true)
	await _frames(1)
	_assert(mgr.current_arena_id == "gold_arena", "ArenaManager loads gold_arena without fallback")
	_assert(mgr.get_player_spawn() == GoldArenaConfig.PLAYER_SPAWN, "ArenaManager.get_player_spawn() returns the unique GOD Temple spawn")
	_assert(mgr.active_mobs.is_empty(), "Gold Arena spawns no legacy EnemyRegistry mobs")
	_assert(mgr.active_rivals.is_empty(), "Gold Arena spawns no Rival Champions")
	var geo: Node3D = mgr.get_arena_geometry()
	_assert(bool(geo.get_meta("gold_arena_world", false)), "Gold Arena geometry built by dedicated GoldArenaWorld")
	_assert(bool(geo.get_meta("placeholder", false)), "Step 0 Gold World is explicitly marked placeholder")
	var region_nodes: int = 0
	var temple_node: Node = null
	var has_legacy_boundary: bool = false
	var has_legacy_floor: bool = false
	for child: Node in geo.get_children():
		if String(child.name).begins_with("Region_"):
			region_nodes += 1
		if child.name == "GODTemplePlaceholder":
			temple_node = child
		if child.name == "ArenaBoundary":
			has_legacy_boundary = true
		if child.name == "ArenaFloor":
			has_legacy_floor = true
	_assert(region_nodes == 6, "Gold Arena world contains 6 region slabs")
	_assert(not has_legacy_boundary and not has_legacy_floor, "Gold Arena does NOT use legacy ArenaBuilder floor/boundary template")
	_assert(temple_node != null and bool((temple_node as Node).get_meta("placeholder", false)), "GOD Temple placeholder node exists at the spawn")

	# Re-load gold_arena: old placeholder geometry is cleared (no duplication).
	var before_children: int = geo.get_child_count()
	mgr.load_arena("gold_arena", dummy, false)
	await _frames(1)
	_assert(geo.get_child_count() == before_children, "Reloading gold_arena replaces geometry cleanly (%d children)" % geo.get_child_count())

	# Legacy arena still builds through ArenaBuilder, unchanged spawn and legacy template.
	mgr.load_arena("heaven_kingdom", dummy, false)
	await _frames(1)
	_assert(mgr.current_arena_id == "heaven_kingdom", "Legacy arena heaven_kingdom still loads")
	_assert(mgr.get_player_spawn() == LEGACY_SPAWN, "Legacy heaven_kingdom keeps shared spawn")
	_assert(bool((mgr.current_arena_data.get("rivals_enabled", true) as bool)), "Legacy arena still allows rival spawns (flag defaults true)")
	_assert(bool(mgr.current_arena_data.get("playzone_enabled", true)), "Legacy arena still runs shrinking Playzone")
	var legacy_geo: Node3D = mgr.get_arena_geometry()
	var legacy_has_boundary: bool = false
	for child: Node in legacy_geo.get_children():
		if child.name == "ArenaBoundary":
			legacy_has_boundary = true
	_assert(legacy_has_boundary and not bool(legacy_geo.get_meta("gold_arena_world", false)), "Legacy arena still built by shared ArenaBuilder template")
	mgr.queue_free()
	dummy.queue_free()
	await _frames(2)

	# ---------------------------------------------------------------- 6. Main scene integration (Gold Arena entry)
	var main_scene := load("res://scenes/main/main.tscn") as PackedScene
	_assert(main_scene != null, "Main scene loads")
	var main: Node = main_scene.instantiate()
	root.add_child(main)
	await _frames(4)

	main.call("enter_arena", "aurelius", "gold_arena", false)
	await _frames(4)
	var arena_mgr: ArenaManager = main.get("arena_manager") as ArenaManager
	var fighter: PlayerFighter = main.get("fighter") as PlayerFighter
	var playzone: PlayzoneManager = main.get("playzone") as PlayzoneManager
	var hud: BattleHUD = main.get("hud") as BattleHUD
	_assert(arena_mgr.current_arena_id == "gold_arena", "Main scene enters Gold Arena")
	var fpos: Vector3 = fighter.global_position
	_assert(Vector2(fpos.x - GoldArenaConfig.PLAYER_SPAWN.x, fpos.z - GoldArenaConfig.PLAYER_SPAWN.z).length() < 2.0, "Player starts at the GOD Temple spawn (%.1f, %.1f)" % [fpos.x, fpos.z])
	_assert(fighter.visual_root != null and _approx(fighter.visual_root.rotation.y, GoldArenaConfig.SPAWN_YAW, 0.05), "Player faces east toward Golden Kingdom at Gold Arena spawn")
	_assert(playzone != null and not playzone.active, "Shrinking Playzone is disabled in Gold Arena")
	_assert(hud != null and hud.visible, "HUD remains visible (legacy HUD wiring intact in Gold Arena)")
	_assert(arena_mgr.active_mobs.is_empty() and arena_mgr.active_rivals.is_empty(), "No legacy mobs or rivals in Gold Arena")

	# Returning to a legacy arena restores Playzone, legacy spawn and legacy facing.
	main.call("enter_arena", "aurelius", "heaven_kingdom", false)
	await _frames(4)
	var lpos: Vector3 = fighter.global_position
	_assert(arena_mgr.current_arena_id == "heaven_kingdom", "Main scene returns to legacy heaven_kingdom cleanly")
	_assert(Vector2(lpos.x - LEGACY_SPAWN.x, lpos.z - LEGACY_SPAWN.z).length() < 2.0, "Legacy arena still starts at its original shared spawn")
	_assert(playzone != null and playzone.active, "Legacy arena still runs the shrinking Playzone")
	_assert(_approx(fighter.visual_root.rotation.y, PI, 0.05), "Legacy arena keeps original PI facing")
	_assert(arena_mgr.active_rivals.size() == 2, "Legacy arena still spawns its 2 rival champions")
	_assert(arena_mgr.active_mobs.size() == 9, "Legacy arena still spawns its 9 realm mobs")

	main.queue_free()
	await _frames(2)

	print("\nRESULT: %d PASSED, %d FAILED" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
