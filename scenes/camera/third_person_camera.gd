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

@export var pitch_pivot: Node3D
@export var spring_arm: SpringArm3D
@export var camera: Camera3D

var yaw: float = 0.0
var pitch: float = deg_to_rad(-18.0)

var _right_mouse_dragging: bool = false
var _look_touch_index: int = -1


func _ready() -> void:
	if spring_arm != null:
		spring_arm.spring_length = spring_length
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


func snap_to_target() -> void:
	if target != null:
		global_position = target.global_position + follow_offset
	_apply_rotation()


func reset_camera() -> void:
	yaw = 0.0
	pitch = deg_to_rad(-18.0)
	_look_touch_index = -1
	_right_mouse_dragging = false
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


func _apply_rotation() -> void:
	rotation.y = yaw
	if pitch_pivot != null:
		pitch_pivot.rotation.x = pitch
