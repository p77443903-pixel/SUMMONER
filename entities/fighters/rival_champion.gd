class_name RivalChampion
extends Fighter
## Sprint 3 AI Rival Champion: reuses the shared Fighter body, stats, weapons, dash and
## status hooks, driven by a compact perception -> chase -> strafe/strike brain.
## Rivals are hostile to the player Champion AND can brawl nearby realm mobs (PvPvE).

enum BrainState { IDLE, CHASE, STRAFE, RETURN, DEAD }

@export var aggro_range: float = 30.0
@export var leash_range: float = 52.0
@export var think_interval: float = 0.14
@export var dash_engage_min: float = 6.5
@export var dash_engage_max: float = 15.0
@export var rival_damage_multiplier: float = 0.9

var rival_display_name: String = "RIVAL"
var arena_manager: ArenaManager = null
var primary_target: Node3D = null
var home_position: Vector3 = Vector3.ZERO
var current_target: Node3D = null
var brain_state: BrainState = BrainState.IDLE

var _think_timer: float = 0.0
var _provoked_timer: float = 0.0
var _strafe_sign: float = 1.0
var _strafe_flip_timer: float = 0.0
var _dash_decision_timer: float = 2.0
var _stuck_timer: float = 0.0
var _last_pos: Vector3 = Vector3.ZERO
var _preferred_range: float = 1.9
var _attack_range: float = 2.55
var _name_tag: Label3D = null


func _ready() -> void:
	super._ready()
	_build_name_tag()
	if not damaged_at.is_connected(_on_rival_damaged):
		damaged_at.connect(_on_rival_damaged)


func _build_name_tag() -> void:
	if _name_tag != null:
		return
	_name_tag = Label3D.new()
	_name_tag.name = "RivalTag"
	_name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_tag.font_size = 42
	_name_tag.pixel_size = 0.0055
	_name_tag.outline_size = 10
	_name_tag.modulate = Color(1.0, 0.74, 0.34, 1.0)
	_name_tag.outline_modulate = Color(0.09, 0.03, 0.02, 0.95)
	_name_tag.position = Vector3(0.0, 2.42, 0.0)
	_name_tag.text = "RIVAL"
	add_child(_name_tag)


func configure_rival(champ_id: String, display_name: String, player_target: Node3D, manager: ArenaManager = null) -> void:
	rival_display_name = display_name
	primary_target = player_target
	arena_manager = manager
	# Rival attacks (projectiles) collide with world, player hurtbox and mob hurtboxes.
	projectile_layer = 256 # Layer 9: RivalAttack
	projectile_mask = 97 # World (1) | PlayerHurtbox (32) | EnemyHurtbox (64)
	configure_champion(champ_id, rival_damage_multiplier)
	var ranged: bool = (_attack_type == "ranged_rifle")
	_preferred_range = 9.5 if ranged else 1.85
	_attack_range = 13.0 if ranged else 2.55
	if _name_tag != null:
		_name_tag.text = "RIVAL  •  %s" % rival_display_name.to_upper()


func reset_rival(spawn_pos: Vector3) -> void:
	home_position = spawn_pos
	reset_fighter(spawn_pos)
	brain_state = BrainState.IDLE
	current_target = null
	_provoked_timer = 0.0
	_think_timer = randf_range(0.0, think_interval)
	_dash_decision_timer = randf_range(1.4, 2.6)
	_strafe_flip_timer = randf_range(1.0, 2.2)
	_strafe_sign = 1.0 if randf() > 0.5 else -1.0
	_stuck_timer = 0.0
	_last_pos = spawn_pos
	_move_intent = Vector2.ZERO
	if _name_tag != null:
		_name_tag.visible = true
		_name_tag.text = "RIVAL  •  %s" % rival_display_name.to_upper()


func is_alive() -> bool:
	return health_component != null and not health_component.is_dead


func _on_rival_damaged(_world_pos: Vector3, _damage: float) -> void:
	_provoked_timer = 12.0


func _physics_process(delta: float) -> void:
	_facing_yaw = 0.0
	if not is_alive():
		if brain_state != BrainState.DEAD:
			brain_state = BrainState.DEAD
			_move_intent = Vector2.ZERO
			if _name_tag != null:
				_name_tag.visible = false
		super._physics_process(delta)
		return

	if _provoked_timer > 0.0:
		_provoked_timer = maxf(0.0, _provoked_timer - delta)
	if _dash_decision_timer > 0.0:
		_dash_decision_timer -= delta

	_think_timer -= delta
	if _think_timer <= 0.0:
		_think_timer = think_interval
		_think()

	_steer_and_act(delta)
	super._physics_process(delta)


func _think() -> void:
	var picked: Node3D = _choose_target()
	current_target = picked
	if current_target == null:
		_move_intent = Vector2.ZERO
		if _flat_dist(global_position, home_position) > 2.5:
			brain_state = BrainState.RETURN
		else:
			brain_state = BrainState.IDLE
		return
	if primary_target != null and current_target == primary_target and _provoked_timer <= 0.0:
		if _flat_dist(global_position, home_position) > leash_range:
			current_target = null
			brain_state = BrainState.RETURN
			return
	var dist: float = _flat_dist(global_position, current_target.global_position)
	brain_state = BrainState.STRAFE if dist <= _attack_range + 2.2 else BrainState.CHASE


