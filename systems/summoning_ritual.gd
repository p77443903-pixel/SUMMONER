class_name SummoningRitual
extends Node3D
## 3.5 s Summoning Ritual cinematic: dimensional fade -> rune circle -> energy beam and
## particle burst -> camera spiral while the Champion materializes. Skippable.

signal finished()

const DURATION: float = 3.5

var progress: float = 0.0
var skip_button: Button

var _camera_rig: ThirdPersonCamera
var _fighter: Fighter
var _tween: Tween
var _rune_mat: ShaderMaterial
var _rune: MeshInstance3D
var _beam_mat: ShaderMaterial
var _beam: MeshInstance3D
var _charge: GPUParticles3D
var _burst: GPUParticles3D
var _light: OmniLight3D
var _overlay: CanvasLayer
var _fade: ColorRect
var _title: Label
var _burst_done: bool = false
var _env: Environment
var _base_exposure: float = 1.0
var _active: bool = false


func is_active() -> bool:
	return _active


func play(fighter: Fighter, camera_rig: ThirdPersonCamera, color: Color, champion_name: String, env: Environment = null) -> void:
	cancel()
	_env = env
	if _env != null:
		_base_exposure = _env.tonemap_exposure
	_fighter = fighter
	_camera_rig = camera_rig
	_active = true
	_burst_done = false
	_build(color, champion_name)
	global_position = fighter.global_position
	_camera_rig.set_cinematic(true)
	_apply(0.0)
	_tween = create_tween()
	_tween.tween_method(_apply, 0.0, 1.0, DURATION)
	_tween.finished.connect(_complete)


func skip() -> void:
	if _active:
		_complete()


## Tear down without emitting `finished` (used when leaving the match).
func cancel() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	var was_active: bool = _active
	_active = false
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	if was_active:
		_restore()


func _complete() -> void:
	if not _active:
		return
	cancel()
	finished.emit()


func _restore() -> void:
	if _env != null:
		_env.tonemap_exposure = _base_exposure
	if _fighter != null and _fighter.visual_root != null:
		_fighter.visual_root.visible = true
		_fighter.visual_root.scale = Vector3.ONE
	if _camera_rig != null:
		_camera_rig.set_cinematic(false)


func _apply(t: float) -> void:
	progress = t
	var sec: float = t * DURATION
	_fade.color.a = 1.0 - smoothstep(0.05, 0.75, sec)
	# The realm stays dimmed to a "dimensional dusk" until the Champion has arrived.
	if _env != null:
		_env.tonemap_exposure = _base_exposure * lerpf(0.3, 1.0, smoothstep(2.0, 3.3, sec))

	_rune_mat.set_shader_parameter("reveal", smoothstep(0.35, 1.3, sec))
	_rune_mat.set_shader_parameter("intensity", 1.2 + 1.4 * smoothstep(1.2, 1.9, sec))
	_rune.rotation.y = sec * 0.9

	var beam_in: float = smoothstep(1.15, 1.6, sec)
	var beam_out: float = smoothstep(2.4, 3.3, sec)
	_beam.visible = sec > 1.15
	_beam.scale = Vector3(lerpf(0.2, 1.0, beam_in) * (1.0 - beam_out * 0.85), beam_in, lerpf(0.2, 1.0, beam_in) * (1.0 - beam_out * 0.85))
	_beam_mat.set_shader_parameter("intensity", 0.6 * beam_in * (1.0 - beam_out))
	_light.light_energy = 1.8 * beam_in * (1.0 - beam_out)
	_charge.emitting = sec > 0.5 and sec < 1.8
	if sec >= 1.7 and not _burst_done:
		_burst_done = true
		_burst.restart()

	var born: float = smoothstep(1.75, 2.55, sec)
	if _fighter != null and _fighter.visual_root != null:
		_fighter.visual_root.visible = sec >= 1.75
		_fighter.visual_root.scale = Vector3(lerpf(0.15, 1.0, born), lerpf(1.7, 1.0, born), lerpf(0.15, 1.0, born))

	_title.modulate.a = smoothstep(1.9, 2.3, sec) * (1.0 - smoothstep(3.1, 3.45, sec))

	# Spiral from a high wide orbit down into the normal combat camera (yaw 0, pitch -18).
	var k: float = smoothstep(0.0, 1.0, t)
	_camera_rig.set_cinematic_pose(
		lerpf(TAU * 0.85, 0.0, k),
		deg_to_rad(lerpf(-38.0, -18.0, k)),
		lerpf(12.0, _camera_rig.spring_length, k)
	)


