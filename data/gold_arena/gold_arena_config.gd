class_name GoldArenaConfig
extends RefCounted
## MODULE 01 — GOLD ARENA authoritative geographic configuration.
##
## Isolated from the 5 preserved arenas (ArenaRegistry.ORDER / ARENAS untouched).
## LOCKED directional layout (x = east+, z = south+; north = z-):
##   NORTH    -> Frostfang Mountains
##   WEST     -> Sacred Lands  (GOD Temple = player start / GOD Temple sequence)
##   CENTER   -> Golden Kingdom
##   SOUTH    -> Grand Sea
##   EAST     -> Ashen Frontier (war border + sapphire barrier)
##   FAR EAST -> Demon Territory (progression-gated beyond the frontier barrier)
##
## Step 0 only registers geography / landmarks / start point / gates / metadata;
## terrain detail, landmarks interiors, NPCs, enemies and bosses arrive in later passes.

const ARENA_ID := "gold_arena"
const MODULE_ID := "module_01_gold_arena"
const DISPLAY_NAME := "Gold Arena"
const NATIVE_CHAMPION_ID := "aurelius"
const NATIVE_CHAMPION_NAME := "Aurelius"
const LANDMARK_NAME := "The GOD Temple"
const THEME_DESC := "Module 01 Gold Arena — Sacred Lands, Golden Kingdom, Frostfang Mountains, Grand Sea, Ashen Frontier & separated Demon Territory"

const START_REGION_ID := "sacred_lands"
const START_LANDMARK_ID := "god_temple"
## Spawn is on the grand ivory stairs / plaza of the GOD Temple in the Sacred Lands (west).
## Deliberately NOT the shared legacy spawn (0.0, 0.35, 38.0).
const PLAYER_SPAWN := Vector3(-390.0, 0.35, 0.0)
## Face east (+X) from the temple stairs toward the Golden Kingdom / Frontier.
const SPAWN_YAW := -PI * 0.5
const WORLD_CENTER_2D := Vector2(250.0, 5.0)
## Legacy modes deliberately disabled for Gold Arena (configurable; future passes may revisit):
## no battle-royale shrinking Playzone and no Rival Champion spawns while it is a PvE campaign world.
const PLAYED_MODE_FLAGS := {
	"rivals_enabled": false,
	"playzone_enabled": false,
}

## East-west barrier that separates Ashen Frontier from Demon Territory until the progression gate opens.
const FRONTIER_BARRIER_X := 530.0
const WORLD_MIN := Vector2(-530.0, -370.0)
const WORLD_MAX := Vector2(1030.0, 380.0)

## Six regions (non-overlapping tile layout). Directions are LOCKED.
const REGION_ORDER: Array[String] = [
	"sacred_lands",
	"golden_kingdom",
	"frostfang_mountains",
	"grand_sea",
	"ashen_frontier",
	"demon_territory",
]

const DIRECTIONS: Dictionary = {
	"sacred_lands": "west",
	"golden_kingdom": "center",
	"frostfang_mountains": "north",
	"grand_sea": "south",
	"ashen_frontier": "east",
	"demon_territory": "far_east",
}

