class_name ArenaDrifter
extends Node3D
## Ultra-lightweight bob/drift/rotate animator for sky-islands, clouds, lanterns & hitodama flames.

@export var bob_amplitude: float = 0.45
@export var bob_speed: float = 1.2
@export var rot_speed: float = 0.35
@export var drift_axis: Vector3 = Vector3.ZERO
@export var drift_amplitude: float = 0.0
@export var drift_speed: float = 0.25
@export var phase_offset: float = 0.0

var _base_pos: Vector3 = Vector3.ZERO
var _time: float = 0.0


func _ready() -> void:
	_base_pos = position
	_time = phase_offset


func _process(delta: float) -> void:
	_time += delta
	var y_off: float = sin(_time * bob_speed) * bob_amplitude
	var d_off: Vector3 = drift_axis * (sin(_time * drift_speed) * drift_amplitude)
	position = _base_pos + Vector3(0.0, y_off, 0.0) + d_off
	if absf(rot_speed) > 0.001:
		rotation.y += rot_speed * delta
