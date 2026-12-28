class_name ArenaBuilder
extends RefCounted
## Orchestrates all 5 handcrafted "Anime x BGMI" ~65x65 Dimensional Arenas,
## providing shared floor, glowing translucent Playzone Boundary rings, walkable ramps,
## tactical cover primitives, and lightweight GL-Compatibility ambient particle helpers.


static func build_arena(root: Node3D, data: Dictionary) -> void:
	for child: Node in root.get_children():
		root.remove_child(child)
		child.queue_free()

	var aid: String = data["id"] as String
	var radius: float = float(data["radius"])
	var is_circle: bool = (data["shape"] as String) == "circle"

	var m_floor := toon(data["floor_color"] as Color, data["floor_shadow"] as Color, Color.BLACK, 0.0, 0.06)
	var m_trim := toon(data["trim_color"] as Color, (data["trim_color"] as Color).darkened(0.35), data["trim_color"] as Color, 0.14, 0.18)
	var m_acc := toon(data["accent_color"] as Color, (data["accent_color"] as Color).darkened(0.42), data["accent_color"] as Color, 1.05, 0.35)
	var pz_col: Color = data.get("playzone_color", data["accent_color"] as Color) as Color

	# Solid Arena Floor (layer 1 = World for player & camera raycast collision).
	var floor_body := StaticBody3D.new()
	floor_body.name = "ArenaFloor"
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	root.add_child(floor_body)

	var f_mesh := MeshInstance3D.new()
	var f_col := CollisionShape3D.new()
	if is_circle:
		var cm := CylinderMesh.new()
		cm.top_radius = radius
		cm.bottom_radius = radius * 0.88
		cm.height = 2.4
		cm.radial_segments = 48
		f_mesh.mesh = cm
		var cs := CylinderShape3D.new()
		cs.radius = radius
		cs.height = 2.4
		f_col.shape = cs
	else:
		var bm := BoxMesh.new()
		bm.size = Vector3(radius * 2.0, 2.4, radius * 2.0)
		f_mesh.mesh = bm
		var bs := BoxShape3D.new()
		bs.size = Vector3(radius * 2.0, 2.4, radius * 2.0)
		f_col.shape = bs
	f_mesh.position = Vector3(0.0, -1.2, 0.0)
	f_mesh.material_override = m_floor
	f_col.position = Vector3(0.0, -1.2, 0.0)
	floor_body.add_child(f_mesh)
	floor_body.add_child(f_col)

	# Outer flanking guide ring & Playzone energy boundary wall.
	torus(root, Vector3(0.0, 0.04, 0.0), 14.5, 0.22, m_acc)
	torus(root, Vector3(0.0, 0.04, 0.0), 23.0, 0.20, m_trim)
	build_playzone_boundary(root, radius - 0.6, is_circle, pz_col)

	# Build each handcrafted realm.
	match aid:
		"heaven_kingdom":
			ArenaRealmsA.build_heaven_kingdom(root, radius, m_floor, m_trim, m_acc)
		"dark_haunted_world":
			ArenaRealmsA.build_dark_haunted_world(root, radius, m_trim, m_acc)
		"shadow_guild":
			ArenaRealmsA.build_shadow_guild(root, radius, m_floor, m_trim, m_acc)
		"military_forest":
			ArenaRealmsB.build_military_forest(root, radius, m_trim, m_acc)
		"ancient_temple":
			ArenaRealmsB.build_ancient_temple(root, radius, m_floor, m_trim, m_acc)


static func build_playzone_boundary(root: Node3D, radius: float, is_circle: bool, col: Color) -> void:
	# 1. Invisible physical boundary wall (Layer 1) so fighters never fall off.
	var b := StaticBody3D.new()
	b.name = "ArenaBoundary"
	b.collision_layer = 1
	b.collision_mask = 0
	root.add_child(b)

	# 2. Glowing translucent anime energy curtain visual!
	var wall_mat := unshaded(col, 0.16)
	var base_mat := unshaded(col.lightened(0.20), 0.78)
	var wall_h: float = 4.6

	if is_circle:
		var segs: int = 28
		var seg_len: float = (TAU * radius / float(segs)) + 1.1
		for i: int in range(segs):
			var a: float = (float(i) / float(segs)) * TAU
			var col_s := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(seg_len, 18.0, 1.4)
			col_s.shape = bs
			col_s.position = Vector3(cos(a) * radius, 7.0, sin(a) * radius)
			col_s.rotation.y = -a + PI * 0.5
			b.add_child(col_s)

		var curtain := MeshInstance3D.new()
		curtain.name = "PlayzoneEnergyWall"
		var cm := CylinderMesh.new()
		cm.top_radius = radius
		cm.bottom_radius = radius
		cm.height = wall_h
		cm.radial_segments = 48
		cm.cap_top = false
		cm.cap_bottom = false
		curtain.mesh = cm
		curtain.position = Vector3(0.0, wall_h * 0.5, 0.0)
		curtain.material_override = wall_mat
		curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(curtain)

		var rim_bot := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = radius - 0.35
		tm.outer_radius = radius + 0.35
		tm.rings = 48
		tm.ring_segments = 6
		rim_bot.mesh = tm
		rim_bot.position = Vector3(0.0, 0.14, 0.0)
		rim_bot.scale = Vector3(1.0, 0.32, 1.0)
		rim_bot.material_override = base_mat
		root.add_child(rim_bot)
	else:
		var side: float = radius * 2.0
		var walls: Array = [
			[Vector3(0, 0, -radius), Vector3(side, wall_h, 0.25), Vector3(side + 1.2, 18, 1.4)],
			[Vector3(0, 0, radius), Vector3(side, wall_h, 0.25), Vector3(side + 1.2, 18, 1.4)],
			[Vector3(-radius, 0, 0), Vector3(0.25, wall_h, side), Vector3(1.4, 18, side + 1.2)],
			[Vector3(radius, 0, 0), Vector3(0.25, wall_h, side), Vector3(1.4, 18, side + 1.2)],
		]
		for w: Array in walls:
			var wp: Vector3 = w[0] as Vector3
			var col_s := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = w[2] as Vector3
			col_s.shape = bs
			col_s.position = wp + Vector3(0, 7.0, 0)
			b.add_child(col_s)

			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = w[1] as Vector3
			mi.mesh = bm
			mi.position = wp + Vector3(0, wall_h * 0.5, 0)
			mi.material_override = wall_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)

			var edge := MeshInstance3D.new()
			var ebm := BoxMesh.new()
			var es: Vector3 = w[1] as Vector3
			ebm.size = Vector3(maxf(es.x, 0.55), 0.28, maxf(es.z, 0.55))
			edge.mesh = ebm
			edge.position = wp + Vector3(0, 0.14, 0)
			edge.material_override = base_mat
			root.add_child(edge)


