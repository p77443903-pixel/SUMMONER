class_name Fighter
extends CharacterBody3D
## Shared modular base controller for ALL Champions (Player and future AI Rival Champions in Sprint 3).
## Handles movement, jump (coyote + buffer), DASH burst with cooldown, melee & ranged attacks, affinity scaling, and HP.

signal state_changed(state_label: String)
signal defeated()
signal jumped()
signal landed(impact_speed: float)
signal dashed()
signal attack_started(attack_type: String)
signal dash_cooldown_updated(remaining: float, total: float)
signal hit_landed_on(world_pos: Vector3, damage: float)
signal damaged_at(world_pos: Vector3, damage: float)
signal damage_blocked(reason: String, world_pos: Vector3)
signal counter_triggered(source_position: Vector3)

@export var gravity: float = 28.0
@export var jump_velocity: float = 11.4
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12
@export var ground_acceleration: float = 36.0
@export var ground_deceleration: float = 32.0
@export var air_acceleration: float = 16.0
@export var rotation_speed: float = 14.0
@export var knockback_decay: float = 18.0

@export var visual_root: Node3D
@export var health_component: HealthComponent
@export var hurtbox: Hurtbox
@export var attack_hitbox: Hitbox
@export var slash_arc: MeshInstance3D

var champion_id: String = "aurelius"
var champion_data: Dictionary = {}
var affinity_damage_multiplier: float = 1.0
var bonus_weapon_damage: float = 0.0
var is_attacking: bool = false
var is_dashing: bool = false
var is_running: bool = false

# Sprint 2 combat status buffs (reused by Player and future AI Rivals).
var shield_timer: float = 0.0
var speed_buff_timer: float = 0.0
var speed_buff_mult: float = 1.0
var stealth_timer: float = 0.0
var fire_rate_buff_timer: float = 0.0
var fire_rate_mult: float = 1.0
var invuln_timer: float = 0.0
var counterstance_timer: float = 0.0

var is_stealth: bool:
	get:
		return stealth_timer > 0.0

var is_shielded: bool:
	get:
		return shield_timer > 0.0

var is_countering: bool:
	get:
		return counterstance_timer > 0.0

var _move_intent: Vector2 = Vector2.ZERO # Local/camera-relative normalized intent
var _facing_yaw: float = 0.0
var _walk_speed: float = 5.5
var _dash_speed: float = 15.0
var _dash_duration: float = 0.20
var _dash_cooldown: float = 1.4
var _attack_damage: float = 25.0
var _attack_cooldown: float = 0.45
var _attack_duration: float = 0.34
var _attack_active_start: float = 0.06
var _attack_active_end: float = 0.22
var _attack_knockback: float = 7.0
var _attack_type: String = "melee_cleave"
var _projectile_speed: float = 34.0
var _projectile_lifetime: float = 0.95
var _slash_color: Color = Color(1.0, 0.84, 0.28, 0.88)

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _attack_timer: float = 0.0
var _attack_cooldown_timer: float = 0.0
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_dir: Vector3 = Vector3.FORWARD
var _muzzle_flash_timer: float = 0.0
var _knockback_velocity: Vector3 = Vector3.ZERO
var _flash_timer: float = 0.0
var _anim_time: float = 0.0
var _last_state_label: String = "READY"
var _combo_toggle: bool = false
var _visual_transparency: float = 0.0
var _was_on_floor: bool = true
var _prev_vy: float = 0.0

var _rig: Dictionary = {}
var _toon_materials: Array[ShaderMaterial] = []
var _slash_mat: StandardMaterial3D
var _trail_mat: ShaderMaterial = null # Crescent trail (Aurelius & Vesper).
var _lean_yaw: float = 0.0
var kit: GodKit = null # GOD-only combat kit (null for every other Champion).
var _contact_shadow: MeshInstance3D = null

# Ranged projectile collision overrides (PlayerAttack layer/mask by default; AI rivals retune).
var projectile_layer: int = 8
var projectile_mask: int = 577 # World (1) | EnemyHurtbox (64) | RivalHurtbox (512)


