class_name SummoningRitual
extends CanvasLayer
## Phase 1 Summoning Ritual cinematic: dark dimensional fade -> glowing rotating arcane
## rune circle on the arena floor -> vertical energy beam + particle burst -> smooth camera
## spiral zoom as the Champion materializes -> HUD fades in and controls unlock.
## Plays entirely on top of an already-initialized match (fighter/arena/HUD are ready
## underneath) so it only gates *presentation* and input, never gameplay setup timing.

signal ritual_finished()

const TOTAL_DURATION: float = 3.5

var _fade_rect: ColorRect
var _skip_button: Button
var _skip_label: Label
var _rune_quad: MeshInstance3D
var _rune_mat: ShaderMaterial
var _beam: MeshInstance3D
var _beam_mat: StandardMaterial3D
var _burst: GPUParticles3D
var _active: bool = false
var _finished: bool = false
var _tween: Tween
var _fx_tweens: Array[Tween] = []
var _camera_rig: Node3D
var _world_parent: Node3D
var _accent_color: Color = Color(0.42, 0.82, 1.0)
var _accent_color_b: Color = Color(0.86, 0.46, 1.0)


func _ready() -> void:
	layer = 40 # Above BattleHUD (default layer 1) so the fade/skip button always read on top.
	visible = false
	_build_ui()


func _build_ui() -> void:
	var root := Control.new()
	root.name = "RitualRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "DimensionalFade"
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.02, 0.01, 0.05, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fade_rect)

	_skip_button = Button.new()
	_skip_button.name = "SkipButton"
	_skip_button.text = "SKIP  ⏭"
	_skip_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip_button.offset_left = -104
	_skip_button.offset_top = 16
	_skip_button.offset_right = -18
	_skip_button.offset_bottom = 52
	_skip_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.add_theme_font_size_override("font_size", 13)
	_skip_button.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.10, 0.20, 0.72)
	sb.border_color = Color(0.70, 0.80, 1.0, 0.65)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	_skip_button.add_theme_stylebox_override("normal", sb)
	var sb_hover := sb.duplicate() as StyleBoxFlat
	sb_hover.bg_color = Color(0.16, 0.20, 0.36, 0.86)
	_skip_button.add_theme_stylebox_override("hover", sb_hover)
	_skip_button.pressed.connect(skip)
	root.add_child(_skip_button)
	_skip_button.visible = false


## Entry point: call right after the match has already been fully set up (fighter placed,
## arena loaded, HUD data configured but hidden). Plays the 3.5s cinematic then unlocks.
func play(target: Node3D, camera_rig: Node3D, arena_geometry: Node3D, accent_color: Color = Color(0.42, 0.82, 1.0)) -> void:
	if _active:
		return
	_active = true
	_finished = false
	_camera_rig = camera_rig
	_world_parent = arena_geometry
	_accent_color = accent_color
	_accent_color_b = accent_color.inverted().lerp(Color(0.86, 0.46, 1.0), 0.5)

	visible = true
	_fade_rect.color.a = 1.0
	_skip_button.visible = true
	_skip_button.modulate.a = 0.0

	_spawn_world_fx(target)
	_run_sequence(target)


func skip() -> void:
	if _finished:
		return
	_kill_all_tweens()
	_cleanup_world_fx()
	_finish()


