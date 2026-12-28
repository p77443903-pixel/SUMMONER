class_name PlayerFighter
extends Fighter
## Thin human-input controller extending Fighter so AI Rival Champions (Sprint 3) share all core combat logic.

signal ability_requested(slot: String)

var camera_yaw: float = 0.0
var _virtual_move: Vector2 = Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if health_component != null and health_component.is_dead:
		return
	if event.is_action_pressed(&"jump"):
		trigger_jump()
	if event.is_action_pressed(&"attack"):
		trigger_attack()
	if event.is_action_pressed(&"dash"):
		trigger_dash()
	if event.is_action_pressed(&"skill_1"):
		ability_requested.emit("s1")
	if event.is_action_pressed(&"skill_2"):
		ability_requested.emit("s2")
	if event.is_action_pressed(&"skill_ult"):
		ability_requested.emit("ult")


func set_virtual_move(input_vec: Vector2) -> void:
	_virtual_move = input_vec.limit_length(1.0)


func _physics_process(delta: float) -> void:
	_facing_yaw = camera_yaw
	var keyboard_vec := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	_move_intent = _virtual_move if _virtual_move.length_squared() > 0.01 else keyboard_vec
	super._physics_process(delta)
