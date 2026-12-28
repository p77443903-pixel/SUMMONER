class_name Hitbox
extends Area3D
## Reusable damage emitter Area3D with per-swing deduplication.

signal hit_landed(hurtbox: Hurtbox)

@export var damage: float = 20.0
@export var knockback_force: float = 6.0
@export var active: bool = false

var _hit_hurtboxes: Dictionary = {}


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	monitoring = active
	monitorable = active


func set_active(enabled: bool) -> void:
	if enabled and not active:
		_hit_hurtboxes.clear()
	active = enabled
	set_deferred("monitoring", enabled)
	set_deferred("monitorable", enabled)
	if enabled and monitoring:
		# Check overlaps immediately in case a hurtbox was already inside the swing arc.
		for area: Area3D in get_overlapping_areas():
			_try_hit_area(area)


func _physics_process(_delta: float) -> void:
	if not active or not monitoring:
		return
	for area: Area3D in get_overlapping_areas():
		_try_hit_area(area)


func _on_area_entered(area: Area3D) -> void:
	if not active:
		return
	_try_hit_area(area)


func _try_hit_area(area: Area3D) -> void:
	if not (area is Hurtbox):
		return
	var hurtbox := area as Hurtbox
	var target_id: int = hurtbox.get_instance_id()
	if _hit_hurtboxes.has(target_id):
		return

	var source_pos: Vector3 = global_position
	var applied: bool = hurtbox.receive_hit(damage, knockback_force, source_pos)
	if applied:
		_hit_hurtboxes[target_id] = true
		hit_landed.emit(hurtbox)
