class_name ArenaRealmsB
extends RefCounted
## Handcrafted 220m x 220m battle royale arenas:
## 04. Military Forest — The Abandoned Command Base
## 05. Ancient Temple — The Jade Dragon Shrine (original jade-and-gold motif)


# =========================================================================
# 04. MILITARY FOREST — THE ABANDONED COMMAND BASE
# =========================================================================

static func build_military_forest(root: Node3D, _radius: float, m_tan: ShaderMaterial, m_amber: ShaderMaterial) -> void:
	var m_concrete := ArenaBuilder.toon(Color(0.46, 0.47, 0.44), Color(0.26, 0.28, 0.30), Color.BLACK, 0.0, 0.10)
	var m_crate_olive := ArenaBuilder.toon(Color(0.30, 0.38, 0.24), Color(0.17, 0.22, 0.14), Color.BLACK, 0.0, 0.10)
	var m_sand := ArenaBuilder.toon(Color(0.62, 0.55, 0.40), Color(0.36, 0.32, 0.24), Color.BLACK, 0.0, 0.08)
	var m_metal := ArenaBuilder.toon(Color(0.30, 0.33, 0.36), Color(0.16, 0.18, 0.22), Color.BLACK, 0.0, 0.18)
	var m_apc := ArenaBuilder.toon(Color(0.28, 0.34, 0.26), Color(0.14, 0.18, 0.15), Color.BLACK, 0.0, 0.14)
	var m_crater := ArenaBuilder.toon(Color(0.18, 0.16, 0.14), Color(0.09, 0.08, 0.07), Color.BLACK, 0.0, 0.04)
	var m_trunk := ArenaBuilder.toon(Color(0.30, 0.20, 0.14), Color(0.14, 0.09, 0.06), Color.BLACK, 0.0, 0.06)
	var m_pine := ArenaBuilder.toon(Color(0.16, 0.34, 0.20), Color(0.08, 0.18, 0.12), Color.BLACK, 0.0, 0.10)
	var m_red_blink := ArenaBuilder.unshaded(Color(1.0, 0.18, 0.14), 0.96)
	var m_peak := ArenaBuilder.toon(Color(0.32, 0.38, 0.40), Color(0.18, 0.22, 0.26), Color.BLACK, 0.0, 0.04)

	# Distant mountain range surrounding overcast battlefield sky.
	for i: int in range(12):
		var a: float = (float(i) / 12.0) * TAU + 0.15
		var pk := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 4.0
		cm.bottom_radius = 30.0
		cm.height = 42.0 + float(i % 3) * 16.0
		cm.radial_segments = 6
		pk.mesh = cm
		pk.position = Vector3(cos(a) * 172.0, 14.0, sin(a) * 172.0)
		pk.material_override = m_peak
		root.add_child(pk)

	# Central 30x30 Hot-Drop Landmark: THE ABANDONED COMMAND BASE (walkable roof at y = 3.2m!).
	var base := ArenaBuilder.static_box(root, Vector3(0.0, 1.6, 0.0), Vector3(30.0, 3.2, 24.0), m_concrete)
	base.set_meta("is_high_ground", true)
	ArenaBuilder.box(root, Vector3(0.0, 3.28, 0.0), Vector3(30.6, 0.18, 24.6), m_tan)
	# Perimeter low sniper parapets on roof.
	for p: Array in [
		[Vector3(-14.6, 3.75, 0.0), Vector3(0.8, 1.0, 24.0)],
		[Vector3(14.6, 3.75, 0.0), Vector3(0.8, 1.0, 24.0)],
		[Vector3(0.0, 3.75, -11.6), Vector3(30.0, 1.0, 0.8)],
	]:
		ArenaBuilder.box(root, p[0] as Vector3, p[1] as Vector3, m_amber)
	# Rotating Military Radar Dish Tower mounted atop Command Base!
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

	# 4 Wide Metal Ramps ascending the Command Base.
	ArenaBuilder.static_ramp(root, Vector3(-23.8, 0.0, 0.0), Vector3(-14.8, 3.2, 0.0), 4.2, 0.50, m_metal)
	ArenaBuilder.static_ramp(root, Vector3(23.8, 0.0, 0.0), Vector3(14.8, 3.2, 0.0), 4.2, 0.50, m_metal)
	ArenaBuilder.static_ramp(root, Vector3(0.0, 0.0, 21.0), Vector3(0.0, 3.2, 11.8), 4.4, 0.50, m_metal)
	ArenaBuilder.static_ramp(root, Vector3(0.0, 0.0, -21.0), Vector3(0.0, 3.2, -11.8), 4.4, 0.50, m_metal)

	# 4 Military Watchtowers (Elevated Sniper High Ground with walkable ramps & red beacon lights).
	for tp: Array in [
		[Vector3(-48, 0, -44), Vector3(0, 0, 1)],
		[Vector3(48, 0, -44), Vector3(0, 0, 1)],
		[Vector3(-48, 0, 44), Vector3(0, 0, -1)],
		[Vector3(48, 0, 44), Vector3(0, 0, -1)],
	]:
		var t_pos: Vector3 = tp[0] as Vector3
		ArenaBuilder.build_watchtower(root, t_pos, 5.4, 9.5, m_metal, m_amber, tp[1] as Vector3, true)
		ArenaBuilder.sphere(root, t_pos + Vector3(0.0, 9.9, 0.0), 0.48, Vector3.ONE, m_red_blink)

	# 2 Concealed Supply Depot Tunnels (W & E flanks, multiple entrances!).
	ArenaBuilder.build_arch_tunnel(root, Vector3(-34.0, 0.0, 0.0), 26.0, 6.8, 4.4, 0.0, m_concrete, m_amber)
	ArenaBuilder.build_arch_tunnel(root, Vector3(34.0, 0.0, 0.0), 26.0, 6.8, 4.4, 0.0, m_concrete, m_amber)

	# 3 Wrecked Armored Vehicles (APCs) as tactical mid-lane cover!
	for ap: Array in [
		[Vector3(24.0, 1.15, 22.0), -0.45],
		[Vector3(-24.0, 1.15, 22.0), 0.50],
		[Vector3(22.0, 1.15, -24.0), 2.3],
	]:
		var apc := ArenaBuilder.static_box(root, ap[0] as Vector3, Vector3(6.8, 2.3, 3.2), m_apc, float(ap[1]))
		var turret := ArenaBuilder.box(apc, Vector3(-0.3, 1.5, 0.0), Vector3(2.8, 0.9, 2.1), m_metal)
		ArenaBuilder.box(turret, Vector3(2.4, 0.06, 0.0), Vector3(2.8, 0.28, 0.28), m_metal)
		for wx: float in [-2.2, 0.0, 2.2]:
			for wz: float in [-1.6, 1.6]:
				ArenaBuilder.box(apc, Vector3(wx, -0.65, wz), Vector3(1.2, 0.9, 0.46), m_crater)

	# 10 Sandbag Walls & Military Supply Crates.
	for sp: Array in [
		[Vector3(-12.0, 0.0, 24.5), 0.20], [Vector3(12.0, 0.0, 24.5), -0.20],
		[Vector3(-16.0, 0.0, -25.0), -0.20], [Vector3(16.0, 0.0, -25.0), 0.20],
		[Vector3(-60.0, 0.0, 0.0), 1.57], [Vector3(60.0, 0.0, 0.0), 1.57],
	]:
		ArenaBuilder.waist_cover(root, sp[0] as Vector3, Vector3(7.0, 1.35, 1.4), float(sp[1]), m_sand, m_tan)
	for cp: Vector3 in [
		Vector3(-42.0, 1.2, 18.0), Vector3(42.0, 1.2, 18.0),
		Vector3(-42.0, 1.2, -18.0), Vector3(42.0, 1.2, -18.0),
	]:
		var cr := ArenaBuilder.static_box(root, cp, Vector3(3.2, 2.4, 3.2), m_crate_olive)
		ArenaBuilder.box(cr, Vector3(0.0, 1.28, 0.0), Vector3(3.4, 0.20, 3.4), m_amber)

	# Artillery blast craters + subtle rising smoke wisps.
	for crp: Vector3 in [Vector3(30.0, 0.06, 30.0), Vector3(-30.0, 0.06, -32.0), Vector3(0.0, 0.06, -54.0)]:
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

	# Batched MultiMesh Dense Stylized Pine Forest (2 draw calls for 72 pines!).
	var trunk_xf: Array[Transform3D] = []
	var cone_low_xf: Array[Transform3D] = []
	var cone_hi_xf: Array[Transform3D] = []
	for i: int in range(72):
		var a: float = (float(i) / 72.0) * TAU + float(i % 3) * 0.04
		var d: float = 70.0 + float(i % 4) * 9.5
		var px: float = cos(a) * d
		var pz: float = sin(a) * d
		trunk_xf.append(Transform3D(Basis.IDENTITY, Vector3(px, 2.2, pz)))
		cone_low_xf.append(Transform3D(Basis.IDENTITY, Vector3(px, 6.2, pz)))
		cone_hi_xf.append(Transform3D(Basis.IDENTITY, Vector3(px, 10.0, pz)))
	ArenaBuilder.scatter_multimesh_cyls(root, trunk_xf, 0.55, 0.75, 4.4, 6, m_trunk)
	ArenaBuilder.scatter_multimesh_cyls(root, cone_low_xf, 0.5, 3.8, 6.2, 7, m_pine)
	ArenaBuilder.scatter_multimesh_cyls(root, cone_hi_xf, 0.2, 2.6, 5.2, 7, m_pine)

	# 6 Loot Chests (2 hot-drop atop Command Base + 4 in Watchtowers).
	for lp: Vector3 in [
		Vector3(-9.5, 3.2, 5.0), Vector3(9.5, 3.2, 5.0),
		Vector3(-48.0, 5.4, -44.0), Vector3(48.0, 5.4, -44.0),
		Vector3(-48.0, 5.4, 44.0), Vector3(48.0, 5.4, 44.0),
	]:
		ArenaBuilder.spawn_loot_chest(root, lp, Color(1.0, 0.74, 0.20))

	# Floating dust & falling forest leaves.
	ArenaBuilder.add_particles(root, Vector3(0.0, 9.5, 0.0), Vector3(72.0, 3.0, 72.0), Color(0.76, 0.66, 0.34), 32, Vector3(1.0, -0.45, 0.3), Vector3(0.0, -0.35, 0.0), 1.4, 2.6, 4.5, 0.26)
	ArenaBuilder.add_particles(root, Vector3(0.0, 3.0, 0.0), Vector3(68.0, 1.5, 68.0), Color(0.86, 0.82, 0.72), 20, Vector3.UP, Vector3(0.1, 0.3, 0.0), 0.4, 1.0, 3.8, 0.22)


