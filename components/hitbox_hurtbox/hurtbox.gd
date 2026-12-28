class_name Hurtbox
extends Area3D
## Reusable damage receiver Area3D wired to a HealthComponent.

signal hit_received(damage: float, knockback: Vector3, source_position: Vector3)

@export var health_component: HealthComponent
var guard_callback: Callable


func receive_hit(damage: float, knockback_force: float, source_position: Vector3) -> bool:
	if health_component == null:
		return false
	if health_component.is_dead:
		return false
	if guard_callback.is_valid() and bool(guard_callback.call(damage, source_position)):
		return false

	var applied: bool = health_component.take_damage(damage, source_position)
	if not applied:
		return false

	var dir: Vector3 = global_position - source_position
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		dir = Vector3.BACK
	else:
		dir = dir.normalized()

	hit_received.emit(damage, dir * knockback_force, source_position)
	return true
