class_name GodCharacterConfig
extends RefCounted
## MODULE 01 — GOD Character locked design data (Step 0 scaffold).
## Data-only source of truth for PASS 2 (model/rig, weapons, animations, combat controllers).
## No existing champion data is modified; GOD upgrades the existing Aurelius (gold/ivory) module in place.

const CHAMPION_ID := "aurelius"
const DISPLAY_NAME := "GOD"
const TITLE := "Royal Divine Warrior"

## LOCKED identity (from the Module 01 Design Bible).
const IDENTITY: Dictionary = {
	"gender": "Male",
	"theme": "Royal divine warrior",
	"armour": "Layered ivory-white and burnished gold plate",
	"accent": "Glowing sapphire blue divine runes",
	"chest": "Glowing sapphire energy core",
	"cape": "Split royal cape with secondary motion",
	"primary_weapon": "Royal divine longsword",
	"secondary_weapon": "Dual royal fantasy pistols",
	"combat_style": "Balanced Attack, Defence and Team Support",
}

## LOCKED palette (shared with the PBR pipeline presets).
const PALETTE: Dictionary = {
	"ivory": Color(0.973, 0.965, 0.941, 1.0),      # #F8F6F0
	"gold": Color(0.831, 0.643, 0.275, 1.0),       # #D4A446
	"sapphire": Color(0.114, 0.306, 0.847, 1.0),   # #1D4ED8
	"sapphire_light": Color(0.376, 0.647, 0.980, 1.0), # #60A5FA
	"sapphire_emissive": Color(0.231, 0.510, 0.965, 1.0), # #3B82F6
}

const PBR_PRESETS: Dictionary = {
	"armour_plate": "royal_ivory",
	"filigree_and_trim": "royal_gold",
	"runes_and_core": "divine_sapphire",
}

const WEAPONS: Dictionary = {
	"primary": {
		"id": "royal_divine_longsword",
		"name": "Royal Divine Longsword",
		"type": "sword",
		"description": "Full-length divine longsword with ivory-gold crossguard and sapphire rune-etched blade.",
		"socket": "hand_r",
		"sheath_socket": "back_sheath",
	},
	"secondary": {
		"id": "dual_royal_pistols",
		"name": "Dual Royal Fantasy Pistols",
		"type": "dual_pistols",
		"description": "Twin royal fantasy pistols with ivory grips, gold filigree barrels and sapphire energy chambers firing sapphire energy projectiles (not ballistic bullets).",
		"sockets": ["hip_holster_l", "hip_holster_r"],
		"projectile": "sapphire_energy",
	},
}

## Three equal combat pillars (LOCKED).
const COMBAT_PILLARS: Array[String] = ["attack", "defence", "team_support"]

const COMBAT_ABILITIES: Dictionary = {
	"attack": ["royal_sword_combo", "dual_sapphire_pistols", "weapon_switch", "stagger_and_boss_pressure"],
	"defence": ["sword_block", "timed_parry", "radiant_sapphire_aegis", "team_protection"],
	"team_support": ["divine_covenant_pulses", "hp_share", "xp_distribution", "ally_resource_support"],
}

## Animation categories (LOCKED categories; exact frame counts / cancel windows TBD).
const ANIMATION_CATEGORIES: Dictionary = {
	"locomotion": ["idle", "walk", "run", "sprint", "jump", "fall", "landing", "directional_move"],
	"sword": ["sword_draw", "light_attack", "heavy_attack", "three_hit_combo", "thrust", "sweeping_finisher", "aerial_attack", "sword_recovery"],
	"dual_pistols": ["draw_weapons", "alternating_fire", "dual_fire", "aimed_fire", "strafing_fire", "reload", "weapon_holster"],
	"defence": ["sword_guard", "timed_parry", "block_reaction", "aegis_shield", "hit_reaction", "knockback"],
	"divine_powers": ["altar_channel", "skyward_sword_raise", "divine_shockwave", "sapphire_aura", "covenant_activation"],
	"victory_support": ["victory_pose", "sword_plant", "outstretched_palm", "healing_tether", "team_support_pulse"],
}

const RIG_SPEC := {
	"skeleton": true,
	"animation_state_machine": true,
	"weapon_sockets": ["hand_r", "back_sheath", "hip_holster_l", "hip_holster_r"],
	"cape_secondary_motion": true,
	"ik_support": ["foot", "hand"],
	"root_motion_compatible": true,
	"lods": 3,
	"collision_capsule": {"radius": 0.52, "height": 2.0},
	"gltf_replacement_hook": "res://entities/god/god_character.tscn",
}

## Divine Covenant (4-player squad link, network-ready data model; no false multiplayer claim).
const COVENANT: Dictionary = {
	"squad_size": 4,
	"captain_slot": 0,
	"member_roles": ["captain", "ally", "ally", "ally"],
	"sharing": {
		"captain_to_ally": ["hp", "xp"],
		"ally_to_captain": ["potions", "mana", "loot"],
	},
	"ratios_and_cooldowns": "TBD_CONFIGURABLE",
}

## Balance values stay configurable / TBD — never locked here.
const BALANCE_STATUS := "TBD_CONFIGURABLE"


static func get_weapon(slot: String) -> Dictionary:
	return WEAPONS.get(slot, {}) as Dictionary


static func get_animation_count() -> int:
	var total: int = 0
	for category: String in ANIMATION_CATEGORIES.keys():
		total += (ANIMATION_CATEGORIES[category] as Array).size()
	return total
