class_name ArenaTrap
extends Area3D
## Interactive environmental trap affecting BOTH players/Fighters and enemies.
## Features clear warning telegraph, activation animation, cooldown reset, and SFX signal.

signal trap_triggered(trap_kind: String, world_pos: Vector3)

var trap_kind: String = "spikes"
var damage: float = 20.0
var cooldown_seconds: float = 3.5
var accent_color: Color = Color(1.0, 0.34, 0.22)

var _cooldown_timer: float = 0.0
var _active_visual: Node3D = null
var _warning_ring: MeshInstance3D = null
var _time: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 | 4 # Layer 2 = Player/Fighter, Layer 3 = Enemy
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)


func setup(kind: String, col: Color, dmg: float = 22.0) -> void:
	trap_kind = kind
	accent_color = col
	damage = dmg
	set_meta("is_trap", true)

	var shape := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 2.6 if kind in ["landmine", "barrel", "pillar"] else 3.0
	cs.height = 2.4
	shape.shape = cs
	shape.position = Vector3(0.0, 1.0, 0.0)
	add_child(shape)

	# Clear fair visual warning ring on the ground.
	_warning_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = cs.radius - 0.25
	tm.outer_radius = cs.radius
	tm.rings = 24
	_warning_ring.mesh = tm
	_warning_ring.position = Vector3(0.0, 0.12, 0.0)
	_warning_ring.scale = Vector3(1.0, 0.22, 1.0)
	_warning_ring.material_override = ArenaBuilder.unshaded(col, 0.85)
	add_child(_warning_ring)

	_active_visual = Node3D.new()
	add_child(_active_visual)

	var m_dark := ArenaBuilder.toon(Color(0.20, 0.20, 0.24), Color(0.10, 0.10, 0.14), Color.BLACK, 0.0, 0.14)
	var m_hot := ArenaBuilder.unshaded(col, 0.94)
	match kind:
		"laser":
			ArenaBuilder.box(_active_visual, Vector3(-2.6, 1.2, 0), Vector3(0.45, 2.4, 0.45), m_dark)
			ArenaBuilder.box(_active_visual, Vector3(2.6, 1.2, 0), Vector3(0.45, 2.4, 0.45), m_dark)
			ArenaBuilder.box(_active_visual, Vector3(0.0, 1.25, 0), Vector3(5.2, 0.22, 0.22), m_hot)
		"pillar":
			ArenaBuilder.box(_active_visual, Vector3(0.0, 3.6, 0), Vector3(1.4, 3.6, 1.4), m_dark)
			ArenaBuilder.box(_active_visual, Vector3(0.0, 1.85, 0), Vector3(1.6, 0.22, 1.6), m_hot)
		"barrel":
			var b := MeshInstance3D.new()
			var bm := CylinderMesh.new()
			bm.top_radius = 0.65
			bm.bottom_radius = 0.65
			bm.height = 1.6
			bm.radial_segments = 10
			b.mesh = bm
			b.position = Vector3(0, 0.8, 0)
			b.material_override = ArenaBuilder.toon(Color(0.84, 0.18, 0.14), Color(0.42, 0.08, 0.08), col, 0.35, 0.2)
			_active_visual.add_child(b)
		"turret":
			ArenaBuilder.box(_active_visual, Vector3(0, 0.75, 0), Vector3(1.1, 1.5, 1.1), m_dark)
			ArenaBuilder.box(_active_visual, Vector3(0, 1.6, 0.65), Vector3(0.32, 0.28, 1.6), m_hot)
		"landmine":
			var m := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.75
			cm.bottom_radius = 0.90
			cm.height = 0.28
			cm.radial_segments = 10
			m.mesh = cm
			m.position = Vector3(0, 0.14, 0)
			m.material_override = m_dark
			_active_visual.add_child(m)
			ArenaBuilder.sphere(_active_visual, Vector3(0, 0.32, 0), 0.18, Vector3.ONE, m_hot)
		_:
			# Spikes / cursed floor / poison dart plate.
			ArenaBuilder.box(_active_visual, Vector3(0, 0.10, 0), Vector3(3.4, 0.20, 3.4), m_dark)
			for sx: float in [-1.0, 0.0, 1.0]:
				for sz: float in [-1.0, 0.0, 1.0]:
					ArenaBuilder.crystal(_active_visual, Vector3(sx, 0.55, sz), 0.18, 1.1, m_hot)


func _process(delta: float) -> void:
	_time += delta
	if _cooldown_timer > 0.0:
		_cooldown_timer = maxf(0.0, _cooldown_timer - delta)
		if _warning_ring != null:
			(_warning_ring.material_override as StandardMaterial3D).albedo_color.a = 0.24
	elif _warning_ring != null:
		(_warning_ring.material_override as StandardMaterial3D).albedo_color.a = 0.62 + 0.28 * sin(_time * 4.5)
	if trap_kind == "turret" and _active_visual != null:
		_active_visual.rotation.y += delta * 1.4


func trigger_now(victim: Node3D = null) -> bool:
	if _cooldown_timer > 0.0:
		return false
	_cooldown_timer = cooldown_seconds
	trap_triggered.emit(trap_kind, global_position)

	# Visual flash/recoil animation.
	if _active_visual != null:
		var v_ref: WeakRef = weakref(_active_visual)
		var base_y: float = _active_visual.position.y
		var tw := _active_visual.create_tween()
		if trap_kind == "pillar":
			tw.tween_property(_active_visual, "position:y", base_y - 2.0, 0.12)
			tw.tween_interval(0.35)
			tw.tween_property(_active_visual, "position:y", base_y, 0.4)
		else:
			tw.tween_property(_active_visual, "scale", Vector3.ONE * 1.35, 0.12)
			tw.tween_property(_active_visual, "scale", Vector3.ONE, 0.25)
		tw.tween_callback(func() -> void:
			var obj: Object = v_ref.get_ref()
			if obj != null:
				(obj as Node3D).scale = Vector3.ONE
		)

	# Apply damage to triggering victim & nearby bodies (affects BOTH players & enemies!).
	var hit_list: Array[Node3D] = []
	if victim != null:
		hit_list.append(victim)
	for body: Node3D in get_overlapping_bodies():
		if not hit_list.has(body):
			hit_list.append(body)
	for b: Node3D in hit_list:
		if b is Fighter:
			var f := b as Fighter
			if f.hurtbox != null:
				f.hurtbox.receive_hit(damage, 7.5, global_position)
		elif b is SentinelEnemy:
			var e := b as SentinelEnemy
			if e.hurtbox != null:
				e.hurtbox.receive_hit(damage * 1.35, 8.0, global_position)
				if trap_kind in ["poison_dart", "cursed"]:
					e.apply_poison(6.0, 3, 0.5)
	return true


func _on_body_entered(body: Node3D) -> void:
	if _cooldown_timer > 0.0:
		return
	if body is Fighter or body is SentinelEnemy:
		trigger_now(body)
