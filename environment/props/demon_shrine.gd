class_name DemonShrine
extends StaticBody3D
## Towering obsidian Demon Territory shrine archway with glowing crimson flame brazier.


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	build_shrine()


func build_shrine() -> void:
	if get_child_count() > 0:
		return

	var obs := PropMaterials.obsidian()
	var ember := PropMaterials.demon_ember()

	# Stepped obsidian dais.
	_add_box(Vector3(0.0, 0.15, 0.0), Vector3(7.6, 0.8, 5.2), obs, true)
	# Twin horned pillars.
	for sx: float in [-2.75, 2.75]:
		_add_box(Vector3(sx, 3.1, 0.0), Vector3(0.95, 5.8, 0.95), obs, true)
		var horn := _add_prism(Vector3(sx * 1.18, 6.2, 0.0), Vector3(0.75, 1.8, 0.75), obs)
		horn.rotation.z = -0.32 if sx > 0.0 else 0.32
	# Arch lintel & crimson seal rune core.
	_add_box(Vector3(0.0, 5.7, 0.0), Vector3(7.0, 0.85, 1.1), obs, false)
	var eye := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.58
	sm.height = 1.16
	sm.radial_segments = 6
	sm.rings = 3
	eye.mesh = sm
	eye.position = Vector3(0.0, 5.7, 0.58)
	eye.material_override = ember
	add_child(eye)

	# Glowing central brazier crystal flame behind archway.
	var ped := _add_box(Vector3(0.0, 0.85, -1.2), Vector3(1.4, 1.1, 1.4), obs, true)
	ped.name = "BrazierPedestal"
	var flame := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.48
	fm.height = 1.45
	fm.radial_segments = 5
	fm.rings = 2
	flame.mesh = fm
	flame.position = Vector3(0.0, 1.95, -1.2)
	flame.material_override = ember
	add_child(flame)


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


func _add_prism(pos: Vector3, sz: Vector3, mat: ShaderMaterial) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = sz
	mi.mesh = pm
	mi.position = pos
	mi.material_override = mat
	add_child(mi)
	return mi
