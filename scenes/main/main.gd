extends Node3D
## Entry scene controller wiring arena, player, enemy AI, third-person camera, and mobile HUD.

@export var player_spawn_path: NodePath = ^"PlayerSpawn"
@export var enemy_spawn_path: NodePath = ^"EnemySpawn"

@onready var player: PlayerController = $Player
@onready var enemy: SentinelEnemy = $SentinelEnemy
@onready var camera_rig: ThirdPersonCamera = $ThirdPersonCamera
@onready var hud: GameHUD = $HUD

var _player_spawn: Vector3 = Vector3(0.0, 0.2, 6.5)
var _enemy_spawn: Vector3 = Vector3(0.0, 0.2, -5.5)


func _ready() -> void:
	var p_marker := get_node_or_null(player_spawn_path) as Node3D
	if p_marker != null:
		_player_spawn = p_marker.global_position
	var e_marker := get_node_or_null(enemy_spawn_path) as Node3D
	if e_marker != null:
		_enemy_spawn = e_marker.global_position

	_wire_references()
	reset_arena()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"reset_arena"):
		reset_arena()


func _physics_process(_delta: float) -> void:
	if player != null and camera_rig != null:
		player.camera_yaw = camera_rig.yaw


func reset_arena() -> void:
	if player != null:
		player.reset_player(_player_spawn)
	if enemy != null:
		enemy.set_target(player)
		enemy.reset_enemy(_enemy_spawn)
	if camera_rig != null:
		camera_rig.target = player
		camera_rig.reset_camera()
	if hud != null:
		hud.reset_controls()
		if player != null and player.health_component != null:
			hud.update_player_health(player.health_component.current_health, player.health_component.max_health)
		if enemy != null and enemy.health_component != null:
			hud.update_enemy_health(enemy.health_component.current_health, enemy.health_component.max_health)
			hud.update_enemy_state(enemy.get_state_name())


func _wire_references() -> void:
	if camera_rig != null:
		camera_rig.target = player

	if enemy != null:
		enemy.set_target(player)
		if enemy.health_component != null:
			enemy.health_component.health_changed.connect(
				func(cur: float, max_hp: float) -> void:
					if hud != null:
						hud.update_enemy_health(cur, max_hp)
			)
		enemy.ai_state_changed.connect(
			func(state_name: String) -> void:
				if hud != null:
					hud.update_enemy_state(state_name)
		)
		enemy.defeated.connect(
			func() -> void:
				if hud != null and player != null and player.health_component != null and not player.health_component.is_dead:
					hud.show_result("SENTINEL DEFEATED")
		)

	if player != null:
		if player.health_component != null:
			player.health_component.health_changed.connect(
				func(cur: float, max_hp: float) -> void:
					if hud != null:
						hud.update_player_health(cur, max_hp)
			)
		player.state_changed.connect(
			func(state_name: String) -> void:
				if hud != null:
					hud.update_player_state(state_name)
		)
		player.defeated.connect(
			func() -> void:
				if hud != null:
					hud.show_result("SUMMONER DEFEATED")
		)

	if hud != null:
		hud.move_input_changed.connect(func(v: Vector2) -> void: if player != null: player.set_virtual_move(v))
		hud.run_toggled.connect(func(on: bool) -> void: if player != null: player.set_run_toggled(on))
		hud.jump_requested.connect(func() -> void: if player != null: player.trigger_jump())
		hud.attack_requested.connect(func() -> void: if player != null: player.trigger_attack())
		hud.reset_requested.connect(reset_arena)
