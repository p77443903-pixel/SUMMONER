class_name SentinelEnemy
extends CharacterBody3D
## Corrupted Sentinel FSM enemy backed by rigged Blender 4.0.2 sentinel.glb animations.

enum AIState {
	IDLE,
	CHASE,
	SEARCH,
	TELEGRAPH,
	ATTACK,
	RECOVER,
	STAGGER,
	DEAD,
}

signal ai_state_changed(state_name: String)
signal defeated()
signal telegraph_started()
signal damaged_at(world_pos: Vector3, damage: float)

@export_group("AI Tuning")
@export var move_speed: float = 3.4
@export var chase_acceleration: float = 16.0
@export var rotation_speed: float = 7.0
@export var aggro_range: float = 14.0
@export var leash_range: float = 22.0
@export var hearing_range: float = 4.8
@export var memory_duration: float = 4.0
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
@export var model_root: Node3D
@export var telegraph_ring: MeshInstance3D
@export var health_component: HealthComponent
@export var hurtbox: Hurtbox
@export var attack_hitbox: Hitbox
@export var body_collision: CollisionShape3D

var current_state: AIState = AIState.IDLE
var target: Node3D
var override_target: Node3D = null
var anim_player: AnimationPlayer = null
var mob_display_name: String = "SENTINEL"
var tier_name: String = "NORMAL"
var archetype_id: String = "sentinel"
var is_boss: bool = false
var _custom_rig_holder: Node3D = null
var _telegraph_decal: MeshInstance3D = null
var _recoil: float = 0.0
var _recoil_dir: Vector3 = Vector3.ZERO
var _death_tween: Tween = null

var last_known_pos: Vector3 = Vector3.ZERO
var has_line_of_sight: bool = false
var _memory_timer: float = 0.0
var _los_check_timer: float = 0.0

var is_stunned: bool:
	get:
		return _stun_timer > 0.0

var is_slowed: bool:
	get:
		return _slow_timer > 0.0

var _state_timer: float = 0.0
var _knockback_velocity: Vector3 = Vector3.ZERO
var _flash_timer: float = 0.0
var _spawn_position: Vector3 = Vector3.ZERO
var _last_anim_name: String = ""
var _base_core_color: Color = Color(0.95, 0.22, 0.35, 1.0)
var _toon_materials: Array[ShaderMaterial] = []
var _core_material: ShaderMaterial = null
var _contact_shadow: MeshInstance3D = null

var _stun_timer: float = 0.0
var _slow_timer: float = 0.0
var _slow_mult: float = 1.0
var _override_target_timer: float = 0.0
var _poison_timer: float = 0.0
var _poison_interval: float = 0.5
var _poison_ticks: int = 0
var _poison_tick_dmg: float = 0.0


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

	if model_root != null:
		var rig_info: Dictionary = RigToonApplier.apply(model_root, "Core")
		_toon_materials = rig_info["materials"] as Array[ShaderMaterial]
		_core_material = rig_info["core_material"] as ShaderMaterial
		anim_player = rig_info["animation_player"] as AnimationPlayer
		RigToonApplier.configure_looping(anim_player, ["Idle", "Chase"])
		_play_anim("Idle", 0.0)

	_build_contact_shadow()
	_set_state(AIState.IDLE)


func _build_contact_shadow() -> void:
	if _contact_shadow != null:
		return
	_contact_shadow = MeshInstance3D.new()
	_contact_shadow.name = "ContactShadow"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.78
	cm.bottom_radius = 0.78
	cm.height = 0.02
	cm.radial_segments = 16
	_contact_shadow.mesh = cm
	_contact_shadow.position = Vector3(0.0, 0.03, 0.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.04, 0.05, 0.10, 0.42)
	_contact_shadow.material_override = mat
	_contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_contact_shadow)