func _choose_target() -> Node3D:
	var player: Node3D = primary_target
	if player != null and _is_valid_target(player):
		var d: float = _flat_dist(global_position, player.global_position)
		var range_limit: float = aggro_range + (10.0 if _provoked_timer > 0.0 else 0.0)
		if d <= range_limit:
			return player
	if arena_manager != null:
		var best_mob: SentinelEnemy = null
		var best_d: float = 16.0
		for m: SentinelEnemy in arena_manager.active_mobs:
			if not is_instance_valid(m) or m.current_state == SentinelEnemy.AIState.DEAD:
				continue
			var md: float = _flat_dist(global_position, m.global_position)
			if md < best_d:
				best_d = md
				best_mob = m
		if best_mob != null:
			return best_mob
	return null


func _is_valid_target(node: Node3D) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	if node is Fighter:
		var f := node as Fighter
		return f.health_component != null and not f.health_component.is_dead
	if node is SentinelEnemy:
		return (node as SentinelEnemy).current_state != SentinelEnemy.AIState.DEAD
	return true


func _steer_and_act(delta: float) -> void:
	if current_target == null or not _is_valid_target(current_target):
		if brain_state == BrainState.RETURN:
			var home_dir: Vector3 = home_position - global_position
			home_dir.y = 0.0
			if home_dir.length() > 1.2:
				_move_along(home_dir)
			else:
				_move_intent = Vector2.ZERO
				brain_state = BrainState.IDLE
		else:
			_move_intent = Vector2.ZERO
		_track_stuck(delta, Vector3.ZERO)
		return

	var to_target: Vector3 = current_target.global_position - global_position
	to_target.y = 0.0
	var dist: float = to_target.length()
	if dist < 0.001:
		_move_intent = Vector2.ZERO
		return
	var dir: Vector3 = to_target / dist
	var is_player_target: bool = (current_target == primary_target)

	if dist > _preferred_range + 0.55:
		_move_along(dir)
		if _dash_decision_timer <= 0.0 and dist >= dash_engage_min and dist <= dash_engage_max:
			if trigger_dash(dir):
				_dash_decision_timer = randf_range(2.8, 4.6)
	elif dist < _preferred_range - 1.25 and _preferred_range > 4.0:
		# Ranged rivals keep distance from a closing opponent.
		_move_along(-dir)
	else:
		_strafe_flip_timer -= delta
		if _strafe_flip_timer <= 0.0:
			_strafe_flip_timer = randf_range(1.2, 2.6)
			_strafe_sign = -_strafe_sign
		var perp: Vector3 = Vector3(-dir.z, 0.0, dir.x) * _strafe_sign
		var radial: Vector3 = dir * (dist - _preferred_range) * 0.55
		if dist <= _attack_range and _attack_type != "ranged_rifle":
			_move_intent = Vector2.ZERO
		else:
			_move_along(perp + radial)

	if dist <= _attack_range and not is_attacking and _attack_cooldown_timer <= 0.05:
		_move_intent = Vector2.ZERO
		_face_target(dir)
		trigger_attack()
	elif dist <= _attack_range + 0.8 and not is_attacking and _move_intent.length_squared() < 0.01:
		_face_target(dir)

	# Evasive dash when the player is mid-swing nearby.
	if is_player_target and dist < 5.5 and _dash_decision_timer <= 0.0 and primary_target is PlayerFighter:
		var pf := primary_target as PlayerFighter
		if pf.is_attacking:
			var evade: Vector3 = -dir * 0.65 + Vector3(-dir.z, 0.0, dir.x) * _strafe_sign
			if trigger_dash(evade):
				_dash_decision_timer = randf_range(1.8, 3.0)

	_track_stuck(delta, dir)


func _track_stuck(delta: float, dir_to_target: Vector3) -> void:
	if _move_intent.length_squared() > 0.05:
		_stuck_timer += delta
		if _stuck_timer >= 0.7:
			if global_position.distance_to(_last_pos) < 0.35:
				_strafe_sign = -_strafe_sign
				var side: Vector3 = Vector3(-dir_to_target.z, 0.0, dir_to_target.x) * _strafe_sign
				trigger_jump()
				trigger_dash(side + dir_to_target * 0.4)
			_stuck_timer = 0.0
			_last_pos = global_position
	else:
		_stuck_timer = 0.0
		_last_pos = global_position


func _move_along(world_dir: Vector3) -> void:
	var flat := Vector3(world_dir.x, 0.0, world_dir.z)
	if flat.length_squared() < 0.0001:
		_move_intent = Vector2.ZERO
		return
	flat = flat.normalized()
	# With _facing_yaw = 0, Fighter maps intent (x, y) to world (x, 0, y).
	_move_intent = Vector2(flat.x, flat.z).limit_length(1.0)


func _face_target(dir: Vector3) -> void:
	if visual_root != null:
		visual_root.rotation.y = atan2(dir.x, dir.z)


func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
