class_name ArenaRealmsB
extends RefCounted
## Handcrafted "Anime x BGMI" ~65x65 arena builders for:
## 4. Military Forest (SOLDIER's Realm — BGMI tactical warzone)
## 5. Ancient Temple (MARTIAL ARTIST's Realm — Sunset tournament monastery)


# =========================================================================
# 4. MILITARY FOREST — BGMI-Style Anime Warzone
# =========================================================================

static func build_military_forest(root: Node3D, radius: float, m_tan: ShaderMaterial, m_amber: ShaderMaterial) -> void:
	var m_concrete := ArenaBuilder.toon(Color(0.46, 0.47, 0.45), Color(0.26, 0.28, 0.30), Color.BLACK, 0.0, 0.10)
	var m_crate_olive := ArenaBuilder.toon(Color(0.30, 0.38, 0.24), Color(0.18, 0.22, 0.15), Color.BLACK, 0.0, 0.10)
	var m_sand := ArenaBuilder.toon(Color(0.62, 0.55, 0.40), Color(0.36, 0.32, 0.24), Color.BLACK, 0.0, 0.08)
	var m_metal := ArenaBuilder.toon(Color(0.30, 0.33, 0.36), Color(0.16, 0.18, 0.22), Color.BLACK, 0.0, 0.18)
	var m_apc := ArenaBuilder.toon(Color(0.28, 0.34, 0.26), Color(0.14, 0.18, 0.15), Color.BLACK, 0.0, 0.14)
	var m_crater := ArenaBuilder.toon(Color(0.18, 0.16, 0.14), Color(0.09, 0.08, 0.07), Color.BLACK, 0.0, 0.04)

	# Central Landmark: Ruined Concrete Command Bunker (walkable sniper roof at y = 2.8m!).
	ArenaBuilder.static_box(root, Vector3(0.0, 1.4, 0.0), Vector3(11.6, 2.8, 8.6), m_concrete)
	# Low concrete roof lip parapets (waist-high crouch-feel sniper cover on corners).
	ArenaBuilder.box(root, Vector3(-5.5, 3.15, 0.0), Vector3(0.55, 0.72, 8.6), m_concrete)
	ArenaBuilder.box(root, Vector3(5.5, 3.15, 0.0), Vector3(0.55, 0.72, 8.6), m_concrete)
	ArenaBuilder.box(root, Vector3(0.0, 3.15, -4.0), Vector3(11.6, 0.72, 0.55), m_amber)
	# 2 Walkable Metal Ramps (West & East sides) leading smoothly onto Bunker roof!
	ArenaBuilder.static_ramp(root, Vector3(-12.8, 0.0, 0.0), Vector3(-5.6, 2.8, 0.0), 3.2, 0.45, m_metal)
	ArenaBuilder.static_ramp(root, Vector3(12.8, 0.0, 0.0), Vector3(5.6, 2.8, 0.0), 3.2, 0.45, m_metal)

	# Secondary High-Ground: Elevated Tactical Overlook Platform (NW flank) with metal ramp!
	ArenaBuilder.static_box(root, Vector3(-19.5, 1.15, -8.5), Vector3(7.0, 2.3, 7.0), m_metal)
	ArenaBuilder.box(root, Vector3(-19.5, 2.35, -8.5), Vector3(7.2, 0.16, 7.2), m_amber)
	ArenaBuilder.static_ramp(root, Vector3(-19.5, 0.0, 0.8), Vector3(-19.5, 2.3, -5.0), 3.0, 0.40, m_metal)

	# Wrecked Low-Poly Armored Vehicle (APC) as mid-lane tactical cover (SE flank)!
	var apc := ArenaBuilder.static_box(root, Vector3(15.5, 1.0, 9.0), Vector3(5.8, 2.0, 2.9), m_apc, -0.45)
	var turret := ArenaBuilder.box(apc, Vector3(-0.3, 1.32, 0.0), Vector3(2.4, 0.82, 1.9), m_metal)
	turret.rotation.y = 0.35
	ArenaBuilder.box(turret, Vector3(2.1, 0.06, 0.0), Vector3(2.4, 0.24, 0.24), m_metal)
	for wx: float in [-1.9, 0.0, 1.9]:
		for wz: float in [-1.45, 1.45]:
			ArenaBuilder.box(apc, Vector3(wx, -0.58, wz), Vector3(1.1, 0.82, 0.42), m_crater)

	# Sandbag Barricades (waist-high tactical cover across lanes).
	for bp: Array in [
		[Vector3(-10.5, 0.0, 11.5), 0.22],
		[Vector3(10.5, 0.0, 11.5), -0.22],
		[Vector3(0.0, 0.0, 12.2), 0.0],
		[Vector3(-9.5, 0.0, -10.5), -0.18],
		[Vector3(9.5, 0.0, -10.5), 0.18],
	]:
		ArenaBuilder.waist_cover(root, bp[0] as Vector3, Vector3(5.0, 1.25, 1.25), float(bp[1]), m_sand, m_tan)

	# Stacked Olive / Yellow Military Supply Crates (with solid colliders!).
	for cp: Array in [
		[Vector3(-16.5, 0.95, 10.5), Vector3(2.2, 1.9, 2.2)],
		[Vector3(-14.1, 0.95, 10.5), Vector3(2.1, 1.9, 2.1)],
		[Vector3(-15.3, 2.65, 10.5), Vector3(1.8, 1.5, 1.8)],
		[Vector3(18.5, 0.95, -5.5), Vector3(2.4, 1.9, 2.4)],
		[Vector3(21.1, 0.95, -5.5), Vector3(2.2, 1.9, 2.2)],
		[Vector3(19.6, 0.95, -8.2), Vector3(2.2, 1.9, 2.2)],
	]:
		var cr := ArenaBuilder.static_box(root, cp[0] as Vector3, cp[1] as Vector3, m_crate_olive)
		var sz: Vector3 = cp[1] as Vector3
		ArenaBuilder.box(cr, Vector3(0.0, sz.y * 0.5 + 0.07, 0.0), Vector3(sz.x + 0.14, 0.14, sz.z + 0.14), m_amber)

	# Artillery Blast Craters with subtle rising gray smoke wisps!
	for crp: Vector3 in [Vector3(13.5, 0.06, 9.8), Vector3(-6.5, 0.06, -16.5), Vector3(7.5, 0.06, -16.5)]:
		var crater := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 2.6
		cm.bottom_radius = 1.9
		cm.height = 0.14
		cm.radial_segments = 14
		crater.mesh = cm
		crater.position = crp
		crater.material_override = m_crater
		root.add_child(crater)
		ArenaBuilder.add_particles(root, crp + Vector3(0.0, 0.4, 0.0), Vector3(0.9, 0.2, 0.9), Color(0.72, 0.72, 0.72), 10, Vector3.UP, Vector3(0.15, 0.5, 0.0), 0.7, 1.5, 2.8, 0.55)

	# Dense Stylized Pine Tree Perimeter (BGMI Erangel vibe, keeping South camera lane clear).
	for i: int in range(20):
		var ang: float = (float(i) / 20.0) * TAU
		var px: float = clampf(cos(ang) * (radius - 1.1), -radius + 1.3, radius - 1.3)
		var pz: float = clampf(sin(ang) * (radius - 1.1), -radius + 1.3, radius - 1.3)
		if pz > 24.0 and absf(px) < 12.0:
			continue
		var tree := FantasyTree.new()
		tree.variant = FantasyTree.Variant.ALPINE
		tree.tree_scale = 1.15 + float(i % 3) * 0.16
		tree.position = Vector3(px, 0.0, pz)
		root.add_child(tree)

	# Subtle wind-blown forest leaves.
	ArenaBuilder.add_particles(root, Vector3(0.0, 4.5, 0.0), Vector3(26.0, 2.0, 26.0), Color(0.76, 0.66, 0.34), 22, Vector3(1.0, -0.35, 0.3), Vector3(0.0, -0.3, 0.0), 1.4, 2.6, 4.0, 0.18)


