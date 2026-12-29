class_name CovenantAlly
extends Fighter
## AI squadmate (NOT a networked player) that follows and assists the GOD Captain.

var captain: Fighter
var slot_offset := Vector3.ZERO
var assist: bool = false
var revive_timer: float = 0.0
var tag: Label3D

var _think: float = 0.0
var _target: Node3D = null


func _ready() -> void:
	super._ready()
	tag = Label3D.new()
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 36
	tag.pixel_size = 0.005
	tag.outline_size = 10
	tag.modulate = Color(0.55, 0.85, 1.0)
	tag.position = Vector3(0.0, 2.45, 0.0)
	add_child(tag)


func is_alive() -> bool:
	return health_component != null and not health_component.is_dead


func _physics_process(delta: float) -> void:
	if captain != null and not is_alive():
		revive_timer -= delta
		if revive_timer <= 0.0:
			reset_fighter(captain.global_position + slot_offset)
	elif captain != null:
		_facing_yaw = 0.0
		_think -= delta
		if _think <= 0.0:
			_think = 0.15
			_pick_target()
		_steer()
	super._physics_process(delta)


func _on_died() -> void:
	revive_timer = GodBalance.ALLY_REVIVE_SEC
	super._on_died()


func _pick_target() -> void:
	_target = null
	if not assist:
		return
	var best: float = GodBalance.ALLY_ENGAGE_RANGE
	for node: Node in get_tree().get_nodes_in_group("god_hostile"):
		var hostile := node as Node3D
		var hp: Variant = hostile.get("health_component")
		if hp == null or (hp as HealthComponent).is_dead or not hostile.visible:
			continue
		var d: float = captain.global_position.distance_to(hostile.global_position)
		if d < best:
			best = d
			_target = hostile


func _steer() -> void:
	var home: Vector3 = captain.global_position + slot_offset
	if global_position.distance_to(captain.global_position) > GodBalance.ALLY_LEASH:
		global_position = home
		velocity = Vector3.ZERO
	var ranged: bool = _attack_type == "ranged_rifle"
	var goal: Vector3 = home
	var stop: float = 0.8
	if _target != null and is_instance_valid(_target):
		goal = _target.global_position
		stop = 8.0 if ranged else 2.0
	var to: Vector3 = goal - global_position
	to.y = 0.0
	if to.length() > stop:
		var dir: Vector3 = to.normalized()
		_move_intent = Vector2(dir.x, dir.z)
		if is_on_wall():
			trigger_jump()
	else:
		_move_intent = Vector2.ZERO
		if _target != null and not is_attacking:
			if visual_root != null:
				visual_root.rotation.y = atan2(to.x, to.z)
			trigger_attack()
