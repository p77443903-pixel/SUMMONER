extends Node3D
## Gentle ambient bobbing and rotation for floating sanctuary crystals.

@export var bob_amplitude: float = 0.35
@export var bob_speed: float = 1.1
@export var spin_speed: float = 0.45

var _base_y: float = 0.0
var _time: float = 0.0
var _phase_offset: float = 0.0


func _ready() -> void:
	_base_y = position.y
	_phase_offset = (position.x * 0.37 + position.z * 0.53)


func _process(delta: float) -> void:
	_time += delta
	position.y = _base_y + sin(_time * bob_speed + _phase_offset) * bob_amplitude
	rotation.y += spin_speed * delta
