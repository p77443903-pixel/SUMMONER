class_name Interactable
extends Area3D
## Base class for world objects the player can trigger with the Android INTERACT button.

signal interacted(interactable: Interactable)

@export var prompt_label: String = "INTERACT"
@export var interact_radius: float = 3.2

var _is_consumed: bool = false


func _ready() -> void:
	collision_layer = 128 # Layer 8: Interactable
	collision_mask = 0
	monitoring = false
	monitorable = true
	if get_child_count() == 0:
		var col := CollisionShape3D.new()
		var sph := SphereShape3D.new()
		sph.radius = interact_radius
		col.shape = sph
		add_child(col)


func can_interact(_player: PlayerController, _tracker: ExplorationTracker) -> bool:
	return not _is_consumed


func get_prompt(_tracker: ExplorationTracker) -> String:
	return prompt_label


func interact(_player: PlayerController, _tracker: ExplorationTracker) -> bool:
	if _is_consumed:
		return false
	interacted.emit(self)
	return true


func reset_state() -> void:
	_is_consumed = false
	visible = true
