class_name BattleHUD
extends CanvasLayer
## Sprint 1 mobile battle HUD with Champion info, Affinity tag, LOBBY/RESET buttons,
## virtual joystick, ATK/DASH/JUMP controls (space left for 3 Sprint 2 skills), and REALM CONQUERED modal.

signal move_input_changed(direction: Vector2)
signal attack_requested()
signal dash_requested()
signal jump_requested()
signal ability_requested(slot: String)
signal lobby_requested()
signal reset_requested()
signal audio_toggle_requested()
signal graphics_toggle_requested()

var joystick: TouchJoystick
var champ_name_label: Label
var champ_class_label: Label
var affinity_tag_label: Label
var hp_bar: ProgressBar
var hp_label: Label
var mobs_left_label: Label

var enemy_panel: PanelContainer
var enemy_name_label: Label
var enemy_hp_bar: ProgressBar
var enemy_hp_label: Label
var enemy_state_label: Label
var zone_status_panel: PanelContainer
var zone_status_label: Label

var dash_button: Button
var attack_button: Button
var jump_button: Button
var audio_button: Button
var gfx_button: Button
var skill_buttons: Dictionary = {}

var modal_panel: PanelContainer
var modal_title_label: Label
var modal_subtitle_label: Label


func _ready() -> void:
	_build_ui()
	hide_modal()
	set_enemy_panel_visible(false)


func configure_champion_hud(champ: Dictionary, matchup: Dictionary) -> void:
	if champ_name_label != null:
		champ_name_label.text = (champ["name"] as String).to_upper()
	if champ_class_label != null:
		champ_class_label.text = "%s  •  %s" % [champ["class_name"] as String, champ["role"] as String]
	if affinity_tag_label != null:
		affinity_tag_label.text = matchup["hud_tag"] as String
		affinity_tag_label.add_theme_color_override("font_color", matchup["badge_color"] as Color)
	var abilities: Dictionary = champ.get("abilities", {}) as Dictionary
	for slot: String in ["s1", "s2", "ult"]:
		var btn: SkillButton = skill_buttons.get(slot) as SkillButton
		if btn != null and abilities.has(slot):
			btn.configure_ability(slot, abilities[slot] as Dictionary)


func update_player_hp(cur: float, max_hp: float) -> void:
	if hp_bar != null:
		hp_bar.max_value = maxf(1.0, max_hp)
		hp_bar.value = cur
	if hp_label != null:
		hp_label.text = "%d / %d" % [ceili(cur), ceili(max_hp)]


func update_mobs_remaining(alive: int, total: int) -> void:
	if mobs_left_label != null:
		mobs_left_label.text = "MOBS: %d / %d" % [alive, total]


func set_enemy_panel_visible(show_it: bool) -> void:
	if enemy_panel != null:
		enemy_panel.visible = show_it


func update_enemy_hud(mob_name: String, cur: float, max_hp: float, state_name: String) -> void:
	if enemy_name_label != null:
		enemy_name_label.text = mob_name
	if enemy_hp_bar != null:
		enemy_hp_bar.max_value = maxf(1.0, max_hp)
		enemy_hp_bar.value = cur
	if enemy_hp_label != null:
		enemy_hp_label.text = "%d / %d" % [ceili(cur), ceili(max_hp)]
	if enemy_state_label != null:
		enemy_state_label.text = state_name


func update_dash_cooldown(remaining: float, _total: float) -> void:
	if dash_button == null:
		return
	if remaining > 0.05:
		dash_button.text = "%.1fs" % remaining
		dash_button.disabled = true
	else:
		dash_button.text = "DASH"
		dash_button.disabled = false


func update_ability_cooldown(slot: String, remaining: float, total: float) -> void:
	var btn: SkillButton = skill_buttons.get(slot) as SkillButton
	if btn != null:
		btn.set_cooldown(remaining, total)


func set_audio_label(label: String) -> void:
	if audio_button != null:
		audio_button.text = label


func set_graphics_label(label: String) -> void:
	if gfx_button != null:
		gfx_button.text = label


func update_playzone_text(status_text: String, outside: bool) -> void:
	if zone_status_label != null:
		zone_status_label.text = status_text
		zone_status_label.add_theme_color_override(
			"font_color",
			Color(1.0, 0.36, 0.36) if outside else Color(0.68, 0.94, 1.0)
		)
	if zone_status_panel != null:
		zone_status_panel.visible = not status_text.is_empty()