# =========================================================================
# SHARED MODULAR GEOMETRY & COLLIDER HELPERS
# =========================================================================

static func toon(albedo: Color, shadow: Color, emit: Color, energy: float, rim: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/toon_cel.gdshader") as Shader
	m.set_shader_parameter("albedo_color", albedo)
	m.set_shader_parameter("shadow_tint", shadow)
	m.set_shader_parameter("emission_color", emit)
	m.set_shader_parameter("emission_energy", energy)
	m.set_shader_parameter("rim_strength", rim)
	return m


static func unshaded(col: Color, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func static_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, yaw: float = 0.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.position = pos
	sb.rotation.y = yaw
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	col.shape = bs
	sb.add_child(col)
	box(sb, Vector3.ZERO, sz, mat)
	parent.add_child(sb)
	return sb


static func static_cyl(parent: Node3D, pos: Vector3, top_r: float, bot_r: float, h: float, segs: int, mat: Material) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.position = pos
	var col := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = maxf(top_r, bot_r)
	cs.height = h
	col.shape = cs
	sb.add_child(col)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	sb.add_child(mi)
	parent.add_child(sb)
	return sb


static func static_ramp(parent: Node3D, p_low: Vector3, p_high: Vector3, width: float, thickness: float, mat: Material) -> StaticBody3D:
	## Exact flush-aligned walkable ramp connecting p_low to p_high (slope <= 28 deg recommended).
	var dir: Vector3 = p_high - p_low
	var run_len: float = dir.length()
	var mid: Vector3 = (p_low + p_high) * 0.5
	var basis := Basis.looking_at(dir.normalized(), Vector3.UP)
	var sb := StaticBody3D.new()
	sb.name = "WalkableRamp"
	sb.set_meta("is_ramp", true)
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.transform = Transform3D(basis, mid - basis.y * (thickness * 0.5))
	var sz := Vector3(width, thickness, run_len + 0.16)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	col.shape = bs
	sb.add_child(col)
	box(sb, Vector3.ZERO, sz, mat)
	parent.add_child(sb)
	return sb


static func waist_cover(parent: Node3D, pos: Vector3, sz: Vector3, yaw: float, mat: Material, trim_mat: Material) -> StaticBody3D:
	var sb := static_box(parent, Vector3(pos.x, sz.y * 0.5, pos.z), sz, mat, yaw)
	box(sb, Vector3(0.0, sz.y * 0.5 + 0.08, 0.0), Vector3(sz.x + 0.14, 0.16, sz.z + 0.14), trim_mat)
	return sb


static func torus(parent: Node3D, pos: Vector3, r: float, tube: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = maxf(0.1, r - tube)
	tm.outer_radius = r + tube
	tm.rings = 40
	tm.ring_segments = 6
	mi.mesh = tm
	mi.position = pos
	mi.scale = Vector3(1.0, 0.22, 1.0)
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func sphere(parent: Node3D, pos: Vector3, r: float, sc: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 10
	sm.rings = 6
	mi.mesh = sm
	mi.position = pos
	mi.scale = sc
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func crystal(parent: Node3D, pos: Vector3, r: float, h: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = h
	sm.radial_segments = 4
	sm.rings = 2
	mi.mesh = sm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func add_drifter(node: Node3D, bob_amp: float, bob_spd: float, rot_spd: float, drift_axis: Vector3 = Vector3.ZERO, drift_amp: float = 0.0, drift_spd: float = 0.2, phase: float = 0.0) -> void:
	var drifter := ArenaDrifter.new()
	drifter.bob_amplitude = bob_amp
	drifter.bob_speed = bob_spd
	drifter.rot_speed = rot_spd
	drifter.drift_axis = drift_axis
	drifter.drift_amplitude = drift_amp
	drifter.drift_speed = drift_spd
	drifter.phase_offset = phase
	drifter.position = node.position
	node.position = Vector3.ZERO
	var parent := node.get_parent()
	if parent != null:
		parent.remove_child(node)
		parent.add_child(drifter)
		drifter.add_child(node)


static func add_particles(parent: Node3D, pos: Vector3, extents: Vector3, col: Color, amount: int, dir: Vector3, grav: Vector3, spd_min: float, spd_max: float, life: float, size: float = 0.22) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = dir
	p.spread = 32.0
	p.gravity = grav
	p.initial_velocity_min = spd_min
	p.initial_velocity_max = spd_max
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * size
	mesh.material = unshaded(col, 0.92)
	p.mesh = mesh
	p.position = pos
	p.emitting = true
	parent.add_child(p)
