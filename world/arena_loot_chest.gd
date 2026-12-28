class_name ArenaLootChest
extends Area3D
## Lightweight interactive loot/supply chest spawned across hot-drops and tactical flanks.
## Heals the Fighter (+25 HP) and emits a golden beacon when unopened.

signal opened(chest: ArenaLootChest, by_node: Node3D)

var heal_amount: float = 25.0
var is_opened: bool = false
var _crystal: MeshInstance3D
var _lid: MeshInstance3D
var _time: float = 0.0


func _ready() -> void:
	collision_layer = 128 # Layer 8 = Interactable
	collision_mask = 2    # Layer 2 = Player/Fighter
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)


func setup(accent_color: Color) -> void:
	var col := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 2.6
	col.shape = sp
	col.position = Vector3(0.0, 0.8, 0.0)
	add_child(col)

	var m_wood := ArenaBuilder.toon(Color(0.32, 0.22, 0.14), Color(0.16, 0.10, 0.08), Color.BLACK, 0.0, 0.14)
	var m_trim := ArenaBuilder.toon(accent_color, accent_color.darkened(0.4), accent_color, 0.45, 0.28)
	var m_glow := ArenaBuilder.unshaded(accent_color.lightened(0.2), 0.90)

	ArenaBuilder.box(self, Vector3(0.0, 0.45, 0.0), Vector3(1.5, 0.9, 1.05), m_wood)
	_lid = ArenaBuilder.box(self, Vector3(0.0, 1.0, 0.0), Vector3(1.58, 0.28, 1.12), m_trim)
	_crystal = ArenaBuilder.crystal(self, Vector3(0.0, 2.35, 0.0), 0.34, 0.95, m_glow)


func _process(delta: float) -> void:
	if is_opened or _crystal == null:
		return
	_time += delta
	_crystal.rotation.y += delta * 1.8
	_crystal.position.y = 2.35 + sin(_time * 2.8) * 0.22


func _on_body_entered(body: Node3D) -> void:
	if is_opened:
		return
	if body is Fighter:
		var f := body as Fighter
		if f.health_component != null and not f.health_component.is_dead:
			is_opened = true
			f.health_component.heal(heal_amount)
			if _crystal != null:
				_crystal.visible = false
			if _lid != null:
				_lid.rotation.x = -1.1
				_lid.position = Vector3(0.0, 1.25, -0.35)
			set_deferred("monitoring", false)
			opened.emit(self, body)
