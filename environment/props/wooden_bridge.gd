class_name WoodenBridge
extends StaticBody3D
## Walkable old wooden plank bridge spanning the creek between Ancient Forest and Abandoned Village.

@export var bridge_length: float = 11.2
@export var bridge_width: float = 3.8


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	build_bridge()


func build_bridge() -> void:
	if get_child_count() > 0:
		return

	var plank_mat: ShaderMaterial = PropMaterials.wood_plank()
	var timber_mat: ShaderMaterial = PropMaterials.wood_timber()

	# Smooth walkable collision deck slightly proud of stream banks.
	var deck_col := CollisionShape3D.new()
	var deck_box := BoxShape3D.new()
	deck_box.size = Vector3(bridge_width, 0.35, bridge_length)
	deck_col.shape = deck_box
	deck_col.position = Vector3(0.0, 0.12, 0.0)
	add_child(deck_col)

	# Visual individual wooden planks with slight organic variation.
	var plank_count: int = 16
	var plank_step: float = bridge_length / float(plank_count)
	for i: int in range(plank_count):
		var z: float = -bridge_length * 0.5 + (float(i) + 0.5) * plank_step
		var arch_y: float = sin((float(i) / float(plank_count - 1)) * PI) * 0.14
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(bridge_width - (0.12 if i % 3 == 0 else 0.0), 0.16, plank_step * 0.84)
		mi.mesh = bm
		mi.position = Vector3(0.0, 0.24 + arch_y, z)
		mi.material_override = plank_mat
		add_child(mi)

	# Two side stringers running lengthwise under the planks.
	for sx: float in [-bridge_width * 0.42, bridge_width * 0.42]:
		var beam := MeshInstance3D.new()
		var bbm := BoxMesh.new()
		bbm.size = Vector3(0.28, 0.32, bridge_length + 0.6)
		beam.mesh = bbm
		beam.position = Vector3(sx, 0.05, 0.0)
		beam.material_override = timber_mat
		add_child(beam)

	# Side fence posts, top rails, and deep pilings reaching into the creek bed.
	var post_z_positions: Array[float] = [-bridge_length * 0.46, -bridge_length * 0.16, bridge_length * 0.16, bridge_length * 0.46]
	for sx: float in [-bridge_width * 0.46, bridge_width * 0.46]:
		for pz: float in post_z_positions:
			var post := MeshInstance3D.new()
			var pbm := BoxMesh.new()
			pbm.size = Vector3(0.24, 3.0, 0.24)
			post.mesh = pbm
			post.position = Vector3(sx, -0.25, pz)
			post.material_override = timber_mat
			add_child(post)

		# Handrail beam.
		var rail := MeshInstance3D.new()
		var rbm := BoxMesh.new()
		rbm.size = Vector3(0.16, 0.16, bridge_length)
		rail.mesh = rbm
		rail.position = Vector3(sx, 1.18, 0.0)
		rail.material_override = timber_mat
		add_child(rail)

		# Side rail collision so players don't accidentally slide off the bridge.
		var rcol := CollisionShape3D.new()
		var rbs := BoxShape3D.new()
		rbs.size = Vector3(0.22, 1.1, bridge_length)
		rcol.shape = rbs
		rcol.position = Vector3(sx, 0.72, 0.0)
		add_child(rcol)
