class_name GodBalance
extends RefCounted
## Every Module 01 GOD number lives here. ALL VALUES ARE TBD: placeholders for playtesting.

const COVENANT_ARENAS: Array[String] = ["heaven_kingdom"] # TBD

# Sword chain: slash, backslash, thrust, sweeping finisher.  TBD
const SWORD_STEPS: Array[Dictionary] = [
	{"pose": "sword_1", "dmg": 1.0, "duration": 0.40, "start": 0.08, "end": 0.24, "kb": 7.0, "box": Vector3(3.2, 1.6, 2.7), "z": 1.65},
	{"pose": "sword_2", "dmg": 1.0, "duration": 0.40, "start": 0.08, "end": 0.24, "kb": 7.0, "box": Vector3(3.2, 1.6, 2.7), "z": 1.65},
	{"pose": "thrust", "dmg": 1.15, "duration": 0.42, "start": 0.10, "end": 0.24, "kb": 9.0, "box": Vector3(1.4, 1.4, 3.6), "z": 2.1},
	{"pose": "finisher", "dmg": 1.6, "duration": 0.62, "start": 0.20, "end": 0.40, "kb": 13.0, "box": Vector3(4.4, 1.8, 3.4), "z": 1.5},
]
const AIR_STEP: Dictionary = {"pose": "air", "dmg": 1.3, "duration": 0.46, "start": 0.08, "end": 0.34, "kb": 10.0, "box": Vector3(3.0, 3.0, 2.8), "z": 1.3}
const COMBO_RESET_SEC: float = 0.9

# Dual pistols.  TBD
const PISTOL_DAMAGE: float = 12.0
const PISTOL_COOLDOWN: float = 0.24
const PISTOL_SPEED: float = 40.0
const PISTOL_LIFETIME: float = 0.7
const PISTOL_MAGAZINE: int = 12
const PISTOL_RELOAD_SEC: float = 1.2
const PISTOL_DUAL_EVERY: int = 4 # Every Nth shot fires both barrels.
const PISTOL_AIM_RANGE: float = 18.0
const PISTOL_AIM_CONE_DEG: float = 55.0

# Defence.  TBD
const PARRY_WINDOW: float = 0.35
const GUARD_DURATION: float = 1.4
const GUARD_DAMAGE_BLOCKED: float = 0.6
const DEFENCE_COOLDOWN: float = 0.9

# Divine Covenant.  TBD
const ENERGY_MAX: float = 100.0
const ENERGY_REGEN: float = 3.0
const ENERGY_PER_HIT: float = 4.0
const PULSE_COST: float = 40.0
const PULSE_HEAL_RATIO: float = 0.15
const PULSE_SHIELD_SEC: float = 2.0
const SHARE_HP_AMOUNT: float = 25.0
const SHARE_COOLDOWN: float = 2.0
const XP_PER_KILL: int = 20
const XP_PER_BOSS: int = 100
const XP_PER_LEVEL: int = 60
const ALLY_DAMAGE_PER_LEVEL: float = 0.05
const RESOURCE_COOLDOWN: float = 12.0
const RESOURCE_HEAL_PER_ALLY: float = 8.0
const RESOURCE_ENERGY_PER_ALLY: float = 12.0
const ALLY_CHAMPIONS: Array[String] = ["renji", "kurogane", "vance"]
const ALLY_DAMAGE_MULT: float = 0.35
const ALLY_ENGAGE_RANGE: float = 10.0
const ALLY_LEASH: float = 22.0
const ALLY_ASSIST_MEMORY: float = 6.0 # Allies fight for this long after the Captain engages.
const ALLY_REVIVE_SEC: float = 10.0