func apply_realm_theme(armor_col: Color, trim_col: Color, core_col: Color, display_name: String) -> void:
	mob_display_name = display_name
	_base_core_color = core_col
	for i: int in range(_toon_materials.size()):
		var mat: ShaderMaterial = _toon_materials[i]
		if mat == _core_material:
			mat.set_shader_parameter("albedo_color", core_col)
			mat.set_shader_parameter("emission_color", core_col)
			mat.set_shader_parameter("emission_energy", 1.55)
		else:
			var blended: Color = trim_col if i % 3 == 1 else armor_col
			mat.set_shader_parameter("albedo_color", blended)
			mat.set_shader_parameter("rim_color", core_col.lightened(0.35))


func apply_realm_archetype(spec: Dictionary) -> void:
	mob_display_name = spec.get("name", "SENTINEL") as String
	tier_name = spec.get("tier", "NORMAL") as String
	archetype_id = spec.get("archetype", "angel_knight") as String
	is_boss = (tier_name == "BOSS")
	_base_core_color = spec.get("glow", Color(0.95, 0.22, 0.35)) as Color

	var ts: Dictionary = EnemyRegistry.get_tier_stats(tier_name)
	move_speed = float(ts["spd"])
	attack_damage = float(ts["dmg"])
	aggro_range = float(ts["aggro"])
	leash_range = aggro_range + 14.0
	if attack_hitbox != null:
		attack_hitbox.damage = attack_damage
	if health_component != null:
		health_component.max_health = float(ts["hp"])
		health_component.reset_health()

	# Hide generic sentinel.glb mesh and mount the arena-specific stylized 3D archetype!
	if model_root != null:
		model_root.visible = false
	if visual_root != null:
		if _custom_rig_holder == null:
			_custom_rig_holder = Node3D.new()
			_custom_rig_holder.name = "RealmArchetypeMesh"
			visual_root.add_child(_custom_rig_holder)
		var built: Dictionary = RealmEnemyBuilder.build_enemy_mesh(_custom_rig_holder, spec)
		_toon_materials = built["materials"] as Array[ShaderMaterial]
		_core_material = built["core_material"] as ShaderMaterial
	if _contact_shadow != null:
		var s: float = float(ts.get("scale", 1.0))
		_contact_shadow.scale = Vector3(s, 1.0, s)
	set_meta("enemy_tier", tier_name)
	set_meta("enemy_archetype", archetype_id)
	set_meta("is_boss", is_boss)
	if is_boss:
		_build_telegraph_decal()


func set_target(new_target: Node3D) -> void:
	target = new_target


func get_state_name() -> String:
	if is_stunned and current_state != AIState.DEAD:
		return "STUNNED"
	match current_state:
		AIState.IDLE:
			return "IDLE"
		AIState.CHASE:
			return "CHASING"
		AIState.SEARCH:
			return "SEARCHING"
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


func apply_stun(duration: float) -> void:
	if current_state == AIState.DEAD:
		return
	_stun_timer = maxf(_stun_timer, duration)
	if attack_hitbox != null:
		attack_hitbox.set_active(false)
	if telegraph_ring != null:
		telegraph_ring.visible = false
	_set_core_glow(Color(1.0, 0.90, 0.25, 1.0), 3.6)
	_set_state(AIState.STAGGER)
	ai_state_changed.emit("STUNNED")


func apply_slow(speed_mult: float, duration: float) -> void:
	if current_state == AIState.DEAD:
		return
	_slow_mult = minf(_slow_mult, speed_mult) if _slow_timer > 0.0 else speed_mult
	_slow_timer = maxf(_slow_timer, duration)


func apply_poison(tick_damage: float, ticks: int, interval: float = 0.5) -> void:
	if current_state == AIState.DEAD:
		return
	_poison_tick_dmg = tick_damage
	_poison_ticks = maxi(_poison_ticks, ticks)
	_poison_interval = maxf(0.15, interval)
	_poison_timer = _poison_interval


