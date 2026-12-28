class_name HealthPickup
extends Interactable
## Glowing emerald Life Orb that restores player health via HealthComponent.heal().

@export var heal_amount: float = 35.0

var _orb: Node3D
var _bob_time: float = 0.0


func _ready() -> void:
	prompt_label = "HEAL +35"
	interact_radius = 2.8
	super._ready()
	_build_visual()


func _process(delta: float) -> void:
	if _is_consumed or _orb == null:
		return
	_bob_time += delta
	_orb.position.y = 0.85 + sin(_bob_time * 3.0) * 0.14
	_orb.rotation.y += delta * 1.1


func can_interact(player: PlayerController, _tracker: ExplorationTracker) -> bool:
	if _is_consumed or player == null or player.health_component == null:
		return false
	return not player.health_component.is_dead


func get_prompt(_tracker: ExplorationTracker) -> String:
	return "HEAL +%d" % int(heal_amount)


func interact(player: PlayerController, tracker: ExplorationTracker) -> bool:
	if _is_consumed or player == null or player.health_component == null:
		return false
	if player.health_component.current_health >= player.health_component.max_health:
		if tracker != null:
			tracker.notify("HP ALREADY FULL")
		return false
	player.health_component.heal(heal_amount)
	_is_consumed = true
	visible = false
	set_deferred("monitorable", false)
	if tracker != null:
		tracker.notify("RESTORED +%d HP" % int(heal_amount))
	interacted.emit(self)
	return true


func reset_state() -> void:
	super.reset_state()
	set_deferred("monitorable", true)


func _build_visual() -> void:
	_orb = Node3D.new()
	_orb.position = Vector3(0.0, 0.85, 0.0)
	add_child(_orb)

	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.34
	sm.height = 0.68
	sm.radial_segments = 10
	sm.rings = 6
	core.mesh = sm
	core.material_override = PropMaterials.emerald_glow()
	_orb.add_child(core)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.44
	tm.outer_radius = 0.50
	tm.rings = 18
	tm.ring_segments = 6
	ring.mesh = tm
	ring.material_override = PropMaterials.gold_trim()
	_orb.add_child(ring)
