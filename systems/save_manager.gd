extends Node
## Persistent settings (and, later, progression/wallet) store for SUMMONER: Worlds Collide.
## Autoload singleton (see project.godot [autoload]) so it is ready before Main._ready() runs
## and reachable from anywhere as `SaveManager` without an @onready reference.
##
## Phase: Settings Persistence. Saves GFX preset, audio mute/volumes, and the Reduced Motion
## accessibility toggle to `user://summoner_save.cfg` via ConfigFile, and restores them on boot.
## Deliberately minimal and additive: no existing system's default behavior changes if the save
## file is missing or partially unreadable -- every read falls back to today's hardcoded defaults.

const SAVE_PATH: String = "user://summoner_save.cfg"

const SECTION_GRAPHICS: String = "graphics"
const SECTION_AUDIO: String = "audio"
const SECTION_ACCESSIBILITY: String = "accessibility"

var _cfg: ConfigFile = ConfigFile.new()
var _loaded: bool = false


func _ready() -> void:
	load_save()


## Reloads the on-disk save into memory. Safe to call multiple times; a missing or corrupt
## file simply leaves every getter returning its documented default.
func load_save() -> void:
	_cfg = ConfigFile.new()
	var err: Error = _cfg.load(SAVE_PATH)
	_loaded = (err == OK)
	if err != OK and err != ERR_FILE_NOT_FOUND:
		push_warning("SaveManager: could not read %s (error %d); using defaults." % [SAVE_PATH, err])


func _write() -> void:
	var err: Error = _cfg.save(SAVE_PATH)
	if err != OK:
		push_warning("SaveManager: could not write %s (error %d)." % [SAVE_PATH, err])


# ---------------------------------------------------------------------------
# Graphics preset (GraphicsSettings.Preset, saved as its String name so a future
# reordering of the enum can't silently load the wrong preset).
# ---------------------------------------------------------------------------

func save_graphics_preset(preset_name: String) -> void:
	_cfg.set_value(SECTION_GRAPHICS, "preset", preset_name)
	_write()


func get_graphics_preset(default_name: String = "MED") -> String:
	var value: Variant = _cfg.get_value(SECTION_GRAPHICS, "preset", default_name)
	return value if value is String else default_name


# ---------------------------------------------------------------------------
# Audio: mute + the three mix volumes AudioManager already exposes.
# ---------------------------------------------------------------------------

func save_audio(muted: bool, master_volume: float, sfx_volume: float, ambient_volume: float) -> void:
	_cfg.set_value(SECTION_AUDIO, "muted", muted)
	_cfg.set_value(SECTION_AUDIO, "master_volume", master_volume)
	_cfg.set_value(SECTION_AUDIO, "sfx_volume", sfx_volume)
	_cfg.set_value(SECTION_AUDIO, "ambient_volume", ambient_volume)
	_write()


func get_audio_muted(default_muted: bool = false) -> bool:
	var value: Variant = _cfg.get_value(SECTION_AUDIO, "muted", default_muted)
	return value if value is bool else default_muted


func get_audio_master_volume(default_value: float = 1.0) -> float:
	var value: Variant = _cfg.get_value(SECTION_AUDIO, "master_volume", default_value)
	return float(value) if (value is float or value is int) else default_value


func get_audio_sfx_volume(default_value: float = 0.9) -> float:
	var value: Variant = _cfg.get_value(SECTION_AUDIO, "sfx_volume", default_value)
	return float(value) if (value is float or value is int) else default_value


func get_audio_ambient_volume(default_value: float = 0.55) -> float:
	var value: Variant = _cfg.get_value(SECTION_AUDIO, "ambient_volume", default_value)
	return float(value) if (value is float or value is int) else default_value


# ---------------------------------------------------------------------------
# Accessibility: Reduced Motion (camera shake suppression) toggle.
# ---------------------------------------------------------------------------

func save_reduced_motion(enabled: bool) -> void:
	_cfg.set_value(SECTION_ACCESSIBILITY, "reduced_motion", enabled)
	_write()


func get_reduced_motion(default_enabled: bool = false) -> bool:
	var value: Variant = _cfg.get_value(SECTION_ACCESSIBILITY, "reduced_motion", default_enabled)
	return value if value is bool else default_enabled
