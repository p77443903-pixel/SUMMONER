class_name FighterProjectile
extends Area3D
## Fast lightweight ballistic/energy projectile used by ranged Champions (e.g., Vance's Assault Rifle).

signal hit_target(world_pos: Vector3, damage: float)

var direction: Vector3 = Vector3.FORWARD
var speed: float = 34.0
var damage: float = 20.0
var knockback_force: float = 4.2
var lifetime: float = 0.95
var tracer_color: Color = Color(1.0, 0.80, 0.28)

var _elapsed: float = 0.0
var _spent: bool = false


func _ready() -> void:
	collision_layer = 8 # Layer 4: PlayerAttack (AI rivals override to RivalAttack)
	collision_mask = 577 # World (1) | EnemyHurtbox (64) | RivalHurtbox (512)
	monitoring = true
	monitorable = false

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.24
	col.shape = sph
	add_child(col)

	var core := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, 0.14, 0.78)
	core.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tracer_color
	core.material_override = mat
	add_child(core)

	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func launch(origin: Vector3, dir: Vector3, dmg: float, spd: float, kb: float, life: float, col: Color) -> void:
	global_position = origin
	direction = dir.normalized()
	damage = dmg
	speed = spd
	knockback_force = kb
	lifetime = life
	tracer_color = col
	if direction.length_squared() > 0.001:
		look_at(global_position + direction, Vector3.UP)


func _physics_process(delta: float) -> void:
	if _spent:
		return
	global_position += direction * speed * delta
	_elapsed += delta
	if _elapsed >= lifetime:
		_spent = true
		queue_free()


func _on_area_entered(area: Area3D) -> void:
	if _spent or not (area is Hurtbox):
		return
	var hb := area as Hurtbox
	var applied: bool = hb.receive_hit(damage, knockback_force, global_position - direction * 1.2)
	if applied:
		_spent = true
		hit_target.emit(global_position, damage)
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if _spent:
		return
	if body is StaticBody3D:
		_spent = true
		queue_free()
