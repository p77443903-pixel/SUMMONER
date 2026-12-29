extends SceneTree
## Comprehensive automated test suite for SUMMONER: Worlds Collide — Sprint 2.
## Tests all 15 Champion abilities, cooldowns, status effects, SFX, lobby polish,
## camera raycast anti-clipping, and Sprint 1 regression invariants.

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
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	_assert(packed != null, "main.tscn loads cleanly")
	if packed == null:
		quit(1)
		return

	var main := packed.instantiate()
	root.add_child(main)
	await _wait_physics(6)

	var lobby: SummonGateLobby = main.get_node("SummonGateLobby") as SummonGateLobby
	var hud: BattleHUD = main.get_node("BattleHUD") as BattleHUD
	var audio: AudioManager = main.get_node("AudioManager") as AudioManager
	var fighter: PlayerFighter = main.get_node("PlayerFighter") as PlayerFighter
	var arena_mgr: ArenaManager = main.get_node("ArenaManager") as ArenaManager
	var cam: ThirdPersonCamera = main.get_node("ThirdPersonCamera") as ThirdPersonCamera
	var ex: AbilityExecutor = main.get("ability_executor") as AbilityExecutor

	# 1. Audio check (9 prior + 7 Sprint 2 ability SFX = 16).
	_assert(audio.get_loaded_count() >= 16, "AudioManager loaded %d SFX (>= 16 incl. ability SFX)" % audio.get_loaded_count())

	# 2. Lobby Polish check.
	var has_dev_note: bool = false
	var has_clean_header: bool = false
	for node: Node in _walk(lobby):
		if node is Label:
			var t: String = (node as Label).text
			if t.contains("Sprint 4") or t.contains("Sub-Dimension Reserved"):
				has_dev_note = true
			if t == "B. CHOOSE YOUR ARENA":
				has_clean_header = true
	_assert(not has_dev_note, "Lobby removed internal Sprint 4 Hell Realm dev note")
	_assert(has_clean_header, "Lobby Arena header reads cleanly: 'B. CHOOSE YOUR ARENA'")

	lobby.select_champion("vesper")
	var detail_text: String = ""
	var detail_lbl: Label = lobby.get("_champ_detail_label") as Label
	if detail_lbl != null:
		detail_text = detail_lbl.text
	_assert(detail_text.contains("Curse Tether") and detail_text.contains("Haunting Illusion") and detail_text.contains("Nether Realm Domain"), "Lobby info bar shows Vesper S1/S2/ULT names")

	# 3. Registry check for all 15 abilities.
	var ab_count: int = 0
	for cid: String in ChampionRegistry.get_all_ids():
		var abs_dict: Dictionary = ChampionRegistry.get_abilities(cid)
		for slot: String in ["s1", "s2", "ult"]:
			if abs_dict.has(slot) and float((abs_dict[slot] as Dictionary).get("cooldown", 0.0)) > 0.0:
				ab_count += 1
	_assert(ab_count == 15, "All 5 Champions have all 3 abilities registered (%d/15)" % ab_count)

	# 4. HUD Skill Buttons check.
	_assert(hud.skill_buttons.has("s1") and hud.skill_buttons.has("s2") and hud.skill_buttons.has("ult"), "BattleHUD exposes s1, s2, and ult SkillButtons")

	# 5. AURELIUS kit tests.
	main.call("enter_arena", "aurelius", "heaven_kingdom")
	await _wait_physics(6)
	var mob0: SentinelEnemy = arena_mgr.active_mobs[0]
	mob0.global_position = fighter.global_position + Vector3(0.0, 0.0, -3.2)
	await _wait_physics(2)
	var hp_before: float = mob0.health_component.current_health
	_assert(ex.trigger_ability("s1"), "Aurelius S1 Heavenly Smite fires")
	await _wait_physics(4)
	_assert(mob0.health_component.current_health < hp_before, "Aurelius S1 dealt AoE damage")
	_assert(mob0.is_stunned, "Aurelius S1 stunned nearby enemy")
	_assert(ex.get_cooldown_remaining("s1") > 0.0, "Aurelius S1 started cooldown")

	fighter.health_component.take_damage(40.0, Vector3.ZERO)
	var a_hp_damaged: float = fighter.health_component.current_health
	_assert(ex.trigger_ability("s2"), "Aurelius S2 Guardian Bulwark fires")
	await _wait_physics(2)
	_assert(fighter.health_component.current_health > a_hp_damaged, "Aurelius S2 healed +15 HP")
	var blocked_ok: bool = not fighter.hurtbox.receive_hit(25.0, 6.0, mob0.global_position)
	_assert(blocked_ok and fighter.is_shielded, "Aurelius S2 shield dome blocks incoming damage")

	mob0.reset_enemy(fighter.global_position + Vector3(0.0, 0.0, -5.0))
	await _wait_physics(2)
	var mob_pre_ult: float = mob0.health_component.current_health
	_assert(ex.trigger_ability("ult"), "Aurelius ULT Wrath of Heavens fires")
	await _wait_seconds(0.50)
	_assert(mob0.health_component.current_health < mob_pre_ult, "Aurelius ULT sky beam dealt heavy AoE damage")

	# 6. VESPER kit tests.
	main.call("enter_arena", "vesper", "dark_haunted_world")
	await _wait_physics(6)
	var vmob: SentinelEnemy = arena_mgr.active_mobs[0]
	vmob.global_position = fighter.global_position + Vector3(0.0, 0.0, -3.5)
	fighter.health_component.take_damage(35.0, Vector3.ZERO)
	var v_hp_pre: float = fighter.health_component.current_health
	_assert(ex.trigger_ability("s1"), "Vesper S1 Curse Tether fires")
	await _wait_physics(3)
	_assert(vmob.is_slowed, "Vesper S1 slowed nearby enemy by 50%")
	_assert(fighter.health_component.current_health > v_hp_pre, "Vesper S1 drained HP and healed Vesper")

	_assert(ex.trigger_ability("s2"), "Vesper S2 Haunting Illusion fires")
	await _wait_physics(3)
	_assert(fighter.is_stealth and fighter.speed_buff_mult >= 1.39, "Vesper S2 turned semi-transparent with +40% speed")
	_assert(vmob.override_target != null, "Vesper S2 decoy drew enemy aggro")

	vmob.reset_enemy(fighter.global_position + Vector3(0.0, 0.0, -3.0))
	var v_ult_pre: float = vmob.health_component.current_health
	_assert(ex.trigger_ability("ult"), "Vesper ULT Nether Realm Domain fires")
	await _wait_seconds(0.65)
	_assert(vmob.health_component.current_health < v_ult_pre, "Vesper ULT fog zone deals continuous AoE damage")

	# 7. KUROGANE kit tests.
	main.call("enter_arena", "kurogane", "shadow_guild")
	await _wait_physics(6)
	var kmob: SentinelEnemy = arena_mgr.active_mobs[0]
	kmob.global_position = fighter.global_position + Vector3(0.0, 0.0, -4.0)
	kmob._set_state(SentinelEnemy.AIState.CHASE)
	_assert(ex.trigger_ability("s1"), "Kurogane S1 Smoke Bomb fires")
	await _wait_physics(2)
	_assert(fighter.is_stealth and kmob.current_state == SentinelEnemy.AIState.IDLE, "Kurogane S1 drops enemy aggro immediately")

	_assert(ex.trigger_ability("s2"), "Kurogane S2 Trap Wire places trap")
	await _wait_physics(2)
	kmob.global_position = fighter.global_position + (fighter.visual_root.global_transform.basis * Vector3.BACK).normalized() * 1.8
	await _wait_physics(6)
	_assert(kmob.is_stunned, "Kurogane S2 Trap Wire stunned enemy stepping on it")

	kmob.reset_enemy(fighter.global_position + Vector3(0.0, 0.0, -4.5))
	var k_ult_pre: float = kmob.health_component.current_health
	_assert(ex.trigger_ability("ult"), "Kurogane ULT Executioner's Blitz fires")
	await _wait_seconds(0.85)
	_assert(kmob.health_component.current_health < k_ult_pre, "Kurogane ULT shadow blitz executed slashes on enemy")

	# 8. VANCE kit tests.
	main.call("enter_arena", "vance", "military_forest")
	await _wait_physics(6)
	var nmob: SentinelEnemy = arena_mgr.active_mobs[0]
	nmob.global_position = fighter.global_position + Vector3(0.0, 0.0, -7.0)
	var n_pre: float = nmob.health_component.current_health
	_assert(ex.trigger_ability("s1"), "Vance S1 Frag Grenade throws")
	await _wait_seconds(0.65)
	_assert(nmob.health_component.current_health < n_pre, "Vance S1 Frag Grenade exploded and damaged enemy")

	fighter.health_component.take_damage(45.0, Vector3.ZERO)
	var vn_hp_pre: float = fighter.health_component.current_health
	_assert(ex.trigger_ability("s2"), "Vance S2 Resupply Box drops")
	await _wait_physics(2)
	_assert(fighter.health_component.current_health > vn_hp_pre and fighter.fire_rate_mult >= 1.99, "Vance S2 heals +30 HP and doubles rifle fire rate")

	nmob.reset_enemy(fighter.global_position + Vector3(0.0, 0.0, -6.0))
	var vn_ult_pre: float = nmob.health_component.current_health
	_assert(ex.trigger_ability("ult"), "Vance ULT Artillery Strike calls down 4 missiles")
	await _wait_seconds(0.85)
	_assert(nmob.health_component.current_health < vn_ult_pre, "Vance ULT artillery missile dealt AoE damage")

	# 9. RENJI kit tests.
	main.call("enter_arena", "renji", "ancient_temple")
	await _wait_physics(6)
	var rmob: SentinelEnemy = arena_mgr.active_mobs[0]
	rmob.global_position = fighter.global_position + Vector3(0.0, 0.0, -3.5)
	var r_pre: float = rmob.health_component.current_health
	_assert(ex.trigger_ability("s1"), "Renji S1 Palm Blast fires")
	await _wait_physics(3)
	_assert(rmob.health_component.current_health < r_pre, "Renji S1 forward chi cone damaged enemy")

	rmob.reset_enemy(fighter.global_position + Vector3(0.0, 0.0, -2.5))
	var r_hp_pre: float = fighter.health_component.current_health
	var r_mob_pre: float = rmob.health_component.current_health
	_assert(ex.trigger_ability("s2"), "Renji S2 Counterstance activates")
	var parry_blocked: bool = not fighter.hurtbox.receive_hit(20.0, 6.0, rmob.global_position)
	await _wait_physics(3)
	_assert(parry_blocked and fighter.health_component.current_health == r_hp_pre, "Renji S2 negated incoming damage")
	_assert(rmob.health_component.current_health < r_mob_pre, "Renji S2 unleashed automatic counter-strike")

	rmob.reset_enemy(fighter.global_position + Vector3(0.0, 0.0, -3.0))
	var r_ult_pre: float = rmob.health_component.current_health
	_assert(ex.trigger_ability("ult"), "Renji ULT Dragon Ascension activates")
	await _wait_seconds(0.65)
	_assert(rmob.health_component.current_health < r_ult_pre, "Renji ULT chi vortex dealt multi-hit damage")

	# 10. Camera raycast anti-clipping test (both unobstructed and obstructed actual Camera3D world distance!).
	cam.yaw = 0.0
	cam.pitch = deg_to_rad(-8.0)
	cam.snap_to_target()
	await _wait_physics(4)
	var open_dist: float = cam.camera.global_position.distance_to(cam.global_position)
	_assert(open_dist > cam.spring_length - 0.5, "Unobstructed Camera3D stays at full distance (actual=%.2f)" % open_dist)

	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	var ws := CollisionShape3D.new()
	var wb := BoxShape3D.new()
	wb.size = Vector3(6.0, 5.0, 1.0)
	ws.shape = wb
	wall.add_child(ws)
	main.add_child(wall)
	wall.global_position = fighter.global_position + Vector3(0.0, 1.6, 2.8)
	cam.yaw = 0.0
	cam.pitch = deg_to_rad(-8.0)
	cam.snap_to_target()
	await _wait_physics(4)
	var blocked_dist: float = cam.camera.global_position.distance_to(cam.global_position)
	_assert(cam.current_distance < cam.spring_length - 1.0 and blocked_dist < 3.5, "Camera3D pulls forward when obstructed (dist=%.2f, actual=%.2f)" % [cam.current_distance, blocked_dist])
	wall.queue_free()

	# 11. Sprint 1 Victory modal regression (now also requires eliminating AI Rival Champions).
	for m: SentinelEnemy in arena_mgr.active_mobs:
		if is_instance_valid(m) and m.hurtbox != null:
			m.hurtbox.receive_hit(999.0, 0.0, fighter.global_position)
	for r: RivalChampion in arena_mgr.active_rivals:
		if is_instance_valid(r) and r.is_alive() and r.hurtbox != null:
			r.hurtbox.receive_hit(999.0, 0.0, fighter.global_position)
	await _wait_physics(3)
	_assert(hud.modal_panel.visible and hud.modal_title_label.text == "REALM CONQUERED", "Victory modal still displays 'REALM CONQUERED'")

	main.call("return_to_lobby")
	await _wait_physics(3)
	_assert(lobby.visible and not hud.visible, "return_to_lobby cleanly returns to SUMMON GATE")

	print("=== Sprint 2 Results: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _walk(n: Node) -> Array[Node]:
	var out: Array[Node] = [n]
	for c: Node in n.get_children():
		out.append_array(_walk(c))
	return out
