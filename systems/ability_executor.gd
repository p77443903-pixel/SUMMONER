class_name AbilityExecutor
extends Node3D
## Modular Sprint 2 ability engine handling all 5 Champions' 15 active skills (S1, S2, ULT),
## live cooldowns, lightweight GL-Compatibility 3D VFX, persistent zones/traps/decoys, and SFX.

signal cooldown_updated(slot: String, remaining: float, total: float)
signal ability_cast(slot: String, ability_id: String, ability_name: String)

var fighter: Fighter
var arena_manager: ArenaManager
var camera_rig: ThirdPersonCamera
var vfx: VFXManager
var audio: AudioManager

var _cooldowns: Dictionary = {"s1": 0.0, "s2": 0.0, "ult": 0.0}
var _max_cooldowns: Dictionary = {"s1": 6.0, "s2": 8.0, "ult": 18.0}
var _active_nodes_root: Node3D
var _active_timers: Array[Dictionary] = []
var _attached_shield: MeshInstance3D = null
var _attached_parry: MeshInstance3D = null
var _attached_supply_aura: MeshInstance3D = null


func _ready() -> void:
	_active_nodes_root = Node3D.new()
	_active_nodes_root.name = "AbilityFXRoot"
	add_child(_active_nodes_root)


func bind_fighter(f: Fighter) -> void:
	if fighter != null and fighter.counter_triggered.is_connected(_on_renji_counter):
		fighter.counter_triggered.disconnect(_on_renji_counter)
	fighter = f
	if fighter != null:
		fighter.counter_triggered.connect(_on_renji_counter)
		configure_for_champion(fighter.champion_id)


func configure_for_champion(champ_id: String) -> void:
	clear_all()
	var abilities: Dictionary = ChampionRegistry.get_abilities(champ_id)
	for slot: String in ["s1", "s2", "ult"]:
		var info: Dictionary = abilities.get(slot, {}) as Dictionary
		_max_cooldowns[slot] = maxf(0.1, float(info.get("cooldown", 6.0)))
		_cooldowns[slot] = 0.0
		cooldown_updated.emit(slot, 0.0, float(_max_cooldowns[slot]))


func reset_cooldowns() -> void:
	for slot: String in ["s1", "s2", "ult"]:
		_cooldowns[slot] = 0.0
		cooldown_updated.emit(slot, 0.0, float(_max_cooldowns[slot]))


func clear_all() -> void:
	reset_cooldowns()
	_active_timers.clear()
	if _active_nodes_root != null:
		for child: Node in _active_nodes_root.get_children():
			child.queue_free()
	if _attached_shield != null and is_instance_valid(_attached_shield):
		_attached_shield.queue_free()
	_attached_shield = null
	if _attached_parry != null and is_instance_valid(_attached_parry):
		_attached_parry.queue_free()
	_attached_parry = null
	if _attached_supply_aura != null and is_instance_valid(_attached_supply_aura):
		_attached_supply_aura.queue_free()
	_attached_supply_aura = null


func get_cooldown_remaining(slot: String) -> float:
	return float(_cooldowns.get(slot, 0.0))


func get_active_fx_count() -> int:
	return _active_nodes_root.get_child_count() if _active_nodes_root != null else 0


func trigger_ability(slot: String) -> bool:
	if fighter == null or fighter.health_component == null or fighter.health_component.is_dead:
		return false
	if not _cooldowns.has(slot):
		return false
	if float(_cooldowns[slot]) > 0.0:
		return false

	var info: Dictionary = ChampionRegistry.get_ability(fighter.champion_id, slot)
	if info.is_empty():
		return false
	var ability_id: String = info.get("id", "") as String
	var cd: float = maxf(0.1, float(info.get("cooldown", 6.0)))
	_max_cooldowns[slot] = cd
	_cooldowns[slot] = cd

	_execute_ability(ability_id)
	cooldown_updated.emit(slot, cd, cd)
	ability_cast.emit(slot, ability_id, info.get("name", ability_id) as String)
	return true


