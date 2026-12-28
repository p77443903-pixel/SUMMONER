class_name ArenaBuilder
extends RefCounted
## Constructs each of the 5 stylized 56m Dimensional Arenas with cover props, sightlines, and boundary walls.


static func build_arena(root: Node3D, data: Dictionary) -> void:
	for child: Node in root.get_children():
		child.queue_free()

	var aid: String = data["id"] as String
	var radius: float = float(data["radius"])
	var is_circle: bool = (data["shape"] as String) == "circle"

	var m_floor := _toon(data["floor_color"] as Color, data["floor_shadow"] as Color, Color.BLACK, 0.0, 0.06)
	var m_trim := _toon(data["trim_color"] as Color, (data["trim_color"] as Color).darkened(0.35), data["trim_color"] as Color, 0.16, 0.18)
	var m_acc := _toon(data["accent_color"] as Color, (data["accent_color"] as Color).darkened(0.42), data["accent_color"] as Color, 1.05, 0.35)

	# Arena Floor + solid collision.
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
		cm.bottom_radius = radius * 0.86
		cm.height = 2.0
		cm.radial_segments = 48
		f_mesh.mesh = cm
		var cs := CylinderShape3D.new()
		cs.radius = radius
		cs.height = 2.0
		f_col.shape = cs
	else:
		var bm := BoxMesh.new()
		bm.size = Vector3(radius * 2.0, 2.0, radius * 2.0)
		f_mesh.mesh = bm
		var bs := BoxShape3D.new()
		bs.size = Vector3(radius * 2.0, 2.0, radius * 2.0)
		f_col.shape = bs
	f_mesh.position = Vector3(0.0, -1.0, 0.0)
	f_mesh.material_override = m_floor
	f_col.position = Vector3(0.0, -1.0, 0.0)
	floor_body.add_child(f_mesh)
	floor_body.add_child(f_col)

	# Center landmark ring for combat readability across all arenas.
	_torus(root, Vector3(0.0, 0.05, 0.0), 7.2, 0.28, m_acc)
	_torus(root, Vector3(0.0, 0.04, 0.0), 15.5, 0.22, m_trim)

	# Invisible boundary wall so players & mobs never fall off the arena.
	_build_boundary(root, radius - 0.5, is_circle)

	# Theme-specific modular cover props, silhouettes & atmospheric details.
	match aid:
		"heaven_kingdom":
			_build_heaven_kingdom(root, radius, m_floor, m_trim, m_acc)
		"dark_haunted_world":
			_build_dark_haunted_world(root, radius, m_trim, m_acc)
		"shadow_guild":
			_build_shadow_guild(root, radius, m_floor, m_trim, m_acc)
		"military_forest":
			_build_military_forest(root, radius, m_trim, m_acc)
		"ancient_temple":
			_build_ancient_temple(root, radius, m_floor, m_trim, m_acc)


static func _build_heaven_kingdom(root: Node3D, radius: float, m_marble: ShaderMaterial, m_gold: ShaderMaterial, m_cyan: ShaderMaterial) -> void:
	# Outer golden floating rim.
	_torus(root, Vector3(0.0, 0.06, 0.0), radius - 0.5, 0.45, m_gold)
	# 4 monumental floating crystal pillars framing the duel courtyard.
	for corner: Vector2 in [Vector2(-15, -15), Vector2(15, -15), Vector2(-15, 15), Vector2(15, 15)]:
		var p_body := _static_cyl(root, Vector3(corner.x, 3.2, corner.y), 1.1, 1.35, 6.4, 10, m_marble)
		_box(p_body, Vector3(0.0, 3.35, 0.0), Vector3(2.8, 0.5, 2.8), m_gold)
		var cry := _crystal(root, Vector3(corner.x, 8.2, corner.y), 0.95, 2.6, m_cyan)
		cry.set_script(load("res://scenes/arenas/floating_crystal.gd"))
	# 4 outer levitating sky obelisks beyond the rim.
	for ang_deg: float in [0.0, 90.0, 180.0, 270.0]:
		var rad: float = deg_to_rad(ang_deg + 45.0)
		var sc := _crystal(root, Vector3(cos(rad) * 34.0, 7.5, sin(rad) * 34.0), 1.4, 3.8, m_cyan)
		sc.set_script(load("res://scenes/arenas/floating_crystal.gd"))


