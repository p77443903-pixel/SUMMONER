extends SceneTree
## Screenshots of Module 01 Pass 2: godot --path . --fixed-fps 30 -s res://tools/capture_god.gd -- <outdir>

var out: String = "user://"


func _wait(frames: int) -> void:
	for i: int in range(frames):
		RenderingServer.render_loop_enabled = i >= frames - 3
		await process_frame
	RenderingServer.render_loop_enabled = true


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))


func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	var main: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(5)
	main.lobby.select_arena("gold_arena")
	await _wait(20)
	await _shot("0_lobby")
	main.enter_arena("aurelius", "gold_arena", false)
	await _wait(30)
	var f: Fighter = main.fighter
	f.health_component.is_invulnerable = true
	await _shot("1_spawn")
	var rig: Node3D = main.camera_rig
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.fov = 40.0
	var forward: Vector3 = f._get_visual_forward()
	var centre: Vector3 = f.global_position + Vector3.UP * 1.15
	var game_cam: Camera3D = root.get_camera_3d()
	cam.make_current()
	for view: Array in [["2a_front", 0.45], ["2b_back", PI - 0.45]]:
		cam.global_position = centre + forward.rotated(Vector3.UP, view[1]) * 4.0 + Vector3.UP * 0.4
		cam.look_at(centre)
		await _wait(6)
		await _shot(view[0])
	game_cam.make_current()
	f.global_position = main.arena_manager.training_targets[1].global_position - f._get_visual_forward() * 2.4
	rig.snap_to_target()
	await _wait(15)
	f.trigger_attack()
	await _wait(5)
	await _shot("3_sword")
	await _wait(30)
	f.kit.toggle_weapon()
	f.global_position -= f._get_visual_forward() * 6.0
	rig.snap_to_target()
	await _wait(20)
	f.trigger_attack()
	await _wait(3)
	await _shot("4_pistols")
	await _wait(30)
	main.covenant._set_energy(GodBalance.ENERGY_MAX)
	main.covenant.pulse()
	await _wait(8)
	await _shot("5_pulse")
	await _wait(40)
	f.kit.set_pistols(false, false)
	f.kit.defend()
	main.ability_executor.trigger_ability("s2")
	await _wait(12)
	await _shot("6_aegis")
	quit()