const REGIONS: Dictionary = {
	"sacred_lands": {
		"id": "sacred_lands",
		"name": "Sacred Lands",
		"direction": "west",
		"center": Vector3(-330.0, 0.0, 0.0),
		"size": Vector2(400.0, 300.0),
		"biome": "lush_sacred_forest",
		"locked": false,
		"material_preset": "temple_stone",
		"base_color": Color(0.16, 0.34, 0.20, 1.0),
		"accent_color": Color(0.10, 0.42, 0.27, 1.0),
		"emissive_color": Color(0.24, 0.80, 1.0, 1.0),
		"emissive_energy": 0.35,
		"roughness_base": 0.82,
		"metallic": 0.02,
		"landmark_preset": "royal_gold",
		"landmarks": [
			{"id": "god_temple", "name": "GOD Temple", "pos": Vector2(-455.0, 0.0)},
			{"id": "luminous_forest", "name": "Luminous Forest", "pos": Vector2(-330.0, -85.0)},
			{"id": "ancient_ruins", "name": "Ancient Ruins", "pos": Vector2(-240.0, 70.0)},
			{"id": "celestial_waterfalls", "name": "Celestial Waterfalls", "pos": Vector2(-300.0, 95.0)},
			{"id": "guardian_grounds", "name": "Guardian Grounds", "pos": Vector2(-220.0, -70.0)},
		],
		"atmosphere": {
			"sky_top": Color(0.10, 0.28, 0.78, 1.0),
			"sky_horizon": Color(0.94, 0.86, 0.72, 1.0),
			"ground_color": Color(0.30, 0.52, 0.36, 1.0),
			"sun_color": Color(1.0, 0.90, 0.68, 1.0),
			"ambient_color": Color(0.62, 0.74, 0.92, 1.0),
			"ambient_energy": 0.36,
			"fog_color": Color(0.78, 0.86, 0.90, 1.0),
			"fog_density": 0.0009,
			"accent_color": Color(0.24, 0.80, 1.0, 1.0),
			"glow_intensity": 0.55,
			"sun_energy": 0.82,
			"sun_rot_x": -32.0,
			"sun_rot_y": -36.0,
		},
	},
	"golden_kingdom": {
		"id": "golden_kingdom",
		"name": "Golden Kingdom",
		"direction": "center",
		"center": Vector3(0.0, 0.0, 0.0),
		"size": Vector2(260.0, 300.0),
		"biome": "royal_capital",
		"locked": false,
		"material_preset": "temple_stone",
		"base_color": Color(0.68, 0.57, 0.38, 1.0),
		"accent_color": Color(0.44, 0.36, 0.22, 1.0),
		"emissive_color": Color(0.83, 0.64, 0.27, 1.0),
		"emissive_energy": 0.15,
		"roughness_base": 0.78,
		"metallic": 0.05,
		"landmark_preset": "royal_gold",
		"landmarks": [
			{"id": "royal_citadel", "name": "Royal Citadel", "pos": Vector2(0.0, -60.0)},
			{"id": "royal_palace", "name": "Royal Palace", "pos": Vector2(0.0, -112.0)},
			{"id": "council_chambers", "name": "Council Chambers", "pos": Vector2(70.0, -40.0)},
			{"id": "royal_streets", "name": "Royal Streets", "pos": Vector2(0.0, 20.0)},
			{"id": "markets", "name": "Markets", "pos": Vector2(75.0, 55.0)},
			{"id": "npc_settlements", "name": "NPC Settlements", "pos": Vector2(-75.0, 65.0)},
		],
		"atmosphere": {
			"sky_top": Color(0.16, 0.34, 0.80, 1.0),
			"sky_horizon": Color(0.98, 0.86, 0.62, 1.0),
			"ground_color": Color(0.62, 0.52, 0.34, 1.0),
			"sun_color": Color(1.0, 0.84, 0.56, 1.0),
			"ambient_color": Color(0.70, 0.72, 0.82, 1.0),
			"ambient_energy": 0.40,
			"fog_color": Color(0.92, 0.84, 0.70, 1.0),
			"fog_density": 0.0007,
			"accent_color": Color(0.83, 0.64, 0.27, 1.0),
			"glow_intensity": 0.55,
			"sun_energy": 0.90,
			"sun_rot_x": -40.0,
			"sun_rot_y": -28.0,
		},
	},
	"frostfang_mountains": {
		"id": "frostfang_mountains",
		"name": "Frostfang Mountains",
		"direction": "north",
		"center": Vector3(0.0, 0.0, -260.0),
		"size": Vector2(760.0, 220.0),
		"biome": "snow_peaks",
		"locked": false,
		"material_preset": "temple_stone",
		"base_color": Color(0.72, 0.82, 0.90, 1.0),
		"accent_color": Color(0.52, 0.66, 0.80, 1.0),
		"emissive_color": Color(0.30, 0.62, 0.95, 1.0),
		"emissive_energy": 0.0,
		"roughness_base": 0.72,
		"metallic": 0.03,
		"landmark_preset": "royal_ivory",
		"landmarks": [
			{"id": "frostfang_peaks", "name": "Frostfang Peaks", "pos": Vector2(0.0, -315.0)},
			{"id": "glacier_basin", "name": "Glacier Basin", "pos": Vector2(-210.0, -280.0)},
			{"id": "frozen_river", "name": "Frozen River", "pos": Vector2(110.0, -245.0)},
			{"id": "mountain_pass", "name": "Mountain Pass", "pos": Vector2(0.0, -178.0)},
			{"id": "snow_forest", "name": "Snow Forest", "pos": Vector2(-140.0, -205.0)},
			{"id": "ice_caves", "name": "Ice Caves", "pos": Vector2(240.0, -305.0)},
		],
		"atmosphere": {
			"sky_top": Color(0.34, 0.52, 0.78, 1.0),
			"sky_horizon": Color(0.82, 0.90, 0.98, 1.0),
			"ground_color": Color(0.70, 0.80, 0.90, 1.0),
			"sun_color": Color(0.82, 0.90, 1.0, 1.0),
			"ambient_color": Color(0.68, 0.80, 0.96, 1.0),
			"ambient_energy": 0.38,
			"fog_color": Color(0.78, 0.88, 0.98, 1.0),
			"fog_density": 0.0018,
			"accent_color": Color(0.56, 0.82, 1.0, 1.0),
			"glow_intensity": 0.50,
			"sun_energy": 0.78,
			"sun_rot_x": -24.0,
			"sun_rot_y": -18.0,
		},
	},
	"grand_sea": {
		"id": "grand_sea",
		"name": "Grand Sea",
		"direction": "south",
		"center": Vector3(0.0, 0.0, 265.0),
		"size": Vector2(760.0, 230.0),
		"biome": "sapphire_ocean",
		"locked": false,
		"material_preset": "temple_stone",
		"base_color": Color(0.05, 0.24, 0.42, 1.0),
		"accent_color": Color(0.10, 0.40, 0.62, 1.0),
		"emissive_color": Color(0.15, 0.52, 0.85, 1.0),
		"emissive_energy": 0.25,
		"roughness_base": 0.22,
		"metallic": 0.10,
		"landmark_preset": "divine_sapphire",
		"landmarks": [
			{"id": "sapphire_ocean", "name": "Sapphire Ocean", "pos": Vector2(0.0, 300.0)},
			{"id": "coastal_shore", "name": "Coastal Shoreline", "pos": Vector2(0.0, 172.0)},
			{"id": "islands", "name": "Islands", "pos": Vector2(-250.0, 285.0)},
			{"id": "sea_cliffs", "name": "Sea Cliffs", "pos": Vector2(220.0, 285.0)},
		],
		"atmosphere": {
			"sky_top": Color(0.08, 0.30, 0.78, 1.0),
			"sky_horizon": Color(0.62, 0.86, 0.98, 1.0),
			"ground_color": Color(0.06, 0.26, 0.44, 1.0),
			"sun_color": Color(0.92, 0.96, 1.0, 1.0),
			"ambient_color": Color(0.52, 0.74, 0.96, 1.0),
			"ambient_energy": 0.42,
			"fog_color": Color(0.66, 0.84, 0.96, 1.0),
			"fog_density": 0.0012,
			"accent_color": Color(0.20, 0.62, 1.0, 1.0),
			"glow_intensity": 0.55,
			"sun_energy": 0.92,
			"sun_rot_x": -46.0,
			"sun_rot_y": 24.0,
		},
	},
	"ashen_frontier": {
		"id": "ashen_frontier",
		"name": "Ashen Frontier",
		"direction": "east",
		"center": Vector3(330.0, 0.0, 0.0),
		"size": Vector2(400.0, 300.0),
		"biome": "war_torn_border",
		"locked": false,
		"material_preset": "temple_stone",
		"base_color": Color(0.36, 0.30, 0.24, 1.0),
		"accent_color": Color(0.20, 0.16, 0.12, 1.0),
		"emissive_color": Color(0.24, 0.70, 1.0, 1.0),
		"emissive_energy": 0.35,
		"roughness_base": 0.86,
		"metallic": 0.02,
		"landmark_preset": "royal_gold",
		"landmarks": [
			{"id": "golden_gate", "name": "Golden Gate", "pos": Vector2(160.0, 0.0)},
			{"id": "western_bastion", "name": "Western Bastion", "pos": Vector2(215.0, -70.0)},
			{"id": "eastern_watchtower", "name": "Eastern Watchtower", "pos": Vector2(410.0, 70.0)},
			{"id": "ashen_battlefield", "name": "Ashen Battlefield", "pos": Vector2(330.0, 0.0)},
			{"id": "demon_outpost", "name": "Demon Outpost", "pos": Vector2(470.0, -60.0)},
			{"id": "collapsed_aqueduct", "name": "Collapsed Aqueduct", "pos": Vector2(290.0, 100.0)},
		],
		"atmosphere": {
			"sky_top": Color(0.34, 0.24, 0.20, 1.0),
			"sky_horizon": Color(0.72, 0.58, 0.42, 1.0),
			"ground_color": Color(0.32, 0.27, 0.22, 1.0),
			"sun_color": Color(0.96, 0.72, 0.48, 1.0),
			"ambient_color": Color(0.62, 0.54, 0.48, 1.0),
			"ambient_energy": 0.32,
			"fog_color": Color(0.62, 0.50, 0.42, 1.0),
			"fog_density": 0.0022,
			"accent_color": Color(0.24, 0.70, 1.0, 1.0),
			"glow_intensity": 0.55,
			"sun_energy": 0.74,
			"sun_rot_x": -28.0,
			"sun_rot_y": 42.0,
		},
	},
	"demon_territory": {
		"id": "demon_territory",
		"name": "Demon Territory",
		"direction": "far_east",
		"center": Vector3(780.0, 0.0, 0.0),
		"size": Vector2(500.0, 300.0),
		"biome": "corrupted_obsidian",
		"locked": true,
		"gate_after_region": "ashen_frontier",
		"material_preset": "obsidian_molten",
		"base_color": Color(0.071, 0.078, 0.110, 1.0),
		"accent_color": Color(0.48, 0.10, 0.07, 1.0),
		"emissive_color": Color(0.863, 0.149, 0.149, 1.0),
		"emissive_energy": 2.2,
		"roughness_base": 0.60,
		"metallic": 0.35,
		"landmark_preset": "obsidian_molten",
		"sub_biomes": [
			{"id": "corrupted_wilds", "name": "Corrupted Wilds", "center": Vector3(605.0, 0.0, 0.0), "size": Vector2(150.0, 300.0)},
			{"id": "infernal_wastes", "name": "Infernal Wastes", "center": Vector3(747.5, 0.0, 0.0), "size": Vector2(135.0, 300.0)},
			{"id": "demon_fortress_approach", "name": "Demon Fortress Approach", "center": Vector3(922.5, 0.0, 0.0), "size": Vector2(215.0, 300.0)},
		],
		"landmarks": [
			{"id": "demon_kings_gate", "name": "Demon King's Gate", "pos": Vector2(565.0, 0.0)},
			{"id": "bloodstone_courtyard", "name": "Bloodstone Courtyard", "pos": Vector2(650.0, 0.0)},
			{"id": "soul_prison", "name": "Soul Prison", "pos": Vector2(760.0, -75.0)},
			{"id": "ritual_chamber", "name": "Ritual Chamber", "pos": Vector2(840.0, 65.0)},
			{"id": "royal_treasure_vault", "name": "Royal Treasure Vault", "pos": Vector2(700.0, 95.0)},
			{"id": "final_ascent_throne_hall", "name": "Final Ascent — Throne Hall", "pos": Vector2(960.0, 0.0)},
		],
		"atmosphere": {
			"sky_top": Color(0.10, 0.06, 0.10, 1.0),
			"sky_horizon": Color(0.42, 0.10, 0.08, 1.0),
			"ground_color": Color(0.12, 0.08, 0.10, 1.0),
			"sun_color": Color(1.0, 0.48, 0.34, 1.0),
			"ambient_color": Color(0.50, 0.24, 0.26, 1.0),
			"ambient_energy": 0.26,
			"fog_color": Color(0.34, 0.10, 0.10, 1.0),
			"fog_density": 0.0032,
			"accent_color": Color(0.863, 0.149, 0.149, 1.0),
			"glow_intensity": 0.55,
			"sun_energy": 0.66,
			"sun_rot_x": -20.0,
			"sun_rot_y": 60.0,
		},
	},
}

