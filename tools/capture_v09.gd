extends SceneTree
## Matched before/after visual renders for v0.9.0-realism-feel (same camera/positions as v08 baseline!).

var _out_dir: String = "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/efc7c618-c988-48b3-a2cf-83c0b41ae3b7"


func _init() -> void:
	call_deferred("_run")


func _frames(n: int = 6) -> void:
	for _i: int in range(n):
		await process_frame


func _save(name: String) -> void:
	await _frames(8)
	var img: Image = root.get_texture().get_image()
	if img != null:
		var path: String = "%s/%s.png" % [_out_dir, name]
		img.save_png(path)
		print("SAVED: ", path)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var scene := load("res://scenes/main/main.tscn") as PackedScene
	var main := scene.instantiate()
	root.add_child(main)
	await _frames(6)

	var cam_rig: ThirdPersonCamera = main.get("camera_rig") as ThirdPersonCamera
	var hud: BattleHUD = main.get("hud") as BattleHUD
	var fighter: PlayerFighter = main.get("fighter") as PlayerFighter

	for s: Array in [
		["aurelius", "heaven_kingdom", "v09_heaven"],
		["vance", "military_forest", "v09_military"],
		["renji", "ancient_temple", "v09_temple"],
	]:
		main.call("enter_arena", s[0] as String, s[1] as String)
		await _frames(6)
		fighter.global_position = Vector3(0.0, 0.35, 29.0)
		cam_rig.yaw = 0.0
		cam_rig.pitch = deg_to_rad(-16.0)
		cam_rig.snap_to_target()
		await _save(s[2] as String)

	# Show hit vignette flash cue + grounded contact shadow on mid-air jump.
	main.call("enter_arena", "aurelius", "heaven_kingdom")
	await _frames(6)
	fighter.global_position = Vector3(0.0, 2.2, 29.0)
	cam_rig.yaw = 0.0
	cam_rig.pitch = deg_to_rad(-16.0)
	cam_rig.snap_to_target()
	hud.trigger_hit_flash(0.55)
	await _save("v09_jump_shadow_hit")

	quit(0)
