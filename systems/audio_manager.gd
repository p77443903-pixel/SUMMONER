class_name AudioManager
extends Node
## Lightweight pooled SFX & looping realm ambience manager for Android.
## Supports master/ambient/SFX volumes, anti-spam cooldowns, and mute toggle.

signal mute_changed(muted: bool)

const SFX_PATHS: Dictionary = {
	&"sword_swing": "res://assets/audio/sword_swing.wav",
	&"hit_impact": "res://assets/audio/hit_impact.wav",
	&"jump": "res://assets/audio/jump.wav",
	&"pickup_orb": "res://assets/audio/pickup_orb.wav",
	&"seal_collect": "res://assets/audio/seal_collect.wav",
	&"chest_open": "res://assets/audio/chest_open.wav",
	&"discovery_chime": "res://assets/audio/discovery_chime.wav",
	&"gate_unseal": "res://assets/audio/gate_unseal.wav",
	&"enemy_telegraph": "res://assets/audio/enemy_telegraph.wav",
	&"ability_slam": "res://assets/audio/ability_slam.wav",
	&"ability_shield": "res://assets/audio/ability_shield.wav",
	&"ability_beam": "res://assets/audio/ability_beam.wav",
	&"ability_pulse": "res://assets/audio/ability_pulse.wav",
	&"ability_explosion": "res://assets/audio/ability_explosion.wav",
	&"ability_dash_slash": "res://assets/audio/ability_dash_slash.wav",
	&"ability_parry": "res://assets/audio/ability_parry.wav",
	&"weapon_pickup": "res://assets/audio/weapon_pickup.wav",
	&"trap_trigger": "res://assets/audio/trap_trigger.wav",
	&"boss_spawn": "res://assets/audio/boss_spawn.wav",
	&"ui_click": "res://assets/audio/ui_click.wav",
	&"zone_warning": "res://assets/audio/zone_warning.wav",
	&"low_hp": "res://assets/audio/low_hp.wav",
	&"footstep": "res://assets/audio/footstep.wav",
	&"sapphire_shot": "res://assets/audio/sapphire_shot.wav",
	&"impact_sword": "res://assets/audio/impact_sword.wav",
	&"impact_scythe": "res://assets/audio/impact_scythe.wav",
	&"swing_sword": "res://assets/audio/swing_sword.wav",
	&"swing_scythe": "res://assets/audio/swing_scythe.wav",
	&"boss_windup": "res://assets/audio/boss_windup.wav",
	&"boss_roar": "res://assets/audio/boss_roar.wav",
	&"boss_death": "res://assets/audio/boss_death.wav",
	&"summon_rumble": "res://assets/audio/summon_rumble.wav",
}

const AMBIENCE_PATHS: Dictionary = {
	"heaven_kingdom": "res://assets/audio/amb_heaven.wav",
	"dark_haunted_world": "res://assets/audio/amb_haunted.wav",
	"shadow_guild": "res://assets/audio/amb_shadow.wav",
	"military_forest": "res://assets/audio/amb_military.wav",
	"ancient_temple": "res://assets/audio/amb_temple.wav",
}

const POOL_SIZE := 10
const MIN_SFX_INTERVAL_MS := 50

var is_muted: bool = false
var master_volume: float = 1.0
var sfx_volume: float = 0.9
var ambient_volume: float = 0.55
var music_volume: float = 0.55
var current_ambience_arena: String = ""

var _streams: Dictionary = {}
var _ambience_streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _ambience_player: AudioStreamPlayer
var _next_idx: int = 0
var _last_play_ms: Dictionary = {}


func _ready() -> void:
	for key: StringName in SFX_PATHS.keys():
		var path: String = SFX_PATHS[key] as String
		# Audio slot: a recorded file in assets/audio/custom/ overrides the synthesised one.
		for ext: String in ["ogg", "wav"]:
			var custom: String = "res://assets/audio/custom/%s.%s" % [key, ext]
			if ResourceLoader.exists(custom):
				path = custom
		if ResourceLoader.exists(path):
			var stream := load(path) as AudioStream
			if stream != null:
				_streams[key] = stream

	for aid: String in AMBIENCE_PATHS.keys():
		var apath: String = AMBIENCE_PATHS[aid] as String
		if ResourceLoader.exists(apath):
			var astream := load(apath) as AudioStream
			if astream != null:
				if astream is AudioStreamWAV:
					(astream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
				_ambience_streams[aid] = astream

	for i: int in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.name = "SFXPlayer_%d" % i
		add_child(player)
		_pool.append(player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "RealmAmbiencePlayer"
	add_child(_ambience_player)


func get_loaded_count() -> int:
	return _streams.size()


func get_loaded_ambience_count() -> int:
	return _ambience_streams.size()


func play_sfx(sound_id: StringName, volume_db: float = -3.0, pitch_scale: float = 1.0) -> void:
	if is_muted or _pool.is_empty() or not _streams.has(sound_id):
		return
	var now: int = Time.get_ticks_msec()
	if _last_play_ms.has(sound_id) and (now - int(_last_play_ms[sound_id])) < MIN_SFX_INTERVAL_MS:
		return
	_last_play_ms[sound_id] = now

	var player: AudioStreamPlayer = _pool[_next_idx]
	_next_idx = (_next_idx + 1) % _pool.size()
	player.stream = _streams[sound_id] as AudioStream
	var gain_db: float = linear_to_db(maxf(0.001, master_volume * sfx_volume))
	player.volume_db = volume_db + gain_db
	player.pitch_scale = pitch_scale
	player.play()


func play_ambience(arena_id: String) -> void:
	current_ambience_arena = arena_id
	if _ambience_player == null or not _ambience_streams.has(arena_id):
		return
	_ambience_player.stream = _ambience_streams[arena_id] as AudioStream
	_update_ambience_volume()
	if not is_muted:
		_ambience_player.play()


func stop_ambience() -> void:
	if _ambience_player != null:
		_ambience_player.stop()


func set_volumes(master: float, sfx: float, ambient: float, music: float = 0.55) -> void:
	master_volume = clampf(master, 0.0, 1.0)
	sfx_volume = clampf(sfx, 0.0, 1.0)
	ambient_volume = clampf(ambient, 0.0, 1.0)
	music_volume = clampf(music, 0.0, 1.0)
	_update_ambience_volume()


func _update_ambience_volume() -> void:
	if _ambience_player == null:
		return
	_ambience_player.volume_db = -14.0 + linear_to_db(maxf(0.001, master_volume * ambient_volume))


func toggle_mute() -> bool:
	is_muted = not is_muted
	if _ambience_player != null:
		if is_muted:
			_ambience_player.stop()
		elif not current_ambience_arena.is_empty():
			play_ambience(current_ambience_arena)
	mute_changed.emit(is_muted)
	return is_muted


func get_button_label() -> String:
	return "SFX: OFF" if is_muted else "SFX: ON"