func _ready() -> void:
	if attack_hitbox != null:
		attack_hitbox.set_active(false)
		attack_hitbox.hit_landed.connect(func(hb: Hurtbox) -> void: hit_landed_on.emit(hb.global_position, get_effective_damage()))

	if hurtbox != null and health_component != null:
		hurtbox.health_component = health_component
		hurtbox.guard_callback = _try_guard_incoming_hit
		hurtbox.hit_received.connect(_on_hit_received)

	if health_component != null:
		health_component.died.connect(_on_died)

	if slash_arc != null:
		_slash_mat = StandardMaterial3D.new()
		_slash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_slash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_slash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		slash_arc.material_override = _slash_mat
		slash_arc.visible = false

	_build_contact_shadow()


func _build_contact_shadow() -> void:
	if _contact_shadow != null:
		return
	_contact_shadow = MeshInstance3D.new()
	_contact_shadow.name = "ContactShadow"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.68
	cm.bottom_radius = 0.68
	cm.height = 0.02
	cm.radial_segments = 16
	_contact_shadow.mesh = cm
	_contact_shadow.position = Vector3(0.0, 0.03, 0.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.04, 0.05, 0.10, 0.44)
	_contact_shadow.material_override = mat
	_contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_contact_shadow)


func configure_champion(champ_id: String, damage_mult: float = 1.0) -> void:
	champion_id = champ_id
	champion_data = ChampionRegistry.get_champion(champ_id)
	affinity_damage_multiplier = damage_mult

	_walk_speed = float(champion_data["walk_speed"])
	_dash_speed = float(champion_data["dash_speed"])
	_dash_duration = float(champion_data["dash_duration"])
	_dash_cooldown = float(champion_data["dash_cooldown"])
	_attack_damage = float(champion_data["attack_damage"])
	_attack_cooldown = float(champion_data["attack_cooldown"])
	_attack_duration = float(champion_data["attack_duration"])
	_attack_active_start = float(champion_data["attack_active_start"])
	_attack_active_end = float(champion_data["attack_active_end"])
	_attack_knockback = float(champion_data["attack_knockback"])
	_attack_type = champion_data["attack_type"] as String
	_slash_color = champion_data["slash_color"] as Color
	if champion_data.has("projectile_speed"):
		_projectile_speed = float(champion_data["projectile_speed"])
	if champion_data.has("projectile_lifetime"):
		_projectile_lifetime = float(champion_data["projectile_lifetime"])

	if health_component != null:
		health_component.max_health = float(champion_data["max_hp"])
		health_component.reset_health()

	if attack_hitbox != null:
		attack_hitbox.damage = get_effective_damage()
		attack_hitbox.knockback_force = _attack_knockback
		var col_shape := attack_hitbox.get_node_or_null("AttackShape") as CollisionShape3D
		if col_shape != null and col_shape.shape is BoxShape3D:
			(col_shape.shape as BoxShape3D).size = champion_data["hitbox_size"] as Vector3
		attack_hitbox.position = Vector3(0.0, 1.05, float(champion_data["hitbox_offset_z"]))

	if slash_arc != null and _slash_mat != null:
		_slash_mat.albedo_color = _slash_color
		var sr: float = float(champion_data["slash_radius"])
		if sr > 0.0:
			var tm := TorusMesh.new()
			tm.inner_radius = sr * 0.65
			tm.outer_radius = sr
			tm.rings = 18
			tm.ring_segments = 6
			slash_arc.mesh = tm
		_trail_mat = null
		slash_arc.material_override = _slash_mat
		slash_arc.position = Vector3(0.0, 1.08, 0.65)
		slash_arc.rotation = Vector3.ZERO
		if champ_id in ["aurelius", "vesper"]:
			var scythe: bool = champ_id == "vesper"
			# Vesper: longer, thinner sickle. Aurelius: broad greatsword cleave.
			slash_arc.mesh = CombatFX.crescent_mesh(3.6 if scythe else 3.0, 1.05 if scythe else 1.45, 4.0 if scythe else 3.2)
			_trail_mat = CombatFX.shader_material("res://assets/shaders/slash_trail.gdshader", {"trail_color": _slash_color if scythe else Color(1.0, 0.52, 0.04)})
			slash_arc.material_override = _trail_mat
			slash_arc.position = Vector3(0.0, 1.05, 0.15)

	if visual_root != null:
		var holder := visual_root.get_node_or_null("ChampionModel") as Node3D
		if holder == null:
			holder = Node3D.new()
			holder.name = "ChampionModel"
			visual_root.add_child(holder)
		_rig = ChampionVisualBuilder.build(holder, champion_data)
		_toon_materials = _rig["materials"] as Array[ShaderMaterial]

	kit = GodKit.new(self) if champ_id == "aurelius" and self is PlayerFighter else null


