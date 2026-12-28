extends Node3D
## Entry scene controller integrating the 5-region IslandWorld, Player, Demon Territory SentinelEnemy spawner, interactions, minimap, and mobile HUD.

const FALL_RESPAWN_Y := -4.5
const ENEMY_HUD_RANGE := 26.0

@onready var world: IslandWorld = $IslandWorld
@onready var player: PlayerController = $Player
@onready var primary_enemy: SentinelEnemy = $SentinelEnemy
@onready var enemy_spawner: EnemySpawner = $EnemySpawner
@onready var camera_rig: ThirdPersonCamera = $ThirdPersonCamera
@onready var hud: GameHUD = $HUD
@onready var tracker: ExplorationTracker = $ExplorationTracker
@onready var gfx: GraphicsSettings = $GraphicsSettings

var active_interactable: Interactable = null
var _ui_refresh_timer: float = 0.0
var _tracked_enemy: SentinelEnemy = null


func _ready() -> void:
	if world != null:
		world.build_world()
	_wire_references()
	if enemy_spawner != null and world != null:
		enemy_spawner.spawn_points = world.enemy_spawn_points
		enemy_spawner.spawn_enemies(player, primary_enemy)
	reset_world()
	if gfx != null:
		var env: Environment = world.world_environment.environment if world != null and world.world_environment != null else null
		var cam: Camera3D = camera_rig.camera if camera_rig != null else null
		var sun: DirectionalLight3D = world.sun_light if world != null else null
		gfx.apply_preset(GraphicsSettings.Preset.MED, sun, env, cam, get_viewport())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"reset_arena"):
		reset_world()
	elif event.is_action_pressed(&"interact"):
		try_interact()


func _physics_process(delta: float) -> void:
	if player == null:
		return

	if camera_rig != null:
		player.camera_yaw = camera_rig.yaw

	# Fall-off / stuck safety respawn.
	if player.global_position.y < FALL_RESPAWN_Y:
		respawn_player_safe()

	if tracker != null:
		tracker.update_player_position(player.global_position)

	_update_nearest_interactable()
	_update_enemy_hud()

	_ui_refresh_timer += delta
	if _ui_refresh_timer >= 0.08:
		_ui_refresh_timer = 0.0
		if hud != null and tracker != null:
			hud.update_location_info(tracker.current_region, player.global_position)
			hud.update_minimap(
				player.global_position,
				camera_rig.yaw if camera_rig != null else 0.0,
				world.region_markers if world != null else [],
				world.get_interactable_map_points() if world != null else [],
				enemy_spawner.get_living_enemy_positions() if enemy_spawner != null else PackedVector2Array()
			)


func try_interact() -> bool:
	if active_interactable == null or not is_instance_valid(active_interactable):
		return false
	var ok: bool = active_interactable.interact(player, tracker)
	_update_nearest_interactable()
	return ok


func respawn_player_safe() -> void:
	if player == null:
		return
	var spawn_pos: Vector3 = tracker.last_safe_spawn if tracker != null else world.player_spawn_position
	var was_dead: bool = player.health_component != null and player.health_component.is_dead
	player.global_position = spawn_pos + Vector3(0.0, 0.5, 0.0)
	player.velocity = Vector3.ZERO
	if was_dead:
		player.reset_player(spawn_pos + Vector3(0.0, 0.5, 0.0))
	if camera_rig != null:
		camera_rig.snap_to_target()
	if hud != null:
		hud.hide_result()
		hud.show_toast("RESPAWNED AT %s" % (tracker.current_region if tracker != null else "FOREST"))


func reset_world() -> void:
	var spawn_pos: Vector3 = world.player_spawn_position if world != null else Vector3(0.0, 0.6, 34.0)
	if player != null:
		player.reset_player(spawn_pos)
	if world != null:
		world.reset_interactables()
	if tracker != null:
		tracker.reset_tracker(spawn_pos)
	if enemy_spawner != null:
		enemy_spawner.reset_all(player)
	if camera_rig != null:
		camera_rig.target = player
		camera_rig.reset_camera()
	if hud != null:
		hud.reset_controls()
		if player != null and player.health_component != null:
			hud.update_player_health(player.health_component.current_health, player.health_component.max_health)
		hud.set_enemy_panel_visible(false)
		hud.update_location_info(tracker.current_region if tracker != null else "ANCIENT FOREST", spawn_pos)
		hud.show_toast("EXPLORE THE ISLAND — FIND 3 ANCIENT SEALS")


# Keep Milestone 1 API alias cleanly supported.
func reset_arena() -> void:
	reset_world()


func _update_nearest_interactable() -> void:
	active_interactable = null
	if player == null or world == null:
		if hud != null:
			hud.set_interact_prompt("")
		return

	var best_dist: float = INF
	for item: Interactable in world.interactables:
		if not is_instance_valid(item):
			continue
		if not item.can_interact(player, tracker):
			continue
		var d: float = player.global_position.distance_to(item.global_position)
		if d <= item.interact_radius and d < best_dist:
			best_dist = d
			active_interactable = item

	if hud != null:
		if active_interactable != null:
			hud.set_interact_prompt(active_interactable.get_prompt(tracker))
		else:
			hud.set_interact_prompt("")


func _update_enemy_hud() -> void:
	if enemy_spawner == null or player == null or hud == null:
		return
	var nearest: SentinelEnemy = enemy_spawner.get_nearest_living_enemy(player.global_position, ENEMY_HUD_RANGE)
	_tracked_enemy = nearest
	if nearest == null:
		hud.set_enemy_panel_visible(false)
		return
	hud.set_enemy_panel_visible(true)
	if nearest.health_component != null:
		hud.update_enemy_health(nearest.health_component.current_health, nearest.health_component.max_health)
	hud.update_enemy_state(nearest.get_state_name())


func _cycle_graphics() -> void:
	if gfx == null:
		return
	var env: Environment = world.world_environment.environment if world != null and world.world_environment != null else null
	var cam: Camera3D = camera_rig.camera if camera_rig != null else null
	var sun: DirectionalLight3D = world.sun_light if world != null else null
	gfx.cycle_preset(sun, env, cam, get_viewport())


func _wire_references() -> void:
	if camera_rig != null:
		camera_rig.target = player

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

	if tracker != null:
		tracker.stats_changed.connect(
			func(areas: int, total: int, seals: int, req: int, shards: int, _chests: int) -> void:
				if hud != null:
					hud.update_exploration_stats(areas, total, seals, req, shards)
		)
		tracker.notification_posted.connect(
			func(msg: String) -> void:
				if hud != null:
					hud.show_toast(msg)
		)
		tracker.seal_count_changed.connect(
			func(seals: int) -> void:
				if world != null and world.temple_gate != null:
					world.temple_gate.update_seal_indicators(seals)
		)

	if gfx != null:
		gfx.preset_changed.connect(
			func(label: String) -> void:
				if hud != null:
					hud.set_graphics_label(label)
		)

	if hud != null:
		hud.move_input_changed.connect(func(v: Vector2) -> void: if player != null: player.set_virtual_move(v))
		hud.run_toggled.connect(func(on: bool) -> void: if player != null: player.set_run_toggled(on))
		hud.jump_requested.connect(func() -> void: if player != null: player.trigger_jump())
		hud.attack_requested.connect(func() -> void: if player != null: player.trigger_attack())
		hud.interact_requested.connect(try_interact)
		hud.respawn_requested.connect(respawn_player_safe)
		hud.reset_requested.connect(reset_world)
		hud.graphics_cycle_requested.connect(_cycle_graphics)
