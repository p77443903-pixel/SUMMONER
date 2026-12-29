class_name GodVisualBuilder
extends RefCounted
## Procedural PROTOTYPE rig for the GOD Champion (not a final art asset).
## Asset replacement point: drop a rigged model at the GodCharacterConfig hook or at MODEL_PATH and it is shown instead of the
## procedural meshes, while the joint nodes and weapon sockets keep working.

const MODEL_PATH: String = "res://assets/models/god.glb"
const IVORY := Color(0.93, 0.91, 0.83)
const GOLD := Color(0.83, 0.62, 0.22)
const SAPPHIRE := Color(0.20, 0.55, 1.0)


static func build(parent: Node3D, champ: Dictionary) -> Dictionary:
	for child: Node in parent.get_children():
		child.name = "Retired"
		child.queue_free()
	var mats: Array[ShaderMaterial] = []
	var ivory := _mat(mats, IVORY, Color(0.38, 0.40, 0.58), 0.0, 0.30)
	var gold := _mat(mats, GOLD, Color(0.40, 0.30, 0.22), 0.12, 0.42)
	var rune := _mat(mats, SAPPHIRE, Color(0.14, 0.20, 0.50), 1.6, 0.35)
	var dark := _mat(mats, Color(0.16, 0.19, 0.32), Color(0.30, 0.30, 0.50), 0.0, 0.22)
	var skin := _mat(mats, champ["skin_color"] as Color, Color(0.76, 0.58, 0.56), 0.0, 0.12)
	var hair := _mat(mats, champ["hair_color"] as Color, Color(0.48, 0.36, 0.34), 0.0, 0.24)

	var body := _node(parent, "Body", Vector3.ZERO)
	var pelvis := _node(body, "Pelvis", Vector3(0.0, 0.86, 0.0))
	var spine := _node(pelvis, "Spine", Vector3(0.0, 0.10, 0.0))
	var chest := _node(spine, "Chest", Vector3(0.0, 0.22, 0.0))
	var neck := _node(chest, "Neck", Vector3(0.0, 0.24, 0.0))

	# Hips, tassets and belt.
	_plate(pelvis, Vector3.ZERO, Vector3(0.42, 0.20, 0.28), dark)
	_plate(pelvis, Vector3(0.0, 0.07, 0.0), Vector3(0.48, 0.07, 0.32), gold)
	for sx: float in [-1.0, 1.0]:
		_plate(pelvis, Vector3(0.20 * sx, -0.14, 0.05), Vector3(0.17, 0.30, 0.22), ivory, Vector3(0.0, 0.0, 0.16 * sx))
		_plate(pelvis, Vector3(0.22 * sx, -0.27, 0.06), Vector3(0.16, 0.045, 0.23), gold, Vector3(0.0, 0.0, 0.16 * sx))
	_plate(pelvis, Vector3(0.0, -0.20, 0.16), Vector3(0.14, 0.36, 0.03), ivory)
	_plate(pelvis, Vector3(0.0, -0.20, 0.182), Vector3(0.028, 0.30, 0.006), rune)

	# Torso: layered abdomen, breastplate, filigree and the sapphire core.
	_plate(spine, Vector3(0.0, 0.06, 0.0), Vector3(0.36, 0.20, 0.24), ivory)
	_plate(spine, Vector3(0.0, 0.01, 0.0), Vector3(0.38, 0.035, 0.26), gold)
	_plate(chest, Vector3(0.0, 0.03, 0.0), Vector3(0.52, 0.34, 0.32), ivory)
	_plate(chest, Vector3(0.0, 0.17, 0.0), Vector3(0.54, 0.055, 0.34), gold)
	for sx: float in [-1.0, 1.0]:
		_plate(chest, Vector3(0.12 * sx, 0.02, 0.165), Vector3(0.022, 0.26, 0.012), gold, Vector3(0.0, 0.0, -0.45 * sx))
		_plate(chest, Vector3(0.17 * sx, -0.07, 0.165), Vector3(0.12, 0.016, 0.01), rune, Vector3(0.0, 0.0, 0.35 * sx))
	_gem(chest, Vector3(0.0, 0.05, 0.185), 0.10, gold)
	var core := _gem(chest, Vector3(0.0, 0.05, 0.215), 0.066, rune)
	core.name = "ChestCore"

	# Head (existing hair colour and halo; no new scars or regalia).
	_ball(neck, Vector3(0.0, 0.12, 0.0), 0.17, Vector3(0.96, 1.08, 0.96), skin)
	for sx: float in [-1.0, 1.0]:
		_ball(neck, Vector3(0.062 * sx, 0.13, 0.155), 0.026, Vector3(1.0, 0.8, 0.5), rune)
		_plate(neck, Vector3(0.062 * sx, 0.175, 0.158), Vector3(0.07, 0.014, 0.012), hair, Vector3(0.0, 0.0, 0.14 * sx))
	_ball(neck, Vector3(0.0, 0.18, -0.025), 0.19, Vector3(1.05, 0.92, 1.04), hair)
	for i: int in range(5):
		_wedge(neck, Vector3(-0.12 + 0.06 * i, 0.26, 0.10 - absf(i - 2.0) * 0.025), Vector3(0.09, 0.16, 0.05), hair, Vector3(2.4, 0.0, (i - 2.0) * 0.22))
	_plate(neck, Vector3(0.0, -0.035, 0.0), Vector3(0.22, 0.08, 0.20), gold)
	var halo := _ring(neck, Vector3(0.0, 0.42, -0.05), 0.20, 0.018, gold, Vector3(0.35, 0.0, 0.0))
	halo.name = "Halo"

	var arms: Array[Node3D] = []
	var forearms: Array[Node3D] = []
	var hands: Array[Node3D] = []
	for sx: float in [-1.0, 1.0]:
		var upper := _node(chest, "Shoulder" + ("L" if sx < 0 else "R"), Vector3(0.33 * sx, 0.13, 0.0))
		_plate(upper, Vector3(0.05 * sx, 0.04, 0.0), Vector3(0.24, 0.13, 0.30), ivory, Vector3(0.0, 0.0, -0.28 * sx))
		_plate(upper, Vector3(0.06 * sx, -0.035, 0.0), Vector3(0.25, 0.04, 0.31), gold, Vector3(0.0, 0.0, -0.28 * sx))
		_plate(upper, Vector3(0.09 * sx, 0.11, 0.0), Vector3(0.17, 0.08, 0.22), gold, Vector3(0.0, 0.0, -0.40 * sx))
		_gem(upper, Vector3(0.06 * sx, 0.04, 0.16), 0.03, rune)
		_limb(upper, 0.24, 0.075, 0.062, dark)
		var fore := _node(upper, "Forearm", Vector3(0.0, -0.24, 0.0))
		_limb(fore, 0.22, 0.072, 0.052, ivory)
		_plate(fore, Vector3(0.0, -0.17, 0.0), Vector3(0.14, 0.09, 0.14), gold)
		_plate(fore, Vector3(0.072 * sx, -0.10, 0.0), Vector3(0.008, 0.16, 0.022), rune)
		var hand := _node(fore, "Hand", Vector3(0.0, -0.25, 0.0))
		_plate(hand, Vector3.ZERO, Vector3(0.10, 0.11, 0.11), gold)
		arms.append(upper)
		forearms.append(fore)
		hands.append(hand)

	var legs: Array[Node3D] = []
	var shins: Array[Node3D] = []
	for sx: float in [-1.0, 1.0]:
		var thigh := _node(pelvis, "Hip" + ("L" if sx < 0 else "R"), Vector3(0.13 * sx, -0.06, 0.0))
		_limb(thigh, 0.38, 0.105, 0.078, dark)
		_plate(thigh, Vector3(0.0, -0.17, 0.055), Vector3(0.15, 0.24, 0.07), ivory)
		var shin := _node(thigh, "Shin", Vector3(0.0, -0.38, 0.0))
		_limb(shin, 0.34, 0.085, 0.062, ivory)
		_plate(shin, Vector3(0.0, 0.0, 0.07), Vector3(0.13, 0.11, 0.07), gold)
		_plate(shin, Vector3(0.0, -0.19, 0.078), Vector3(0.028, 0.22, 0.012), rune)
		_plate(shin, Vector3(0.0, -0.37, 0.05), Vector3(0.16, 0.10, 0.27), gold)
		_plate(shin, Vector3(0.0, -0.31, 0.0), Vector3(0.17, 0.05, 0.19), ivory)
		legs.append(thigh)
		shins.append(shin)

	# Split royal cape: two chains of three segments for secondary motion.
	var cape := _node(chest, "Cape", Vector3(0.0, 0.14, -0.19))
	var cape_chains: Array = []
	for sx: float in [-1.0, 1.0]:
		var chain: Array[Node3D] = []
		var seg_parent: Node3D = cape
		for i: int in range(3):
			var seg := _node(seg_parent, "Seg%d" % i, Vector3(0.14 * sx, 0.0, 0.0) if i == 0 else Vector3(0.0, -0.33, 0.0))
			var width: float = 0.25 + 0.05 * i
			_plate(seg, Vector3(0.02 * sx * i, -0.17, 0.0), Vector3(width, 0.35, 0.022), ivory, Vector3.ZERO, 0.006)
			_plate(seg, Vector3((width * 0.5 - 0.012) * sx + 0.02 * sx * i, -0.17, 0.0), Vector3(0.028, 0.35, 0.03), gold)
			chain.append(seg)
			seg_parent = seg
		_plate(chain[2], Vector3(0.04 * sx, -0.335, 0.0), Vector3(0.35, 0.03, 0.032), gold)
		cape_chains.append(chain)

	# Longsword: back sheath socket and hand socket.
	var sheath := _node(chest, "BackSheath", Vector3(0.0, 0.02, -0.245))
	sheath.rotation = Vector3(0.0, 0.0, 0.62)
	_plate(sheath, Vector3(0.0, -0.20, 0.0), Vector3(0.13, 0.72, 0.045), dark)
	_plate(sheath, Vector3(0.0, -0.55, 0.0), Vector3(0.15, 0.07, 0.055), gold)
	var sword := _node(hands[1], "Longsword", Vector3.ZERO)
	_limb(sword, 0.20, 0.028, 0.028, dark).position = Vector3(0.0, 0.10, 0.0)
	_gem(sword, Vector3(0.0, 0.12, 0.0), 0.05, gold)
	_plate(sword, Vector3(0.0, -0.12, 0.0), Vector3(0.40, 0.055, 0.08), gold)
	_gem(sword, Vector3(0.0, -0.12, 0.05), 0.038, rune)
	_plate(sword, Vector3(0.0, -0.66, 0.0), Vector3(0.11, 1.00, 0.028), ivory, Vector3.ZERO, 0.012)
	_wedge(sword, Vector3(0.0, -1.24, 0.0), Vector3(0.11, 0.17, 0.028), ivory, Vector3(PI, 0.0, 0.0))
	_plate(sword, Vector3(0.0, -0.64, 0.0), Vector3(0.024, 0.90, 0.036), rune)

	# Dual royal pistols: hip holsters and hand sockets.
	var holsters: Array[Node3D] = []
	var held: Array[Node3D] = []
	var muzzles: Array[Node3D] = []
	for i: int in range(2):
		var sx: float = -1.0 if i == 0 else 1.0
		var holster := _node(pelvis, "Holster" + ("L" if sx < 0 else "R"), Vector3(0.30 * sx, -0.02, -0.02))
		_plate(holster, Vector3(0.0, -0.10, 0.0), Vector3(0.08, 0.22, 0.12), dark)
		_pistol(holster, ivory, gold, rune).rotation = Vector3(PI * 0.5, 0.0, 0.0)
		holsters.append(holster)
		var gun := _pistol(hands[i], ivory, gold, rune)
		gun.rotation = Vector3(PI * 0.5, 0.0, 0.0) # Barrel continues the line of the forearm.
		gun.visible = false
		held.append(gun)
		var muzzle := _node(body, "Muzzle%d" % i, Vector3(0.24 * sx, 1.22, 0.85))
		muzzles.append(muzzle)
	var flash := _ball(muzzles[1], Vector3.ZERO, 0.15, Vector3(0.8, 0.8, 1.7), rune)
	flash.visible = false

	var rig: Dictionary = {
		"materials": mats,
		"left_arm": arms[0], "right_arm": arms[1], "left_leg": legs[0], "right_leg": legs[1],
		"scarf": cape, "muzzle_node": muzzles[1], "muzzle_flash": flash,
		"muzzles": muzzles, "body": body, "pelvis": pelvis, "spine": spine, "chest": chest, "neck": neck,
		"left_forearm": forearms[0], "right_forearm": forearms[1], "left_shin": shins[0], "right_shin": shins[1],
		"cape_chains": cape_chains, "sword": sword, "sheath": sheath, "guns": held, "holsters": holsters,
		"core": core,
	}
	# The sheathed copy of the sword appears only while pistols are out.
	var stowed := sword.duplicate(0) as Node3D
	stowed.name = "StowedSword"
	stowed.position = Vector3(0.0, 0.24, -0.02)
	stowed.visible = false
	sheath.add_child(stowed)
	rig["stowed_sword"] = stowed

	if ResourceLoader.exists(_model_path()):
		for mesh: Node in body.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).visible = false
		var scene := load(_model_path()) as PackedScene
		body.add_child(scene.instantiate())
	return rig