func get_effective_damage() -> float:
	return (_attack_damage + bonus_weapon_damage) * affinity_damage_multiplier


func get_dash_cooldown_remaining() -> float:
	return _dash_cooldown_timer


func trigger_jump() -> void:
	if health_component != null and health_component.is_dead:
		return
	_jump_buffer_timer = jump_buffer_time


func trigger_dash(world_dir_override: Vector3 = Vector3.ZERO) -> bool:
	if health_component != null and health_component.is_dead:
		return false
	if is_dashing or _dash_cooldown_timer > 0.0:
		return false

	var dir: Vector3 = world_dir_override
	if dir.length_squared() < 0.01:
		dir = _get_world_move_direction()
	if dir.length_squared() < 0.01:
		dir = _get_visual_forward()
	dir.y = 0.0
	_dash_dir = dir.normalized()

	is_dashing = true
	if is_attacking:
		is_attacking = false
		if attack_hitbox != null:
			attack_hitbox.set_active(false)
		if slash_arc != null:
			slash_arc.visible = false
	_dash_timer = _dash_duration
	_dash_cooldown_timer = _dash_cooldown
	if visual_root != null:
		visual_root.rotation.y = atan2(_dash_dir.x, _dash_dir.z)
		visual_root.scale = Vector3(0.92, 0.90, 1.16)
	dashed.emit()
	dash_cooldown_updated.emit(_dash_cooldown_timer, _dash_cooldown)
	return true


func trigger_attack() -> bool:
	if health_component != null and health_component.is_dead:
		return false
	if is_attacking or _attack_cooldown_timer > 0.0:
		return false
	if kit != null and not kit.prepare_attack():
		return false

	is_attacking = true
	_attack_timer = 0.0
	var rate_div: float = fire_rate_mult if fire_rate_buff_timer > 0.0 else 1.0
	_attack_cooldown_timer = _attack_cooldown / maxf(0.1, rate_div)
	_combo_toggle = not _combo_toggle

	if _attack_type == "ranged_rifle":
		_fire_rifle_projectile()
	else:
		if attack_hitbox != null:
			attack_hitbox.damage = get_effective_damage()
		var fwd: Vector3 = _get_visual_forward()
		velocity.x += fwd.x * 2.8
		velocity.z += fwd.z * 2.8

	if kit != null:
		kit.attack_performed()
	attack_started.emit(_attack_type)
	return true


func apply_shield(duration: float) -> void:
	shield_timer = maxf(shield_timer, duration)


func apply_speed_buff(mult: float, duration: float) -> void:
	speed_buff_mult = mult
	speed_buff_timer = maxf(speed_buff_timer, duration)


func apply_stealth(duration: float, alpha_value: float = 0.35) -> void:
	stealth_timer = maxf(stealth_timer, duration)
	set_visual_transparency(clampf(1.0 - alpha_value, 0.0, 0.92))


func apply_fire_rate_buff(mult: float, duration: float) -> void:
	fire_rate_mult = mult
	fire_rate_buff_timer = maxf(fire_rate_buff_timer, duration)


func apply_invulnerability(duration: float) -> void:
	invuln_timer = maxf(invuln_timer, duration)


func apply_counterstance(duration: float) -> void:
	counterstance_timer = maxf(counterstance_timer, duration)


func set_visual_transparency(value: float) -> void:
	_visual_transparency = clampf(value, 0.0, 0.95)
	if visual_root == null:
		return
	_apply_transparency_recursive(visual_root, _visual_transparency)


func _apply_transparency_recursive(node: Node, value: float) -> void:
	if node is MeshInstance3D and node != slash_arc:
		(node as MeshInstance3D).transparency = value
	for child: Node in node.get_children():
		_apply_transparency_recursive(child, value)


