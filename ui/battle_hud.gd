class_name BattleHUD
extends CanvasLayer
## Sprint 1 mobile battle HUD with Champion info, Affinity tag, gear/pause menu,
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
signal interact_requested()
signal swap_weapon_requested()
signal medkit_requested()
signal grenade_requested()
signal motion_toggle_requested()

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

var minimap: BattleMinimap
var tactical_map: TacticalMapOverlay
var inv_weapon_label: Label
var swap_button: Button
var medkit_button: Button
var grenade_button: Button
var interact_button: Button
var event_banner_panel: PanelContainer
var event_banner_label: Label
var toast_label: Label
var hit_vignette: Panel
var _event_banner_timer: float = 0.0
var _toast_timer: float = 0.0
var _hit_flash_alpha: float = 0.0

var dash_button: Button
var attack_button: Button
var jump_button: Button
var audio_button: Button
var gfx_button: Button
var motion_button: Button
var skill_buttons: Dictionary = {}
var gear_button: Button
var pause_overlay: Control

var modal_panel: PanelContainer
var modal_title_label: Label
var modal_subtitle_label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_build_ui()
	hide_modal()
	set_enemy_panel_visible(false)


func _process(delta: float) -> void:
	if _event_banner_timer > 0.0:
		_event_banner_timer = maxf(0.0, _event_banner_timer - delta)
		if _event_banner_timer == 0.0 and event_banner_panel != null:
			event_banner_panel.visible = false
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer == 0.0 and toast_label != null:
			toast_label.visible = false
	if _hit_flash_alpha > 0.0 and hit_vignette != null:
		_hit_flash_alpha = maxf(0.0, _hit_flash_alpha - delta * 2.8)
		hit_vignette.modulate.a = _hit_flash_alpha
		hit_vignette.visible = _hit_flash_alpha > 0.01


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


func update_enemy_hud(mob_name: String, cur: float, max_hp: float, state_name: String, is_boss: bool = false) -> void:
	if enemy_name_label != null:
		enemy_name_label.text = ("[BOSS] " + mob_name) if is_boss else mob_name
		enemy_name_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28) if is_boss else Color(1.0, 0.74, 0.76))
	if enemy_hp_bar != null:
		enemy_hp_bar.max_value = maxf(1.0, max_hp)
		enemy_hp_bar.value = cur
	if enemy_hp_label != null:
		enemy_hp_label.text = "%d / %d" % [ceili(cur), ceili(max_hp)]
	if enemy_state_label != null:
		enemy_state_label.text = state_name


func update_inventory_hud(summary: Dictionary) -> void:
	var wname: String = summary.get("weapon_name", "Signature") as String
	var bonus: int = int(summary.get("damage_bonus", 0.0))
	var rcol: Color = summary.get("weapon_rarity_color", Color.WHITE) as Color
	if inv_weapon_label != null:
		inv_weapon_label.text = ("%s (+%d)" % [wname, bonus]) if bonus > 0 else wname
		inv_weapon_label.add_theme_color_override("font_color", rcol)
	if swap_button != null:
		var wc: int = int(summary.get("weapon_count", 1))
		swap_button.text = "SWAP (%d)" % wc
		swap_button.disabled = wc <= 1
	if medkit_button != null:
		var mc: int = int(summary.get("medkits", 0))
		medkit_button.text = "MED: %d" % mc
		medkit_button.disabled = mc <= 0
	if grenade_button != null:
		var gc: int = int(summary.get("grenades", 0))
		grenade_button.text = "GREN: %d" % gc
		grenade_button.disabled = gc <= 0


func set_interact_prompt(prompt_text: String) -> void:
	if interact_button == null:
		return
	interact_button.visible = not prompt_text.is_empty()
	if not prompt_text.is_empty():
		interact_button.text = prompt_text


func show_toast(text: String, col: Color = Color(1.0, 0.90, 0.42), duration: float = 2.6) -> void:
	if toast_label == null:
		return
	toast_label.text = text
	toast_label.add_theme_color_override("font_color", col)
	toast_label.visible = true
	_toast_timer = duration


func show_event_banner(text: String, col: Color = Color(0.32, 0.90, 1.0), duration: float = 3.2) -> void:
	if event_banner_label == null or event_banner_panel == null:
		return
	event_banner_label.text = text
	event_banner_label.add_theme_color_override("font_color", col)
	event_banner_panel.visible = true
	_event_banner_timer = duration


func update_maps(
	p_pos: Vector3,
	p_yaw: float,
	cur_zone_r: float,
	tgt_zone_r: float,
	a_data: Dictionary,
	chests: Array[ArenaLootChest],
	enemies: Array[Dictionary]
) -> void:
	if minimap != null:
		minimap.update_state(p_pos, p_yaw, cur_zone_r, tgt_zone_r, a_data, chests, enemies)
	if tactical_map != null:
		tactical_map.update_state(p_pos, p_yaw, cur_zone_r, tgt_zone_r, a_data, chests, enemies)


