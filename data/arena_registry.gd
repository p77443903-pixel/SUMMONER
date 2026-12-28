class_name ArenaRegistry
extends RefCounted
## Modular data registry for all 5 handcrafted "Anime x BGMI" ~65x65 Dimensional Arenas
## plus the reserved Sprint 4 hell_realm slot.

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
		"theme_desc": "Multi-tiered Sunfire Altar sanctuary, floating crystal monoliths & drifting sky-islands",
		"shape": "circle",
		"radius": 32.5,
		"floor_color": Color(0.48, 0.50, 0.58),
		"floor_shadow": Color(0.30, 0.36, 0.56),
		"trim_color": Color(0.92, 0.70, 0.20),
		"accent_color": Color(0.20, 0.84, 1.0),
		"playzone_color": Color(0.24, 0.88, 1.0),
		"sky_top": Color(0.18, 0.38, 0.82),
		"sky_horizon": Color(0.92, 0.82, 0.74),
		"ground_color": Color(0.42, 0.58, 0.84),
		"ambient_color": Color(0.64, 0.70, 0.90),
		"ambient_energy": 0.24,
		"sun_color": Color(1.0, 0.90, 0.72),
		"sun_energy": 0.74,
		"sun_rot_x": -34.0,
		"sun_rot_y": -38.0,
		"fog_color": Color(0.84, 0.84, 0.96),
		"fog_density": 0.0038,
		"mob_name": "SERAPH CONSTRUCT",
		"mob_armor": Color(0.50, 0.48, 0.48),
		"mob_trim": Color(0.92, 0.70, 0.20),
		"mob_core": Color(0.24, 0.86, 1.0),
		"player_spawn": Vector3(0.0, 0.35, 19.5),
		"spawn_points": [Vector3(-13.0, 0.35, -13.0), Vector3(0.0, 0.35, -19.5), Vector3(13.0, 0.35, -13.0)],
	},
	"dark_haunted_world": {
		"id": "dark_haunted_world",
		"name": "Dark Haunted World",
		"native_champion_id": "vesper",
		"native_champion_name": "Vesper",
		"theme_desc": "Cursed gothic graveyard, central well, crypt cover & raised ruined chapel",
		"shape": "circle",
		"radius": 32.5,
		"floor_color": Color(0.21, 0.22, 0.29),
		"floor_shadow": Color(0.11, 0.11, 0.21),
		"trim_color": Color(0.52, 0.32, 0.74),
		"accent_color": Color(0.26, 0.92, 0.86),
		"playzone_color": Color(0.56, 0.28, 0.96),
		"sky_top": Color(0.06, 0.07, 0.18),
		"sky_horizon": Color(0.20, 0.28, 0.42),
		"ground_color": Color(0.08, 0.12, 0.18),
		"ambient_color": Color(0.46, 0.42, 0.72),
		"ambient_energy": 0.40,
		"sun_color": Color(0.72, 0.84, 1.0),
		"sun_energy": 0.72,
		"sun_rot_x": -22.0,
		"sun_rot_y": 32.0,
		"fog_color": Color(0.20, 0.18, 0.36),
		"fog_density": 0.011,
		"mob_name": "PHANTOM SENTINEL",
		"mob_armor": Color(0.18, 0.16, 0.28),
		"mob_trim": Color(0.56, 0.30, 0.78),
		"mob_core": Color(0.26, 0.96, 0.86),
		"player_spawn": Vector3(0.0, 0.35, 19.5),
		"spawn_points": [Vector3(-12.5, 0.35, -13.0), Vector3(0.0, 0.35, -20.5), Vector3(12.5, 0.35, -13.0)],
	},
	"shadow_guild": {
		"id": "shadow_guild",
		"name": "Shadow Guild",
		"native_champion_id": "kurogane",
		"native_champion_name": "Kurogane",
		"theme_desc": "Moonlit shinobi keep, red Torii gate, pagoda roof ledges & chochin lanterns",
		"shape": "square",
		"radius": 32.5,
		"floor_color": Color(0.18, 0.21, 0.30),
		"floor_shadow": Color(0.09, 0.10, 0.19),
		"trim_color": Color(0.78, 0.16, 0.20),
		"accent_color": Color(1.0, 0.36, 0.24),
		"playzone_color": Color(1.0, 0.22, 0.28),
		"sky_top": Color(0.04, 0.06, 0.18),
		"sky_horizon": Color(0.16, 0.22, 0.42),
		"ground_color": Color(0.05, 0.07, 0.14),
		"ambient_color": Color(0.44, 0.52, 0.80),
		"ambient_energy": 0.42,
		"sun_color": Color(0.80, 0.88, 1.0),
		"sun_energy": 0.78,
		"sun_rot_x": -26.0,
		"sun_rot_y": -18.0,
		"fog_color": Color(0.12, 0.15, 0.32),
		"fog_density": 0.0068,
		"mob_name": "SHADOW ENFORCER",
		"mob_armor": Color(0.12, 0.12, 0.18),
		"mob_trim": Color(0.78, 0.16, 0.22),
		"mob_core": Color(1.0, 0.26, 0.30),
		"player_spawn": Vector3(0.0, 0.35, 20.5),
		"spawn_points": [Vector3(-12.5, 0.35, -14.0), Vector3(0.0, 0.35, -19.5), Vector3(12.5, 0.35, -14.0)],
	},
	"military_forest": {
		"id": "military_forest",
		"name": "Military Forest",
		"native_champion_id": "vance",
		"native_champion_name": "Vance",
		"theme_desc": "BGMI tactical forest compound, command bunker, wrecked APC & crater smoke",
		"shape": "square",
		"radius": 32.5,
		"floor_color": Color(0.32, 0.43, 0.26),
		"floor_shadow": Color(0.18, 0.27, 0.20),
		"trim_color": Color(0.60, 0.52, 0.34),
		"accent_color": Color(0.98, 0.70, 0.20),
		"playzone_color": Color(0.28, 0.74, 1.0),
		"sky_top": Color(0.30, 0.48, 0.68),
		"sky_horizon": Color(0.84, 0.78, 0.66),
		"ground_color": Color(0.24, 0.32, 0.22),
		"ambient_color": Color(0.68, 0.70, 0.64),
		"ambient_energy": 0.36,
		"sun_color": Color(1.0, 0.90, 0.74),
		"sun_energy": 0.88,
		"sun_rot_x": -30.0,
		"sun_rot_y": 42.0,
		"fog_color": Color(0.74, 0.76, 0.70),
		"fog_density": 0.0052,
		"mob_name": "ROGUE DRONE-UNIT",
		"mob_armor": Color(0.24, 0.28, 0.22),
		"mob_trim": Color(0.58, 0.48, 0.28),
		"mob_core": Color(1.0, 0.64, 0.14),
		"player_spawn": Vector3(0.0, 0.35, 18.0),
		"spawn_points": [Vector3(-14.0, 0.35, -14.5), Vector3(0.0, 0.35, -20.5), Vector3(14.0, 0.35, -14.5)],
	},
	"ancient_temple": {
		"id": "ancient_temple",
		"name": "Ancient Temple",
		"native_champion_id": "renji",
		"native_champion_name": "Renji",
		"theme_desc": "Sunset tournament monastery, Dragon Ring, side balconies & falling petals",
		"shape": "square",
		"radius": 32.5,
		"floor_color": Color(0.56, 0.46, 0.37),
		"floor_shadow": Color(0.34, 0.26, 0.38),
		"trim_color": Color(0.18, 0.68, 0.46),
		"accent_color": Color(1.0, 0.64, 0.20),
		"playzone_color": Color(1.0, 0.56, 0.24),
		"sky_top": Color(0.32, 0.18, 0.46),
		"sky_horizon": Color(0.98, 0.48, 0.28),
		"ground_color": Color(0.34, 0.22, 0.28),
		"ambient_color": Color(0.88, 0.56, 0.48),
		"ambient_energy": 0.34,
		"sun_color": Color(1.0, 0.72, 0.42),
		"sun_energy": 0.94,
		"sun_rot_x": -18.0,
		"sun_rot_y": -28.0,
		"fog_color": Color(0.92, 0.52, 0.36),
		"fog_density": 0.0052,
		"mob_name": "TEMPLE GUARDIAN",
		"mob_armor": Color(0.28, 0.22, 0.22),
		"mob_trim": Color(0.18, 0.68, 0.46),
		"mob_core": Color(1.0, 0.66, 0.18),
		"player_spawn": Vector3(0.0, 0.35, 20.5),
		"spawn_points": [Vector3(-12.5, 0.35, -13.5), Vector3(0.0, 0.35, -20.0), Vector3(12.5, 0.35, -13.5)],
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