## Established six-step GOD Temple sequence (LOCKED order).
const GOD_TEMPLE_SEQUENCE: Array[Dictionary] = [
	{"step": 1, "id": "squad_arrival", "title": "Four Players Arrive", "desc": "The cooperative squad converges at the grand ivory stairs of the GOD Temple."},
	{"step": 2, "id": "gate_opens", "title": "Ancient Gate Opens", "desc": "Four-player presence unseals the runic temple doors with resonant sapphire chimes."},
	{"step": 3, "id": "altar_activates", "title": "Divine Altar Activates", "desc": "The central sapphire altar ignites, illuminating the sanctuary."},
	{"step": 4, "id": "god_power", "title": "GOD Power & Captain", "desc": "One squad member receives GOD power and Captain status."},
	{"step": 5, "id": "covenant_links", "title": "Divine Covenant Links Squad", "desc": "Golden-sapphire tethers connect all four players."},
	{"step": 6, "id": "supplies_and_depart", "title": "Supplies & Departure", "desc": "Squad collects supplies and travels toward the Golden Kingdom and Frontier."},
]

const FORTRESS_ZONES: Array[String] = [
	"demon_kings_gate",
	"bloodstone_courtyard",
	"soul_prison",
	"ritual_chamber",
	"royal_treasure_vault",
	"final_ascent_throne_hall",
]

