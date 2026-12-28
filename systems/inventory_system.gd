class_name InventorySystem
extends Node
## Manages collected weapons, active equipment switching (keeping Champion signature weapon intact),
## medkits, grenades, and HUD notification updates.

signal inventory_changed(summary: Dictionary)
signal item_picked_up(text: String, color: Color)

var weapons: Array[Dictionary] = []
var equipped_index: int = 0 # 0 is always Champion Signature Weapon!
var medkits: int = 1
var grenades: int = 1


func reset_for_champion(champ_data: Dictionary) -> void:
	weapons.clear()
	weapons.append({
		"id": "signature",
		"name": champ_data.get("weapon_name", "Signature Weapon") as String,
		"category": "SIGNATURE",
		"damage_bonus": 0.0,
		"ammo": -1,
		"rarity": WeaponRegistry.Rarity.LEGENDARY,
	})
	equipped_index = 0
	medkits = 1
	grenades = 1
	inventory_changed.emit(get_summary())


func add_loot(loot_data: Dictionary) -> void:
	if loot_data.has("weapon"):
		var w: Dictionary = (loot_data["weapon"] as Dictionary).duplicate()
		weapons.append(w)
		# Auto-equip if strictly higher rarity or stronger bonus than currently equipped non-signature weapon!
		var cur_bonus: float = float(get_equipped_weapon().get("damage_bonus", 0.0))
		if float(w.get("damage_bonus", 0.0)) > cur_bonus:
			equipped_index = weapons.size() - 1
		var rc: Color = WeaponRegistry.get_rarity_color(int(w.get("rarity", 0)))
		var rn: String = WeaponRegistry.get_rarity_name(int(w.get("rarity", 0)))
		item_picked_up.emit("+ %s (%s)  •  +%d DMG" % [w["name"] as String, rn, int(w["damage_bonus"])], rc)
	medkits += int(loot_data.get("medkits", 0))
	grenades += int(loot_data.get("grenades", 0))
	inventory_changed.emit(get_summary())


func cycle_weapon() -> Dictionary:
	if weapons.is_empty():
		return {}
	equipped_index = (equipped_index + 1) % weapons.size()
	inventory_changed.emit(get_summary())
	return get_equipped_weapon()


func get_equipped_weapon() -> Dictionary:
	if weapons.is_empty():
		return {"name": "Signature", "damage_bonus": 0.0, "rarity": WeaponRegistry.Rarity.COMMON, "ammo": -1}
	return weapons[clampi(equipped_index, 0, weapons.size() - 1)]


func get_damage_bonus() -> float:
	return float(get_equipped_weapon().get("damage_bonus", 0.0))


func use_medkit(fighter: Fighter) -> bool:
	if medkits <= 0 or fighter == null or fighter.health_component == null or fighter.health_component.is_dead:
		return false
	if fighter.health_component.current_health >= fighter.health_component.max_health:
		return false
	medkits -= 1
	fighter.health_component.heal(45.0)
	inventory_changed.emit(get_summary())
	item_picked_up.emit("MEDKIT USED (+45 HP)", Color(0.28, 0.96, 0.56))
	return true


func use_grenade(ability_executor: AbilityExecutor) -> bool:
	if grenades <= 0 or ability_executor == null:
		return false
	grenades -= 1
	ability_executor._vance_s1_frag_grenade()
	inventory_changed.emit(get_summary())
	item_picked_up.emit("FRAG THROWN!", Color(1.0, 0.58, 0.22))
	return true


func get_summary() -> Dictionary:
	var eq: Dictionary = get_equipped_weapon()
	var rar: int = int(eq.get("rarity", 0))
	return {
		"weapon_name": eq.get("name", "Signature") as String,
		"weapon_rarity_name": WeaponRegistry.get_rarity_name(rar),
		"weapon_rarity_color": WeaponRegistry.get_rarity_color(rar),
		"damage_bonus": float(eq.get("damage_bonus", 0.0)),
		"ammo": int(eq.get("ammo", -1)),
		"weapon_count": weapons.size(),
		"medkits": medkits,
		"grenades": grenades,
	}
