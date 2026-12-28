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
@export var collision_mask: int = 1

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
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	current_distance = spring_length
	if spring_arm != null:
		spring_arm.spring_length = spring_length
		spring_arm.collision_mask = 0 # Handled cleanly by our explicit raycast solver below.
	_apply_rotation()
	if target != null:
		global_position = target.global_position + follow_offset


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
		var query := PhysicsRayQueryParameters3D.create(origin, desired_cam_pos, collision_mask)
		query.collide_with_areas = false
		query.collide_with_bodies = true
		var excludes: Array[RID] = []
		if target is CollisionObject3D:
			excludes.append((target as CollisionObject3D).get_rid())
		query.exclude = excludes
		var hit: Dictionary = space.intersect_ray(query)
		if not hit.is_empty():
			var hit_pos: Vector3 = hit["position"] as Vector3
			var hit_dist: float = origin.distance_to(hit_pos)
			target_dist = clampf(hit_dist - collision_pull_margin, min_camera_distance, spring_length)

	if instant or target_dist < current_distance:
		# Snap forward immediately when obstructed so props never clip the view.
		current_distance = target_dist
	else:
		# Smoothly ease back out once line-of-sight clears.
		current_distance = lerpf(current_distance, target_dist, clampf(delta * 10.0, 0.0, 1.0))

	spring_arm.spring_length = current_distance
	camera.position = Vector3.ZERO


func _apply_shake(delta: float) -> void:
	if camera == null:
		return
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		var falloff: float = _shake_timer / maxf(0.01, _shake_duration)
		var mag: float = _shake_intensity * falloff
		camera.h_offset = _rng.randf_range(-mag, mag)
		camera.v_offset = _rng.randf_range(-mag, mag)
		if _shake_timer == 0.0:
			_shake_intensity = 0.0
			camera.h_offset = 0.0
			camera.v_offset = 0.0
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0


func _apply_rotation() -> void:
	rotation.y = yaw
	if pitch_pivot != null:
		pitch_pivot.rotation.x = pitch
