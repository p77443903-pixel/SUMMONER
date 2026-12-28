class_name StylizedRock
extends StaticBody3D
## Clustered multi-facet stylized boulders supporting forest, granite, and demon obsidian styles.

enum Style {
	MOSS,
	GRANITE,
	OBSIDIAN,
}

@export var rock_style: Style = Style.MOSS
@export var rock_scale: float = 1.0
@export var cull_distance: float = 95.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	build_rock()


func build_rock() -> void:
	if get_child_count() > 0:
		return

	var mat: ShaderMaterial
	match rock_style:
		Style.GRANITE:
			mat = PropMaterials.stone_granite()
		Style.OBSIDIAN:
			mat = PropMaterials.obsidian()
		_:
			mat = PropMaterials.stone_moss()

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.95 * rock_scale
	col.shape = sph
	col.position = Vector3(0.0, 0.55 * rock_scale, 0.0)
	add_child(col)

	var chunks: Array = [
		[Vector3(0.0, 0.55, 0.0), Vector3(1.15, 0.82, 0.95), Vector3(0.12, 0.4, 0.08)],
		[Vector3(0.75, 0.35, 0.35), Vector3(0.68, 0.55, 0.62), Vector3(-0.18, 0.9, 0.2)],
	]
	for ch: Array in chunks:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.92 * rock_scale
		sm.height = 1.65 * rock_scale
		sm.radial_segments = 6
		sm.rings = 3
		mi.mesh = sm
		mi.position = (ch[0] as Vector3) * rock_scale
		mi.scale = ch[1] as Vector3
		mi.rotation = ch[2] as Vector3
		mi.material_override = mat
		mi.visibility_range_end = cull_distance
		add_child(mi)
