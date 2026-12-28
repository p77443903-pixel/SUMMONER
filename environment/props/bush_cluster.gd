class_name BushCluster
extends Node3D
## Lightweight stylized shrub cluster with optional glowing spirit mushrooms (no collision blocking).

@export var include_mushroom: bool = false
@export var cluster_scale: float = 1.0
@export var cull_distance: float = 70.0


func _ready() -> void:
	build_bush()


func build_bush() -> void:
	if get_child_count() > 0:
		return

	var blobs: Array = [
		[Vector3(0.0, 0.36, 0.0), 0.58],
		[Vector3(0.42, 0.28, 0.22), 0.42],
		[Vector3(-0.36, 0.26, -0.18), 0.38],
	]
	for b: Array in blobs:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = float(b[1]) * cluster_scale
		sm.height = float(b[1]) * 1.45 * cluster_scale
		sm.radial_segments = 7
		sm.rings = 4
		mi.mesh = sm
		mi.position = (b[0] as Vector3) * cluster_scale
		mi.material_override = PropMaterials.blossom_bush()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = cull_distance
		add_child(mi)

	if include_mushroom:
		var stem := MeshInstance3D.new()
		var sc := CylinderMesh.new()
		sc.top_radius = 0.05 * cluster_scale
		sc.bottom_radius = 0.07 * cluster_scale
		sc.height = 0.34 * cluster_scale
		stem.mesh = sc
		stem.position = Vector3(0.65, 0.17, 0.32) * cluster_scale
		stem.material_override = PropMaterials.village_wall()
		stem.visibility_range_end = cull_distance * 0.8
		add_child(stem)

		var cap := MeshInstance3D.new()
		var cm := SphereMesh.new()
		cm.radius = 0.20 * cluster_scale
		cm.height = 0.20 * cluster_scale
		cm.radial_segments = 7
		cm.rings = 3
		cap.mesh = cm
		cap.position = Vector3(0.65, 0.36, 0.32) * cluster_scale
		cap.material_override = PropMaterials.mushroom_glow()
		cap.visibility_range_end = cull_distance * 0.8
		add_child(cap)
