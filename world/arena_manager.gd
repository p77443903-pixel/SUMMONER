class_name ArenaManager
extends Node3D
## Loads any of the 5 400m x 400m Dimensional Arenas, applies sky/fog/sun lighting,
## spawns distinct arena-specific enemy ecosystems + 1 Arena Boss, wires chests/traps/wildlife,
## and reserves the Sprint 4 'hell_realm' sub-dimension hook.

signal arena_loaded(arena_id: String, arena_data: Dictionary)
signal all_mobs_defeated()
signal boss_defeated(world_pos: Vector3)
signal chest_opened(chest: ArenaLootChest, loot_data: Dictionary, by_node: Node3D)
signal trap_triggered(trap_kind: String, world_pos: Vector3)
signal rival_defeated(rival_name: String, remaining: int, world_pos: Vector3)

@export var mob_scene: PackedScene
@export var rival_scene: PackedScene
@export var rivals_per_match: int = 2
@export var world_environment: WorldEnvironment
@export var sun_light: DirectionalLight3D
@export var lighting_rig: LightingRig

var current_arena_id: String = "heaven_kingdom"
var current_arena_data: Dictionary = {}
var active_mobs: Array[SentinelEnemy] = []
var active_rivals: Array[RivalChampion] = []
var active_chests: Array[ArenaLootChest] = []
var active_traps: Array[ArenaTrap] = []
var active_wildlife: Array[ArenaWildlife] = []

var _arena_geometry: Node3D
var _mobs_root: Node3D
var _rivals_root: Node3D
var _custom_arenas: Dictionary = {}
var _victory_emitted: bool = false
var _boss_reward_spawned: bool = false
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

	_rivals_root = Node3D.new()
	_rivals_root.name = "RivalChampions"
	add_child(_rivals_root)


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
	# MODULE 01 STEP 0: Gold Arena lives in its own isolated module (GoldArenaConfig), not in the
	# preserved 5-arena ArenaRegistry.
	return ArenaRegistry.ARENAS.has(arena_id) or _custom_arenas.has(arena_id) or GoldArenaConfig.is_gold_arena(arena_id)


func has_reserved_slot(arena_id: String) -> bool:
	return ArenaRegistry.has_reserved_slot(arena_id)


func get_player_spawn() -> Vector3:
	return current_arena_data.get("player_spawn", Vector3(0.0, 0.35, 38.0)) as Vector3


func get_arena_geometry() -> Node3D:
	return _arena_geometry


## Passive sparring constructs (Gold Arena has no enemy roster until PASS 4). Kept apart from
## active_mobs so they never count towards victory.
var training_targets: Array[SentinelEnemy] = []


func spawn_training_targets(target: Node3D, positions: Array[Vector3]) -> void:
	_clear_training_targets()
	if mob_scene == null:
		return
	for pos: Vector3 in positions:
		var mob := mob_scene.instantiate() as SentinelEnemy
		_mobs_root.add_child(mob)
		mob.move_speed = 0.0
		mob.aggro_range = 0.0
		mob.hearing_range = 0.0
		mob.mob_display_name = "TRAINING CONSTRUCT"
		mob.set_target(target)
		mob.reset_enemy(pos)
		training_targets.append(mob)


func _clear_training_targets() -> void:
	for m: SentinelEnemy in training_targets:
		if is_instance_valid(m):
			m.queue_free()
	training_targets.clear()


func set_mobs_frozen(frozen: bool) -> void:
	## Phase 1 Summoning Ritual: pause realm mob AI (SentinelEnemy._physics_process) for the
	## cinematic's duration so nothing can ambush the Champion mid-materialization.
	for m: SentinelEnemy in active_mobs:
		if is_instance_valid(m):
			m.set_physics_process(not frozen)
	for r: RivalChampion in active_rivals:
		if is_instance_valid(r):
			r.set_physics_process(not frozen)