static func _build_dark_haunted_world(root: Node3D, radius: float, m_purple: ShaderMaterial, m_teal: ShaderMaterial) -> void:
	var m_dead := _toon(Color(0.14, 0.12, 0.18), Color(0.08, 0.06, 0.12), Color.BLACK, 0.0, 0.18)
	var m_stone := _toon(Color(0.32, 0.34, 0.40), Color(0.18, 0.18, 0.28), Color.BLACK, 0.0, 0.14)
	# Perimeter dead twisted trees.
	for i: int in range(8):
		var ang: float = (float(i) / 8.0) * TAU + 0.35
		var pos := Vector3(cos(ang) * (radius - 4.5), 0.0, sin(ang) * (radius - 4.5))
		var tree := CorruptedTree.new()
		tree.tree_scale = 1.15
		tree.position = pos
		tree.rotation.y = ang
		root.add_child(tree)
	# Spectral glowing gravestones for tactical cover.
	for gp: Vector3 in [
		Vector3(-9.5, 0.0, 3.5), Vector3(9.5, 0.0, 3.5),
		Vector3(-12.5, 0.0, -7.5), Vector3(12.5, 0.0, -7.5),
		Vector3(-6.0, 0.0, -14.0), Vector3(6.0, 0.0, -14.0),
	]:
		var st := _static_box(root, gp + Vector3(0.0, 1.15, 0.0), Vector3(1.5, 2.3, 0.52), m_stone)
		_box(st, Vector3(0.0, 0.25, 0.28), Vector3(0.55, 0.72, 0.08), m_teal)
		_box(st, Vector3(0.0, 1.25, 0.0), Vector3(1.1, 0.36, 0.54), m_purple)
	# Ambient eerie teal soul wisps floating upward.
	_add_embers(root, Vector3(0.0, 1.2, 0.0), Vector3(16.0, 0.8, 16.0), Color(0.32, 0.96, 0.86), 24)
	# Keep m_dead referenced cleanly for iron grave posts.
	for ang_deg: float in [0.0, 60.0, 120.0, 180.0, 240.0, 300.0]:
		var r: float = deg_to_rad(ang_deg)
		_static_cyl(root, Vector3(cos(r) * (radius - 1.2), 1.4, sin(r) * (radius - 1.2)), 0.22, 0.28, 2.8, 6, m_dead)


static func _build_shadow_guild(root: Node3D, radius: float, m_slate: ShaderMaterial, m_crimson: ShaderMaterial, m_glow: ShaderMaterial) -> void:
	var m_dark := _toon(Color(0.09, 0.10, 0.15), Color(0.05, 0.06, 0.10), Color.BLACK, 0.0, 0.24)
	# Perimeter low Japanese rooftop parapets.
	for p_info: Array in [
		[Vector3(0, 0.9, -radius + 0.8), Vector3(radius * 2.0, 1.8, 1.6)],
		[Vector3(0, 0.9, radius - 0.8), Vector3(radius * 2.0, 1.8, 1.6)],
		[Vector3(-radius + 0.8, 0.9, 0), Vector3(1.6, 1.8, radius * 2.0)],
		[Vector3(radius - 0.8, 0.9, 0), Vector3(1.6, 1.8, radius * 2.0)],
	]:
		_static_box(root, p_info[0] as Vector3, p_info[1] as Vector3, m_slate)
	# 4 corner ninja keep pillars + crimson hanging lanterns!
	for c: Vector2 in [Vector2(-15, -14), Vector2(15, -14), Vector2(-15, 14), Vector2(15, 14)]:
		var pillar := _static_box(root, Vector3(c.x, 3.6, c.y), Vector3(1.8, 7.2, 1.8), m_dark)
		_box(pillar, Vector3(0.0, 3.7, 0.0), Vector3(4.2, 0.48, 4.2), m_crimson)
		_sphere(root, Vector3(c.x * 0.88, 3.4, c.y * 0.88), 0.56, Vector3(0.85, 1.25, 0.85), m_glow)
	# Low stealth cover screens in courtyard flanks.
	for sc_pos: Vector3 in [Vector3(-8.5, 1.1, 2.0), Vector3(8.5, 1.1, 2.0)]:
		_static_box(root, sc_pos, Vector3(4.6, 2.2, 0.6), m_dark)
		_box(root, sc_pos + Vector3(0.0, 1.15, 0.0), Vector3(4.9, 0.24, 0.72), m_crimson)
	# Glowing moonlit crimson ember petals drifting.
	_add_embers(root, Vector3(0.0, 3.0, 0.0), Vector3(18.0, 1.2, 18.0), Color(1.0, 0.26, 0.34), 20)


