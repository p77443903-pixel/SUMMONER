class_name TouchJoystick
extends Control
## Multi-touch + mouse-testable virtual thumbstick for Android movement.

signal joystick_changed(value: Vector2)

@export var max_radius: float = 64.0
@export var deadzone: float = 0.12
@export var base_color: Color = Color(0.08, 0.12, 0.24, 0.50)
@export var ring_color: Color = Color(0.88, 0.74, 0.42, 0.72)
@export var knob_color: Color = Color(0.42, 0.86, 1.0, 0.85)
@export var knob_radius: float = 28.0

var value: Vector2 = Vector2.ZERO
var _knob_offset: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _mouse_dragging: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1:
			_touch_index = touch.index
			_update_from_local_pos(touch.position)
			accept_event()
		elif not touch.pressed and touch.index == _touch_index:
			_release()
			accept_event()

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			_update_from_local_pos(drag.position)
			accept_event()

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_mouse_dragging = true
				_update_from_local_pos(mb.position)
				accept_event()
			elif _mouse_dragging:
				_release()
				accept_event()

	elif event is InputEventMouseMotion and _mouse_dragging:
		var mm := event as InputEventMouseMotion
		_update_from_local_pos(mm.position)
		accept_event()


func reset_joystick() -> void:
	_release()


func _update_from_local_pos(local_pos: Vector2) -> void:
	var center: Vector2 = size * 0.5
	var raw_offset: Vector2 = local_pos - center
	var clamped: Vector2 = raw_offset.limit_length(max_radius)
	_knob_offset = clamped

	var normalized: Vector2 = clamped / maxf(1.0, max_radius)
	if normalized.length() < deadzone:
		value = Vector2.ZERO
	else:
		var remapped_len: float = (normalized.length() - deadzone) / maxf(0.01, 1.0 - deadzone)
		value = normalized.normalized() * clampf(remapped_len, 0.0, 1.0)

	joystick_changed.emit(value)
	queue_redraw()


func _release() -> void:
	_touch_index = -1
	_mouse_dragging = false
	_knob_offset = Vector2.ZERO
	if value != Vector2.ZERO:
		value = Vector2.ZERO
		joystick_changed.emit(value)
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	draw_circle(center, max_radius + 8.0, base_color)
	draw_arc(center, max_radius + 8.0, 0.0, TAU, 48, ring_color, 2.5, true)
	draw_arc(center, max_radius * 0.45, 0.0, TAU, 36, Color(ring_color.r, ring_color.g, ring_color.b, 0.25), 1.5, true)

	var knob_pos: Vector2 = center + _knob_offset
	draw_circle(knob_pos, knob_radius, knob_color)
	draw_arc(knob_pos, knob_radius, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.8), 2.0, true)