static func set_pistols_drawn(rig: Dictionary, drawn: bool) -> void:
	if not rig.has("guns"):
		return
	(rig["sword"] as Node3D).visible = not drawn
	(rig["stowed_sword"] as Node3D).visible = drawn
	for gun: Node3D in rig["guns"] as Array[Node3D]:
		gun.visible = drawn
	for holster: Node3D in rig["holsters"] as Array[Node3D]:
		for child: Node in holster.get_children():
			if child.name.begins_with("Pistol"):
				(child as Node3D).visible = not drawn


static func _pistol(parent: Node3D, ivory: Material, gold: Material, rune: Material) -> Node3D:
	var p := _node(parent, "Pistol", Vector3.ZERO)
	_plate(p, Vector3(0.0, -0.055, -0.03), Vector3(0.055, 0.13, 0.07), ivory, Vector3(0.3, 0.0, 0.0))
	_plate(p, Vector3(0.0, 0.035, 0.09), Vector3(0.07, 0.085, 0.30), gold)
	_plate(p, Vector3(0.0, 0.085, 0.10), Vector3(0.035, 0.025, 0.24), ivory)
	_gem(p, Vector3(0.0, 0.04, 0.04), 0.05, rune)
	_ring(p, Vector3(0.0, 0.035, 0.245), 0.035, 0.012, rune, Vector3(PI * 0.5, 0.0, 0.0))
	return p