const FORTRESS_BOSSES: Array[Dictionary] = [
	{"id": "dread_marshal", "name": "Dread Marshal", "zone": "bloodstone_courtyard"},
	{"id": "soul_matriarch", "name": "Soul Matriarch", "zone": "soul_prison"},
	{"id": "abyssal_dragon", "name": "Abyssal Dragon", "zone": "ritual_chamber"},
]

## Primary victory objective is LOCKED; phase thresholds/rewards remain configurable (TBD).
const FINAL_DEMON_LORD: Dictionary = {
	"id": "final_demon_lord",
	"name": "Final Demon Lord",
	"objective": "Defeat the Final Demon Lord — not last-team-standing elimination",
	"phase_thresholds_configurable": true,
	"rewards_configurable": true,
	"phases": [
		{"phase": 1, "id": "demon_king", "name": "The Demon King", "desc": "Regal greatsword duels and sweeping crimson attack waves."},
		{"phase": 2, "id": "wrath_of_the_abyss", "name": "Wrath of the Abyss", "desc": "Volcanic fissures erupt and summoned fortress elites join the fight."},
		{"phase": 3, "id": "fallen_throne", "name": "The Fallen Throne", "desc": "Shifting platforms and heavy AoE curses."},
		{"phase": 4, "id": "true_demon_form", "name": "True Demon Form", "desc": "Abyssal transformation and final Divine Covenant synchronization."},
	],
}