func lose_aggro() -> void:
	if current_state == AIState.DEAD:
		return
	override_target = null
	_override_target_timer = 0.0
	has_line_of_sight = false
	_memory_timer = 0.0
	if current_state in [AIState.CHASE, AIState.SEARCH, AIState.TELEGRAPH, AIState.ATTACK, AIState.RECOVER]:
		_set_state(AIState.IDLE)


func set_override_target(decoy: Node3D, duration: float) -> void:
	if current_state == AIState.DEAD:
		return
	override_target = decoy
	_override_target_timer = duration
	has_line_of_sight = true
	last_known_pos = decoy.global_position
	if current_state in [AIState.IDLE, AIState.SEARCH]:
		_set_state(AIState.CHASE)


func clear_statuses() -> void:
	_stun_timer = 0.0
	_slow_timer = 0.0
	_slow_mult = 1.0
	override_target = null
	_override_target_timer = 0.0
	_poison_timer = 0.0
	_poison_ticks = 0
	_poison_tick_dmg = 0.0


func reset_enemy(spawn_position: Vector3) -> void:
	_spawn_position = spawn_position
	global_position = spawn_position
	velocity = Vector3.ZERO
	_knockback_velocity = Vector3.ZERO
	_state_timer = 0.0
	_flash_timer = 0.0
	has_line_of_sight = false
	last_known_pos = spawn_position
	_memory_timer = 0.0
	_los_check_timer = 0.0
	clear_statuses()

	if body_collision != null:
		body_collision.set_deferred("disabled", false)
	if hurtbox != null:
		hurtbox.set_deferred("monitoring", true)
		hurtbox.set_deferred("monitorable", true)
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
	_restore_rig()
	_set_core_glow(_base_core_color, 1.6)
	_set_state(AIState.IDLE)


func can_perceive_target(dist: float) -> bool:
	## True if enemy sees target cleanly (unobstructed LOS within aggro_range) or hears close movement.
	var act: Node3D = _get_active_target()
	if act == null or not is_instance_valid(act):
		return false
	# Stealth breaks sight unless target is literally right beside the enemy.
	if act is Fighter and (act as Fighter).is_stealth and override_target == null:
		return dist <= 2.4
	if dist <= hearing_range:
		return true
	if dist > leash_range:
		return false
	return _check_ray_los(act)


func _check_ray_los(act: Node3D) -> bool:
	var w3d := get_world_3d()
	if w3d == null or w3d.direct_space_state == null:
		return true
	var from_pos: Vector3 = global_position + Vector3(0.0, 1.45, 0.0)
	var to_pos: Vector3 = act.global_position + Vector3(0.0, 1.15, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from_pos, to_pos, 1) # Layer 1 = Solid World Geometry
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit: Dictionary = w3d.direct_space_state.intersect_ray(query)
	return hit.is_empty()


