extends SceneTree
## Automated test suite for SUMMONER Milestone 3: rigged Blender GLBs, animations, AudioManager, VFXManager, and HUD mute toggle.

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== SUMMONER Milestone 3 Automated Tests ===")
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(12)

	var player := main.get_node_or_null("Player") as PlayerController
	var spawner := main.get_node_or_null("EnemySpawner") as EnemySpawner
	var audio := main.get_node_or_null("AudioManager") as AudioManager
	var vfx := main.get_node_or_null("VFXManager") as VFXManager
	var world := main.get_node_or_null("IslandWorld") as IslandWorld
	var hud := main.get_node_or_null("HUD") as GameHUD

	_assert(player != null and spawner != null and audio != null and vfx != null and world != null and hud != null, "All Milestone 3 nodes instantiated")
	if player == null or spawner == null or audio == null or vfx == null or world == null or hud == null:
		_finish()
		return

	# 1. Verify Blender 4.0.2 rigged GLB AnimationPlayer & clips on Summoner.
	_assert(player.anim_player != null, "Player loaded Blender summoner.glb AnimationPlayer")
	if player.anim_player != null:
		for clip: String in ["Idle", "Walk", "Run", "Jump", "Attack"]:
			_assert(player.anim_player.has_animation(clip), "Summoner rig contains '%s' animation" % clip)

	# 2. Verify Blender 4.0.2 rigged GLB AnimationPlayer & clips on Sentinel.
	var enemy0: SentinelEnemy = spawner.enemies[0]
	_assert(enemy0 != null and enemy0.anim_player != null, "Sentinel loaded Blender sentinel.glb AnimationPlayer")
	if enemy0 != null and enemy0.anim_player != null:
		for clip: String in ["Idle", "Chase", "Telegraph", "Attack", "Stagger", "Death"]:
			_assert(enemy0.anim_player.has_animation(clip), "Sentinel rig contains '%s' animation" % clip)

	# 3. Verify toon_cel.gdshader materials applied to imported GLBs.
	_assert(player._toon_materials.size() >= 10, "Summoner GLB meshes converted to toon ShaderMaterials (%d)" % player._toon_materials.size())
	_assert(enemy0._toon_materials.size() >= 10, "Sentinel GLB meshes converted to toon ShaderMaterials (%d)" % enemy0._toon_materials.size())
	_assert(enemy0._core_material != null, "Sentinel Core glow material located for telegraph feedback")

	# 4. Verify AudioManager loaded all 9 procedural WAV SFX streams & mute toggle works.
	_assert(audio.get_loaded_count() == 9, "AudioManager loaded all 9 WAV SFX streams (got %d)" % audio.get_loaded_count())
	_assert(not audio.is_muted and hud.audio_button.text == "SFX: ON", "Audio starts unmuted with 'SFX: ON' HUD label")
	main.call("_toggle_audio")
	_assert(audio.is_muted and hud.audio_button.text == "SFX: OFF", "Audio mute toggle switches to 'SFX: OFF'")
	main.call("_toggle_audio")
	_assert(not audio.is_muted and hud.audio_button.text == "SFX: ON", "Audio mute toggle switches back to 'SFX: ON'")

	# 5. Verify ambient Demon Shrine embers & combat VFX sparks / damage popup.
	_assert(world.find_child("DemonShrineEmbers", true, false) != null, "Demon Shrine ambient CPUParticles3D embers exist")
	var bursts_before: int = vfx.get_spawned_burst_count()
	player.global_position = enemy0.global_position + Vector3(0.0, 0.25, 1.8)
	player.visual_root.rotation.y = PI
	await _wait(6)
	var e_hp_before: float = enemy0.health_component.current_health
	player.trigger_attack()
	_assert(player.anim_player != null and player.anim_player.current_animation == "Attack", "Player plays 'Attack' skeletal animation on swing")
	await _wait(30)
	_assert(enemy0.health_component.current_health < e_hp_before, "Rigged Summoner sword attack damages rigged Sentinel")
	_assert(vfx.get_spawned_burst_count() > bursts_before, "Hit impact spawns CPUParticles3D spark burst")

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
