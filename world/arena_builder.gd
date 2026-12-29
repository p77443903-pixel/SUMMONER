class_name ArenaBuilder
extends RefCounted
## Orchestrates all 5 220m x 220m anime-inspired battle royale arenas with shared
## MultiMesh instancing, tactical towers/tunnels/bridges/ramps/waterfalls, loot chests,
## and solid Box/Cylinder collision proxies (Layer 1) matching visuals 1:1.


static func build_arena(root: Node3D, data: Dictionary) -> void:
	for child: Node in root.get_children():
		root.remove_child(child)
		child.queue_free()

	var aid: String = data["id"] as String
	var radius: float = float(data["radius"])
	var is_circle: bool = (data["shape"] as String) == "circle"

	# MODULE 01 PASS 1: procedural PBR material pipeline for arena floor/trim/accent surfaces.
	# Weathered temple stone (world-space tiled), burnished gold filigree trim and emissive
	# sapphire rune accents replace flat untextured "plastic" surfaces while keeping all
	# existing realm geometry/collision untouched. (ArenaBuilder.toon() stays for props/tests.)
	var rune_tint: Color = (data["accent_color"] as Color) * 0.9
	var m_floor := PBRMaterialFactory.create(PBRMaterialFactory.TEMPLE_STONE, {
		"base_color": (data["floor_color"] as Color).lightened(0.12),
		"accent_color": (data["floor_shadow"] as Color).darkened(0.18),
		"emissive_color": rune_tint,
		"emissive_energy": 0.50,
		"world_xz": true,
		"tile_scale": 0.30,
		"bump_strength": 0.72,
	})
	var m_trim := PBRMaterialFactory.create(PBRMaterialFactory.ROYAL_GOLD, {
		"base_color": data["trim_color"] as Color,
		"accent_color": (data["trim_color"] as Color).lightened(0.55),
		"tile_scale": 2.6,
		"bump_strength": 0.50,
	})
	var m_acc := PBRMaterialFactory.create(PBRMaterialFactory.DIVINE_SAPPHIRE, {
		"base_color": (data["accent_color"] as Color).darkened(0.12),
		"accent_color": (data["accent_color"] as Color).lightened(0.25),
		"emissive_color": data["accent_color"] as Color,
		"emissive_energy": 1.35,
		"tile_scale": 2.8,
	})

	# Solid 400x400 Arena Floor (Layer 1 = World).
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
		cm.bottom_radius = radius * 0.90
		cm.height = 3.0
		cm.radial_segments = 64
		f_mesh.mesh = cm
		var cs := CylinderShape3D.new()
		cs.radius = radius
		cs.height = 3.0
		f_col.shape = cs
	else:
		var bm := BoxMesh.new()
		bm.size = Vector3(radius * 2.0, 3.0, radius * 2.0)
		f_mesh.mesh = bm
		var bs := BoxShape3D.new()
		bs.size = Vector3(radius * 2.0, 3.0, radius * 2.0)
		f_col.shape = bs
	f_mesh.position = Vector3(0.0, -1.5, 0.0)
	f_mesh.material_override = m_floor
	f_col.position = Vector3(0.0, -1.5, 0.0)
	floor_body.add_child(f_mesh)
	floor_body.add_child(f_col)

	# Macro tactical sightline rings (hot-drop 26m, mid-ring 64m, compound ring 118m, outer 162m).
	torus(root, Vector3(0.0, 0.05, 0.0), 26.0, 0.34, m_acc)
	torus(root, Vector3(0.0, 0.04, 0.0), 64.0, 0.32, m_trim)
	torus(root, Vector3(0.0, 0.04, 0.0), 118.0, 0.36, m_trim)
	torus(root, Vector3(0.0, 0.04, 0.0), 162.0, 0.32, m_trim)

	# Physical outer boundary wall (visual shrinking Playzone is handled authoritatively by PlayzoneManager).
	build_physical_boundary(root, radius - 0.8, is_circle)

	# Build each handcrafted 400x400 realm.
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


static func build_physical_boundary(root: Node3D, radius: float, is_circle: bool) -> void:
	var b := StaticBody3D.new()
	b.name = "ArenaBoundary"
	b.collision_layer = 1
	b.collision_mask = 0
	root.add_child(b)
	if is_circle:
		var segs: int = 32
		var seg_len: float = (TAU * radius / float(segs)) + 2.0
		for i: int in range(segs):
			var a: float = (float(i) / float(segs)) * TAU
			var col_s := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(seg_len, 24.0, 2.0)
			col_s.shape = bs
			col_s.position = Vector3(cos(a) * radius, 10.0, sin(a) * radius)
			col_s.rotation.y = -a + PI * 0.5
			b.add_child(col_s)
	else:
		var side: float = radius * 2.0
		for w: Array in [
			[Vector3(0, 10.0, -radius), Vector3(side + 2.0, 24.0, 2.0)],
			[Vector3(0, 10.0, radius), Vector3(side + 2.0, 24.0, 2.0)],
			[Vector3(-radius, 10.0, 0), Vector3(2.0, 24.0, side + 2.0)],
			[Vector3(radius, 10.0, 0), Vector3(2.0, 24.0, side + 2.0)],
		]:
			var col_s := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = w[1] as Vector3
			col_s.shape = bs
			col_s.position = w[0] as Vector3
			b.add_child(col_s)


