class_name VFXManager
extends Node3D
## Android-friendly CPUParticles3D bursts and floating Label3D damage popups (GL Compatibility safe).

var _active_popups: int = 0
var _spawned_bursts: int = 0


func get_spawned_burst_count() -> int:
	return _spawned_bursts


func spawn_hit_sparks(world_pos: Vector3, color: Color = Color(1.0, 0.90, 0.42)) -> void:
	_spawn_burst(world_pos, color, 12, 4.2, 0.34, 0.14)


func spawn_heal_burst(world_pos: Vector3) -> void:
	_spawn_burst(world_pos, Color(0.32, 0.96, 0.58), 14, 2.8, 0.58, 0.16)


func spawn_seal_burst(world_pos: Vector3) -> void:
	_spawn_burst(world_pos, Color(0.42, 0.92, 1.0), 22, 4.8, 0.78, 0.20)


func spawn_dust_puff(world_pos: Vector3) -> void:
	_spawn_burst(world_pos, Color(0.78, 0.75, 0.68), 6, 1.6, 0.35, 0.18)


func spawn_damage_number(world_pos: Vector3, amount: float, is_enemy_hit: bool = false) -> void:
	var label := Label3D.new()
	label.text = "%d" % ceili(amount)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 56
	label.outline_size = 10
	label.modulate = Color(1.0, 0.36, 0.36, 1.0) if is_enemy_hit else Color(1.0, 0.94, 0.44, 1.0)
	label.outline_modulate = Color(0.08, 0.08, 0.14, 1.0)
	label.pixel_size = 0.012
	add_child(label)
	label.global_position = world_pos + Vector3(0.0, 2.1, 0.0)
	_active_popups += 1

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(label, "global_position:y", label.global_position.y + 1.35, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "modulate:a", 0.0, 0.62).set_delay(0.18)
	tw.chain().tween_callback(func() -> void:
		_active_popups = maxi(0, _active_popups - 1)
		if is_instance_valid(label):
			label.queue_free()
	)


func spawn_status_popup(world_pos: Vector3, text_label: String, color: Color = Color(1.0, 0.90, 0.36)) -> void:
	var label := Label3D.new()
	label.text = text_label
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 46
	label.outline_size = 8
	label.modulate = color
	label.outline_modulate = Color(0.06, 0.06, 0.12, 1.0)
	label.pixel_size = 0.011
	add_child(label)
	label.global_position = world_pos + Vector3(0.0, 1.35, 0.0)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(label, "global_position:y", label.global_position.y + 1.05, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "modulate:a", 0.0, 0.55).set_delay(0.16)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(label):
			label.queue_free()
	)


func _spawn_burst(world_pos: Vector3, color: Color, amount: int, speed: float, lifetime: float, size: float) -> void:
	_spawned_bursts += 1
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = amount
	p.lifetime = lifetime
	p.initial_velocity_min = speed * 0.55
	p.initial_velocity_max = speed
	p.spread = 180.0
	p.gravity = Vector3(0.0, -7.5, 0.0)

	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mesh.material = mat
	p.mesh = mesh

	add_child(p)
	p.global_position = world_pos
	p.emitting = true

	var cleanup := get_tree().create_timer(lifetime + 0.35)
	cleanup.timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free()
	)
