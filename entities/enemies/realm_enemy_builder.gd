class_name RealmEnemyBuilder
extends RefCounted
## Builds genuinely distinct stylized 3D silhouettes, armor, headgear, wings, weapons & bosses
## for every arena ecosystem so no realm reuses a generic recolored robot.


static func build_enemy_mesh(holder: Node3D, spec: Dictionary) -> Dictionary:
	for c: Node in holder.get_children():
		c.queue_free()

	var archetype: String = spec.get("archetype", "angel_knight") as String
	var c_pri: Color = spec.get("primary", Color(0.8, 0.8, 0.8)) as Color
	var c_acc: Color = spec.get("accent", Color(0.95, 0.75, 0.25)) as Color
	var c_glow: Color = spec.get("glow", Color(0.3, 0.9, 1.0)) as Color
	var sc: float = float(EnemyRegistry.get_tier_stats(spec.get("tier", "NORMAL") as String)["scale"])

	var m_pri := _toon(c_pri, c_pri.darkened(0.45), Color.BLACK, 0.0, 0.18, c_glow)
	var m_acc := _toon(c_acc, c_acc.darkened(0.45), c_acc, 0.10, 0.22, c_glow)
	var m_glow := _toon(c_glow, c_glow.darkened(0.35), c_glow, 1.45, 0.35, c_glow)
	var mats: Array[ShaderMaterial] = [m_pri, m_acc, m_glow]

	var root := Node3D.new()
	root.name = "Archetype_" + archetype
	root.scale = Vector3.ONE * sc
	holder.add_child(root)

	match archetype:
		"beast_hound":
			# Low quadruped wolf/beast silhouette!
			_box(root, Vector3(0, 0.65, 0), Vector3(0.62, 0.48, 1.25), m_pri)
			_box(root, Vector3(0, 0.92, 0.68), Vector3(0.48, 0.42, 0.56), m_pri)
			_box(root, Vector3(0, 0.88, 0.98), Vector3(0.24, 0.18, 0.26), m_acc) # Snout
			_box(root, Vector3(-0.14, 1.0, 0.94), Vector3(0.10, 0.08, 0.08), m_glow)
			_box(root, Vector3(0.14, 1.0, 0.94), Vector3(0.10, 0.08, 0.08), m_glow)
			_box(root, Vector3(-0.22, 1.18, 0.6), Vector3(0.10, 0.24, 0.12), m_acc) # Ears
			_box(root, Vector3(0.22, 1.18, 0.6), Vector3(0.10, 0.24, 0.12), m_acc)
			for lx: float in [-0.22, 0.22]:
				for lz: float in [-0.42, 0.42]:
					_box(root, Vector3(lx, 0.28, lz), Vector3(0.16, 0.56, 0.16), m_acc)
			_box(root, Vector3(0, 0.78, -0.78), Vector3(0.14, 0.14, 0.56), m_glow) # Tail
		"drone":
			# Hovering quad-rotor military combat drone!
			_sphere(root, Vector3(0, 1.45, 0), 0.48, Vector3(1.15, 0.72, 1.15), m_pri)
			_sphere(root, Vector3(0, 1.42, 0.50), 0.16, Vector3.ONE, m_glow) # Lens eye
			for sx: float in [-0.72, 0.72]:
				for sz: float in [-0.55, 0.55]:
					_box(root, Vector3(sx * 0.5, 1.48, sz * 0.5), Vector3(absf(sx), 0.08, 0.10), m_acc)
					_cyl(root, Vector3(sx, 1.56, sz), 0.30, 0.30, 0.06, 8, m_acc)
		"wraith", "boss_phantom_lord":
			# Floating hooded spectral reaper with scythe / twin soul blades!
			_cyl(root, Vector3(0, 1.05, 0), 0.36, 0.66, 1.55, 8, m_pri)
			_sphere(root, Vector3(0, 1.98, 0), 0.34, Vector3(1.0, 1.08, 1.0), m_pri)
			_box(root, Vector3(0, 1.98, 0.30), Vector3(0.32, 0.10, 0.08), m_glow) # Eyes
			_box(root, Vector3(0.62, 1.25, 0.38), Vector3(0.08, 1.85, 0.08), m_acc) # Scythe pole
			_box(root, Vector3(0.62, 2.08, 0.75), Vector3(0.08, 0.18, 0.92), m_glow) # Scythe blade
			if archetype == "boss_phantom_lord":
				_torus(root, Vector3(0, 2.55, 0), 0.42, 0.09, m_glow)
				_box(root, Vector3(-0.68, 1.45, 0.45), Vector3(0.12, 1.45, 0.22), m_glow)
		"golem", "boss_jade_guardian":
			# Hulking blocky stone/jade guardian golem!
			_box(root, Vector3(0, 1.25, 0), Vector3(1.18, 1.12, 0.84), m_pri)
			_box(root, Vector3(0, 2.05, 0), Vector3(0.62, 0.56, 0.56), m_pri)
			_box(root, Vector3(0, 2.06, 0.29), Vector3(0.38, 0.12, 0.08), m_glow)
			_box(root, Vector3(-0.82, 1.15, 0.0), Vector3(0.42, 1.12, 0.46), m_acc)
			_box(root, Vector3(0.82, 1.15, 0.0), Vector3(0.42, 1.12, 0.46), m_acc)
			_box(root, Vector3(-0.34, 0.38, 0.0), Vector3(0.36, 0.76, 0.42), m_pri)
			_box(root, Vector3(0.34, 0.38, 0.0), Vector3(0.36, 0.76, 0.42), m_pri)
			_sphere(root, Vector3(0, 1.35, 0.46), 0.22, Vector3.ONE, m_glow) # Core rune
			if archetype == "boss_jade_guardian":
				_box(root, Vector3(0, 2.52, 0), Vector3(0.74, 0.34, 0.16), m_acc)
				_torus(root, Vector3(0, 1.6, -0.58), 0.92, 0.14, m_glow)
		"soldier", "heavy_gunner", "boss_mech":
			# Tactical soldier / heavy gunner / exosuit mech!
			var bulky: float = 1.35 if archetype != "soldier" else 1.0
			_box(root, Vector3(0, 1.12, 0), Vector3(0.68 * bulky, 0.78, 0.46 * bulky), m_pri)
			_box(root, Vector3(0, 0.62, 0), Vector3(0.56 * bulky, 0.26, 0.38 * bulky), m_acc)
			_box(root, Vector3(-0.20, 0.30, 0), Vector3(0.20, 0.60, 0.22), m_acc)
			_box(root, Vector3(0.20, 0.30, 0), Vector3(0.20, 0.60, 0.22), m_acc)
			_sphere(root, Vector3(0, 1.78, 0), 0.30 * (1.1 if archetype == "boss_mech" else 1.0), Vector3.ONE, m_pri)
			_box(root, Vector3(0, 1.80, 0.28), Vector3(0.32, 0.10, 0.08), m_glow) # Tactical visor
			_box(root, Vector3(0.46 * bulky, 1.05, 0.38), Vector3(0.16, 0.20, 0.88), m_acc) # Rifle/cannon
			if archetype == "boss_mech":
				_box(root, Vector3(-0.62, 1.05, 0.38), Vector3(0.22, 0.26, 0.98), m_acc) # Twin cannon!
				_sphere(root, Vector3(0, 2.24, 0), 0.16, Vector3.ONE, m_glow)
		"angel_knight", "shield_guardian", "boss_warden":
			# Celestial winged knight / shield guardian / boss warden!
			_box(root, Vector3(0, 1.10, 0), Vector3(0.66, 0.82, 0.44), m_pri)
			_cyl(root, Vector3(0, 0.42, 0), 0.36, 0.52, 0.68, 8, m_acc)
			_sphere(root, Vector3(0, 1.76, 0), 0.29, Vector3.ONE, m_pri)
			_box(root, Vector3(0, 1.76, 0.27), Vector3(0.30, 0.09, 0.08), m_glow)
			_torus(root, Vector3(0, 2.18, 0), 0.34, 0.07, m_glow) # Halo
			_box(root, Vector3(0.56, 1.15, 0.36), Vector3(0.12, 1.48, 0.20), m_glow) # Lance/blade
			if archetype == "shield_guardian":
				_box(root, Vector3(-0.56, 1.05, 0.32), Vector3(0.14, 1.25, 0.82), m_acc) # Tower shield
			else:
				# Swept celestial wings!
				_box(root, Vector3(-0.68, 1.48, -0.26), Vector3(0.95, 0.42, 0.12), m_acc)
				_box(root, Vector3(0.68, 1.48, -0.26), Vector3(0.95, 0.42, 0.12), m_acc)
				if archetype == "boss_warden":
					_box(root, Vector3(0, 2.34, 0), Vector3(0.52, 0.28, 0.22), m_acc)
		"ninja", "ninja_elite", "boss_guild_master", "archer":
			# Sleek agile shinobi / archer silhouette with sash & blades!
			_box(root, Vector3(0, 1.08, 0), Vector3(0.52, 0.72, 0.34), m_pri)
			_box(root, Vector3(0, 0.60, 0), Vector3(0.46, 0.24, 0.30), m_pri)
			_box(root, Vector3(-0.15, 0.28, 0), Vector3(0.16, 0.56, 0.18), m_pri)
			_box(root, Vector3(0.15, 0.28, 0), Vector3(0.16, 0.56, 0.18), m_pri)
			_sphere(root, Vector3(0, 1.70, 0), 0.27, Vector3.ONE, m_pri)
			_box(root, Vector3(0, 1.72, 0.25), Vector3(0.28, 0.08, 0.08), m_glow)
			_box(root, Vector3(0.12, 1.32, -0.34), Vector3(0.16, 0.68, 0.10), m_acc) # Scarf
			if archetype == "archer":
				_torus(root, Vector3(0.48, 1.15, 0.24), 0.45, 0.06, m_glow) # Energy bow
			else:
				_box(root, Vector3(0.44, 0.98, 0.34), Vector3(0.08, 0.10, 1.05), m_glow)
				if archetype in ["ninja_elite", "boss_guild_master"]:
					_box(root, Vector3(-0.44, 0.98, 0.34), Vector3(0.08, 0.10, 1.05), m_glow)
				if archetype == "boss_guild_master":
					_box(root, Vector3(-0.28, 2.02, 0), Vector3(0.10, 0.44, 0.10), m_acc)
					_box(root, Vector3(0.28, 2.02, 0), Vector3(0.10, 0.44, 0.10), m_acc)
		_:
			# Temple warrior / monk with conical straw hat & jade glaive!
			_box(root, Vector3(0, 1.08, 0), Vector3(0.58, 0.78, 0.38), m_pri)
			_cyl(root, Vector3(0, 0.42, 0), 0.32, 0.46, 0.68, 8, m_acc)
			_sphere(root, Vector3(0, 1.72, 0), 0.28, Vector3.ONE, m_pri)
			_cyl(root, Vector3(0, 1.98, 0), 0.08, 0.68, 0.34, 8, m_acc) # Conical temple hat!
			_box(root, Vector3(0.48, 1.12, 0.22), Vector3(0.09, 1.95, 0.09), m_glow) # Jade staff/glaive

	return {"root": root, "materials": mats, "core_material": m_glow}


