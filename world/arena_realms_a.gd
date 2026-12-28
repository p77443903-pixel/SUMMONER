class_name ArenaRealmsA
extends RefCounted
## Handcrafted 400m x 400m battle royale arenas:
## 01. Heaven Kingdom — The Celestial Throne
## 02. Dark Haunted World — The Forgotten Bell Tower
## 03. Shadow Guild — The Obsidian Guild Sanctum


# =========================================================================
# 01. HEAVEN KINGDOM — THE CELESTIAL THRONE (400m x 400m)
# =========================================================================

static func build_heaven_kingdom(root: Node3D, _radius: float, m_marble: ShaderMaterial, m_gold: ShaderMaterial, m_cyan: ShaderMaterial) -> void:
	var m_cloud := ArenaBuilder.toon(Color(0.98, 0.96, 0.92), Color(0.84, 0.80, 0.90), Color(1.0, 0.92, 0.72), 0.16, 0.25)
	var m_sun_disc := ArenaBuilder.unshaded(Color(1.0, 0.95, 0.72), 0.96)
	var m_gold_emit := ArenaBuilder.toon(Color(1.0, 0.82, 0.26), Color(0.70, 0.50, 0.12), Color(1.0, 0.78, 0.20), 1.3, 0.30)
	var m_road := ArenaBuilder.toon(Color(0.76, 0.72, 0.60), Color(0.46, 0.44, 0.42), Color(1.0, 0.86, 0.44), 0.08, 0.12)
	var m_garden := ArenaBuilder.toon(Color(0.24, 0.66, 0.52), Color(0.12, 0.34, 0.30), Color.BLACK, 0.0, 0.12)

	# Massive Luminous Sun in the distant North celestial sky.
	ArenaBuilder.sphere(root, Vector3(0.0, 62.0, -290.0), 34.0, Vector3(1.0, 1.0, 0.18), m_sun_disc)

	# Glowing sun-shaped arcane floor rune rings.
	ArenaBuilder.torus(root, Vector3(0.0, 0.06, 0.0), 18.5, 0.38, m_gold)
	ArenaBuilder.torus(root, Vector3(0.0, 0.06, 0.0), 42.0, 0.32, m_cyan)
	ArenaBuilder.torus(root, Vector3(0.0, 0.06, 0.0), 86.0, 0.34, m_gold)

	# Golden marble road network linking central Throne to outer celestial compounds.
	for target_p: Vector3 in [
		Vector3(0, 0, -118), Vector3(0, 0, 118),
		Vector3(-118, 0, -28), Vector3(118, 0, -28),
		Vector3(-112, 0, 96), Vector3(112, 0, 96),
	]:
		ArenaBuilder.build_road_strip(root, Vector3.ZERO, target_p, 6.2, m_road)

	# Central 30x30 Hot-Drop Landmark: THE CELESTIAL THRONE.
	var throne_base := ArenaBuilder.static_box(root, Vector3(0.0, 1.4, 0.0), Vector3(30.0, 2.8, 30.0), m_marble)
	throne_base.set_meta("is_high_ground", true)
	ArenaBuilder.box(root, Vector3(0.0, 2.86, 0.0), Vector3(30.8, 0.24, 30.8), m_gold)
	ArenaBuilder.static_box(root, Vector3(0.0, 3.6, -9.5), Vector3(10.0, 1.6, 6.2), m_gold)
	ArenaBuilder.static_box(root, Vector3(0.0, 6.8, -11.5), Vector3(5.6, 5.2, 1.6), m_gold)
	ArenaBuilder.static_box(root, Vector3(-2.6, 5.1, -9.5), Vector3(1.1, 1.8, 3.8), m_gold)
	ArenaBuilder.static_box(root, Vector3(2.6, 5.1, -9.5), Vector3(1.1, 1.8, 3.8), m_gold)
	var sun_halo := ArenaBuilder.torus(root, Vector3(0.0, 8.6, -11.5), 4.6, 0.36, m_gold_emit)
	sun_halo.rotation.x = PI * 0.5
	sun_halo.scale = Vector3.ONE
	var orb := ArenaBuilder.crystal(root, Vector3(0.0, 10.6, 0.0), 1.8, 4.2, m_cyan)
	ArenaBuilder.add_drifter(orb, 0.55, 1.5, 0.75, Vector3.ZERO, 0.0, 0.0, 0.3)

	# 4 Wide Golden Ramps connecting ground -> Celestial Throne.
	for dir: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		var p_low: Vector3 = dir * 23.0
		var p_high: Vector3 = dir * 14.8 + Vector3(0.0, 2.8, 0.0)
		var r := ArenaBuilder.static_ramp(root, p_low, p_high, 4.8, 0.55, m_marble)
		ArenaBuilder.box(r, Vector3(-2.45, 0.16, 0.0), Vector3(0.24, 0.28, 8.8), m_gold)
		ArenaBuilder.box(r, Vector3(2.45, 0.16, 0.0), Vector3(0.24, 0.28, 8.8), m_gold)

	# 4 Surrounding Marble Watchtowers + Celestial Bridges (South view stays clear).
	for tp: Array in [
		[Vector3(-42, 0, -42), Vector3(0, 0, 1)],
		[Vector3(42, 0, -42), Vector3(0, 0, 1)],
		[Vector3(-42, 0, 42), Vector3(0, 0, -1)],
		[Vector3(42, 0, 42), Vector3(0, 0, -1)],
	]:
		ArenaBuilder.build_watchtower(root, tp[0] as Vector3, 5.2, 10.0, m_marble, m_gold, tp[1] as Vector3, true)
	ArenaBuilder.build_bridge(root, Vector3(-37.0, 5.2, -42.0), Vector3(37.0, 5.2, -42.0), 4.2, m_marble, m_gold)
	ArenaBuilder.build_bridge(root, Vector3(-42.0, 5.2, -37.0), Vector3(-42.0, 5.2, 37.0), 4.2, m_marble, m_gold)
	ArenaBuilder.build_bridge(root, Vector3(42.0, 5.2, -37.0), Vector3(42.0, 5.2, 37.0), 4.2, m_marble, m_gold)

	# 2 Concealed Tactical Side Passages beneath elevated arches.
	ArenaBuilder.build_arch_tunnel(root, Vector3(-29.0, 0.0, 0.0), 22.0, 6.2, 4.2, 0.0, m_marble, m_gold)
	ArenaBuilder.build_arch_tunnel(root, Vector3(29.0, 0.0, 0.0), 22.0, 6.2, 4.2, 0.0, m_marble, m_gold)

	# Outer 400m Named Compounds: SUNFIRE CITADEL, SACRED GARDEN, AETHER CATHEDRAL, MARBLE ARCHWAY, TREASURE SANCTUM, DAWN BRIDGE.
	ArenaBuilder.build_enterable_house(root, Vector3(0, 0, -118), Vector3(20, 6.0, 16), 0.0, m_marble, m_gold, m_cyan)
	ArenaBuilder.build_watchtower(root, Vector3(-24, 0, -124), 5.6, 9.0, m_marble, m_gold, Vector3(1, 0, 0), true)
	ArenaBuilder.build_watchtower(root, Vector3(24, 0, -124), 5.6, 9.0, m_marble, m_gold, Vector3(-1, 0, 0), true)
	ArenaBuilder.build_enterable_house(root, Vector3(-118, 0, -28), Vector3(18, 5.2, 14), 0.4, m_marble, m_garden, m_gold)
	ArenaBuilder.build_enterable_house(root, Vector3(118, 0, -28), Vector3(18, 6.2, 16), -0.4, m_marble, m_gold, m_cyan)
	ArenaBuilder.build_enterable_house(root, Vector3(-112, 0, 96), Vector3(16, 5.0, 14), 0.8, m_marble, m_gold, m_cyan)
	ArenaBuilder.build_enterable_house(root, Vector3(112, 0, 96), Vector3(16, 5.4, 14), -0.8, m_marble, m_gold, m_cyan)
	ArenaBuilder.build_arch_tunnel(root, Vector3(0, 0, 118), 18.0, 8.0, 5.5, 1.57, m_marble, m_gold)

	# Climbable Celestial Hills / Elevated Sanctuaries.
	ArenaBuilder.build_hill_mound(root, Vector3(-86, 0, -96), 12.0, 18.0, 5.2, m_marble, m_gold)
	ArenaBuilder.build_hill_mound(root, Vector3(86, 0, -96), 12.0, 18.0, 5.2, m_marble, m_gold)

	# Sacred Garden batched trees (1 draw call).
	var g_xf: Array[Transform3D] = []
	for i: int in range(28):
		var ang: float = (float(i) / 28.0) * TAU
		var d: float = 16.0 + float(i % 3) * 8.0
		g_xf.append(Transform3D(Basis.IDENTITY, Vector3(-118.0 + cos(ang) * d, 4.2, -28.0 + sin(ang) * d)))
	ArenaBuilder.scatter_multimesh_cyls(root, g_xf, 1.6, 2.4, 8.4, 6, m_garden)

	# 12 Broken Divine Colonnade Pillars (tactical cover ring).
	for i: int in range(12):
		var a: float = (float(i) / 12.0) * TAU + 0.26
		var r_pos: float = 68.0 if i % 2 == 0 else 28.0
		var px: float = cos(a) * r_pos
		var pz: float = sin(a) * r_pos
		if absf(px) < 16.0 and absf(pz) > 22.0 and absf(pz) < 44.0:
			continue
		var h: float = 7.5 if i % 2 == 0 else 3.2
		var pil := ArenaBuilder.static_cyl(root, Vector3(px, h * 0.5, pz), 1.15, 1.35, h, 8, m_marble)
		ArenaBuilder.box(pil, Vector3(0.0, h * 0.5 + 0.25, 0.0), Vector3(2.9, 0.5, 2.9), m_gold)

	# Golden Waterfalls cascading off outer floating sanctuary edges.
	for w_pos: Array in [
		[Vector3(-124.0, 0.0, -138.0), 0.78],
		[Vector3(124.0, 0.0, -138.0), -0.78],
		[Vector3(0.0, 0.0, -190.0), 0.0],
	]:
		ArenaBuilder.build_waterfall(root, w_pos[0] as Vector3, 12.0, 34.0, Color(1.0, 0.86, 0.34), float(w_pos[1]))

	# 8 Varied Loot Containers (supply/rare/legendary/hidden).
	var h_chests: Array = [
		[Vector3(-9.0, 2.8, 4.0), "legendary_vault", 1],
		[Vector3(9.0, 2.8, 4.0), "rare_chest", 2],
		[Vector3(-42.0, 5.2, -42.0), "rare_chest", 3],
		[Vector3(42.0, 5.2, -42.0), "rare_chest", 4],
		[Vector3(0.0, 0.2, -118.0), "legendary_vault", 5],
		[Vector3(-118.0, 0.2, -28.0), "hidden_treasure", 6],
		[Vector3(118.0, 0.2, -28.0), "supply_crate", 7],
		[Vector3(112.0, 0.2, 96.0), "hidden_treasure", 8],
	]
	for hc: Array in h_chests:
		ArenaBuilder.spawn_loot_chest(root, hc[0] as Vector3, Color(1.0, 0.84, 0.24), hc[1] as String, int(hc[2]))

	# 5 Celestial Traps (laser barriers, falling divine pillars, sacred spikes).
	ArenaBuilder.spawn_trap(root, Vector3(-16.0, 0.0, 14.0), "laser", Color(0.28, 0.92, 1.0), 18.0)
	ArenaBuilder.spawn_trap(root, Vector3(16.0, 0.0, 14.0), "laser", Color(0.28, 0.92, 1.0), 18.0)
	ArenaBuilder.spawn_trap(root, Vector3(0.0, 0.0, -68.0), "pillar", Color(1.0, 0.80, 0.22), 24.0)
	ArenaBuilder.spawn_trap(root, Vector3(-68.0, 0.0, -14.0), "spikes", Color(1.0, 0.84, 0.26), 16.0)
	ArenaBuilder.spawn_trap(root, Vector3(68.0, 0.0, -14.0), "pillar", Color(1.0, 0.80, 0.22), 24.0)

	# Celestial Birds wildlife.
	for i: int in range(6):
		ArenaBuilder.spawn_wildlife(root, "bird", Color(0.98, 0.96, 0.90), Color(1.0, 0.84, 0.28), Vector3(cos(i) * 48.0, 14.0 + float(i % 3) * 4.0, sin(i) * 48.0), 22.0, float(i) * 1.1)

	# Distant floating kingdoms & clouds outside 200m playable ring.
	for i: int in range(8):
		var ang: float = (float(i) / 8.0) * TAU + 0.2
		var d: float = 248.0 + float(i % 2) * 28.0
		var isl := Node3D.new()
		isl.position = Vector3(cos(ang) * d, 18.0 + float(i % 3) * 12.0, sin(ang) * d)
		root.add_child(isl)
		var base := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 14.0
		cm.bottom_radius = 2.5
		cm.height = 18.0
		cm.radial_segments = 8
		base.mesh = cm
		base.material_override = m_marble
		isl.add_child(base)
		ArenaBuilder.box(isl, Vector3(0.0, 9.6, 0.0), Vector3(15.0, 1.4, 15.0), m_gold)
		ArenaBuilder.crystal(isl, Vector3(0.0, 17.5, 0.0), 2.5, 7.2, m_cyan)
		ArenaBuilder.add_drifter(isl, 1.8, 0.4, 0.06, Vector3.ZERO, 0.0, 0.0, float(i))

	for i: int in range(10):
		var ang: float = (float(i) / 10.0) * TAU
		var cl := Node3D.new()
		cl.position = Vector3(cos(ang) * 265.0, 48.0 + float(i % 3) * 10.0, sin(ang) * 265.0)
		root.add_child(cl)
		ArenaBuilder.sphere(cl, Vector3.ZERO, 11.0, Vector3(2.2, 0.65, 1.1), m_cloud)
		ArenaBuilder.sphere(cl, Vector3(11.5, -1.0, 1.2), 7.5, Vector3(1.8, 0.55, 1.0), m_cloud)
		ArenaBuilder.add_drifter(cl, 0.8, 0.3, 0.0, Vector3(cos(ang + 1.5), 0.0, sin(ang + 1.5)), 8.0, 0.12, float(i))

	ArenaBuilder.add_particles(root, Vector3(0.0, 3.5, 0.0), Vector3(95.0, 2.5, 95.0), Color(1.0, 0.88, 0.36), 44, Vector3.UP, Vector3(0.0, 0.55, 0.0), 0.6, 1.6, 4.2, 0.28)
	ArenaBuilder.add_particles(root, Vector3(0.0, 12.0, 0.0), Vector3(85.0, 5.0, 85.0), Color(0.98, 0.98, 1.0), 22, Vector3(0.6, -1.0, 0.2), Vector3(0.15, -0.25, 0.0), 0.8, 1.6, 5.5, 0.34)