func reset_fighter(spawn_pos: Vector3) -> void:
	if kit != null:
		kit.reset()
	global_position = spawn_pos
	velocity = Vector3.ZERO
	_knockback_velocity = Vector3.ZERO
	_move_intent = Vector2.ZERO
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_attack_timer = 0.0
	_attack_cooldown_timer = 0.0
	_dash_timer = 0.0
	_dash_cooldown_timer = 0.0
	_muzzle_flash_timer = 0.0
	_flash_timer = 0.0
	shield_timer = 0.0
	speed_buff_timer = 0.0
	speed_buff_mult = 1.0
	stealth_timer = 0.0
	fire_rate_buff_timer = 0.0
	fire_rate_mult = 1.0
	invuln_timer = 0.0
	counterstance_timer = 0.0
	is_attacking = false
	is_dashing = false
	is_running = false
	_was_on_floor = true
	_prev_vy = 0.0
	if _contact_shadow != null:
		_contact_shadow.visible = true
		_contact_shadow.position = Vector3(0.0, 0.03, 0.0)
		_contact_shadow.scale = Vector3.ONE

	set_visual_transparency(0.0)
	if attack_hitbox != null:
		attack_hitbox.set_active(false)
	if slash_arc != null:
		slash_arc.visible = false
	if visual_root != null:
		visual_root.rotation = Vector3.ZERO
		visual_root.position = Vector3.ZERO
		visual_root.scale = Vector3.ONE
	if hurtbox != null:
		hurtbox.set_deferred("monitoring", true)
		hurtbox.set_deferred("monitorable", true)
	if health_component != null:
		health_component.reset_health()

	_update_flash_shader(0.0)
	dash_cooldown_updated.emit(0.0, _dash_cooldown)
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
		return

	if kit != null:
		kit.update(delta)
	_update_attack_state(delta)
	_update_movement(delta)
	_apply_gravity(delta)
	_process_jump()

	velocity.x += _knockback_velocity.x * delta * 8.0
	velocity.z += _knockback_velocity.z * delta * 8.0
	_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, knockback_decay * delta)

	_prev_vy = velocity.y
	move_and_slide()

	var now_floor: bool = is_on_floor()
	if now_floor and not _was_on_floor and _prev_vy < -4.0:
		var impact: float = absf(_prev_vy)
		var squash_amt: float = clampf(impact / 28.0, 0.08, 0.24)
		if visual_root != null:
			visual_root.scale = Vector3(1.0 + squash_amt * 0.85, 1.0 - squash_amt, 1.0 + squash_amt * 0.85)
		landed.emit(impact)
	_was_on_floor = now_floor

	_update_contact_shadow()
	_update_procedural_animation(delta)
	_update_state_label()


func _update_contact_shadow() -> void:
	if _contact_shadow == null:
		return
	if is_on_floor():
		_contact_shadow.position = Vector3(0.0, 0.03, 0.0)
		_contact_shadow.scale = Vector3.ONE
		return
	var w3d := get_world_3d()
	if w3d == null or w3d.direct_space_state == null:
		return
	var origin: Vector3 = global_position + Vector3(0.0, 0.25, 0.0)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + Vector3(0.0, -9.0, 0.0), 1)
	query.collide_with_areas = false
	var hit: Dictionary = w3d.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		_contact_shadow.visible = false
	else:
		_contact_shadow.visible = true
		var hit_y: float = (hit["position"] as Vector3).y
		var height: float = maxf(0.0, global_position.y - hit_y)
		_contact_shadow.global_position = Vector3(global_position.x, hit_y + 0.03, global_position.z)
		var s: float = clampf(1.0 - height * 0.08, 0.42, 1.0)
		_contact_shadow.scale = Vector3(s, 1.0, s)


func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if _jump_buffer_timer > 0.0:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)

	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)
		dash_cooldown_updated.emit(_dash_cooldown_timer, _dash_cooldown)

	if _muzzle_flash_timer > 0.0:
		_muzzle_flash_timer = maxf(0.0, _muzzle_flash_timer - delta)
		var mf: Node3D = _rig.get("muzzle_flash") as Node3D
		if mf != null:
			mf.visible = _muzzle_flash_timer > 0.0

	if shield_timer > 0.0:
		shield_timer = maxf(0.0, shield_timer - delta)
	if speed_buff_timer > 0.0:
		speed_buff_timer = maxf(0.0, speed_buff_timer - delta)
		if speed_buff_timer == 0.0:
			speed_buff_mult = 1.0
	if stealth_timer > 0.0:
		stealth_timer = maxf(0.0, stealth_timer - delta)
		if stealth_timer == 0.0:
			set_visual_transparency(0.0)
	if fire_rate_buff_timer > 0.0:
		fire_rate_buff_timer = maxf(0.0, fire_rate_buff_timer - delta)
		if fire_rate_buff_timer == 0.0:
			fire_rate_mult = 1.0
	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)
	if counterstance_timer > 0.0:
		counterstance_timer = maxf(0.0, counterstance_timer - delta)


