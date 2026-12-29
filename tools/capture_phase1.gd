extends SceneTree
## Renders Phase 1 screens for review:
## xvfb-run godot4 --path . -s res://tools/capture_phase1.gd -- <out_dir>

var _out: String = "user://"


func _init() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout


func _save(file: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, file])
	print("SAVED ", file)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	root.size = Vector2i(1280, 720)
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(2.5)
	await _save("01_lobby")

	main.call("start_summoning", "aurelius", "heaven_kingdom")
	var ritual: SummoningRitual = main.get("ritual")
	for stop: Array in [[0.3, "02_ritual_fade"], [1.35, "03_ritual_rune_beam"], [2.1, "04_ritual_materialize"]]:
		while ritual.is_active() and ritual.progress * SummoningRitual.DURATION < float(stop[0]):
			await process_frame
		await _save(stop[1])
	ritual.skip()
	await _wait(1.0)
	await _save("05_combat_heaven")

	var hud: BattleHUD = main.get("hud")
	hud.toggle_pause()
	await _wait(0.2)
	await _save("06_pause")
	hud.close_pause()

	for s: Array in [["vesper", "dark_haunted_world"], ["kurogane", "shadow_guild"], ["vance", "military_forest"], ["renji", "ancient_temple"]]:
		main.call("enter_arena", s[0], s[1])
		await _wait(1.0)
		await _save("07_" + (s[1] as String))

	# Boss close-up: the camera must stay outside the Boss body.
	main.call("enter_arena", "aurelius", "heaven_kingdom")
	var boss: SentinelEnemy = (main.get("arena_manager") as ArenaManager).get_boss_mob()
	var fighter: PlayerFighter = main.get("fighter")
	fighter.apply_invulnerability(30.0)
	# Flat open ground, idle Boss between the Champion and the camera.
	boss.aggro_range = 0.0
	boss.hearing_range = 0.0
	boss.global_position = Vector3(0.0, 0.1, 52.0)
	fighter.global_position = Vector3(0.0, 0.35, 49.0)
	(main.get("camera_rig") as ThirdPersonCamera).snap_to_target()
	await _wait(1.0)
	await _save("08_boss_behind_camera")
	quit()
