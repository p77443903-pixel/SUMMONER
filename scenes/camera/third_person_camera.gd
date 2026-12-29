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
## World (layer 1) + CameraBlocker (layer 9: boss bodies and tall decorations).
@export var collision_mask: int = 1 | CameraBlockers.LAYER

@export var pitch_pivot: Node3D
@export var spring_arm: SpringArm3D
@export var camera: Camera3D

var yaw: float = 0.0
var pitch: float = deg_to_rad(-18.0)
var current_distance: float = 6.2
var reduced_motion: bool = false
var cinematic: bool = false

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
		spring_arm.collision_mask = collision_mask
		if target is CollisionObject3D:
			spring_arm.add_excluded_object((target as CollisionObject3D).get_rid())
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


func set_cinematic(enabled: bool) -> void:
	cinematic = enabled
	set_physics_process(not enabled)
	set_process_unhandled_input(not enabled)
	_look_touch_index = -1
	_right_mouse_dragging = false
	if not enabled:
		reset_camera()


func set_cinematic_pose(cine_yaw: float, cine_pitch: float, distance: float) -> void:
	yaw = cine_yaw
	pitch = cine_pitch
	if target != null:
		global_position = target.global_position + follow_offset
	_apply_rotation()
	current_distance = _cast_distance(distance)
	_place_camera()


## Immediate sphere sweep with the SpringArm3D's own shape, for snaps and cinematics.
func _cast_distance(length: float) -> float:
	if spring_arm == null or get_world_3d() == null:
		return length
	var space := get_world_3d().direct_space_state
	if space == null:
		return length
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = spring_arm.shape
	query.transform = Transform3D(Basis.IDENTITY, spring_arm.global_position)
	query.motion = spring_arm.global_transform.basis * Vector3(0.0, 0.0, length)
	query.collision_mask = collision_mask
	if target is CollisionObject3D:
		query.exclude = [(target as CollisionObject3D).get_rid()]
	var fraction: float = space.cast_motion(query)[0]
	if fraction >= 1.0:
		return length
	return clampf(length * fraction - collision_pull_margin, min_camera_distance, length)


func _resolve_camera_collision(delta: float, instant: bool) -> void:
	if spring_arm == null or camera == null:
		return
	spring_arm.spring_length = spring_length
	var target_dist: float
	if instant:
		target_dist = _cast_distance(spring_length)
	else:
		var hit: float = spring_arm.get_hit_length()
		target_dist = spring_length
		if hit < spring_length - 0.01:
			target_dist = clampf(hit - collision_pull_margin, min_camera_distance, spring_length)

	if instant or target_dist < current_distance:
		# Pull forward at once when obstructed so geometry never clips the view.
		current_distance = target_dist
	else:
		# Ease back out once line-of-sight clears.
		current_distance = lerpf(current_distance, target_dist, clampf(delta * 6.0, 0.0, 1.0))

	_place_camera()


## When squeezed close (Boss or wall behind), rise and look down over the Champion's head.
func _place_camera() -> void:
	var squeeze: float = clampf((3.2 - current_distance) / (3.2 - min_camera_distance), 0.0, 1.0)
	var lift: float = squeeze * 1.0
	camera.position = Vector3(0.0, lift, current_distance)
	camera.rotation.x = -atan2(lift * 0.85, current_distance + 1.0)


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