func _physics_process(delta: float) -> void:
	_update_flash(delta)
	_update_recoil(delta)
	_apply_gravity(delta)

	if current_state == AIState.DEAD:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		move_and_slide()
		return

	_update_statuses(delta)

	if _stun_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, chase_acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, chase_acceleration * delta)
		velocity.x += _knockback_velocity.x * delta * 8.5
		velocity.z += _knockback_velocity.z * delta * 8.5
		_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, knockback_decay * delta)
		move_and_slide()
		return

	_state_timer += delta
	var dist_to_target: float = _get_distance_to_target()
	var target_alive: bool = _is_target_alive()
	var eff_speed: float = move_speed * (_slow_mult if _slow_timer > 0.0 else 1.0)

	# Throttled real Line-of-Sight perception check (~8 Hz per mob for mobile efficiency).
	_los_check_timer -= delta
	if _los_check_timer <= 0.0:
		_los_check_timer = 0.12
		if target_alive and (dist_to_target <= aggro_range or current_state in [AIState.CHASE, AIState.SEARCH]):
			has_line_of_sight = can_perceive_target(dist_to_target)
			if has_line_of_sight:
				var act := _get_active_target()
				if act != null:
					last_known_pos = act.global_position
					_memory_timer = memory_duration
		else:
			has_line_of_sight = false

	match current_state:
		AIState.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, chase_acceleration * delta)
			velocity.z = move_toward(velocity.z, 0.0, chase_acceleration * delta)
			_set_core_glow(_base_core_color, 1.5)
			if target_alive and dist_to_target <= aggro_range and has_line_of_sight:
				_set_state(AIState.CHASE)

		AIState.CHASE:
			if not target_alive or dist_to_target > leash_range:
				_set_state(AIState.IDLE)
			elif not has_line_of_sight and override_target == null:
				_memory_timer = memory_duration
				_set_state(AIState.SEARCH)
			elif dist_to_target <= attack_range:
				_set_state(AIState.TELEGRAPH)
			else:
				var dir: Vector3 = _get_direction_to_target()
				velocity.x = move_toward(velocity.x, dir.x * eff_speed, chase_acceleration * delta)
				velocity.z = move_toward(velocity.z, dir.z * eff_speed, chase_acceleration * delta)
				_face_direction(dir, delta)

		AIState.SEARCH:
			_memory_timer = maxf(0.0, _memory_timer - delta)
			_set_core_glow(Color(1.0, 0.80, 0.24, 1.0), 1.9)
			if not target_alive:
				_set_state(AIState.IDLE)
			elif dist_to_target <= aggro_range and has_line_of_sight:
				_set_state(AIState.CHASE)
			elif _memory_timer <= 0.0:
				_set_state(AIState.IDLE)
			else:
				var to_last := last_known_pos - global_position
				to_last.y = 0.0
				if to_last.length() > 1.8:
					var sdir := to_last.normalized()
					velocity.x = move_toward(velocity.x, sdir.x * eff_speed * 0.72, chase_acceleration * delta)
					velocity.z = move_toward(velocity.z, sdir.z * eff_speed * 0.72, chase_acceleration * delta)
					_face_direction(sdir, delta)
				else:
					# Look around at last known position before giving up!
					velocity.x = move_toward(velocity.x, 0.0, chase_acceleration * delta)
					velocity.z = move_toward(velocity.z, 0.0, chase_acceleration * delta)
					if visual_root != null:
						visual_root.rotation.y += sin(_state_timer * 2.6) * delta * 1.4

		AIState.TELEGRAPH:
			velocity.x = move_toward(velocity.x, 0.0, chase_acceleration * delta)
			velocity.z = move_toward(velocity.z, 0.0, chase_acceleration * delta)
			var progress: float = clampf(_state_timer / maxf(0.01, telegraph_duration), 0.0, 1.0)
			if progress < 0.65 and target_alive:
				_face_direction(_get_direction_to_target(), delta * 0.7)
			if is_boss:
				_update_telegraph_decal(progress)
			elif telegraph_ring != null:
				telegraph_ring.visible = true
				telegraph_ring.scale = Vector3.ONE * lerpf(0.65, 1.15, progress)
			_set_core_glow(Color(1.0, 0.62, 0.16, 1.0), lerpf(2.0, 4.8, progress))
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
			_set_core_glow(_base_core_color.darkened(0.18), 1.3)
			if _state_timer >= recover_duration:
				if target_alive and dist_to_target <= aggro_range and has_line_of_sight:
					_set_state(AIState.CHASE)
				elif target_alive and _memory_timer > 0.0:
					_set_state(AIState.SEARCH)
				else:
					_set_state(AIState.IDLE)

		AIState.STAGGER:
			velocity.x = move_toward(velocity.x, 0.0, chase_acceleration * delta)
			velocity.z = move_toward(velocity.z, 0.0, chase_acceleration * delta)
			if _state_timer >= stagger_duration:
				if target_alive and dist_to_target <= aggro_range and has_line_of_sight:
					_set_state(AIState.CHASE)
				elif target_alive and _memory_timer > 0.0:
					_set_state(AIState.SEARCH)
				else:
					_set_state(AIState.IDLE)

	velocity.x += _knockback_velocity.x * delta * 8.5
	velocity.z += _knockback_velocity.z * delta * 8.5
	_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, knockback_decay * delta)

	move_and_slide()