# =========================================================================
# 02. DARK HAUNTED WORLD — THE FORGOTTEN BELL TOWER (400m x 400m)
# =========================================================================

static func build_dark_haunted_world(root: Node3D, _radius: float, m_purple: ShaderMaterial, m_teal: ShaderMaterial) -> void:
	var m_stone := ArenaBuilder.toon(Color(0.26, 0.27, 0.36), Color(0.12, 0.12, 0.22), Color.BLACK, 0.0, 0.16)
	var m_dark := ArenaBuilder.toon(Color(0.11, 0.10, 0.18), Color(0.05, 0.05, 0.11), Color.BLACK, 0.0, 0.20)
	var m_road := ArenaBuilder.toon(Color(0.16, 0.15, 0.22), Color(0.08, 0.08, 0.14), Color.BLACK, 0.0, 0.10)
	var m_crimson_moon := ArenaBuilder.unshaded(Color(0.96, 0.24, 0.28), 0.96)
	var m_fog_plane := ArenaBuilder.unshaded(Color(0.32, 0.20, 0.52), 0.18)

	# Oversized Crimson Moon + Distant Ruined Castles beyond 200m.
	ArenaBuilder.sphere(root, Vector3(0.0, 58.0, -285.0), 36.0, Vector3(1.0, 1.0, 0.18), m_crimson_moon)
	for i: int in range(6):
		var ang: float = (float(i) / 6.0) * TAU + 0.4
		var cp: Vector3 = Vector3(cos(ang) * 255.0, 0.0, sin(ang) * 255.0)
		ArenaBuilder.box(root, cp + Vector3(0.0, 18.0, 0.0), Vector3(18.0, 36.0, 14.0), m_dark)
		ArenaBuilder.box(root, cp + Vector3(-7.0, 29.0, 0.0), Vector3(6.0, 20.0, 6.0), m_dark)
		ArenaBuilder.box(root, cp + Vector3(7.0, 24.0, 0.0), Vector3(6.0, 16.0, 6.0), m_dark)

	# Fog-covered cobblestone road network.
	for target_p: Vector3 in [
		Vector3(0, 0, -120), Vector3(0, 0, 120),
		Vector3(-120, 0, -28), Vector3(120, 0, -28),
		Vector3(-108, 0, 96), Vector3(108, 0, 96),
	]:
		ArenaBuilder.build_road_strip(root, Vector3.ZERO, target_p, 6.0, m_road)

	# Central 30x30 Hot-Drop Landmark: THE FORGOTTEN BELL TOWER.
	var base := ArenaBuilder.static_box(root, Vector3(0.0, 1.5, 0.0), Vector3(30.0, 3.0, 30.0), m_stone)
	base.set_meta("is_high_ground", true)
	ArenaBuilder.box(root, Vector3(0.0, 3.08, 0.0), Vector3(30.8, 0.24, 30.8), m_purple)
	for sx: float in [-4.8, 4.8]:
		for sz: float in [-4.8, 4.8]:
			ArenaBuilder.static_box(root, Vector3(sx, 11.5, sz), Vector3(2.2, 17.0, 2.2), m_dark)
	ArenaBuilder.box(root, Vector3(0.0, 20.5, 0.0), Vector3(13.6, 1.8, 13.6), m_stone)
	ArenaBuilder.box(root, Vector3(0.0, 25.0, 0.0), Vector3(8.4, 8.2, 8.4), m_dark)
	ArenaBuilder.sphere(root, Vector3(0.0, 15.2, 0.0), 2.4, Vector3(1.0, 1.35, 1.0), m_purple)
	var ghost_bell := ArenaBuilder.crystal(root, Vector3(0.0, 11.0, 0.0), 1.4, 3.4, m_teal)
	ArenaBuilder.add_drifter(ghost_bell, 0.45, 1.8, 0.9, Vector3.ZERO, 0.0, 0.0, 0.0)

	for dir: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		ArenaBuilder.static_ramp(root, dir * 23.5, dir * 14.8 + Vector3(0.0, 3.0, 0.0), 4.6, 0.55, m_stone)

	# 4 Elevated Gothic Rooftop Towers + Broken Bridges.
	for tp: Array in [
		[Vector3(-46, 0, -40), Vector3(0, 0, 1)],
		[Vector3(46, 0, -40), Vector3(0, 0, 1)],
		[Vector3(-46, 0, 40), Vector3(0, 0, -1)],
		[Vector3(46, 0, 40), Vector3(0, 0, -1)],
	]:
		ArenaBuilder.build_watchtower(root, tp[0] as Vector3, 4.8, 10.5, m_stone, m_purple, tp[1] as Vector3, true)
	ArenaBuilder.build_bridge(root, Vector3(-40.5, 4.8, -40.0), Vector3(-12.0, 4.8, -40.0), 3.8, m_stone, m_purple)
	ArenaBuilder.build_bridge(root, Vector3(12.0, 4.8, -40.0), Vector3(40.5, 4.8, -40.0), 3.8, m_stone, m_purple)

	# 2 Concealed Crypt Passages.
	ArenaBuilder.build_arch_tunnel(root, Vector3(-30.0, 0.0, 0.0), 26.0, 6.4, 4.4, 0.0, m_dark, m_purple)
	ArenaBuilder.build_arch_tunnel(root, Vector3(30.0, 0.0, 0.0), 26.0, 6.4, 4.4, 0.0, m_dark, m_purple)

	# Outer 400m Compounds: HAUNTED MANSION, GRAVEYARD, BROKEN CATHEDRAL, ABANDONED TOWN, CURSED CRYPTS.
	ArenaBuilder.build_enterable_house(root, Vector3(0, 0, -120), Vector3(24, 7.0, 18), 0.0, m_dark, m_stone, m_purple)
	ArenaBuilder.build_enterable_house(root, Vector3(120, 0, -28), Vector3(20, 6.5, 15), -0.5, m_stone, m_dark, m_teal)
	ArenaBuilder.build_enterable_house(root, Vector3(-108, 0, 96), Vector3(14, 4.8, 12), 0.3, m_stone, m_dark, m_purple)
	ArenaBuilder.build_enterable_house(root, Vector3(-128, 0, 82), Vector3(12, 4.5, 11), -0.6, m_stone, m_dark, m_purple)
	ArenaBuilder.build_arch_tunnel(root, Vector3(108, 0, 96), 24.0, 7.0, 4.6, 0.78, m_dark, m_teal)
	ArenaBuilder.build_hill_mound(root, Vector3(-86, 0, -96), 11.0, 17.0, 4.8, m_stone, m_purple)
	ArenaBuilder.build_hill_mound(root, Vector3(86, 0, -96), 11.0, 17.0, 4.8, m_stone, m_purple)

	# Tombstones at Old Graveyard + mid-ring cover.
	for i: int in range(16):
		var a: float = (float(i) / 16.0) * TAU + 0.15
		var d: float = 64.0 if i % 2 == 0 else 28.0
		var pos := Vector3(cos(a) * d, 0.0, sin(a) * d)
		var st := ArenaBuilder.waist_cover(root, pos, Vector3(4.2, 1.8, 1.0), -a, m_stone, m_purple)
		ArenaBuilder.box(st, Vector3(0.0, 0.15, 0.56), Vector3(0.8, 0.9, 0.12), m_teal)
	for gx: int in range(3):
		for gz: int in range(3):
			ArenaBuilder.waist_cover(root, Vector3(-130.0 + float(gx) * 10.0, 0.0, -38.0 + float(gz) * 10.0), Vector3(2.4, 2.0, 0.9), 0.15, m_stone, m_teal)

	# Dead Forest trees + spectral lanterns.
	for i: int in range(24):
		var a: float = (float(i) / 24.0) * TAU + 0.18
		var d: float = 136.0 + float(i % 2) * 28.0
		var pos := Vector3(cos(a) * d, 0.0, sin(a) * d)
		var tree := CorruptedTree.new()
		tree.tree_scale = 1.75
		tree.position = pos
		tree.rotation.y = a
		root.add_child(tree)
		if i % 3 == 0:
			ArenaBuilder.sphere(root, pos + Vector3(-cos(a) * 1.6, 4.6, -sin(a) * 1.6), 0.54, Vector3(0.85, 1.3, 0.85), m_teal)

	for fp: Vector3 in [Vector3(-42, 0.55, 12), Vector3(42, 0.55, 12), Vector3(0, 0.55, -72), Vector3(0, 0.55, 72)]:
		var plane := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(46.0, 34.0)
		plane.mesh = pm
		plane.position = fp
		plane.material_override = m_fog_plane
		plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(plane)

	# 8 Varied Loot Containers.
	for hc: Array in [
		[Vector3(-9.5, 3.0, 6.0), "cursed_chest", 11],
		[Vector3(9.5, 3.0, 6.0), "rare_chest", 12],
		[Vector3(-46.0, 4.8, -40.0), "cursed_chest", 13],
		[Vector3(46.0, 4.8, -40.0), "supply_crate", 14],
		[Vector3(0.0, 0.2, -120.0), "legendary_vault", 15],
		[Vector3(-120.0, 0.2, -28.0), "hidden_treasure", 16],
		[Vector3(120.0, 0.2, -28.0), "cursed_chest", 17],
		[Vector3(108.0, 0.2, 96.0), "rare_chest", 18],
	]:
		ArenaBuilder.spawn_loot_chest(root, hc[0] as Vector3, Color(0.28, 0.96, 0.88), hc[1] as String, int(hc[2]))

	# 5 Haunted Traps.
	ArenaBuilder.spawn_trap(root, Vector3(-16.0, 0.0, 14.0), "cursed", Color(0.66, 0.28, 0.98), 20.0)
	ArenaBuilder.spawn_trap(root, Vector3(16.0, 0.0, 14.0), "spikes", Color(0.26, 0.96, 0.88), 18.0)
	ArenaBuilder.spawn_trap(root, Vector3(0.0, 0.0, -72.0), "cursed", Color(0.66, 0.28, 0.98), 22.0)
	ArenaBuilder.spawn_trap(root, Vector3(-72.0, 0.0, -16.0), "barrel", Color(0.96, 0.24, 0.36), 28.0)
	ArenaBuilder.spawn_trap(root, Vector3(72.0, 0.0, -16.0), "spikes", Color(0.26, 0.96, 0.88), 18.0)

	# Spectral Bats wildlife.
	for i: int in range(6):
		ArenaBuilder.spawn_wildlife(root, "bat", Color(0.18, 0.12, 0.28), Color(0.32, 0.98, 0.92), Vector3(cos(i) * 44.0, 11.0 + float(i % 3) * 3.0, sin(i) * 44.0), 20.0, float(i) * 1.05)

	ArenaBuilder.add_particles(root, Vector3(0.0, 2.5, 0.0), Vector3(95.0, 2.0, 95.0), Color(0.28, 0.96, 0.92), 38, Vector3.UP, Vector3(0.0, 0.45, 0.0), 0.5, 1.3, 4.0, 0.30)
	ArenaBuilder.add_particles(root, Vector3(0.0, 10.0, 0.0), Vector3(95.0, 4.0, 95.0), Color(0.10, 0.08, 0.14), 26, Vector3(0.5, -1.0, 0.2), Vector3(0.0, -0.35, 0.0), 0.8, 1.8, 4.8, 0.26)


