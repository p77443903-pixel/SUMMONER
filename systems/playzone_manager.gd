class_name PlayzoneManager
extends Node3D
## Authoritative shared Shrinking Playzone manager used by all 5 220x220 arenas.
## Visuals (white safe ring, cyan-blue arcane wall, vertical beams, particles) are fully decoupled
## from the independent mathematical boundary & periodic damage tick logic.

signal zone_updated(current_radius: float, target_radius: float, phase: int, is_shrinking: bool, grace_remaining: float)
signal zone_damage_tick(damage: float)
signal zone_event_banner(text: String, color: Color)

const PHASE_RADII: Array[float] = [190.0, 140.0, 96.0, 58.0, 28.0]
const PHASE_SHRINK_TIMES: Array[float] = [30.0, 26.0, 22.0, 18.0, 12.0]
const PHASE_HOLD_TIMES: Array[float] = [14.0, 12.0, 10.0, 8.0, 6.0]
const PHASE_DAMAGES: Array[float] = [4.0, 7.0, 10.0, 14.0, 20.0]

@export var initial_radius: float = 190.0
@export var grace_period_seconds: float = 12.0
@export var damage_interval: float = 1.0

var target_node: Node3D = null
var active: bool = false
var current_radius: float = 190.0
var target_radius: float = 140.0
var current_phase: int = 0
var is_shrinking: bool = false
var grace_remaining: float = 12.0

var _phase_timer: float = 0.0
var _shrink_start_radius: float = 190.0
var _damage_acc: float = 0.0
var _anim_time: float = 0.0
var _was_outside: bool = false
var _banner_cooldown: float = 0.0

var _fx_root: Node3D
var _outer_wall: MeshInstance3D
var _outer_mat: StandardMaterial3D
var _safe_ring: MeshInstance3D
var _beams: Array[MeshInstance3D] = []
var _rim_particles: CPUParticles3D


func _ready() -> void:
	_build_visuals()
	set_visuals_visible(false)


func start_zone(tracked_target: Node3D, start_r: float = 190.0) -> void:
	target_node = tracked_target
	initial_radius = start_r
	current_radius = start_r
	current_phase = 0
	target_radius = PHASE_RADII[1] if PHASE_RADII.size() > 1 else 28.0
	_shrink_start_radius = start_r
	is_shrinking = false
	grace_remaining = grace_period_seconds
	_phase_timer = grace_period_seconds
	_damage_acc = 0.0
	_was_outside = false
	_banner_cooldown = 0.0
	active = true
	set_visuals_visible(true)
	_sync_visuals()
	zone_updated.emit(current_radius, target_radius, current_phase + 1, is_shrinking, grace_remaining)


func stop_zone() -> void:
	active = false
	target_node = null
	_was_outside = false
	set_visuals_visible(false)


func set_visuals_visible(show_it: bool) -> void:
	if _fx_root != null:
		_fx_root.visible = show_it


func is_position_outside(world_pos: Vector3) -> bool:
	var flat_dist: float = Vector2(world_pos.x, world_pos.z).length()
	return flat_dist > current_radius


func get_current_damage() -> float:
	var idx: int = clampi(current_phase, 0, PHASE_DAMAGES.size() - 1)
	return PHASE_DAMAGES[idx]


func get_status_text() -> String:
	if not active:
		return ""
	if grace_remaining > 0.0:
		return "SAFE ZONE: %dm  •  GRACE %ds" % [int(current_radius), ceili(grace_remaining)]
	if is_shrinking:
		return "ZONE SHRINKING: %dm → %dm (P%d)" % [int(current_radius), int(target_radius), current_phase + 1]
	return "SAFE ZONE: %dm  •  NEXT %ds (P%d)" % [int(current_radius), ceili(_phase_timer), current_phase + 1]