func _update_statuses(delta: float) -> void:
	if _stun_timer > 0.0:
		_stun_timer = maxf(0.0, _stun_timer - delta)
		if _stun_timer == 0.0:
			_set_core_glow(_base_core_color, 1.5)
	if _slow_timer > 0.0:
		_slow_timer = maxf(0.0, _slow_timer - delta)
		if _slow_timer == 0.0:
			_slow_mult = 1.0
	if _override_target_timer > 0.0:
		_override_target_timer = maxf(0.0, _override_target_timer - delta)
		if _override_target_timer == 0.0 or override_target == null or not is_instance_valid(override_target):
			override_target = null
	if _poison_ticks > 0:
		_poison_timer -= delta
		if _poison_timer <= 0.0:
			_poison_timer = _poison_interval
			_poison_ticks -= 1
			if hurtbox != null:
				hurtbox.receive_hit(_poison_tick_dmg, 0.0, global_position)


func _set_state(next_state: AIState) -> void:
	current_state = next_state
	_state_timer = 0.0
	if next_state != AIState.ATTACK and attack_hitbox != null:
		attack_hitbox.set_active(false)
	if next_state != AIState.TELEGRAPH and telegraph_ring != null:
		telegraph_ring.visible = false
	if next_state != AIState.TELEGRAPH and _telegraph_decal != null:
		_telegraph_decal.visible = false

	match next_state:
		AIState.IDLE:
			_play_anim("Idle", 0.16)
		AIState.CHASE:
			_play_anim("Chase", 0.14)
		AIState.SEARCH:
			_play_anim("Chase", 0.18, 0.80)
		AIState.TELEGRAPH:
			_play_anim("Telegraph", 0.08, 1.25)
			telegraph_started.emit()
		AIState.ATTACK:
			_play_anim("Attack", 0.05, 1.6)
		AIState.RECOVER:
			_play_anim("Idle", 0.20)
		AIState.STAGGER:
			_play_anim("Stagger", 0.05, 1.35)
		AIState.DEAD:
			_play_anim("Death", 0.10)

	ai_state_changed.emit(get_state_name())


func _play_anim(anim_name: String, blend: float = 0.14, speed: float = 1.0) -> void:
	if anim_player == null or not anim_player.has_animation(anim_name):
		return
	if _last_anim_name == anim_name and anim_name in ["Idle", "Chase"]:
		return
	_last_anim_name = anim_name
	anim_player.play(anim_name, blend, speed)


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif velocity.y < 0.0:
		velocity.y = -0.1


func _get_active_target() -> Node3D:
	if override_target != null and is_instance_valid(override_target):
		return override_target
	return target


func _get_distance_to_target() -> float:
	var t: Node3D = _get_active_target()
	if t == null:
		return INF
	var delta_pos: Vector3 = t.global_position - global_position
	delta_pos.y = 0.0
	return delta_pos.length()


func _get_direction_to_target() -> Vector3:
	var t: Node3D = _get_active_target()
	if t == null:
		return Vector3.ZERO
	var dir: Vector3 = t.global_position - global_position
	dir.y = 0.0
	return dir.normalized() if dir.length_squared() > 0.0001 else Vector3.ZERO


