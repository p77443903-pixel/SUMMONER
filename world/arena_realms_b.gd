class_name ArenaRealmsB
extends RefCounted
## Handcrafted 400m x 400m battle royale arenas:
## 04. Military Forest — The Abandoned Command Base
## 05. Ancient Temple — The Jade Dragon Shrine (original jade-and-gold motif)


# =========================================================================
# 04. MILITARY FOREST — THE ABANDONED COMMAND BASE (400m x 400m)
# =========================================================================

static func build_military_forest(root: Node3D, _radius: float, m_tan: ShaderMaterial, m_amber: ShaderMaterial) -> void:
	var m_concrete := ArenaBuilder.toon(Color(0.46, 0.47, 0.44), Color(0.26, 0.28, 0.30), Color.BLACK, 0.0, 0.10)
	var m_crate_olive := ArenaBuilder.toon(Color(0.30, 0.38, 0.24), Color(0.17, 0.22, 0.14), Color.BLACK, 0.0, 0.10)
	var m_sand := ArenaBuilder.toon(Color(0.62, 0.55, 0.40), Color(0.36, 0.32, 0.24), Color.BLACK, 0.0, 0.08)
	var m_metal := ArenaBuilder.toon(Color(0.30, 0.33, 0.36), Color(0.16, 0.18, 0.22), Color.BLACK, 0.0, 0.18)
	var m_apc := ArenaBuilder.toon(Color(0.28, 0.34, 0.26), Color(0.14, 0.18, 0.15), Color.BLACK, 0.0, 0.14)
	var m_road := ArenaBuilder.toon(Color(0.26, 0.26, 0.25), Color(0.14, 0.14, 0.14), Color.BLACK, 0.0, 0.06)
	var m_crater := ArenaBuilder.toon(Color(0.18, 0.16, 0.14), Color(0.09, 0.08, 0.07), Color.BLACK, 0.0, 0.04)
	var m_trunk := ArenaBuilder.toon(Color(0.30, 0.20, 0.14), Color(0.14, 0.09, 0.06), Color.BLACK, 0.0, 0.06)
	var m_pine := ArenaBuilder.toon(Color(0.16, 0.34, 0.20), Color(0.08, 0.18, 0.12), Color.BLACK, 0.0, 0.10)
	var m_red_blink := ArenaBuilder.unshaded(Color(1.0, 0.18, 0.14), 0.96)
	var m_peak := ArenaBuilder.toon(Color(0.32, 0.38, 0.40), Color(0.18, 0.22, 0.26), Color.BLACK, 0.0, 0.04)

	# Distant mountain range surrounding 400m battlefield.
	for i: int in range(12):
		var a: float = (float(i) / 12.0) * TAU + 0.15
		var pk := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 5.0
		cm.bottom_radius = 38.0
		cm.height = 56.0 + float(i % 3) * 18.0
		cm.radial_segments = 6
		pk.mesh = cm
		pk.position = Vector3(cos(a) * 278.0, 18.0, sin(a) * 278.0)
		pk.material_override = m_peak
		root.add_child(pk)

	# Asphalt tactical road network connecting all military compounds.
	for target_p: Vector3 in [
		Vector3(0, 0, -128), Vector3(0, 0, 126),
		Vector3(-124, 0, -36), Vector3(124, 0, -36),
		Vector3(-118, 0, 108), Vector3(118, 0, 108),
	]:
		ArenaBuilder.build_road_strip(root, Vector3.ZERO, target_p, 7.2, m_road)

	# Central 30x30 Hot-Drop Landmark: THE ABANDONED COMMAND BASE.
	var base := ArenaBuilder.static_box(root, Vector3(0.0, 1.6, 0.0), Vector3(30.0, 3.2, 24.0), m_concrete)
	base.set_meta("is_high_ground", true)
	ArenaBuilder.box(root, Vector3(0.0, 3.28, 0.0), Vector3(30.6, 0.18, 24.6), m_tan)
	for p: Array in [
		[Vector3(-14.6, 3.75, 0.0), Vector3(0.8, 1.0, 24.0)],
		[Vector3(14.6, 3.75, 0.0), Vector3(0.8, 1.0, 24.0)],
		[Vector3(0.0, 3.75, -11.6), Vector3(30.0, 1.0, 0.8)],
	]:
		ArenaBuilder.box(root, p[0] as Vector3, p[1] as Vector3, m_amber)
	ArenaBuilder.static_cyl(root, Vector3(0.0, 6.2, -5.0), 1.4, 1.8, 6.0, 8, m_metal)
	var dish := MeshInstance3D.new()
	var d_cm := CylinderMesh.new()
	d_cm.top_radius = 4.6
	d_cm.bottom_radius = 1.2
	d_cm.height = 1.2
	d_cm.radial_segments = 14
	dish.mesh = d_cm
	dish.position = Vector3(0.0, 9.8, -5.0)
	dish.rotation.x = 0.65
	dish.material_override = m_metal
	root.add_child(dish)
	ArenaBuilder.add_drifter(dish, 0.0, 0.0, 0.75)
	ArenaBuilder.sphere(root, Vector3(0.0, 11.4, -5.0), 0.55, Vector3.ONE, m_red_blink)

	ArenaBuilder.static_ramp(root, Vector3(-23.8, 0.0, 0.0), Vector3(-14.8, 3.2, 0.0), 4.2, 0.50, m_metal)
	ArenaBuilder.static_ramp(root, Vector3(23.8, 0.0, 0.0), Vector3(14.8, 3.2, 0.0), 4.2, 0.50, m_metal)
	ArenaBuilder.static_ramp(root, Vector3(0.0, 0.0, 21.0), Vector3(0.0, 3.2, 11.8), 4.4, 0.50, m_metal)
	ArenaBuilder.static_ramp(root, Vector3(0.0, 0.0, -21.0), Vector3(0.0, 3.2, -11.8), 4.4, 0.50, m_metal)

	# 4 Military Watchtowers.
	for tp: Array in [
		[Vector3(-48, 0, -44), Vector3(0, 0, 1)],
		[Vector3(48, 0, -44), Vector3(0, 0, 1)],
		[Vector3(-48, 0, 44), Vector3(0, 0, -1)],
		[Vector3(48, 0, 44), Vector3(0, 0, -1)],
	]:
		var t_pos: Vector3 = tp[0] as Vector3
		ArenaBuilder.build_watchtower(root, t_pos, 5.4, 9.5, m_metal, m_amber, tp[1] as Vector3, true)
		ArenaBuilder.sphere(root, t_pos + Vector3(0.0, 9.9, 0.0), 0.48, Vector3.ONE, m_red_blink)

	# 2 Concealed Supply Depot Tunnels.
	ArenaBuilder.build_arch_tunnel(root, Vector3(-34.0, 0.0, 0.0), 26.0, 6.8, 4.4, 0.0, m_concrete, m_amber)
	ArenaBuilder.build_arch_tunnel(root, Vector3(34.0, 0.0, 0.0), 26.0, 6.8, 4.4, 0.0, m_concrete, m_amber)

	# Outer 400m Compounds: RADAR OUTPOST, SUPPLY WAREHOUSE, MOTOR POOL, FOREST SETTLEMENT, BUNKER DEPOT, CHECKPOINT SOUTH.
	ArenaBuilder.build_enterable_house(root, Vector3(-124, 0, -36), Vector3(24, 6.4, 16), 0.15, m_concrete, m_metal, m_amber)
	ArenaBuilder.build_enterable_house(root, Vector3(124, 0, -36), Vector3(22, 6.0, 16), -0.15, m_concrete, m_crate_olive, m_amber)
	ArenaBuilder.build_enterable_house(root, Vector3(-118, 0, 108), Vector3(16, 4.8, 12), 0.4, m_sand, m_crate_olive, m_tan)
	ArenaBuilder.build_enterable_house(root, Vector3(118, 0, 108), Vector3(20, 5.2, 14), -0.4, m_concrete, m_metal, m_amber)
	ArenaBuilder.build_watchtower(root, Vector3(0, 0, -128), 6.2, 10.5, m_metal, m_amber, Vector3(0, 0, 1), true)
	ArenaBuilder.sphere(root, Vector3(0, 10.8, -128), 0.65, Vector3.ONE, m_red_blink)
	ArenaBuilder.build_arch_tunnel(root, Vector3(0, 0, 126), 18.0, 8.2, 4.8, 1.57, m_concrete, m_amber)
	ArenaBuilder.build_hill_mound(root, Vector3(-92, 0, -104), 13.0, 19.0, 5.4, m_crate_olive, m_sand)
	ArenaBuilder.build_hill_mound(root, Vector3(92, 0, -104), 13.0, 19.0, 5.4, m_crate_olive, m_sand)

	# 4 Wrecked Armored Vehicles (APCs).
	for ap: Array in [
		[Vector3(24.0, 1.15, 22.0), -0.45],
		[Vector3(-24.0, 1.15, 22.0), 0.50],
		[Vector3(22.0, 1.15, -24.0), 2.3],
		[Vector3(106.0, 1.15, -22.0), 0.8],
	]:
		var apc := ArenaBuilder.static_box(root, ap[0] as Vector3, Vector3(6.8, 2.3, 3.2), m_apc, float(ap[1]))
		var turret := ArenaBuilder.box(apc, Vector3(-0.3, 1.5, 0.0), Vector3(2.8, 0.9, 2.1), m_metal)
		ArenaBuilder.box(turret, Vector3(2.4, 0.06, 0.0), Vector3(2.8, 0.28, 0.28), m_metal)
		for wx: float in [-2.2, 0.0, 2.2]:
			for wz: float in [-1.6, 1.6]:
				ArenaBuilder.box(apc, Vector3(wx, -0.65, wz), Vector3(1.2, 0.9, 0.46), m_crater)

	# Sandbag Walls & Military Supply Crates.
	for sp: Array in [
		[Vector3(-12.0, 0.0, 24.5), 0.20], [Vector3(12.0, 0.0, 24.5), -0.20],
		[Vector3(-16.0, 0.0, -25.0), -0.20], [Vector3(16.0, 0.0, -25.0), 0.20],
		[Vector3(-68.0, 0.0, 0.0), 1.57], [Vector3(68.0, 0.0, 0.0), 1.57],
	]:
		ArenaBuilder.waist_cover(root, sp[0] as Vector3, Vector3(7.0, 1.35, 1.4), float(sp[1]), m_sand, m_tan)
	for cp: Vector3 in [
		Vector3(-42.0, 1.2, 18.0), Vector3(42.0, 1.2, 18.0),
		Vector3(-42.0, 1.2, -18.0), Vector3(42.0, 1.2, -18.0),
	]:
		var cr := ArenaBuilder.static_box(root, cp, Vector3(3.2, 2.4, 3.2), m_crate_olive)
		ArenaBuilder.box(cr, Vector3(0.0, 1.28, 0.0), Vector3(3.4, 0.20, 3.4), m_amber)

	# Artillery blast craters + smoke wisps.
	for crp: Vector3 in [Vector3(30.0, 0.06, 30.0), Vector3(-30.0, 0.06, -32.0), Vector3(0.0, 0.06, -64.0)]:
		var crater := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 4.2
		cm.bottom_radius = 3.0
		cm.height = 0.16
		cm.radial_segments = 14
		crater.mesh = cm
		crater.position = crp
		crater.material_override = m_crater
		root.add_child(crater)
		ArenaBuilder.add_particles(root, crp + Vector3(0.0, 0.5, 0.0), Vector3(1.5, 0.3, 1.5), Color(0.72, 0.72, 0.72), 14, Vector3.UP, Vector3(0.15, 0.5, 0.0), 0.7, 1.8, 3.2, 0.85)

	# Batched MultiMesh Dense Stylized Pine Forest ring around 400m perimeter (3 draw calls for 96 pines!).
	var trunk_xf: Array[Transform3D] = []
	var cone_low_xf: Array[Transform3D] = []
	var cone_hi_xf: Array[Transform3D] = []
	for i: int in range(96):
		var a: float = (float(i) / 96.0) * TAU + float(i % 3) * 0.03
		var d: float = 142.0 + float(i % 4) * 12.0
		var px: float = cos(a) * d
		var pz: float = sin(a) * d
		trunk_xf.append(Transform3D(Basis.IDENTITY, Vector3(px, 2.2, pz)))
		cone_low_xf.append(Transform3D(Basis.IDENTITY, Vector3(px, 6.2, pz)))
		cone_hi_xf.append(Transform3D(Basis.IDENTITY, Vector3(px, 10.0, pz)))
	ArenaBuilder.scatter_multimesh_cyls(root, trunk_xf, 0.55, 0.75, 4.4, 6, m_trunk)
	ArenaBuilder.scatter_multimesh_cyls(root, cone_low_xf, 0.5, 3.8, 6.2, 7, m_pine)
	ArenaBuilder.scatter_multimesh_cyls(root, cone_hi_xf, 0.2, 2.6, 5.2, 7, m_pine)

	# 8 Varied Loot Containers.
	for hc: Array in [
		[Vector3(-9.5, 3.2, 5.0), "rare_chest", 31],
		[Vector3(9.5, 3.2, 5.0), "supply_crate", 32],
		[Vector3(-48.0, 5.4, -44.0), "rare_chest", 33],
		[Vector3(48.0, 5.4, -44.0), "supply_crate", 34],
		[Vector3(0.0, 6.2, -128.0), "legendary_vault", 35],
		[Vector3(-124.0, 0.2, -36.0), "legendary_vault", 36],
		[Vector3(124.0, 0.2, -36.0), "rare_chest", 37],
		[Vector3(-118.0, 0.2, 108.0), "hidden_treasure", 38],
	]:
		ArenaBuilder.spawn_loot_chest(root, hc[0] as Vector3, Color(1.0, 0.74, 0.20), hc[1] as String, int(hc[2]))

	# 5 Military Traps (landmines, explosive barrels, automated turret).
	ArenaBuilder.spawn_trap(root, Vector3(-16.0, 0.0, 14.0), "landmine", Color(1.0, 0.28, 0.16), 24.0)
	ArenaBuilder.spawn_trap(root, Vector3(16.0, 0.0, 14.0), "barrel", Color(1.0, 0.36, 0.14), 28.0)
	ArenaBuilder.spawn_trap(root, Vector3(0.0, 0.0, -76.0), "turret", Color(1.0, 0.56, 0.18), 18.0)
	ArenaBuilder.spawn_trap(root, Vector3(-76.0, 0.0, -18.0), "landmine", Color(1.0, 0.28, 0.16), 24.0)
	ArenaBuilder.spawn_trap(root, Vector3(76.0, 0.0, -18.0), "barrel", Color(1.0, 0.36, 0.14), 28.0)

	# Forest Deer & Birds wildlife.
	for i: int in range(3):
		ArenaBuilder.spawn_wildlife(root, "deer", Color(0.62, 0.44, 0.26), Color(0.84, 0.72, 0.52), Vector3(-64.0 + float(i) * 60.0, 0.0, 68.0), 14.0, float(i) * 2.1)
	for i: int in range(3):
		ArenaBuilder.spawn_wildlife(root, "bird", Color(0.32, 0.38, 0.30), Color(0.90, 0.78, 0.44), Vector3(cos(i) * 58.0, 14.0, sin(i) * 58.0), 22.0, float(i) * 1.4)

	ArenaBuilder.add_particles(root, Vector3(0.0, 9.5, 0.0), Vector3(95.0, 3.0, 95.0), Color(0.76, 0.66, 0.34), 32, Vector3(1.0, -0.45, 0.3), Vector3(0.0, -0.35, 0.0), 1.4, 2.6, 4.5, 0.26)
	ArenaBuilder.add_particles(root, Vector3(0.0, 3.0, 0.0), Vector3(88.0, 1.5, 88.0), Color(0.86, 0.82, 0.72), 20, Vector3.UP, Vector3(0.1, 0.3, 0.0), 0.4, 1.0, 3.8, 0.22)