func show_victory(is_native: bool, arena_name: String) -> void:
	if modal_title_label != null:
		modal_title_label.text = "REALM CONQUERED"
		modal_title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34))
	if modal_subtitle_label != null:
		if is_native:
			modal_subtitle_label.text = "%s cleared!\nNative Affinity (+10%% Power) applied  •  100 Gold Rewards" % arena_name
		else:
			modal_subtitle_label.text = "%s cleared!\nCROSS-REALM BONUS (+50%%)  •  150 Gold Rewards!" % arena_name
	if modal_panel != null:
		modal_panel.visible = true


func show_defeat() -> void:
	if modal_title_label != null:
		modal_title_label.text = "CHAMPION FALLEN"
		modal_title_label.add_theme_color_override("font_color", Color(1.0, 0.38, 0.42))
	if modal_subtitle_label != null:
		modal_subtitle_label.text = "Try again or return to the Summon Gate to pick a new matchup."
	if modal_panel != null:
		modal_panel.visible = true


func hide_modal() -> void:
	if modal_panel != null:
		modal_panel.visible = false


func reset_controls() -> void:
	if joystick != null:
		joystick.reset_joystick()
	update_dash_cooldown(0.0, 1.0)
	for slot: String in ["s1", "s2", "ult"]:
		update_ability_cooldown(slot, 0.0, 1.0)
	hide_modal()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Top-left Champion Panel.
	var tl := PanelContainer.new()
	tl.position = Vector2(18, 16)
	tl.custom_minimum_size = Vector2(300, 0)
	tl.add_theme_stylebox_override("panel", _panel_style(Color(0.07, 0.10, 0.22, 0.78), Color(0.90, 0.74, 0.36, 0.84)))
	root.add_child(tl)

	var tl_v := VBoxContainer.new()
	tl_v.add_theme_constant_override("separation", 3)
	tl.add_child(tl_v)

	var row1 := HBoxContainer.new()
	tl_v.add_child(row1)
	champ_name_label = Label.new()
	champ_name_label.text = "AURELIUS"
	champ_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	champ_name_label.add_theme_font_size_override("font_size", 16)
	champ_name_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68))
	row1.add_child(champ_name_label)
	hp_label = Label.new()
	hp_label.text = "140 / 140"
	hp_label.add_theme_font_size_override("font_size", 13)
	row1.add_child(hp_label)

	hp_bar = ProgressBar.new()
	hp_bar.show_percentage = false
	hp_bar.custom_minimum_size = Vector2(0, 13)
	hp_bar.add_theme_stylebox_override("background", _bar_style(Color(0.04, 0.05, 0.10, 0.88)))
	hp_bar.add_theme_stylebox_override("fill", _bar_style(Color(0.24, 0.84, 0.96, 1.0)))
	tl_v.add_child(hp_bar)

	champ_class_label = Label.new()
	champ_class_label.text = "GOD  •  Tank/Support"
	champ_class_label.add_theme_font_size_override("font_size", 11)
	champ_class_label.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0))
	tl_v.add_child(champ_class_label)

	var row_tags := HBoxContainer.new()
	tl_v.add_child(row_tags)
	affinity_tag_label = Label.new()
	affinity_tag_label.text = "NATIVE +10% PWR"
	affinity_tag_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	affinity_tag_label.add_theme_font_size_override("font_size", 11)
	row_tags.add_child(affinity_tag_label)
	mobs_left_label = Label.new()
	mobs_left_label.text = "MOBS: 3 / 3"
	mobs_left_label.add_theme_font_size_override("font_size", 11)
	mobs_left_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.62))
	row_tags.add_child(mobs_left_label)

	# Top-center Enemy Mob HP Panel.
	enemy_panel = PanelContainer.new()
	enemy_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	enemy_panel.position = Vector2(-145, 16)
	enemy_panel.custom_minimum_size = Vector2(290, 0)
	enemy_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.10, 0.08, 0.18, 0.78), Color(0.95, 0.36, 0.42, 0.85)))
	root.add_child(enemy_panel)
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 3)
	enemy_panel.add_child(ev)
	var er1 := HBoxContainer.new()
	ev.add_child(er1)
	enemy_name_label = Label.new()
	enemy_name_label.text = "SENTINEL"
	enemy_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_name_label.add_theme_font_size_override("font_size", 13)
	enemy_name_label.add_theme_color_override("font_color", Color(1.0, 0.74, 0.76))
	er1.add_child(enemy_name_label)
	enemy_hp_label = Label.new()
	enemy_hp_label.add_theme_font_size_override("font_size", 12)
	er1.add_child(enemy_hp_label)
	enemy_hp_bar = ProgressBar.new()
	enemy_hp_bar.show_percentage = false
	enemy_hp_bar.custom_minimum_size = Vector2(0, 11)
	enemy_hp_bar.add_theme_stylebox_override("background", _bar_style(Color(0.05, 0.04, 0.08, 0.88)))
	enemy_hp_bar.add_theme_stylebox_override("fill", _bar_style(Color(0.96, 0.28, 0.36, 1.0)))
	ev.add_child(enemy_hp_bar)
	enemy_state_label = Label.new()
	enemy_state_label.add_theme_font_size_override("font_size", 10)
	enemy_state_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.48))
	ev.add_child(enemy_state_label)

	# Compact Playzone Safe-Zone Radius Pill (top-center, right under Enemy HP panel).
	zone_status_panel = PanelContainer.new()
	zone_status_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	zone_status_panel.position = Vector2(-145, 92)
	zone_status_panel.custom_minimum_size = Vector2(290, 0)
	zone_status_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.12, 0.24, 0.78), Color(0.26, 0.88, 1.0, 0.80), 6.0))
	root.add_child(zone_status_panel)
	zone_status_label = Label.new()
	zone_status_label.text = "SAFE ZONE: 104m"
	zone_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zone_status_label.add_theme_font_size_override("font_size", 11)
	zone_status_label.add_theme_color_override("font_color", Color(0.68, 0.94, 1.0))
	zone_status_panel.add_child(zone_status_label)

	# Top-right Utility Buttons: GFX, SFX, RESET, LOBBY.
	var tr := HBoxContainer.new()
	tr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr.offset_left = -356
	tr.offset_top = 16
	tr.offset_right = -18
	tr.offset_bottom = 54
	tr.alignment = BoxContainer.ALIGNMENT_END
	tr.add_theme_constant_override("separation", 8)
	root.add_child(tr)

	gfx_button = _util_btn("GFX: MED", 80)
	gfx_button.pressed.connect(func() -> void: graphics_toggle_requested.emit())
	tr.add_child(gfx_button)

	audio_button = _util_btn("SFX: ON", 74)
	audio_button.pressed.connect(func() -> void: audio_toggle_requested.emit())
	tr.add_child(audio_button)

	var reset_btn := _util_btn("RESET", 74)
	reset_btn.pressed.connect(func() -> void: reset_requested.emit())
	tr.add_child(reset_btn)

	var lobby_btn := _util_btn("LOBBY", 78)
	lobby_btn.pressed.connect(func() -> void: lobby_requested.emit())
	tr.add_child(lobby_btn)

	# Bottom-left TouchJoystick.
	joystick = TouchJoystick.new()
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 34
	joystick.offset_top = -194
	joystick.offset_right = 194
	joystick.offset_bottom = -34
	joystick.joystick_changed.connect(func(v: Vector2) -> void: move_input_changed.emit(v))
	root.add_child(joystick)

	# Bottom-right Action Cluster: ATK, DASH, JUMP + 3 Sprint 2 circular SkillButtons (S1, S2, ULT).
	var cluster := Control.new()
	cluster.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cluster.offset_left = -356
	cluster.offset_top = -316
	cluster.offset_right = -18
	cluster.offset_bottom = -16
	cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cluster)

	attack_button = Button.new()
	attack_button.text = "ATK"
	attack_button.position = Vector2(228, 194)
	attack_button.size = Vector2(92, 92)
	attack_button.focus_mode = Control.FOCUS_NONE
	attack_button.add_theme_font_size_override("font_size", 19)
	attack_button.add_theme_stylebox_override("normal", _round_style(Color(0.18, 0.50, 0.84, 0.90), Color(0.62, 0.96, 1.0), 46))
	attack_button.add_theme_stylebox_override("pressed", _round_style(Color(0.38, 0.86, 1.0, 0.95), Color.WHITE, 46))
	attack_button.pressed.connect(func() -> void: attack_requested.emit())
	cluster.add_child(attack_button)

	dash_button = Button.new()
	dash_button.text = "DASH"
	dash_button.position = Vector2(138, 224)
	dash_button.size = Vector2(72, 56)
	dash_button.focus_mode = Control.FOCUS_NONE
	dash_button.add_theme_font_size_override("font_size", 13)
	dash_button.add_theme_stylebox_override("normal", _round_style(Color(0.32, 0.22, 0.54, 0.88), Color(0.84, 0.68, 1.0), 20))
	dash_button.add_theme_stylebox_override("disabled", _round_style(Color(0.14, 0.14, 0.20, 0.65), Color(0.45, 0.45, 0.52), 20))
	dash_button.add_theme_stylebox_override("pressed", _round_style(Color(0.56, 0.36, 0.88, 0.95), Color.WHITE, 20))
	dash_button.pressed.connect(func() -> void: dash_requested.emit())
	cluster.add_child(dash_button)

	jump_button = Button.new()
	jump_button.text = "JUMP"
	jump_button.position = Vector2(250, 114)
	jump_button.size = Vector2(68, 54)
	jump_button.focus_mode = Control.FOCUS_NONE
	jump_button.add_theme_font_size_override("font_size", 13)
	jump_button.add_theme_stylebox_override("normal", _round_style(Color(0.14, 0.22, 0.38, 0.88), Color(0.90, 0.74, 0.38), 18))
	jump_button.add_theme_stylebox_override("pressed", _round_style(Color(0.88, 0.68, 0.28, 0.95), Color.WHITE, 18))
	jump_button.pressed.connect(func() -> void: jump_requested.emit())
	cluster.add_child(jump_button)

	# Fan layout: S1 (Active 1), S2 (Active 2), ULT (Ultimate).
	var slot_specs: Array = [
		["s1", Vector2(140, 136), Vector2(68, 68)],
		["s2", Vector2(182, 58), Vector2(68, 68)],
		["ult", Vector2(52, 168), Vector2(78, 78)],
	]
	for spec: Array in slot_specs:
		var slot_id: String = spec[0] as String
		var sb := SkillButton.new()
		sb.ability_slot = slot_id
		sb.is_ultimate = (slot_id == "ult")
		sb.position = spec[1] as Vector2
		sb.size = spec[2] as Vector2
		sb.pressed.connect(func() -> void: ability_requested.emit(slot_id))
		cluster.add_child(sb)
		skill_buttons[slot_id] = sb

	# Victory / Defeat Modal ("REALM CONQUERED" — never "Booyah").
	modal_panel = PanelContainer.new()
	modal_panel.set_anchors_preset(Control.PRESET_CENTER)
	modal_panel.offset_left = -220
	modal_panel.offset_top = -115
	modal_panel.offset_right = 220
	modal_panel.offset_bottom = 115
	modal_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.08, 0.18, 0.94), Color(0.96, 0.78, 0.30), 22))
	root.add_child(modal_panel)

	var mv := VBoxContainer.new()
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_theme_constant_override("separation", 12)
	modal_panel.add_child(mv)

	modal_title_label = Label.new()
	modal_title_label.text = "REALM CONQUERED"
	modal_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_title_label.add_theme_font_size_override("font_size", 28)
	mv.add_child(modal_title_label)

	modal_subtitle_label = Label.new()
	modal_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal_subtitle_label.add_theme_font_size_override("font_size", 13)
	modal_subtitle_label.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	mv.add_child(modal_subtitle_label)

	var mrow := HBoxContainer.new()
	mrow.alignment = BoxContainer.ALIGNMENT_CENTER
	mrow.add_theme_constant_override("separation", 14)
	mv.add_child(mrow)

	var play_again := _util_btn("PLAY AGAIN", 150)
	play_again.custom_minimum_size = Vector2(150, 44)
	play_again.pressed.connect(func() -> void: reset_requested.emit())
	mrow.add_child(play_again)

	var ret_lobby := _util_btn("RETURN TO LOBBY", 175)
	ret_lobby.custom_minimum_size = Vector2(175, 44)
	ret_lobby.pressed.connect(func() -> void: lobby_requested.emit())
	mrow.add_child(ret_lobby)


