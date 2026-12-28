class_name PlayerController
extends CharacterBody3D
## Third-person anime Summoner controller for Milestone 1.
## Supports both desktop input actions and mobile touch API calls.

signal state_changed(state_label: String)
signal defeated()

@export_group("Movement")
@export var walk_speed: float = 5.2
@export var run_speed: float = 8.6
@export var ground_acceleration: float = 34.0
@export var ground_deceleration: float = 30.0
@export var air_acceleration: float = 14.0
@export var rotation_speed: float = 12.0

@export_group("Jumping")
@export var jump_velocity: float = 11.4
@export var gravity: float = 28.0
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12

@export_group("Combat")
@export var attack_duration: float = 0.40
@export var attack_cooldown: float = 0.48
@export var attack_active_start: float = 0.08
@export var attack_active_end: float = 0.25
@export var attack_damage: float = 25.0
@export var attack_knockback: float = 7.5
@export var attack_lunge_speed: float = 3.2
@export var knockback_decay: float = 18.0

@export_group("References")
@export var visual_root: Node3D
@export var weapon_pivot: Node3D
@export var slash_arc: MeshInstance3D
@export var left_arm_pivot: Node3D
@export var right_arm_pivot: Node3D
@export var left_leg_pivot: Node3D
@export var right_leg_pivot: Node3D
@export var scarf_pivot: Node3D
@export var health_component: HealthComponent
@export var hurtbox: Hurtbox
@export var attack_hitbox: Hitbox

var camera_yaw: float = 0.0
var is_running: bool = false
var is_attacking: bool = false

var _virtual_move: Vector2 = Vector2.ZERO
var _run_toggled: bool = false
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _attack_timer: float = 0.0
var _attack_cooldown_timer: float = 0.0
var _knockback_velocity: Vector3 = Vector3.ZERO
var _anim_time: float = 0.0
var _flash_timer: float = 0.0
var _last_state_label: String = "READY"
var _toon_materials: Array[ShaderMaterial] = []


func _ready() -> void:
	if attack_hitbox != null:
		attack_hitbox.damage = attack_damage
		attack_hitbox.knockback_force = attack_knockback
		attack_hitbox.set_active(false)

	if hurtbox != null and health_component != null:
		hurtbox.health_component = health_component
		hurtbox.hit_received.connect(_on_hit_received)

	if health_component != null:
		health_component.died.connect(_on_died)

	if slash_arc != null:
		slash_arc.visible = false

	_collect_toon_materials(visual_root)
	_emit_state_if_changed("READY")


func _unhandled_input(event: InputEvent) -> void:
	if health_component != null and health_component.is_dead:
		return
	if event.is_action_pressed(&"jump"):
		trigger_jump()
	if event.is_action_pressed(&"attack"):
		trigger_attack()


func set_virtual_move(input_vec: Vector2) -> void:
	_virtual_move = input_vec.limit_length(1.0)


func set_run_toggled(enabled: bool) -> void:
	_run_toggled = enabled


func get_run_toggled() -> bool:
	return _run_toggled


func trigger_jump() -> void:
	if health_component != null and health_component.is_dead:
		return
	_jump_buffer_timer = jump_buffer_time


func trigger_attack() -> bool:
	if health_component != null and health_component.is_dead:
		return false
	if is_attacking or _attack_cooldown_timer > 0.0:
		return false

	is_attacking = true
	_attack_timer = 0.0
	_attack_cooldown_timer = attack_cooldown

	# Subtle forward lunge toward facing direction for crisp action feel.
	var forward: Vector3 = _get_visual_forward()
	velocity.x += forward.x * attack_lunge_speed
	velocity.z += forward.z * attack_lunge_speed
	return true


func get_move_input_vector() -> Vector2:
	var keyboard_vec := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	if _virtual_move.length_squared() > 0.01:
		return _virtual_move
	return keyboard_vec


func get_move_direction_world() -> Vector3:
	var input_vec: Vector2 = get_move_input_vector()
	if input_vec.length_squared() < 0.0001:
		return Vector3.ZERO

	# Camera-relative movement projected onto XZ plane.
	var yaw_basis := Basis(Vector3.UP, camera_yaw)
	var forward: Vector3 = -(yaw_basis * Vector3.FORWARD)
	# Note: camera looks toward -Z when yaw=0, so forward input (y = -1) moves along -Z.
	var right: Vector3 = yaw_basis * Vector3.RIGHT
	var world_dir: Vector3 = (right * input_vec.x) + (forward * input_vec.y)
	world_dir.y = 0.0
	return world_dir.normalized() if world_dir.length_squared() > 0.0001 else Vector3.ZERO


