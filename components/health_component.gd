class_name HealthComponent
extends Node
## Reusable health, invulnerability window, and death signaling component.

signal health_changed(current: float, maximum: float)
signal damaged(amount: float, source_position: Vector3)
signal healed(amount: float)
signal died()

@export var max_health: float = 100.0
@export var invulnerability_duration: float = 0.0

var current_health: float = 100.0
var is_dead: bool = false
var _invulnerability_timer: float = 0.0

var is_invulnerable: bool:
	get:
		return _invulnerability_timer > 0.0


func _ready() -> void:
	reset_health()


func _physics_process(delta: float) -> void:
	if _invulnerability_timer > 0.0:
		_invulnerability_timer = maxf(0.0, _invulnerability_timer - delta)


func take_damage(amount: float, source_position: Vector3 = Vector3.ZERO) -> bool:
	if is_dead or is_invulnerable or amount <= 0.0:
		return false

	current_health = maxf(0.0, current_health - amount)
	if invulnerability_duration > 0.0:
		_invulnerability_timer = invulnerability_duration

	damaged.emit(amount, source_position)
	health_changed.emit(current_health, max_health)

	if current_health <= 0.0:
		is_dead = true
		died.emit()

	return true


func heal(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	var previous: float = current_health
	current_health = minf(max_health, current_health + amount)
	var applied: float = current_health - previous
	if applied > 0.0:
		healed.emit(applied)
		health_changed.emit(current_health, max_health)


func reset_health() -> void:
	is_dead = false
	_invulnerability_timer = 0.0
	current_health = max_health
	health_changed.emit(current_health, max_health)


func get_health_ratio() -> float:
	if max_health <= 0.0:
		return 0.0
	return clampf(current_health / max_health, 0.0, 1.0)