func _util_btn(label_text: String, w: float) -> Button:
	var b := Button.new()
	b.text = label_text
	b.custom_minimum_size = Vector2(w, 36)
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", Color(0.98, 0.94, 0.82))
	b.add_theme_stylebox_override("normal", _round_style(Color(0.12, 0.16, 0.30, 0.88), Color(0.90, 0.74, 0.38), 12))
	b.add_theme_stylebox_override("hover", _round_style(Color(0.18, 0.24, 0.42, 0.95), Color(1.0, 0.90, 0.56), 12))
	b.add_theme_stylebox_override("pressed", _round_style(Color(0.88, 0.68, 0.28, 0.95), Color.WHITE, 12))
	return b


func _panel_style(bg: Color, border: Color, pad: float = 12.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.border_width_left = 2
	s.border_width_right = 2
	s.border_width_top = 2
	s.border_width_bottom = 2
	s.corner_radius_top_left = 12
	s.corner_radius_top_right = 12
	s.corner_radius_bottom_left = 12
	s.corner_radius_bottom_right = 12
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.75
	s.content_margin_bottom = pad * 0.75
	return s


func _bar_style(bg: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.corner_radius_top_left = 5
	s.corner_radius_top_right = 5
	s.corner_radius_bottom_left = 5
	s.corner_radius_bottom_right = 5
	return s


func _round_style(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.border_width_left = 2
	s.border_width_right = 2
	s.border_width_top = 2
	s.border_width_bottom = 2
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	return s
