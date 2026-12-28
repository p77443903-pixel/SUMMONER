class_name SentinelEnemy
extends CharacterBody3D
## Basic melee enemy (Corrupted Sentinel) with readable FSM AI for Milestone 1.

enum AIState {
	IDLE,
	CHASE,
	TELEGRAPH,
	ATTACK,
	RECOVER,
	STAGGER,
	DEAD,
}

signal ai_state_changed(state_name: String)
signal defeated()

@export_group("AI Tuning")
@export var move_speed: float = 3.4
@export var chase_acceleration: float = 16.0
@export var rotation_speed: float = 7.0
@export var aggro_range: float = 14.0
@export var leash_range: float = 22.0
@export var attack_range: float = 2.65
@export var telegraph_duration: float = 0.65
@export var attack_duration: float = 0.24
@export var recover_duration: float = 0.85
@export var stagger_duration: float = 0.28
@export var attack_damage: float = 18.0
@export var attack_knockback: float = 7.0
@export var gravity: float = 28.0
@export var knockback_decay: float = 16.0

@export_group("References")
@export var visual_root: Node3D
@export var core_mesh: MeshInstance3D
@export var right_arm_pivot: Node3D
@export var left_arm_pivot: Node3D
@export var telegraph_ring: MeshInstance3D
@export var health_component: HealthComponent
@export var hurtbox: Hurtbox
@export var attack_hitbox: Hitbox
@export var body_collision: CollisionShape3D

var current_state: AIState = AIState.IDLE
var target: Node3D

var _state_timer: float = 0.0
var _knockback_velocity: Vector3 = Vector3.ZERO
var _flash_timer: float = 0.0
var _hover_time: float = 0.0
var _spawn_position: Vector3 = Vector3.ZERO
var _toon_materials: Array[ShaderMaterial] = []
var _core_material: ShaderMaterial


func _ready() -> void:
	_spawn_position = global_position

	if attack_hitbox != null:
		attack_hitbox.damage = attack_damage
		attack_hitbox.knockback_force = attack_knockback
		attack_hitbox.set_active(false)

	if hurtbox != null and health_component != null:
		hurtbox.health_component = health_component
		hurtbox.hit_received.connect(_on_hit_received)

	if health_component != null:
		health_component.died.connect(_on_died)

	if telegraph_ring != null:
		telegraph_ring.visible = false

	_collect_toon_materials(visual_root)
	if core_mesh != null and core_mesh.material_override is ShaderMaterial:
		_core_material = core_mesh.material_override as ShaderMaterial

	_set_state(AIState.IDLE)


func set_target(new_target: Node3D) -> void:
	target = new_target


func get_state_name() -> String:
	match current_state:
		AIState.IDLE:
			return "IDLE"
		AIState.CHASE:
			return "CHASING"
		AIState.TELEGRAPH:
			return "WIND-UP"
		AIState.ATTACK:
			return "ATTACK"
		AIState.RECOVER:
			return "RECOVER"
		AIState.STAGGER:
			return "STAGGER"
		AIState.DEAD:
			return "DEFEATED"
	return "IDLE"


func reset_enemy(spawn_position: Vector3) -> void:
	_spawn_position = spawn_position
	global_position = spawn_position
	velocity = Vector3.ZERO
	_knockback_velocity = Vector3.ZERO
	_state_timer = 0.0
	_flash_timer = 0.0

	if body_collision != null:
		body_collision.disabled = false
	if hurtbox != null:
		hurtbox.monitoring = true
		hurtbox.monitorable = true
	if attack_hitbox != null:
		attack_hitbox.set_active(false)
	if telegraph_ring != null:
		telegraph_ring.visible = false
	if visual_root != null:
		visual_root.rotation = Vector3.ZERO
		visual_root.position = Vector3.ZERO
		visual_root.scale = Vector3.ONE
	if health_component != null:
		health_component.reset_health()

	_update_flash_shader(0.0)
	_set_core_glow(Color(0.95, 0.22, 0.35, 1.0), 1.8)
	_set_state(AIState.IDLE)