func load_arena(arena_id: String, target: Node3D, spawn_mobs: bool = true) -> void:
	if not is_arena_unlocked(arena_id):
		push_warning("Arena '%s' is reserved for a future sprint; falling back to heaven_kingdom." % arena_id)
		arena_id = "heaven_kingdom"

	var is_gold: bool = GoldArenaConfig.is_gold_arena(arena_id)
	current_arena_id = arena_id
	if _custom_arenas.has(arena_id):
		current_arena_data = _custom_arenas[arena_id] as Dictionary
	elif is_gold:
		current_arena_data = GoldArenaConfig.get_arena_data()
	else:
		current_arena_data = ArenaRegistry.get_arena(arena_id)
	_victory_emitted = false
	_boss_reward_spawned = false

	_apply_atmosphere(current_arena_data)
	if is_gold:
		# MODULE 01: Gold Arena uses its own dedicated world builder — never the legacy
		# shared ArenaBuilder template used by the 5 preserved arenas.
		GoldArenaWorld.build(_arena_geometry, current_arena_data)
	else:
		if _arena_geometry.has_meta("gold_arena_world"):
			_arena_geometry.remove_meta("gold_arena_world")
			_arena_geometry.remove_meta("placeholder")
		ArenaBuilder.build_arena(_arena_geometry, current_arena_data)
	_wire_world_entities(target)
	_clear_mobs()
	_clear_rivals()
	if spawn_mobs:
		_spawn_realm_mobs(target)
		_spawn_rivals(target)
	arena_loaded.emit(arena_id, current_arena_data)


func reset_mobs(target: Node3D) -> void:
	_victory_emitted = false
	_boss_reward_spawned = false
	var pts: Array = current_arena_data.get("spawn_points", [])
	for i: int in range(mini(active_mobs.size(), pts.size())):
		var m: SentinelEnemy = active_mobs[i]
		if is_instance_valid(m):
			m.set_target(target)
			m.reset_enemy(pts[i] as Vector3)


func reset_rivals(target: Node3D) -> void:
	var pts: Array[Vector3] = _rival_spawn_positions()
	for i: int in range(active_rivals.size()):
		var r: RivalChampion = active_rivals[i]
		if not is_instance_valid(r):
			continue
		r.primary_target = target
		r.reset_rival(pts[i] if i < pts.size() else get_player_spawn())


func get_living_rival_count() -> int:
	var count: int = 0
	for r: RivalChampion in active_rivals:
		if is_instance_valid(r) and r.is_alive():
			count += 1
	return count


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


func get_boss_mob() -> SentinelEnemy:
	for m: SentinelEnemy in active_mobs:
		if is_instance_valid(m) and m.is_boss and m.current_state != SentinelEnemy.AIState.DEAD:
			return m
	return null


func get_chests() -> Array[ArenaLootChest]:
	var valid: Array[ArenaLootChest] = []
	for c: ArenaLootChest in active_chests:
		if is_instance_valid(c):
			valid.append(c)
	return valid


func get_nearest_unopened_chest(from_pos: Vector3, max_dist: float = 6.5) -> ArenaLootChest:
	var best: ArenaLootChest = null
	var best_d2: float = max_dist * max_dist
	for c: ArenaLootChest in active_chests:
		if not is_instance_valid(c) or c.is_opened:
			continue
		var d2: float = c.global_position.distance_squared_to(from_pos)
		if d2 <= best_d2:
			best_d2 = d2
			best = c
	return best


func get_detected_enemies(player_pos: Vector3, detect_range: float = 68.0) -> Array[Dictionary]:
	## Gameplay-fair radar detection: shows enemies inside LOS, close hearing proximity, alerted, or Boss.
	var list: Array[Dictionary] = []
	var r2: float = detect_range * detect_range
	for m: SentinelEnemy in active_mobs:
		if not is_instance_valid(m) or m.current_state == SentinelEnemy.AIState.DEAD:
			continue
		var d2: float = Vector2(m.global_position.x - player_pos.x, m.global_position.z - player_pos.z).length_squared()
		var alerted: bool = m.current_state in [SentinelEnemy.AIState.CHASE, SentinelEnemy.AIState.SEARCH, SentinelEnemy.AIState.TELEGRAPH, SentinelEnemy.AIState.ATTACK]
		if m.is_boss or alerted or d2 <= 256.0 or (d2 <= r2 and m.has_line_of_sight):
			list.append({
				"pos": Vector2(m.global_position.x, m.global_position.z),
				"is_boss": m.is_boss,
				"tier": m.tier_name,
				"name": m.mob_display_name,
				"dist": sqrt(d2),
			})
	for r: RivalChampion in active_rivals:
		if not is_instance_valid(r) or not r.is_alive():
			continue
		var rd2: float = Vector2(r.global_position.x - player_pos.x, r.global_position.z - player_pos.z).length_squared()
		if rd2 <= r2:
			list.append({
				"pos": Vector2(r.global_position.x, r.global_position.z),
				"is_boss": false,
				"is_rival": true,
				"tier": "RIVAL",
				"name": r.rival_display_name,
				"dist": sqrt(rd2),
			})
	return list


