class_name ArenaRealmsA
extends RefCounted
## Handcrafted "Anime x BGMI" ~65x65 arena builders for:
## 1. Heaven Kingdom (GOD's Realm)
## 2. Dark Haunted World (GHOST's Realm)
## 3. Shadow Guild (ASSASSIN's Realm)


# =========================================================================
# 1. HEAVEN KINGDOM — Celestial Anime Sanctuary
# =========================================================================

static func build_heaven_kingdom(root: Node3D, radius: float, m_marble: ShaderMaterial, m_gold: ShaderMaterial, m_cyan: ShaderMaterial) -> void:
	var m_cloud := ArenaBuilder.toon(Color(0.98, 0.96, 0.92), Color(0.84, 0.80, 0.90), Color(1.0, 0.92, 0.72), 0.14, 0.25)
	var m_gold_emit := ArenaBuilder.toon(Color(1.0, 0.82, 0.26), Color(0.72, 0.52, 0.14), Color(1.0, 0.78, 0.22), 1.25, 0.3)

	# Etched cyan-gold arcane floor rune rings.
	ArenaBuilder.torus(root, Vector3(0.0, 0.05, 0.0), 9.6, 0.24, m_gold)
	ArenaBuilder.torus(root, Vector3(0.0, 0.06, 0.0), 18.8, 0.22, m_cyan)
	ArenaBuilder.torus(root, Vector3(0.0, 0.06, 0.0), radius - 1.1, 0.44, m_gold)

	# Central Multi-Tiered Sunfire Altar (high-ground at y = 2.0m, r = 5.8m, exact collider match).
	var altar := ArenaBuilder.static_cyl(root, Vector3(0.0, 1.0, 0.0), 5.8, 5.8, 2.0, 20, m_marble)
	ArenaBuilder.torus(altar, Vector3(0.0, 1.02, 0.0), 5.82, 0.24, m_gold)
	ArenaBuilder.torus(altar, Vector3(0.0, 1.06, 0.0), 3.2, 0.20, m_cyan)
	var sun_core := ArenaBuilder.crystal(root, Vector3(0.0, 4.5, 0.0), 1.05, 2.6, m_gold_emit)
	ArenaBuilder.add_drifter(sun_core, 0.35, 1.6, 0.85, Vector3.ZERO, 0.0, 0.0, 0.4)

	# 4 Wide Stone Staircase/Ramps (N, S, E, W) leading smoothly onto Sunfire Altar.
	for dir: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		var p_low: Vector3 = dir * 11.6
		var p_high: Vector3 = dir * 5.6 + Vector3(0.0, 2.0, 0.0)
		var ramp := ArenaBuilder.static_ramp(root, p_low, p_high, 3.4, 0.5, m_marble)
		# Golden curb trim visually highlighting walkable ramps.
		ArenaBuilder.box(ramp, Vector3(-1.72, 0.14, 0.0), Vector3(0.18, 0.22, 6.4), m_gold)
		ArenaBuilder.box(ramp, Vector3(1.72, 0.14, 0.0), Vector3(0.18, 0.22, 6.4), m_gold)

	# 2 Secondary Flanking Celestial Platforms (W/E elevated sniper/duel ledges).
	for side: float in [-1.0, 1.0]:
		var plat_x: float = side * 19.5
		ArenaBuilder.static_box(root, Vector3(plat_x, 0.85, 0.0), Vector3(6.8, 1.7, 9.0), m_marble)
		ArenaBuilder.box(root, Vector3(plat_x, 1.74, 0.0), Vector3(7.1, 0.18, 9.3), m_gold)
		ArenaBuilder.static_ramp(root, Vector3(plat_x, 0.0, 9.6), Vector3(plat_x, 1.7, 4.4), 3.0, 0.45, m_marble)

	# Broken Golden Colonnade Pillars (tactical cover around mid-ring).
	for i: int in range(8):
		var a: float = (float(i) / 8.0) * TAU + 0.39
		var px: float = cos(a) * 14.8
		var pz: float = sin(a) * 14.8
		var h: float = 4.8 if i % 2 == 0 else 2.2
		var pil := ArenaBuilder.static_cyl(root, Vector3(px, h * 0.5, pz), 0.72, 0.88, h, 8, m_marble)
		ArenaBuilder.box(pil, Vector3(0.0, h * 0.5 + 0.18, 0.0), Vector3(1.9, 0.36, 1.9), m_gold)

	# Waist-high carved marble cover blocks framing outer flanking lanes.
	for cw: Array in [
		[Vector3(-7.5, 0.0, 13.5), Vector3(3.8, 1.25, 0.9), 0.28],
		[Vector3(7.5, 0.0, 13.5), Vector3(3.8, 1.25, 0.9), -0.28],
		[Vector3(-7.5, 0.0, -13.5), Vector3(3.8, 1.25, 0.9), -0.28],
		[Vector3(7.5, 0.0, -13.5), Vector3(3.8, 1.25, 0.9), 0.28],
	]:
		ArenaBuilder.waist_cover(root, cw[0] as Vector3, cw[1] as Vector3, float(cw[2]), m_marble, m_gold)

	# 4 Outer Floating Crystal Monoliths (bobbing/rotating cyan crystals).
	for c_idx: int in range(4):
		var corner: Vector2 = [Vector2(-19.5, -19.5), Vector2(19.5, -19.5), Vector2(-19.5, 19.5), Vector2(19.5, 19.5)][c_idx]
		var mon := ArenaBuilder.static_cyl(root, Vector3(corner.x, 3.0, corner.y), 1.0, 1.35, 6.0, 8, m_marble)
		ArenaBuilder.box(mon, Vector3(0.0, 3.15, 0.0), Vector3(2.8, 0.45, 2.8), m_gold)
		var cry := ArenaBuilder.crystal(root, Vector3(corner.x, 8.2, corner.y), 1.05, 3.0, m_cyan)
		ArenaBuilder.add_drifter(cry, 0.6, 1.4, 0.7, Vector3.ZERO, 0.0, 0.0, float(c_idx) * 1.4)

	# Decorative Floating Sky-Islands + Drifting White/Gold Anime Clouds outside boundary.
	for i: int in range(6):
		var ang: float = (float(i) / 6.0) * TAU + 0.25
		var dist: float = 44.0 + float(i % 2) * 8.0
		var iy: float = 5.0 + float(i % 3) * 4.5
		var isl := Node3D.new()
		isl.position = Vector3(cos(ang) * dist, iy, sin(ang) * dist)
		root.add_child(isl)
		var base := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 4.6
		cm.bottom_radius = 0.8
		cm.height = 5.4
		cm.radial_segments = 8
		base.mesh = cm
		base.material_override = m_marble
		isl.add_child(base)
		ArenaBuilder.box(isl, Vector3(0.0, 2.9, 0.0), Vector3(5.6, 0.45, 5.6), m_gold)
		ArenaBuilder.crystal(isl, Vector3(0.0, 5.8, 0.0), 0.9, 2.5, m_cyan)
		ArenaBuilder.add_drifter(isl, 0.9, 0.55, 0.08, Vector3.ZERO, 0.0, 0.0, float(i))

	for i: int in range(8):
		var ang: float = (float(i) / 8.0) * TAU
		var cl := Node3D.new()
		cl.position = Vector3(cos(ang) * 54.0, 16.0 + float(i % 3) * 3.5, sin(ang) * 54.0)
		root.add_child(cl)
		ArenaBuilder.sphere(cl, Vector3.ZERO, 2.8, Vector3(1.8, 0.65, 1.0), m_cloud)
		ArenaBuilder.sphere(cl, Vector3(2.8, -0.3, 0.4), 2.1, Vector3(1.5, 0.55, 1.0), m_cloud)
		ArenaBuilder.sphere(cl, Vector3(-2.6, -0.2, -0.3), 2.0, Vector3(1.4, 0.55, 1.0), m_cloud)
		ArenaBuilder.add_drifter(cl, 0.45, 0.4, 0.0, Vector3(cos(ang + 1.5), 0.0, sin(ang + 1.5)), 4.5, 0.16, float(i))

	# Rising golden mana motes.
	ArenaBuilder.add_particles(root, Vector3(0.0, 1.2, 0.0), Vector3(24.0, 0.8, 24.0), Color(1.0, 0.88, 0.36), 34, Vector3.UP, Vector3(0.0, 0.65, 0.0), 0.5, 1.4, 3.6, 0.22)


