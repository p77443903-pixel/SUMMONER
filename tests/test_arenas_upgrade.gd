extends SceneTree
## Verification suite for the 5 upgraded "Anime x BGMI" ~65x65 Dimensional Arenas.
## Confirms: clean lobby loading/switching, walkable ramps onto high ground, solid wall collision,
## Playzone boundary walls, and camera raycast anti-clipping around Military Forest crates/bunkers.

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % msg)
	else:
		_failed += 1
		printerr("[FAIL] %s" % msg)


func _wait_physics(frames: int) -> void:
	for _i: int in range(frames):
		await physics_frame


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait_physics(6)

	var lobby: SummonGateLobby = main.get_node("SummonGateLobby") as SummonGateLobby
	var arena_mgr: ArenaManager = main.get_node("ArenaManager") as ArenaManager
	var fighter: PlayerFighter = main.get_node("PlayerFighter") as PlayerFighter
	var cam: ThirdPersonCamera = main.get_node("ThirdPersonCamera") as ThirdPersonCamera

	# 1. Confirm all 5 arenas are ~65x65 (radius 32.5) and load/return cleanly from Summon Gate Lobby.
	for aid: String in ArenaRegistry.get_all_ids():
		var ad: Dictionary = ArenaRegistry.get_arena(aid)
		_assert(float(ad["radius"]) >= 32.0, "%s width >= 64m (radius=%.1f)" % [aid, float(ad["radius"])])
		main.call("enter_arena", ad["native_champion_id"] as String, aid)
		await _wait_physics(5)
		_assert(arena_mgr.current_arena_id == aid and arena_mgr.active_mobs.size() == 3, "%s loads cleanly with 3 mobs" % aid)
		var geo: Node3D = arena_mgr.get_node("ArenaGeometry") as Node3D
		var ramp_count: int = 0
		var has_boundary: bool = false
		for child: Node in geo.get_children():
			if bool(child.get_meta("is_ramp", false)):
				ramp_count += 1
			if child.name == "ArenaBoundary":
				has_boundary = true
		_assert(ramp_count >= 2, "%s has >= 2 walkable high-ground ramps (%d)" % [aid, ramp_count])
		_assert(has_boundary, "%s has solid ArenaBoundary" % aid)
		main.call("return_to_lobby")
		await _wait_physics(3)
		_assert(lobby.visible, "Returned cleanly to lobby from %s" % aid)

	# 2. Walkable Ramp Test: Heaven Kingdom Sunfire Altar staircase (South ramp z=11.6 -> z=5.6, y=0 -> 2.0).
	main.call("enter_arena", "aurelius", "heaven_kingdom")
	await _wait_physics(6)
	fighter.reset_fighter(Vector3(0.0, 0.25, 12.0))
	await _wait_physics(4)
	cam.yaw = 0.0
	fighter.camera_yaw = 0.0
	fighter.set_virtual_move(Vector2(0.0, -1.0)) # Walk North (-Z) straight up the staircase!
	await _wait_physics(135)
	fighter.set_virtual_move(Vector2.ZERO)
	_assert(fighter.global_position.y >= 1.80, "Player walks smoothly up Heaven Kingdom staircase onto Sunfire Altar (y=%.2f)" % fighter.global_position.y)

	# 3. Walkable Ramp Test: Military Forest Command Bunker metal ramp (West ramp x=-12.8 -> -5.6, y=0 -> 2.8).
	main.call("enter_arena", "vance", "military_forest")
	await _wait_physics(6)
	fighter.reset_fighter(Vector3(-13.4, 0.25, 0.0))
	await _wait_physics(4)
	cam.yaw = -PI * 0.5
	fighter.camera_yaw = -PI * 0.5 # Forward (-Z rotated by -90 deg) = +X!
	fighter.set_virtual_move(Vector2(0.0, -1.0))
	await _wait_physics(130)
	fighter.set_virtual_move(Vector2.ZERO)
	_assert(fighter.global_position.y >= 2.25, "Player walks smoothly up Military Forest metal ramp onto bunker roof (y=%.2f)" % fighter.global_position.y)

	# 4. Solid Wall Collision Test: Cannot walk through the concrete Command Bunker side wall (z=4.3)!
	fighter.reset_fighter(Vector3(0.0, 0.25, 6.2))
	await _wait_physics(4)
	cam.yaw = 0.0
	fighter.camera_yaw = 0.0
	fighter.set_virtual_move(Vector2(0.0, -1.0)) # Walk North into solid bunker wall at z=4.3!
	await _wait_physics(45)
	fighter.set_virtual_move(Vector2.ZERO)
	_assert(fighter.global_position.z >= 4.4, "Solid bunker wall blocks player cleanly (z=%.2f)" % fighter.global_position.z)

	# 5. Camera Clipping Test against real Military Forest bunker/crate geometry!
	fighter.reset_fighter(Vector3(0.0, 0.25, -6.2))
	cam.yaw = 0.0 # Camera extends South (+Z) straight into the concrete command bunker at z=-4.3!
	cam.pitch = deg_to_rad(-8.0)
	cam.snap_to_target()
	await _wait_physics(5)
	var actual_cam_dist: float = cam.camera.global_position.distance_to(cam.global_position)
	_assert(actual_cam_dist < cam.spring_length - 2.0, "Camera raycast pulls forward against real Command Bunker (actual=%.2f < %.2f)" % [actual_cam_dist, cam.spring_length])

	print("=== Arena Upgrade Results: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