func _wire_world_entities(target: Node3D) -> void:
	active_chests.clear()
	active_traps.clear()
	active_wildlife.clear()
	if _arena_geometry == null:
		return
	for node: Node in _arena_geometry.get_children():
		if node is ArenaLootChest:
			var chest := node as ArenaLootChest
			chest.opened.connect(func(c: ArenaLootChest, loot: Dictionary, by: Node3D) -> void: chest_opened.emit(c, loot, by))
			active_chests.append(chest)
		elif node is ArenaTrap:
			var trap := node as ArenaTrap
			trap.trap_triggered.connect(func(kind: String, pos: Vector3) -> void: trap_triggered.emit(kind, pos))
			active_traps.append(trap)
		elif node is ArenaWildlife:
			var w := node as ArenaWildlife
			w.flee_target = target
			active_wildlife.append(w)


func _apply_atmosphere(d: Dictionary) -> void:
	# MODULE 01 PASS 1: route lighting/sky/fog/bloom through the Three-Point + IBL LightingRig.
	if lighting_rig != null:
		lighting_rig.apply_biome(d)
		_base_sun_energy = float(d.get("sun_energy", 0.80))
		return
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
		# Phase 1 Realism Polish: per-realm Glow/Bloom intensity (base WorldEnvironment already
		# runs ACES tonemapping + Glow; only the strength shifts per-realm atmosphere).
		env.glow_enabled = true
		env.glow_intensity = float(d.get("glow_intensity", 0.55))
		env.tonemap_exposure = float(d.get("exposure", 0.98))

	if sun_light != null:
		sun_light.light_color = d["sun_color"] as Color
		_base_sun_energy = float(d["sun_energy"])
		sun_light.light_energy = _base_sun_energy
		sun_light.rotation_degrees = Vector3(float(d.get("sun_rot_x", -30.0)), float(d.get("sun_rot_y", -32.0)), 0.0)


func _clear_mobs() -> void:
	_clear_training_targets()
	for m: SentinelEnemy in active_mobs:
		if is_instance_valid(m):
			m.queue_free()
	active_mobs.clear()


func _spawn_realm_mobs(target: Node3D) -> void:
	if mob_scene == null:
		return
	if GoldArenaConfig.is_gold_arena(current_arena_id):
		# Gold Arena has its own region-based enemy/boss roster (PASS 4); never borrow the
		# legacy EnemyRegistry fallback roster.
		return
	var pts: Array = current_arena_data.get("spawn_points", [])
	var roster: Array = EnemyRegistry.get_roster(current_arena_id)
	var non_boss: Array[Dictionary] = []
	var boss_spec: Dictionary = {}
	for spec_var: Variant in roster:
		var spec := spec_var as Dictionary
		if (spec.get("tier", "NORMAL") as String) == "BOSS":
			boss_spec = spec
		else:
			non_boss.append(spec)

	for i: int in range(pts.size()):
		var pt: Vector3 = pts[i] as Vector3
		var is_last_boss: bool = (i == pts.size() - 1) and not boss_spec.is_empty()
		var spec_to_use: Dictionary = boss_spec if is_last_boss else non_boss[i % maxi(1, non_boss.size())]

		var mob := mob_scene.instantiate() as SentinelEnemy
		_mobs_root.add_child(mob)
		mob.set_target(target)
		mob.reset_enemy(pt)
		mob.apply_realm_archetype(spec_to_use)
		if is_last_boss:
			var boss_ref: WeakRef = weakref(mob)
			mob.defeated.connect(func() -> void: _on_boss_defeated(boss_ref))
		mob.defeated.connect(_on_mob_defeated)
		active_mobs.append(mob)


