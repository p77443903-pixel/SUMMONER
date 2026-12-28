extends SceneTree
## Settings Persistence Verification Suite.
## Confirms GraphicsSettings preset, AudioManager mute/volumes, and the camera's Reduced
## Motion toggle are written to user://summoner_save.cfg and correctly restored on reload,
## without disturbing any existing default when the save file is absent.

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
	print("\n=== SUMMONER SETTINGS PERSISTENCE TESTS ===")

	# SceneTree scripts launched via `godot4 -s` are compiled before autoload names enter
	# global scope, so resolve the autoload node dynamically from `root` at runtime.
	var save_mgr: Node = root.get_node_or_null("SaveManager")
	_assert(save_mgr != null, "SaveManager autoload is registered and mounted at /root/SaveManager")
	if save_mgr == null:
		_finish()
		return

	var gfx := GraphicsSettings.new()

	# 1. Graphics preset round-trip.
	save_mgr.call("save_graphics_preset", gfx.preset_to_name(GraphicsSettings.Preset.HIGH))
	var restored_name: String = str(save_mgr.call("get_graphics_preset"))
	_assert(restored_name == "HIGH", "Graphics preset HIGH persists and reloads correctly (got %s)" % restored_name)
	_assert(gfx.preset_from_name(restored_name) == GraphicsSettings.Preset.HIGH, "preset_from_name() round-trips back to the HIGH enum value")

	save_mgr.call("save_graphics_preset", gfx.preset_to_name(GraphicsSettings.Preset.LOW))
	_assert(str(save_mgr.call("get_graphics_preset")) == "LOW", "Graphics preset overwrites cleanly to LOW")

	# 2. Audio mute + volumes round-trip.
	save_mgr.call("save_audio", true, 0.8, 0.65, 0.40)
	_assert(bool(save_mgr.call("get_audio_muted")) == true, "Audio muted=true persists")
	_assert(is_equal_approx(float(save_mgr.call("get_audio_master_volume")), 0.8), "Audio master_volume persists (0.8)")
	_assert(is_equal_approx(float(save_mgr.call("get_audio_sfx_volume")), 0.65), "Audio sfx_volume persists (0.65)")
	_assert(is_equal_approx(float(save_mgr.call("get_audio_ambient_volume")), 0.40), "Audio ambient_volume persists (0.40)")

	save_mgr.call("save_audio", false, 1.0, 0.9, 0.55)
	_assert(bool(save_mgr.call("get_audio_muted")) == false, "Audio muted=false overwrites cleanly")

	# 3. Reduced Motion round-trip.
	save_mgr.call("save_reduced_motion", true)
	_assert(bool(save_mgr.call("get_reduced_motion")) == true, "Reduced Motion=true persists")
	save_mgr.call("save_reduced_motion", false)
	_assert(bool(save_mgr.call("get_reduced_motion")) == false, "Reduced Motion=false overwrites cleanly")

	# 4. Full reload from disk (simulates relaunching the app) still returns the last-saved values.
	save_mgr.call("save_graphics_preset", "HIGH")
	save_mgr.call("save_audio", true, 0.7, 0.6, 0.5)
	save_mgr.call("save_reduced_motion", true)
	save_mgr.call("load_save")
	_assert(str(save_mgr.call("get_graphics_preset")) == "HIGH", "Preset survives an explicit reload from disk")
	_assert(bool(save_mgr.call("get_audio_muted")) == true, "Audio mute survives an explicit reload from disk")
	_assert(bool(save_mgr.call("get_reduced_motion")) == true, "Reduced Motion survives an explicit reload from disk")

	# 5. Main scene boot actually applies the restored values (not just SaveManager in isolation).
	var main_scene := load("res://scenes/main/main.tscn") as PackedScene
	var main := main_scene.instantiate()
	root.add_child(main)
	await _frames(4)

	var gfx_settings: GraphicsSettings = main.get("gfx_settings") as GraphicsSettings
	var audio: AudioManager = main.get("audio") as AudioManager
	var cam_rig: ThirdPersonCamera = main.get("camera_rig") as ThirdPersonCamera
	_assert(gfx_settings != null and gfx_settings.current_preset == GraphicsSettings.Preset.HIGH, "Main applies the persisted HIGH preset on boot")
	_assert(audio != null and audio.is_muted, "Main applies the persisted mute state on boot")
	_assert(audio != null and is_equal_approx(audio.master_volume, 0.7) and is_equal_approx(audio.sfx_volume, 0.6) and is_equal_approx(audio.ambient_volume, 0.5), "Main applies persisted audio volumes on boot")
	_assert(cam_rig != null and cam_rig.reduced_motion, "Main applies the persisted Reduced Motion toggle on boot")

	# 6. HUD syncs all restored labels on match start.
	main.call("enter_arena", "aurelius", "heaven_kingdom", false)
	await _frames(4)
	var hud: BattleHUD = main.get("hud") as BattleHUD
	_assert(hud != null and hud.gfx_button != null and hud.gfx_button.text == "GFX: HIGH", "HUD shows persisted GFX: HIGH label on match start")
	_assert(hud != null and hud.audio_button != null and hud.audio_button.text == "SFX: OFF", "HUD shows persisted SFX: OFF label on match start")
	_assert(hud != null and hud.motion_button != null and hud.motion_button.text == "MTN: LOW", "HUD shows persisted MTN: LOW label on match start")

	# Leave the save file in a clean, known default state for the next test run.
	save_mgr.call("save_graphics_preset", "MED")
	save_mgr.call("save_audio", false, 1.0, 0.9, 0.55)
	save_mgr.call("save_reduced_motion", false)

	_finish()


func _finish() -> void:
	print("\nRESULT: %d PASSED, %d FAILED" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