static func _build_military_forest(root: Node3D, radius: float, m_tan: ShaderMaterial, m_amber: ShaderMaterial) -> void:
	var m_crate := _toon(Color(0.32, 0.36, 0.28), Color(0.18, 0.22, 0.16), Color.BLACK, 0.0, 0.10)
	var m_sand := _toon(Color(0.58, 0.52, 0.38), Color(0.34, 0.30, 0.24), Color.BLACK, 0.0, 0.08)
	# Pine trees framing the tactical forest clearing.
	for i: int in range(12):
		var ang: float = (float(i) / 12.0) * TAU
		var px: float = clampf(cos(ang) * (radius - 2.6), -radius + 3.0, radius - 3.0)
		var pz: float = clampf(sin(ang) * (radius - 2.6), -radius + 3.0, radius - 3.0)
		var tree := FantasyTree.new()
		tree.variant = FantasyTree.Variant.ALPINE
		tree.tree_scale = 1.12
		tree.position = Vector3(px, 0.0, pz)
		root.add_child(tree)
	# Sandbag bunker barricades for Vance's ranged tactical cover!
	for bp: Array in [
		[Vector3(-8.5, 0.65, 5.5), 0.2],
		[Vector3(8.5, 0.65, 5.5), -0.2],
		[Vector3(0.0, 0.65, -6.0), 0.0],
	]:
		var bunker := _static_box(root, bp[0] as Vector3, Vector3(4.8, 1.3, 1.25), m_sand)
		bunker.rotation.y = float(bp[1])
		_box(bunker, Vector3(0.0, 0.72, 0.0), Vector3(4.2, 0.42, 0.95), m_tan)
	# Supply cover crates with hazard beacon trims.
	for cp: Vector3 in [Vector3(-13.0, 0.95, -5.0), Vector3(13.0, 0.95, -5.0), Vector3(-11.0, 0.95, -7.2)]:
		var cr := _static_box(root, cp, Vector3(2.2, 1.9, 2.2), m_crate)
		_box(cr, Vector3(0.0, 0.98, 0.0), Vector3(2.3, 0.16, 2.3), m_amber)


static func _build_ancient_temple(root: Node3D, radius: float, m_stone: ShaderMaterial, m_jade: ShaderMaterial, m_amber: ShaderMaterial) -> void:
	var m_roof := _toon(Color(0.24, 0.24, 0.30), Color(0.14, 0.14, 0.20), Color.BLACK, 0.0, 0.18)
	# Pagoda courtyard corner pillars with tiered eaves.
	for c: Vector2 in [Vector2(-15.5, -14.5), Vector2(15.5, -14.5), Vector2(-15.5, 14.5), Vector2(15.5, 14.5)]:
		var p := _static_cyl(root, Vector3(c.x, 3.6, c.y), 0.85, 1.0, 7.2, 10, m_jade)
		_box(p, Vector3(0.0, 3.7, 0.0), Vector3(3.8, 0.45, 3.8), m_roof)
		_box(p, Vector3(0.0, 4.3, 0.0), Vector3(2.6, 0.40, 2.6), m_amber)
	# Glowing amber/jade temple braziers framing the central duel ring.
	for bz: Vector3 in [Vector3(-8.5, 0.0, 0.0), Vector3(8.5, 0.0, 0.0), Vector3(-8.5, 0.0, -11.5), Vector3(8.5, 0.0, -11.5)]:
		_static_box(root, bz + Vector3(0.0, 0.85, 0.0), Vector3(1.2, 1.7, 1.2), m_stone)
		_crystal(root, bz + Vector3(0.0, 2.25, 0.0), 0.45, 1.15, m_amber)
	# Grand sunset temple arch silhouette on north edge.
	_static_box(root, Vector3(-6.0, 4.0, -radius + 2.5), Vector3(2.0, 8.0, 2.0), m_stone)
	_static_box(root, Vector3(6.0, 4.0, -radius + 2.5), Vector3(2.0, 8.0, 2.0), m_stone)
	_box(root, Vector3(0.0, 8.2, -radius + 2.5), Vector3(17.5, 1.3, 2.8), m_jade)
	_box(root, Vector3(0.0, 9.4, -radius + 2.5), Vector3(19.0, 0.7, 3.4), m_roof)
	_add_embers(root, Vector3(0.0, 2.0, 0.0), Vector3(15.0, 0.8, 15.0), Color(1.0, 0.68, 0.24), 18)


