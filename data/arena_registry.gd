class_name ArenaRegistry
extends RefCounted
## Modular data registry for all 5 Dimensional Arenas + reserved Sprint 4 hell_realm slot.

const ORDER: Array[String] = [
	"heaven_kingdom",
	"dark_haunted_world",
	"shadow_guild",
	"military_forest",
	"ancient_temple",
]

const ARENAS: Dictionary = {
	"heaven_kingdom": {
		"id": "heaven_kingdom",
		"name": "Heaven Kingdom",
		"native_champion_id": "aurelius",
		"native_champion_name": "Aurelius",
		"theme_desc": "Floating marble & gold platform, glowing rune rings & crystal pillars",
		"shape": "circle",
		"radius": 27.0,
		"floor_color": Color(0.56, 0.56, 0.62),
		"floor_shadow": Color(0.34, 0.38, 0.56),
		"trim_color": Color(0.92, 0.72, 0.24),
		"accent_color": Color(0.26, 0.86, 1.0),
		"sky_top": Color(0.22, 0.42, 0.84),
		"sky_horizon": Color(0.86, 0.80, 0.78),
		"ground_color": Color(0.46, 0.62, 0.86),
		"ambient_color": Color(0.66, 0.72, 0.92),
		"ambient_energy": 0.28,
		"sun_color": Color(1.0, 0.94, 0.80),
		"sun_energy": 0.86,
		"fog_color": Color(0.80, 0.82, 0.94),
		"fog_density": 0.0045,
		"mob_name": "SERAPH CONSTRUCT",
		"mob_armor": Color(0.54, 0.52, 0.50),
		"mob_trim": Color(0.92, 0.72, 0.24),
		"mob_core": Color(0.28, 0.88, 1.0),
		"spawn_points": [Vector3(-10.0, 0.3, -11.0), Vector3(0.0, 0.3, -14.5), Vector3(10.0, 0.3, -11.0)],
	},
	"dark_haunted_world": {
		"id": "dark_haunted_world",
		"name": "Dark Haunted World",
		"native_champion_id": "vesper",
		"native_champion_name": "Vesper",
		"theme_desc": "Foggy stone graveyard, dead trees & spectral gravestones",
		"shape": "circle",
		"radius": 27.0,
		"floor_color": Color(0.22, 0.23, 0.28),
		"floor_shadow": Color(0.12, 0.12, 0.20),
		"trim_color": Color(0.46, 0.32, 0.64),
		"accent_color": Color(0.28, 0.92, 0.82),
		"sky_top": Color(0.10, 0.08, 0.22),
		"sky_horizon": Color(0.28, 0.26, 0.44),
		"ground_color": Color(0.10, 0.14, 0.20),
		"ambient_color": Color(0.46, 0.42, 0.68),
		"ambient_energy": 0.38,
		"sun_color": Color(0.72, 0.82, 1.0),
		"sun_energy": 0.68,
		"fog_color": Color(0.24, 0.20, 0.38),
		"fog_density": 0.014,
		"mob_name": "PHANTOM SENTINEL",
		"mob_armor": Color(0.18, 0.16, 0.28),
		"mob_trim": Color(0.56, 0.30, 0.78),
		"mob_core": Color(0.26, 0.96, 0.82),
		"spawn_points": [Vector3(-10.5, 0.3, -10.5), Vector3(0.0, 0.3, -15.0), Vector3(10.5, 0.3, -10.5)],
	},
	"shadow_guild": {
		"id": "shadow_guild",
		"name": "Shadow Guild",
		"native_champion_id": "kurogane",
		"native_champion_name": "Kurogane",
		"theme_desc": "Moonlit slate rooftop courtyard, ninja pillars & crimson lanterns",
		"shape": "square",
		"radius": 26.0,
		"floor_color": Color(0.19, 0.22, 0.30),
		"floor_shadow": Color(0.10, 0.11, 0.19),
		"trim_color": Color(0.72, 0.16, 0.22),
		"accent_color": Color(0.96, 0.28, 0.30),
		"sky_top": Color(0.06, 0.08, 0.22),
		"sky_horizon": Color(0.18, 0.20, 0.40),
		"ground_color": Color(0.06, 0.08, 0.16),
		"ambient_color": Color(0.42, 0.50, 0.78),
		"ambient_energy": 0.38,
		"sun_color": Color(0.78, 0.86, 1.0),
		"sun_energy": 0.76,
		"fog_color": Color(0.12, 0.14, 0.30),
		"fog_density": 0.008,
		"mob_name": "SHADOW ENFORCER",
		"mob_armor": Color(0.12, 0.12, 0.18),
		"mob_trim": Color(0.76, 0.16, 0.22),
		"mob_core": Color(1.0, 0.24, 0.30),
		"spawn_points": [Vector3(-10.0, 0.3, -11.5), Vector3(0.0, 0.3, -14.0), Vector3(10.0, 0.3, -11.5)],
	},
	"military_forest": {
		"id": "military_forest",
		"name": "Military Forest",
		"native_champion_id": "vance",
		"native_champion_name": "Vance",
		"theme_desc": "Tactical clearing, sandbag bunkers, pine trees & cover crates",
		"shape": "square",
		"radius": 27.0,
		"floor_color": Color(0.30, 0.42, 0.26),
		"floor_shadow": Color(0.18, 0.26, 0.20),
		"trim_color": Color(0.56, 0.50, 0.34),
		"accent_color": Color(0.96, 0.68, 0.20),
		"sky_top": Color(0.32, 0.42, 0.52),
		"sky_horizon": Color(0.68, 0.74, 0.76),
		"ground_color": Color(0.24, 0.32, 0.22),
		"ambient_color": Color(0.62, 0.68, 0.68),
		"ambient_energy": 0.34,
		"sun_color": Color(0.96, 0.94, 0.86),
		"sun_energy": 0.84,
		"fog_color": Color(0.62, 0.68, 0.66),
		"fog_density": 0.0068,
		"mob_name": "ROGUE DRONE-UNIT",
		"mob_armor": Color(0.24, 0.28, 0.22),
		"mob_trim": Color(0.54, 0.46, 0.28),
		"mob_core": Color(1.0, 0.62, 0.14),
		"spawn_points": [Vector3(-11.0, 0.3, -12.0), Vector3(0.0, 0.3, -15.0), Vector3(11.0, 0.3, -12.0)],
	},
	"ancient_temple": {
		"id": "ancient_temple",
		"name": "Ancient Temple",
		"native_champion_id": "renji",
		"native_champion_name": "Renji",
		"theme_desc": "Warm dusk stone courtyard, pagoda pillars & jade/amber braziers",
		"shape": "square",
		"radius": 27.0,
		"floor_color": Color(0.58, 0.48, 0.38),
		"floor_shadow": Color(0.34, 0.28, 0.38),
		"trim_color": Color(0.18, 0.68, 0.46),
		"accent_color": Color(1.0, 0.64, 0.22),
		"sky_top": Color(0.28, 0.24, 0.56),
		"sky_horizon": Color(0.96, 0.62, 0.40),
		"ground_color": Color(0.36, 0.26, 0.30),
		"ambient_color": Color(0.84, 0.62, 0.56),
		"ambient_energy": 0.32,
		"sun_color": Color(1.0, 0.78, 0.54),
		"sun_energy": 0.92,
		"fog_color": Color(0.88, 0.58, 0.44),
		"fog_density": 0.0062,
		"mob_name": "TEMPLE GUARDIAN",
		"mob_armor": Color(0.26, 0.24, 0.26),
		"mob_trim": Color(0.18, 0.68, 0.46),
		"mob_core": Color(1.0, 0.66, 0.18),
		"spawn_points": [Vector3(-10.0, 0.3, -11.5), Vector3(0.0, 0.3, -14.5), Vector3(10.0, 0.3, -11.5)],
	},
}

# Reserved 6th sub-dimension slot for Sprint 4 (Hell Realm & Demon Lord in Sprint 5).
const RESERVED_ARENAS: Dictionary = {
	"hell_realm": {
		"id": "hell_realm",
		"name": "Hell Realm",
		"enabled": false,
		"target_sprint": 4,
		"boss_id": "demon_lord",
		"theme_desc": "Reserved sub-dimension for Sprint 4 & Demon Lord encounter (Sprint 5).",
	},
}


static func get_all_ids() -> Array[String]:
	return ORDER.duplicate()


static func get_arena(arena_id: String) -> Dictionary:
	if ARENAS.has(arena_id):
		return ARENAS[arena_id] as Dictionary
	return ARENAS["heaven_kingdom"] as Dictionary


static func has_reserved_slot(arena_id: String) -> bool:
	return RESERVED_ARENAS.has(arena_id)


static func get_reserved_arena(arena_id: String) -> Dictionary:
	if RESERVED_ARENAS.has(arena_id):
		return RESERVED_ARENAS[arena_id] as Dictionary
	return {}