# =========================================================================
# 2. DARK HAUNTED WORLD — Cursed Anime Graveyard
# =========================================================================

static func build_dark_haunted_world(root: Node3D, radius: float, m_purple: ShaderMaterial, m_teal: ShaderMaterial) -> void:
	var m_stone := ArenaBuilder.toon(Color(0.28, 0.29, 0.37), Color(0.14, 0.14, 0.24), Color.BLACK, 0.0, 0.16)
	var m_dark := ArenaBuilder.toon(Color(0.12, 0.11, 0.18), Color(0.06, 0.05, 0.11), Color.BLACK, 0.0, 0.20)
	var m_lantern := ArenaBuilder.unshaded(Color(0.72, 0.34, 1.0), 0.95)
	var m_curse_patch := ArenaBuilder.unshaded(Color(0.46, 0.18, 0.72), 0.42)

	# Faint glowing cursed ground patches.
	for cp: Vector3 in [Vector3(-9.0, 0.06, 6.5), Vector3(9.5, 0.06, 7.0), Vector3(-11.0, 0.06, -9.5), Vector3(11.0, 0.06, -9.0)]:
		var patch := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 2.8
		cm.bottom_radius = 2.8
		cm.height = 0.06
		cm.radial_segments = 12
		patch.mesh = cm
		patch.position = cp
		patch.material_override = m_curse_patch
		root.add_child(patch)

	# Central Landmark: Cracked Cursed Well / Altar.
	ArenaBuilder.static_cyl(root, Vector3(0.0, 0.65, 0.0), 3.3, 3.6, 1.3, 12, m_stone)
	ArenaBuilder.torus(root, Vector3(0.0, 1.32, 0.0), 2.75, 0.34, m_purple)
	var well_pit := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 2.45
	pm.bottom_radius = 2.45
	pm.height = 0.15
	pm.radial_segments = 16
	well_pit.mesh = pm
	well_pit.position = Vector3(0.0, 1.28, 0.0)
	well_pit.material_override = m_teal
	root.add_child(well_pit)
	for gp: Vector3 in [Vector3(-2.6, 2.2, 2.0), Vector3(2.6, 2.2, 2.0), Vector3(-2.6, 2.2, -2.0), Vector3(2.6, 2.2, -2.0)]:
		ArenaBuilder.static_box(root, gp, Vector3(0.75, 4.4, 0.75), m_stone)
	var soul_orb := ArenaBuilder.crystal(root, Vector3(0.0, 3.4, 0.0), 0.75, 1.8, m_teal)
	ArenaBuilder.add_drifter(soul_orb, 0.4, 1.8, 0.9, Vector3.ZERO, 0.0, 0.0, 0.0)

	# 2 Raised Ruined Chapel Platforms (High-Ground Flanking Ledges with walkable ramps).
	for side: float in [-1.0, 1.0]:
		var px: float = side * 17.5
		ArenaBuilder.static_box(root, Vector3(px, 1.2, -2.0), Vector3(7.6, 2.4, 10.5), m_stone)
		ArenaBuilder.box(root, Vector3(px, 2.44, -2.0), Vector3(8.0, 0.18, 10.9), m_purple)
		# Gothic ruined back pillars on the chapel ledge.
		ArenaBuilder.static_box(root, Vector3(px + side * 2.8, 4.2, -5.8), Vector3(1.1, 3.6, 1.1), m_dark)
		ArenaBuilder.static_box(root, Vector3(px + side * 2.8, 4.6, 1.8), Vector3(1.1, 4.4, 1.1), m_dark)
		ArenaBuilder.static_ramp(root, Vector3(px, 0.0, 9.6), Vector3(px, 2.4, 3.2), 3.2, 0.5, m_stone)

	# Weathered Tombstones & Stone Crypt Walls (waist-high tactical cover).
	for gp: Vector3 in [
		Vector3(-9.5, 0.0, 11.5), Vector3(9.5, 0.0, 11.5),
		Vector3(-8.5, 0.0, -4.5), Vector3(8.5, 0.0, -4.5),
		Vector3(-12.0, 0.0, -15.5), Vector3(12.0, 0.0, -15.5),
	]:
		var st := ArenaBuilder.waist_cover(root, gp, Vector3(2.2, 1.55, 0.65), 0.18 if gp.x < 0.0 else -0.18, m_stone, m_purple)
		ArenaBuilder.box(st, Vector3(0.0, 0.15, 0.36), Vector3(0.55, 0.72, 0.08), m_teal)

	# Stone crypt L-walls framing flanking lanes.
	for cw: Array in [
		[Vector3(-7.0, 0.0, 5.2), Vector3(4.2, 1.3, 0.8), 0.0],
		[Vector3(7.0, 0.0, 5.2), Vector3(4.2, 1.3, 0.8), 0.0],
		[Vector3(-6.2, 0.0, -12.0), Vector3(4.0, 1.4, 0.85), -0.35],
		[Vector3(6.2, 0.0, -12.0), Vector3(4.0, 1.4, 0.85), 0.35],
	]:
		ArenaBuilder.waist_cover(root, cw[0] as Vector3, cw[1] as Vector3, float(cw[2]), m_stone, m_purple)

	# Twisted Dead Trees with glowing violet spirit-lanterns around perimeter.
	for i: int in range(10):
		var ang: float = (float(i) / 10.0) * TAU + 0.32
		var pos := Vector3(cos(ang) * (radius - 4.4), 0.0, sin(ang) * (radius - 4.4))
		var tree := CorruptedTree.new()
		tree.tree_scale = 1.25
		tree.position = pos
		tree.rotation.y = ang
		root.add_child(tree)
		var lantern := ArenaBuilder.sphere(root, pos + Vector3(-cos(ang) * 1.1, 3.3, -sin(ang) * 1.1), 0.34, Vector3(0.9, 1.25, 0.9), m_lantern)
		ArenaBuilder.add_drifter(lantern, 0.25, 2.0, 0.0, Vector3.ZERO, 0.0, 0.0, float(i) * 0.9)

	# Floating blue-purple hitodama (anime spirit flames).
	for i: int in range(8):
		var ang: float = (float(i) / 8.0) * TAU
		var d: float = 10.5 + float(i % 2) * 5.0
		var col: Color = Color(0.28, 0.96, 0.92) if i % 2 == 0 else Color(0.68, 0.32, 1.0)
		var flame := ArenaBuilder.sphere(root, Vector3(cos(ang) * d, 2.0 + float(i % 3) * 0.9, sin(ang) * d), 0.32, Vector3(0.85, 1.3, 0.85), ArenaBuilder.unshaded(col, 0.9))
		ArenaBuilder.add_drifter(flame, 0.65, 1.6, 0.0, Vector3(0.6, 0.0, 0.6), 1.4, 0.45, float(i) * 1.1)

	ArenaBuilder.add_particles(root, Vector3(0.0, 1.4, 0.0), Vector3(24.0, 1.2, 24.0), Color(0.32, 0.96, 0.88), 28, Vector3.UP, Vector3(0.0, 0.45, 0.0), 0.4, 1.1, 3.4, 0.22)


