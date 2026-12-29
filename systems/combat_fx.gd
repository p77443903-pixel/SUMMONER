class_name CombatFX
extends RefCounted
## Stateless builders for combat meshes, decals, particles and dash afterimages.


## Flat crescent in the XZ plane, centred on +Z. Tips are thin, the belly is thick.
static func crescent_mesh(radius: float, thickness: float, arc: float, segments: int = 24) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	for i: int in range(segments + 1):
		var t: float = float(i) / float(segments)
		var a: float = lerpf(-arc * 0.5, arc * 0.5, t)
		var dir := Vector3(sin(a), 0.0, cos(a))
		var width: float = thickness * sin(t * PI * 0.86 + 0.14)
		verts.append(dir * (radius - width))
		uvs.append(Vector2(t, 0.0))
		verts.append(dir * radius)
		uvs.append(Vector2(t, 1.0))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	return mesh


static func shader_material(path: String, params: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(path) as Shader
	for key: String in params:
		mat.set_shader_parameter(key, params[key])
	return mat


## Expanding (or, with `hold`, persistent) glowing ground decal.
static func ground_fx(parent: Node3D, pos: Vector3, radius: float, color: Color, duration: float, swirl: float = 0.0, hold: bool = false) -> MeshInstance3D:
	var mat := shader_material("res://assets/shaders/ground_fx.gdshader", {"fx_color": color, "fade": 1.0, "swirl": swirl})
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	var mi := MeshInstance3D.new()
	mi.name = "GroundFX"
	mi.mesh = plane
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = pos + Vector3(0.0, 0.16, 0.0)
	if not hold:
		mi.scale = Vector3(0.15, 1.0, 0.15)
		var tw := mi.create_tween().set_parallel(true)
		tw.tween_property(mi, "scale", Vector3.ONE, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(mat, "shader_parameter/fade", 0.0, duration).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(mi.queue_free)
	return mi


static func _particle_material(additive: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return mat


static func _burst(parent: Node3D, pos: Vector3, color: Color, amount: int, lifetime: float, mesh: PrimitiveMesh, additive: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.94
	p.amount = amount
	p.lifetime = lifetime
	mesh.material = _particle_material(additive)
	p.mesh = mesh
	var ramp := Gradient.new()
	ramp.set_color(0, color)
	ramp.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = ramp
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	parent.get_tree().create_timer(lifetime + 0.3).timeout.connect(p.queue_free)
	return p


## Streak sparks thrown along the direction of the blow.
static func sparks(parent: Node3D, pos: Vector3, dir: Vector3, color: Color, amount: int = 16) -> CPUParticles3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.05, 0.42, 0.05)
	var p := _burst(parent, pos, color.lightened(0.25), amount, 0.28, mesh, true)
	p.direction = (dir + Vector3(0.0, 0.35, 0.0)).normalized()
	p.spread = 34.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 13.0
	p.gravity = Vector3(0.0, -14.0, 0.0)
	p.particle_flag_align_y = true
	return p


## Vesper's soul wisps: drift with the blow, then float upward.
static func souls(parent: Node3D, pos: Vector3, dir: Vector3, amount: int = 10) -> CPUParticles3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.11
	mesh.height = 0.3
	mesh.radial_segments = 6
	mesh.rings = 3
	var p := _burst(parent, pos, Color(0.45, 1.0, 0.92), amount, 0.75, mesh, true)
	p.direction = dir
	p.spread = 55.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.4
	p.damping_min = 2.0
	p.damping_max = 3.5
	p.gravity = Vector3(0.0, 3.2, 0.0)
	return p


## Flat ring of soft dust for jumps and landings.
static func dust(parent: Node3D, pos: Vector3, strength: float = 1.0) -> CPUParticles3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.24
	mesh.radial_segments = 8
	mesh.rings = 4
	var p := _burst(parent, pos, Color(0.80, 0.76, 0.70, 0.62), int(10.0 + 8.0 * strength), 0.45, mesh, false)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.25
	p.direction = Vector3(1.0, 0.0, 0.0)
	p.spread = 180.0
	p.flatness = 0.92
	p.initial_velocity_min = 1.6 * strength
	p.initial_velocity_max = 3.4 * strength
	p.damping_min = 5.0
	p.damping_max = 7.0
	p.gravity = Vector3(0.0, 0.5, 0.0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5 * strength
	return p


## Fading translucent copy of the Champion model left behind by a dash.
static func afterimage(parent: Node3D, model: Node3D, color: Color, life: float = 0.28) -> Node3D:
	var ghost := model.duplicate(0) as Node3D
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(color.r, color.g, color.b, 0.42)
	for node: Node in ghost.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.name = "Afterimage"
	parent.add_child(ghost)
	ghost.global_transform = model.global_transform
	var tw := ghost.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, life)
	tw.tween_callback(ghost.queue_free)
	return ghost