func reset_player(spawn_position: Vector3) -> void:
	global_position = spawn_position
	velocity = Vector3.ZERO
	_knockback_velocity = Vector3.ZERO
	_virtual_move = Vector2.ZERO
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_attack_timer = 0.0
	_attack_cooldown_timer = 0.0
	_flash_timer = 0.0
	is_attacking = false
	is_running = false

	if attack_hitbox != null:
		attack_hitbox.set_active(false)
	if slash_arc != null:
		slash_arc.visible = false
	if visual_root != null:
		visual_root.rotation = Vector3.ZERO
		visual_root.position = Vector3.ZERO
		visual_root.scale = Vector3.ONE
	if hurtbox != null:
		hurtbox.monitoring = true
		hurtbox.monitorable = true
	if health_component != null:
		health_component.reset_health()

	_update_flash_shader(0.0)
	_emit_state_if_changed("READY")


func _physics_process(delta: float) -> void:
	_update_timers(delta)
	_update_flash(delta)

	if health_component != null and health_component.is_dead:
		_apply_gravity(delta)
		velocity.x = move_toward(velocity.x, 0.0, ground_deceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, ground_deceleration * delta)
		move_and_slide()
		if visual_root != null:
			visual_root.rotation.x = lerpf(visual_root.rotation.x, -PI * 0.45, delta * 6.0)
			visual_root.position.y = lerpf(visual_root.position.y, -0.35, delta * 6.0)
		return

	_update_attack_state(delta)
	_update_movement(delta)
	_apply_gravity(delta)
	_process_jump()

	# Blend knockback impulse smoothly.
	velocity.x += _knockback_velocity.x * delta * 8.0
	velocity.z += _knockback_velocity.z * delta * 8.0
	_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, knockback_decay * delta)

	move_and_slide()
	_update_procedural_animation(delta)
	_update_state_label()


func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if _jump_buffer_timer > 0.0:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)


func _update_attack_state(delta: float) -> void:
	if not is_attacking:
		return

	_attack_timer += delta
	var in_active_window: bool = _attack_timer >= attack_active_start and _attack_timer <= attack_active_end
	if attack_hitbox != null:
		attack_hitbox.set_active(in_active_window)

	if slash_arc != null:
		slash_arc.visible = in_active_window or (_attack_timer >= attack_active_start and _attack_timer <= attack_duration - 0.05)
		var swing_t: float = clampf((_attack_timer - attack_active_start) / maxf(0.01, attack_active_end - attack_active_start), 0.0, 1.0)
		slash_arc.rotation.y = lerpf(-1.1, 1.15, swing_t)
		slash_arc.scale = Vector3.ONE * lerpf(0.85, 1.12, sin(swing_t * PI))

	if _attack_timer >= attack_duration:
		is_attacking = false
		if attack_hitbox != null:
			attack_hitbox.set_active(false)
		if slash_arc != null:
			slash_arc.visible = false


func _update_movement(delta: float) -> void:
	var move_dir: Vector3 = get_move_direction_world()
	var wants_run: bool = _run_toggled or Input.is_action_pressed(&"run")
	is_running = wants_run and move_dir.length_squared() > 0.01

	var target_speed: float = run_speed if wants_run else walk_speed
	if is_attacking:
		target_speed *= 0.42

	var target_vel_x: float = move_dir.x * target_speed
	var target_vel_z: float = move_dir.z * target_speed

	var accel: float
	if is_on_floor():
		accel = ground_acceleration if move_dir.length_squared() > 0.01 else ground_deceleration
	else:
		accel = air_acceleration

	velocity.x = move_toward(velocity.x, target_vel_x, accel * delta)
	velocity.z = move_toward(velocity.z, target_vel_z, accel * delta)

	if move_dir.length_squared() > 0.01 and visual_root != null and not is_attacking:
		var target_yaw: float = atan2(move_dir.x, move_dir.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, minf(1.0, rotation_speed * delta))


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif velocity.y < 0.0:
		velocity.y = -0.1


func _process_jump() -> void:
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		if visual_root != null:
			visual_root.scale = Vector3(0.88, 1.18, 0.88)


