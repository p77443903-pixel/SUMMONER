extends SceneTree
## Module 01 Pass 2: GOD rig, sword chain, pistols, defence, Divine Covenant and isolation.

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

	main.lobby.select_arena("gold_arena")
	_check(main.lobby.selected_arena_id == "gold_arena", "Lobby can select the Gold Arena")

	main.enter_arena("aurelius", "gold_arena", false)
	await _wait(0.5)
	var f: Fighter = main.fighter
	var cov: DivineCovenant = main.covenant
	var targets: Array = main.arena_manager.training_targets
	_check(f.kit != null, "GOD gets the dual-mode kit")
	for key: String in ["sword", "sheath", "guns", "holsters", "cape_chains", "core", "muzzles"]:
		_check(f._rig.has(key), "GOD rig has " + key)
	_check(targets.size() == 3 and main.arena_manager.active_mobs.is_empty(), "Gold Arena has 3 training constructs and no legacy mobs")
	_check(cov.active and cov.allies.size() == 3, "Covenant links Captain + 3 AI allies")

	# Sword chain.
	var poses: Array = []
	for i: int in range(4):
		_check(f.trigger_attack(), "sword attack %d starts" % (i + 1))
		poses.append(f.kit.animator.current_action())
		await _wait(float(GodBalance.SWORD_STEPS[i]["duration"]) + 0.08)
	_check(poses == ["sword_1", "sword_2", "thrust", "finisher"], "combo order is %s" % str(poses))

	# Pistols.
	f.kit.toggle_weapon()
	_check(f.kit.pistols and (f._rig["guns"][0] as Node3D).visible, "SWAP draws the pistols")
	await _wait(0.5)
	var ammo: int = f.kit.ammo
	_check(f.trigger_attack() and f.kit.ammo < ammo, "pistol shot spends ammo")
	for i: int in range(20):
		if f.kit.reload_timer > 0.0:
			break
		await _wait(0.3)
		f.trigger_attack()
	_check(f.kit.reload_timer > 0.0, "empty magazine reloads")
	_check(not f.trigger_attack(), "cannot fire while reloading")
	await _wait(GodBalance.PISTOL_RELOAD_SEC + 0.2)
	_check(f.kit.ammo == GodBalance.PISTOL_MAGAZINE, "reload refills the magazine")
	f.kit.toggle_weapon()
	_check(not f.kit.pistols, "SWAP returns to the sword")

	# Defence.
	await _wait(0.5)
	f.kit.defend()
	_check(f.kit.guard_timer > 0.0, "DEFENCE raises the guard")

	# Covenant sharing.
	var hp: HealthComponent = f.health_component
	var ally: CovenantAlly = cov.allies[0]
	ally.health_component.current_health = 20.0
	var before: float = hp.current_health
	_check(cov.share_hp() and ally.health_component.current_health > 20.0 and hp.current_health < before, "Share HP moves HP from Captain to ally")
	await _wait(GodBalance.SHARE_COOLDOWN + 0.1)
	targets[0].hurtbox.receive_hit(100000.0, 1.0, f.global_position)
	await _wait(0.2)
	_check(cov.xp_pool > 0 and cov.share_xp() and cov.ally_xp > 0, "Defeat earns XP and Share XP distributes it")
	hp.current_health = 40.0
	_check(cov.send_resources() and hp.current_health > 40.0, "Squad sends supplies to the Captain")
	cov._set_energy(GodBalance.ENERGY_MAX)
	hp.current_health = 40.0
	_check(cov.pulse() and hp.current_health > 40.0 and cov.energy < GodBalance.ENERGY_MAX, "Divine pulse heals and costs energy")

	main.reset_match()
	await _wait(0.4)
	_check(cov.allies.size() == 3 and main.arena_manager.training_targets.size() == 3, "reset keeps 3 allies and 3 constructs")

	main.return_to_lobby()
	await _wait(0.3)
	_check(not cov.active and cov.allies.is_empty(), "lobby clears the Covenant")

	# Isolation.
	main.enter_arena("vesper", "gold_arena", false)
	await _wait(0.3)
	_check(main.fighter.kit == null and not cov.active, "other champions get no GOD kit or Covenant")
	main.enter_arena("aurelius", "heaven_kingdom", false)
	await _wait(0.3)
	_check(main.fighter.kit != null and not cov.active, "legacy arenas get no Covenant allies")
	_check(main.arena_manager.training_targets.is_empty(), "legacy arenas get no training constructs")

	print("RESULT: %d PASSED, %d FAILED" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