func _on_boss_defeated(boss_ref: WeakRef) -> void:
	if _boss_reward_spawned:
		return
	_boss_reward_spawned = true
	var obj: Object = boss_ref.get_ref()
	var spawn_pos: Vector3 = (obj as Node3D).global_position if obj != null else Vector3(0.0, 2.8, 0.0)
	var reward := ArenaBuilder.spawn_loot_chest(_arena_geometry, spawn_pos + Vector3(0.0, 0.2, 0.0), Color(1.0, 0.24, 0.28), "boss_reward", 99)
	reward.opened.connect(func(c: ArenaLootChest, loot: Dictionary, by: Node3D) -> void: chest_opened.emit(c, loot, by))
	active_chests.append(reward)
	boss_defeated.emit(spawn_pos)


func _on_mob_defeated() -> void:
	_check_all_defeated()


func _clear_rivals() -> void:
	for r: RivalChampion in active_rivals:
		if is_instance_valid(r):
			r.queue_free()
	active_rivals.clear()


func _rival_spawn_positions() -> Array[Vector3]:
	var base: Vector3 = get_player_spawn()
	var out: Array[Vector3] = []
	var offsets: Array[Vector3] = [Vector3(-10.5, 0.0, -11.5), Vector3(10.5, 0.0, -13.5), Vector3(0.0, 0.0, -15.0)]
	for i: int in range(maxi(1, rivals_per_match)):
		var off: Vector3 = offsets[i % offsets.size()] if i < offsets.size() else Vector3(6.0 * ((i % 2) * 2 - 1), 0.0, -12.0 - float(i / 2) * 5.0)
		out.append(base + off)
	return out


func _pick_rival_champion_ids(player_champ_id: String, count: int) -> Array[String]:
	var candidates: Array[String] = []
	for cid: String in ChampionRegistry.ORDER:
		if cid != player_champ_id:
			candidates.append(cid)
	var picked: Array[String] = []
	if candidates.is_empty():
		return picked
	var start: int = posmod(hash(current_arena_id), candidates.size())
	for i: int in range(mini(count, candidates.size())):
		picked.append(candidates[(start + i) % candidates.size()])
	return picked


func spawn_rival_for_test(champ_id: String, display_name: String, target: Node3D, spawn_pos: Vector3) -> RivalChampion:
	## Test/utility hook: spawn a single configured rival directly under RivalChampions.
	if rival_scene == null:
		return null
	var rival := rival_scene.instantiate() as RivalChampion
	_rivals_root.add_child(rival)
	rival.configure_rival(champ_id, display_name, target, self)
	rival.reset_rival(spawn_pos)
	rival.defeated.connect(func() -> void: _on_rival_defeated(rival))
	active_rivals.append(rival)
	return rival


func _spawn_rivals(target: Node3D) -> void:
	if rival_scene == null or rivals_per_match <= 0:
		return
	if not bool(current_arena_data.get("rivals_enabled", true)):
		return
	var player_champ: String = "aurelius"
	if target is Fighter:
		player_champ = (target as Fighter).champion_id
	var ids: Array[String] = _pick_rival_champion_ids(player_champ, rivals_per_match)
	var pts: Array[Vector3] = _rival_spawn_positions()
	for i: int in range(ids.size()):
		var cid: String = ids[i]
		var data: Dictionary = ChampionRegistry.get_champion(cid)
		var display_name: String = str(data.get("name", cid.capitalize()))
		var pos: Vector3 = pts[i] if i < pts.size() else get_player_spawn()
		spawn_rival_for_test(cid, display_name, target, pos)


func _on_rival_defeated(rival: RivalChampion) -> void:
	if _victory_emitted:
		return
	var rname: String = rival.rival_display_name if is_instance_valid(rival) else "RIVAL"
	var pos: Vector3 = rival.global_position if is_instance_valid(rival) else Vector3.ZERO
	var remaining: int = get_living_rival_count()
	rival_defeated.emit(rname, remaining, pos)
	_check_all_defeated()


func _check_all_defeated() -> void:
	if _victory_emitted:
		return
	if get_living_mob_count() == 0 and get_living_rival_count() == 0:
		_victory_emitted = true
		all_mobs_defeated.emit()