static func _mat(mats: Array[ShaderMaterial], albedo: Color, shadow: Color, emit: float, rim: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/toon_cel.gdshader") as Shader
	mat.set_shader_parameter("albedo_color", albedo)
	mat.set_shader_parameter("shadow_tint", shadow)
	mat.set_shader_parameter("emission_color", albedo if emit > 0.0 else Color.BLACK)
	mat.set_shader_parameter("emission_energy", emit)
	mat.set_shader_parameter("rim_strength", rim)
	mat.set_shader_parameter("rim_color", Color(0.38, 0.88, 1.0))
	mat.set_shader_parameter("flash_amount", 0.0)
	mats.append(mat)
	return mat


static func _node(parent: Node3D, node_name: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = node_name
	n.position = pos
	parent.add_child(n)
	return n


static func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## Box with chamfered vertical and horizontal edges: the basic armour plate.
static func _plate(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, bevel: float = -1.0) -> MeshInstance3D:
	var h: Vector3 = size * 0.5
	var b: float = bevel if bevel >= 0.0 else minf(size.x, minf(size.y, size.z)) * 0.22
	var pts := PackedVector3Array()
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				pts.append(Vector3(sx * h.x, sy * (h.y - b), sz * (h.z - b)))
				pts.append(Vector3(sx * (h.x - b), sy * h.y, sz * (h.z - b)))
				pts.append(Vector3(sx * (h.x - b), sy * (h.y - b), sz * h.z))
	return _mesh(parent, _hull_mesh(pts), pos, mat, rot)


static var _hull_cache: Dictionary = {}


## Flat-shaded convex hull of a small point cloud (brute force, cached per shape).
static func _hull_mesh(pts: PackedVector3Array) -> ArrayMesh:
	var key: String = str(pts)
	if _hull_cache.has(key):
		return _hull_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var done: Array[Vector3] = []
	var n: int = pts.size()
	for i: int in range(n):
		for j: int in range(i + 1, n):
			for k: int in range(j + 1, n):
				var normal: Vector3 = (pts[j] - pts[i]).cross(pts[k] - pts[i])
				if normal.length_squared() < 1e-12:
					continue
				normal = normal.normalized()
				if normal.dot(pts[i]) < 0.0:
					normal = -normal
				var d: float = normal.dot(pts[i])
				var outside: bool = false
				for p: Vector3 in pts:
					if normal.dot(p) > d + 1e-4:
						outside = true
						break
				if outside:
					continue
				var seen: bool = false
				for other: Vector3 in done:
					if other.dot(normal) > 0.999:
						seen = true
						break
				if seen:
					continue
				done.append(normal)
				_add_face(st, pts, normal, d)
	var mesh: ArrayMesh = st.commit()
	_hull_cache[key] = mesh
	return mesh


static func _add_face(st: SurfaceTool, pts: PackedVector3Array, normal: Vector3, d: float) -> void:
	var face: Array[Vector3] = []
	var centre := Vector3.ZERO
	for p: Vector3 in pts:
		if absf(normal.dot(p) - d) < 1e-4:
			face.append(p)
			centre += p
	centre /= face.size()
	var u: Vector3 = (face[0] - centre).normalized()
	var v: Vector3 = normal.cross(u)
	face.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return atan2((a - centre).dot(v), (a - centre).dot(u)) < atan2((b - centre).dot(v), (b - centre).dot(u)))
	for i: int in range(1, face.size() - 1):
		for p: Vector3 in [face[0], face[i + 1], face[i]]: # Godot front faces wind clockwise.
			st.set_normal(normal)
			st.add_vertex(p)


static func _limb(parent: Node3D, length: float, top_r: float, bot_r: float, mat: Material) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top_r
	m.bottom_radius = bot_r
	m.height = length
	m.radial_segments = 8
	m.rings = 1
	return _mesh(parent, m, Vector3(0.0, -length * 0.5, 0.0), mat)


static func _ball(parent: Node3D, pos: Vector3, r: float, sc: Vector3, mat: Material) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 12
	m.rings = 7
	var mi := _mesh(parent, m, pos, mat)
	mi.scale = sc
	return mi


static func _gem(parent: Node3D, pos: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 4
	m.rings = 1
	return _mesh(parent, m, pos, mat)


static func _wedge(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := PrismMesh.new()
	m.size = size
	return _mesh(parent, m, pos, mat, rot)


static func _ring(parent: Node3D, pos: Vector3, r: float, tube: float, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = r - tube
	m.outer_radius = r + tube
	m.rings = 20
	m.ring_segments = 6
	return _mesh(parent, m, pos, mat, rot)


static func _model_path() -> String:
	var hook: String = GodCharacterConfig.RIG_SPEC["gltf_replacement_hook"] as String
	return hook if ResourceLoader.exists(hook) else MODEL_PATH
