class_name TacticalMapOverlay
extends PanelContainer
## Full-screen interactive Tactical Map showing the entire 400m x 400m arena,
## named POIs, roads, chests, detected enemies, boss marker, safe zone, and Zoom/Pan controls.

signal closed()

var zoom_level: float = 1.0
var pan_offset: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _last_drag_pos: Vector2 = Vector2.ZERO

var _arena_data: Dictionary = {}
var _player_pos: Vector2 = Vector2.ZERO
var _player_yaw: float = 0.0
var _zone_cur: float = 190.0
var _zone_tgt: float = 140.0
var _chests: Array[Vector2] = []
var _enemies: Array[Dictionary] = []

var _title_label: Label
var _canvas: Control
var _pulse_time: float = 0.0


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 48
	offset_top = 34
	offset_right = -48
	offset_bottom = -34
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.08, 0.17, 0.95)
	st.border_color = Color(0.90, 0.74, 0.36, 0.95)
	st.set_border_width_all(2)
	st.set_corner_radius_all(16)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 12
	st.content_margin_bottom = 12
	add_theme_stylebox_override("panel", st)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	# Header bar with Arena name, Zoom +/-, Reset, Close.
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vbox.add_child(hdr)

	_title_label = Label.new()
	_title_label.text = "TACTICAL MAP  •  400m × 400m"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_size_override("font_size", 18)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62))
	hdr.add_child(_title_label)

	var z_out := _btn("－", 44)
	z_out.pressed.connect(func() -> void:
		zoom_level = clampf(zoom_level - 0.35, 0.85, 2.8)
		_canvas.queue_redraw()
	)
	hdr.add_child(z_out)

	var z_in := _btn("＋", 44)
	z_in.pressed.connect(func() -> void:
		zoom_level = clampf(zoom_level + 0.35, 0.85, 2.8)
		_canvas.queue_redraw()
	)
	hdr.add_child(z_in)

	var recenter := _btn("CENTER", 76)
	recenter.pressed.connect(func() -> void:
		zoom_level = 1.0
		pan_offset = Vector2.ZERO
		_canvas.queue_redraw()
	)
	hdr.add_child(recenter)

	var close_btn := _btn("CLOSE [M]", 98)
	close_btn.pressed.connect(close_map)
	hdr.add_child(close_btn)

	# Interactive pannable map canvas.
	_canvas = Control.new()
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.clip_contents = true
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_draw_map)
	_canvas.gui_input.connect(_on_canvas_input)
	vbox.add_child(_canvas)

	# Legend strip.
	var legend := Label.new()
	legend.text = "▲ YOU   •   ● DETECTED ENEMY   ◆ ARENA BOSS   ■ UNOPENED LOOT   ◯ SAFE ZONE   ◯ PLAYZONE   (Drag to pan)"
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legend.add_theme_font_size_override("font_size", 11)
	legend.add_theme_color_override("font_color", Color(0.80, 0.90, 1.0))
	vbox.add_child(legend)


func open_map() -> void:
	visible = true
	_canvas.queue_redraw()


func close_map() -> void:
	visible = false
	closed.emit()


func toggle_map() -> bool:
	if visible:
		close_map()
	else:
		open_map()
	return visible


func update_state(
	p_pos: Vector3,
	p_yaw: float,
	cur_zone_r: float,
	tgt_zone_r: float,
	a_data: Dictionary,
	chests: Array[ArenaLootChest],
	enemies: Array[Dictionary]
) -> void:
	_arena_data = a_data
	_player_pos = Vector2(p_pos.x, p_pos.z)
	_player_yaw = p_yaw
	_zone_cur = cur_zone_r
	_zone_tgt = tgt_zone_r
	_chests.clear()
	for c: ArenaLootChest in chests:
		if is_instance_valid(c) and not c.is_opened:
			_chests.append(Vector2(c.global_position.x, c.global_position.z))
	_enemies = enemies
	if _title_label != null:
		_title_label.text = "%s  •  TACTICAL MAP (400m × 400m)" % (a_data.get("name", "ARENA") as String).to_upper()
	if visible and _canvas != null:
		_canvas.queue_redraw()


func _process(delta: float) -> void:
	_pulse_time += delta
	if visible and _canvas != null:
		_canvas.queue_redraw()


func _on_canvas_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			_last_drag_pos = mb.position
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		pan_offset += mm.position - _last_drag_pos
		_last_drag_pos = mm.position
		_canvas.queue_redraw()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		_dragging = st.pressed
		_last_drag_pos = st.position
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		pan_offset += sd.relative
		_canvas.queue_redraw()


func _world_to_canvas(world_xz: Vector2, center: Vector2, scale_px: float) -> Vector2:
	return center + pan_offset + world_xz * scale_px


