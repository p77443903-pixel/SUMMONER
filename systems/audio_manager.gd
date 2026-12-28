class_name AudioManager
extends Node
## Lightweight pooled SFX player for Android with mute toggle support.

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
}

const POOL_SIZE := 8

var is_muted: bool = false
var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next_idx: int = 0


func _ready() -> void:
	for key: StringName in SFX_PATHS.keys():
		var path: String = SFX_PATHS[key] as String
		if ResourceLoader.exists(path):
			var stream := load(path) as AudioStream
			if stream != null:
				_streams[key] = stream

	for i: int in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.name = "SFXPlayer_%d" % i
		add_child(player)
		_pool.append(player)


func get_loaded_count() -> int:
	return _streams.size()


func play_sfx(sound_id: StringName, volume_db: float = -3.0, pitch_scale: float = 1.0) -> void:
	if is_muted or _pool.is_empty():
		return
	if not _streams.has(sound_id):
		return
	var player: AudioStreamPlayer = _pool[_next_idx]
	_next_idx = (_next_idx + 1) % _pool.size()
	player.stream = _streams[sound_id] as AudioStream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.play()


func toggle_mute() -> bool:
	is_muted = not is_muted
	mute_changed.emit(is_muted)
	return is_muted


func get_button_label() -> String:
	return "SFX: OFF" if is_muted else "SFX: ON"
