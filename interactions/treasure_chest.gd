class_name TreasureChest
extends Interactable
## Animated treasure chest granting Ancient Seals, Spirit Shards, and bonus healing.

@export var grants_seal: bool = false
@export var reward_name: String = "Village Treasure"
@export var shard_reward: int = 2
@export var heal_reward: float = 25.0

var _is_open: bool = false
var _lid_pivot: Node3D
var _glow_gem: MeshInstance3D
var _lid_angle: float = 0.0


func _ready() -> void:
	prompt_label = "OPEN CHEST"
	interact_radius = 3.0
	super._ready()
	_build_visual()


func _process(delta: float) -> void:
	if _lid_pivot != null:
		var target_angle: float = -1.65 if _is_open else 0.0
		_lid_angle = lerpf(_lid_angle, target_angle, minf(1.0, delta * 8.0))
		_lid_pivot.rotation.x = _lid_angle
	if _glow_gem != null:
		_glow_gem.visible = not _is_open


func can_interact(_player: PlayerController, _tracker: ExplorationTracker) -> bool:
	return not _is_open


func get_prompt(_tracker: ExplorationTracker) -> String:
	return "OPEN CHEST"


func interact(player: PlayerController, tracker: ExplorationTracker) -> bool:
	if _is_open:
		return false
	_is_open = true
	_is_consumed = true
	set_deferred("monitorable", false)

	if player != null and player.health_component != null and heal_reward > 0.0:
		player.health_component.heal(heal_reward)

	if tracker != null:
		tracker.mark_chest_opened(reward_name)
		if grants_seal:
			tracker.add_seal(reward_name)
		for _i: int in range(shard_reward):
			tracker.add_shard(reward_name, false)
		if not grants_seal:
			tracker.notify("LOOTED: %s (+%d SHARDS)" % [reward_name.to_upper(), shard_reward])

	interacted.emit(self)
	return true


func reset_state() -> void:
	_is_open = false
	_is_consumed = false
	_lid_angle = 0.0
	if _lid_pivot != null:
		_lid_pivot.rotation.x = 0.0
	set_deferred("monitorable", true)


func _build_visual() -> void:
	var wood := PropMaterials.wood_timber()
	var gold := PropMaterials.gold_trim()

	# Solid chest base collider (child StaticBody3D).
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var bcol := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.35, 0.85, 0.92)
	bcol.shape = bs
	bcol.position = Vector3(0.0, 0.425, 0.0)
	sb.add_child(bcol)
	add_child(sb)

	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.32, 0.58, 0.88)
	base.mesh = bm
	base.position = Vector3(0.0, 0.29, 0.0)
	base.material_override = wood
	add_child(base)

	var trim := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(1.38, 0.14, 0.94)
	trim.mesh = tm
	trim.position = Vector3(0.0, 0.56, 0.0)
	trim.material_override = gold
	add_child(trim)

	# Hinged lid pivot at rear top edge.
	_lid_pivot = Node3D.new()
	_lid_pivot.position = Vector3(0.0, 0.58, -0.44)
	add_child(_lid_pivot)

	var lid := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(1.34, 0.28, 0.90)
	lid.mesh = lm
	lid.position = Vector3(0.0, 0.14, 0.44)
	lid.material_override = wood
	_lid_pivot.add_child(lid)

	var clasp := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.24, 0.26, 0.12)
	clasp.mesh = cm
	clasp.position = Vector3(0.0, 0.08, 0.90)
	clasp.material_override = gold
	_lid_pivot.add_child(clasp)

	# Subtle hovering beacon gem above unopened chests so players spot loot from afar.
	_glow_gem = MeshInstance3D.new()
	var gm := SphereMesh.new()
	gm.radius = 0.18
	gm.height = 0.36
	gm.radial_segments = 4
	gm.rings = 2
	_glow_gem.mesh = gm
	_glow_gem.position = Vector3(0.0, 1.35, 0.0)
	_glow_gem.material_override = gold if grants_seal else PropMaterials.cyan_rune()
	add_child(_glow_gem)
