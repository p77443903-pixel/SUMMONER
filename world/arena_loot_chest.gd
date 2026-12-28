class_name ArenaLootChest
extends Area3D
## Interactive 3D loot container supporting all 6 container rarities:
## supply_crate, rare_chest, legendary_vault, cursed_chest, hidden_treasure, boss_reward.

signal opened(chest: ArenaLootChest, loot_data: Dictionary, by_node: Node3D)

var container_type: String = "supply_crate"
var heal_amount: float = 25.0
var is_opened: bool = false
var _crystal: MeshInstance3D
var _lid: MeshInstance3D
var _time: float = 0.0
var _loot_seed: int = 0


func _ready() -> void:
	collision_layer = 128 # Layer 8 = Interactable
	collision_mask = 2    # Layer 2 = Player/Fighter
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)


func setup(accent_color: Color, c_type: String = "supply_crate", seed_val: int = 0) -> void:
	container_type = c_type
	_loot_seed = seed_val
	var info: Dictionary = WeaponRegistry.CONTAINER_TYPES.get(c_type, WeaponRegistry.CONTAINER_TYPES["supply_crate"]) as Dictionary
	var col: Color = info.get("color", accent_color) as Color
	heal_amount = float(info.get("heal", 25.0))
	set_meta("is_loot_chest", true)
	set_meta("container_type", c_type)
	set_meta("chest_label", info.get("label", "Supply Crate") as String)

	var col_shape := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 3.2
	col_shape.shape = sp
	col_shape.position = Vector3(0.0, 0.9, 0.0)
	add_child(col_shape)

	var m_body := ArenaBuilder.toon(Color(0.24, 0.18, 0.16) if c_type != "legendary_vault" else Color(0.18, 0.14, 0.08), Color(0.10, 0.08, 0.08), Color.BLACK, 0.0, 0.16)
	var m_trim := ArenaBuilder.toon(col, col.darkened(0.4), col, 0.55, 0.30)
	var m_glow := ArenaBuilder.unshaded(col.lightened(0.22), 0.90)
	var scale_mult: float = 1.25 if c_type in ["legendary_vault", "boss_reward"] else 1.0

	var base_box := ArenaBuilder.box(self, Vector3(0.0, 0.5 * scale_mult, 0.0), Vector3(1.65, 1.0, 1.15) * scale_mult, m_body)
	base_box.name = "ChestBase"
	_lid = ArenaBuilder.box(self, Vector3(0.0, 1.12 * scale_mult, 0.0), Vector3(1.75, 0.30, 1.25) * scale_mult, m_trim)
	_crystal = ArenaBuilder.crystal(self, Vector3(0.0, 2.55 * scale_mult, 0.0), 0.38 * scale_mult, 1.15 * scale_mult, m_glow)


func open_chest(by_node: Node3D) -> Dictionary:
	if is_opened:
		return {}
	is_opened = true
	var info: Dictionary = WeaponRegistry.CONTAINER_TYPES.get(container_type, WeaponRegistry.CONTAINER_TYPES["supply_crate"]) as Dictionary
	var weapon: Dictionary = WeaponRegistry.roll_weapon_for_container(container_type, _loot_seed + int(absf(global_position.x * 7.0 + global_position.z * 13.0)))
	var loot_data := {
		"container_label": info.get("label", "Supply Crate") as String,
		"weapon": weapon,
		"heal": heal_amount,
		"medkits": int(info.get("medkits", 1)),
		"grenades": int(info.get("grenades", 1)),
	}
	if by_node is Fighter:
		var f := by_node as Fighter
		if f.health_component != null and not f.health_component.is_dead:
			f.health_component.heal(heal_amount)
	if _crystal != null:
		_crystal.visible = false
	if _lid != null:
		_lid.rotation.x = -1.1
		_lid.position.y += 0.25
		_lid.position.z -= 0.35
	set_deferred("monitoring", false)
	opened.emit(self, loot_data, by_node)
	return loot_data


func get_prompt_text() -> String:
	var info: Dictionary = WeaponRegistry.CONTAINER_TYPES.get(container_type, WeaponRegistry.CONTAINER_TYPES["supply_crate"]) as Dictionary
	return "[ OPEN %s ]" % (info.get("label", "CHEST") as String).to_upper()


func _process(delta: float) -> void:
	if is_opened or _crystal == null:
		return
	_time += delta
	_crystal.rotation.y += delta * 1.9
	_crystal.position.y += sin(_time * 2.8) * 0.004


func _on_body_entered(body: Node3D) -> void:
	if is_opened:
		return
	if body is Fighter:
		open_chest(body)
