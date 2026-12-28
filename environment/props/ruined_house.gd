class_name RuinedHouse
extends StaticBody3D
## Walk-in abandoned village cottage with broken walls, timber framing, collapsed roof, and doorway.

@export var house_scale: float = 1.0
@export var cull_distance: float = 110.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	build_house()


func build_house() -> void:
	if get_child_count() > 0:
		return

	var wall_mat: ShaderMaterial = PropMaterials.village_wall()
	var timber_mat: ShaderMaterial = PropMaterials.wood_timber()
	var roof_mat: ShaderMaterial = PropMaterials.roof_slate()
	var stone_mat: ShaderMaterial = PropMaterials.stone_moss()

	# Stone foundation slab (slightly sunk into terrain for seamless slope grounding).
	_add_box(Vector3(0.0, -0.15, 0.0), Vector3(5.6, 0.7, 4.8), stone_mat, true)

	# Back wall (intact) and stone chimney.
	_add_box(Vector3(0.0, 1.55, -2.15), Vector3(5.4, 2.7, 0.42), wall_mat, true)
	_add_box(Vector3(1.85, 2.45, -2.25), Vector3(0.95, 4.5, 0.95), stone_mat, true)

	# Left wall (partially crumbled at the front).
	_add_box(Vector3(-2.5, 1.55, -0.65), Vector3(0.42, 2.7, 2.7), wall_mat, true)
	_add_box(Vector3(-2.5, 0.85, 1.35), Vector3(0.42, 1.3, 1.4), wall_mat, true)

	# Right wall (partially collapsed).
	_add_box(Vector3(2.5, 1.25, -0.8), Vector3(0.42, 2.1, 2.4), wall_mat, true)
	_add_box(Vector3(2.5, 0.7, 1.3), Vector3(0.42, 1.0, 1.3), wall_mat, true)

	# Front wall segments leaving a wide walkable doorway (gap x = -1.0 .. +1.0).
	_add_box(Vector3(-1.75, 1.45, 2.15), Vector3(1.5, 2.5, 0.42), wall_mat, true)
	_add_box(Vector3(1.75, 1.25, 2.15), Vector3(1.5, 2.1, 0.42), wall_mat, true)
	_add_box(Vector3(0.0, 2.55, 2.15), Vector3(2.5, 0.34, 0.48), timber_mat, false)

	# Corner timber posts for anime RPG silhouette.
	for cx: float in [-2.55, 2.55]:
		for cz: float in [-2.2, 2.2]:
			_add_box(Vector3(cx, 1.5, cz), Vector3(0.28, 2.8, 0.28), timber_mat, false)

	# Partially intact left pitched roof + exposed rafters.
	var roof_l := _add_box(Vector3(-1.35, 3.35, -0.2), Vector3(3.15, 0.22, 4.9), roof_mat, false)
	roof_l.rotation.z = 0.42
	var roof_r := _add_box(Vector3(1.25, 3.15, -1.2), Vector3(2.65, 0.22, 2.4), roof_mat, false)
	roof_r.rotation.z = -0.42

	# Fallen beam inside doorway courtyard area (visual storytelling).
	var beam := _add_box(Vector3(1.1, 0.34, 0.65), Vector3(2.6, 0.22, 0.24), timber_mat, false)
	beam.rotation = Vector3(0.0, 0.42, -0.06)


func _add_box(pos: Vector3, sz: Vector3, mat: ShaderMaterial, with_col: bool) -> MeshInstance3D:
	var s: float = house_scale
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz * s
	mi.mesh = bm
	mi.position = pos * s
	mi.material_override = mat
	mi.visibility_range_end = cull_distance
	add_child(mi)

	if with_col:
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sz * s
		col.shape = bs
		col.position = pos * s
		add_child(col)
	return mi
