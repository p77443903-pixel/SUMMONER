class_name ExplorationMinimap
extends Control
## Ultra-lightweight _draw() minimap & compass for Android (no SubViewport overhead).

@export var map_radius_world: float = 54.0

var player_pos: Vector2 = Vector2.ZERO
var player_yaw: float = 0.0
var region_markers: Array[Dictionary] = []
var interactable_points: Array[Dictionary] = []
var enemy_points: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func update_state(
	p_pos: Vector3,
	p_yaw: float,
	regions: Array[Dictionary],
	items: Array[Dictionary],
	enemies: PackedVector2Array
) -> void:
	player_pos = Vector2(p_pos.x, p_pos.z)
	player_yaw = p_yaw
	region_markers = regions
	interactable_points = items
	enemy_points = enemies
	queue_redraw()


func _world_to_map(world_xz: Vector2, center: Vector2, radius_px: float) -> Vector2:
	var norm: Vector2 = (world_xz / map_radius_world).limit_length(0.95)
	return center + norm * radius_px


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5 - 4.0
	if r <= 4.0:
		return

	# Ocean background circle + stylized island silhouette.
	draw_circle(center, r, Color(0.06, 0.16, 0.30, 0.86))
	draw_circle(center, r * 0.82, Color(0.20, 0.44, 0.28, 0.82))
	# Demon Territory crimson patch on east side.
	draw_circle(_world_to_map(IslandTerrain.DEMON_CENTER, center, r), r * 0.26, Color(0.42, 0.14, 0.18, 0.78))
	# Mountain granite patch on NW side.
	draw_circle(_world_to_map(IslandTerrain.MOUNTAIN_CENTER, center, r), r * 0.24, Color(0.48, 0.52, 0.60, 0.78))
	# Temple sandstone patch on NE side.
	draw_circle(_world_to_map(IslandTerrain.TEMPLE_CENTER, center, r), r * 0.22, Color(0.76, 0.68, 0.48, 0.82))

	# Connecting path lines.
	for seg: Array in IslandTerrain.PATH_SEGMENTS:
		var a: Vector2 = _world_to_map(seg[0] as Vector2, center, r)
		var b: Vector2 = _world_to_map(seg[1] as Vector2, center, r)
		draw_line(a, b, Color(0.86, 0.78, 0.58, 0.42), 1.6, true)

	# Region landmark dots.
	for rm: Dictionary in region_markers:
		var mp: Vector2 = _world_to_map(rm["pos"] as Vector2, center, r)
		draw_circle(mp, 3.0, rm["color"] as Color)

	# Interactable icons (chests, seals, gate, heals).
	for it: Dictionary in interactable_points:
		var mp: Vector2 = _world_to_map(it["pos"] as Vector2, center, r)
		var kind: String = it["kind"] as String
		match kind:
			"seal":
				draw_circle(mp, 3.5, Color(1.0, 0.88, 0.24, 1.0))
			"chest":
				draw_rect(Rect2(mp - Vector2(2.6, 2.6), Vector2(5.2, 5.2)), Color(0.95, 0.72, 0.22, 0.95))
			"gate":
				draw_rect(Rect2(mp - Vector2(4.0, 2.2), Vector2(8.0, 4.4)), Color(0.98, 0.36, 0.26, 0.95))
			"gate_open":
				draw_rect(Rect2(mp - Vector2(4.0, 2.2), Vector2(8.0, 4.4)), Color(0.28, 0.94, 0.66, 0.95))
			"heal":
				draw_circle(mp, 2.4, Color(0.26, 0.95, 0.58, 0.90))

	# Living enemy dots.
	for ep: Vector2 in enemy_points:
		var mp: Vector2 = _world_to_map(ep, center, r)
		draw_circle(mp, 3.2, Color(1.0, 0.22, 0.28, 1.0))

	# Player directional triangle.
	var p_map: Vector2 = _world_to_map(player_pos, center, r)
	var fwd := Vector2(-sin(player_yaw), -cos(player_yaw))
	var right := Vector2(fwd.y, -fwd.x)
	var tri := PackedVector2Array([
		p_map + fwd * 6.0,
		p_map - fwd * 4.2 + right * 4.0,
		p_map - fwd * 4.2 - right * 4.0,
	])
	draw_colored_polygon(tri, Color(0.42, 0.96, 1.0, 1.0))
	draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(0.08, 0.14, 0.24, 1.0), 1.2, true)

	# Outer gold compass ring + North indicator.
	draw_arc(center, r, 0.0, TAU, 48, Color(0.90, 0.75, 0.38, 0.88), 2.2, true)
	draw_circle(center + Vector2(0.0, -r + 2.0), 3.0, Color(1.0, 0.92, 0.65, 1.0))
