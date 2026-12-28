extends SceneTree
## Realistic Game Feel Verification Suite (v0.9.0-realism-feel)
## Tests material contrast, non-psychic LOS perception/memory/search AI,
## jump landing weight, contact shadow grounding, clean dash interruption,
## reduced-motion camera toggle, and mute-safe incoming hit vignette.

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


func _frames(n: int = 4) -> void:
	for _i: int in range(n):
		await physics_frame


func _run() -> void:
	print("\n=== SUMMONER v0.9.0 REALISM & GAME FEEL TESTS ===")
	var main_scene := load("res://scenes/main/main.tscn") as PackedScene
	var main := main_scene.instantiate()
	root.add_child(main)
	await _frames(4)

	var arena_mgr: ArenaManager = main.get("arena_manager") as ArenaManager
	var fighter: PlayerFighter = main.get("fighter") as PlayerFighter
	var cam_rig: ThirdPersonCamera = main.get("camera_rig") as ThirdPersonCamera
	var hud: BattleHUD = main.get("hud") as BattleHUD

	# 1. Material differentiation (cel specular separation).
	var m_matte := ArenaBuilder.toon(Color.GRAY, Color.DARK_GRAY, Color.BLACK, 0.0, 0.04, 0.04, 0.34)
	var m_metal := ArenaBuilder.toon(Color.GOLD, Color.DARK_GOLDENROD, Color.BLACK, 0.0, 0.24, 0.72, 0.055)
	_assert(float(m_metal.get_shader_parameter("specular_strength")) > float(m_matte.get_shader_parameter("specular_strength")) * 10.0, "Metallic specular distinctly stronger than matte stone")
	_assert(float(m_metal.get_shader_parameter("specular_size")) < float(m_matte.get_shader_parameter("specular_size")) * 0.3, "Metallic highlight band tighter/sharper than matte stone")

	# 2. Grounding & contact shadow.
	main.call("enter_arena", "aurelius", "heaven_kingdom")
	await _frames(4)
	_assert(fighter.get("_contact_shadow") != null, "Player Fighter has grounded contact shadow disc")
	var mob: SentinelEnemy = arena_mgr.active_mobs[0]
	_assert(mob.get("_contact_shadow") != null, "SentinelEnemy has grounded contact shadow disc")

	# 3. Non-psychic LOS perception, memory & SEARCH state!
	# Place a solid blocker wall directly between mob and fighter.
	var wall := ArenaBuilder.static_box(arena_mgr, Vector3(0.0, 2.0, 62.0), Vector3(14.0, 4.0, 1.5), m_matte)
	mob.reset_enemy(Vector3(0.0, 0.35, 56.0))
	mob.aggro_range = 24.0
	fighter.global_position = Vector3(0.0, 0.35, 68.0)
	await _frames(10)
	_assert(not mob.can_perceive_target(12.0), "Solid wall blocks enemy LOS (non-psychic AI)")
	_assert(mob.current_state == SentinelEnemy.AIState.IDLE, "Enemy stays IDLE behind solid cover")

	# Move Fighter into open line-of-sight -> enemy spots & transitions IDLE -> CHASE.
	fighter.global_position = Vector3(0.0, 0.35, 50.0)
	await _frames(12)
	_assert(mob.can_perceive_target(6.0), "Enemy spots Fighter in clear line-of-sight")
	_assert(mob.current_state == SentinelEnemy.AIState.CHASE, "Enemy transitions IDLE -> CHASE on clear LOS")

	# Hide back behind the wall -> enemy loses sight & enters SEARCH memory state!
	fighter.global_position = Vector3(0.0, 0.35, 68.0)
	await _frames(14)
	_assert(not mob.has_line_of_sight, "Enemy loses sight once Fighter hides behind wall")
	_assert(mob.current_state == SentinelEnemy.AIState.SEARCH, "Enemy transitions CHASE -> SEARCH when LOS breaks")

	# Expire memory timer -> enemy gives up & returns cleanly to IDLE!
	mob._memory_timer = 0.02
	await _frames(4)
	_assert(mob.current_state == SentinelEnemy.AIState.IDLE, "Enemy forgets & returns SEARCH -> IDLE after memory expires")
	wall.queue_free()

	# Stealth breaks LOS at medium range.
	fighter.global_position = Vector3(0.0, 0.35, 48.0)
	fighter.apply_stealth(2.0)
	_assert(not mob.can_perceive_target(8.0), "Stealth breaks enemy perception at 8m")
	fighter.stealth_timer = 0.0

	# 4. Physical landing weight & squash.
	var land_state := {"hit": false, "speed": 0.0}
	fighter.landed.connect(func(spd: float) -> void:
		land_state["hit"] = true
		land_state["speed"] = spd
	)
	fighter.global_position = Vector3(0.0, 0.35, 38.0)
	await _frames(4)
	fighter.trigger_jump()
	await _frames(4)
	_assert(fighter.get("_contact_shadow").visible, "Contact shadow stays grounded beneath mid-air jump")
	await _frames(62)
	_assert(bool(land_state["hit"]) and float(land_state["speed"]) > 4.0, "Landing emits landed signal with impact speed (%.1f)" % float(land_state["speed"]))

	# 5. Clean melee interruption on DASH (zero ghost hitboxes!).
	fighter.reset_fighter(Vector3(0.0, 0.35, 38.0))
	await _frames(2)
	fighter.trigger_attack()
	_assert(fighter.is_attacking, "Attack begins cleanly")
	var dashed_ok: bool = fighter.trigger_dash(Vector3.FORWARD)
	await _frames(2)
	_assert(dashed_ok and not fighter.is_attacking and not fighter.attack_hitbox.active, "DASH cleanly cancels attack & disables hitbox (dash=%s atk=%s act=%s mon=%s)" % [str(dashed_ok), str(fighter.is_attacking), str(fighter.attack_hitbox.active), str(fighter.attack_hitbox.monitoring)])

	# 6. Accessibility: Reduced Motion toggle disables camera shake while keeping hit vignette!
	_assert(hud.motion_button != null and hud.motion_button.text == "MTN: FULL", "Motion toggle button defaults to MTN: FULL")
	hud.motion_toggle_requested.emit()
	_assert(cam_rig.reduced_motion and hud.motion_button.text == "MTN: LOW", "Reduced motion toggle updates camera & label")
	cam_rig.trigger_shake(0.4, 0.3)
	cam_rig._apply_shake(0.016)
	_assert(is_zero_approx(cam_rig.camera.h_offset), "Reduced motion suppresses camera shake offset")

	# Mute-safe damage rim flash.
	hud.trigger_hit_flash(0.6)
	_assert(hud.hit_vignette != null and hud.hit_vignette.visible, "Incoming damage triggers mute-safe screen rim flash")

	print("\nRESULT: %d PASSED, %d FAILED" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