# =========================================================================
# SHARED MATERIALS & GEOMETRY HELPERS
# =========================================================================

static var _shared_detail_noise: NoiseTexture2D


static func _get_detail_noise() -> NoiseTexture2D:
	## Single shared tileable PBR-style detail noise (stone grain / cracks / weathering) reused
	## across every realm floor & pillar material -- avoids generating a NoiseTexture2D per
	## material instance, which is the expensive part on Android (Godot 4 Mobile/Compatibility safe).
	if _shared_detail_noise == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 0.045
		noise.fractal_octaves = 3
		var tex := NoiseTexture2D.new()
		tex.seamless = true
		tex.width = 256
		tex.height = 256
		tex.noise = noise
		_shared_detail_noise = tex
	return _shared_detail_noise


static func toon(
	albedo: Color,
	shadow: Color,
	emit: Color,
	energy: float,
	rim: float,
	spec_strength: float = 0.14,
	spec_size: float = 0.14,
	spec_col: Color = Color(1.0, 0.98, 0.92)
) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/toon_cel.gdshader") as Shader
	m.set_shader_parameter("albedo_color", albedo)
	m.set_shader_parameter("shadow_tint", shadow)
	m.set_shader_parameter("emission_color", emit)
	m.set_shader_parameter("emission_energy", energy)
	m.set_shader_parameter("rim_strength", rim)
	m.set_shader_parameter("specular_strength", spec_strength)
	m.set_shader_parameter("specular_size", spec_size)
	m.set_shader_parameter("specular_color", spec_col)
	return m


static func toon_detailed(
	albedo: Color,
	shadow: Color,
	emit: Color,
	energy: float,
	rim: float,
	spec_strength: float = 0.14,
	spec_size: float = 0.14,
	spec_col: Color = Color(1.0, 0.98, 0.92),
	detail_strength: float = 0.26,
	crack_strength: float = 0.0,
	rune_color: Color = Color.BLACK,
	rune_strength: float = 0.0,
	detail_scale: float = 0.65
) -> ShaderMaterial:
	## Phase 1 "realistic-game polish" ground/pillar material: identical cel lighting model as
	## toon(), plus procedural NoiseTexture2D-driven surface grain, optional crack veins, and
	## optional emissive realm-rune veins -- replacing flat plastic floors/pillars with readable
	## stone-tile surface variation while staying inside the same mobile-safe toon shader.
	var m := toon(albedo, shadow, emit, energy, rim, spec_strength, spec_size, spec_col)
	m.set_shader_parameter("detail_noise", _get_detail_noise())
	m.set_shader_parameter("detail_strength", detail_strength)
	m.set_shader_parameter("detail_scale", detail_scale)
	m.set_shader_parameter("crack_strength", crack_strength)
	m.set_shader_parameter("emissive_rune_color", rune_color)
	m.set_shader_parameter("emissive_rune_strength", rune_strength)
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
	cs.radius = top_r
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
	## Exact flush-aligned walkable ramp connecting p_low to p_high (slope <= 28 deg).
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
	var sz := Vector3(width, thickness, run_len + 0.20)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	col.shape = bs
	sb.add_child(col)
	box(sb, Vector3.ZERO, sz, mat)
	parent.add_child(sb)
	return sb


static func build_bridge(parent: Node3D, p_start: Vector3, p_end: Vector3, width: float, deck_mat: Material, rail_mat: Material) -> StaticBody3D:
	var b := static_ramp(parent, p_start, p_end, width, 0.55, deck_mat)
	b.set_meta("is_bridge", true)
	var run_len: float = p_start.distance_to(p_end)
	box(b, Vector3(-width * 0.5 + 0.16, 0.65, 0.0), Vector3(0.32, 0.72, run_len), rail_mat)
	box(b, Vector3(width * 0.5 - 0.16, 0.65, 0.0), Vector3(0.32, 0.72, run_len), rail_mat)
	return b