func _is_target_alive() -> bool:
	var t: Node3D = _get_active_target()
	if t == null or not is_instance_valid(t):
		return false
	if t == override_target:
		return true
	if t is Fighter:
		var fighter := t as Fighter
		if fighter.is_stealth:
			return false
		if fighter.health_component != null:
			return not fighter.health_component.is_dead
	if t is PlayerController:
		var player := t as PlayerController
		if player.health_component != null:
			return not player.health_component.is_dead
	return true


func _face_direction(dir: Vector3, delta: float) -> void:
	if visual_root == null or dir.length_squared() < 0.0001:
		return
	var target_yaw: float = atan2(dir.x, dir.z)
	visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, minf(1.0, rotation_speed * delta))


func _on_hit_received(dmg: float, knockback: Vector3, _source_position: Vector3) -> void:
	if current_state == AIState.DEAD:
		return
	_knockback_velocity = knockback
	_flash_timer = 0.10
	if visual_root != null and knockback.length_squared() > 0.01:
		_recoil = 1.0
		_recoil_dir = (visual_root.global_transform.basis.inverse() * knockback).normalized()
	damaged_at.emit(global_position + Vector3(0.0, 1.35, 0.0), dmg)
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
	_fall_down()
	defeated.emit()


## Visual-only flinch away from the blow (the mesh tips back; hitboxes stay put).
func _update_recoil(delta: float) -> void:
	if _custom_rig_holder == null or current_state == AIState.DEAD:
		return
	_recoil = move_toward(_recoil, 0.0, delta * 5.0)
	var amt: float = _recoil * (0.12 if is_boss else 0.34)
	_custom_rig_holder.rotation = Vector3(_recoil_dir.z * amt, 0.0, -_recoil_dir.x * amt)
	_custom_rig_holder.position = _recoil_dir * amt * 0.9


func _build_telegraph_decal() -> void:
	if _telegraph_decal != null or visual_root == null:
		return
	# Sized to the AttackHitbox (2.4 wide, reaching z 0.3..2.6) so the warning is honest.
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.4, 2.3)
	_telegraph_decal = MeshInstance3D.new()
	_telegraph_decal.name = "BossTelegraphDecal"
	_telegraph_decal.mesh = plane
	_telegraph_decal.material_override = CombatFX.shader_material("res://assets/shaders/telegraph.gdshader", {"fill": 0.0})
	_telegraph_decal.position = Vector3(0.0, 0.14, 1.45)
	_telegraph_decal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_telegraph_decal.visible = false
	visual_root.add_child(_telegraph_decal)


func _update_telegraph_decal(progress: float) -> void:
	if _telegraph_decal == null:
		return
	_telegraph_decal.visible = true
	(_telegraph_decal.material_override as ShaderMaterial).set_shader_parameter("fill", progress)


func _fall_down() -> void:
	if _custom_rig_holder == null:
		return
	var dur: float = 1.1 if is_boss else 0.45
	_death_tween = create_tween()
	_death_tween.tween_property(_custom_rig_holder, "rotation:x", -PI * 0.5, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_death_tween.tween_interval(0.5)
	_death_tween.tween_property(_custom_rig_holder, "scale", Vector3.ONE * 0.01, 0.5)
	_death_tween.tween_callback(_custom_rig_holder.hide)


func _restore_rig() -> void:
	if _death_tween != null:
		_death_tween.kill()
		_death_tween = null
	_recoil = 0.0
	if _custom_rig_holder != null:
		_custom_rig_holder.transform = Transform3D.IDENTITY
		_custom_rig_holder.visible = true


func _update_flash(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		_update_flash_shader(clampf(_flash_timer / 0.04, 0.0, 1.0))
	else:
		_update_flash_shader(0.0)


func _update_flash_shader(amount: float) -> void:
	for mat: ShaderMaterial in _toon_materials:
		mat.set_shader_parameter("flash_amount", amount)


func _set_core_glow(color: Color, energy: float) -> void:
	if _core_material == null:
		return
	_core_material.set_shader_parameter("emission_color", color)
	_core_material.set_shader_parameter("emission_energy", energy)