# =========================================================================
# 3. SHADOW GUILD — Moonlit Shinobi Keep
# =========================================================================

static func build_shadow_guild(root: Node3D, radius: float, m_slate: ShaderMaterial, m_crimson: ShaderMaterial, m_glow: ShaderMaterial) -> void:
	var m_dark := ArenaBuilder.toon(Color(0.09, 0.10, 0.16), Color(0.05, 0.05, 0.11), Color.BLACK, 0.0, 0.24)
	var m_wood := ArenaBuilder.toon(Color(0.26, 0.17, 0.14), Color(0.14, 0.08, 0.07), Color.BLACK, 0.0, 0.12)
	var m_moon := ArenaBuilder.unshaded(Color(0.94, 0.96, 1.0), 0.98)
	var m_chochin := ArenaBuilder.unshaded(Color(1.0, 0.34, 0.18), 0.95)

	# Massive Glowing Full Moon perched dramatically in the North midnight sky!
	ArenaBuilder.sphere(root, Vector3(0.0, 16.5, -56.0), 11.2, Vector3(1.0, 1.0, 0.18), m_moon)

	# Perimeter low Japanese rooftop parapets.
	for p_info: Array in [
		[Vector3(0, 1.0, -radius + 0.9), Vector3(radius * 2.0, 2.0, 1.6)],
		[Vector3(0, 1.0, radius - 0.9), Vector3(radius * 2.0, 2.0, 1.6)],
		[Vector3(-radius + 0.9, 1.0, 0), Vector3(1.6, 2.0, radius * 2.0)],
		[Vector3(radius - 0.9, 1.0, 0), Vector3(1.6, 2.0, radius * 2.0)],
	]:
		ArenaBuilder.static_box(root, p_info[0] as Vector3, p_info[1] as Vector3, m_slate)

	# Central Landmark: Grand Crimson Torii Gate (wide 7.8m opening so players fight right through it!).
	ArenaBuilder.static_box(root, Vector3(-4.2, 4.1, 0.0), Vector3(1.1, 8.2, 1.1), m_crimson)
	ArenaBuilder.static_box(root, Vector3(4.2, 4.1, 0.0), Vector3(1.1, 8.2, 1.1), m_crimson)
	ArenaBuilder.box(root, Vector3(0.0, 7.6, 0.0), Vector3(11.6, 0.85, 1.35), m_crimson)
	ArenaBuilder.box(root, Vector3(0.0, 8.35, 0.0), Vector3(13.2, 0.55, 1.65), m_dark)
	ArenaBuilder.box(root, Vector3(0.0, 5.9, 0.0), Vector3(9.6, 0.48, 0.72), m_crimson)
	ArenaBuilder.sphere(root, Vector3(-4.2, 5.4, 1.0), 0.46, Vector3(0.85, 1.25, 0.85), m_chochin)
	ArenaBuilder.sphere(root, Vector3(4.2, 5.4, 1.0), 0.46, Vector3(0.85, 1.25, 0.85), m_chochin)

	# 2 Elevated Dark-Tiled Pagoda Roof Ledges (High-Ground Flanking) + Wooden Climbable Ramps!
	for side: float in [-1.0, 1.0]:
		var rx: float = side * 16.5
		ArenaBuilder.static_box(root, Vector3(rx, 1.3, 0.0), Vector3(8.2, 2.6, 12.2), m_dark)
		ArenaBuilder.box(root, Vector3(rx, 2.68, 0.0), Vector3(9.4, 0.24, 13.4), m_slate)
		ArenaBuilder.box(root, Vector3(rx, 2.86, 0.0), Vector3(9.6, 0.14, 13.6), m_crimson)
		# Wooden ramp on South end (slope ~21.5 deg).
		ArenaBuilder.static_ramp(root, Vector3(rx, 0.0, 12.6), Vector3(rx, 2.6, 6.0), 3.0, 0.42, m_wood)
		# Hanging chochin lanterns on ledge corners.
		for lz: float in [-5.8, 5.8]:
			ArenaBuilder.sphere(root, Vector3(rx - side * 4.4, 3.6, lz), 0.42, Vector3(0.85, 1.25, 0.85), m_chochin)

	# Narrow Shadow Alleyways & Stone Courtyard Stealth Walls.
	for sw: Array in [
		[Vector3(-8.5, 1.5, 10.5), Vector3(1.1, 3.0, 6.4)],
		[Vector3(8.5, 1.5, 10.5), Vector3(1.1, 3.0, 6.4)],
		[Vector3(-8.5, 1.5, -10.5), Vector3(1.1, 3.0, 6.4)],
		[Vector3(8.5, 1.5, -10.5), Vector3(1.1, 3.0, 6.4)],
	]:
		var wp: Vector3 = sw[0] as Vector3
		var ws: Vector3 = sw[1] as Vector3
		ArenaBuilder.static_box(root, wp, ws, m_dark)
		ArenaBuilder.box(root, wp + Vector3(0.0, 1.58, 0.0), Vector3(ws.x + 0.25, 0.22, ws.z + 0.25), m_crimson)

	# 4 Corner Ninja Keep Watch Pillars + Crimson Lanterns.
	for c: Vector2 in [Vector2(-23, -21), Vector2(23, -21), Vector2(-23, 21), Vector2(23, 21)]:
		var pillar := ArenaBuilder.static_box(root, Vector3(c.x, 4.2, c.y), Vector3(2.1, 8.4, 2.1), m_dark)
		ArenaBuilder.box(pillar, Vector3(0.0, 4.35, 0.0), Vector3(5.2, 0.55, 5.2), m_crimson)
		ArenaBuilder.box(pillar, Vector3(0.0, 5.05, 0.0), Vector3(3.4, 0.48, 3.4), m_slate)
		ArenaBuilder.sphere(root, Vector3(c.x * 0.88, 3.9, c.y * 0.88), 0.58, Vector3(0.85, 1.25, 0.85), m_glow)

	# Drifting shadow embers + subtle horizontal moonlight wind streaks.
	ArenaBuilder.add_particles(root, Vector3(0.0, 2.8, 0.0), Vector3(24.0, 1.6, 24.0), Color(1.0, 0.30, 0.24), 26, Vector3(1.0, 0.3, 0.0), Vector3(0.0, 0.22, 0.0), 0.7, 1.6, 3.2, 0.19)
	ArenaBuilder.add_particles(root, Vector3(-16.0, 4.5, 0.0), Vector3(6.0, 3.0, 22.0), Color(0.76, 0.86, 1.0), 14, Vector3(1.0, 0.0, 0.15), Vector3.ZERO, 6.5, 9.5, 2.6, 0.14)
