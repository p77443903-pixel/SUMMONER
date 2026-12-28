class_name EnemySpawner
extends Node3D
## Manages Demon Territory SentinelEnemy instances without overwhelming the player.

signal enemy_list_changed()

@export var enemy_scene: PackedScene
@export var spawn_points: PackedVector3Array = PackedVector3Array()

var enemies: Array[SentinelEnemy] = []


func spawn_enemies(target: Node3D, existing_primary: SentinelEnemy = null) -> void:
	enemies.clear()
	if spawn_points.is_empty():
		return

	for i: int in range(spawn_points.size()):
		var pt: Vector3 = spawn_points[i]
		var inst: SentinelEnemy
		if i == 0 and existing_primary != null:
			inst = existing_primary
		elif enemy_scene != null:
			inst = enemy_scene.instantiate() as SentinelEnemy
			add_child(inst)
		if inst != null:
			inst.set_target(target)
			inst.reset_enemy(pt)
			enemies.append(inst)
	enemy_list_changed.emit()


func reset_all(target: Node3D) -> void:
	for i: int in range(mini(enemies.size(), spawn_points.size())):
		var inst: SentinelEnemy = enemies[i]
		if is_instance_valid(inst):
			inst.set_target(target)
			inst.reset_enemy(spawn_points[i])


func get_nearest_living_enemy(from_pos: Vector3, max_range: float = 28.0) -> SentinelEnemy:
	var best: SentinelEnemy = null
	var best_dist_sq: float = max_range * max_range
	for inst: SentinelEnemy in enemies:
		if not is_instance_valid(inst):
			continue
		if inst.current_state == SentinelEnemy.AIState.DEAD:
			continue
		var d2: float = inst.global_position.distance_squared_to(from_pos)
		if d2 < best_dist_sq:
			best_dist_sq = d2
			best = inst
	return best


func get_living_enemy_positions() -> PackedVector2Array:
	var pts := PackedVector2Array()
	for inst: SentinelEnemy in enemies:
		if is_instance_valid(inst) and inst.current_state != SentinelEnemy.AIState.DEAD:
			pts.append(Vector2(inst.global_position.x, inst.global_position.z))
	return pts


func get_living_count() -> int:
	var count: int = 0
	for inst: SentinelEnemy in enemies:
		if is_instance_valid(inst) and inst.current_state != SentinelEnemy.AIState.DEAD:
			count += 1
	return count
