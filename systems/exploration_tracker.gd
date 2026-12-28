class_name ExplorationTracker
extends Node
## Tracks discovered regions, Ancient Seals, Spirit Shards, chests, and safe respawn checkpoint.

signal stats_changed(areas: int, total_areas: int, seals: int, required_seals: int, shards: int, chests: int)
signal location_discovered(location_name: String)
signal notification_posted(message: String)
signal seal_count_changed(seals: int)

@export var total_areas: int = 5
@export var seals_required: int = 3

var discovered_areas: Dictionary = {}
var seals_collected: int = 0
var shards_collected: int = 0
var chests_opened: int = 0
var current_region: String = "ANCIENT FOREST"
var last_safe_spawn: Vector3 = Vector3(0.0, 0.8, 34.0)


func reset_tracker(initial_spawn: Vector3) -> void:
	discovered_areas.clear()
	seals_collected = 0
	shards_collected = 0
	chests_opened = 0
	current_region = "ANCIENT FOREST"
	last_safe_spawn = initial_spawn
	discovered_areas["ANCIENT FOREST"] = true
	_emit_stats()
	seal_count_changed.emit(seals_collected)


func update_player_position(pos: Vector3) -> void:
	var region: String = IslandTerrain.get_region_name_at(pos)
	if region == current_region:
		return
	current_region = region
	if region != "BOSS SANCTUM" and not discovered_areas.has(region):
		discovered_areas[region] = true
		location_discovered.emit(region)
		notify("DISCOVERED: %s" % region)
		# Save safe respawn near non-hazard landmarks.
		if region != "DEMON TERRITORY":
			last_safe_spawn = Vector3(pos.x, IslandTerrain.get_height_at(pos.x, pos.z) + 0.6, pos.z)
		_emit_stats()
	elif region == "BOSS SANCTUM" and not discovered_areas.has(region):
		discovered_areas[region] = true
		location_discovered.emit(region)
		notify("ENTERED: BOSS SANCTUM")


func add_seal(source_name: String) -> void:
	seals_collected = mini(seals_required, seals_collected + 1)
	seal_count_changed.emit(seals_collected)
	if seals_collected >= seals_required:
		notify("ALL 3 ANCIENT SEALS FOUND! HEAD TO THE TEMPLE")
	else:
		notify("ANCIENT SEAL %d/%d: %s" % [seals_collected, seals_required, source_name.to_upper()])
	_emit_stats()


func add_shard(source_name: String, show_toast: bool = true) -> void:
	shards_collected += 1
	if show_toast:
		notify("SPIRIT SHARD COLLECTED (%d)" % shards_collected)
	_emit_stats()


func mark_chest_opened(_chest_name: String) -> void:
	chests_opened += 1
	_emit_stats()


func notify(message: String) -> void:
	notification_posted.emit(message)


func _emit_stats() -> void:
	stats_changed.emit(
		mini(discovered_areas.size(), total_areas),
		total_areas,
		seals_collected,
		seals_required,
		shards_collected,
		chests_opened
	)
