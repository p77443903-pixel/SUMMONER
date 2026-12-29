extends SceneTree
## Screenshots of the combat feel pass: godot --path . -s res://tools/capture_combat.gd -- <outdir>

var out: String = "user://"


# Drawing is skipped while waiting (needs --fixed-fps); the last frames before a shot are drawn.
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
	for champ: String in ["aurelius", "vesper"]:
		main.enter_arena(champ, "heaven_kingdom", false)
		await _wait(10)
		for r: RivalChampion in main.arena_manager.active_rivals:
			r.set_physics_process(false)
			r.visible = false
		var f: Fighter = main.fighter
		f.health_component.is_invulnerable = true
		var boss: SentinelEnemy = null
		for m: SentinelEnemy in main.arena_manager.active_mobs:
			m.set_physics_process(false)
			if m.is_boss:
				boss = m
			else:
				m.global_position += Vector3(60, 0, 0)
		main.playzone.set_process(false)
		main.playzone.set_physics_process(false)
		await _wait(30)
		await _shot(champ + "_0_spawn")
		boss.global_position = f.global_position + Vector3(0.0, 0.0, -2.8)
		boss.visual_root.rotation.y = 0.0
		f.visual_root.rotation.y = PI
		main.camera_rig.snap_to_target()
		await _wait(20)
		f.trigger_attack()
		await _wait(4)
		await _shot(champ + "_1_slash")
		boss.hurtbox.receive_hit(45.0, 6.0, f.global_position)
		f.hit_landed_on.emit(boss.hurtbox.global_position, 45.0)
		await _wait(2)
		await _shot(champ + "_2_impact")
		await _wait(30)
		boss.set_physics_process(true)
		boss._set_state(SentinelEnemy.AIState.TELEGRAPH)
		await _wait(14)
		await _shot(champ + "_3_telegraph")
		boss._set_state(SentinelEnemy.AIState.STAGGER)
		boss.set_physics_process(false)
		f.trigger_dash(Vector3(1.0, 0.0, 0.0))
		await _wait(5)
		await _shot(champ + "_4_dash")
		await _wait(40)
		main.ability_executor.trigger_ability("ult")
		await _wait(16)
		await _shot(champ + "_5_ult")
		await _wait(140)
		boss.set_physics_process(true)
		boss.hurtbox.receive_hit(100000.0, 4.0, f.global_position)
		await _wait(14)
		await _shot(champ + "_6_bossdown")
	quit()