func _run_sequence(target: Node3D) -> void:
	_tween = create_tween()
	_tween.set_parallel(false)

	# Phase A (0.0 - 0.7s): dark dimensional fade settles in, skip button eases in.
	_tween.tween_property(_skip_button, "modulate:a", 1.0, 0.5)
	_tween.parallel().tween_property(_fade_rect, "color:a", 0.86, 0.35)

	# Phase B (0.7 - 1.6s): rune circle ignites + camera begins slow spiral pull-in.
	_tween.tween_callback(_ignite_rune)
	_tween.tween_property(_fade_rect, "color:a", 0.46, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	# Phase C (1.6 - 2.3s): vertical energy beam + particle burst as Champion materializes.
	_tween.tween_callback(_fire_beam_and_burst)
	_tween.tween_interval(0.7)

	# Phase D (2.3 - 3.5s): camera spiral zoom finishes, fade clears, HUD fades in.
	_tween.tween_callback(_finalize_camera_spiral)
	_tween.tween_property(_fade_rect, "color:a", 0.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_finish)

	# Continuous spiral orbit runs the whole time via a separate tween on camera yaw/pitch/distance.
	_spiral_camera(TOTAL_DURATION - 0.7)


func _spawn_world_fx(target: Node3D) -> void:
	if _world_parent == null or not is_instance_valid(_world_parent):
		return
	var base_pos: Vector3 = target.global_position if target != null else Vector3.ZERO

	# Rune circle quad laid flat on the arena floor beneath the Champion.
	_rune_quad = MeshInstance3D.new()
	_rune_quad.name = "SummoningRuneCircle"
	var qm := PlaneMesh.new()
	qm.size = Vector2(7.5, 7.5)
	_rune_quad.mesh = qm
	# PlaneMesh already faces +Y by default, so it lies flat on the floor with no extra rotation.
	_rune_quad.position = base_pos + Vector3(0.0, 0.03, 0.0)
	_rune_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rune_quad.visibility_range_end = 0.0

	_rune_mat = ShaderMaterial.new()
	var shader := load("res://assets/shaders/summoning_rune.gdshader") as Shader
	_rune_mat.shader = shader
	_rune_mat.set_shader_parameter("rune_color", _accent_color)
	_rune_mat.set_shader_parameter("rune_color_b", _accent_color_b)
	_rune_mat.set_shader_parameter("intensity", 0.0)
	_rune_quad.material_override = _rune_mat
	_world_parent.add_child(_rune_quad)

	# Vertical energy beam (hidden until Phase C ignites it).
	_beam = MeshInstance3D.new()
	_beam.name = "SummoningBeam"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.55
	cm.bottom_radius = 1.4
	cm.height = 14.0
	cm.radial_segments = 20
	_beam.mesh = cm
	_beam.position = base_pos + Vector3(0.0, 7.0, 0.0)
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_mat.albedo_color = Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.0)
	_beam.material_override = _beam_mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visibility_range_end = 0.0
	_world_parent.add_child(_beam)

	# GPUParticles3D arcane burst (mobile-safe one_shot burst, tiny budget).
	_burst = GPUParticles3D.new()
	_burst.name = "SummoningBurst"
	_burst.position = base_pos + Vector3(0.0, 0.2, 0.0)
	_burst.amount = 42
	_burst.lifetime = 1.4
	_burst.one_shot = true
	_burst.explosiveness = 0.85
	_burst.emitting = false
	_burst.visibility_range_end = 0.0

	var pmat := ParticleProcessMaterial.new()
	pmat.direction = Vector3(0.0, 1.0, 0.0)
	pmat.spread = 28.0
	pmat.initial_velocity_min = 3.0
	pmat.initial_velocity_max = 7.5
	pmat.gravity = Vector3(0.0, -1.2, 0.0)
	pmat.scale_min = 0.6
	pmat.scale_max = 1.4
	pmat.color = Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.92)
	_burst.process_material = pmat

	var pmesh := BoxMesh.new()
	pmesh.size = Vector3.ONE * 0.16
	var p_surf_mat := StandardMaterial3D.new()
	p_surf_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p_surf_mat.albedo_color = _accent_color
	p_surf_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmesh.material = p_surf_mat
	_burst.draw_pass_1 = pmesh
	_world_parent.add_child(_burst)


func _ignite_rune() -> void:
	if _rune_mat == null:
		return
	var t := create_tween()
	_fx_tweens.append(t)
	t.tween_method(func(v: float) -> void:
		if _rune_mat != null:
			_rune_mat.set_shader_parameter("intensity", v)
	, 0.0, 2.2, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _fire_beam_and_burst() -> void:
	if _beam_mat != null:
		var t := create_tween()
		_fx_tweens.append(t)
		t.tween_property(_beam_mat, "albedo_color:a", 0.55, 0.22).set_trans(Tween.TRANS_SINE)
		t.tween_property(_beam_mat, "albedo_color:a", 0.0, 0.85).set_delay(0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if _burst != null:
		_burst.emitting = true


func _spiral_camera(duration: float) -> void:
	if _camera_rig == null or not is_instance_valid(_camera_rig):
		return
	# Drive a smooth multi-rotation spiral orbit + slow zoom-in via a dedicated tween on
	# exposed yaw/pitch/spring_length-like properties. ThirdPersonCamera exposes `yaw`/`pitch`
	# as plain floats and applies them itself each frame via `_apply_rotation()`, so we animate
	# those directly and call `_apply_rotation()` each step through a method tween.
	var start_yaw: float = _camera_rig.get("yaw") if _camera_rig.get("yaw") != null else 0.0
	var spiral_turns: float = 1.35
	var spiral_step := func(frac: float) -> void:
		if not is_instance_valid(_camera_rig):
			return
		_camera_rig.yaw = start_yaw + frac * spiral_turns * TAU
		_camera_rig.pitch = lerp_angle(deg_to_rad(-6.0), deg_to_rad(-18.0), frac)
		if _camera_rig.has_method("_apply_rotation"):
			_camera_rig._apply_rotation()

	var t := create_tween()
	_fx_tweens.append(t)
	t.set_parallel(true)
	t.tween_method(spiral_step, 0.0, 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _finalize_camera_spiral() -> void:
	if _camera_rig != null and is_instance_valid(_camera_rig) and _camera_rig.has_method("reset_camera"):
		# Settle cleanly into the standard combat framing once the spiral completes.
		_camera_rig.call("reset_camera")


func _kill_all_tweens() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	for t: Tween in _fx_tweens:
		if t != null and t.is_valid():
			t.kill()
	_fx_tweens.clear()


func _cleanup_world_fx() -> void:
	for n: Node in [_rune_quad, _beam, _burst]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_rune_quad = null
	_beam = null
	_burst = null
	_rune_mat = null
	_beam_mat = null


func _finish() -> void:
	if _finished:
		return
	_finished = true
	_active = false
	_kill_all_tweens()
	if _fade_rect != null:
		_fade_rect.color.a = 0.0
	_skip_button.visible = false
	visible = false
	_cleanup_world_fx()
	ritual_finished.emit()