func _update_attack_state(delta: float) -> void:
	if not is_attacking:
		return

	_attack_timer += delta
	_update_trail()
	if _attack_type != "ranged_rifle":
		var in_active: bool = _attack_timer >= _attack_active_start and _attack_timer <= _attack_active_end
		if attack_hitbox != null:
			attack_hitbox.set_active(in_active)
		if _trail_mat == null and slash_arc != null and float(champion_data.get("slash_radius", 0.0)) > 0.0:
			slash_arc.visible = in_active
			var t: float = clampf((_attack_timer - _attack_active_start) / maxf(0.01, _attack_active_end - _attack_active_start), 0.0, 1.0)
			var dir_mult: float = -1.0 if _combo_toggle else 1.0
			slash_arc.rotation.y = lerpf(-1.2 * dir_mult, 1.2 * dir_mult, t)
			slash_arc.scale = Vector3.ONE * lerpf(0.86, 1.15, sin(t * PI))

	if _attack_timer >= _attack_duration:
		is_attacking = false
		if attack_hitbox != null:
			attack_hitbox.set_active(false)
		if slash_arc != null:
			slash_arc.visible = false


## Sweeps the crescent through the strike and lets it linger briefly as it fades.
func _update_trail() -> void:
	if _trail_mat == null or slash_arc == null:
		return
	var start: float = _attack_active_start * 0.6
	var span: float = _attack_active_end - start
	var end: float = _attack_active_end + 0.10
	slash_arc.visible = _attack_timer >= start and _attack_timer < end
	var t: float = clampf((_attack_timer - start) / maxf(0.01, span), 0.0, 1.0)
	var side: float = -1.0 if _combo_toggle else 1.0
	_trail_mat.set_shader_parameter("progress", t)
	_trail_mat.set_shader_parameter("fade", clampf((end - _attack_timer) / 0.10, 0.0, 1.0))
	slash_arc.scale = Vector3(side, 1.0, 1.0) # Mirrors the sweep on alternate swings.
	slash_arc.rotation = Vector3(0.0, lerpf(-0.45, 0.45, t) * side, 0.22 * side)


## Body lean into acceleration, turns and dashes. Applied to the model only, never the hitbox.
func _update_lean(delta: float) -> void:
	var model := visual_root.get_node_or_null("ChampionModel") as Node3D
	if model == null:
		return
	var yaw: float = visual_root.rotation.y
	var turn: float = wrapf(yaw - _lean_yaw, -PI, PI) / maxf(delta, 0.001)
	_lean_yaw = yaw
	var speed: float = clampf(Vector2(velocity.x, velocity.z).length() / maxf(1.0, _walk_speed), 0.0, 1.0)
	var pitch_to: float = 0.34 if is_dashing else 0.12 * speed
	var roll_to: float = clampf(-turn * 0.035, -0.22, 0.22) * speed
	model.rotation.x = lerpf(model.rotation.x, pitch_to, minf(1.0, delta * 14.0))
	model.rotation.z = lerpf(model.rotation.z, roll_to, minf(1.0, delta * 10.0))


func _update_movement(delta: float) -> void:
	if is_dashing:
		_dash_timer -= delta
		velocity.x = _dash_dir.x * _dash_speed
		velocity.z = _dash_dir.z * _dash_speed
		if _dash_timer <= 0.0:
			is_dashing = false
		return

	var move_dir: Vector3 = _get_world_move_direction()
	is_running = move_dir.length_squared() > 0.01
	var buff_mult: float = speed_buff_mult if speed_buff_timer > 0.0 else 1.0
	var speed: float = _walk_speed * buff_mult * (0.55 if is_attacking and _attack_type != "ranged_rifle" else 1.0)
	var accel: float = (ground_acceleration if is_running else ground_deceleration) if is_on_floor() else air_acceleration
	velocity.x = move_toward(velocity.x, move_dir.x * speed, accel * delta)
	velocity.z = move_toward(velocity.z, move_dir.z * speed, accel * delta)

	if move_dir.length_squared() > 0.01 and visual_root != null and not is_attacking:
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, atan2(move_dir.x, move_dir.z), minf(1.0, rotation_speed * delta))