func _draw_map() -> void:
	var sz: Vector2 = _canvas.size
	var center: Vector2 = sz * 0.5
	var arena_r: float = maxf(20.0, float(_arena_data.get("radius", 200.0)))
	var base_r: float = minf(sz.x, sz.y) * 0.44
	var scale_px: float = (base_r / arena_r) * zoom_level
	var map_center: Vector2 = center + pan_offset

	_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.05, 0.12, 0.96), true)

	# Arena silhouette (circle or square).
	var world_r_px: float = arena_r * scale_px
	if (_arena_data.get("shape", "circle") as String) == "square":
		_canvas.draw_rect(Rect2(map_center - Vector2(world_r_px, world_r_px), Vector2(world_r_px * 2.0, world_r_px * 2.0)), Color(0.11, 0.17, 0.30, 0.88), true)
		_canvas.draw_rect(Rect2(map_center - Vector2(world_r_px, world_r_px), Vector2(world_r_px * 2.0, world_r_px * 2.0)), Color(0.42, 0.58, 0.80, 0.55), false, 2.0)
	else:
		_canvas.draw_circle(map_center, world_r_px, Color(0.11, 0.17, 0.30, 0.88))
		_canvas.draw_arc(map_center, world_r_px, 0.0, TAU, 64, Color(0.42, 0.58, 0.80, 0.55), 2.0)

	# Tactical grid lines every 50m.
	for g: int in [-150, -100, -50, 0, 50, 100, 150]:
		var gx: float = map_center.x + float(g) * scale_px
		var gy: float = map_center.y + float(g) * scale_px
		_canvas.draw_line(Vector2(gx, map_center.y - world_r_px), Vector2(gx, map_center.y + world_r_px), Color(0.30, 0.42, 0.62, 0.18), 1.0)
		_canvas.draw_line(Vector2(map_center.x - world_r_px, gy), Vector2(map_center.x + world_r_px, gy), Color(0.30, 0.42, 0.62, 0.18), 1.0)

	var pois: Array = _arena_data.get("pois", []) as Array
	# Roads connecting center to named POIs.
	for pv: Variant in pois:
		var poi := pv as Dictionary
		var p_xz: Vector2 = poi.get("pos", Vector2.ZERO) as Vector2
		if p_xz.length_squared() > 4.0:
			_canvas.draw_line(map_center, _world_to_canvas(p_xz, center, scale_px), Color(0.68, 0.66, 0.56, 0.48), 3.0)

	# Named POIs with shaded compound circles & clear labels.
	for pv: Variant in pois:
		var poi := pv as Dictionary
		var p_xz: Vector2 = poi.get("pos", Vector2.ZERO) as Vector2
		var p_col: Color = poi.get("color", Color(0.95, 0.90, 0.72)) as Color
		var p_r: float = float(poi.get("radius", 20.0)) * scale_px
		var pt: Vector2 = _world_to_canvas(p_xz, center, scale_px)
		_canvas.draw_circle(pt, maxf(6.0, p_r), Color(p_col.r, p_col.g, p_col.b, 0.20))
		_canvas.draw_arc(pt, maxf(6.0, p_r), 0.0, TAU, 24, Color(p_col.r, p_col.g, p_col.b, 0.62), 1.4)
		var pname: String = poi.get("name", "POI") as String
		var fnt: Font = ThemeDB.fallback_font
		var tw: float = fnt.get_string_size(pname, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		_canvas.draw_string(fnt, pt + Vector2(-tw * 0.5, -maxf(8.0, p_r) - 4), pname, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.96, 0.84, 0.95))

	# Safe Zone (white) & closing Playzone (cyan-blue).
	_canvas.draw_arc(map_center, _zone_tgt * scale_px, 0.0, TAU, 64, Color(0.96, 0.99, 1.0, 0.86), 2.0)
	_canvas.draw_arc(map_center, _zone_cur * scale_px, 0.0, TAU, 64, Color(0.24, 0.90, 1.0, 0.96), 2.8)

	# Loot chests.
	for cp: Vector2 in _chests:
		var pt: Vector2 = _world_to_canvas(cp, center, scale_px)
		_canvas.draw_rect(Rect2(pt - Vector2(4, 4), Vector2(8, 8)), Color(1.0, 0.84, 0.24, 0.95), true)

	# Detected enemies + Boss.
	var pulse: float = 0.55 + 0.45 * sin(_pulse_time * 7.5)
	for e: Dictionary in _enemies:
		var pt: Vector2 = _world_to_canvas(e.get("pos", Vector2.ZERO) as Vector2, center, scale_px)
		if bool(e.get("is_boss", false)):
			var ds: float = 8.5 + pulse * 2.5
			var poly := PackedVector2Array([pt + Vector2(0, -ds), pt + Vector2(ds, 0), pt + Vector2(0, ds), pt + Vector2(-ds, 0)])
			_canvas.draw_colored_polygon(poly, Color(1.0, 0.22, 0.26, 0.96))
			_canvas.draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), Color(1.0, 0.88, 0.28), 2.0)
			var b_fnt: Font = ThemeDB.fallback_font
			var btw: float = b_fnt.get_string_size("BOSS", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			_canvas.draw_string(b_fnt, pt + Vector2(-btw * 0.5, ds + 13), "BOSS", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.86, 0.34))
		else:
			_canvas.draw_circle(pt, 5.5 + pulse * 3.5, Color(1.0, 0.24, 0.24, 0.35 * pulse))
			_canvas.draw_circle(pt, 4.8, Color(1.0, 0.22, 0.24, 0.98))

	# Player chevron.
	var pp: Vector2 = _world_to_canvas(_player_pos, center, scale_px)
	var fwd := Vector2(-sin(_player_yaw), -cos(_player_yaw))
	var right := Vector2(-fwd.y, fwd.x)
	var tri := PackedVector2Array([pp + fwd * 10.0, pp - fwd * 7.0 + right * 6.5, pp - fwd * 7.0 - right * 6.5])
	_canvas.draw_colored_polygon(tri, Color(0.28, 1.0, 0.68, 1.0))


func _btn(label_text: String, w: float) -> Button:
	var b := Button.new()
	b.text = label_text
	b.custom_minimum_size = Vector2(w, 34)
	b.add_theme_font_size_override("font_size", 12)
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.12, 0.16, 0.30, 0.90)
	s.border_color = Color(0.90, 0.74, 0.38)
	s.set_border_width_all(2)
	s.set_corner_radius_all(10)
	b.add_theme_stylebox_override("normal", s)
	return b
