extends Node3D
## Entry scene controller integrating IslandWorld, rigged characters, EnemySpawner, AudioManager, VFXManager, interactions, minimap, and mobile HUD.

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
@onready var audio: AudioManager = $AudioManager
@onready var vfx: VFXManager = $VFXManager

var active_interactable: Interactable = null
var _ui_refresh_timer: float = 0.0
var _dust_timer: float = 0.0
var _tracked_enemy: SentinelEnemy = null


func _ready() -> void:
	if world != null:
		world.build_world()
	_wire_references()
	if enemy_spawner != null and world != null:
		enemy_spawner.spawn_points = world.enemy_spawn_points
		enemy_spawner.spawn_enemies(player, primary_enemy)
		_wire_enemy_feedback()
	reset_world()
	if gfx != null:
		var env: Environment = world.world_environment.environment if world != null and world.world_environment != null else null
		var cam: Camera3D = camera_rig.camera if camera_rig != null else null
		var sun: DirectionalLight3D = world.sun_light if world != null else null
		gfx.apply_preset(GraphicsSettings.Preset.MED, sun, env, cam, get_viewport())
	if hud != null and audio != null:
		hud.set_audio_label(audio.get_button_label())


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

	if player.global_position.y < FALL_RESPAWN_Y:
		respawn_player_safe()

	if tracker != null:
		tracker.update_player_position(player.global_position)

	# Footstep dust puffs while sprinting on ground.
	if player.is_running and player.is_on_floor() and vfx != null:
		_dust_timer += delta
		if _dust_timer >= 0.24:
			_dust_timer = 0.0
			vfx.spawn_dust_puff(player.global_position + Vector3(0.0, 0.08, 0.0))
	else:
		_dust_timer = 0.16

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
	var target: Interactable = active_interactable
	var pos: Vector3 = target.global_position
	var ok: bool = target.interact(player, tracker)
	if ok:
		if target is TreasureChest:
			if audio != null:
				audio.play_sfx(&"chest_open")
			if vfx != null:
				vfx.spawn_seal_burst(pos + Vector3(0.0, 0.8, 0.0))
		elif target is HealthPickup:
			if audio != null:
				audio.play_sfx(&"pickup_orb")
			if vfx != null:
				vfx.spawn_heal_burst(player.global_position + Vector3(0.0, 0.9, 0.0))
		elif target is CollectibleItem:
			var item := target as CollectibleItem
			if audio != null:
				audio.play_sfx(&"seal_collect" if item.item_type == CollectibleItem.ItemType.ANCIENT_SEAL else &"pickup_orb")
			if vfx != null:
				vfx.spawn_seal_burst(pos + Vector3(0.0, 0.9, 0.0))
		elif target is TempleGate:
			if audio != null:
				audio.play_sfx(&"gate_unseal", -1.5)
			if vfx != null:
				vfx.spawn_seal_burst(pos + Vector3(0.0, 2.2, 0.0))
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


func _toggle_audio() -> void:
	if audio == null:
		return
	audio.toggle_mute()
	if hud != null:
		hud.set_audio_label(audio.get_button_label())


func _wire_enemy_feedback() -> void:
	if enemy_spawner == null:
		return
	for e: SentinelEnemy in enemy_spawner.enemies:
		if not is_instance_valid(e):
			continue
		e.telegraph_started.connect(
			func() -> void:
				if audio != null:
					audio.play_sfx(&"enemy_telegraph", -5.0)
		)
		e.damaged_at.connect(
			func(pos: Vector3, dmg: float) -> void:
				if vfx != null:
					vfx.spawn_hit_sparks(pos, Color(0.52, 0.94, 1.0))
					vfx.spawn_damage_number(pos, dmg, false)
				if audio != null:
					audio.play_sfx(&"hit_impact", -2.0, randf_range(0.94, 1.08))
		)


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
		player.jumped.connect(
			func() -> void:
				if audio != null:
					audio.play_sfx(&"jump", -6.0)
				if vfx != null:
					vfx.spawn_dust_puff(player.global_position + Vector3(0.0, 0.08, 0.0))
		)
		player.attack_started.connect(
			func() -> void:
				if audio != null:
					audio.play_sfx(&"sword_swing", -4.0, randf_range(0.94, 1.08))
		)
		player.damaged_at.connect(
			func(pos: Vector3, dmg: float) -> void:
				if vfx != null:
					vfx.spawn_hit_sparks(pos, Color(1.0, 0.36, 0.36))
					vfx.spawn_damage_number(pos, dmg, true)
				if audio != null:
					audio.play_sfx(&"hit_impact", -2.5, 0.82)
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
		tracker.location_discovered.connect(
			func(_loc_name: String) -> void:
				if audio != null:
					audio.play_sfx(&"discovery_chime", -4.0)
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
		hud.audio_toggle_requested.connect(_toggle_audio)