func _physics_process(delta: float) -> void:
	_hover_time += delta
	_update_flash(delta)
	_apply_gravity(delta)

	if current_state == AIState.DEAD:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		move_and_slide()
		if visual_root != null:
			visual_root.rotation.x = lerpf(visual_root.rotation.x, PI * 0.45, delta * 5.0)
			visual_root.position.y = lerpf(visual_root.position.y, -0.5, delta * 5.0)
		return

	_state_timer += delta
	var dist_to_target: float = _get_distance_to_target()
	var target_alive: bool = _is_target_alive()

	match current_state:
		AIState.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, chase_acceleration * delta)
			velocity.z = move_toward(velocity.z, 0.0, chase_acceleration * delta)
			_set_core_glow(Color(0.95, 0.22, 0.35, 1.0), 1.6)
			if target_alive and dist_to_target <= aggro_range:
				_set_state(AIState.CHASE)

		AIState.CHASE:
			if not target_alive or dist_to_target > leash_range:
				_set_state(AIState.IDLE)
			elif dist_to_target <= attack_range:
				_set_state(AIState.TELEGRAPH)
			else:
				var dir: Vector3 = _get_direction_to_target()
				velocity.x = move_toward(velocity.x, dir.x * move_speed, chase_acceleration * delta)
				velocity.z = move_toward(velocity.z, dir.z * move_speed, chase_acceleration * delta)
				_face_direction(dir, delta)

		AIState.TELEGRAPH:
			velocity.x = move_toward(velocity.x, 0.0, chase_acceleration * delta)
			velocity.z = move_toward(velocity.z, 0.0, chase_acceleration * delta)
			var progress: float = clampf(_state_timer / maxf(0.01, telegraph_duration), 0.0, 1.0)
			if progress < 0.65 and target_alive:
				_face_direction(_get_direction_to_target(), delta * 0.7)
			if telegraph_ring != null:
				telegraph_ring.visible = true
				telegraph_ring.scale = Vector3.ONE * lerpf(0.65, 1.15, progress)
			_set_core_glow(Color(1.0, 0.62, 0.16, 1.0), lerpf(2.2, 5.2, progress))
			if _state_timer >= telegraph_duration:
				_set_state(AIState.ATTACK)

		AIState.ATTACK:
			velocity.x = move_toward(velocity.x, 0.0, chase_acceleration * delta)
			velocity.z = move_toward(velocity.z, 0.0, chase_acceleration * delta)
			if attack_hitbox != null:
				attack_hitbox.set_active(true)
			if telegraph_ring != null:
				telegraph_ring.visible = false
			if _state_timer >= attack_duration:
				if attack_hitbox != null:
					attack_hitbox.set_active(false)
				_set_state(AIState.RECOVER)

		AIState.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, chase_acceleration * delta)
			velocity.z = move_toward(velocity.z, 0.0, chase_acceleration * delta)
			_set_core_glow(Color(0.85, 0.2, 0.35, 1.0), 1.4)
			if _state_timer >= recover_duration:
				if target_alive and dist_to_target <= aggro_range:
					_set_state(AIState.CHASE)
				else:
					_set_state(AIState.IDLE)

		AIState.STAGGER:
			velocity.x = move_toward(velocity.x, 0.0, chase_acceleration * delta)
			velocity.z = move_toward(velocity.z, 0.0, chase_acceleration * delta)
			if _state_timer >= stagger_duration:
				if target_alive and dist_to_target <= aggro_range:
					_set_state(AIState.CHASE)
				else:
					_set_state(AIState.IDLE)

	velocity.x += _knockback_velocity.x * delta * 8.5
	velocity.z += _knockback_velocity.z * delta * 8.5
	_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, knockback_decay * delta)

	move_and_slide()
	_update_visual_animation(delta)


func _set_state(next_state: AIState) -> void:
	current_state = next_state
	_state_timer = 0.0
	if next_state != AIState.ATTACK and attack_hitbox != null:
		attack_hitbox.set_active(false)
	if next_state != AIState.TELEGRAPH and telegraph_ring != null:
		telegraph_ring.visible = false
	ai_state_changed.emit(get_state_name())


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif velocity.y < 0.0:
		velocity.y = -0.1