func _process(delta: float) -> void:
	if not active:
		return
	_anim_time += delta
	if _banner_cooldown > 0.0:
		_banner_cooldown = maxf(0.0, _banner_cooldown - delta)

	# Phase timing & smooth radius shrinking.
	if grace_remaining > 0.0:
		grace_remaining = maxf(0.0, grace_remaining - delta)
		_phase_timer = grace_remaining
		if grace_remaining == 0.0:
			is_shrinking = true
			_shrink_start_radius = current_radius
			_phase_timer = 0.0
			zone_event_banner.emit("PLAYZONE SHRINKING", Color(0.32, 0.90, 1.0))
	elif is_shrinking:
		var shrink_dur: float = PHASE_SHRINK_TIMES[clampi(current_phase, 0, PHASE_SHRINK_TIMES.size() - 1)]
		_phase_timer += delta
		var t: float = clampf(_phase_timer / maxf(0.1, shrink_dur), 0.0, 1.0)
		current_radius = lerpf(_shrink_start_radius, target_radius, t)
		if t >= 1.0:
			is_shrinking = false
			current_phase = mini(current_phase + 1, PHASE_RADII.size() - 1)
			_phase_timer = PHASE_HOLD_TIMES[current_phase]
			target_radius = PHASE_RADII[mini(current_phase + 1, PHASE_RADII.size() - 1)]
			if current_phase >= PHASE_RADII.size() - 2:
				zone_event_banner.emit("REALM ENERGY COLLAPSING", Color(1.0, 0.34, 0.38))
	else:
		if current_phase < PHASE_RADII.size() - 1:
			_phase_timer = maxf(0.0, _phase_timer - delta)
			if _phase_timer == 0.0:
				is_shrinking = true
				_shrink_start_radius = current_radius
				_phase_timer = 0.0
				if current_phase >= PHASE_RADII.size() - 2:
					zone_event_banner.emit("REALM ENERGY COLLAPSING", Color(1.0, 0.34, 0.38))
				else:
					zone_event_banner.emit("PLAYZONE SHRINKING", Color(0.32, 0.90, 1.0))

	# Animated electrical shimmer on cyan-blue outer wall.
	if _outer_mat != null:
		var pulse: float = 0.14 + 0.06 * sin(_anim_time * 4.6)
		_outer_mat.albedo_color.a = pulse

	_sync_visuals()
	zone_updated.emit(current_radius, target_radius, current_phase + 1, is_shrinking, grace_remaining)

	# Authoritative periodic damage outside zone (only after grace period!).
	if target_node != null and is_instance_valid(target_node):
		var outside: bool = is_position_outside(target_node.global_position)
		if outside and not _was_outside and _banner_cooldown <= 0.0:
			_banner_cooldown = 4.0
			zone_event_banner.emit("RETURN TO THE SAFE ZONE", Color(1.0, 0.38, 0.28))
		_was_outside = outside
		if grace_remaining <= 0.0 and outside:
			_damage_acc += delta
			if _damage_acc >= damage_interval:
				_damage_acc = 0.0
				var dmg: float = get_current_damage()
				if target_node is Fighter:
					var f := target_node as Fighter
					if f.health_component != null and not f.health_component.is_dead:
						f.health_component.take_damage(dmg, Vector3.ZERO)
						zone_damage_tick.emit(dmg)
		else:
			_damage_acc = 0.0


func _build_visuals() -> void:
	_fx_root = Node3D.new()
	_fx_root.name = "PlayzoneVisuals"
	add_child(_fx_root)

	# Outer cyan-blue arcane energy wall (unit radius cylinder scaled dynamically).
	_outer_wall = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 18.0
	cm.radial_segments = 48
	cm.cap_top = false
	cm.cap_bottom = false
	_outer_wall.mesh = cm
	_outer_wall.position = Vector3(0.0, 9.0, 0.0)
	_outer_mat = StandardMaterial3D.new()
	_outer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_outer_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_outer_mat.albedo_color = Color(0.18, 0.84, 1.0, 0.16)
	_outer_wall.material_override = _outer_mat
	_outer_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fx_root.add_child(_outer_wall)

	# White luminous inner safe-zone boundary ring (previewing next target_radius!).
	_safe_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.985
	tm.outer_radius = 1.0
	tm.rings = 48
	tm.ring_segments = 6
	_safe_ring.mesh = tm
	_safe_ring.position = Vector3(0.0, 0.25, 0.0)
	var white_mat := StandardMaterial3D.new()
	white_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white_mat.albedo_color = Color(0.96, 0.99, 1.0, 0.90)
	white_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_safe_ring.material_override = white_mat
	_safe_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fx_root.add_child(_safe_ring)

	# 8 vertical energy beams marking the dimensional boundary perimeter.
	var beam_mat := StandardMaterial3D.new()
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.albedo_color = Color(0.38, 0.94, 1.0, 0.55)
	for i: int in range(8):
		var beam := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.22
		bm.bottom_radius = 0.55
		bm.height = 46.0
		bm.radial_segments = 8
		beam.mesh = bm
		beam.material_override = beam_mat
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_fx_root.add_child(beam)
		_beams.append(beam)

	# Floating arcane boundary particles (pooled lightweight CPU particles).
	_rim_particles = CPUParticles3D.new()
	_rim_particles.amount = 28
	_rim_particles.lifetime = 3.2
	_rim_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_rim_particles.emission_ring_radius = 104.0
	_rim_particles.emission_ring_inner_radius = 102.0
	_rim_particles.emission_ring_height = 6.0
	_rim_particles.direction = Vector3.UP
	_rim_particles.gravity = Vector3(0.0, 1.0, 0.0)
	_rim_particles.initial_velocity_min = 1.0
	_rim_particles.initial_velocity_max = 2.6
	var pm := BoxMesh.new()
	pm.size = Vector3.ONE * 0.45
	pm.material = beam_mat
	_rim_particles.mesh = pm
	_rim_particles.position = Vector3(0.0, 3.0, 0.0)
	_rim_particles.emitting = true
	_fx_root.add_child(_rim_particles)


func _sync_visuals() -> void:
	if _outer_wall != null:
		_outer_wall.scale = Vector3(current_radius, 1.0, current_radius)
	if _safe_ring != null:
		_safe_ring.scale = Vector3(target_radius, 0.35, target_radius)
	for i: int in range(_beams.size()):
		var ang: float = (float(i) / float(_beams.size())) * TAU + _anim_time * 0.04
		_beams[i].position = Vector3(cos(ang) * current_radius, 23.0, sin(ang) * current_radius)
	if _rim_particles != null:
		_rim_particles.emission_ring_radius = current_radius
		_rim_particles.emission_ring_inner_radius = maxf(0.5, current_radius - 2.0)
