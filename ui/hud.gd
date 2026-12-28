class_name GameHUD
extends CanvasLayer
## Mobile-friendly HUD showing only real state and functional action controls.

signal move_input_changed(direction: Vector2)
signal run_toggled(enabled: bool)
signal jump_requested()
signal attack_requested()
signal reset_requested()

@export var player_hp_bar: ProgressBar
@export var player_hp_label: Label
@export var player_state_label: Label

@export var enemy_panel: Control
@export var enemy_hp_bar: ProgressBar
@export var enemy_hp_label: Label
@export var enemy_state_label: Label

@export var joystick: TouchJoystick
@export var run_button: Button
@export var jump_button: Button
@export var attack_button: Button
@export var reset_button: Button

@export var result_banner: Control
@export var result_title_label: Label
@export var result_retry_button: Button

var _run_active: bool = false


func _ready() -> void:
	if joystick != null:
		joystick.joystick_changed.connect(_on_joystick_changed)

	if run_button != null:
		run_button.toggle_mode = true
		run_button.toggled.connect(_on_run_toggled)

	if jump_button != null:
		jump_button.pressed.connect(func() -> void: jump_requested.emit())

	if attack_button != null:
		attack_button.pressed.connect(func() -> void: attack_requested.emit())

	if reset_button != null:
		reset_button.pressed.connect(func() -> void: reset_requested.emit())

	if result_retry_button != null:
		result_retry_button.pressed.connect(func() -> void: reset_requested.emit())

	hide_result()
	_refresh_run_button_label()


func update_player_health(current: float, maximum: float) -> void:
	if player_hp_bar != null:
		player_hp_bar.max_value = maxf(1.0, maximum)
		player_hp_bar.value = current
	if player_hp_label != null:
		player_hp_label.text = "%d / %d" % [ceili(current), ceili(maximum)]


func update_player_state(state_name: String) -> void:
	if player_state_label != null:
		player_state_label.text = state_name


func update_enemy_health(current: float, maximum: float) -> void:
	if enemy_hp_bar != null:
		enemy_hp_bar.max_value = maxf(1.0, maximum)
		enemy_hp_bar.value = current
	if enemy_hp_label != null:
		enemy_hp_label.text = "%d / %d" % [ceili(current), ceili(maximum)]


func update_enemy_state(state_name: String) -> void:
	if enemy_state_label != null:
		enemy_state_label.text = state_name


func show_result(title: String) -> void:
	if result_title_label != null:
		result_title_label.text = title
	if result_banner != null:
		result_banner.visible = true


func hide_result() -> void:
	if result_banner != null:
		result_banner.visible = false


func reset_controls() -> void:
	if joystick != null:
		joystick.reset_joystick()
	_run_active = false
	if run_button != null:
		run_button.button_pressed = false
	_refresh_run_button_label()
	hide_result()


func _on_joystick_changed(val: Vector2) -> void:
	move_input_changed.emit(val)


func _on_run_toggled(toggled_on: bool) -> void:
	_run_active = toggled_on
	_refresh_run_button_label()
	run_toggled.emit(_run_active)


func _refresh_run_button_label() -> void:
	if run_button != null:
		run_button.text = "RUN ON" if _run_active else "RUN"
