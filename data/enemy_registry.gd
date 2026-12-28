class_name EnemyRegistry
extends RefCounted
## Original arena-specific enemy ecosystems (Normal, Elite, Heavy, Special, Boss) for all 5 realms.

const TIER_STATS: Dictionary = {
	"NORMAL": {"hp": 95.0, "dmg": 12.0, "spd": 3.8, "scale": 1.0, "aggro": 22.0},
	"ELITE": {"hp": 145.0, "dmg": 18.0, "spd": 4.3, "scale": 1.15, "aggro": 26.0},
	"HEAVY": {"hp": 195.0, "dmg": 22.0, "spd": 3.0, "scale": 1.32, "aggro": 22.0},
	"SPECIAL": {"hp": 115.0, "dmg": 16.0, "spd": 4.8, "scale": 1.02, "aggro": 28.0},
	"BOSS": {"hp": 420.0, "dmg": 28.0, "spd": 3.6, "scale": 1.85, "aggro": 34.0},
}

const ARENA_ROSTERS: Dictionary = {
	"heaven_kingdom": [
		{"name": "CELESTIAL KNIGHT", "archetype": "angel_knight", "tier": "NORMAL", "primary": Color(0.94, 0.92, 0.86), "accent": Color(0.98, 0.78, 0.24), "glow": Color(0.32, 0.90, 1.0)},
		{"name": "GOLDEN SHIELD GUARDIAN", "archetype": "shield_guardian", "tier": "HEAVY", "primary": Color(0.90, 0.72, 0.22), "accent": Color(0.98, 0.96, 0.88), "glow": Color(1.0, 0.86, 0.30)},
		{"name": "FALLEN DIVINE ARCHER", "archetype": "archer", "tier": "SPECIAL", "primary": Color(0.84, 0.86, 0.94), "accent": Color(0.28, 0.86, 1.0), "glow": Color(0.42, 0.94, 1.0)},
		{"name": "ELITE SUNFIRE GUARDIAN", "archetype": "angel_knight", "tier": "ELITE", "primary": Color(0.98, 0.84, 0.34), "accent": Color(1.0, 0.46, 0.20), "glow": Color(1.0, 0.78, 0.22)},
		{"name": "CELESTIAL WARDEN", "archetype": "boss_warden", "tier": "BOSS", "primary": Color(0.98, 0.94, 0.82), "accent": Color(1.0, 0.76, 0.18), "glow": Color(0.28, 0.94, 1.0)},
	],
	"dark_haunted_world": [
		{"name": "SPECTRAL HOUND", "archetype": "beast_hound", "tier": "NORMAL", "primary": Color(0.18, 0.14, 0.28), "accent": Color(0.46, 0.28, 0.72), "glow": Color(0.26, 0.98, 0.88)},
		{"name": "SHADOW WRAITH", "archetype": "wraith", "tier": "SPECIAL", "primary": Color(0.14, 0.12, 0.24), "accent": Color(0.58, 0.30, 0.88), "glow": Color(0.32, 0.96, 0.92)},
		{"name": "CURSED KNIGHT", "archetype": "cursed_knight", "tier": "HEAVY", "primary": Color(0.22, 0.20, 0.30), "accent": Color(0.68, 0.24, 0.84), "glow": Color(0.96, 0.28, 0.42)},
		{"name": "PHANTOM ARCHER", "archetype": "archer", "tier": "ELITE", "primary": Color(0.24, 0.18, 0.36), "accent": Color(0.26, 0.94, 0.88), "glow": Color(0.72, 0.32, 1.0)},
		{"name": "ANCIENT PHANTOM LORD", "archetype": "boss_phantom_lord", "tier": "BOSS", "primary": Color(0.12, 0.08, 0.22), "accent": Color(0.72, 0.26, 0.96), "glow": Color(0.24, 1.0, 0.88)},
	],
	"shadow_guild": [
		{"name": "SHADOW ASSASSIN", "archetype": "ninja", "tier": "NORMAL", "primary": Color(0.10, 0.11, 0.16), "accent": Color(0.84, 0.18, 0.22), "glow": Color(1.0, 0.26, 0.28)},
		{"name": "PHANTOM NINJA", "archetype": "ninja", "tier": "SPECIAL", "primary": Color(0.14, 0.16, 0.24), "accent": Color(0.32, 0.88, 0.96), "glow": Color(0.36, 0.94, 1.0)},
		{"name": "POISON BLADE HUNTER", "archetype": "ninja_elite", "tier": "ELITE", "primary": Color(0.12, 0.14, 0.18), "accent": Color(0.26, 0.98, 0.44), "glow": Color(0.26, 1.0, 0.48)},
		{"name": "SHADOW BEAST", "archetype": "beast_hound", "tier": "HEAVY", "primary": Color(0.08, 0.08, 0.12), "accent": Color(0.82, 0.16, 0.22), "glow": Color(1.0, 0.22, 0.28)},
		{"name": "SHADOW GUILD MASTER", "archetype": "boss_guild_master", "tier": "BOSS", "primary": Color(0.09, 0.08, 0.14), "accent": Color(0.92, 0.16, 0.22), "glow": Color(1.0, 0.30, 0.24)},
	],
	"military_forest": [
		{"name": "TACTICAL SOLDIER", "archetype": "soldier", "tier": "NORMAL", "primary": Color(0.28, 0.36, 0.24), "accent": Color(0.22, 0.24, 0.26), "glow": Color(1.0, 0.68, 0.20)},
		{"name": "COMBAT DRONE", "archetype": "drone", "tier": "SPECIAL", "primary": Color(0.34, 0.38, 0.40), "accent": Color(0.96, 0.62, 0.14), "glow": Color(1.0, 0.24, 0.18)},
		{"name": "ARMORED PATROL UNIT", "archetype": "shield_guardian", "tier": "ELITE", "primary": Color(0.24, 0.30, 0.22), "accent": Color(0.56, 0.48, 0.30), "glow": Color(1.0, 0.72, 0.22)},
		{"name": "HEAVY GUNNER UNIT", "archetype": "heavy_gunner", "tier": "HEAVY", "primary": Color(0.22, 0.26, 0.22), "accent": Color(0.82, 0.56, 0.18), "glow": Color(1.0, 0.42, 0.16)},
		{"name": "HEAVY COMBAT COMMANDER", "archetype": "boss_mech", "tier": "BOSS", "primary": Color(0.20, 0.24, 0.22), "accent": Color(0.96, 0.58, 0.16), "glow": Color(1.0, 0.22, 0.16)},
	],
	"ancient_temple": [
		{"name": "JADE TEMPLE WARRIOR", "archetype": "temple_warrior", "tier": "NORMAL", "primary": Color(0.16, 0.56, 0.40), "accent": Color(0.14, 0.16, 0.18), "glow": Color(0.26, 0.96, 0.64)},
		{"name": "STONE GUARDIAN", "archetype": "golem", "tier": "HEAVY", "primary": Color(0.46, 0.44, 0.40), "accent": Color(0.18, 0.76, 0.52), "glow": Color(0.28, 0.96, 0.66)},
		{"name": "ANCIENT STAFF FIGHTER", "archetype": "temple_warrior", "tier": "ELITE", "primary": Color(0.14, 0.16, 0.18), "accent": Color(0.94, 0.74, 0.24), "glow": Color(0.24, 0.98, 0.62)},
		{"name": "JADE BEAST", "archetype": "beast_hound", "tier": "SPECIAL", "primary": Color(0.14, 0.64, 0.44), "accent": Color(0.96, 0.78, 0.26), "glow": Color(0.24, 1.0, 0.68)},
		{"name": "ANCIENT JADE GUARDIAN", "archetype": "boss_jade_guardian", "tier": "BOSS", "primary": Color(0.14, 0.68, 0.46), "accent": Color(0.98, 0.78, 0.24), "glow": Color(0.26, 1.0, 0.68)},
	],
}


static func get_roster(arena_id: String) -> Array:
	return ARENA_ROSTERS.get(arena_id, ARENA_ROSTERS["heaven_kingdom"]) as Array


static func get_tier_stats(tier: String) -> Dictionary:
	return TIER_STATS.get(tier, TIER_STATS["NORMAL"]) as Dictionary
