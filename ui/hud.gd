class_name GameHUD
extends CanvasLayer
## Mobile-friendly HUD showing only real gameplay state, exploration progress, minimap, and controls.

signal move_input_changed(direction: Vector2)
signal run_toggled(enabled: bool)
signal jump_requested()
signal attack_requested()
signal interact_requested()
signal respawn_requested()
signal reset_requested()
signal graphics_cycle_requested()
signal audio_toggle_requested()

@export var player_hp_bar: ProgressBar
@export var player_hp_label: Label
@export var player_state_label: Label
@export var region_label: Label
@export var coords_label: Label
@export var progress_label: Label

@export var enemy_panel: Control
@export var enemy_hp_bar: ProgressBar
@export var enemy_hp_label: Label
@export var enemy_state_label: Label

@export var minimap: ExplorationMinimap
@export var toast_panel: Control
@export var toast_label: Label

@export var joystick: TouchJoystick
@export var run_button: Button
@export var jump_button: Button
@export var attack_button: Button
@export var interact_button: Button
@export var reset_button: Button
@export var respawn_button: Button
@export var gfx_button: Button
@export var audio_button: Button

@export var result_banner: Control
@export var result_title_label: Label
@export var result_retry_button: Button

var _run_active: bool = false
var _toast_timer: float = 0.0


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
	if interact_button != null:
		interact_button.pressed.connect(func() -> void: interact_requested.emit())
	if respawn_button != null:
		respawn_button.pressed.connect(func() -> void: respawn_requested.emit())
	if reset_button != null:
		reset_button.pressed.connect(func() -> void: reset_requested.emit())
	if gfx_button != null:
		gfx_button.pressed.connect(func() -> void: graphics_cycle_requested.emit())
	if audio_button != null:
		audio_button.pressed.connect(func() -> void: audio_toggle_requested.emit())
	if result_retry_button != null:
		result_retry_button.pressed.connect(func() -> void: reset_requested.emit())

	hide_result()
	set_enemy_panel_visible(false)
	set_interact_prompt("")
	if toast_panel != null:
		toast_panel.visible = false
	_refresh_run_button_label()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if toast_panel != null:
			toast_panel.visible = _toast_timer > 0.0
			toast_panel.modulate.a = clampf(_toast_timer / 0.5, 0.0, 1.0)


func update_player_health(current: float, maximum: float) -> void:
	if player_hp_bar != null:
		player_hp_bar.max_value = maxf(1.0, maximum)
		player_hp_bar.value = current
	if player_hp_label != null:
		player_hp_label.text = "%d / %d" % [ceili(current), ceili(maximum)]


func update_player_state(state_name: String) -> void:
	if player_state_label != null:
		player_state_label.text = state_name


func update_location_info(region_name: String, pos: Vector3) -> void:
	if region_label != null:
		region_label.text = region_name
	if coords_label != null:
		coords_label.text = "X:%d  Z:%d  Y:%d" % [roundi(pos.x), roundi(pos.z), roundi(pos.y)]


func update_exploration_stats(areas: int, total_areas: int, seals: int, req_seals: int, shards: int) -> void:
	if progress_label != null:
		progress_label.text = "AREAS %d/%d  •  SEALS %d/%d  •  SHARDS %d" % [areas, total_areas, seals, req_seals, shards]


func set_enemy_panel_visible(should_show: bool) -> void:
	if enemy_panel != null:
		enemy_panel.visible = should_show


func update_enemy_health(current: float, maximum: float) -> void:
	if enemy_hp_bar != null:
		enemy_hp_bar.max_value = maxf(1.0, maximum)
		enemy_hp_bar.value = current
	if enemy_hp_label != null:
		enemy_hp_label.text = "%d / %d" % [ceili(current), ceili(maximum)]


func update_enemy_state(state_name: String) -> void:
	if enemy_state_label != null:
		enemy_state_label.text = state_name


func set_interact_prompt(prompt_text: String) -> void:
	if interact_button == null:
		return
	var active: bool = prompt_text != ""
	interact_button.visible = active
	interact_button.disabled = not active
	interact_button.text = prompt_text


func set_graphics_label(label: String) -> void:
	if gfx_button != null:
		gfx_button.text = label


func set_audio_label(label: String) -> void:
	if audio_button != null:
		audio_button.text = label


func show_toast(message: String, duration: float = 2.8) -> void:
	if toast_label != null:
		toast_label.text = message
	if toast_panel != null:
		toast_panel.visible = true
		toast_panel.modulate.a = 1.0
	_toast_timer = duration


func update_minimap(
	player_pos: Vector3,
	player_yaw: float,
	regions: Array[Dictionary],
	items: Array[Dictionary],
	enemies: PackedVector2Array
) -> void:
	if minimap != null:
		minimap.update_state(player_pos, player_yaw, regions, items, enemies)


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
	set_interact_prompt("")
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
