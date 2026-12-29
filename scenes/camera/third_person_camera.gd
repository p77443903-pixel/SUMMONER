class_name ThirdPersonCamera
extends Node3D
## Smooth third-person follow camera supporting desktop orbit and multi-touch look.

@export var target: Node3D
@export var follow_offset: Vector3 = Vector3(0.0, 1.55, 0.0)
@export var follow_smoothness: float = 10.0
@export var mouse_sensitivity: float = 0.0055
@export var touch_sensitivity: float = 0.006
@export var key_orbit_speed: float = 2.0
@export var min_pitch_deg: float = -55.0
@export var max_pitch_deg: float = 18.0
@export var spring_length: float = 6.2
@export var collision_pull_margin: float = 0.38
@export var min_camera_distance: float = 1.15
## Layer 1 (World: arena floor/pillars/walls) + Layer 4 (Enemy: Sentinel/Boss bodies) so the
## camera pulls forward against boss geometry too, not just static level architecture.
@export_flags_3d_physics var collision_mask: int = 1 | 4

@export var pitch_pivot: Node3D
@export var spring_arm: SpringArm3D
@export var camera: Camera3D

var yaw: float = 0.0
var pitch: float = deg_to_rad(-18.0)
var current_distance: float = 6.2
var reduced_motion: bool = false

var _right_mouse_dragging: bool = false
var _look_touch_index: int = -1
var _shake_timer: float = 0.0
var _shake_duration: float = 0.0
var _shake_intensity: float = 0.0
var _kick: Vector2 = Vector2.ZERO
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	current_distance = spring_length
	if spring_arm != null:
		spring_arm.spring_length = 0.0
		# We drive the sphere shape-cast and center raycast explicitly in _resolve_camera_collision
		# against World + Enemy/Boss layers so SpringArm3D never overwrites camera.position.z or
		# caches a shrunk hit_length that prevents easing back out after clearing an obstruction.
		spring_arm.collision_mask = 0
		spring_arm.margin = collision_pull_margin
		var target_rid: RID = _get_target_rid()
		if target_rid.is_valid():
			spring_arm.add_excluded_object(target_rid)
	_apply_rotation()
	if target != null:
		global_position = target.global_position + follow_offset


func _get_target_rid() -> RID:
	return (target as CollisionObject3D).get_rid() if target is CollisionObject3D else RID()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_right_mouse_dragging = mb.pressed

	elif event is InputEventMouseMotion and _right_mouse_dragging:
		var mm := event as InputEventMouseMotion
		orbit(-mm.relative.x * mouse_sensitivity, -mm.relative.y * mouse_sensitivity)

	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		var viewport_width: float = get_viewport().get_visible_rect().size.x
		if touch.pressed:
			# Reserve right side of the screen for camera look so left thumb drives the joystick.
			if _look_touch_index == -1 and touch.position.x >= viewport_width * 0.42:
				_look_touch_index = touch.index
		elif touch.index == _look_touch_index:
			_look_touch_index = -1

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _look_touch_index:
			orbit(-drag.relative.x * touch_sensitivity, -drag.relative.y * touch_sensitivity)


func orbit(delta_yaw: float, delta_pitch: float) -> void:
	yaw += delta_yaw
	pitch = clampf(pitch + delta_pitch, deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))
	_apply_rotation()


func trigger_shake(intensity: float = 0.28, duration: float = 0.28) -> void:
	if reduced_motion:
		return
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_duration = maxf(duration, 0.05)
	_shake_timer = maxf(_shake_timer, duration)


## Directional impact kick: the view jolts along the blow, then settles.
func kick(world_dir: Vector3, strength: float) -> void:
	if reduced_motion or camera == null:
		return
	var local: Vector3 = camera.global_transform.basis.inverse() * world_dir
	var screen := Vector2(local.x, local.y - local.z * 0.6)
	if screen.length_squared() > 0.001:
		_kick = screen.normalized() * strength


func get_kick() -> Vector2:
	return _kick


func snap_to_target() -> void:
	if target != null:
		global_position = target.global_position + follow_offset
	_apply_rotation()
	_resolve_camera_collision(1.0, true)