static func build_watchtower(parent: Node3D, pos: Vector3, h: float, width: float, body_mat: Material, trim_mat: Material, ramp_dir: Vector3, with_roof: bool = true) -> StaticBody3D:
	## Elevated tactical tower with 4 corner support pillars, solid walkable deck, roof, and flush ramp.
	var deck := static_box(parent, pos + Vector3(0.0, h - 0.35, 0.0), Vector3(width, 0.7, width), body_mat)
	deck.set_meta("is_high_ground", true)
	box(deck, Vector3(0.0, 0.42, 0.0), Vector3(width + 0.4, 0.22, width + 0.4), trim_mat)
	var half: float = width * 0.5 - 0.45
	for sx: float in [-half, half]:
		for sz: float in [-half, half]:
			static_box(parent, pos + Vector3(sx, (h - 0.7) * 0.5, sz), Vector3(0.75, h - 0.7, 0.75), body_mat)
			if with_roof:
				box(parent, pos + Vector3(sx, h + 1.85, sz), Vector3(0.45, 3.7, 0.45), trim_mat)
	if with_roof:
		box(parent, pos + Vector3(0.0, h + 3.85, 0.0), Vector3(width + 2.2, 0.55, width + 2.2), trim_mat)
	# Walkable ramp descending smoothly to ground (slope ~22 deg).
	var rd: Vector3 = ramp_dir.normalized()
	var ramp_len: float = h * 2.45
	var p_high: Vector3 = pos + rd * (width * 0.5) + Vector3(0.0, h, 0.0)
	var p_low: Vector3 = pos + rd * (width * 0.5 + ramp_len)
	static_ramp(parent, p_low, p_high, minf(3.6, width * 0.5), 0.5, body_mat)
	return deck


static func build_arch_tunnel(parent: Node3D, pos: Vector3, length: float, width: float, height: float, yaw: float, wall_mat: Material, trim_mat: Material) -> Node3D:
	## Concealed tactical passage / underground-style tunnel with solid side walls & walkable top roof.
	var grp := Node3D.new()
	grp.name = "TacticalPassage"
	grp.set_meta("is_passage", true)
	grp.position = pos
	grp.rotation.y = yaw
	parent.add_child(grp)
	static_box(grp, Vector3(-width * 0.5, height * 0.5, 0.0), Vector3(1.2, height, length), wall_mat)
	static_box(grp, Vector3(width * 0.5, height * 0.5, 0.0), Vector3(1.2, height, length), wall_mat)
	static_box(grp, Vector3(0.0, height + 0.45, 0.0), Vector3(width + 1.6, 0.9, length), wall_mat)
	box(grp, Vector3(0.0, height + 0.95, 0.0), Vector3(width + 2.0, 0.25, length + 0.3), trim_mat)
	return grp


static func build_waterfall(parent: Node3D, pos: Vector3, width: float, height: float, col: Color, yaw: float = 0.0) -> void:
	var wf := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, height, 0.35)
	wf.mesh = bm
	wf.position = pos + Vector3(0.0, height * 0.5, 0.0)
	wf.rotation.y = yaw
	wf.material_override = unshaded(col, 0.62)
	wf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(wf)
	add_particles(parent, pos + Vector3(0.0, 0.8, 0.0), Vector3(width * 0.5, 0.5, 1.5), col.lightened(0.35), 14, Vector3.UP, Vector3(0.0, 0.8, 0.0), 0.6, 1.6, 2.2, 0.55)


static func spawn_loot_chest(parent: Node3D, pos: Vector3, accent_col: Color, c_type: String = "supply_crate", seed_val: int = 0) -> ArenaLootChest:
	var chest := ArenaLootChest.new()
	chest.name = "LootChest"
	chest.set_meta("is_loot_chest", true)
	chest.position = pos
	parent.add_child(chest)
	chest.setup(accent_col, c_type, seed_val)
	return chest


static func spawn_trap(parent: Node3D, pos: Vector3, kind: String, col: Color, dmg: float = 22.0) -> ArenaTrap:
	var trap := ArenaTrap.new()
	trap.name = "ArenaTrap_" + kind
	trap.set_meta("is_trap", true)
	trap.position = pos
	parent.add_child(trap)
	trap.setup(kind, col, dmg)
	return trap


static func spawn_wildlife(parent: Node3D, kind: String, body_col: Color, acc_col: Color, center: Vector3, radius: float, phase: float) -> ArenaWildlife:
	var w := ArenaWildlife.new()
	w.name = "Wildlife_" + kind
	parent.add_child(w)
	w.setup(kind, body_col, acc_col, center, radius, phase)
	return w