func _process(delta: float) -> void:
	for slot: String in ["s1", "s2", "ult"]:
		var rem: float = float(_cooldowns[slot])
		if rem > 0.0:
			rem = maxf(0.0, rem - delta)
			_cooldowns[slot] = rem
			cooldown_updated.emit(slot, rem, float(_max_cooldowns[slot]))

	# Sync attached status auras on fighter.
	if fighter != null:
		if _attached_shield != null and is_instance_valid(_attached_shield):
			if fighter.shield_timer <= 0.0:
				_attached_shield.queue_free()
				_attached_shield = null
			else:
				_attached_shield.rotation.y += delta * 1.4
		if _attached_parry != null and is_instance_valid(_attached_parry):
			if fighter.counterstance_timer <= 0.0:
				_attached_parry.queue_free()
				_attached_parry = null
			else:
				_attached_parry.rotation.y -= delta * 3.0
		if _attached_supply_aura != null and is_instance_valid(_attached_supply_aura):
			if fighter.fire_rate_buff_timer <= 0.0:
				_attached_supply_aura.queue_free()
				_attached_supply_aura = null
			else:
				_attached_supply_aura.rotation.y += delta * 2.2

	# Tick scheduled ability logic (DoT zones, traps, grenades, artillery, blitz, vortex).
	var keep: Array[Dictionary] = []
	for entry: Dictionary in _active_timers:
		var fn: Callable = entry["fn"] as Callable
		if not fn.is_valid():
			continue
		var done: bool = bool(fn.call(delta, entry))
		if not done:
			keep.append(entry)
	_active_timers = keep


func _execute_ability(ability_id: String) -> void:
	match ability_id:
		# AURELIUS (GOD)
		"heavenly_smite":
			_aurelius_s1_smite()
		"guardian_bulwark":
			_aurelius_s2_bulwark()
		"wrath_of_heavens":
			_aurelius_ult_wrath()
		# VESPER (GHOST)
		"curse_tether":
			_vesper_s1_curse_tether()
		"haunting_illusion":
			_vesper_s2_illusion()
		"nether_realm_domain":
			_vesper_ult_nether_domain()
		# KUROGANE (ASSASSIN)
		"smoke_bomb":
			_kurogane_s1_smoke_bomb()
		"trap_wire":
			_kurogane_s2_trap_wire()
		"executioners_blitz":
			_kurogane_ult_blitz()
		# VANCE (SOLDIER)
		"frag_grenade":
			_vance_s1_frag_grenade()
		"resupply_box":
			_vance_s2_resupply_box()
		"artillery_strike":
			_vance_ult_artillery()
		# RENJI (MARTIAL ARTIST)
		"palm_blast":
			_renji_s1_palm_blast()
		"counterstance":
			_renji_s2_counterstance()
		"dragon_ascension":
			_renji_ult_dragon_ascension()


# =========================================================================
# HELPERS
# =========================================================================

func _dmg(base: float) -> float:
	var mult: float = fighter.affinity_damage_multiplier if fighter != null else 1.0
	return base * mult


func _living_mobs() -> Array[SentinelEnemy]:
	var out: Array[SentinelEnemy] = []
	if arena_manager == null:
		return out
	for m: SentinelEnemy in arena_manager.active_mobs:
		if is_instance_valid(m) and m.current_state != SentinelEnemy.AIState.DEAD:
			out.append(m)
	return out


func _hit_mob(mob: SentinelEnemy, dmg: float, knockback: float, src: Vector3) -> bool:
	if mob == null or not is_instance_valid(mob) or mob.hurtbox == null:
		return false
	return mob.hurtbox.receive_hit(dmg, knockback, src)


func _play_sfx(sound_id: StringName, db: float = -2.0, pitch: float = 1.0) -> void:
	if audio != null:
		audio.play_sfx(sound_id, db, pitch)


func _shake(intensity: float, duration: float) -> void:
	if camera_rig != null:
		camera_rig.trigger_shake(intensity, duration)


func _free_weak(wref: WeakRef) -> void:
	if wref == null:
		return
	var obj: Object = wref.get_ref()
	if obj != null and obj is Node:
		(obj as Node).queue_free()


