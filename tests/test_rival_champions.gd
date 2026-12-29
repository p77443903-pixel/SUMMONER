extends SceneTree
## Sprint 3 Verification Suite — AI Rival Champions, PvPvE collision layers,
## elimination feed, rival-aware victory gate and match reset.

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", label)
	else:
		_failed += 1
		print("  [FAIL] ", label)


func _init() -> void:
	call_deferred("_run")


func _wait(frames: int) -> void:
	for _i: int in range(frames):
		await physics_frame


func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _run() -> void:
	print("\n=== SUMMONER SPRINT 3 RIVAL CHAMPION TESTS ===")

	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(8)

	var am := main.get_node("ArenaManager") as ArenaManager
	var fighter := main.get_node("PlayerFighter") as PlayerFighter
	var hud := main.get_node("BattleHUD") as BattleHUD

	# 1. Rivals spawn on match start with valid distinct champion kits.
	main.call("enter_arena", "aurelius", "heaven_kingdom", false)
	await _wait(6)
	_assert(am.active_rivals.size() == 2, "Match spawns 2 AI Rival Champions")
	var ids: Array[String] = []
	for r: RivalChampion in am.active_rivals:
		ids.append(r.champion_id)
		_assert(is_instance_valid(r) and r.is_alive(), "Rival %s is alive and configured" % r.champion_id)
		_assert(r.champion_data.get("name", "") == r.rival_display_name, "Rival display name matches registry (%s)" % r.rival_display_name)
		_assert(r.champion_id != fighter.champion_id, "Rival %s is not the player's champion" % r.champion_id)
	_assert(ids[0] != ids[1], "The two rivals use distinct champions")

	# 2. Rivals show up as orange rival markers in radar data, not as mobs/bosses.
	var detected: Array[Dictionary] = am.get_detected_enemies(fighter.global_position, 220.0)
	var rival_markers: int = 0
	for e: Dictionary in detected:
		if bool(e.get("is_rival", false)) and not bool(e.get("is_boss", false)):
			rival_markers += 1
	_assert(rival_markers == 2, "Radar detection exposes 2 rival markers (got %d)" % rival_markers)

	# Pick a melee rival for deterministic combat checks.
	var melee_rival: RivalChampion = null
	for r: RivalChampion in am.active_rivals:
		if str(r.champion_data.get("attack_type", "")) != "ranged_rifle":
			melee_rival = r
			break
	_assert(melee_rival != null, "At least one spawned rival is a melee fighter")
	if melee_rival == null:
		_finish()
		return
	var other_rival: RivalChampion = am.active_rivals[1] if am.active_rivals[0] == melee_rival else am.active_rivals[0]

	# Isolate the arena for clean AI tests: park the other rival far away.
	other_rival.set_physics_process(false)
	other_rival.global_position = Vector3(120.0, 0.4, 120.0)

	# 3. AI chase: rival closes distance toward the player.
	fighter.global_position = Vector3(0.0, 0.4, 48.0)
	melee_rival.set_physics_process(true)
	melee_rival.reset_rival(Vector3(0.0, 0.4, 38.0))
	melee_rival.home_position = Vector3(0.0, 0.4, 38.0)
	var d0: float = _flat_dist(melee_rival.global_position, fighter.global_position)
	await _wait(34)
	var d1: float = _flat_dist(melee_rival.global_position, fighter.global_position)
	_assert(d1 < d0 - 0.6, "Rival AI chases the player Champion (%.1fm -> %.1fm)" % [d0, d1])

	# 4. Melee rival damages the player (RivalAttack -> PlayerHurtbox).
	fighter.health_component.reset_health()
	fighter.global_position = Vector3(0.0, 0.4, 44.0)
	melee_rival.reset_rival(Vector3(0.0, 0.4, 42.1))
	melee_rival.home_position = Vector3(0.0, 0.4, 42.1)
	var php0: float = fighter.health_component.current_health
	await _wait(110)
	_assert(fighter.health_component.current_health < php0, "Melee rival lands an attack on the player Champion (HP %.0f -> %.0f)" % [php0, fighter.health_component.current_health])

	# 5. Player melee hits the rival (PlayerAttack -> RivalHurtbox).
	melee_rival.set_physics_process(false)
	fighter.global_position = Vector3(0.0, 0.4, 44.0)
	fighter.visual_root.rotation.y = 0.0
	melee_rival.global_position = fighter.global_position + Vector3(0.0, 0.0, 1.85)
	melee_rival.velocity = Vector3.ZERO
	await _wait(3)
	var rhp0: float = melee_rival.health_component.current_health
	fighter.trigger_attack()
	await _wait(28)
	_assert(melee_rival.health_component.current_health < rhp0, "Player attack damages the rival Champion (HP %.0f -> %.0f)" % [rhp0, melee_rival.health_component.current_health])

	# 6. Ranged rival projectile hits the player through the RivalAttack layer/mask.
	await _wait(42) # let player i-frames expire
	fighter.health_component.reset_health()
	fighter.global_position = Vector3(0.0, 0.4, 44.0)
	var vance_r: RivalChampion = am.spawn_rival_for_test("vance", "Vance", fighter, Vector3(0.0, 0.4, 53.0))
	_assert(vance_r != null and vance_r.projectile_mask == 97 and vance_r.projectile_layer == 256, "Ranged rival retunes projectile to RivalAttack (layer 256, mask 97)")
	vance_r.set_physics_process(false)
	vance_r.global_position = Vector3(0.0, 0.4, 53.0)
	vance_r.visual_root.rotation.y = PI # face -Z toward player at z=44
	await _wait(3)
	var vhp0: float = fighter.health_component.current_health
	_assert(vance_r.trigger_attack(), "Ranged rival fires assault rifle")
	await _wait(30)
	_assert(fighter.health_component.current_health < vhp0, "Rival projectile hits the player from 9m (HP %.0f -> %.0f)" % [vhp0, fighter.health_component.current_health])
	am.active_rivals.erase(vance_r)
	vance_r.queue_free()
	await _wait(2)

	# 7. Elimination feed + victory waits for BOTH realm mobs and rival champions.
	var feed: Array = []
	am.rival_defeated.connect(func(rname: String, remaining: int, _pos: Vector3) -> void: feed.append([rname, remaining]))
	for m: SentinelEnemy in am.active_mobs:
		m.health_component.take_damage(999.0)
	await _wait(6)
	_assert(not hud.modal_panel.visible, "Defeating all realm mobs alone does NOT end the match while rivals live")
	_assert(am.get_living_rival_count() == 2, "Both rival champions remain alive before being eliminated")

	var first_name: String = melee_rival.rival_display_name
	melee_rival.health_component.take_damage(999.0)
	await _wait(4)
	_assert(not feed.is_empty() and str(feed[0][0]) == first_name and int(feed[0][1]) == 1, "Elimination feed reports '%s' with 1 rival left" % first_name)
	_assert(hud.toast_label.text.contains("ELIMINATED"), "HUD shows elimination toast (got '%s')" % hud.toast_label.text)
	_assert(not hud.modal_panel.visible, "Match stays live with 1 rival remaining")

	other_rival.set_physics_process(true)
	other_rival.health_component.take_damage(999.0)
	await _wait(6)
	_assert(feed.size() == 2 and int(feed[1][1]) == 0, "Second rival elimination reports 0 remaining")
	_assert(hud.modal_panel.visible and hud.modal_title_label.text == "REALM CONQUERED", "Victory modal appears once mobs and all rivals are defeated")

	# 8. Reset respawns both rival champions and hides the modal.
	main.call("reset_match")
	await _wait(6)
	_assert(not hud.modal_panel.visible and am.get_living_mob_count() == 9 and am.get_living_rival_count() == 2, "reset_match respawns 9 mobs + 2 rival champions")
	var reset_ok: bool = true
	for r: RivalChampion in am.active_rivals:
		if not is_instance_valid(r) or not r.is_alive() or _flat_dist(r.global_position, fighter.global_position) < 4.0:
			reset_ok = false
	_assert(reset_ok, "Reset rivals are alive and respawned away from the player spawn")

	_finish()


func _finish() -> void:
	print("\nRESULT: %d PASSED, %d FAILED" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
