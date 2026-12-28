extends SceneTree
## Renders 6 screenshots for v0.8.0-world-upgrade visual inspection via xvfb-run.

var _out_dir: String = "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/efc7c618-c988-48b3-a2cf-83c0b41ae3b7"


func _init() -> void:
	call_deferred("_run")


func _frames(n: int = 4) -> void:
	for i: int in range(n):
		await process_frame


func _save(name: String) -> void:
	await _frames(6)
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
	await _frames(5)

	var cam_rig: ThirdPersonCamera = main.get("camera_rig") as ThirdPersonCamera
	var hud: BattleHUD = main.get("hud") as BattleHUD
	var fighter: PlayerFighter = main.get("fighter") as PlayerFighter

	var shots: Array = [
		["aurelius", "heaven_kingdom", "v08_heaven"],
		["vesper", "dark_haunted_world", "v08_haunted"],
		["kurogane", "shadow_guild", "v08_shadow"],
		["vance", "military_forest", "v08_military"],
		["renji", "ancient_temple", "v08_temple"],
	]
	for s: Array in shots:
		main.call("enter_arena", s[0] as String, s[1] as String)
		await _frames(4)
		# Move fighter forward slightly so central landmark, traps, chest, Boss & minimap are clearly visible.
		fighter.global_position = Vector3(0.0, 0.35, 29.0)
		cam_rig.yaw = 0.0
		cam_rig.pitch = deg_to_rad(-16.0)
		cam_rig.snap_to_target()
		await _save(s[2] as String)

	# Full-screen Tactical Map overlay over Military Forest 400m world.
	main.call("enter_arena", "vance", "military_forest")
	await _frames(4)
	hud.toggle_tactical_map()
	await _save("v08_tactical_map")

	# Close-up of a distinct Boss archetype (Ancient Jade Guardian in Ancient Temple).
	main.call("enter_arena", "renji", "ancient_temple")
	await _frames(4)
	fighter.global_position = Vector3(0.0, 2.65, 6.5)
	if fighter.visual_root != null:
		fighter.visual_root.rotation.y = PI
	cam_rig.yaw = 0.0
	cam_rig.pitch = deg_to_rad(-10.0)
	cam_rig.snap_to_target()
	await _save("v08_boss_closeup")

	quit(0)
