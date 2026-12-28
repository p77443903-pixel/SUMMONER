class_name ArenaWildlife
extends Node3D
## Lightweight non-hostile environmental creatures (birds, spectral bats, forest deer)
## that animate softly and gently flee nearby players with zero physics overhead.

var kind: String = "bird"
var flee_target: Node3D = null
var home_center: Vector3 = Vector3.ZERO
var patrol_radius: float = 16.0
var _angle: float = 0.0
var _time: float = 0.0
var _left_wing: MeshInstance3D = null
var _right_wing: MeshInstance3D = null


func setup(creature_kind: String, body_col: Color, accent_col: Color, center: Vector3, radius: float, phase: float) -> void:
	kind = creature_kind
	home_center = center
	patrol_radius = radius
	_angle = phase
	_time = phase
	set_meta("is_wildlife", true)

	var m_body := ArenaBuilder.toon(body_col, body_col.darkened(0.4), accent_col, 0.12, 0.18)
	var m_acc: Material = ArenaBuilder.unshaded(accent_col, 0.92) if kind == "bat" else m_body

	if kind == "deer":
		ArenaBuilder.box(self, Vector3(0, 0.85, 0), Vector3(0.55, 0.50, 1.15), m_body)
		ArenaBuilder.box(self, Vector3(0, 1.32, 0.58), Vector3(0.28, 0.46, 0.28), m_body)
		ArenaBuilder.box(self, Vector3(0, 1.56, 0.72), Vector3(0.32, 0.24, 0.42), m_body)
		for lx: float in [-0.18, 0.18]:
			for lz: float in [-0.42, 0.42]:
				ArenaBuilder.box(self, Vector3(lx, 0.36, lz), Vector3(0.12, 0.72, 0.12), m_body)
		position = Vector3(center.x + cos(_angle) * radius, 0.0, center.z + sin(_angle) * radius)
	else:
		# Celestial bird / spectral bat / mountain bird!
		ArenaBuilder.box(self, Vector3.ZERO, Vector3(0.36, 0.26, 0.68), m_body)
		_left_wing = ArenaBuilder.box(self, Vector3(-0.56, 0.06, 0.0), Vector3(0.84, 0.08, 0.38), m_acc)
		_right_wing = ArenaBuilder.box(self, Vector3(0.56, 0.06, 0.0), Vector3(0.84, 0.08, 0.38), m_acc)
		position = Vector3(center.x + cos(_angle) * radius, center.y, center.z + sin(_angle) * radius)


func _process(delta: float) -> void:
	_time += delta
	var speed: float = 0.28 if kind != "deer" else 0.18
	if flee_target != null and is_instance_valid(flee_target):
		var d: float = Vector2(flee_target.global_position.x - position.x, flee_target.global_position.z - position.z).length()
		if d < 12.0:
			speed *= 2.8
	_angle += speed * delta

	var next_x: float = home_center.x + cos(_angle) * patrol_radius
	var next_z: float = home_center.z + sin(_angle) * patrol_radius
	var next_y: float = home_center.y + (sin(_time * 1.8) * 1.2 if kind != "deer" else absf(sin(_time * 4.2)) * 0.12)
	var prev := position
	position = Vector3(next_x, next_y, next_z)
	var dir: Vector3 = position - prev
	if dir.length_squared() > 0.0001:
		rotation.y = atan2(dir.x, dir.z)

	if _left_wing != null and _right_wing != null:
		var flap: float = sin(_time * (12.0 if kind == "bat" else 8.0)) * 0.55
		_left_wing.rotation.z = flap
		_right_wing.rotation.z = -flap