func _get_world_move_direction() -> Vector3:
	if _move_intent.length_squared() < 0.0001:
		return Vector3.ZERO
	var yaw_basis := Basis(Vector3.UP, _facing_yaw)
	var forward: Vector3 = -(yaw_basis * Vector3.FORWARD)
	var right: Vector3 = yaw_basis * Vector3.RIGHT
	var world_dir: Vector3 = (right * _move_intent.x) + (forward * _move_intent.y)
	world_dir.y = 0.0
	return world_dir.normalized() if world_dir.length_squared() > 0.0001 else Vector3.ZERO


func _fire_rifle_projectile() -> void:
	var muzzle_node: Node3D = _rig.get("muzzle_node") as Node3D
	var origin: Vector3 = muzzle_node.global_position if muzzle_node != null else global_position + Vector3(0.0, 1.1, 0.0)
	var dir: Vector3 = _get_visual_forward()
	var proj := FighterProjectile.new()
	get_parent().add_child(proj)
	proj.collision_layer = projectile_layer
	proj.collision_mask = projectile_mask
	proj.launch(origin, dir, get_effective_damage(), _projectile_speed, _attack_knockback, _projectile_lifetime, _slash_color)
	proj.hit_target.connect(func(p: Vector3, d: float) -> void: hit_landed_on.emit(p, d))
	_muzzle_flash_timer = 0.07
	var mf: Node3D = _rig.get("muzzle_flash") as Node3D
	if mf != null:
		mf.visible = true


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
			visual_root.scale = Vector3(0.88, 1.16, 0.88)
		jumped.emit()


func _update_procedural_animation(delta: float) -> void:
	if visual_root == null or _rig.is_empty():
		return
	visual_root.scale = visual_root.scale.lerp(Vector3.ONE, minf(1.0, delta * 12.0))
	if _rig.has("cape_chains"): # GOD rig: full pose state machine.
		_update_lean(delta)
		visual_root.rotation.x = lerpf(visual_root.rotation.x, 0.0, delta * 12.0)
		var anim: GodAnimator = kit.animator if kit != null else _npc_animator()
		anim.animate(self, _rig, delta)
		return

	var l_arm: Node3D = _rig["left_arm"] as Node3D
	var r_arm: Node3D = _rig["right_arm"] as Node3D
	var l_leg: Node3D = _rig["left_leg"] as Node3D
	var r_leg: Node3D = _rig["right_leg"] as Node3D
	var scarf: Node3D = _rig["scarf"] as Node3D

	_update_lean(delta)

	var horiz: float = Vector2(velocity.x, velocity.z).length()
	var moving: bool = horiz > 0.35
	_anim_time += delta * (13.0 if is_dashing else (10.5 if moving else 2.6))

	if moving and is_on_floor():
		var s: float = sin(_anim_time)
		visual_root.position.y = absf(cos(_anim_time)) * 0.06
		visual_root.rotation.x = lerpf(visual_root.rotation.x, 0.24 if is_dashing else 0.10, delta * 12.0)
		l_leg.rotation.x = s * 0.58
		r_leg.rotation.x = -s * 0.58
		l_arm.rotation.x = -s * 0.44
		scarf.rotation.x = 0.42 + sin(_anim_time * 1.4) * 0.14
	else:
		visual_root.position.y = lerpf(visual_root.position.y, sin(_anim_time) * 0.03, delta * 8.0)
		visual_root.rotation.x = lerpf(visual_root.rotation.x, 0.26 if is_dashing else 0.0, delta * 12.0)
		l_leg.rotation.x = lerpf(l_leg.rotation.x, 0.0, delta * 12.0)
		r_leg.rotation.x = lerpf(r_leg.rotation.x, 0.0, delta * 12.0)
		l_arm.rotation.x = lerpf(l_arm.rotation.x, 0.0, delta * 12.0)
		scarf.rotation.x = 0.18 + sin(_anim_time * 1.4) * 0.08

	if is_attacking:
		var t: float = clampf(_attack_timer / maxf(0.01, _attack_duration), 0.0, 1.0)
		if _attack_type == "ranged_rifle":
			r_arm.rotation = Vector3(-0.22 - (1.0 - t) * 0.18, 0.0, 0.0)
		elif _attack_type == "twin_slash":
			var swing_y: float = lerpf(-1.0, 1.1, t) * (-1.0 if _combo_toggle else 1.0)
			r_arm.rotation = Vector3(-0.35, swing_y, -0.4)
			l_arm.rotation = Vector3(-0.35, -swing_y, 0.4)
		else:
			var swing_y: float = lerpf(-1.25, 1.35, t) * (-1.0 if _combo_toggle else 1.0)
			r_arm.rotation = Vector3(-0.38, swing_y, -0.48)
	else:
		r_arm.rotation.x = lerpf(r_arm.rotation.x, sin(_anim_time) * (0.35 if moving else 0.04), delta * 12.0)
		r_arm.rotation.y = lerpf(r_arm.rotation.y, 0.0, delta * 12.0)
		r_arm.rotation.z = lerpf(r_arm.rotation.z, 0.0, delta * 12.0)