func toggle_tactical_map() -> bool:
	if tactical_map != null:
		return tactical_map.toggle_map()
	return false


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


func set_motion_label(reduced: bool) -> void:
	if motion_button != null:
		motion_button.text = "MTN: LOW" if reduced else "MTN: FULL"


func trigger_hit_flash(strength: float = 0.55) -> void:
	if hit_vignette == null:
		return
	_hit_flash_alpha = clampf(strength, 0.0, 0.85)
	hit_vignette.modulate.a = _hit_flash_alpha
	hit_vignette.visible = true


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
	close_pause()
	if joystick != null:
		joystick.reset_joystick()
	update_dash_cooldown(0.0, 1.0)
	for slot: String in ["s1", "s2", "ult"]:
		update_ability_cooldown(slot, 0.0, 1.0)
	set_interact_prompt("")
	if tactical_map != null:
		tactical_map.close_map()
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
	zone_status_label.text = "SAFE ZONE: 190m"
	zone_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zone_status_label.add_theme_font_size_override("font_size", 11)
	zone_status_label.add_theme_color_override("font_color", Color(0.68, 0.94, 1.0))
	zone_status_panel.add_child(zone_status_label)

	# Full-screen red rim flash on incoming damage (non-colorblind, mute-safe cue).
	hit_vignette = Panel.new()
	hit_vignette.name = "HitVignette"
	hit_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	hit_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hit_vignette.visible = false
	var v_style := StyleBoxFlat.new()
	v_style.bg_color = Color(0.95, 0.16, 0.20, 0.08)
	v_style.border_color = Color(1.0, 0.22, 0.24, 0.78)
	v_style.set_border_width_all(12)
	hit_vignette.add_theme_stylebox_override("panel", v_style)
	root.add_child(hit_vignette)

	# Top-right gear: the only utility control on the combat HUD.
	gear_button = Button.new()
	gear_button.name = "GearButton"
	gear_button.focus_mode = Control.FOCUS_NONE
	gear_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gear_button.offset_left = -74
	gear_button.offset_top = 16
	gear_button.offset_right = -18
	gear_button.offset_bottom = 72
	gear_button.add_theme_stylebox_override("normal", _round_style(Color(0.07, 0.10, 0.22, 0.78), Color(0.90, 0.74, 0.36, 0.84), 28))
	gear_button.add_theme_stylebox_override("hover", _round_style(Color(0.18, 0.24, 0.42, 0.95), Color(1.0, 0.90, 0.56), 28))
	gear_button.add_theme_stylebox_override("pressed", _round_style(Color(0.88, 0.68, 0.28, 0.95), Color.WHITE, 28))
	gear_button.draw.connect(_draw_gear)
	gear_button.pressed.connect(toggle_pause)
	root.add_child(gear_button)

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

	# Live Corner Radar Minimap (under top-left Champion card; tap to expand full Tactical Map).
	minimap = BattleMinimap.new()
	minimap.name = "BattleMinimap"
	minimap.position = Vector2(18, 118)
	minimap.size = Vector2(132, 132)
	minimap.map_pressed.connect(func() -> void: toggle_tactical_map())
	root.add_child(minimap)

	# Playzone Event Banner (top-center under zone pill).
	event_banner_panel = PanelContainer.new()
	event_banner_panel.visible = false
	event_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	event_banner_panel.position = Vector2(-180, 128)
	event_banner_panel.custom_minimum_size = Vector2(360, 0)
	event_banner_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.12, 0.24, 0.90), Color(0.28, 0.90, 1.0), 8.0))
	root.add_child(event_banner_panel)
	event_banner_label = Label.new()
	event_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	event_banner_label.add_theme_font_size_override("font_size", 15)
	event_banner_panel.add_child(event_banner_label)

	# Loot Pickup Toast Notification (above inventory bar).
	toast_label = Label.new()
	toast_label.visible = false
	toast_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	toast_label.offset_left = -220
	toast_label.offset_top = -132
	toast_label.offset_right = 220
	toast_label.offset_bottom = -104
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 13)
	toast_label.add_theme_color_override("font_outline_color", Color.BLACK)
	toast_label.add_theme_constant_override("outline_size", 4)
	root.add_child(toast_label)

	# Contextual Interact Button (near unopened chests).
	interact_button = _util_btn("[ OPEN CHEST ]", 210)
	interact_button.visible = false
	interact_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	interact_button.offset_left = -105
	interact_button.offset_top = -104
	interact_button.offset_right = 105
	interact_button.offset_bottom = -66
	interact_button.add_theme_stylebox_override("normal", _round_style(Color(0.14, 0.36, 0.28, 0.92), Color(0.30, 1.0, 0.72), 14))
	interact_button.pressed.connect(func() -> void: interact_requested.emit())
	root.add_child(interact_button)

	# Compact Bottom-Center Inventory & Equipment Bar.
	var inv_panel := PanelContainer.new()
	inv_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	inv_panel.offset_left = -260
	inv_panel.offset_top = -56
	inv_panel.offset_right = 260
	inv_panel.offset_bottom = -12
	inv_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.09, 0.20, 0.84), Color(0.90, 0.74, 0.36, 0.80), 8.0))
	root.add_child(inv_panel)

	var inv_row := HBoxContainer.new()
	inv_row.add_theme_constant_override("separation", 6)
	inv_panel.add_child(inv_row)

	inv_weapon_label = Label.new()
	inv_weapon_label.text = "Signature Weapon"
	inv_weapon_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv_weapon_label.add_theme_font_size_override("font_size", 11)
	inv_weapon_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	inv_row.add_child(inv_weapon_label)

	swap_button = _util_btn("SWAP (1)", 74)
	swap_button.custom_minimum_size = Vector2(74, 28)
	swap_button.pressed.connect(func() -> void: swap_weapon_requested.emit())
	inv_row.add_child(swap_button)

	medkit_button = _util_btn("MED: 1", 64)
	medkit_button.custom_minimum_size = Vector2(64, 28)
	medkit_button.pressed.connect(func() -> void: medkit_requested.emit())
	inv_row.add_child(medkit_button)

	grenade_button = _util_btn("GREN: 1", 70)
	grenade_button.custom_minimum_size = Vector2(70, 28)
	grenade_button.pressed.connect(func() -> void: grenade_requested.emit())
	inv_row.add_child(grenade_button)

	# Full-screen Interactive Tactical Map Overlay.
	tactical_map = TacticalMapOverlay.new()
	tactical_map.name = "TacticalMapOverlay"
	root.add_child(tactical_map)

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

	_build_pause_menu(root)


