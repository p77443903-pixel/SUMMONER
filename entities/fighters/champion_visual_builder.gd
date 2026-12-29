class_name ChampionVisualBuilder
extends RefCounted
## Builds distinct low-poly anime cel-shaded 3D silhouettes & signature weapons for all 5 Champions.
## Keeps draw overhead minimal for smooth 60 FPS Android performance.


static func build(parent: Node3D, champ: Dictionary) -> Dictionary:
	if champ["id"] == "aurelius":
		return GodVisualBuilder.build(parent, champ) # Module 01 GOD rig.
	for child: Node in parent.get_children():
		child.queue_free()

	var cid: String = champ["id"] as String
	# Phase 1 Realism Polish: armor/cloth/weapon rim-light tints to the Champion's own accent
	# color so each silhouette reads distinctly in combat; skin keeps a neutral warm rim.
	var champ_rim: Color = champ["accent_color"] as Color
	var m_prim: ShaderMaterial = _unique_toon(champ["primary_color"] as Color, Color(0.32, 0.34, 0.52), Color.BLACK, 0.0, 0.22, champ_rim)
	var m_sec: ShaderMaterial = _unique_toon(champ["secondary_color"] as Color, Color(0.28, 0.28, 0.44), Color.BLACK, 0.0, 0.24, champ_rim)
	var m_acc: ShaderMaterial = _unique_toon(champ["accent_color"] as Color, Color(0.20, 0.26, 0.42), champ["accent_color"] as Color, 0.85, 0.35, champ_rim)
	var m_skin: ShaderMaterial = _unique_toon(champ["skin_color"] as Color, Color(0.76, 0.58, 0.56), Color.BLACK, 0.0, 0.14)
	var m_hair: ShaderMaterial = _unique_toon(champ["hair_color"] as Color, Color(0.22, 0.22, 0.38), Color.BLACK, 0.0, 0.24, champ_rim)
	var m_wpn: ShaderMaterial = _unique_toon(champ["weapon_color"] as Color, Color(0.24, 0.24, 0.38), champ["weapon_color"] as Color, 0.95 if cid != "vance" else 0.15, 0.40, champ_rim)

	var mats: Array[ShaderMaterial] = [m_prim, m_sec, m_acc, m_skin, m_hair, m_wpn]

	var body_root := Node3D.new()
	body_root.name = "Body"
	parent.add_child(body_root)

	# Core stylized torso & flared lower coat/robe.
	var torso := _cyl(body_root, Vector3(0.0, 1.10, 0.0), 0.24, 0.28, 0.56, 10, m_prim)
	torso.scale = Vector3(1.08, 1.0, 0.84)
	_cyl(body_root, Vector3(0.0, 0.86, 0.0), 0.27, 0.28, 0.12, 10, m_sec)
	if cid in ["aurelius", "vesper", "renji"]:
		var skirt := _cyl(body_root, Vector3(0.0, 0.60, 0.0), 0.26, 0.44, 0.48, 10, m_prim if cid != "vesper" else m_sec)
		skirt.scale = Vector3(1.08, 1.0, 0.92)
		_torus(body_root, Vector3(0.0, 0.39, 0.0), 0.40, 0.032, m_sec if cid != "renji" else m_acc)
	else:
		# Solid tactical pelvis/hips block connecting torso and legs on agile fighters.
		_box(body_root, Vector3(0.0, 0.69, 0.0), Vector3(0.46, 0.28, 0.30), m_sec)

	# Stylized head, anime eyes facing +Z, and layered hair crown.
	_sphere(body_root, Vector3(0.0, 1.60, 0.0), 0.26, Vector3(0.98, 1.04, 0.96), m_skin)
	_sphere(body_root, Vector3(0.09, 1.60, 0.23), 0.046, Vector3(0.9, 1.1, 0.45), m_acc)
	_sphere(body_root, Vector3(-0.09, 1.60, 0.23), 0.046, Vector3(0.9, 1.1, 0.45), m_acc)
	_sphere(body_root, Vector3(0.0, 1.67, -0.03), 0.28, Vector3(1.04, 0.96, 1.04), m_hair)
	_prism(body_root, Vector3(0.0, 1.88, -0.06), Vector3(0.26, 0.24, 0.24), m_hair, Vector3(-0.25, 0.0, 0.0))

	# Pivots for crisp procedural animation.
	var left_arm := Node3D.new()
	left_arm.position = Vector3(-0.33, 1.32, 0.0)
	body_root.add_child(left_arm)
	_cyl(left_arm, Vector3(0.0, -0.24, 0.0), 0.095, 0.082, 0.50, 8, m_prim)
	_sphere(left_arm, Vector3(0.0, -0.50, 0.0), 0.075, Vector3.ONE, m_skin)

	var right_arm := Node3D.new()
	right_arm.position = Vector3(0.33, 1.32, 0.0)
	body_root.add_child(right_arm)
	_cyl(right_arm, Vector3(0.0, -0.24, 0.0), 0.095, 0.082, 0.50, 8, m_prim)
	_sphere(right_arm, Vector3(0.0, -0.50, 0.0), 0.075, Vector3.ONE, m_skin)

	var left_leg := Node3D.new()
	left_leg.position = Vector3(-0.14, 0.58, 0.0)
	body_root.add_child(left_leg)
	_cyl(left_leg, Vector3(0.0, -0.28, 0.0), 0.10, 0.11, 0.52, 8, m_sec)
	_box(left_leg, Vector3(0.0, -0.52, 0.06), Vector3(0.16, 0.12, 0.26), m_hair)

	var right_leg := Node3D.new()
	right_leg.position = Vector3(0.14, 0.58, 0.0)
	body_root.add_child(right_leg)
	_cyl(right_leg, Vector3(0.0, -0.28, 0.0), 0.10, 0.11, 0.52, 8, m_sec)
	_box(right_leg, Vector3(0.0, -0.52, 0.06), Vector3(0.16, 0.12, 0.26), m_hair)

	var muzzle_node := Node3D.new()
	muzzle_node.name = "MuzzlePoint"
	muzzle_node.position = Vector3(0.36, 1.15, 0.95)
	body_root.add_child(muzzle_node)

	var muzzle_flash := _sphere(muzzle_node, Vector3.ZERO, 0.26, Vector3(0.85, 0.85, 1.8), m_acc)
	muzzle_flash.visible = false

	var scarf := Node3D.new()
	scarf.position = Vector3(0.0, 1.35, -0.20)
	body_root.add_child(scarf)

	# Champion-specific silhouettes & signature weapons!
	match cid:
		"aurelius":
			# Radiant golden halo, shoulder wing crests, Sunfire Greatsword & Aegis Shield!
			_torus(body_root, Vector3(0.0, 2.02, -0.08), 0.34, 0.04, m_sec, Vector3(0.45, 0.0, 0.0))
			for sx: float in [-0.38, 0.38]:
				_box(body_root, Vector3(sx, 1.40, -0.22), Vector3(0.48, 0.26, 0.08), m_sec, Vector3(0.18, 0.0, -0.45 if sx < 0 else 0.45))
			# Golden Sunfire Greatsword
			_box(right_arm, Vector3(0.05, -0.52, 0.18), Vector3(0.42, 0.08, 0.10), m_sec, Vector3(0.55, 0.0, 0.0))
			_prism(right_arm, Vector3(0.05, -0.48, 0.98), Vector3(0.24, 1.55, 0.09), m_wpn, Vector3(1.52, 0.0, 0.0))
			# Aegis Shield on left arm
			_box(left_arm, Vector3(-0.14, -0.32, 0.14), Vector3(0.12, 0.86, 0.62), m_sec, Vector3(0.0, 0.22, 0.0))
			_sphere(left_arm, Vector3(-0.22, -0.32, 0.16), 0.16, Vector3(0.35, 1.0, 1.0), m_acc)

		"vesper":
			# Ghostly pointed hood, tattered spectral scarf, Phantom Scythe & Soul Lantern!
			_prism(body_root, Vector3(0.0, 1.78, -0.05), Vector3(0.68, 0.56, 0.62), m_prim, Vector3(-0.22, 0.0, 0.0))
			_box(scarf, Vector3(0.0, -0.38, -0.10), Vector3(0.42, 0.78, 0.06), m_sec, Vector3(0.30, 0.0, 0.0))
			# Purple Phantom Scythe
			_cyl(right_arm, Vector3(0.06, -0.34, 0.35), 0.036, 0.036, 1.95, 6, m_sec, Vector3(1.25, 0.0, 0.0))
			_box(right_arm, Vector3(-0.22, -0.18, 1.18), Vector3(0.95, 0.08, 0.28), m_wpn, Vector3(0.0, -0.38, 0.18))
			# Glowing teal Soul Lantern on left hand
			_box(left_arm, Vector3(0.0, -0.58, 0.12), Vector3(0.24, 0.34, 0.24), m_acc)

		"kurogane":
			# Sleek ninja shoulder pads, glowing neon-green flowing scarf & Twin Poison Daggers!
			_torus(body_root, Vector3(0.0, 1.36, 0.0), 0.24, 0.065, m_acc)
			_box(scarf, Vector3(0.06, -0.36, -0.18), Vector3(0.20, 0.76, 0.05), m_acc, Vector3(0.55, 0.0, -0.12))
			_box(scarf, Vector3(-0.10, -0.28, -0.15), Vector3(0.14, 0.52, 0.05), m_acc, Vector3(0.48, 0.0, 0.20))
			# Twin Neon-Green Poison Daggers
			_prism(right_arm, Vector3(0.02, -0.52, 0.52), Vector3(0.08, 0.88, 0.14), m_wpn, Vector3(1.48, 0.0, 0.0))
			_prism(left_arm, Vector3(-0.02, -0.52, 0.52), Vector3(0.08, 0.88, 0.14), m_wpn, Vector3(1.48, 0.0, 0.0))

		"vance":
			# Tactical armor helmet visor, shoulder radio pack & Tactical Assault Rifle!
			_box(body_root, Vector3(0.0, 1.18, -0.24), Vector3(0.36, 0.42, 0.20), m_sec)
			_box(body_root, Vector3(0.12, 1.48, -0.24), Vector3(0.04, 0.40, 0.04), m_acc)
			_box(body_root, Vector3(0.0, 1.62, 0.22), Vector3(0.36, 0.12, 0.14), m_acc) # Tactical visor
			# Tactical Assault Rifle
			_box(right_arm, Vector3(0.02, -0.30, 0.40), Vector3(0.14, 0.20, 0.88), m_wpn)
			_box(right_arm, Vector3(0.02, -0.44, 0.42), Vector3(0.08, 0.24, 0.14), m_sec) # Mag
			_cyl(right_arm, Vector3(0.02, -0.26, 0.94), 0.032, 0.032, 0.36, 6, m_sec, Vector3(PI * 0.5, 0.0, 0.0))
			muzzle_node.position = Vector3(0.35, 1.06, 1.14)

		"renji":
			# Jade martial arts headband tails, shoulder sash & Jade Dragon Staff!
			_torus(body_root, Vector3(0.0, 1.72, 0.0), 0.27, 0.04, m_sec)
			_box(scarf, Vector3(0.0, 0.30, -0.14), Vector3(0.14, 0.58, 0.04), m_sec, Vector3(0.42, 0.0, 0.12))
			_box(body_root, Vector3(0.0, 1.12, 0.22), Vector3(0.18, 0.54, 0.08), m_acc, Vector3(0.0, 0.0, 0.45))
			# Jade Dragon Staff with golden endcaps
			_cyl(right_arm, Vector3(0.05, -0.38, 0.32), 0.048, 0.048, 2.25, 8, m_wpn, Vector3(1.18, 0.0, 0.0))
			_sphere(right_arm, Vector3(0.05, 0.06, 1.32), 0.09, Vector3.ONE, m_acc)
			_sphere(right_arm, Vector3(0.05, -0.82, -0.68), 0.09, Vector3.ONE, m_acc)

	return {
		"materials": mats,
		"left_arm": left_arm,
		"right_arm": right_arm,
		"left_leg": left_leg,
		"right_leg": right_leg,
		"scarf": scarf,
		"muzzle_node": muzzle_node,
		"muzzle_flash": muzzle_flash,
	}