# =========================================================================
# 05. ANCIENT TEMPLE — THE JADE DRAGON SHRINE (400m x 400m, Original Motif)
# =========================================================================

static func build_ancient_temple(root: Node3D, _radius: float, m_stone: ShaderMaterial, m_jade: ShaderMaterial, m_jade_glow: ShaderMaterial) -> void:
	var m_roof := ArenaBuilder.toon(Color(0.22, 0.24, 0.28), Color(0.12, 0.12, 0.18), Color.BLACK, 0.0, 0.18)
	var m_dark := ArenaBuilder.toon(Color(0.14, 0.16, 0.18), Color(0.08, 0.09, 0.12), Color.BLACK, 0.0, 0.20)
	var m_road := ArenaBuilder.toon(Color(0.42, 0.38, 0.32), Color(0.24, 0.22, 0.20), Color.BLACK, 0.0, 0.08)
	var m_gold := ArenaBuilder.toon(Color(0.96, 0.76, 0.24), Color(0.60, 0.44, 0.12), Color(1.0, 0.74, 0.22), 0.22, 0.24)
	var m_peak := ArenaBuilder.toon(Color(0.20, 0.15, 0.26), Color(0.12, 0.08, 0.20), Color.BLACK, 0.0, 0.04)
	var m_bamboo := ArenaBuilder.toon(Color(0.18, 0.56, 0.36), Color(0.08, 0.26, 0.18), Color.BLACK, 0.0, 0.14)
	var m_sun_disc := ArenaBuilder.unshaded(Color(1.0, 0.78, 0.38), 0.94)

	# Warm golden sunrise disc + distant silhouetted mountain peaks beyond 200m.
	ArenaBuilder.sphere(root, Vector3(0.0, 48.0, -285.0), 36.0, Vector3(1.0, 1.0, 0.18), m_sun_disc)
	for i: int in range(12):
		var ang: float = (float(i) / 12.0) * TAU + 0.18
		var mh: float = 58.0 + float(i % 3) * 20.0
		var peak := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 3.5
		cm.bottom_radius = 36.0
		cm.height = mh
		cm.radial_segments = 6
		peak.mesh = cm
		peak.position = Vector3(cos(ang) * 276.0, mh * 0.32 - 4.0, sin(ang) * 276.0)
		peak.material_override = m_peak
		root.add_child(peak)

	# Ancient stone monastery road network.
	for target_p: Vector3 in [
		Vector3(0, 0, -124), Vector3(0, 0, 122),
		Vector3(-124, 0, -34), Vector3(124, 0, -34),
		Vector3(-114, 0, 102), Vector3(114, 0, 102),
	]:
		ArenaBuilder.build_road_strip(root, Vector3.ZERO, target_p, 6.2, m_road)

	# Central 30x30 Hot-Drop Landmark: THE JADE DRAGON SHRINE (original jade/black/gold motif).
	var shrine := ArenaBuilder.static_box(root, Vector3(0.0, 1.3, 0.0), Vector3(30.0, 2.6, 30.0), m_stone)
	shrine.set_meta("is_high_ground", true)
	ArenaBuilder.torus(root, Vector3(0.0, 2.68, 0.0), 12.0, 0.38, m_gold)
	ArenaBuilder.torus(root, Vector3(0.0, 2.72, 0.0), 6.8, 0.34, m_jade_glow)
	for sx: float in [-7.2, 7.2]:
		for sz: float in [-7.2, 7.2]:
			ArenaBuilder.static_cyl(root, Vector3(sx, 7.0, sz), 0.95, 1.1, 8.8, 10, m_dark)
			ArenaBuilder.box(root, Vector3(sx, 11.4, sz), Vector3(2.8, 0.55, 2.8), m_gold)
	ArenaBuilder.box(root, Vector3(0.0, 12.0, 0.0), Vector3(19.5, 1.3, 19.5), m_jade)
	ArenaBuilder.box(root, Vector3(0.0, 13.0, 0.0), Vector3(22.0, 0.75, 22.0), m_roof)
	ArenaBuilder.box(root, Vector3(0.0, 13.6, 0.0), Vector3(14.5, 0.55, 14.5), m_gold)
	var jade_core := ArenaBuilder.crystal(root, Vector3(0.0, 9.4, 0.0), 1.35, 3.2, m_jade_glow)
	ArenaBuilder.add_drifter(jade_core, 0.48, 1.6, 0.9, Vector3.ZERO, 0.0, 0.0, 0.5)

	for dir: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		ArenaBuilder.static_ramp(root, dir * 23.0, dir * 14.8 + Vector3(0.0, 2.6, 0.0), 4.8, 0.52, m_stone)

	# 4 Elevated Temple Rooftop Platforms + Stone Bridges.
	for tp: Array in [
		[Vector3(-46, 0, -42), Vector3(0, 0, 1)],
		[Vector3(46, 0, -42), Vector3(0, 0, 1)],
		[Vector3(-46, 0, 42), Vector3(0, 0, -1)],
		[Vector3(46, 0, 42), Vector3(0, 0, -1)],
	]:
		ArenaBuilder.build_watchtower(root, tp[0] as Vector3, 4.8, 11.5, m_stone, m_jade, tp[1] as Vector3, true)
	ArenaBuilder.build_bridge(root, Vector3(-40.0, 4.8, -42.0), Vector3(40.0, 4.8, -42.0), 4.0, m_stone, m_gold)
	ArenaBuilder.build_bridge(root, Vector3(-46.0, 4.8, -36.5), Vector3(-46.0, 4.8, 36.5), 4.0, m_stone, m_gold)
	ArenaBuilder.build_bridge(root, Vector3(46.0, 4.8, -36.5), Vector3(46.0, 4.8, 36.5), 4.0, m_stone, m_gold)

	# 2 Concealed Side Passages.
	ArenaBuilder.build_arch_tunnel(root, Vector3(-31.0, 0.0, 0.0), 26.0, 6.4, 4.4, 0.0, m_stone, m_jade)
	ArenaBuilder.build_arch_tunnel(root, Vector3(31.0, 0.0, 0.0), 26.0, 6.4, 4.4, 0.0, m_stone, m_jade)

	# Outer 400m Compounds: UPPER MONASTERY, STONE VILLAGE, DOJO COURTYARD, BAMBOO TERRACE, WATERFALL CAVE, SUNRISE GATE.
	ArenaBuilder.build_enterable_house(root, Vector3(0, 0, -124), Vector3(22, 6.4, 16), 0.0, m_stone, m_roof, m_gold)
	ArenaBuilder.build_enterable_house(root, Vector3(-124, 0, -34), Vector3(15, 5.0, 12), 0.2, m_stone, m_jade, m_gold)
	ArenaBuilder.build_enterable_house(root, Vector3(-104, 0, -50), Vector3(13, 4.8, 11), -0.4, m_stone, m_roof, m_jade)
	ArenaBuilder.build_enterable_house(root, Vector3(124, 0, -34), Vector3(20, 5.6, 15), -0.2, m_stone, m_jade, m_gold)
	ArenaBuilder.build_enterable_house(root, Vector3(-114, 0, 102), Vector3(15, 4.8, 12), 0.6, m_stone, m_roof, m_jade)
	ArenaBuilder.build_arch_tunnel(root, Vector3(114, 0, 102), 24.0, 7.6, 5.0, -0.78, m_stone, m_jade)
	ArenaBuilder.build_arch_tunnel(root, Vector3(0, 0, 122), 18.0, 8.2, 5.2, 1.57, m_stone, m_gold)
	ArenaBuilder.build_hill_mound(root, Vector3(-92, 0, -104), 12.0, 18.0, 5.4, m_stone, m_jade)
	ArenaBuilder.build_hill_mound(root, Vector3(92, 0, -104), 12.0, 18.0, 5.4, m_stone, m_jade)

	# Jade-Colored Waterfalls cascading down distant cliffs.
	for w_pos: Array in [
		[Vector3(-128.0, 0.0, -138.0), 0.72],
		[Vector3(128.0, 0.0, -138.0), -0.72],
		[Vector3(0.0, 0.0, -190.0), 0.0],
	]:
		ArenaBuilder.build_waterfall(root, w_pos[0] as Vector3, 12.0, 34.0, Color(0.20, 0.94, 0.70), float(w_pos[1]))

	# Batched MultiMesh Bamboo Gardens in all 4 outer temple quadrants (1 draw call).
	var bamboo_xf: Array[Transform3D] = []
	for qx: float in [-1.0, 1.0]:
		for qz: float in [-1.0, 1.0]:
			for i: int in range(28):
				var bx: float = qx * (138.0 + float(i % 7) * 7.5)
				var bz: float = qz * (138.0 + float(i / 7) * 11.5)
				bamboo_xf.append(Transform3D(Basis.IDENTITY, Vector3(bx, 6.4, bz)))
	ArenaBuilder.scatter_multimesh_cyls(root, bamboo_xf, 0.38, 0.44, 12.8, 6, m_bamboo)

	# Pillar-based Tactical Cover Blocks & Golden Braziers.
	for i: int in range(10):
		var a: float = (float(i) / 10.0) * TAU + 0.35
		var pos := Vector3(cos(a) * 68.0, 0.0, sin(a) * 68.0)
		ArenaBuilder.waist_cover(root, pos, Vector3(6.5, 2.0, 1.3), -a, m_stone, m_gold)
		ArenaBuilder.crystal(root, pos + Vector3(0.0, 2.9, 0.0), 0.65, 1.5, m_gold)

	# 8 Varied Loot Containers.
	for hc: Array in [
		[Vector3(-9.8, 2.6, 4.5), "hidden_treasure", 41],
		[Vector3(9.8, 2.6, 4.5), "rare_chest", 42],
		[Vector3(-46.0, 4.8, -42.0), "supply_crate", 43],
		[Vector3(46.0, 4.8, -42.0), "rare_chest", 44],
		[Vector3(0.0, 0.2, -124.0), "legendary_vault", 45],
		[Vector3(-124.0, 0.2, -34.0), "supply_crate", 46],
		[Vector3(124.0, 0.2, -34.0), "legendary_vault", 47],
		[Vector3(114.0, 0.2, 102.0), "hidden_treasure", 48],
	]:
		ArenaBuilder.spawn_loot_chest(root, hc[0] as Vector3, Color(0.24, 0.96, 0.64), hc[1] as String, int(hc[2]))

	# 5 Ancient Temple Traps (falling stone pillars, pressure-plate spikes, poison dart walls).
	ArenaBuilder.spawn_trap(root, Vector3(-16.0, 0.0, 14.0), "pillar", Color(0.24, 0.96, 0.66), 20.0)
	ArenaBuilder.spawn_trap(root, Vector3(16.0, 0.0, 14.0), "spikes", Color(0.98, 0.78, 0.24), 18.0)
	ArenaBuilder.spawn_trap(root, Vector3(0.0, 0.0, -72.0), "poison_dart", Color(0.24, 0.98, 0.62), 18.0)
	ArenaBuilder.spawn_trap(root, Vector3(-72.0, 0.0, -18.0), "pillar", Color(0.24, 0.96, 0.66), 22.0)
	ArenaBuilder.spawn_trap(root, Vector3(72.0, 0.0, -18.0), "spikes", Color(0.98, 0.78, 0.24), 18.0)

	# Mountain Birds wildlife.
	for i: int in range(6):
		ArenaBuilder.spawn_wildlife(root, "bird", Color(0.96, 0.88, 0.70), Color(0.24, 0.96, 0.66), Vector3(cos(i) * 54.0, 15.0 + float(i % 3) * 3.0, sin(i) * 54.0), 22.0, float(i) * 1.05)

	ArenaBuilder.add_particles(root, Vector3(0.0, 3.5, 0.0), Vector3(95.0, 2.5, 95.0), Color(0.24, 0.98, 0.66), 36, Vector3.UP, Vector3(0.0, 0.6, 0.0), 0.6, 1.5, 4.2, 0.28)
	ArenaBuilder.add_particles(root, Vector3(0.0, 10.5, 0.0), Vector3(92.0, 3.5, 92.0), Color(1.0, 0.72, 0.42), 28, Vector3(0.8, -1.0, 0.3), Vector3(0.15, -0.35, 0.0), 1.0, 2.0, 5.2, 0.24)