func reset_camera() -> void:
	yaw = 0.0
	pitch = deg_to_rad(-18.0)
	_look_touch_index = -1
	_right_mouse_dragging = false
	_shake_timer = 0.0
	_shake_intensity = 0.0
	_kick = Vector2.ZERO
	current_distance = spring_length
	snap_to_target()


func _physics_process(delta: float) -> void:
	var key_orbit: float = Input.get_axis(&"camera_right", &"camera_left")
	if absf(key_orbit) > 0.01:
		orbit(key_orbit * key_orbit_speed * delta, 0.0)

	if target == null:
		return

	var desired_pos: Vector3 = target.global_position + follow_offset
	var weight: float = 1.0 - exp(-follow_smoothness * delta)
	global_position = global_position.lerp(desired_pos, clampf(weight, 0.0, 1.0))

	_resolve_camera_collision(delta, false)
	_apply_shake(delta)


func _resolve_camera_collision(delta: float, instant: bool) -> void:
	if spring_arm == null or camera == null:
		return

	var origin: Vector3 = global_position
	var back_dir: Vector3 = (spring_arm.global_transform.basis * Vector3.BACK).normalized()
	var desired_cam_pos: Vector3 = origin + back_dir * spring_length
	var target_dist: float = spring_length
	var space := get_world_3d().direct_space_state if get_world_3d() != null else null
	if space != null:
		var excludes: Array[RID] = []
		var target_rid: RID = _get_target_rid()
		if target_rid.is_valid():
			excludes.append(target_rid)

		# 1. Sphere shape-cast using spring_arm.shape catches thick boss/pillar/wall geometry
		# at the full desired spring_length every frame (never trapped at a shrunk length).
		var shape_dist: float = spring_length
		if spring_arm.shape != null:
			var sq := PhysicsShapeQueryParameters3D.new()
			sq.shape = spring_arm.shape
			sq.transform = Transform3D(spring_arm.global_transform.basis, origin)
			sq.motion = back_dir * spring_length
			sq.collision_mask = collision_mask
			sq.collide_with_areas = false
			sq.collide_with_bodies = true
			sq.exclude = excludes
			var motion_res: PackedFloat32Array = space.cast_motion(sq)
			if motion_res.size() >= 1:
				var safe_frac: float = clampf(motion_res[0], 0.0, 1.0)
				if safe_frac < 1.0:
					shape_dist = safe_frac * spring_length - collision_pull_margin

		# 2. Supplementary thin center raycast catches slim edges (e.g. pillar corners).
		var ray_dist: float = spring_length
		var query := PhysicsRayQueryParameters3D.create(origin, desired_cam_pos, collision_mask)
		query.collide_with_areas = false
		query.collide_with_bodies = true
		query.exclude = excludes
		var hit: Dictionary = space.intersect_ray(query)
		if not hit.is_empty():
			var hit_pos: Vector3 = hit["position"] as Vector3
			ray_dist = origin.distance_to(hit_pos) - collision_pull_margin

		# Whichever pulls closer wins conservatively.
		target_dist = clampf(minf(shape_dist, ray_dist), min_camera_distance, spring_length)

	if instant or target_dist < current_distance:
		# Snap forward immediately when obstructed so props/bosses never clip the view.
		current_distance = target_dist
	else:
		# Smoothly ease back out once line-of-sight clears.
		current_distance = lerpf(current_distance, target_dist, clampf(delta * 10.0, 0.0, 1.0))

	spring_arm.spring_length = current_distance
	camera.position = Vector3.ZERO


func _apply_shake(delta: float) -> void:
	if camera == null:
		return
	var offset: Vector2 = _kick
	_kick = _kick.lerp(Vector2.ZERO, clampf(delta * 14.0, 0.0, 1.0))
	if _kick.length() < 0.004:
		_kick = Vector2.ZERO
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		var mag: float = _shake_intensity * _shake_timer / maxf(0.01, _shake_duration)
		offset += Vector2(_rng.randf_range(-mag, mag), _rng.randf_range(-mag, mag))
		if _shake_timer == 0.0:
			_shake_intensity = 0.0
	camera.h_offset = offset.x
	camera.v_offset = offset.y


func _apply_rotation() -> void:
	rotation.y = yaw
	if pitch_pivot != null:
		pitch_pivot.rotation.x = pitch
