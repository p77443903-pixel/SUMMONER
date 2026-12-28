extends SceneTree
## Automated headless test suite validating SUMMONER Milestone 1 mechanics.

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run_all_tests")


func _run_all_tests() -> void:
	print("=== SUMMONER Milestone 1 Automated Tests ===")

	var main_packed := load("res://scenes/main/main.tscn") as PackedScene
	_assert(main_packed != null, "Main scene loads as PackedScene")
	if main_packed == null:
		_finish()
		return

	var main := main_packed.instantiate()
	root.add_child(main)
	await _wait_physics_frames(4)

	var player := main.get_node_or_null("Player") as PlayerController
	var enemy := main.get_node_or_null("SentinelEnemy") as SentinelEnemy
	var cam := main.get_node_or_null("ThirdPersonCamera") as ThirdPersonCamera
	var hud := main.get_node_or_null("HUD") as GameHUD

	_assert(player != null, "Player node instantiated with PlayerController script")
	_assert(enemy != null, "SentinelEnemy node instantiated with SentinelEnemy script")
	_assert(cam != null, "ThirdPersonCamera node instantiated")
	_assert(hud != null, "GameHUD node instantiated")

	if player == null or enemy == null or cam == null or hud == null:
		_finish()
		return

	# Ensure arena settled on floor.
	await _wait_physics_frames(15)

	# 1. HealthComponent unit checks.
	var test_hp := HealthComponent.new()
	test_hp.max_health = 100.0
	test_hp.invulnerability_duration = 0.5
	root.add_child(test_hp)
	await _wait_physics_frames(1)
	_assert(is_equal_approx(test_hp.current_health, 100.0), "HealthComponent initializes to max_health")
	var first_hit: bool = test_hp.take_damage(30.0)
	var iframe_hit: bool = test_hp.take_damage(30.0)
	_assert(first_hit and is_equal_approx(test_hp.current_health, 70.0), "HealthComponent applies damage")
	_assert(not iframe_hit and is_equal_approx(test_hp.current_health, 70.0), "HealthComponent invulnerability blocks rapid second hit")
	test_hp.heal(50.0)
	_assert(is_equal_approx(test_hp.current_health, 100.0), "HealthComponent heal clamps at max_health")
	test_hp.queue_free()

	# 2. Walk vs Run test (keep enemy far away so AI doesn't interfere).
	main.call("reset_arena")
	enemy.set_target(null)
	enemy.global_position = Vector3(16.0, 0.25, -16.0)
	await _wait_physics_frames(10)

	var walk_start: Vector3 = player.global_position
	player.set_run_toggled(false)
	player.set_virtual_move(Vector2(0.0, -1.0))
	await _wait_physics_frames(30)
	var walk_dist: float = (player.global_position - walk_start).length()
	var walk_speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	_assert(player.global_position.z < walk_start.z - 1.0, "Walk forward moves player along -Z (camera forward)")
	_assert(walk_speed > 3.5 and walk_speed < 6.0, "Walk speed is in expected range (got %.2f)" % walk_speed)

	# Run test.
	main.call("reset_arena")
	enemy.set_target(null)
	enemy.global_position = Vector3(16.0, 0.25, -16.0)
	await _wait_physics_frames(10)
	var run_start: Vector3 = player.global_position
	player.set_run_toggled(true)
	player.set_virtual_move(Vector2(0.0, -1.0))
	await _wait_physics_frames(30)
	var run_dist: float = (player.global_position - run_start).length()
	var run_speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	_assert(run_speed > walk_speed + 2.0, "Run speed (%.2f) significantly exceeds walk speed (%.2f)" % [run_speed, walk_speed])
	_assert(run_dist > walk_dist * 1.25, "Run covers more distance (%.2f) than walk (%.2f)" % [run_dist, walk_dist])

	# 3. Jump & landing test.
	player.set_virtual_move(Vector2.ZERO)
	player.set_run_toggled(false)
	await _wait_physics_frames(15)
	_assert(player.is_on_floor(), "Player stands cleanly on arena floor before jump")
	var floor_y: float = player.global_position.y
	var max_y: float = floor_y
	player.trigger_jump()
	for _i in range(60):
		await physics_frame
		if player.global_position.y > max_y:
			max_y = player.global_position.y
	_assert(max_y > floor_y + 1.4, "Jump raises player significantly (max delta %.2fm)" % (max_y - floor_y))
	_assert(player.is_on_floor(), "Player lands cleanly back on floor after jump")

	# 4. Smooth camera follow & pitch clamp test.
	var prev_cam_pos: Vector3 = cam.global_position
	cam.orbit(0.5, 5.0)
	_assert(cam.pitch <= deg_to_rad(cam.max_pitch_deg) + 0.001, "Camera pitch clamps at upper bound")
	cam.orbit(-0.5, -10.0)
	_assert(cam.pitch >= deg_to_rad(cam.min_pitch_deg) - 0.001, "Camera pitch clamps at lower bound")
	player.global_position += Vector3(4.0, 0.0, 0.0)
	await _wait_physics_frames(20)
	_assert(cam.global_position.x > prev_cam_pos.x + 2.0, "Camera smoothly follows player horizontal displacement")

	# 5. Player melee attack hits Sentinel enemy once per swing & updates HUD.
	main.call("reset_arena")
	enemy.set_target(null)
	player.global_position = Vector3(0.0, 0.25, 0.0)
	enemy.global_position = Vector3(0.0, 0.25, -1.7)
	player.visual_root.rotation.y = PI # Face -Z toward enemy
	await _wait_physics_frames(8)

	var enemy_hp_before: float = enemy.health_component.current_health
	var attack_started: bool = player.trigger_attack()
	_assert(attack_started, "Player melee attack triggers cleanly")
	await _wait_physics_frames(35)
	var enemy_hp_after: float = enemy.health_component.current_health
	_assert(
		is_equal_approx(enemy_hp_before - enemy_hp_after, player.attack_damage),
		"Single melee swing deals exact attack_damage once (%.1f -> %.1f)" % [enemy_hp_before, enemy_hp_after]
	)
	_assert(is_equal_approx(hud.enemy_hp_bar.value, enemy_hp_after), "HUD enemy HP bar syncs with Sentinel HP")
	_assert(enemy.global_position.z < -1.75, "Player hit applies knockback to Sentinel")

	# 6. Enemy AI chase -> telegraph -> attack -> damages player.
	main.call("reset_arena")
	player.global_position = Vector3(0.0, 0.25, 4.0)
	enemy.global_position = Vector3(0.0, 0.25, -2.0)
	enemy.set_target(player)
	await _wait_physics_frames(12)

	var saw_chase: bool = false
	var saw_telegraph: bool = false
	var saw_attack: bool = false
	var player_hp_initial: float = player.health_component.current_health

	for _step in range(260):
		await physics_frame
		match enemy.current_state:
			SentinelEnemy.AIState.CHASE:
				saw_chase = true
			SentinelEnemy.AIState.TELEGRAPH:
				saw_telegraph = true
			SentinelEnemy.AIState.ATTACK:
				saw_attack = true
		if player.health_component.current_health < player_hp_initial and saw_attack:
			break

	_assert(saw_chase, "Sentinel AI enters CHASE state when player is in aggro range")
	_assert(saw_telegraph, "Sentinel AI enters TELEGRAPH wind-up before attacking")
	_assert(saw_attack, "Sentinel AI enters ATTACK state")
	_assert(
		is_equal_approx(player_hp_initial - player.health_component.current_health, enemy.attack_damage),
		"Sentinel attack damages player accurately (%.1f -> %.1f)" % [player_hp_initial, player.health_component.current_health]
	)
	_assert(is_equal_approx(hud.player_hp_bar.value, player.health_component.current_health), "HUD player HP bar syncs with Player HP")

	# 7. Enemy defeat banner & clean reset_arena().
	enemy.health_component.take_damage(999.0, player.global_position)
	await _wait_physics_frames(4)
	_assert(enemy.current_state == SentinelEnemy.AIState.DEAD, "Sentinel enters DEAD state at 0 HP")
	_assert(hud.result_banner.visible, "HUD result banner appears when Sentinel is defeated")

	main.call("reset_arena")
	await _wait_physics_frames(6)
	_assert(not hud.result_banner.visible, "reset_arena hides result banner")
	_assert(is_equal_approx(player.health_component.current_health, player.health_component.max_health), "reset_arena restores Player HP")
	_assert(is_equal_approx(enemy.health_component.current_health, enemy.health_component.max_health), "reset_arena restores Sentinel HP")
	_assert(enemy.current_state == SentinelEnemy.AIState.IDLE or enemy.current_state == SentinelEnemy.AIState.CHASE, "reset_arena restores Sentinel active AI state")

	_finish()


func _wait_physics_frames(count: int) -> void:
	for _i in range(count):
		await physics_frame


func _assert(condition: bool, description: String) -> void:
	if condition:
		_passed += 1
		print("[PASS] %s" % description)
	else:
		_failed += 1
		printerr("[FAIL] %s" % description)


func _finish() -> void:
	print("=== Results: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