func _unshaded_mat(col: Color, alpha: float = 1.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(col.r, col.g, col.b, alpha)
	if alpha < 0.99:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat


func _spawn_expanding_ring(pos: Vector3, max_radius: float, col: Color, dur: float = 0.48, height: float = 0.14) -> void:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.78
	tm.outer_radius = 1.0
	tm.rings = 28
	tm.ring_segments = 6
	ring.mesh = tm
	ring.material_override = _unshaded_mat(col, 0.88)
	_active_nodes_root.add_child(ring)
	ring.global_position = Vector3(pos.x, pos.y + 0.14, pos.z)
	ring.scale = Vector3(0.4, height, 0.4)

	var r_ref: WeakRef = weakref(ring)
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(max_radius, height * 0.4, max_radius), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var mat := ring.material_override as StandardMaterial3D
	tw.tween_property(mat, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(func() -> void: _free_weak(r_ref))


func _spawn_pillar_flash(pos: Vector3, radius: float, height: float, col: Color, dur: float = 0.65) -> void:
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius * 0.75
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 16
	beam.mesh = cm
	beam.material_override = _unshaded_mat(col, 0.82)
	_active_nodes_root.add_child(beam)
	beam.global_position = Vector3(pos.x, pos.y + height * 0.5, pos.z)

	var b_ref: WeakRef = weakref(beam)
	var tw := beam.create_tween()
	tw.set_parallel(true)
	tw.tween_property(beam, "scale", Vector3(0.25, 1.0, 0.25), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var mat := beam.material_override as StandardMaterial3D
	tw.tween_property(mat, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(func() -> void: _free_weak(b_ref))


func _spawn_burst(pos: Vector3, col: Color, count: int = 16, speed: float = 5.5) -> void:
	if vfx != null:
		vfx.spawn_hit_sparks(pos, col)
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.94
	p.amount = count
	p.lifetime = 0.45
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.spread = 180.0
	p.gravity = Vector3(0.0, -9.0, 0.0)
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * 0.22
	bm.material = _unshaded_mat(col, 1.0)
	p.mesh = bm
	_active_nodes_root.add_child(p)
	p.global_position = pos
	p.emitting = true
	var p_ref: WeakRef = weakref(p)
	var tw := p.create_tween()
	tw.tween_interval(0.8)
	tw.tween_callback(func() -> void: _free_weak(p_ref))


func _forward_dir() -> Vector3:
	if fighter != null and fighter.visual_root != null:
		var d: Vector3 = fighter.visual_root.global_transform.basis * Vector3.BACK
		d.y = 0.0
		if d.length_squared() > 0.001:
			return d.normalized()
	return Vector3.FORWARD


# =========================================================================
# 1. AURELIUS (GOD)
# =========================================================================

func _aurelius_s1_smite() -> void:
	var origin: Vector3 = fighter.global_position
	var radius: float = 5.6
	_play_sfx(&"ability_slam", -1.5, 1.0)
	_shake(0.24, 0.26)
	_spawn_expanding_ring(origin, radius, Color(1.0, 0.84, 0.22), 0.50, 0.28)
	_spawn_expanding_ring(origin, radius * 0.65, Color(1.0, 0.98, 0.72), 0.36, 0.40)
	_spawn_burst(origin + Vector3(0.0, 0.5, 0.0), Color(1.0, 0.84, 0.24), 20, 6.2)

	for mob: SentinelEnemy in _living_mobs():
		var flat_d: float = Vector2(mob.global_position.x - origin.x, mob.global_position.z - origin.z).length()
		if flat_d <= radius:
			_hit_mob(mob, _dmg(42.0), 8.5, origin)
			mob.apply_stun(1.5)


func _aurelius_s2_bulwark() -> void:
	fighter.apply_shield(3.0)
	if fighter.health_component != null:
		fighter.health_component.heal(15.0)
	if vfx != null:
		vfx.spawn_heal_burst(fighter.global_position + Vector3(0.0, 1.0, 0.0))
	_play_sfx(&"ability_shield", -2.0, 1.0)

	if _attached_shield != null and is_instance_valid(_attached_shield):
		_attached_shield.queue_free()
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.65
	sm.height = 3.1
	sm.radial_segments = 16
	sm.rings = 10
	dome.mesh = sm
	dome.material_override = _unshaded_mat(Color(1.0, 0.86, 0.26), 0.30)
	dome.position = Vector3(0.0, 1.05, 0.0)
	fighter.add_child(dome)
	_attached_shield = dome


func _aurelius_ult_wrath() -> void:
	var target_pos: Vector3 = fighter.global_position + _forward_dir() * 6.5
	var nearest: SentinelEnemy = arena_manager.get_nearest_living_mob(fighter.global_position) if arena_manager != null else null
	if nearest != null:
		target_pos = nearest.global_position
	var radius: float = 5.8

	# Brief golden reticle telegraph before sky beam crashes down!
	var mark := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius - 0.35
	tm.outer_radius = radius
	tm.rings = 32
	tm.ring_segments = 6
	mark.mesh = tm
	mark.material_override = _unshaded_mat(Color(1.0, 0.82, 0.22), 0.88)
	_active_nodes_root.add_child(mark)
	mark.global_position = Vector3(target_pos.x, 0.14, target_pos.z)
	mark.scale = Vector3(1.0, 0.18, 1.0)

	_play_sfx(&"ability_beam", -1.0, 1.0)
	_active_timers.append({
		"elapsed": 0.0,
		"hit_done": false,
		"pos": target_pos,
		"radius": radius,
		"mark": mark,
		"fn": func(dt: float, e: Dictionary) -> bool:
			e["elapsed"] = float(e["elapsed"]) + dt
			if float(e["elapsed"]) >= 0.32 and not bool(e["hit_done"]):
				e["hit_done"] = true
				var p: Vector3 = e["pos"] as Vector3
				var r: float = float(e["radius"])
				var mk := e["mark"] as Node3D
				if mk != null and is_instance_valid(mk):
					mk.queue_free()
				_spawn_pillar_flash(p, 2.8, 26.0, Color(1.0, 0.88, 0.34), 0.80)
				_spawn_expanding_ring(p, r, Color(1.0, 0.78, 0.18), 0.62, 0.32)
				_spawn_burst(p + Vector3(0.0, 0.8, 0.0), Color(1.0, 0.90, 0.38), 26, 7.5)
				_shake(0.45, 0.45)
				for mob: SentinelEnemy in _living_mobs():
					var fd: float = Vector2(mob.global_position.x - p.x, mob.global_position.z - p.z).length()
					if fd <= r:
						_hit_mob(mob, _dmg(85.0), 11.5, p)
						mob.apply_stun(1.0)
				return true
			return false,
	})


# =========================================================================
# 2. VESPER (GHOST)
# =========================================================================

func _vesper_s1_curse_tether() -> void:
	var origin: Vector3 = fighter.global_position
	var radius: float = 6.2
	_play_sfx(&"ability_pulse", -1.5, 0.95)
	_spawn_expanding_ring(origin, radius, Color(0.74, 0.32, 1.0), 0.46, 0.24)

	var drained_total: float = 0.0
	for mob: SentinelEnemy in _living_mobs():
		var fd: float = Vector2(mob.global_position.x - origin.x, mob.global_position.z - origin.z).length()
		if fd <= radius:
			if _hit_mob(mob, _dmg(28.0), 4.0, origin):
				mob.apply_slow(0.5, 3.0)
				drained_total += 14.0
				_spawn_burst(mob.global_position + Vector3(0.0, 1.0, 0.0), Color(0.78, 0.36, 1.0), 10, 4.0)
	if drained_total > 0.0 and fighter.health_component != null:
		fighter.health_component.heal(minf(drained_total, 42.0))
		if vfx != null:
			vfx.spawn_heal_burst(origin + Vector3(0.0, 1.0, 0.0))


func _vesper_s2_illusion() -> void:
	var spawn_pos: Vector3 = fighter.global_position
	fighter.apply_stealth(4.0, 0.42) # Semi-transparent visual fade + brief evade vibe.
	fighter.apply_speed_buff(1.40, 4.0)
	_play_sfx(&"ability_pulse", -2.0, 1.32)
	_spawn_burst(spawn_pos + Vector3(0.0, 1.0, 0.0), Color(0.32, 0.94, 0.88), 16, 4.5)

	# Glowing spectral decoy clone drawing enemy aggro for 4s!
	var decoy := Node3D.new()
	decoy.name = "VesperIllusionDecoy"
	_active_nodes_root.add_child(decoy)
	decoy.global_position = spawn_pos

	var body := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.42
	cm.height = 1.65
	body.mesh = cm
	body.material_override = _unshaded_mat(Color(0.68, 0.34, 1.0), 0.72)
	body.position = Vector3(0.0, 0.95, 0.0)
	decoy.add_child(body)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.8
	tm.outer_radius = 1.0
	ring.mesh = tm
	ring.material_override = _unshaded_mat(Color(0.32, 0.96, 0.88), 0.8)
	ring.position = Vector3(0.0, 0.14, 0.0)
	ring.scale = Vector3(1.0, 0.18, 1.0)
	decoy.add_child(ring)

	for mob: SentinelEnemy in _living_mobs():
		mob.set_override_target(decoy, 4.0)

	_active_timers.append({
		"elapsed": 0.0,
		"decoy": decoy,
		"fn": func(dt: float, e: Dictionary) -> bool:
			e["elapsed"] = float(e["elapsed"]) + dt
			var d := e["decoy"] as Node3D
			if d != null and is_instance_valid(d):
				d.rotation.y += dt * 3.2
			if float(e["elapsed"]) >= 4.0:
				if d != null and is_instance_valid(d):
					_spawn_burst(d.global_position + Vector3(0.0, 1.0, 0.0), Color(0.72, 0.36, 1.0), 10, 3.6)
					d.queue_free()
				return true
			return false,
	})


func _vesper_ult_nether_domain() -> void:
	var center: Vector3 = fighter.global_position
	var radius: float = 6.2
	_play_sfx(&"ability_beam", -1.5, 0.65)
	_shake(0.22, 0.35)

	var zone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.65
	cm.radial_segments = 28
	zone.mesh = cm
	zone.material_override = _unshaded_mat(Color(0.46, 0.14, 0.78), 0.42)
	_active_nodes_root.add_child(zone)
	zone.global_position = Vector3(center.x, 0.32, center.z)

	var border := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius - 0.32
	tm.outer_radius = radius
	tm.rings = 32
	border.mesh = tm
	border.material_override = _unshaded_mat(Color(0.76, 0.36, 1.0), 0.92)
	border.scale = Vector3(1.0, 0.22, 1.0)
	border.position = Vector3(0.0, -0.18, 0.0)
	zone.add_child(border)

	_active_timers.append({
		"elapsed": 0.0,
		"tick_acc": 0.5,
		"center": center,
		"radius": radius,
		"zone": zone,
		"fn": func(dt: float, e: Dictionary) -> bool:
			e["elapsed"] = float(e["elapsed"]) + dt
			e["tick_acc"] = float(e["tick_acc"]) + dt
			var z := e["zone"] as Node3D
			if z != null and is_instance_valid(z):
				z.rotation.y += dt * 0.9
			if float(e["tick_acc"]) >= 0.5:
				e["tick_acc"] = 0.0
				var c: Vector3 = e["center"] as Vector3
				var r: float = float(e["radius"])
				_spawn_expanding_ring(c, r, Color(0.68, 0.26, 0.96), 0.40, 0.20)
				for mob: SentinelEnemy in _living_mobs():
					var fd: float = Vector2(mob.global_position.x - c.x, mob.global_position.z - c.z).length()
					if fd <= r:
						_hit_mob(mob, _dmg(14.0), 1.8, c)
			if float(e["elapsed"]) >= 4.0:
				if z != null and is_instance_valid(z):
					z.queue_free()
				return true
			return false,
	})


# =========================================================================
# 3. KUROGANE (ASSASSIN)
# =========================================================================

func _kurogane_s1_smoke_bomb() -> void:
	var origin: Vector3 = fighter.global_position
	fighter.apply_stealth(2.5, 0.28)
	fighter.apply_speed_buff(1.35, 2.5)
	_play_sfx(&"ability_pulse", -2.5, 1.55)
	for mob: SentinelEnemy in _living_mobs():
		mob.lose_aggro()

	# Expanding dark smoke cloud spheres.
	for i: int in range(6):
		var ang: float = (float(i) / 6.0) * TAU
		var puff := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.25
		sm.height = 2.0
		sm.radial_segments = 10
		sm.rings = 6
		puff.mesh = sm
		puff.material_override = _unshaded_mat(Color(0.22, 0.28, 0.36), 0.72)
		_active_nodes_root.add_child(puff)
		puff.global_position = origin + Vector3(cos(ang) * 0.8, 0.9, sin(ang) * 0.8)
		var p_ref: WeakRef = weakref(puff)
		var tw := puff.create_tween()
		tw.set_parallel(true)
		tw.tween_property(puff, "scale", Vector3.ONE * 1.9, 1.1)
		tw.tween_property(puff.material_override as StandardMaterial3D, "albedo_color:a", 0.0, 1.1)
		tw.chain().tween_callback(func() -> void: _free_weak(p_ref))


func _kurogane_s2_trap_wire() -> void:
	var pos: Vector3 = fighter.global_position + _forward_dir() * 1.8
	pos.y = 0.0
	_play_sfx(&"ability_dash_slash", -2.5, 1.4)

	var trap := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.45
	tm.outer_radius = 1.65
	tm.rings = 24
	trap.mesh = tm
	trap.material_override = _unshaded_mat(Color(0.26, 1.0, 0.44), 0.92)
	_active_nodes_root.add_child(trap)
	trap.global_position = Vector3(pos.x, 0.12, pos.z)
	trap.scale = Vector3(1.0, 0.20, 1.0)

	_active_timers.append({
		"elapsed": 0.0,
		"pos": pos,
		"trap": trap,
		"fn": func(dt: float, e: Dictionary) -> bool:
			e["elapsed"] = float(e["elapsed"]) + dt
			var tp: Vector3 = e["pos"] as Vector3
			var node := e["trap"] as Node3D
			if node != null and is_instance_valid(node):
				node.rotation.y += dt * 2.5
			for mob: SentinelEnemy in _living_mobs():
				var fd: float = Vector2(mob.global_position.x - tp.x, mob.global_position.z - tp.z).length()
				if fd <= 2.1:
					_play_sfx(&"ability_slam", -2.5, 1.5)
					_spawn_expanding_ring(tp, 3.6, Color(0.26, 1.0, 0.44), 0.45, 0.24)
					_spawn_burst(tp + Vector3(0.0, 0.7, 0.0), Color(0.28, 1.0, 0.46), 18, 5.2)
					_hit_mob(mob, _dmg(22.0), 0.0, tp)
					mob.apply_stun(2.0)
					mob.apply_poison(_dmg(8.0), 4, 0.5)
					if node != null and is_instance_valid(node):
						node.queue_free()
					return true
			if float(e["elapsed"]) >= 10.0:
				if node != null and is_instance_valid(node):
					node.queue_free()
				return true
			return false,
	})


func _kurogane_ult_blitz() -> void:
	fighter.apply_invulnerability(1.15)
	_play_sfx(&"ability_dash_slash", -1.0, 1.0)
	_active_timers.append({
		"hits_done": 0,
		"acc": 0.16,
		"fn": func(dt: float, e: Dictionary) -> bool:
			e["acc"] = float(e["acc"]) + dt
			if float(e["acc"]) >= 0.16:
				e["acc"] = 0.0
				var n: int = int(e["hits_done"]) + 1
				e["hits_done"] = n
				var mobs: Array[SentinelEnemy] = _living_mobs()
				if not mobs.is_empty():
					var target: SentinelEnemy = mobs[(n - 1) % mobs.size()]
					var dir_from: Vector3 = (fighter.global_position - target.global_position).normalized()
					if dir_from.length_squared() < 0.01:
						dir_from = Vector3.BACK
					var blink_pos: Vector3 = target.global_position + Vector3(cos(n * 1.9), 0.0, sin(n * 1.9)) * 1.5
					blink_pos.y = fighter.global_position.y
					fighter.global_position = blink_pos
					if fighter.visual_root != null:
						var look_dir: Vector3 = target.global_position - blink_pos
						fighter.visual_root.rotation.y = atan2(look_dir.x, look_dir.z)
					_spawn_expanding_ring(target.global_position, 2.8, Color(0.22, 1.0, 0.52), 0.25, 0.30)
					_spawn_burst(target.global_position + Vector3(0.0, 1.1, 0.0), Color(0.26, 1.0, 0.46), 14, 6.4)
					_hit_mob(target, _dmg(34.0), 4.0, blink_pos)
					_play_sfx(&"ability_dash_slash", -1.5, 0.95 + float(n) * 0.12)
					_shake(0.16, 0.14)
				else:
					return true
				if n >= 4:
					return true
			return false,
	})


# =========================================================================
# 4. VANCE (SOLDIER)
# =========================================================================

func _vance_s1_frag_grenade() -> void:
	var start: Vector3 = fighter.global_position + Vector3(0.0, 1.35, 0.0)
	var fwd: Vector3 = _forward_dir()
	var end_pos: Vector3 = fighter.global_position + fwd * 8.5
	var nearest: SentinelEnemy = arena_manager.get_nearest_living_mob(fighter.global_position) if arena_manager != null else null
	if nearest != null and nearest.global_position.distance_to(fighter.global_position) <= 13.0:
		end_pos = nearest.global_position
	end_pos.y = 0.2

	var nade := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.56
	nade.mesh = sm
	nade.material_override = _unshaded_mat(Color(1.0, 0.56, 0.16), 1.0)
	_active_nodes_root.add_child(nade)
	nade.global_position = start
	_play_sfx(&"jump", -3.0, 1.2)

	_active_timers.append({
		"elapsed": 0.0,
		"dur": 0.48,
		"start": start,
		"end": end_pos,
		"nade": nade,
		"fn": func(dt: float, e: Dictionary) -> bool:
			e["elapsed"] = float(e["elapsed"]) + dt
			var dur: float = float(e["dur"])
			var t: float = clampf(float(e["elapsed"]) / dur, 0.0, 1.0)
			var p0: Vector3 = e["start"] as Vector3
			var p1: Vector3 = e["end"] as Vector3
			var pos: Vector3 = p0.lerp(p1, t)
			pos.y += sin(t * PI) * 3.8
			var nd := e["nade"] as Node3D
			if nd != null and is_instance_valid(nd):
				nd.global_position = pos
			if t >= 1.0:
				if nd != null and is_instance_valid(nd):
					nd.queue_free()
				_trigger_explosion(p1, 4.8, _dmg(46.0), 12.0, Color(1.0, 0.44, 0.12))
				return true
			return false,
	})


func _vance_s2_resupply_box() -> void:
	var pos: Vector3 = fighter.global_position + _forward_dir() * 1.4
	if fighter.health_component != null:
		fighter.health_component.heal(30.0)
	fighter.apply_fire_rate_buff(2.0, 4.0)
	if vfx != null:
		vfx.spawn_heal_burst(fighter.global_position + Vector3(0.0, 1.0, 0.0))
	_play_sfx(&"ability_shield", -2.5, 1.22)

	var crate := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.15, 0.85, 1.15)
	crate.mesh = bm
	crate.material_override = _unshaded_mat(Color(0.28, 0.92, 0.50), 0.95)
	_active_nodes_root.add_child(crate)
	crate.global_position = Vector3(pos.x, 0.45, pos.z)

	var c_ref: WeakRef = weakref(crate)
	var tw := crate.create_tween()
	tw.tween_interval(3.4)
	tw.tween_property(crate.material_override as StandardMaterial3D, "albedo_color:a", 0.0, 0.6)
	tw.tween_callback(func() -> void: _free_weak(c_ref))

	if _attached_supply_aura != null and is_instance_valid(_attached_supply_aura):
		_attached_supply_aura.queue_free()
	var aura := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.85
	tm.outer_radius = 1.02
	aura.mesh = tm
	aura.material_override = _unshaded_mat(Color(1.0, 0.72, 0.24), 0.82)
	aura.position = Vector3(0.0, 0.20, 0.0)
	aura.scale = Vector3(1.0, 0.25, 1.0)
	fighter.add_child(aura)
	_attached_supply_aura = aura


func _vance_ult_artillery() -> void:
	var mobs: Array[SentinelEnemy] = _living_mobs()
	var strikes: Array[Vector3] = []
	for i: int in range(4):
		if not mobs.is_empty():
			var m: SentinelEnemy = mobs[i % mobs.size()]
			var offset := Vector3(randf_range(-1.6, 1.6), 0.0, randf_range(-1.6, 1.6)) if i >= mobs.size() else Vector3.ZERO
			strikes.append(Vector3(m.global_position.x + offset.x, 0.14, m.global_position.z + offset.z))
		else:
			var ang: float = (float(i) / 4.0) * TAU
			strikes.append(fighter.global_position + _forward_dir() * 6.5 + Vector3(cos(ang) * 2.5, 0.14, sin(ang) * 2.5))

	_play_sfx(&"enemy_telegraph", -1.5, 0.85)
	for i: int in range(strikes.size()):
		var p: Vector3 = strikes[i]
		var delay: float = 0.45 + float(i) * 0.26
		var mark := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 3.55
		tm.outer_radius = 4.0
		tm.rings = 24
		mark.mesh = tm
		mark.material_override = _unshaded_mat(Color(1.0, 0.18, 0.16), 0.92)
		_active_nodes_root.add_child(mark)
		mark.global_position = p
		mark.scale = Vector3(1.0, 0.18, 1.0)

		_active_timers.append({
			"elapsed": 0.0,
			"delay": delay,
			"pos": p,
			"mark": mark,
			"fn": func(dt: float, e: Dictionary) -> bool:
				e["elapsed"] = float(e["elapsed"]) + dt
				if float(e["elapsed"]) >= float(e["delay"]):
					var mp: Vector3 = e["pos"] as Vector3
					var mk := e["mark"] as Node3D
					if mk != null and is_instance_valid(mk):
						mk.queue_free()
					_spawn_pillar_flash(mp, 1.25, 22.0, Color(1.0, 0.46, 0.18), 0.34)
					_trigger_explosion(mp, 4.2, _dmg(42.0), 10.5, Color(1.0, 0.32, 0.14))
					return true
				return false,
		})


func _trigger_explosion(pos: Vector3, radius: float, dmg: float, knockback: float, col: Color) -> void:
	_play_sfx(&"ability_explosion", -1.0, randf_range(0.92, 1.08))
	_shake(0.32, 0.28)
	_spawn_expanding_ring(pos, radius, col, 0.48, 0.34)
	_spawn_burst(pos + Vector3(0.0, 0.6, 0.0), col, 24, 7.6)
	for mob: SentinelEnemy in _living_mobs():
		var fd: float = Vector2(mob.global_position.x - pos.x, mob.global_position.z - pos.z).length()
		if fd <= radius:
			_hit_mob(mob, dmg, knockback, pos)


# =========================================================================
# 5. RENJI (MARTIAL ARTIST)
# =========================================================================

func _renji_s1_palm_blast() -> void:
	var origin: Vector3 = fighter.global_position
	var fwd: Vector3 = _forward_dir()
	_play_sfx(&"ability_slam", -1.5, 1.28)
	_shake(0.18, 0.18)

	# Forward jade chi shockwave cone visual.
	var wave := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.6
	cm.bottom_radius = 0.6
	cm.height = 6.2
	cm.radial_segments = 14
	wave.mesh = cm
	wave.material_override = _unshaded_mat(Color(0.22, 0.96, 0.62), 0.78)
	_active_nodes_root.add_child(wave)
	wave.global_position = origin + fwd * 3.1 + Vector3(0.0, 1.0, 0.0)
	wave.rotation = Vector3(PI * 0.5, atan2(fwd.x, fwd.z), 0.0)
	var w_ref: WeakRef = weakref(wave)
	var tw := wave.create_tween()
	tw.set_parallel(true)
	tw.tween_property(wave, "scale", Vector3(1.45, 1.15, 1.45), 0.32)
	tw.tween_property(wave.material_override as StandardMaterial3D, "albedo_color:a", 0.0, 0.32)
	tw.chain().tween_callback(func() -> void: _free_weak(w_ref))

	var range_m: float = 7.4
	var min_dot: float = cos(deg_to_rad(52.0))
	for mob: SentinelEnemy in _living_mobs():
		var to_mob: Vector3 = mob.global_position - origin
		to_mob.y = 0.0
		var dist: float = to_mob.length()
		if dist <= range_m and (dist < 1.2 or to_mob.normalized().dot(fwd) >= min_dot):
			_hit_mob(mob, _dmg(38.0), 13.5, origin)
			_spawn_burst(mob.global_position + Vector3(0.0, 1.1, 0.0), Color(0.24, 0.96, 0.64), 12, 5.2)


func _renji_s2_counterstance() -> void:
	fighter.apply_counterstance(1.5)
	_play_sfx(&"ability_parry", -2.0, 0.85)
	if _attached_parry != null and is_instance_valid(_attached_parry):
		_attached_parry.queue_free()
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.15
	tm.outer_radius = 1.38
	tm.rings = 24
	ring.mesh = tm
	ring.material_override = _unshaded_mat(Color(0.28, 1.0, 0.62), 0.92)
	ring.position = Vector3(0.0, 1.05, 0.0)
	ring.scale = Vector3(1.0, 0.25, 1.0)
	fighter.add_child(ring)
	_attached_parry = ring


func _on_renji_counter(source_pos: Vector3) -> void:
	if fighter == null:
		return
	var origin: Vector3 = fighter.global_position
	_play_sfx(&"ability_parry", -0.5, 1.25)
	_shake(0.28, 0.22)
	_spawn_expanding_ring(origin, 5.2, Color(0.96, 0.84, 0.26), 0.42, 0.30)
	_spawn_burst(origin + Vector3(0.0, 1.1, 0.0), Color(0.26, 1.0, 0.64), 22, 6.8)
	for mob: SentinelEnemy in _living_mobs():
		var fd: float = Vector2(mob.global_position.x - origin.x, mob.global_position.z - origin.z).length()
		if fd <= 5.4 or mob.global_position.distance_to(source_pos) <= 3.0:
			_hit_mob(mob, _dmg(58.0), 14.0, origin)
			mob.apply_stun(0.8)


func _renji_ult_dragon_ascension() -> void:
	var radius: float = 4.9
	_play_sfx(&"ability_beam", -1.2, 1.15)
	_shake(0.20, 0.35)

	var vortex := Node3D.new()
	_active_nodes_root.add_child(vortex)
	vortex.global_position = fighter.global_position

	for i: int in range(2):
		var r_mesh := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = radius - 0.55 - float(i) * 0.6
		tm.outer_radius = radius - float(i) * 0.6
		tm.rings = 28
		r_mesh.mesh = tm
		var col: Color = Color(0.20, 0.96, 0.60) if i == 0 else Color(1.0, 0.28, 0.32)
		r_mesh.material_override = _unshaded_mat(col, 0.88)
		r_mesh.position = Vector3(0.0, 0.6 + float(i) * 0.7, 0.0)
		r_mesh.scale = Vector3(1.0, 0.35, 1.0)
		vortex.add_child(r_mesh)

	_active_timers.append({
		"elapsed": 0.0,
		"tick_acc": 0.4,
		"radius": radius,
		"vortex": vortex,
		"fn": func(dt: float, e: Dictionary) -> bool:
			e["elapsed"] = float(e["elapsed"]) + dt
			e["tick_acc"] = float(e["tick_acc"]) + dt
			var vx := e["vortex"] as Node3D
			if vx != null and is_instance_valid(vx) and fighter != null:
				vx.global_position = fighter.global_position
				vx.rotation.y += dt * 9.5
			if float(e["tick_acc"]) >= 0.4:
				e["tick_acc"] = 0.0
				var c: Vector3 = fighter.global_position
				var r: float = float(e["radius"])
				_play_sfx(&"ability_dash_slash", -3.0, randf_range(1.0, 1.3))
				for mob: SentinelEnemy in _living_mobs():
					var fd: float = Vector2(mob.global_position.x - c.x, mob.global_position.z - c.z).length()
					if fd <= r:
						_hit_mob(mob, _dmg(18.0), 4.5, c)
						_spawn_burst(mob.global_position + Vector3(0.0, 1.1, 0.0), Color(0.22, 0.96, 0.62) if int(float(e["elapsed"]) * 5.0) % 2 == 0 else Color(1.0, 0.32, 0.34), 8, 4.5)
			if float(e["elapsed"]) >= 2.5:
				if vx != null and is_instance_valid(vx):
					vx.queue_free()
				return true
			return false,
	})