func _get_distance_to_target() -> float:
	if target == null:
		return INF
	var delta_pos: Vector3 = target.global_position - global_position
	delta_pos.y = 0.0
	return delta_pos.length()


func _get_direction_to_target() -> Vector3:
	if target == null:
		return Vector3.ZERO
	var dir: Vector3 = target.global_position - global_position
	dir.y = 0.0
	return dir.normalized() if dir.length_squared() > 0.0001 else Vector3.ZERO


func _is_target_alive() -> bool:
	if target == null or not is_instance_valid(target):
		return false
	if target is PlayerController:
		var player := target as PlayerController
		if player.health_component != null:
			return not player.health_component.is_dead
	return true


func _face_direction(dir: Vector3, delta: float) -> void:
	if visual_root == null or dir.length_squared() < 0.0001:
		return
	var target_yaw: float = atan2(dir.x, dir.z)
	visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, minf(1.0, rotation_speed * delta))


func _update_visual_animation(delta: float) -> void:
	if visual_root == null:
		return
	visual_root.position.y = lerpf(visual_root.position.y, sin(_hover_time * 3.0) * 0.06, minf(1.0, delta * 8.0))

	if right_arm_pivot != null:
		match current_state:
			AIState.TELEGRAPH:
				right_arm_pivot.rotation.x = lerpf(right_arm_pivot.rotation.x, -1.75, minf(1.0, delta * 9.0))
			AIState.ATTACK:
				right_arm_pivot.rotation.x = lerpf(right_arm_pivot.rotation.x, 0.95, minf(1.0, delta * 22.0))
			AIState.STAGGER:
				right_arm_pivot.rotation.x = lerpf(right_arm_pivot.rotation.x, -0.65, minf(1.0, delta * 15.0))
			_:
				var idle_arm: float = sin(_hover_time * 2.5) * 0.12
				right_arm_pivot.rotation.x = lerpf(right_arm_pivot.rotation.x, idle_arm, minf(1.0, delta * 8.0))

	if left_arm_pivot != null:
		var shield_angle: float = -0.35 if current_state == AIState.TELEGRAPH else sin(_hover_time * 2.2) * 0.08
		left_arm_pivot.rotation.x = lerpf(left_arm_pivot.rotation.x, shield_angle, minf(1.0, delta * 8.0))


func _on_hit_received(_damage: float, knockback: Vector3, _source_position: Vector3) -> void:
	if current_state == AIState.DEAD:
		return
	_knockback_velocity = knockback
	_flash_timer = 0.16
	if current_state != AIState.ATTACK:
		_set_state(AIState.STAGGER)


func _on_died() -> void:
	_set_state(AIState.DEAD)
	if body_collision != null:
		body_collision.set_deferred("disabled", true)
	if hurtbox != null:
		hurtbox.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)
	if attack_hitbox != null:
		attack_hitbox.set_active(false)
	if telegraph_ring != null:
		telegraph_ring.visible = false
	_set_core_glow(Color(0.25, 0.12, 0.18, 1.0), 0.15)
	defeated.emit()


func _update_flash(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		_update_flash_shader(clampf(_flash_timer / 0.16, 0.0, 1.0))
	else:
		_update_flash_shader(0.0)


func _collect_toon_materials(node: Node) -> void:
	if node == null:
		return
	if node is MeshInstance3D:
		var mesh_inst := node as MeshInstance3D
		if mesh_inst.material_override is ShaderMaterial:
			var unique_mat := (mesh_inst.material_override as ShaderMaterial).duplicate() as ShaderMaterial
			mesh_inst.material_override = unique_mat
			_toon_materials.append(unique_mat)
	for child: Node in node.get_children():
		_collect_toon_materials(child)


func _update_flash_shader(amount: float) -> void:
	for mat: ShaderMaterial in _toon_materials:
		mat.set_shader_parameter("flash_amount", amount)


func _set_core_glow(color: Color, energy: float) -> void:
	if _core_material == null:
		return
	_core_material.set_shader_parameter("emission_color", color)
	_core_material.set_shader_parameter("emission_energy", energy)