static func _build_boundary(root: Node3D, radius: float, is_circle: bool) -> void:
	var b := StaticBody3D.new()
	b.name = "ArenaBoundary"
	b.collision_layer = 1
	b.collision_mask = 0
	root.add_child(b)
	if is_circle:
		var segs: int = 24
		var seg_len: float = (TAU * radius / float(segs)) + 1.2
		for i: int in range(segs):
			var a: float = (float(i) / float(segs)) * TAU
			var col := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(seg_len, 18.0, 1.5)
			col.shape = bs
			col.position = Vector3(cos(a) * radius, 7.0, sin(a) * radius)
			col.rotation.y = -a + PI * 0.5
			b.add_child(col)
	else:
		for wall: Array in [
			[Vector3(0, 7, -radius), Vector3(radius * 2.1, 18, 1.5)],
			[Vector3(0, 7, radius), Vector3(radius * 2.1, 18, 1.5)],
			[Vector3(-radius, 7, 0), Vector3(1.5, 18, radius * 2.1)],
			[Vector3(radius, 7, 0), Vector3(1.5, 18, radius * 2.1)],
		]:
			var col := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = wall[1] as Vector3
			col.shape = bs
			col.position = wall[0] as Vector3
			b.add_child(col)


static func _toon(albedo: Color, shadow: Color, emit: Color, energy: float, rim: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/toon_cel.gdshader") as Shader
	m.set_shader_parameter("albedo_color", albedo)
	m.set_shader_parameter("shadow_tint", shadow)
	m.set_shader_parameter("emission_color", emit)
	m.set_shader_parameter("emission_energy", energy)
	m.set_shader_parameter("rim_strength", rim)
	return m


static func _box(parent: Node3D, pos: Vector3, sz: Vector3, mat: ShaderMaterial) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _static_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: ShaderMaterial) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.position = pos
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	col.shape = bs
	sb.add_child(col)
	_box(sb, Vector3.ZERO, sz, mat)
	parent.add_child(sb)
	return sb


static func _static_cyl(parent: Node3D, pos: Vector3, top_r: float, bot_r: float, h: float, segs: int, mat: ShaderMaterial) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.position = pos
	var col := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = bot_r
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


static func _torus(parent: Node3D, pos: Vector3, r: float, tube: float, mat: ShaderMaterial) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r - tube
	tm.outer_radius = r + tube
	tm.rings = 40
	tm.ring_segments = 6
	mi.mesh = tm
	mi.position = pos
	mi.scale = Vector3(1.0, 0.20, 1.0)
	mi.material_override = mat
	parent.add_child(mi)


static func _sphere(parent: Node3D, pos: Vector3, r: float, sc: Vector3, mat: ShaderMaterial) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 8
	sm.rings = 6
	mi.mesh = sm
	mi.position = pos
	mi.scale = sc
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _crystal(parent: Node3D, pos: Vector3, r: float, h: float, mat: ShaderMaterial) -> MeshInstance3D:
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


static func _add_embers(parent: Node3D, pos: Vector3, extents: Vector3, col: Color, amount: int) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 3.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 24.0
	p.gravity = Vector3(0.0, 0.45, 0.0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.2
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.20, 0.20, 0.20)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mesh.material = mat
	p.mesh = mesh
	p.position = pos
	p.emitting = true
	parent.add_child(p)
