class_name SkillButton
extends Button
## Thumb-friendly circular mobile ability button with live radial sweep & numeric cooldown overlay.

var ability_slot: String = "s1"
var ability_icon: String = "★"
var ability_short_name: String = "SKILL"
var accent_color: Color = Color(1.0, 0.82, 0.24)
var is_ultimate: bool = false

var _cd_remaining: float = 0.0
var _cd_total: float = 1.0
var _ready_pulse: float = 0.0
var _was_on_cd: bool = false

var _icon_lbl: Label
var _name_lbl: Label
var _cd_lbl: Label
var _slot_lbl: Label


func _ready() -> void:
	text = ""
	clip_contents = false
	focus_mode = Control.FOCUS_NONE
	_build_labels()
	_apply_styles(false)


func configure_ability(slot: String, info: Dictionary) -> void:
	ability_slot = slot
	is_ultimate = (slot == "ult")
	ability_icon = info.get("icon", "★") as String
	ability_short_name = info.get("short_name", slot.to_upper()) as String
	accent_color = info.get("color", Color(1.0, 0.82, 0.24)) as Color
	_cd_remaining = 0.0
	_cd_total = maxf(0.1, float(info.get("cooldown", 1.0)))
	_was_on_cd = false
	disabled = false
	if _icon_lbl != null:
		_icon_lbl.text = ability_icon
	if _name_lbl != null:
		_name_lbl.text = ability_short_name
	if _slot_lbl != null:
		_slot_lbl.text = "ULT" if is_ultimate else slot.to_upper()
		_slot_lbl.add_theme_color_override("font_color", accent_color.lightened(0.25))
	if _cd_lbl != null:
		_cd_lbl.visible = false
	_apply_styles(false)
	queue_redraw()


func set_cooldown(remaining: float, total: float) -> void:
	_cd_total = maxf(0.1, total)
	_cd_remaining = clampf(remaining, 0.0, _cd_total)
	var on_cd: bool = _cd_remaining > 0.04
	if _was_on_cd and not on_cd:
		_ready_pulse = 0.45
	_was_on_cd = on_cd
	disabled = on_cd
	if _cd_lbl != null:
		_cd_lbl.visible = on_cd
		_cd_lbl.text = "%.1f" % _cd_remaining if _cd_remaining < 9.95 else "%d" % ceili(_cd_remaining)
	if _icon_lbl != null:
		_icon_lbl.modulate.a = 0.35 if on_cd else 1.0
	if _name_lbl != null:
		_name_lbl.modulate.a = 0.45 if on_cd else 1.0
	_apply_styles(on_cd)
	queue_redraw()


func _process(delta: float) -> void:
	if _ready_pulse > 0.0:
		_ready_pulse = maxf(0.0, _ready_pulse - delta)
		queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5 - 2.0

	if _cd_remaining > 0.04 and _cd_total > 0.0:
		var ratio: float = clampf(_cd_remaining / _cd_total, 0.0, 1.0)
		var start_ang: float = -PI * 0.5
		var end_ang: float = start_ang + TAU * ratio
		var pts := PackedVector2Array()
		pts.append(c)
		var segs: int = maxi(4, int(ceil(28.0 * ratio)))
		for i: int in range(segs + 1):
			var a: float = lerpf(start_ang, end_ang, float(i) / float(segs))
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, Color(0.03, 0.04, 0.10, 0.68))
		draw_arc(c, r, start_ang, end_ang, segs + 1, accent_color.lightened(0.15), 3.0, true)

	if _ready_pulse > 0.0:
		var p: float = _ready_pulse / 0.45
		draw_arc(c, r + (1.0 - p) * 9.0, 0.0, TAU, 28, Color(accent_color.r, accent_color.g, accent_color.b, p * 0.9), 3.0, true)


func _build_labels() -> void:
	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", -2)
	add_child(vbox)

	_icon_lbl = Label.new()
	_icon_lbl.text = ability_icon
	_icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_icon_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_lbl.add_theme_font_size_override("font_size", 20 if is_ultimate else 18)
	_icon_lbl.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(_icon_lbl)

	_name_lbl = Label.new()
	_name_lbl.text = ability_short_name
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_lbl.add_theme_font_size_override("font_size", 9)
	_name_lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	_name_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.12, 0.95))
	_name_lbl.add_theme_constant_override("outline_size", 3)
	vbox.add_child(_name_lbl)

	_slot_lbl = Label.new()
	_slot_lbl.text = "ULT" if is_ultimate else ability_slot.to_upper()
	_slot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slot_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_slot_lbl.position = Vector2(-18, -14)
	_slot_lbl.size = Vector2(36, 14)
	_slot_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot_lbl.add_theme_font_size_override("font_size", 9)
	_slot_lbl.add_theme_color_override("font_color", accent_color.lightened(0.28))
	_slot_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.12, 0.95))
	_slot_lbl.add_theme_constant_override("outline_size", 3)
	add_child(_slot_lbl)

	_cd_lbl = Label.new()
	_cd_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cd_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cd_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cd_lbl.add_theme_font_size_override("font_size", 18)
	_cd_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.80))
	_cd_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.12, 0.95))
	_cd_lbl.add_theme_constant_override("outline_size", 4)
	_cd_lbl.visible = false
	add_child(_cd_lbl)


func _apply_styles(on_cd: bool) -> void:
	var r: int = int(maxf(size.x, 60.0) * 0.5)
	var bg_norm := Color(0.10, 0.12, 0.24, 0.90) if not is_ultimate else Color(0.18, 0.10, 0.24, 0.92)
	var border_norm: Color = accent_color if not on_cd else Color(0.42, 0.44, 0.52, 0.72)
	var bw: int = 3 if is_ultimate else 2
	add_theme_stylebox_override("normal", _circle_box(bg_norm, border_norm, bw, r))
	add_theme_stylebox_override("hover", _circle_box(bg_norm.lightened(0.14), accent_color.lightened(0.25), bw + 1, r))
	add_theme_stylebox_override("pressed", _circle_box(accent_color, Color.WHITE, bw + 1, r))
	add_theme_stylebox_override("disabled", _circle_box(Color(0.07, 0.08, 0.15, 0.82), Color(0.38, 0.40, 0.48, 0.65), 2, r))


func _circle_box(bg: Color, border: Color, bw: int, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.border_width_left = bw
	s.border_width_right = bw
	s.border_width_top = bw
	s.border_width_bottom = bw
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	return s
