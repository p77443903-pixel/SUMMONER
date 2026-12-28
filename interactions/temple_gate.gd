class_name TempleGate
extends Interactable
## Interactive locked Ancient Temple gate requiring all 3 Ancient Seals to open into Boss Sanctum.

signal gate_unlocked()

var is_open: bool = false
var _door_left: Node3D
var _door_right: Node3D
var _blocker: StaticBody3D
var _blocker_shape: CollisionShape3D
var _seal_crystals: Array[MeshInstance3D] = []
var _open_amount: float = 0.0


func _ready() -> void:
	prompt_label = "INSPECT GATE"
	interact_radius = 4.6
	super._ready()
	_build_visual()


func _process(delta: float) -> void:
	var target: float = 1.0 if is_open else 0.0
	_open_amount = lerpf(_open_amount, target, minf(1.0, delta * 3.8))
	if _door_left != null:
		_door_left.position.x = lerpf(-1.3, -3.55, _open_amount)
	if _door_right != null:
		_door_right.position.x = lerpf(1.3, 3.55, _open_amount)


func update_seal_indicators(collected_seals: int) -> void:
	for i: int in range(_seal_crystals.size()):
		var mat: ShaderMaterial = PropMaterials.cyan_rune() if i < collected_seals else PropMaterials.obsidian()
		_seal_crystals[i].material_override = mat


func can_interact(_player: PlayerController, _tracker: ExplorationTracker) -> bool:
	return not is_open


func get_prompt(tracker: ExplorationTracker) -> String:
	if is_open:
		return ""
	if tracker != null and tracker.seals_collected >= tracker.seals_required:
		return "UNSEAL GATE"
	var cur: int = tracker.seals_collected if tracker != null else 0
	var req: int = tracker.seals_required if tracker != null else 3
	return "LOCKED (%d/%d)" % [cur, req]


func interact(_player: PlayerController, tracker: ExplorationTracker) -> bool:
	if is_open:
		return false
	if tracker == null or tracker.seals_collected < tracker.seals_required:
		if tracker != null:
			tracker.notify("FIND %d MORE ANCIENT SEAL(S)" % (tracker.seals_required - tracker.seals_collected))
		return false

	is_open = true
	_is_consumed = true
	set_deferred("monitorable", false)
	if _blocker_shape != null:
		_blocker_shape.set_deferred("disabled", true)
	tracker.notify("ANCIENT TEMPLE GATE UNSEALED!")
	gate_unlocked.emit()
	interacted.emit(self)
	return true


func reset_state() -> void:
	is_open = false
	_is_consumed = false
	_open_amount = 0.0
	if _door_left != null:
		_door_left.position.x = -1.3
	if _door_right != null:
		_door_right.position.x = 1.3
	if _blocker_shape != null:
		_blocker_shape.set_deferred("disabled", false)
	set_deferred("monitorable", true)
	update_seal_indicators(0)


func _build_visual() -> void:
	var slate := PropMaterials.stone_granite()
	var gold := PropMaterials.gold_trim()

	_blocker = StaticBody3D.new()
	_blocker.collision_layer = 1
	_blocker.collision_mask = 0
	_blocker_shape = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(5.2, 5.9, 0.8)
	_blocker_shape.shape = bs
	_blocker_shape.position = Vector3(0.0, 2.85, 0.0)
	_blocker.add_child(_blocker_shape)
	add_child(_blocker)

	_door_left = _create_door_panel(Vector3(-1.3, 2.8, 0.0), slate, gold)
	_door_right = _create_door_panel(Vector3(1.3, 2.8, 0.0), slate, gold)
	add_child(_door_left)
	add_child(_door_right)

	# 3 seal sockets mounted across the lintel above the gate.
	for i: int in range(3):
		var gem := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.34
		sm.height = 0.72
		sm.radial_segments = 4
		sm.rings = 2
		gem.mesh = sm
		gem.position = Vector3((float(i) - 1.0) * 1.4, 6.15, 0.92)
		gem.material_override = PropMaterials.obsidian()
		add_child(gem)
		_seal_crystals.append(gem)


func _create_door_panel(pos: Vector3, body_mat: ShaderMaterial, trim_mat: ShaderMaterial) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos

	var slab := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.58, 5.75, 0.62)
	slab.mesh = bm
	slab.material_override = body_mat
	pivot.add_child(slab)

	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(2.35, 0.28, 0.70)
	frame.mesh = fm
	frame.position = Vector3(0.0, 0.8, 0.0)
	frame.material_override = trim_mat
	pivot.add_child(frame)

	var lower_trim := MeshInstance3D.new()
	var ltm := BoxMesh.new()
	ltm.size = Vector3(2.35, 0.24, 0.70)
	lower_trim.mesh = ltm
	lower_trim.position = Vector3(0.0, -0.8, 0.0)
	lower_trim.material_override = trim_mat
	pivot.add_child(lower_trim)

	return pivot