var _fallback_animator: GodAnimator = null


## Locomotion animation for a GOD model driven by AI (rivals).
func _npc_animator() -> GodAnimator:
	if _fallback_animator == null:
		_fallback_animator = GodAnimator.new()
	if is_attacking and _fallback_animator.current_action() == "":
		_fallback_animator.play("sword_1", _attack_duration)
	return _fallback_animator


func _get_visual_forward() -> Vector3:
	if visual_root != null:
		return (visual_root.global_transform.basis * Vector3.BACK).normalized()
	return Vector3.BACK


func _try_guard_incoming_hit(_dmg: float, source_position: Vector3) -> bool:
	if is_dashing:
		damage_blocked.emit("EVADE", global_position + Vector3(0.0, 1.2, 0.0))
		return true
	if invuln_timer > 0.0:
		damage_blocked.emit("INVULN", global_position + Vector3(0.0, 1.2, 0.0))
		return true
	if counterstance_timer > 0.0:
		counterstance_timer = 0.0
		damage_blocked.emit("PARRY", global_position + Vector3(0.0, 1.2, 0.0))
		counter_triggered.emit(source_position)
		if kit != null:
			kit.on_parry()
		return true
	if shield_timer > 0.0:
		damage_blocked.emit("BLOCK", global_position + Vector3(0.0, 1.2, 0.0))
		return true
	return false


func _on_hit_received(dmg: float, knockback: Vector3, _source_position: Vector3) -> void:
	if is_dashing or invuln_timer > 0.0 or shield_timer > 0.0:
		return
	if kit != null:
		kit.on_hit()
		if kit.damage_scale() < 1.0 and health_component != null and not health_component.is_dead:
			health_component.heal(dmg * (1.0 - kit.damage_scale())) # Guard absorbs part of the blow.
			dmg *= kit.damage_scale()
	_knockback_velocity = knockback * 1.1
	_flash_timer = 0.10
	damaged_at.emit(global_position + Vector3(0.0, 1.1, 0.0), dmg)


func _on_died() -> void:
	is_attacking = false
	is_dashing = false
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
		_update_flash_shader(clampf(_flash_timer / 0.04, 0.0, 1.0)) # Full white, then a 40 ms tail.
	else:
		_update_flash_shader(0.0)


func _update_flash_shader(amount: float) -> void:
	for mat: ShaderMaterial in _toon_materials:
		mat.set_shader_parameter("flash_amount", amount)


func _update_state_label() -> void:
	var label: String = "READY"
	if is_dashing:
		label = "DASH"
	elif is_attacking:
		label = "FIRE" if _attack_type == "ranged_rifle" else "ATTACK"
	elif not is_on_floor():
		label = "AIRBORNE"
	elif is_running:
		label = "MOVING"
	_emit_state_if_changed(label)


func _emit_state_if_changed(label: String) -> void:
	if label != _last_state_label:
		_last_state_label = label
		state_changed.emit(label)
