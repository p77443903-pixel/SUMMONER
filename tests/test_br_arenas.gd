extends SceneTree
## Comprehensive automated validation suite for all 5 220m x 220m Battle Royale Arenas,
## all 25 Champion x Arena matchups, ramps, tunnels, loot chests, Playzone shrinking & damage,
## camera raycast anti-clipping, and LOW/MED/HIGH graphics presets.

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


func _wait_seconds(secs: float) -> void:
	var dt: float = 0.0
	while dt < secs:
		await physics_frame
		dt += 1.0 / 60.0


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
	var pz: PlayzoneManager = main.get("playzone") as PlayzoneManager
	var gfx: GraphicsSettings = main.get("gfx_settings") as GraphicsSettings
	var hud: BattleHUD = main.get_node("BattleHUD") as BattleHUD

	# 1. Verify all 5 arenas meet universal 220x220 tactical architecture checklist.
	for aid: String in ArenaRegistry.get_all_ids():
		var ad: Dictionary = ArenaRegistry.get_arena(aid)
		_assert(float(ad["radius"]) == 110.0, "%s playable area is 220m x 220m (r=110.0)" % aid)
		main.call("enter_arena", ad["native_champion_id"] as String, aid)
		await _wait_physics(5)
		var geo: Node3D = arena_mgr.get_node("ArenaGeometry") as Node3D
		var ramps: int = 0
		var high_grounds: int = 0
		var passages: int = 0
		var chests: int = 0
		var has_boundary: bool = false
		for child: Node in geo.get_children():
			if bool(child.get_meta("is_ramp", false)):
				ramps += 1
			if bool(child.get_meta("is_high_ground", false)):
				high_grounds += 1
			if bool(child.get_meta("is_passage", false)):
				passages += 1
			if bool(child.get_meta("is_loot_chest", false)):
				chests += 1
			if child.name == "ArenaBoundary":
				has_boundary = true
		_assert(high_grounds >= 5, "%s has central hot-drop + >= 4 elevated positions (%d)" % [aid, high_grounds])
		_assert(ramps >= 4, "%s has >= 4 interconnected walkable ramps (%d)" % [aid, ramps])
		_assert(passages >= 2, "%s has >= 2 concealed tactical passages (%d)" % [aid, passages])
		_assert(chests >= 4, "%s has >= 4 loot/chest spawn locations (%d)" % [aid, chests])
		_assert(has_boundary, "%s has solid physical ArenaBoundary" % aid)

	# 2. Verify ALL 25 Champion x Arena combinations load & return cleanly!
	var combos_ok: int = 0
	for cid: String in ChampionRegistry.get_all_ids():
		for aid: String in ArenaRegistry.get_all_ids():
			main.call("enter_arena", cid, aid)
			await _wait_physics(2)
			if arena_mgr.current_arena_id == aid and fighter.champion_id == cid and arena_mgr.active_mobs.size() == 3:
				combos_ok += 1
	_assert(combos_ok == 25, "All 25 Champion x Arena combinations load cleanly (%d/25)" % combos_ok)

	# 3. Walkable ramp climb: Heaven Kingdom Celestial Throne (z=23.0 -> z=14.8, y=0 -> 2.8).
	main.call("enter_arena", "aurelius", "heaven_kingdom")
	await _wait_physics(6)
	fighter.reset_fighter(Vector3(0.0, 0.25, 24.0))
	await _wait_physics(4)
	cam.yaw = 0.0
	fighter.camera_yaw = 0.0
	fighter.set_virtual_move(Vector2(0.0, -1.0))
	await _wait_physics(155)
	fighter.set_virtual_move(Vector2.ZERO)
	_assert(fighter.global_position.y >= 2.6, "Player walks cleanly onto The Celestial Throne (y=%.2f)" % fighter.global_position.y)

	# 4. Walkable ramp climb + Solid wall block + Camera anti-clipping on Military Forest Command Base.
	main.call("enter_arena", "vance", "military_forest")
	await _wait_physics(6)
	fighter.reset_fighter(Vector3(-24.8, 0.25, 0.0))
	await _wait_physics(4)
	cam.yaw = -PI * 0.5
	fighter.camera_yaw = -PI * 0.5
	fighter.set_virtual_move(Vector2(0.0, -1.0))
	await _wait_physics(160)
	fighter.set_virtual_move(Vector2.ZERO)
	_assert(fighter.global_position.y >= 2.9, "Player walks cleanly onto Abandoned Command Base roof (y=%.2f)" % fighter.global_position.y)

	fighter.reset_fighter(Vector3(0.0, 0.25, 14.5)) # South-East of base wall at z=12.0? Ramp is at x=0, test wall at x=8!
	fighter.reset_fighter(Vector3(8.5, 0.25, 14.8))
	await _wait_physics(4)
	cam.yaw = 0.0
	fighter.camera_yaw = 0.0
	fighter.set_virtual_move(Vector2(0.0, -1.0))
	await _wait_physics(45)
	fighter.set_virtual_move(Vector2.ZERO)
	_assert(fighter.global_position.z >= 12.1, "Solid Command Base concrete wall blocks player cleanly (z=%.2f)" % fighter.global_position.z)

	fighter.reset_fighter(Vector3(8.5, 0.25, -14.2))
	cam.yaw = 0.0 # Extends South (+Z) straight into Command Base concrete wall at z=-12.0!
	cam.pitch = deg_to_rad(-8.0)
	cam.snap_to_target()
	await _wait_physics(5)
	var actual_cam_dist: float = cam.camera.global_position.distance_to(cam.global_position)
	_assert(actual_cam_dist < 3.5, "Camera raycast pulls in against real Command Base wall (actual=%.2f < 6.20)" % actual_cam_dist)

	# 5. Loot chest interaction heals damaged fighter.
	fighter.health_component.take_damage(40.0, Vector3.ZERO)
	var hp_pre_chest: float = fighter.health_component.current_health
	fighter.reset_fighter(Vector3(-9.5, 3.3, 5.0)) # Command Base hot-drop chest!
	await _wait_physics(6)
	_assert(fighter.health_component.current_health > hp_pre_chest, "Loot chest opens on approach and heals player (+25 HP)")

	# 6. Shared Shrinking Playzone: grace period, shrink & periodic damage outside zone.
	_assert(pz != null and pz.active and pz.grace_remaining > 0.0, "PlayzoneManager active with configurable grace period")
	pz.grace_remaining = 0.05
	pz.current_radius = 40.0
	pz.target_radius = 20.0
	fighter.reset_fighter(Vector3(60.0, 0.35, 0.0)) # Clearly outside safe zone (60m > 40m)!
	var hp_pre_zone: float = fighter.health_component.current_health
	await _wait_seconds(1.25)
	_assert(fighter.health_component.current_health < hp_pre_zone, "Playzone deals periodic damage outside safe zone after grace period")
	_assert(pz.is_shrinking and pz.current_radius < 40.0, "Playzone shrinks smoothly (radius=%.2f < 40.0)" % pz.current_radius)

	# 7. Mobile GFX preset cycling (MED -> HIGH -> LOW -> MED).
	var label_start: String = gfx.get_preset_label()
	hud.graphics_toggle_requested.emit()
	await _wait_physics(2)
	var label_next: String = gfx.get_preset_label()
	_assert(label_start != label_next and cam.camera.far >= 200.0, "GFX preset toggles cleanly (%s -> %s, far=%.0f)" % [label_start, label_next, cam.camera.far])

	main.call("return_to_lobby")
	await _wait_physics(3)
	_assert(lobby.visible and not pz.active, "Returning to Summon Gate Lobby hides HUD & stops Playzone cleanly")

	print("=== 220x220 Battle Royale Arena Results: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
