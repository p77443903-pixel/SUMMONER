class_name BattleMinimap
extends Control
## Live corner circular radar for 400m x 400m arenas.
## Shows actual world coordinates, POIs, roads, unopened loot chests,
## pulsing red detected enemies, gold boss diamond, safe zone, and Playzone ring.
## Tap/click anywhere on the minimap to open the full-screen Tactical Map.

signal map_pressed()

var arena_radius: float = 200.0
var arena_shape: String = "circle"
var player_pos: Vector2 = Vector2.ZERO
var player_yaw: float = 0.0
var zone_current_radius: float = 190.0
var zone_target_radius: float = 140.0
var pois: Array = []
var chest_positions: Array[Vector2] = []
var detected_enemies: Array[Dictionary] = []

var _pulse_time: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(132, 132)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Tap for Full Tactical Map (M)"


func update_state(
	p_pos: Vector3,
	p_yaw: float,
	cur_zone_r: float,
	tgt_zone_r: float,
	a_data: Dictionary,
	chests: Array[ArenaLootChest],
	enemies: Array[Dictionary]
) -> void:
	arena_radius = maxf(20.0, float(a_data.get("radius", 200.0)))
	arena_shape = a_data.get("shape", "circle") as String
	pois = a_data.get("pois", []) as Array
	player_pos = Vector2(p_pos.x, p_pos.z)
	player_yaw = p_yaw
	zone_current_radius = cur_zone_r
	zone_target_radius = tgt_zone_r
	chest_positions.clear()
	for c: ArenaLootChest in chests:
		if is_instance_valid(c) and not c.is_opened:
			chest_positions.append(Vector2(c.global_position.x, c.global_position.z))
	detected_enemies = enemies
	queue_redraw()


func _process(delta: float) -> void:
	_pulse_time += delta
	if visible:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			map_pressed.emit()
			accept_event()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			map_pressed.emit()
			accept_event()


func _world_to_map(world_xz: Vector2, center: Vector2, draw_r: float) -> Vector2:
	var scale_f: float = draw_r / arena_radius
	var pt := center + world_xz * scale_f
	var delta := pt - center
	if delta.length() > draw_r:
		pt = center + delta.normalized() * draw_r
	return pt


func _draw() -> void:
	var center := size * 0.5
	var draw_r: float = minf(size.x, size.y) * 0.5 - 4.0

	# Radar glass backdrop & rim.
	draw_circle(center, draw_r + 2.0, Color(0.05, 0.08, 0.18, 0.86))
	if arena_shape == "square":
		var half: float = draw_r * 0.72
		draw_rect(Rect2(center - Vector2(half, half), Vector2(half * 2.0, half * 2.0)), Color(0.10, 0.15, 0.28, 0.70), true)
	else:
		draw_circle(center, draw_r - 2.0, Color(0.10, 0.15, 0.28, 0.70))

	# Roads radiating from central landmark to POIs.
	for poi_var: Variant in pois:
		var poi := poi_var as Dictionary
		var p_xz: Vector2 = poi.get("pos", Vector2.ZERO) as Vector2
		if p_xz.length_squared() > 4.0:
			draw_line(center, _world_to_map(p_xz, center, draw_r - 4.0), Color(0.45, 0.52, 0.68, 0.45), 1.5)

	# POI subtle markers.
	for poi_var: Variant in pois:
		var poi := poi_var as Dictionary
		var p_xz: Vector2 = poi.get("pos", Vector2.ZERO) as Vector2
		var p_col: Color = poi.get("color", Color(0.9, 0.9, 0.9)) as Color
		draw_circle(_world_to_map(p_xz, center, draw_r - 4.0), 3.0, Color(p_col.r, p_col.g, p_col.b, 0.65))

	# Safe zone white ring & closing cyan-blue Playzone ring.
	var scale_f: float = (draw_r - 3.0) / arena_radius
	draw_arc(center, clampf(zone_target_radius * scale_f, 2.0, draw_r), 0.0, TAU, 48, Color(0.96, 0.99, 1.0, 0.80), 1.4)
	draw_arc(center, clampf(zone_current_radius * scale_f, 2.0, draw_r), 0.0, TAU, 48, Color(0.22, 0.88, 1.0, 0.92), 2.0)

	# Unopened loot chests (small gold pips).
	for cp: Vector2 in chest_positions:
		var mp := _world_to_map(cp, center, draw_r - 4.0)
		draw_rect(Rect2(mp - Vector2(2.2, 2.2), Vector2(4.4, 4.4)), Color(1.0, 0.84, 0.24, 0.95), true)

	# Detected enemies (pulsing red dots, gold diamond for Boss).
	var pulse: float = 0.55 + 0.45 * sin(_pulse_time * 7.5)
	for e: Dictionary in detected_enemies:
		var ep := _world_to_map(e.get("pos", Vector2.ZERO) as Vector2, center, draw_r - 4.0)
		if bool(e.get("is_boss", false)):
			var sz: float = 5.2 + pulse * 1.4
			var pts := PackedVector2Array([
				ep + Vector2(0, -sz), ep + Vector2(sz, 0),
				ep + Vector2(0, sz), ep + Vector2(-sz, 0),
			])
			draw_colored_polygon(pts, Color(1.0, 0.22, 0.26, 0.95))
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(1.0, 0.86, 0.24), 1.4)
		elif bool(e.get("is_rival", false)):
			draw_circle(ep, 5.0 + pulse * 1.6, Color(1.0, 0.56, 0.16, 0.32 * pulse))
			draw_circle(ep, 3.6, Color(1.0, 0.60, 0.18, 0.98))
			draw_arc(ep, 5.6, 0.0, TAU, 16, Color(1.0, 0.88, 0.36, 0.90), 1.3)
		else:
			draw_circle(ep, 3.6 + pulse * 2.2, Color(1.0, 0.24, 0.24, 0.35 * pulse))
			draw_circle(ep, 3.2, Color(1.0, 0.22, 0.24, 0.98))

	# Player directional chevron.
	var pp := _world_to_map(player_pos, center, draw_r - 4.0)
	var fwd := Vector2(-sin(player_yaw), -cos(player_yaw))
	var right := Vector2(-fwd.y, fwd.x)
	var tri := PackedVector2Array([
		pp + fwd * 6.5,
		pp - fwd * 4.5 + right * 4.2,
		pp - fwd * 4.5 - right * 4.2,
	])
	draw_colored_polygon(tri, Color(0.28, 1.0, 0.68, 1.0))

	# Outer brass border & "MAP" micro pill badge.
	draw_arc(center, draw_r + 1.0, 0.0, TAU, 56, Color(0.90, 0.74, 0.36, 0.88), 2.0)
	var badge_rect := Rect2(Vector2(center.x - 19, size.y - 20), Vector2(38, 15))
	draw_rect(badge_rect, Color(0.05, 0.08, 0.18, 0.94), true)
	draw_rect(badge_rect, Color(0.90, 0.74, 0.36, 0.88), false, 1.2)
	var fnt: Font = ThemeDB.fallback_font
	var tw: float = fnt.get_string_size("MAP", HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	draw_string(fnt, Vector2(center.x - tw * 0.5, size.y - 9), "MAP", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.92, 0.70, 0.98))