func _build(color: Color, champion_name: String) -> void:
	var rune_mesh := PlaneMesh.new()
	rune_mesh.size = Vector2(7.0, 7.0)
	_rune_mat = ShaderMaterial.new()
	_rune_mat.shader = load("res://assets/shaders/summon_rune.gdshader") as Shader
	_rune_mat.set_shader_parameter("rune_color", color)
	_rune = MeshInstance3D.new()
	_rune.name = "RuneCircle"
	_rune.mesh = rune_mesh
	_rune.material_override = _rune_mat
	_rune.position.y = 0.06
	add_child(_rune)

	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.6
	cyl.bottom_radius = 0.95
	cyl.height = 14.0
	cyl.radial_segments = 24
	cyl.cap_top = false
	cyl.cap_bottom = false
	_beam_mat = ShaderMaterial.new()
	_beam_mat.shader = load("res://assets/shaders/summon_beam.gdshader") as Shader
	_beam_mat.set_shader_parameter("beam_color", color)
	cyl.material = _beam_mat
	_beam = MeshInstance3D.new()
	_beam.name = "EnergyBeam"
	_beam.mesh = cyl
	_beam.position.y = 7.0
	_beam.visible = false
	add_child(_beam)

	_charge = _particles(color, 40, 1.2, false, 2.6, 0.3, 1.2, Vector3(0.0, 2.2, 0.0))
	_charge.name = "ChargeMotes"
	_burst = _particles(color, 70, 1.1, true, 0.4, 4.0, 9.0, Vector3(0.0, -6.0, 0.0))
	_burst.name = "SummonBurst"
	_burst.position.y = 1.0

	_light = OmniLight3D.new()
	_light.light_color = color
	_light.omni_range = 9.0
	_light.light_energy = 0.0
	_light.position.y = 2.0
	add_child(_light)

	_overlay = CanvasLayer.new()
	_overlay.layer = 20
	add_child(_overlay)
	_fade = ColorRect.new()
	_fade.color = Color(0.02, 0.01, 0.06, 1.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_fade)

	_title = Label.new()
	_title.text = "%s  ANSWERS THE SUMMONS" % champion_name.to_upper()
	_title.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_title.offset_top = -150
	_title.offset_bottom = -100
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 28)
	_title.add_theme_color_override("font_color", color.lightened(0.45))
	_title.add_theme_color_override("font_outline_color", Color.BLACK)
	_title.add_theme_constant_override("outline_size", 6)
	_title.modulate.a = 0.0
	_overlay.add_child(_title)

	skip_button = Button.new()
	skip_button.text = "SKIP  >>"
	skip_button.focus_mode = Control.FOCUS_NONE
	skip_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip_button.offset_left = -170
	skip_button.offset_top = -76
	skip_button.offset_right = -24
	skip_button.offset_bottom = -24
	skip_button.add_theme_font_size_override("font_size", 16)
	skip_button.pressed.connect(skip)
	_overlay.add_child(skip_button)


func _particles(color: Color, amount: int, life: float, one_shot: bool, ring_r: float, vmin: float, vmax: float, grav: Vector3) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = ring_r
	pm.direction = Vector3.UP
	pm.spread = 180.0 if one_shot else 12.0
	pm.initial_velocity_min = vmin
	pm.initial_velocity_max = vmax
	pm.gravity = grav
	pm.scale_min = 0.5
	pm.scale_max = 1.3

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color.lightened(0.3)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.09
	mesh.material = mat

	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = one_shot
	p.explosiveness = 0.95 if one_shot else 0.0
	p.process_material = pm
	p.draw_pass_1 = mesh
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-12, -4, -12), Vector3(24, 20, 24))
	add_child(p)
	return p
