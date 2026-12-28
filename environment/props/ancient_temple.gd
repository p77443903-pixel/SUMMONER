class_name AncientTemple
extends StaticBody3D
## Monumental Ancient Temple landmark with colonnade, locked gate opening, and inner Boss Sanctum.

var gate_mount_position: Vector3 = Vector3(0.0, 2.35, -3.5)


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	build_temple()


func build_temple() -> void:
	if get_child_count() > 0:
		return

	var stone := PropMaterials.stone_temple()
	var slate := PropMaterials.stone_granite()
	var gold := PropMaterials.gold_trim()
	var rune := PropMaterials.cyan_rune()

	# Grand front courtyard platform + central sanctum rune ring.
	_add_box(Vector3(0.0, -0.35, 1.5), Vector3(17.5, 0.9, 13.0), stone, true)
	# Rear inner Boss Sanctum floor (behind gate at z = -3.5 .. -16.5).
	_add_box(Vector3(0.0, -0.35, -10.5), Vector3(16.0, 0.9, 13.0), stone, true)

	# Glowing sanctuary circle inside the Boss Sanctum (future boss encounter arena!).
	var inner_ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 4.2
	tm.outer_radius = 4.65
	tm.rings = 36
	tm.ring_segments = 6
	inner_ring.mesh = tm
	inner_ring.position = Vector3(0.0, 0.14, -10.5)
	inner_ring.scale = Vector3(1.0, 0.12, 1.0)
	inner_ring.material_override = rune
	add_child(inner_ring)

	# Front courtyard guiding rune ring.
	var outer_ring := MeshInstance3D.new()
	var otm := TorusMesh.new()
	otm.inner_radius = 2.6
	otm.outer_radius = 2.95
	otm.rings = 32
	otm.ring_segments = 6
	outer_ring.mesh = otm
	outer_ring.position = Vector3(0.0, 0.14, 3.8)
	outer_ring.scale = Vector3(1.0, 0.12, 1.0)
	outer_ring.material_override = gold
	add_child(outer_ring)

	# Front flanking temple facade walls leaving wide central gate opening (x = -2.6 .. +2.6).
	_add_box(Vector3(-5.2, 3.3, -3.5), Vector3(5.2, 6.4, 1.3), stone, true)
	_add_box(Vector3(5.2, 3.3, -3.5), Vector3(5.2, 6.4, 1.3), stone, true)
	# Heavy lintel header & golden frieze above the gate.
	_add_box(Vector3(0.0, 6.2, -3.5), Vector3(16.2, 1.3, 1.65), stone, true)
	_add_box(Vector3(0.0, 7.0, -2.75), Vector3(15.6, 0.35, 0.35), gold, false)
	# Grand triangular pediment crown.
	var ped := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(16.8, 3.6, 2.2)
	ped.mesh = pm
	ped.position = Vector3(0.0, 8.65, -3.5)
	ped.material_override = slate
	add_child(ped)

	# Tall front colonnade pillars.
	for cx: float in [-6.8, -3.4, 3.4, 6.8]:
		_add_cyl(Vector3(cx, 3.4, 1.6), 0.52, 0.62, 6.4, stone, true)
		_add_box(Vector3(cx, 6.5, 1.6), Vector3(1.55, 0.42, 1.55), gold, false)

	# Side & rear sanctuary enclosure walls framing the Boss Sanctum.
	_add_box(Vector3(-7.6, 2.4, -10.0), Vector3(0.95, 4.6, 13.5), stone, true)
	_add_box(Vector3(7.6, 2.4, -10.0), Vector3(0.95, 4.6, 13.5), stone, true)
	_add_box(Vector3(0.0, 2.7, -16.6), Vector3(16.2, 5.2, 1.1), slate, true)

	# Glowing towering obelisks framing the temple entrance approach.
	for ox: float in [-7.2, 7.2]:
		_add_box(Vector3(ox, 2.6, 6.4), Vector3(1.2, 4.8, 1.2), slate, true)
		var crystal := MeshInstance3D.new()
		var cm := SphereMesh.new()
		cm.radius = 0.62
		cm.height = 1.65
		cm.radial_segments = 4
		cm.rings = 2
		crystal.mesh = cm
		crystal.position = Vector3(ox, 5.9, 6.4)
		crystal.material_override = rune
		add_child(crystal)


func _add_box(pos: Vector3, sz: Vector3, mat: ShaderMaterial, with_col: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	add_child(mi)
	if with_col:
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sz
		col.shape = bs
		col.position = pos
		add_child(col)
	return mi


func _add_cyl(pos: Vector3, top_r: float, bot_r: float, height: float, mat: ShaderMaterial, with_col: bool) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = 10
	mi.mesh = cm
	mi.position = pos
	mi.material_override = mat
	add_child(mi)
	if with_col:
		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = bot_r
		cs.height = height
		col.shape = cs
		col.position = pos
		add_child(col)
