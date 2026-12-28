class_name FantasyTree
extends StaticBody3D
## Stylized multi-tier anime fantasy tree with trunk collision and distance culling.

enum Variant {
	FOREST,
	ALPINE,
}

@export var variant: Variant = Variant.FOREST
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
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 0.42 * tree_scale
	trunk_shape.height = 3.2 * tree_scale
	col.shape = trunk_shape
	col.position = Vector3(0.0, 1.6 * tree_scale, 0.0)
	add_child(col)

	var trunk_mesh := MeshInstance3D.new()
	var t_cyl := CylinderMesh.new()
	t_cyl.top_radius = 0.24 * tree_scale
	t_cyl.bottom_radius = 0.48 * tree_scale
	t_cyl.height = 3.5 * tree_scale
	t_cyl.radial_segments = 8
	trunk_mesh.mesh = t_cyl
	trunk_mesh.position = Vector3(0.0, 1.65 * tree_scale, 0.0)
	trunk_mesh.material_override = PropMaterials.bark()
	trunk_mesh.visibility_range_end = cull_distance
	add_child(trunk_mesh)

	if variant == Variant.FOREST:
		var tiers: Array = [
			[Vector3(0.0, 3.6, 0.0), 1.95, 2.35, PropMaterials.forest_leaf_a()],
			[Vector3(0.25, 4.9, 0.15), 1.55, 2.05, PropMaterials.forest_leaf_b()],
			[Vector3(-0.2, 6.0, -0.1), 1.05, 1.65, PropMaterials.forest_leaf_a()],
		]
		for tier: Array in tiers:
			var mi := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.18 * tree_scale
			cone.bottom_radius = float(tier[1]) * tree_scale
			cone.height = float(tier[2]) * tree_scale
			cone.radial_segments = 8
			mi.mesh = cone
			mi.position = (tier[0] as Vector3) * tree_scale
			mi.material_override = tier[3] as ShaderMaterial
			mi.visibility_range_end = cull_distance
			add_child(mi)
	else:
		# Tall slender alpine conifer silhouette for the Mountain Region.
		var pine_tiers: Array = [
			[Vector3(0.0, 3.0, 0.0), 1.85, 2.6],
			[Vector3(0.0, 4.7, 0.0), 1.45, 2.4],
			[Vector3(0.0, 6.3, 0.0), 1.02, 2.1],
			[Vector3(0.0, 7.6, 0.0), 0.56, 1.7],
		]
		for ptier: Array in pine_tiers:
			var mi := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.08 * tree_scale
			cone.bottom_radius = float(ptier[1]) * tree_scale
			cone.height = float(ptier[2]) * tree_scale
			cone.radial_segments = 7
			mi.mesh = cone
			mi.position = (ptier[0] as Vector3) * tree_scale
			mi.material_override = PropMaterials.alpine_leaf()
			mi.visibility_range_end = cull_distance
			add_child(mi)
