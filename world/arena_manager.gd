class_name ArenaManager
extends Node3D
## Loads any of the 5 Dimensional Arenas, applies sky/fog/sun lighting, spawns 3 realm-themed enemy mobs,
## and reserves the Sprint 4 'hell_realm' sub-dimension hook.

signal arena_loaded(arena_id: String, arena_data: Dictionary)
signal all_mobs_defeated()

@export var mob_scene: PackedScene
@export var world_environment: WorldEnvironment
@export var sun_light: DirectionalLight3D

var current_arena_id: String = "heaven_kingdom"
var current_arena_data: Dictionary = {}
var active_mobs: Array[SentinelEnemy] = []

var _arena_geometry: Node3D
var _mobs_root: Node3D
var _custom_arenas: Dictionary = {}
var _victory_emitted: bool = false
var _lightning_timer: float = 7.5
var _lightning_flash: float = 0.0
var _base_sun_energy: float = 0.85


func _ready() -> void:
	_arena_geometry = Node3D.new()
	_arena_geometry.name = "ArenaGeometry"
	add_child(_arena_geometry)

	_mobs_root = Node3D.new()
	_mobs_root.name = "RealmMobs"
	add_child(_mobs_root)


func _process(delta: float) -> void:
	if current_arena_id != "dark_haunted_world" or sun_light == null:
		return
	if _lightning_flash > 0.0:
		_lightning_flash = maxf(0.0, _lightning_flash - delta)
		sun_light.light_energy = _base_sun_energy + (_lightning_flash / 0.14) * 1.35
		return
	_lightning_timer -= delta
	if _lightning_timer <= 0.0:
		_lightning_timer = randf_range(7.0, 12.0)
		_lightning_flash = 0.14


# Reserved hook for Sprint 4 (Hell Realm) & future custom arenas.
func register_custom_arena(arena_id: String, data: Dictionary) -> void:
	_custom_arenas[arena_id] = data


func is_arena_unlocked(arena_id: String) -> bool:
	return ArenaRegistry.ARENAS.has(arena_id) or _custom_arenas.has(arena_id)


func has_reserved_slot(arena_id: String) -> bool:
	return ArenaRegistry.has_reserved_slot(arena_id)


func get_player_spawn() -> Vector3:
	return current_arena_data.get("player_spawn", Vector3(0.0, 0.35, 19.5)) as Vector3


func load_arena(arena_id: String, target: Node3D, spawn_mobs: bool = true) -> void:
	if not is_arena_unlocked(arena_id):
		push_warning("Arena '%s' is reserved for a future sprint; falling back to heaven_kingdom." % arena_id)
		arena_id = "heaven_kingdom"

	current_arena_id = arena_id
	current_arena_data = _custom_arenas[arena_id] if _custom_arenas.has(arena_id) else ArenaRegistry.get_arena(arena_id)
	_victory_emitted = false

	_apply_atmosphere(current_arena_data)
	ArenaBuilder.build_arena(_arena_geometry, current_arena_data)
	_clear_mobs()
	if spawn_mobs:
		_spawn_realm_mobs(target)
	arena_loaded.emit(arena_id, current_arena_data)


func reset_mobs(target: Node3D) -> void:
	_victory_emitted = false
	var pts: Array = current_arena_data.get("spawn_points", [])
	for i: int in range(mini(active_mobs.size(), pts.size())):
		var m: SentinelEnemy = active_mobs[i]
		if is_instance_valid(m):
			m.set_target(target)
			m.reset_enemy(pts[i] as Vector3)


func get_living_mob_count() -> int:
	var count: int = 0
	for m: SentinelEnemy in active_mobs:
		if is_instance_valid(m) and m.current_state != SentinelEnemy.AIState.DEAD:
			count += 1
	return count


func get_nearest_living_mob(from_pos: Vector3) -> SentinelEnemy:
	var best: SentinelEnemy = null
	var best_d2: float = INF
	for m: SentinelEnemy in active_mobs:
		if not is_instance_valid(m) or m.current_state == SentinelEnemy.AIState.DEAD:
			continue
		var d2: float = m.global_position.distance_squared_to(from_pos)
		if d2 < best_d2:
			best_d2 = d2
			best = m
	return best


func _apply_atmosphere(d: Dictionary) -> void:
	if world_environment != null and world_environment.environment != null:
		var env: Environment = world_environment.environment
		if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
			var sky := env.sky.sky_material as ProceduralSkyMaterial
			sky.sky_top_color = d["sky_top"] as Color
			sky.sky_horizon_color = d["sky_horizon"] as Color
			sky.ground_bottom_color = d["ground_color"] as Color
			sky.ground_horizon_color = d["sky_horizon"] as Color
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = d["ambient_color"] as Color
		env.ambient_light_energy = float(d["ambient_energy"])
		env.fog_enabled = true
		env.fog_light_color = d["fog_color"] as Color
		env.fog_density = float(d["fog_density"])

	if sun_light != null:
		sun_light.light_color = d["sun_color"] as Color
		_base_sun_energy = float(d["sun_energy"])
		sun_light.light_energy = _base_sun_energy
		sun_light.rotation_degrees = Vector3(float(d.get("sun_rot_x", -30.0)), float(d.get("sun_rot_y", -32.0)), 0.0)


func _clear_mobs() -> void:
	for m: SentinelEnemy in active_mobs:
		if is_instance_valid(m):
			m.queue_free()
	active_mobs.clear()


func _spawn_realm_mobs(target: Node3D) -> void:
	if mob_scene == null:
		return
	var pts: Array = current_arena_data.get("spawn_points", [])
	for pt: Vector3 in pts:
		var mob := mob_scene.instantiate() as SentinelEnemy
		_mobs_root.add_child(mob)
		mob.set_target(target)
		mob.reset_enemy(pt)
		mob.apply_realm_theme(
			current_arena_data["mob_armor"] as Color,
			current_arena_data["mob_trim"] as Color,
			current_arena_data["mob_core"] as Color,
			current_arena_data["mob_name"] as String
		)
		mob.defeated.connect(_on_mob_defeated)
		active_mobs.append(mob)


func _on_mob_defeated() -> void:
	if _victory_emitted:
		return
	if get_living_mob_count() == 0:
		_victory_emitted = true
		all_mobs_defeated.emit()
