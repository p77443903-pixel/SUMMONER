class_name CollectibleItem
extends Interactable
## Floating fantasy collectible: Ancient Seal (unlocks Temple Gate) or Spirit Shard.

enum ItemType {
	ANCIENT_SEAL,
	SPIRIT_SHARD,
}

@export var item_type: ItemType = ItemType.SPIRIT_SHARD
@export var item_name: String = "Spirit Shard"

var _visual: Node3D
var _bob_time: float = 0.0


func _ready() -> void:
	prompt_label = "TAKE SEAL" if item_type == ItemType.ANCIENT_SEAL else "COLLECT"
	interact_radius = 2.8
	super._ready()
	_build_visual()


func _process(delta: float) -> void:
	if _is_consumed or _visual == null:
		return
	_bob_time += delta
	_visual.position.y = 0.95 + sin(_bob_time * 2.4) * 0.16
	_visual.rotation.y += delta * 1.45


func get_prompt(_tracker: ExplorationTracker) -> String:
	return "TAKE SEAL" if item_type == ItemType.ANCIENT_SEAL else "COLLECT SHARD"


func interact(_player: PlayerController, tracker: ExplorationTracker) -> bool:
	if _is_consumed:
		return false
	_is_consumed = true
	visible = false
	set_deferred("monitorable", false)
	if tracker != null:
		if item_type == ItemType.ANCIENT_SEAL:
			tracker.add_seal(item_name)
		else:
			tracker.add_shard(item_name)
	interacted.emit(self)
	return true


func reset_state() -> void:
	super.reset_state()
	set_deferred("monitorable", true)


func _build_visual() -> void:
	_visual = Node3D.new()
	_visual.position = Vector3(0.0, 0.95, 0.0)
	add_child(_visual)

	var mat: ShaderMaterial = PropMaterials.gold_trim() if item_type == ItemType.ANCIENT_SEAL else PropMaterials.cyan_rune()
	var sc: float = 0.52 if item_type == ItemType.ANCIENT_SEAL else 0.36

	var gem := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = sc
	sm.height = sc * 2.2
	sm.radial_segments = 4
	sm.rings = 2
	gem.mesh = sm
	gem.material_override = mat
	_visual.add_child(gem)

	if item_type == ItemType.ANCIENT_SEAL:
		var halo := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.62
		tm.outer_radius = 0.72
		tm.rings = 20
		tm.ring_segments = 6
		halo.mesh = tm
		halo.material_override = PropMaterials.cyan_rune()
		halo.rotation.x = PI * 0.5
		_visual.add_child(halo)