func _update_procedural_animation(delta: float) -> void:
	if visual_root == null:
		return

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	var is_moving: bool = horiz_speed > 0.35
	var cycle_speed: float = 12.5 if is_running else 8.2

	# Gently settle jump squash/stretch back to neutral scale.
	visual_root.scale = visual_root.scale.lerp(Vector3.ONE, minf(1.0, delta * 12.0))

	if is_moving and is_on_floor():
		_anim_time += delta * cycle_speed
		var swing: float = sin(_anim_time)
		var bob: float = absf(cos(_anim_time)) * (0.09 if is_running else 0.045)
		visual_root.position.y = lerpf(visual_root.position.y, bob, minf(1.0, delta * 14.0))
		visual_root.rotation.x = lerpf(visual_root.rotation.x, 0.14 if is_running else 0.05, minf(1.0, delta * 10.0))

		if left_leg_pivot != null:
			left_leg_pivot.rotation.x = swing * (0.68 if is_running else 0.42)
		if right_leg_pivot != null:
			right_leg_pivot.rotation.x = -swing * (0.68 if is_running else 0.42)
		if left_arm_pivot != null:
			left_arm_pivot.rotation.x = -swing * (0.55 if is_running else 0.32)
		if scarf_pivot != null:
			scarf_pivot.rotation.x = (0.48 if is_running else 0.25) + sin(_anim_time * 1.4) * 0.16
	else:
		_anim_time += delta * 2.4
		visual_root.position.y = lerpf(visual_root.position.y, sin(_anim_time) * 0.025, minf(1.0, delta * 8.0))
		visual_root.rotation.x = lerpf(visual_root.rotation.x, 0.0, minf(1.0, delta * 10.0))
		if left_leg_pivot != null:
			left_leg_pivot.rotation.x = lerpf(left_leg_pivot.rotation.x, 0.0, minf(1.0, delta * 12.0))
		if right_leg_pivot != null:
			right_leg_pivot.rotation.x = lerpf(right_leg_pivot.rotation.x, 0.0, minf(1.0, delta * 12.0))
		if left_arm_pivot != null:
			left_arm_pivot.rotation.x = lerpf(left_arm_pivot.rotation.x, 0.0, minf(1.0, delta * 12.0))
		if scarf_pivot != null:
			scarf_pivot.rotation.x = 0.14 + sin(_anim_time * 1.6) * 0.08

	# Right arm / weapon swing override during melee attack.
	if right_arm_pivot != null:
		if is_attacking:
			var t: float = clampf(_attack_timer / maxf(0.01, attack_duration), 0.0, 1.0)
			var swing_yaw: float
			if t < 0.22:
				swing_yaw = lerpf(0.0, -1.25, t / 0.22)
			elif t < 0.62:
				swing_yaw = lerpf(-1.25, 1.35, (t - 0.22) / 0.40)
			else:
				swing_yaw = lerpf(1.35, 0.0, (t - 0.62) / 0.38)
			right_arm_pivot.rotation = Vector3(-0.35, swing_yaw, -0.45)
		else:
			var idle_swing: float = sin(_anim_time) * (0.45 if is_moving and is_on_floor() else 0.05)
			right_arm_pivot.rotation.x = lerpf(right_arm_pivot.rotation.x, idle_swing, minf(1.0, delta * 12.0))
			right_arm_pivot.rotation.y = lerpf(right_arm_pivot.rotation.y, 0.0, minf(1.0, delta * 12.0))
			right_arm_pivot.rotation.z = lerpf(right_arm_pivot.rotation.z, 0.0, minf(1.0, delta * 12.0))


func _get_visual_forward() -> Vector3:
	if visual_root != null:
		return (visual_root.global_transform.basis * Vector3.BACK).normalized()
	return Vector3.BACK


func _on_hit_received(_damage: float, knockback: Vector3, _source_position: Vector3) -> void:
	_knockback_velocity = knockback * 1.15
	_flash_timer = 0.16


func _on_died() -> void:
	is_attacking = false
	if attack_hitbox != null:
		attack_hitbox.set_active(false)
	if slash_arc != null:
		slash_arc.visible = false
	if hurtbox != null:
		hurtbox.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)
	_emit_state_if_changed("DEFEATED")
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


func _update_state_label() -> void:
	var label: String = "READY"
	if is_attacking:
		label = "ATTACK"
	elif not is_on_floor():
		label = "AIRBORNE"
	elif is_running:
		label = "RUNNING"
	elif Vector2(velocity.x, velocity.z).length() > 0.35:
		label = "WALKING"
	_emit_state_if_changed(label)


func _emit_state_if_changed(label: String) -> void:
	if label != _last_state_label:
		_last_state_label = label
		state_changed.emit(label)