static var _arena_data_cache: Dictionary = {}


static func is_gold_arena(arena_id: String) -> bool:
	return arena_id == ARENA_ID


static func get_region(region_id: String) -> Dictionary:
	return REGIONS.get(region_id, {}) as Dictionary


static func get_region_at(world_pos: Vector3) -> String:
	for rid: String in REGION_ORDER:
		var region: Dictionary = REGIONS[rid] as Dictionary
		var center: Vector3 = region["center"] as Vector3
		var size: Vector2 = region["size"] as Vector2
		if absf(world_pos.x - center.x) <= size.x * 0.5 and absf(world_pos.z - center.z) <= size.y * 0.5:
			return rid
	return ""


static func is_gated_region(region_id: String) -> bool:
	return bool(get_region(region_id).get("locked", false))


static func get_landmark(region_id: String, landmark_id: String) -> Dictionary:
	var region: Dictionary = get_region(region_id)
	for lm_var: Variant in region.get("landmarks", []) as Array:
		var lm := lm_var as Dictionary
		if (lm.get("id", "") as String) == landmark_id:
			return lm
	return {}


static func get_landmark_world_pos(region_id: String, landmark_id: String) -> Vector3:
	var lm: Dictionary = get_landmark(region_id, landmark_id)
	if lm.is_empty():
		return Vector3.ZERO
	var p: Vector2 = lm["pos"] as Vector2
	return Vector3(p.x, 0.0, p.y)


