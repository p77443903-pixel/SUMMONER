class_name CameraBlockers
extends RefCounted
## Gives tall decorative meshes (no gameplay collision) a camera-only collision proxy,
## so the SpringArm3D pulls forward instead of clipping into them.

const LAYER: int = 1 << 8 # Physics layer 9 "CameraBlocker". Nothing else scans it.
const MIN_HEIGHT: float = 2.2
const MIN_WIDTH: float = 0.35
const MAX_WIDTH: float = 34.0


static func add_to(root: Node3D) -> int:
	var found: Array[MeshInstance3D] = []
	_collect(root, found)
	var made: int = 0
	for mi: MeshInstance3D in found:
		var shape: Shape3D = _shape_for(mi.mesh, mi.scale.abs())
		if shape == null:
			continue
		var body := StaticBody3D.new()
		body.name = "CameraBlocker"
		body.collision_layer = LAYER
		body.collision_mask = 0
		var col := CollisionShape3D.new()
		col.shape = shape
		body.add_child(col)
		# Child of the mesh (drifters carry it along); cancel scale, already baked into the shape.
		body.scale = Vector3.ONE / mi.scale
		mi.add_child(body)
		made += 1
	return made


static func _collect(node: Node, out: Array[MeshInstance3D]) -> void:
	# Meshes under a collision object are already covered by that object's shape.
	if node is CollisionObject3D:
		return
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for child: Node in node.get_children():
		_collect(child, out)


static func _shape_for(mesh: Mesh, sc: Vector3) -> Shape3D:
	if not (mesh is BoxMesh or mesh is CylinderMesh or mesh is PrismMesh):
		return null
	var size: Vector3 = mesh.get_aabb().size * sc
	var width: float = maxf(size.x, size.z)
	if size.y < MIN_HEIGHT or width < MIN_WIDTH or width > MAX_WIDTH:
		return null
	if mesh is CylinderMesh:
		var cyl := CylinderShape3D.new()
		cyl.radius = width * 0.5
		cyl.height = size.y
		return cyl
	var box := BoxShape3D.new()
	box.size = size
	return box
