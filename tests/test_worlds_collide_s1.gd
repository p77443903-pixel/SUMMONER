extends SceneTree
## Automated test suite for SUMMONER: Worlds Collide (Sprint 1 — 5 Champions x 5 Arenas).

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== SUMMONER: Worlds Collide — Sprint 1 Automated Tests ===")

	# 1. Verify Data Registries (5 Champions, 5 Arenas, reserved hell_realm slot).
	_assert(ChampionRegistry.get_all_ids().size() == 5, "CHAMPIONS registry contains all 5 Champions")
	_assert(ArenaRegistry.get_all_ids().size() == 5, "ARENAS registry contains all 5 Arenas")
	_assert(ArenaRegistry.has_reserved_slot("hell_realm"), "ARENAS reserves 'hell_realm' slot for Sprint 4")

	# Verify Native Affinity (+10% Power) vs Cross-Realm Challenge (+50% Bonus Rewards).
	var native_info: Dictionary = ChampionRegistry.get_matchup_info("aurelius", "heaven_kingdom")
	_assert(bool(native_info["is_native"]) and is_equal_approx(float(native_info["damage_multiplier"]), 1.10), "Aurelius in Heaven Kingdom grants Native Affinity (+10% Power)")
	_assert(native_info["badge_text"] == "NATIVE AFFINITY (+10% Power)", "Native Affinity badge text exact")

	var cross_info: Dictionary = ChampionRegistry.get_matchup_info("vance", "heaven_kingdom")
	_assert(not bool(cross_info["is_native"]) and is_equal_approx(float(cross_info["reward_multiplier"]), 1.50), "Vance in Heaven Kingdom grants Cross-Realm Challenge (+50% Bonus Rewards)")
	_assert(cross_info["badge_text"] == "CROSS-REALM CHALLENGE (+50% Bonus Rewards)", "Cross-Realm badge text exact")

	# 2. Load Main scene & verify Lobby boots cleanly.
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(10)

	var lobby := main.get_node("SummonGateLobby") as SummonGateLobby
	var hud := main.get_node("BattleHUD") as BattleHUD
	var ritual := main.get_node_or_null("SummoningRitual") as CanvasLayer
	var fighter := main.get_node("PlayerFighter") as PlayerFighter
	var am := main.get_node("ArenaManager") as ArenaManager

	_assert(lobby.visible and not hud.visible, "Game boots into SUMMON GATE lobby with BattleHUD hidden")
	_assert(ritual == null or not ritual.visible, "SummoningRitual overlay stays hidden on boot (no black screen)")
	_assert(am.has_reserved_slot("hell_realm") and not am.is_arena_unlocked("hell_realm"), "ArenaManager locks reserved hell_realm slot cleanly")

	# Live lobby matchup banner updates.
	lobby.select_champion("vance")
	lobby.select_arena("heaven_kingdom")
	_assert(lobby.get_matchup_badge_text() == "CROSS-REALM CHALLENGE (+50% Bonus Rewards)", "Lobby banner updates live to Cross-Realm Challenge")
	lobby.select_arena("military_forest")
	_assert(lobby.get_matchup_badge_text() == "NATIVE AFFINITY (+10% Power)", "Lobby banner updates live to Native Affinity")

	# 3. Verify all 5 Champions load and configure exact HP stats.
	var expected_hp: Dictionary = {"aurelius": 140.0, "vesper": 95.0, "kurogane": 100.0, "vance": 110.0, "renji": 120.0}
	for cid: String in expected_hp.keys():
		var aid: String = ChampionRegistry.get_champion(cid)["home_arena_id"] as String
		main.call("enter_arena", cid, aid)
		await _wait(4)
		_assert(
			is_equal_approx(fighter.health_component.max_health, float(expected_hp[cid]))
			and am.current_arena_id == aid
			and am.get_living_mob_count() == 9,
			"Loaded %s (HP %.0f) in %s with 9 realm mobs (8 + Boss)" % [cid, fighter.health_component.max_health, aid]
		)

	# 4. Verify Native Affinity +10% damage math on Aurelius in Heaven Kingdom (base 30 -> 33).
	main.call("enter_arena", "aurelius", "heaven_kingdom")
	await _wait(6)
	var mob0: SentinelEnemy = am.active_mobs[0]
	fighter.global_position = mob0.global_position + Vector3(0.0, 0.25, 1.8)
	fighter.visual_root.rotation.y = PI
	await _wait(6)
	var hp_before: float = mob0.health_component.current_health
	fighter.trigger_attack()
	await _wait(28)
	var dmg_dealt: float = hp_before - mob0.health_component.current_health
	_assert(is_equal_approx(dmg_dealt, 33.0), "Aurelius Native Affinity deals 33.0 (30 x 1.10), got %.1f" % dmg_dealt)

	# 5. Verify Vance ranged assault rifle projectile hits enemy mob from distance!
	main.call("enter_arena", "vance", "military_forest")
	await _wait(6)
	var vmob: SentinelEnemy = am.active_mobs[1]
	fighter.global_position = vmob.global_position + Vector3(0.0, 0.25, 9.0)
	fighter.visual_root.rotation.y = PI
	await _wait(4)
	var vhp_before: float = vmob.health_component.current_health
	_assert(fighter.trigger_attack(), "Vance fires Tactical Assault Rifle projectile")
	await _wait(26)
	var vdmg: float = vhp_before - vmob.health_component.current_health
	_assert(is_equal_approx(vdmg, 22.0), "Vance Native Affinity bullet hits from 9m for 22.0 (20 x 1.10), got %.1f" % vdmg)

	# 6. Verify DASH burst + cooldown + Jump!
	var dash_start: Vector3 = fighter.global_position
	fighter.set_virtual_move(Vector2(0.0, -1.0))
	await _wait(4)
	_assert(fighter.trigger_dash() and fighter.get_dash_cooldown_remaining() > 0.5, "DASH triggers with active cooldown")
	await _wait(16)
	_assert(fighter.global_position.distance_to(dash_start) > 2.2, "DASH produces crisp burst movement")
	fighter.set_virtual_move(Vector2.ZERO)

	# 7. Verify defeating all realm mobs + AI Rival Champions displays 'REALM CONQUERED' (NOT 'Booyah')!
	for m: SentinelEnemy in am.active_mobs:
		m.health_component.take_damage(999.0)
	for r: RivalChampion in am.active_rivals:
		if is_instance_valid(r) and r.is_alive():
			r.health_component.take_damage(999.0)
	await _wait(4)
	_assert(hud.modal_panel.visible and hud.modal_title_label.text == "REALM CONQUERED", "Victory modal displays 'REALM CONQUERED'")
	_assert(not hud.modal_title_label.text.to_lower().contains("booyah"), "Victory modal does NOT use 'Booyah'")

	# 8. Verify RESET and RETURN TO LOBBY buttons/flows!
	main.call("reset_match")
	await _wait(4)
	_assert(not hud.modal_panel.visible and am.get_living_mob_count() == 9 and am.get_living_rival_count() == 2, "reset_match hides modal and respawns all 9 mobs + 2 rival champions")
	main.call("return_to_lobby")
	await _wait(4)
	_assert(lobby.visible and not hud.visible, "return_to_lobby returns cleanly to SUMMON GATE")

	_finish()


func _wait(frames: int) -> void:
	for _i: int in range(frames):
		await physics_frame


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % msg)
	else:
		_failed += 1
		printerr("[FAIL] %s" % msg)


func _finish() -> void:
	print("=== Results: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
