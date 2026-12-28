class_name WeaponRegistry
extends RefCounted
## Original copyright-safe weapon, rarity, loot container, and consumable definitions.

enum Rarity {
	COMMON,
	RARE,
	EPIC,
	LEGENDARY,
	MYTHIC,
}

const RARITY_INFO: Dictionary = {
	Rarity.COMMON: {"name": "Common", "color": Color(0.92, 0.94, 0.96), "mult": 1.0},
	Rarity.RARE: {"name": "Rare", "color": Color(0.28, 0.66, 1.0), "mult": 1.18},
	Rarity.EPIC: {"name": "Epic", "color": Color(0.76, 0.36, 1.0), "mult": 1.38},
	Rarity.LEGENDARY: {"name": "Legendary", "color": Color(1.0, 0.78, 0.20), "mult": 1.62},
	Rarity.MYTHIC: {"name": "Mythic", "color": Color(1.0, 0.24, 0.28), "mult": 1.90},
}

const WEAPONS: Dictionary = {
	# MELEE
	"sunblade_sword": {"id": "sunblade_sword", "name": "Skyforge Sword", "category": "MELEE", "damage_bonus": 8.0, "range_bonus": 0.3, "ammo": -1, "rarity": Rarity.COMMON},
	"viper_daggers": {"id": "viper_daggers", "name": "Venom Twin Daggers", "category": "MELEE", "damage_bonus": 12.0, "range_bonus": 0.1, "ammo": -1, "rarity": Rarity.RARE},
	"dawn_greatsword": {"id": "dawn_greatsword", "name": "Dawnbreaker Greatsword", "category": "MELEE", "damage_bonus": 22.0, "range_bonus": 0.8, "ammo": -1, "rarity": Rarity.EPIC},
	"obsidian_axe": {"id": "obsidian_axe", "name": "Obsidian War Axe", "category": "MELEE", "damage_bonus": 26.0, "range_bonus": 0.6, "ammo": -1, "rarity": Rarity.EPIC},
	"jade_spear": {"id": "jade_spear", "name": "Jade Tempest Spear", "category": "MELEE", "damage_bonus": 18.0, "range_bonus": 1.2, "ammo": -1, "rarity": Rarity.RARE},
	"monk_staff": {"id": "monk_staff", "name": "Dragonwood Staff", "category": "MELEE", "damage_bonus": 14.0, "range_bonus": 0.9, "ammo": -1, "rarity": Rarity.COMMON},
	# RANGED
	"vanguard_ar": {"id": "vanguard_ar", "name": "Vanguard AR-7", "category": "RANGED", "damage_bonus": 10.0, "range_bonus": 0.0, "ammo": 30, "rarity": Rarity.COMMON},
	"tactical_dmr": {"id": "tactical_dmr", "name": "Hawk Tactical Rifle", "category": "RANGED", "damage_bonus": 18.0, "range_bonus": 0.0, "ammo": 20, "rarity": Rarity.RARE},
	"breacher_shotgun": {"id": "breacher_shotgun", "name": "Striker Shotgun", "category": "RANGED", "damage_bonus": 24.0, "range_bonus": 0.0, "ammo": 12, "rarity": Rarity.EPIC},
	"longshot_sniper": {"id": "longshot_sniper", "name": "Longshot Precision", "category": "RANGED", "damage_bonus": 36.0, "range_bonus": 0.0, "ammo": 8, "rarity": Rarity.LEGENDARY},
	"pulse_carbine": {"id": "pulse_carbine", "name": "Aether Energy Rifle", "category": "RANGED", "damage_bonus": 28.0, "range_bonus": 0.0, "ammo": 24, "rarity": Rarity.LEGENDARY},
	# SPECIAL / MYTHIC
	"nova_launcher": {"id": "nova_launcher", "name": "Nova Burst Launcher", "category": "SPECIAL", "damage_bonus": 42.0, "range_bonus": 1.5, "ammo": 6, "rarity": Rarity.MYTHIC},
	"crown_relic": {"id": "crown_relic", "name": "Worldsplitter Relic", "category": "SPECIAL", "damage_bonus": 48.0, "range_bonus": 1.8, "ammo": -1, "rarity": Rarity.MYTHIC},
}

const CONTAINER_TYPES: Dictionary = {
	"supply_crate": {"label": "Supply Crate", "color": Color(0.76, 0.80, 0.84), "rarity": Rarity.COMMON, "heal": 20.0, "medkits": 1, "grenades": 1},
	"rare_chest": {"label": "Rare Weapon Chest", "color": Color(0.28, 0.66, 1.0), "rarity": Rarity.RARE, "heal": 25.0, "medkits": 1, "grenades": 1},
	"legendary_vault": {"label": "Legendary Vault", "color": Color(1.0, 0.78, 0.20), "rarity": Rarity.LEGENDARY, "heal": 40.0, "medkits": 2, "grenades": 2},
	"cursed_chest": {"label": "Cursed Realm Chest", "color": Color(0.76, 0.36, 1.0), "rarity": Rarity.EPIC, "heal": 30.0, "medkits": 1, "grenades": 2},
	"hidden_treasure": {"label": "Hidden Treasure", "color": Color(0.24, 0.96, 0.66), "rarity": Rarity.EPIC, "heal": 35.0, "medkits": 2, "grenades": 1},
	"boss_reward": {"label": "Boss Reward Chest", "color": Color(1.0, 0.24, 0.28), "rarity": Rarity.MYTHIC, "heal": 60.0, "medkits": 3, "grenades": 3},
}


static func get_weapon(weapon_id: String) -> Dictionary:
	return WEAPONS.get(weapon_id, WEAPONS["sunblade_sword"]) as Dictionary


static func get_rarity_color(rarity: int) -> Color:
	var info: Dictionary = RARITY_INFO.get(rarity, RARITY_INFO[Rarity.COMMON]) as Dictionary
	return info["color"] as Color


static func get_rarity_name(rarity: int) -> String:
	var info: Dictionary = RARITY_INFO.get(rarity, RARITY_INFO[Rarity.COMMON]) as Dictionary
	return info["name"] as String


static func roll_weapon_for_container(container_type: String, seed_val: int = 0) -> Dictionary:
	var pools: Dictionary = {
		"supply_crate": ["sunblade_sword", "vanguard_ar", "monk_staff"],
		"rare_chest": ["viper_daggers", "tactical_dmr", "jade_spear"],
		"cursed_chest": ["obsidian_axe", "dawn_greatsword", "breacher_shotgun"],
		"hidden_treasure": ["breacher_shotgun", "dawn_greatsword", "viper_daggers"],
		"legendary_vault": ["longshot_sniper", "pulse_carbine", "dawn_greatsword"],
		"boss_reward": ["nova_launcher", "crown_relic", "pulse_carbine"],
	}
	var pool: Array = pools.get(container_type, pools["supply_crate"]) as Array
	var idx: int = absi(seed_val) % pool.size()
	return get_weapon(pool[idx] as String)
