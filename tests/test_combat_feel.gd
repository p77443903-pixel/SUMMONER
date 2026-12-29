extends SceneTree
## Combat feel: combo, dash-cancel, taking damage, Boss wind-up and Boss defeat.

var _pass: int = 0
var _fail: int = 0


func _check(ok: bool, label: String) -> void:
	if ok:
		_pass += 1
		print("[PASS] ", label)
	else:
		_fail += 1
		print("[FAIL] ", label)


func _wait(seconds: float) -> void:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await physics_frame


func _initialize() -> void:
	var main: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(0.3)
	for champ: String in ["aurelius", "vesper"]:
		await _run(main, champ)
	main.return_to_lobby()
	_check(is_equal_approx(Engine.time_scale, 1.0), "time scale restored after returning to lobby")
	print("RESULT: %d PASSED, %d FAILED" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)


func _run(main: Node, champ: String) -> void:
	main.enter_arena(champ, "heaven_kingdom", false)
	await _wait(0.4)
	var f: Fighter = main.fighter
	var feel: CombatFeel = main.combat_feel
	var mobs: Array = main.arena_manager.active_mobs
	for r: RivalChampion in main.arena_manager.active_rivals:
		r.set_physics_process(false)
	var boss: SentinelEnemy = null
	var mob: SentinelEnemy = null
	for m: SentinelEnemy in mobs:
		m.set_physics_process(false)
		if m.is_boss:
			boss = m
		else:
			mob = m
	_check(boss != null and mob != null, champ + ": arena has a Boss and a guardian")
	var slash: MeshInstance3D = f.slash_arc
	_check(slash.mesh is ArrayMesh and slash.material_override is ShaderMaterial, champ + ": crescent trail replaces the torus")

	# Normal combo: three swings, the third one triggers hit-stop.
	var stops: int = feel.hit_stops_triggered
	var trail_seen: bool = false
	for i: int in range(3):
		f.trigger_attack()
		var until: int = Time.get_ticks_msec() + 150
		while Time.get_ticks_msec() < until:
			await physics_frame
			trail_seen = trail_seen or slash.visible
		mob.hurtbox.receive_hit(1.0, 6.0, f.global_position)
		f.hit_landed_on.emit(mob.global_position, 30.0)
		await _wait(0.6)
	_check(trail_seen and not slash.visible, champ + ": trail shows during a swing and hides after")
	_check(feel.hit_stops_triggered == stops + 1, champ + ": only the third combo hit freezes")
	_check(is_equal_approx(Engine.time_scale, 1.0), champ + ": freeze ends on its own")

	feel.hit_stop()
	var t0: int = Time.get_ticks_msec()
	while feel.is_hit_stopped():
		await process_frame
	var held: int = Time.get_ticks_msec() - t0
	_check(held >= 35 and held <= 120, champ + ": hit-stop lasts about 40 ms (got %d)" % held)

	# Flash and recoil.
	mob.set_physics_process(true)
	mob.hurtbox.receive_hit(1.0, 6.0, f.global_position)
	_check(mob._flash_timer > 0.09 and mob._flash_timer <= 0.101, champ + ": enemy flash is 100 ms")
	await _wait(0.05)
	_check(mob._custom_rig_holder.position.length() > 0.02, champ + ": enemy model recoils")
	await _wait(0.5)
	_check(mob._custom_rig_holder.position.length() < 0.01, champ + ": recoil settles")
	mob.set_physics_process(false)

	# Dash-cancel mid-attack leaves no live hitbox or trail, and drops ghosts.
	f.trigger_attack()
	await _wait(0.15)
	f.trigger_dash()
	await physics_frame
	_check(not f.is_attacking and not f.attack_hitbox.active, champ + ": dash cancels the attack")
	await _wait(0.1)
	var ghosts: int = feel.find_children("Afterimage*", "Node3D", false, false).size()
	_check(not slash.visible and ghosts >= 1, champ + ": no leftover trail, afterimage present (%d)" % ghosts)
	await _wait(0.8)
	_check(feel.find_children("Afterimage*", "Node3D", false, false).is_empty(), champ + ": afterimages clean up")

	# Taking damage.
	var hp: float = f.health_component.current_health
	f.hurtbox.receive_hit(25.0, 5.0, f.global_position + Vector3(0, 0, -2))
	_check(f.health_component.current_health < hp, champ + ": damage applies")
	_check(main.camera_rig.get_kick().length() > 0.1, champ + ": directional camera kick")
	await _wait(0.6)
	_check(main.camera_rig.get_kick().length() < 0.02, champ + ": camera settles")
	main.camera_rig.reduced_motion = true
	main.camera_rig.kick(Vector3.RIGHT, 0.3)
	_check(main.camera_rig.get_kick().length() < 0.02, champ + ": reduced motion disables the kick")
	main.camera_rig.reduced_motion = false

	# Boss wind-up decal.
	f.health_component.is_invulnerable = true
	boss.set_physics_process(true)
	boss._set_state(SentinelEnemy.AIState.TELEGRAPH)
	await _wait(0.2)
	var decal: MeshInstance3D = boss._telegraph_decal
	_check(decal != null and decal.visible, champ + ": Boss ground decal shows on wind-up")
	boss._set_state(SentinelEnemy.AIState.STAGGER)
	await physics_frame
	_check(not decal.visible, champ + ": decal hides when interrupted")

	# Boss defeat.
	boss.hurtbox.receive_hit(100000.0, 4.0, f.global_position)
	await _wait(0.5)
	_check(boss.health_component.current_health <= 0.0, champ + ": Boss dies")
	_check(is_equal_approx(Engine.time_scale, 1.0), champ + ": time scale normal after the kill")
	_check(absf(boss._custom_rig_holder.rotation.x) > 0.1, champ + ": Boss topples")
	f.health_component.is_invulnerable = false