# =========================================================================
# 05. ANCIENT TEMPLE — THE JADE DRAGON SHRINE (Original Motif)
# =========================================================================

static func build_ancient_temple(root: Node3D, _radius: float, m_stone: ShaderMaterial, m_jade: ShaderMaterial, m_jade_glow: ShaderMaterial) -> void:
	var m_roof := ArenaBuilder.toon(Color(0.22, 0.24, 0.28), Color(0.12, 0.12, 0.18), Color.BLACK, 0.0, 0.18)
	var m_dark := ArenaBuilder.toon(Color(0.14, 0.16, 0.18), Color(0.08, 0.09, 0.12), Color.BLACK, 0.0, 0.20)
	var m_gold := ArenaBuilder.toon(Color(0.96, 0.76, 0.24), Color(0.60, 0.44, 0.12), Color(1.0, 0.74, 0.22), 0.22, 0.24)
	var m_peak := ArenaBuilder.toon(Color(0.20, 0.15, 0.26), Color(0.12, 0.08, 0.20), Color.BLACK, 0.0, 0.04)
	var m_bamboo := ArenaBuilder.toon(Color(0.18, 0.56, 0.36), Color(0.08, 0.26, 0.18), Color.BLACK, 0.0, 0.14)
	var m_sun_disc := ArenaBuilder.unshaded(Color(1.0, 0.78, 0.38), 0.94)

	# Warm golden sunrise disc + distant silhouetted mountain peaks!
	ArenaBuilder.sphere(root, Vector3(0.0, 36.0, -175.0), 28.0, Vector3(1.0, 1.0, 0.18), m_sun_disc)
	for i: int in range(12):
		var ang: float = (float(i) / 12.0) * TAU + 0.18
		var mh: float = 46.0 + float(i % 3) * 18.0
		var peak := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 2.8
		cm.bottom_radius = 28.0
		cm.height = mh
		cm.radial_segments = 6
		peak.mesh = cm
		peak.position = Vector3(cos(ang) * 168.0, mh * 0.32 - 4.0, sin(ang) * 168.0)
		peak.material_override = m_peak
		root.add_child(peak)

	# Central 30x30 Hot-Drop Landmark: THE JADE DRAGON SHRINE (original jade/black/gold motif!).
	var shrine := ArenaBuilder.static_box(root, Vector3(0.0, 1.3, 0.0), Vector3(30.0, 2.6, 30.0), m_stone)
	shrine.set_meta("is_high_ground", true)
	ArenaBuilder.torus(root, Vector3(0.0, 2.68, 0.0), 12.0, 0.38, m_gold)
	ArenaBuilder.torus(root, Vector3(0.0, 2.72, 0.0), 6.8, 0.34, m_jade_glow)
	# Original jade-and-black shrine pavilion with carved dragon-inspired sweeping eaves.
	for sx: float in [-7.2, 7.2]:
		for sz: float in [-7.2, 7.2]:
			ArenaBuilder.static_cyl(root, Vector3(sx, 7.0, sz), 0.95, 1.1, 8.8, 10, m_dark)
			ArenaBuilder.box(root, Vector3(sx, 11.4, sz), Vector3(2.8, 0.55, 2.8), m_gold)
	ArenaBuilder.box(root, Vector3(0.0, 12.0, 0.0), Vector3(19.5, 1.3, 19.5), m_jade)
	ArenaBuilder.box(root, Vector3(0.0, 13.0, 0.0), Vector3(22.0, 0.75, 22.0), m_roof)
	ArenaBuilder.box(root, Vector3(0.0, 13.6, 0.0), Vector3(14.5, 0.55, 14.5), m_gold)
	var jade_core := ArenaBuilder.crystal(root, Vector3(0.0, 6.2, 0.0), 1.45, 3.6, m_jade_glow)
	ArenaBuilder.add_drifter(jade_core, 0.48, 1.6, 0.9, Vector3.ZERO, 0.0, 0.0, 0.5)

	# 4 Wide Stone Staircase Ramps (N, S, E, W) ascending the Jade Dragon Shrine.
	for dir: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		ArenaBuilder.static_ramp(root, dir * 23.0, dir * 14.8 + Vector3(0.0, 2.6, 0.0), 4.8, 0.52, m_stone)

	# 4 Elevated Mountain Cliff / Temple Rooftop Platforms + Stone Bridges!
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

	# 2 Concealed Side Passages beneath cliff arches (W & E flanks).
	ArenaBuilder.build_arch_tunnel(root, Vector3(-31.0, 0.0, 0.0), 26.0, 6.4, 4.4, 0.0, m_stone, m_jade)
	ArenaBuilder.build_arch_tunnel(root, Vector3(31.0, 0.0, 0.0), 26.0, 6.4, 4.4, 0.0, m_stone, m_jade)

	# Jade-Colored Waterfalls cascading down distant cliff edges + mist!
	for w_pos: Array in [
		[Vector3(-76.0, 0.0, -72.0), 0.72],
		[Vector3(76.0, 0.0, -72.0), -0.72],
		[Vector3(0.0, 0.0, -104.0), 0.0],
	]:
		ArenaBuilder.build_waterfall(root, w_pos[0] as Vector3, 10.5, 28.0, Color(0.20, 0.94, 0.70), float(w_pos[1]))

	# Batched MultiMesh Bamboo Gardens in all 4 outer temple quadrants (1 draw call!).
	var bamboo_xf: Array[Transform3D] = []
	for qx: float in [-1.0, 1.0]:
		for qz: float in [-1.0, 1.0]:
			for i: int in range(18):
				var bx: float = qx * (64.0 + float(i % 6) * 5.8)
				var bz: float = qz * (64.0 + float(i / 6) * 9.5)
				bamboo_xf.append(Transform3D(Basis.IDENTITY, Vector3(bx, 6.2, bz)))
	ArenaBuilder.scatter_multimesh_cyls(root, bamboo_xf, 0.38, 0.44, 12.4, 6, m_bamboo)

	# 8 Pillar-based Tactical Cover Blocks & Golden Braziers.
	for i: int in range(8):
		var a: float = (float(i) / 8.0) * TAU + 0.39
		var pos := Vector3(cos(a) * 54.0, 0.0, sin(a) * 54.0)
		ArenaBuilder.waist_cover(root, pos, Vector3(6.5, 2.0, 1.3), -a, m_stone, m_gold)
		ArenaBuilder.crystal(root, pos + Vector3(0.0, 2.9, 0.0), 0.65, 1.5, m_gold)

	# 6 Loot Chests (2 hot-drop inside Jade Dragon Shrine + 4 on Temple Rooftops).
	for lp: Vector3 in [
		Vector3(-9.8, 2.6, 4.5), Vector3(9.8, 2.6, 4.5),
		Vector3(-46.0, 4.8, -42.0), Vector3(46.0, 4.8, -42.0),
		Vector3(-46.0, 4.8, 42.0), Vector3(46.0, 4.8, 42.0),
	]:
		ArenaBuilder.spawn_loot_chest(root, lp, Color(0.24, 0.96, 0.64))

	# Floating jade energy particles, falling leaves & soft glowing sunrise dust.
	ArenaBuilder.add_particles(root, Vector3(0.0, 3.5, 0.0), Vector3(70.0, 2.5, 70.0), Color(0.24, 0.98, 0.66), 36, Vector3.UP, Vector3(0.0, 0.6, 0.0), 0.6, 1.5, 4.2, 0.28)
	ArenaBuilder.add_particles(root, Vector3(0.0, 10.5, 0.0), Vector3(68.0, 3.5, 68.0), Color(1.0, 0.72, 0.42), 28, Vector3(0.8, -1.0, 0.3), Vector3(0.15, -0.35, 0.0), 1.0, 2.0, 5.2, 0.24)