static func build_enterable_house(parent: Node3D, pos: Vector3, sz: Vector3, yaw: float, wall_mat: Material, roof_mat: Material, trim_mat: Material) -> Node3D:
	## Enterable low-poly building/warehouse with wide front & back doorways, solid walls, and roof.
	var grp := Node3D.new()
	grp.name = "EnterableBuilding"
	grp.set_meta("is_building", true)
	grp.position = pos
	grp.rotation.y = yaw
	parent.add_child(grp)
	var hw: float = sz.x * 0.5
	var hd: float = sz.z * 0.5
	var t: float = 0.7
	var door_w: float = minf(4.6, sz.x * 0.34)
	var seg_w: float = maxf(1.2, (sz.x - door_w) * 0.5)
	# Solid side walls.
	static_box(grp, Vector3(-hw, sz.y * 0.5, 0.0), Vector3(t, sz.y, sz.z), wall_mat)
	static_box(grp, Vector3(hw, sz.y * 0.5, 0.0), Vector3(t, sz.y, sz.z), wall_mat)
	# Front & back walls split around wide doorway.
	for sz_sign: float in [-1.0, 1.0]:
		static_box(grp, Vector3(-(door_w + seg_w) * 0.5, sz.y * 0.5, sz_sign * hd), Vector3(seg_w, sz.y, t), wall_mat)
		static_box(grp, Vector3((door_w + seg_w) * 0.5, sz.y * 0.5, sz_sign * hd), Vector3(seg_w, sz.y, t), wall_mat)
		box(grp, Vector3(0.0, sz.y - 0.55, sz_sign * hd), Vector3(door_w + 0.4, 1.1, t + 0.15), trim_mat)
	# Raised interior floor slab & roof overhang.
	box(grp, Vector3(0.0, 0.10, 0.0), Vector3(sz.x, 0.20, sz.z), wall_mat)
	static_box(grp, Vector3(0.0, sz.y + 0.4, 0.0), Vector3(sz.x + 1.8, 0.8, sz.z + 1.8), roof_mat)
	box(grp, Vector3(0.0, sz.y + 0.92, 0.0), Vector3(sz.x + 2.2, 0.28, sz.z + 2.2), trim_mat)
	return grp


static func build_road_strip(parent: Node3D, p_start: Vector3, p_end: Vector3, width: float, mat: Material) -> MeshInstance3D:
	## Flat visual roadway / stone path connecting outer settlements to central landmark.
	var diff: Vector3 = p_end - p_start
	diff.y = 0.0
	var length: float = maxf(0.5, diff.length())
	var mid: Vector3 = (p_start + p_end) * 0.5
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, 0.08, length)
	mi.mesh = bm
	mi.position = Vector3(mid.x, 0.04, mid.z)
	mi.rotation.y = atan2(diff.x, diff.z)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("is_road", true)
	parent.add_child(mi)
	return mi


static func build_hill_mound(parent: Node3D, pos: Vector3, top_r: float, bot_r: float, h: float, mat: Material, trim_mat: Material) -> StaticBody3D:
	## Climbable tactical hill / cliff plateau with a gentle walkable ramp facing center.
	var mound := static_cyl(parent, Vector3(pos.x, h * 0.5, pos.z), top_r, bot_r, h, 12, mat)
	mound.set_meta("is_high_ground", true)
	torus(parent, Vector3(pos.x, h + 0.06, pos.z), top_r * 0.92, 0.24, trim_mat)
	var to_center := Vector3(-pos.x, 0.0, -pos.z)
	var dir: Vector3 = to_center.normalized() if to_center.length_squared() > 0.1 else Vector3.BACK
	var p_high: Vector3 = Vector3(pos.x, h, pos.z) + dir * (top_r - 0.6)
	var p_low: Vector3 = Vector3(pos.x, 0.0, pos.z) + dir * (bot_r + h * 1.4)
	static_ramp(parent, p_low, p_high, 4.6, 0.55, mat)
	return mound


static func waist_cover(parent: Node3D, pos: Vector3, sz: Vector3, yaw: float, mat: Material, trim_mat: Material) -> StaticBody3D:
	var sb := static_box(parent, Vector3(pos.x, sz.y * 0.5, pos.z), sz, mat, yaw)
	box(sb, Vector3(0.0, sz.y * 0.5 + 0.08, 0.0), Vector3(sz.x + 0.16, 0.16, sz.z + 0.16), trim_mat)
	return sb


static func torus(parent: Node3D, pos: Vector3, r: float, tube: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = maxf(0.1, r - tube)
	tm.outer_radius = r + tube
	tm.rings = 48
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


static func scatter_multimesh_cyls(parent: Node3D, transforms: Array[Transform3D], top_r: float, bot_r: float, h: float, segs: int, mat: Material) -> MultiMeshInstance3D:
	## Single-draw-call batched MultiMesh instancing for bamboo stalks, pine trunks/cones, or decorative pillars.
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = transforms.size()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	mm.mesh = cm
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.visibility_range_end = 290.0
	parent.add_child(mmi)
	return mmi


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
	p.visibility_range_end = 190.0
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * size
	mesh.material = unshaded(col, 0.90)
	p.mesh = mesh
	p.position = pos
	p.emitting = true
	parent.add_child(p)