# =========================================================================
# 03. SHADOW GUILD — THE OBSIDIAN GUILD SANCTUM (400m x 400m)
# =========================================================================

static func build_shadow_guild(root: Node3D, radius: float, m_slate: ShaderMaterial, m_crimson: ShaderMaterial, m_glow: ShaderMaterial) -> void:
	var m_dark := ArenaBuilder.toon(Color(0.09, 0.10, 0.16), Color(0.05, 0.05, 0.11), Color.BLACK, 0.0, 0.24)
	var m_wood := ArenaBuilder.toon(Color(0.26, 0.17, 0.14), Color(0.14, 0.08, 0.07), Color.BLACK, 0.0, 0.12)
	var m_road := ArenaBuilder.toon(Color(0.22, 0.20, 0.24), Color(0.12, 0.10, 0.14), Color.BLACK, 0.0, 0.08)
	var m_bamboo := ArenaBuilder.toon(Color(0.18, 0.46, 0.24), Color(0.08, 0.22, 0.12), Color.BLACK, 0.0, 0.14)
	var m_moon := ArenaBuilder.unshaded(Color(0.94, 0.96, 1.0), 0.98)
	var m_peak := ArenaBuilder.toon(Color(0.08, 0.08, 0.16), Color(0.04, 0.04, 0.10), Color.BLACK, 0.0, 0.06)

	# Giant Pale Moon & Silhouetted Mountains beyond 200m.
	ArenaBuilder.sphere(root, Vector3(0.0, 56.0, -285.0), 34.0, Vector3(1.0, 1.0, 0.18), m_moon)
	for i: int in range(10):
		var a: float = (float(i) / 10.0) * TAU + 0.1
		var pk := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 3.0
		cm.bottom_radius = 34.0
		cm.height = 58.0 + float(i % 3) * 20.0
		cm.radial_segments = 6
		pk.mesh = cm
		pk.position = Vector3(cos(a) * 268.0, 20.0, sin(a) * 268.0)
		pk.material_override = m_peak
		root.add_child(pk)

	# Stone fortress road network.
	for target_p: Vector3 in [
		Vector3(0, 0, -124), Vector3(0, 0, 124),
		Vector3(-124, 0, -34), Vector3(124, 0, -34),
		Vector3(-114, 0, 102), Vector3(114, 0, 102),
	]:
		ArenaBuilder.build_road_strip(root, Vector3.ZERO, target_p, 5.8, m_road)

	# Central 30x30 Hot-Drop Landmark: THE OBSIDIAN GUILD SANCTUM.
	var sanctum := ArenaBuilder.static_box(root, Vector3(0.0, 1.5, 0.0), Vector3(30.0, 3.0, 30.0), m_dark)
	sanctum.set_meta("is_high_ground", true)
	ArenaBuilder.box(root, Vector3(0.0, 3.08, 0.0), Vector3(31.0, 0.26, 31.0), m_crimson)
	for sx: float in [-7.5, 7.5]:
		for sz: float in [-7.5, 7.5]:
			ArenaBuilder.static_box(root, Vector3(sx, 7.5, sz), Vector3(1.8, 9.0, 1.8), m_dark)
	ArenaBuilder.box(root, Vector3(0.0, 12.2, 0.0), Vector3(20.0, 1.2, 20.0), m_slate)
	ArenaBuilder.box(root, Vector3(0.0, 13.0, 0.0), Vector3(22.0, 0.65, 22.0), m_crimson)
	ArenaBuilder.box(root, Vector3(0.0, 16.2, 0.0), Vector3(11.0, 5.2, 11.0), m_dark)
	ArenaBuilder.box(root, Vector3(0.0, 19.2, 0.0), Vector3(14.5, 0.9, 14.5), m_crimson)
	for bx: float in [-11.0, 11.0]:
		ArenaBuilder.box(root, Vector3(bx, 7.2, 14.8), Vector3(1.8, 6.2, 0.25), m_crimson)
		ArenaBuilder.box(root, Vector3(bx, 7.2, 15.0), Vector3(0.7, 0.7, 0.20), m_glow)

	for dir: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		ArenaBuilder.static_ramp(root, dir * 23.8, dir * 14.8 + Vector3(0.0, 3.0, 0.0), 4.6, 0.50, m_wood)

	# 4 Elevated Pagoda Rooftop Towers + Rooftop Bridges.
	for tp: Array in [
		[Vector3(-44, 0, -42), Vector3(0, 0, 1)],
		[Vector3(44, 0, -42), Vector3(0, 0, 1)],
		[Vector3(-44, 0, 42), Vector3(0, 0, -1)],
		[Vector3(44, 0, 42), Vector3(0, 0, -1)],
	]:
		ArenaBuilder.build_watchtower(root, tp[0] as Vector3, 5.0, 11.0, m_dark, m_crimson, tp[1] as Vector3, true)
	ArenaBuilder.build_bridge(root, Vector3(-38.5, 5.0, -42.0), Vector3(38.5, 5.0, -42.0), 3.6, m_wood, m_crimson)
	ArenaBuilder.build_bridge(root, Vector3(-44.0, 5.0, -36.5), Vector3(-44.0, 5.0, 36.5), 3.6, m_wood, m_crimson)
	ArenaBuilder.build_bridge(root, Vector3(44.0, 5.0, -36.5), Vector3(44.0, 5.0, 36.5), 3.6, m_wood, m_crimson)

	# 2 Underground/Hidden Side Passages.
	ArenaBuilder.build_arch_tunnel(root, Vector3(-30.0, 0.0, 0.0), 26.0, 6.2, 4.4, 0.0, m_dark, m_crimson)
	ArenaBuilder.build_arch_tunnel(root, Vector3(30.0, 0.0, 0.0), 26.0, 6.2, 4.4, 0.0, m_dark, m_crimson)

	# Outer 400m Compounds: NORTH FORTRESS, LANTERN VILLAGE, TRAINING GROUNDS, BAMBOO HIDEOUT, ARMORY VAULT, SOUTH GATEHOUSE.
	ArenaBuilder.build_enterable_house(root, Vector3(0, 0, -124), Vector3(22, 6.2, 16), 0.0, m_dark, m_slate, m_crimson)
	ArenaBuilder.build_enterable_house(root, Vector3(-124, 0, -34), Vector3(15, 5.0, 12), 0.3, m_wood, m_dark, m_crimson)
	ArenaBuilder.build_enterable_house(root, Vector3(-104, 0, -52), Vector3(13, 4.8, 11), -0.4, m_wood, m_dark, m_crimson)
	ArenaBuilder.build_enterable_house(root, Vector3(124, 0, -34), Vector3(18, 5.2, 14), -0.3, m_dark, m_wood, m_crimson)
	ArenaBuilder.build_enterable_house(root, Vector3(-114, 0, 102), Vector3(15, 4.8, 12), 0.7, m_wood, m_dark, m_crimson)
	ArenaBuilder.build_enterable_house(root, Vector3(114, 0, 102), Vector3(16, 5.6, 14), -0.7, m_dark, m_slate, m_crimson)
	ArenaBuilder.build_arch_tunnel(root, Vector3(0, 0, 124), 18.0, 8.0, 5.2, 1.57, m_dark, m_crimson)
	ArenaBuilder.build_hill_mound(root, Vector3(-92, 0, -104), 12.0, 18.0, 5.2, m_slate, m_crimson)
	ArenaBuilder.build_hill_mound(root, Vector3(92, 0, -104), 12.0, 18.0, 5.2, m_slate, m_crimson)

	# Batched MultiMesh Bamboo Forests in outer quadrants (1 draw call).
	var bamboo_xforms: Array[Transform3D] = []
	for qx: float in [-1.0, 1.0]:
		for qz: float in [-1.0, 1.0]:
			for i: int in range(28):
				var bx: float = qx * (138.0 + float(i % 7) * 7.5)
				var bz: float = qz * (138.0 + float(i / 7) * 11.5)
				bamboo_xforms.append(Transform3D(Basis.IDENTITY, Vector3(bx, 6.4, bz)))
	ArenaBuilder.scatter_multimesh_cyls(root, bamboo_xforms, 0.36, 0.42, 12.8, 6, m_bamboo)

	# Tactical Courtyard Walls + Lanterns.
	for i: int in range(10):
		var a: float = (float(i) / 10.0) * TAU + 0.35
		var pos := Vector3(cos(a) * 68.0, 0.0, sin(a) * 68.0)
		ArenaBuilder.waist_cover(root, pos, Vector3(8.5, 2.2, 1.2), -a, m_dark, m_crimson)
		ArenaBuilder.sphere(root, pos + Vector3(0.0, 3.3, 0.0), 0.56, Vector3(0.85, 1.25, 0.85), m_glow)

	# Outer rooftop parapet wall.
	for w: Array in [
		[Vector3(0, 1.4, -radius + 1.2), Vector3(radius * 2.0, 2.8, 1.8)],
		[Vector3(0, 1.4, radius - 1.2), Vector3(radius * 2.0, 2.8, 1.8)],
		[Vector3(-radius + 1.2, 1.4, 0), Vector3(1.8, 2.8, radius * 2.0)],
		[Vector3(radius - 1.2, 1.4, 0), Vector3(1.8, 2.8, radius * 2.0)],
	]:
		ArenaBuilder.static_box(root, w[0] as Vector3, w[1] as Vector3, m_slate)

	# 8 Varied Loot Containers.
	for hc: Array in [
		[Vector3(-10.0, 3.0, 4.0), "rare_chest", 21],
		[Vector3(10.0, 3.0, 4.0), "hidden_treasure", 22],
		[Vector3(-44.0, 5.0, -42.0), "supply_crate", 23],
		[Vector3(44.0, 5.0, -42.0), "rare_chest", 24],
		[Vector3(0.0, 0.2, -124.0), "legendary_vault", 25],
		[Vector3(-124.0, 0.2, -34.0), "supply_crate", 26],
		[Vector3(124.0, 0.2, -34.0), "hidden_treasure", 27],
		[Vector3(114.0, 0.2, 102.0), "legendary_vault", 28],
	]:
		ArenaBuilder.spawn_loot_chest(root, hc[0] as Vector3, Color(1.0, 0.30, 0.28), hc[1] as String, int(hc[2]))

	# 5 Assassin Traps (poison dart plates, hidden spikes, explosive barrels).
	ArenaBuilder.spawn_trap(root, Vector3(-16.0, 0.0, 14.0), "poison_dart", Color(0.24, 0.98, 0.44), 16.0)
	ArenaBuilder.spawn_trap(root, Vector3(16.0, 0.0, 14.0), "spikes", Color(1.0, 0.26, 0.28), 20.0)
	ArenaBuilder.spawn_trap(root, Vector3(0.0, 0.0, -72.0), "poison_dart", Color(0.24, 0.98, 0.44), 16.0)
	ArenaBuilder.spawn_trap(root, Vector3(-72.0, 0.0, -18.0), "barrel", Color(1.0, 0.30, 0.22), 26.0)
	ArenaBuilder.spawn_trap(root, Vector3(72.0, 0.0, -18.0), "spikes", Color(1.0, 0.26, 0.28), 20.0)

	# Forest Birds wildlife.
	for i: int in range(6):
		ArenaBuilder.spawn_wildlife(root, "bird", Color(0.24, 0.24, 0.34), Color(1.0, 0.42, 0.48), Vector3(cos(i) * 52.0, 13.0 + float(i % 3) * 3.0, sin(i) * 52.0), 22.0, float(i) * 1.0)

	ArenaBuilder.add_particles(root, Vector3(0.0, 11.0, 0.0), Vector3(95.0, 4.0, 95.0), Color(1.0, 0.68, 0.78), 32, Vector3(0.7, -1.0, 0.3), Vector3(0.15, -0.35, 0.0), 1.0, 2.0, 5.0, 0.28)
	ArenaBuilder.add_particles(root, Vector3(0.0, 3.2, 0.0), Vector3(95.0, 2.0, 95.0), Color(1.0, 0.26, 0.22), 28, Vector3.UP, Vector3(0.0, 0.5, 0.0), 0.7, 1.6, 3.8, 0.24)
	ArenaBuilder.add_particles(root, Vector3(0.0, 2.0, 0.0), Vector3(85.0, 1.0, 85.0), Color(0.12, 0.12, 0.16), 16, Vector3.UP, Vector3(0.1, 0.4, 0.0), 0.5, 1.2, 3.6, 0.75)