static func _unique_toon(albedo: Color, shadow: Color, emit: Color, emit_energy: float, rim: float, rim_col: Color = Color(0.82, 0.92, 1.0, 1.0)) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/toon_cel.gdshader") as Shader
	mat.set_shader_parameter("albedo_color", albedo)
	mat.set_shader_parameter("shadow_tint", shadow)
	mat.set_shader_parameter("emission_color", emit)
	mat.set_shader_parameter("emission_energy", emit_energy)
	mat.set_shader_parameter("rim_strength", rim)
	# Phase 1 Realism Polish: rim-light tinted with the Champion's own accent color (instead of
	# the shader's generic cool-blue default) so each silhouette reads distinctly in combat.
	mat.set_shader_parameter("rim_color", rim_col)
	mat.set_shader_parameter("flash_amount", 0.0)
	return mat


static func _box(parent: Node3D, pos: Vector3, sz: Vector3, mat: ShaderMaterial, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _cyl(parent: Node3D, pos: Vector3, top_r: float, bot_r: float, h: float, segs: int, mat: ShaderMaterial, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _sphere(parent: Node3D, pos: Vector3, r: float, sc: Vector3, mat: ShaderMaterial) -> MeshInstance3D:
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


static func _prism(parent: Node3D, pos: Vector3, sz: Vector3, mat: ShaderMaterial, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = sz
	mi.mesh = pm
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _torus(parent: Node3D, pos: Vector3, r_in: float, tube: float, mat: ShaderMaterial, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r_in - tube
	tm.outer_radius = r_in + tube
	tm.rings = 18
	tm.ring_segments = 6
	mi.mesh = tm
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	parent.add_child(mi)
	return mi
