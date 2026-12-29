class_name CovenantShareWheel
extends Control
## MODULE 01 PASS 1 — One-thumb Divine Covenant Quick-Share radial wheel.
## Three pie sectors: Share HP (top), Share XP (bottom-right), Send Resources (bottom-left).
## Purely emits intent signals; Pass 2 wires them to the 4-player Covenant resource sharing.

signal share_hp_pressed()
signal share_xp_pressed()
signal send_resources_pressed()

const SECTOR_IDS: Array[String] = ["hp", "xp", "resources"]
const SECTOR_LABELS: Array[String] = ["HP", "XP", "RES"]
const GOLD := Color(0.831, 0.643, 0.275, 1.0)
const SAPPHIRE := Color(0.376, 0.647, 0.980, 1.0)
const OBSIDIAN := Color(0.051, 0.075, 0.129, 0.88)
const IVORY := Color(0.973, 0.965, 0.941, 1.0)

var _active_sector: int = -1
var _pulse: float = 0.0
var _last_triggered: String = ""


func _ready() -> void:
	custom_minimum_size = Vector2(136, 136)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Divine Covenant Quick-Share: HP / XP / Resources"
	queue_redraw()


func _process(delta: float) -> void:
	_pulse += delta
	if visible:
		queue_redraw()


func get_active_sector() -> int:
	return _active_sector


func get_last_triggered() -> String:
	return _last_triggered


func trigger_sector(sector_id: String) -> bool:
	## Accessibility/test hook: emit the same signal as tapping a wedge.
	var idx: int = SECTOR_IDS.find(sector_id)
	if idx < 0:
		return false
	_active_sector = idx
	_emit_sector(idx)
	queue_redraw()
	return true


func _emit_sector(idx: int) -> void:
	_last_triggered = SECTOR_IDS[idx]
	match idx:
		0:
			share_hp_pressed.emit()
		1:
			share_xp_pressed.emit()
		2:
			send_resources_pressed.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			var idx: int = _sector_at(touch.position)
			_active_sector = idx
			queue_redraw()
			if idx >= 0:
				_emit_sector(idx)
			accept_event()
		else:
			_active_sector = -1
			queue_redraw()
			accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var idx_m: int = _sector_at(mb.position)
				_active_sector = idx_m
				queue_redraw()
				if idx_m >= 0:
					_emit_sector(idx_m)
			else:
				_active_sector = -1
				queue_redraw()
			accept_event()


func _sector_at(local_pos: Vector2) -> int:
	var center: Vector2 = size * 0.5
	var v: Vector2 = local_pos - center
	var r: float = minf(size.x, size.y) * 0.5
	if v.length() > r or v.length() < r * 0.20:
		return -1
	var ang: float = atan2(v.y, v.x)
	# Boundaries: -150deg, -30deg, +90deg, +210deg (three 120-degree wedges).
	if ang >= deg_to_rad(-150.0) and ang < deg_to_rad(-30.0):
		return 0
	if ang >= deg_to_rad(-30.0) and ang < deg_to_rad(90.0):
		return 1
	if ang >= deg_to_rad(90.0):
		return 2
	return 2 # wrap-around (-180..-150 deg) belongs to the resources wedge.


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5 - 2.0
	var halo: float = 0.5 + 0.5 * sin(_pulse * 2.6)

	# Outer obsidian disc + sapphire halo pulse.
	draw_circle(center, r, Color(0.04, 0.06, 0.12, 0.72))
	draw_arc(center, r, 0.0, TAU, 48, Color(SAPPHIRE.r, SAPPHIRE.g, SAPPHIRE.b, 0.28 + halo * 0.22), 2.0, true)

	var starts: Array[float] = [-150.0, -30.0, 90.0]
	var spans: Array[float] = [120.0, 120.0, 120.0]
	var mid_angles: Array[float] = [-90.0, 30.0, 150.0]
	var inner_r: float = r * 0.36
	for i: int in range(3):
		var a0: float = deg_to_rad(starts[i] + 2.5)
		var a1: float = deg_to_rad(starts[i] + spans[i] - 2.5)
		var active: bool = (i == _active_sector)
		var pts := PackedVector2Array()
		pts.append(center)
		var segs: int = 16
		for s: int in range(segs + 1):
			var a: float = lerpf(a0, a1, float(s) / float(segs))
			pts.append(center + Vector2(cos(a), sin(a)) * (r - 5.0))
		if active:
			draw_colored_polygon(pts, Color(0.42, 0.34, 0.16, 0.92) if i == 0 else Color(0.12, 0.26, 0.52, 0.92))
		else:
			draw_colored_polygon(pts, Color(0.051, 0.075, 0.129, 0.86) if i != 0 else Color(0.10, 0.11, 0.16, 0.88))
		var outline := PackedVector2Array()
		for s: int in range(segs + 1):
			var a: float = lerpf(a0, a1, float(s) / float(segs))
			outline.append(center + Vector2(cos(a), sin(a)) * (r - 5.0))
		draw_polyline(outline, GOLD if active else Color(GOLD.r, GOLD.g, GOLD.b, 0.72), 1.6, true)

		# Wedge label + tiny pulse dot.
		var mid: float = deg_to_rad(mid_angles[i])
		var label_pos: Vector2 = center + Vector2(cos(mid), sin(mid)) * (r * 0.66)
		var font: Font = ThemeDB.fallback_font
		var text: String = SECTOR_LABELS[i]
		var fs: int = 12
		var tsize: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var col: Color = Color(1.0, 0.94, 0.80) if active else IVORY
		draw_string(font, label_pos + Vector2(-tsize.x * 0.5, tsize.y * 0.30), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		var dot_col: Color = GOLD if i == 0 else SAPPHIRE
		draw_circle(label_pos + Vector2(0.0, -tsize.y * 0.82), 2.2, dot_col)

	# Thin gold radial dividers.
	for deg: float in [-150.0, -30.0, 90.0]:
		var a: float = deg_to_rad(deg)
		draw_line(center + Vector2(cos(a), sin(a)) * inner_r, center + Vector2(cos(a), sin(a)) * (r - 5.0), Color(GOLD.r, GOLD.g, GOLD.b, 0.45), 1.2, true)

	# Center obsidian/gold hub with pulsing sapphire Covenant crystal.
	draw_circle(center, inner_r, OBSIDIAN)
	draw_arc(center, inner_r, 0.0, TAU, 28, GOLD, 2.0, true)
	var crystal: float = inner_r * 0.52 + halo * 1.2
	var diamond := PackedVector2Array([
		center + Vector2(0.0, -crystal), center + Vector2(crystal, 0.0),
		center + Vector2(0.0, crystal), center + Vector2(-crystal, 0.0),
	])
	draw_colored_polygon(diamond, Color(0.24, 0.52, 0.98, 0.95))
	draw_polyline(PackedVector2Array([diamond[0], diamond[1], diamond[2], diamond[3], diamond[0]]), Color(0.72, 0.90, 1.0, 0.95), 1.4, true)