static func get_region_atmosphere(region_id: String) -> Dictionary:
	var region: Dictionary = get_region(region_id)
	if region.is_empty():
		return (REGIONS[START_REGION_ID] as Dictionary)["atmosphere"] as Dictionary
	return region.get("atmosphere", {}) as Dictionary


static func get_start_atmosphere() -> Dictionary:
	return get_region_atmosphere(START_REGION_ID)


static func get_all_landmark_names(region_id: String) -> Array[String]:
	var out: Array[String] = []
	for lm_var: Variant in get_region(region_id).get("landmarks", []) as Array:
		out.append(str((lm_var as Dictionary).get("name", "")))
	return out


## Read-only arena data dictionary compatible with ArenaManager / LightingRig / tactical map.
static func get_arena_data() -> Dictionary:
	if not _arena_data_cache.is_empty():
		return _arena_data_cache
	var atm: Dictionary = get_start_atmosphere()
	var pois: Array = []
	for rid: String in REGION_ORDER:
		var region: Dictionary = REGIONS[rid] as Dictionary
		var accent: Color = (region["accent_color"] as Color).lightened(0.25)
		for lm_var: Variant in region.get("landmarks", []) as Array:
			var lm := lm_var as Dictionary
			pois.append({
				"name": (lm["name"] as String).to_upper(),
				"pos": lm["pos"] as Vector2,
				"radius": 10.0,
				"color": accent,
			})
	_arena_data_cache = {
		"id": ARENA_ID,
		"name": DISPLAY_NAME,
		"native_champion_id": NATIVE_CHAMPION_ID,
		"native_champion_name": NATIVE_CHAMPION_NAME,
		"landmark_name": LANDMARK_NAME,
		"theme_desc": THEME_DESC,
		"module": MODULE_ID,
		"shape": "square",
		"radius": 560.0,
		"player_spawn": PLAYER_SPAWN,
		"spawn_yaw": SPAWN_YAW,
		"player_spawn_region": START_REGION_ID,
		"player_spawn_landmark": START_LANDMARK_ID,
		"start_region": START_REGION_ID,
		"use_legacy_spawns": false,
		"rivals_enabled": PLAYED_MODE_FLAGS["rivals_enabled"],
		"playzone_enabled": PLAYED_MODE_FLAGS["playzone_enabled"],
		"world_min": WORLD_MIN,
		"world_max": WORLD_MAX,
		"world_center": WORLD_CENTER_2D,
		"spawn_points": [],
		"regions": REGIONS,
		"region_order": REGION_ORDER,
		"gated_regions": ["demon_territory"],
		"god_temple_sequence": GOD_TEMPLE_SEQUENCE,
		"fortress_zones": FORTRESS_ZONES,
		"fortress_bosses": FORTRESS_BOSSES,
		"final_demon_lord": FINAL_DEMON_LORD,
		"pois": pois,
		# Palette compatibility for legacy HUD / maps.
		"floor_color": Color(0.62, 0.58, 0.51, 1.0),
		"floor_shadow": Color(0.30, 0.27, 0.23, 1.0),
		"trim_color": Color(0.831, 0.643, 0.275, 1.0),
		"accent_color": Color(0.231, 0.510, 0.965, 1.0),
		# LightingRig biome keys (start region defaults; per-region overrides in REGIONS[..].atmosphere).
		"sky_top": atm["sky_top"],
		"sky_horizon": atm["sky_horizon"],
		"ground_color": atm["ground_color"],
		"sun_color": atm["sun_color"],
		"ambient_color": atm["ambient_color"],
		"ambient_energy": atm["ambient_energy"],
		"fog_color": atm["fog_color"],
		"fog_density": atm["fog_density"],
		"glow_intensity": atm["glow_intensity"],
		"exposure": 0.45, # White temple stone washes out at the default exposure.
		"sun_energy": atm["sun_energy"],
		"sun_rot_x": atm["sun_rot_x"],
		"sun_rot_y": atm["sun_rot_y"],
	}
	return _arena_data_cache