## Drawn rather than typed so it never depends on the Android font having a gear glyph.
func _draw_gear() -> void:
	var c: Vector2 = gear_button.size * 0.5
	var col := Color(0.98, 0.94, 0.82)
	for i: int in range(8):
		var d := Vector2.from_angle(TAU * float(i) / 8.0)
		gear_button.draw_line(c + d * 9.0, c + d * 16.0, col, 5.0)
	gear_button.draw_arc(c, 9.0, 0.0, TAU, 32, col, 5.0, true)


func _build_pause_menu(root: Control) -> void:
	pause_overlay = ColorRect.new()
	pause_overlay.name = "PauseOverlay"
	(pause_overlay as ColorRect).color = Color(0.02, 0.03, 0.09, 0.72)
	pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_overlay.visible = false
	root.add_child(pause_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.08, 0.18, 0.96), Color(0.96, 0.78, 0.30), 22))
	center.add_child(panel)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	panel.add_child(list)

	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34))
	list.add_child(title)

	var resume := _menu_btn(list, "RESUME")
	resume.pressed.connect(close_pause)
	audio_button = _menu_btn(list, "SFX: ON")
	audio_button.pressed.connect(func() -> void: audio_toggle_requested.emit())
	gfx_button = _menu_btn(list, "GFX: MED")
	gfx_button.pressed.connect(func() -> void: graphics_toggle_requested.emit())
	motion_button = _menu_btn(list, "MTN: FULL")
	motion_button.pressed.connect(func() -> void: motion_toggle_requested.emit())
	var restart := _menu_btn(list, "RESTART MATCH")
	restart.pressed.connect(func() -> void:
		close_pause()
		reset_requested.emit()
	)
	var leave := _menu_btn(list, "RETURN TO LOBBY")
	leave.pressed.connect(func() -> void:
		close_pause()
		lobby_requested.emit()
	)


func _menu_btn(parent: Control, label_text: String) -> Button:
	var b := _util_btn(label_text, 260)
	b.custom_minimum_size = Vector2(260, 46)
	b.add_theme_font_size_override("font_size", 15)
	parent.add_child(b)
	return b


func toggle_pause() -> void:
	if pause_overlay == null:
		return
	if pause_overlay.visible:
		close_pause()
		return
	if joystick != null:
		joystick.reset_joystick()
	pause_overlay.visible = true
	get_tree().paused = true


func close_pause() -> void:
	if pause_overlay != null and pause_overlay.visible:
		pause_overlay.visible = false
		get_tree().paused = false


## Fades the whole HUD in after the Summoning Ritual.
func fade_in(duration: float = 0.45) -> void:
	for child: Node in get_children():
		if child is Control:
			(child as Control).modulate.a = 0.0
			create_tween().tween_property(child, "modulate:a", 1.0, duration)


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
