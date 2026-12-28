class_name CorruptedTree
extends StaticBody3D
## Twisted obsidian Demon Territory tree with gnarled branches and glowing ember thorns.

@export var tree_scale: float = 1.0
@export var cull_distance: float = 95.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	build_tree()


func build_tree() -> void:
	if get_child_count() > 0:
		return

	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.45 * tree_scale
	shape.height = 3.8 * tree_scale
	col.shape = shape
	col.position = Vector3(0.0, 1.9 * tree_scale, 0.0)
	add_child(col)

	var trunk := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.22 * tree_scale
	cyl.bottom_radius = 0.56 * tree_scale
	cyl.height = 4.6 * tree_scale
	cyl.radial_segments = 7
	trunk.mesh = cyl
	trunk.position = Vector3(0.0, 2.2 * tree_scale, 0.0)
	trunk.rotation = Vector3(0.08, 0.0, -0.11)
	trunk.material_override = PropMaterials.obsidian()
	trunk.visibility_range_end = cull_distance
	add_child(trunk)

	var branches: Array = [
		[Vector3(0.55, 3.6, 0.2), Vector3(0.2, 0.4, -0.78), 2.3],
		[Vector3(-0.62, 3.2, -0.25), Vector3(-0.25, -0.5, 0.72), 2.1],
		[Vector3(0.15, 4.3, -0.52), Vector3(-0.72, 0.2, -0.18), 1.9],
	]
	for b: Array in branches:
		var br := MeshInstance3D.new()
		var bc := CylinderMesh.new()
		bc.top_radius = 0.06 * tree_scale
		bc.bottom_radius = 0.18 * tree_scale
		bc.height = float(b[2]) * tree_scale
		bc.radial_segments = 6
		br.mesh = bc
		br.position = (b[0] as Vector3) * tree_scale
		br.rotation = b[1] as Vector3
		br.material_override = PropMaterials.obsidian()
		br.visibility_range_end = cull_distance
		add_child(br)

		# Glowing demon ember crystal bud at branch tip.
		var bud := MeshInstance3D.new()
		var bm := SphereMesh.new()
		bm.radius = 0.28 * tree_scale
		bm.height = 0.65 * tree_scale
		bm.radial_segments = 4
		bm.rings = 2
		bud.mesh = bm
		bud.position = ((b[0] as Vector3) + Vector3(0.0, 0.65, 0.0)) * tree_scale
		bud.material_override = PropMaterials.demon_ember()
		bud.visibility_range_end = cull_distance * 0.85
		add_child(bud)
