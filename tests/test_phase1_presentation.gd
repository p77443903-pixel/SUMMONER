extends SceneTree
## Phase 1: Summoning Ritual, clean HUD + pause menu, camera collision, presentation.

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run")


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", label)
	else:
		_failed += 1
		printerr("  [FAIL] ", label)


func _frames(n: int = 4) -> void:
	for _i: int in range(n):
		await physics_frame


func _run() -> void:
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(6)
	var lobby: SummonGateLobby = main.get("lobby")
	var hud: BattleHUD = main.get("hud")
	var fighter: PlayerFighter = main.get("fighter")
	var cam: ThirdPersonCamera = main.get("camera_rig")
	var am: ArenaManager = main.get("arena_manager")
	var ritual: SummoningRitual = main.get("ritual")
	var env: Environment = am.world_environment.environment

	var preview: ChampionPreview = lobby.get("_preview")
	lobby.select_champion("renji")
	_assert(preview != null and preview.champion_id == "renji", "Lobby 3D preview follows the selected Champion")

	# Ritual starts from the lobby button signal and locks gameplay.
	lobby.enter_arena_requested.emit("aurelius", "heaven_kingdom")
	await _frames(4)
	var exposure: float = float(ArenaManager.REALM_GRADE["heaven_kingdom"][0])
	var mobs_root: Node = am.active_mobs[0].get_parent()
	_assert(bool(main.get("summoning")) and ritual.is_active(), "ENTER ARENA plays the Summoning Ritual")
	_assert(not hud.visible and ritual.skip_button != null, "HUD hidden and SKIP offered during the ritual")
	_assert(fighter.process_mode == Node.PROCESS_MODE_DISABLED and mobs_root.process_mode == Node.PROCESS_MODE_DISABLED, "Champion and mobs are frozen")
	_assert(env.tonemap_exposure < exposure, "Realm is dimmed during the ritual")

	ritual.skip()
	await _frames(4)
	_assert(not bool(main.get("summoning")) and hud.visible, "SKIP unlocks combat and shows the HUD")
	_assert(fighter.process_mode == Node.PROCESS_MODE_INHERIT and mobs_root.process_mode == Node.PROCESS_MODE_INHERIT, "Champion and mobs resume")
	_assert(is_equal_approx(env.tonemap_exposure, exposure) and fighter.visual_root.visible and not cam.cinematic, "Exposure, Champion and camera restored")

	# Natural finish (no skip).
	main.call("return_to_lobby")
	main.call("start_summoning", "vance", "military_forest")
	var waited: float = 0.0
	while bool(main.get("summoning")) and waited < 8.0:
		await process_frame
		waited += root.get_process_delta_time()
	_assert(not bool(main.get("summoning")) and hud.visible, "Ritual finishes on its own")

	# Leaving mid-ritual.
	main.call("start_summoning", "vesper", "dark_haunted_world")
	await _frames(3)
	main.call("return_to_lobby")
	await _frames(3)
	_assert(not bool(main.get("summoning")) and not ritual.is_active() and lobby.visible and not hud.visible, "Ritual cancels cleanly back to the lobby")

	# Clean HUD: utility buttons live only inside the pause menu.
	main.call("enter_arena", "aurelius", "heaven_kingdom")
	await _frames(4)
	var hidden_ok: bool = true
	for b: Button in [hud.audio_button, hud.gfx_button, hud.motion_button]:
		hidden_ok = hidden_ok and hud.pause_overlay.is_ancestor_of(b) and not b.is_visible_in_tree()
	_assert(hidden_ok and hud.gear_button.is_visible_in_tree(), "Only the gear shows on the combat HUD")
	hud.gear_button.pressed.emit()
	_assert(paused and hud.pause_overlay.visible, "Gear opens the pause menu and pauses the game")
	main.call("reset_match")
	_assert(not paused and not hud.pause_overlay.visible, "Restart closes the menu and unpauses")

	# Camera: SpringArm3D probe plus camera-only blockers.
	_assert(cam.spring_arm.shape is SphereShape3D and (cam.spring_arm.collision_mask & CameraBlockers.LAYER) != 0, "SpringArm3D sphere probe scans camera blockers")
	var boss: SentinelEnemy = am.get_boss_mob()
	var blocker := boss.get_node_or_null("CameraBlocker") as StaticBody3D
	_assert(blocker != null and blocker.collision_layer == CameraBlockers.LAYER, "Boss has a camera-only body")
	_assert(not am.find_children("CameraBlocker", "StaticBody3D", true, false).is_empty(), "Tall decorations have camera blockers")

	main.call("set", "in_match", true)
	fighter.apply_invulnerability(30.0)
	boss.global_position = Vector3(0.0, 0.1, 53.0)
	fighter.reset_fighter(Vector3(0.0, 0.35, 49.0))
	cam.reset_camera()
	await _frames(12)
	_assert(cam.current_distance < cam.spring_length - 1.0, "Camera pulls forward in front of the Boss (%.2f)" % cam.current_distance)
	boss.health_component.take_damage(99999.0)
	await _frames(12)
	_assert(blocker.collision_layer == 0, "Dead Boss stops blocking the camera")

	_assert(env.tonemap_mode == Environment.TONE_MAPPER_ACES and env.glow_enabled, "ACES and glow active on MED")
	var floor_mesh: MeshInstance3D = am.find_children("ArenaFloor", "StaticBody3D", true, false)[0].get_child(0) as MeshInstance3D
	var stone := floor_mesh.material_override as StandardMaterial3D
	_assert(stone != null and stone.albedo_texture is NoiseTexture2D and stone.normal_enabled, "Floor uses procedural PBR stone")

	print("\nRESULT: %d PASSED, %d FAILED" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