static func _toon(albedo: Color, shadow: Color, emit: Color, energy: float, rim: float, rim_col: Color = Color(0.82, 0.92, 1.0, 1.0)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/toon_cel.gdshader") as Shader
	m.set_shader_parameter("albedo_color", albedo)
	m.set_shader_parameter("shadow_tint", shadow)
	m.set_shader_parameter("emission_color", emit)
	m.set_shader_parameter("emission_energy", energy)
	m.set_shader_parameter("rim_strength", rim)
	# Phase 1 Realism Polish: enemy/boss rim-light tinted with their own glow accent color
	# for a clearer, more readable silhouette against busy realm backgrounds.
	m.set_shader_parameter("rim_color", rim_col)
	return m


static func _box(p: Node3D, pos: Vector3, sz: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = m
	p.add_child(mi)


static func _sphere(p: Node3D, pos: Vector3, r: float, sc: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 8
	sm.rings = 6
	mi.mesh = sm
	mi.position = pos
	mi.scale = sc
	mi.material_override = m
	p.add_child(mi)


static func _cyl(p: Node3D, pos: Vector3, tr: float, br: float, h: float, segs: int, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = tr
	cm.bottom_radius = br
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.position = pos
	mi.material_override = m
	p.add_child(mi)


static func _torus(p: Node3D, pos: Vector3, r: float, tube: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = maxf(0.06, r - tube)
	tm.outer_radius = r + tube
	tm.rings = 20
	tm.ring_segments = 6
	mi.mesh = tm
	mi.position = pos
	mi.scale = Vector3(1.0, 0.28, 1.0)
	mi.material_override = m
	p.add_child(mi)