# =========================================================================
# 5. ANCIENT TEMPLE — Sunset Anime Tournament Monastery
# =========================================================================

static func build_ancient_temple(root: Node3D, radius: float, m_stone: ShaderMaterial, m_jade: ShaderMaterial, m_amber: ShaderMaterial) -> void:
	var m_roof := ArenaBuilder.toon(Color(0.24, 0.22, 0.28), Color(0.13, 0.11, 0.18), Color.BLACK, 0.0, 0.18)
	var m_crimson := ArenaBuilder.toon(Color(0.72, 0.18, 0.16), Color(0.42, 0.09, 0.10), Color.BLACK, 0.0, 0.16)
	var m_gold := ArenaBuilder.toon(Color(0.96, 0.74, 0.22), Color(0.62, 0.44, 0.12), Color(1.0, 0.72, 0.20), 0.18, 0.24)
	var m_peak := ArenaBuilder.toon(Color(0.22, 0.14, 0.26), Color(0.14, 0.08, 0.20), Color.BLACK, 0.0, 0.04)

	# Central Landmark: Raised Jade-and-Gold Dragon Tournament Ring (y = 0.85m, r = 6.8m, exact collider match)!
	var ring_plat := ArenaBuilder.static_cyl(root, Vector3(0.0, 0.425, 0.0), 6.8, 6.8, 0.85, 24, m_stone)
	ArenaBuilder.torus(ring_plat, Vector3(0.0, 0.45, 0.0), 6.85, 0.26, m_gold)
	ArenaBuilder.torus(ring_plat, Vector3(0.0, 0.47, 0.0), 4.2, 0.22, m_jade)
	for dir: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		ArenaBuilder.static_ramp(root, dir * 10.0, dir * 6.6 + Vector3(0.0, 0.85, 0.0), 3.6, 0.35, m_stone)

	# 2 Elevated Side Temple Balconies + Stepped Pagoda Ramps (High Ground on W & E).
	for side: float in [-1.0, 1.0]:
		var bx: float = side * 20.0
		ArenaBuilder.static_box(root, Vector3(bx, 1.25, 0.0), Vector3(7.4, 2.5, 13.0), m_stone)
		ArenaBuilder.box(root, Vector3(bx, 2.55, 0.0), Vector3(8.0, 0.20, 13.6), m_jade)
		ArenaBuilder.box(root, Vector3(bx, 2.72, 0.0), Vector3(8.2, 0.14, 13.8), m_gold)
		# Red-gold stepped pagoda staircases/ramps on both North & South sides!
		ArenaBuilder.static_ramp(root, Vector3(bx, 0.0, 12.6), Vector3(bx, 2.5, 6.4), 3.2, 0.45, m_crimson)
		ArenaBuilder.static_ramp(root, Vector3(bx, 0.0, -12.6), Vector3(bx, 2.5, -6.4), 3.2, 0.45, m_crimson)
		# Elevated red-and-gold temple pillars on outer balcony rim.
		for pz: float in [-4.5, 4.5]:
			var ep := ArenaBuilder.static_cyl(root, Vector3(bx + side * 2.8, 5.2, pz), 0.56, 0.65, 5.4, 8, m_crimson)
			ArenaBuilder.box(ep, Vector3(0.0, 2.8, 0.0), Vector3(2.4, 0.38, 2.4), m_gold)

	# Carved Red-and-Gold Temple Cover Pillars around courtyard mid-ring.
	for cp: Vector3 in [
		Vector3(-11.0, 0.0, 9.5), Vector3(11.0, 0.0, 9.5),
		Vector3(-11.0, 0.0, -9.5), Vector3(11.0, 0.0, -9.5),
	]:
		var p := ArenaBuilder.static_cyl(root, cp + Vector3(0.0, 3.0, 0.0), 0.72, 0.86, 6.0, 10, m_crimson)
		ArenaBuilder.box(p, Vector3(0.0, -2.55, 0.0), Vector3(2.2, 0.9, 2.2), m_stone)
		ArenaBuilder.box(p, Vector3(0.0, 3.05, 0.0), Vector3(2.3, 0.42, 2.3), m_gold)

	# Glowing Amber Fire Braziers framing the Tournament Ring!
	for bz: Vector3 in [
		Vector3(-8.8, 0.0, 8.2), Vector3(8.8, 0.0, 8.2),
		Vector3(-8.8, 0.0, -8.2), Vector3(8.8, 0.0, -8.2),
		Vector3(-6.2, 0.0, -19.0), Vector3(6.2, 0.0, -19.0),
	]:
		ArenaBuilder.waist_cover(root, bz, Vector3(1.4, 1.4, 1.4), 0.0, m_stone, m_gold)
		var flame := ArenaBuilder.crystal(root, bz + Vector3(0.0, 2.15, 0.0), 0.52, 1.25, m_amber)
		ArenaBuilder.add_drifter(flame, 0.16, 4.2, 1.6, Vector3.ZERO, 0.0, 0.0, bz.x)

	# Grand North Sunset Tournament Archway Silhouette.
	ArenaBuilder.static_box(root, Vector3(-7.0, 4.6, -radius + 2.4), Vector3(2.1, 9.2, 2.1), m_crimson)
	ArenaBuilder.static_box(root, Vector3(7.0, 4.6, -radius + 2.4), Vector3(2.1, 9.2, 2.1), m_crimson)
	ArenaBuilder.box(root, Vector3(0.0, 9.4, -radius + 2.4), Vector3(20.0, 1.35, 3.0), m_jade)
	ArenaBuilder.box(root, Vector3(0.0, 10.65, -radius + 2.4), Vector3(22.0, 0.80, 3.8), m_roof)
	ArenaBuilder.box(root, Vector3(0.0, 11.35, -radius + 2.4), Vector3(16.0, 0.45, 2.2), m_gold)

	# Distant Silhouetted Anime Mountain Peaks surrounding the sunset horizon!
	for i: int in range(10):
		var ang: float = (float(i) / 10.0) * TAU + 0.18
		var dist: float = 64.0 + float(i % 2) * 14.0
		var mh: float = 24.0 + float(i % 3) * 11.0
		var peak := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.6
		cm.bottom_radius = 14.0 + float(i % 2) * 5.0
		cm.height = mh
		cm.radial_segments = 6
		peak.mesh = cm
		peak.position = Vector3(cos(ang) * dist, mh * 0.35 - 4.0, sin(ang) * dist)
		peak.rotation.y = ang
		peak.material_override = m_peak
		root.add_child(peak)

	# Gently falling anime cherry-blossom / autumn petals drifting across the courtyard!
	ArenaBuilder.add_particles(root, Vector3(0.0, 7.5, 0.0), Vector3(26.0, 2.5, 26.0), Color(1.0, 0.72, 0.78), 36, Vector3(0.85, -1.0, 0.35), Vector3(0.18, -0.35, 0.08), 1.0, 2.0, 5.2, 0.22)
	ArenaBuilder.add_particles(root, Vector3(0.0, 6.8, 0.0), Vector3(24.0, 2.2, 24.0), Color(1.0, 0.62, 0.26), 18, Vector3(0.7, -1.0, -0.25), Vector3(0.12, -0.32, -0.05), 0.9, 1.8, 4.8, 0.20)
