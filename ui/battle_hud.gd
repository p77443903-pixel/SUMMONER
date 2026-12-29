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
signal interact_requested()
signal swap_weapon_requested()
signal medkit_requested()
signal grenade_requested()
signal motion_toggle_requested()
# MODULE 01 PASS 1 — clean mobile HUD controls (mapped to existing systems / Covenant hooks).
signal defence_requested()
signal support_requested()
signal share_hp_requested()
signal share_xp_requested()
signal send_resources_requested()

const HUD_OBSIDIAN := Color(0.051, 0.075, 0.129, 0.84) # #0D1321 obsidian glass
const HUD_GOLD := Color(0.831, 0.643, 0.275, 1.0)      # #D4A446 hairline gold
const HUD_GOLD_BRIGHT := Color(1.0, 0.90, 0.62, 1.0)
const HUD_SAPPHIRE := Color(0.231, 0.510, 0.965, 1.0)  # #3B82F6
const HUD_SAPPHIRE_LIGHT := Color(0.65, 0.80, 1.0, 1.0)
const HUD_IVORY := Color(0.973, 0.965, 0.941, 1.0)     # #F8F6F0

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

# MODULE 01 PASS 1 — Captain covenant panel, balanced combat arc and quick-share wheel.
var captain_panel: PanelContainer
var xp_bar: ProgressBar
var xp_label: Label
var covenant_rail: HBoxContainer
var covenant_count_label: Label
var squad_slots: Array[PanelContainer] = []
var squad_slot_labels: Array[Label] = []
var share_wheel: CovenantShareWheel
var defence_button: Button
var support_button: Button
var inventory_panel: PanelContainer
var combat_cluster: Control

# Phase 1 Clean HUD: Pause/Settings gear + its collapsible panel (holds MTN/GFX/SFX/RESET/LOBBY).
var gear_button: Button
var settings_panel: PanelContainer
var settings_backdrop: ColorRect
var _settings_open: bool = false

var modal_panel: PanelContainer
var modal_title_label: Label
var modal_subtitle_label: Label


func _ready() -> void:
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


func update_divine_energy(cur: float, max_energy: float = 100.0) -> void:
	## Top-left XP / Divine Energy bar (Captain covenant power meter).
	if xp_bar != null:
		xp_bar.max_value = maxf(1.0, max_energy)
		xp_bar.value = clampf(cur, 0.0, max_energy)
	if xp_label != null:
		xp_label.text = "DIVINE ENERGY  %d / %d" % [ceili(cur), ceili(max_energy)]


func update_covenant_squad(active_count: int, total: int = 4, member_names: Array = []) -> void:
	## Top-left Divine Covenant 4/4 Squad Rail: Captain + 3 linked squadmates.
	if covenant_count_label != null:
		covenant_count_label.text = "%d / %d" % [clampi(active_count, 0, total), total]
	for i: int in range(squad_slots.size()):
		var slot: PanelContainer = squad_slots[i]
		if not is_instance_valid(slot):
			continue
		var active: bool = i < active_count
		slot.modulate = Color(1.0, 1.0, 1.0, 1.0) if active else Color(0.55, 0.58, 0.66, 0.58)
		var border: Color = HUD_GOLD if i == 0 else Color(0.376, 0.647, 0.98, 0.78)
		if not active:
			border = Color(0.40, 0.42, 0.50, 0.55)
		slot.add_theme_stylebox_override("panel", _round_style(Color(0.07, 0.10, 0.19, 0.92), border, 8))
		if i < squad_slot_labels.size() and squad_slot_labels[i] != null and i < member_names.size():
			squad_slot_labels[i].text = str(member_names[i]).to_upper()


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


## GOD only: the swap button shows the live stance and ammunition.
func set_weapon_mode(pistols: bool, ammo: int, reloading: bool) -> void:
	if swap_button == null:
		return
	swap_button.disabled = false
	if not pistols:
		swap_button.text = "SWAP\nSWORD\nPISTOL"
	elif reloading:
		swap_button.text = "SWAP\nPISTOL\nRELOAD"
	else:
		swap_button.text = "SWAP\nPISTOL\n%d" % ammo


func update_inventory_hud(summary: Dictionary) -> void:
	var wname: String = summary.get("weapon_name", "Signature") as String
	var bonus: int = int(summary.get("damage_bonus", 0.0))
	var rcol: Color = summary.get("weapon_rarity_color", Color.WHITE) as Color
	if inv_weapon_label != null:
		inv_weapon_label.text = ("%s (+%d)" % [wname, bonus]) if bonus > 0 else wname
		inv_weapon_label.add_theme_color_override("font_color", rcol)
	if swap_button != null:
		var wc: int = int(summary.get("weapon_count", 1))
		swap_button.text = "SWAP (%d)\nSWORD\nPISTOL" % wc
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
	if joystick != null:
		joystick.reset_joystick()
	update_dash_cooldown(0.0, 1.0)
	for slot: String in ["s1", "s2", "ult"]:
		update_ability_cooldown(slot, 0.0, 1.0)
	set_interact_prompt("")
	if tactical_map != null:
		tactical_map.close_map()
	toggle_settings_panel(false)
	hide_modal()


func _build_ui() -> void:
	var root := Control.new()
	root.name = "HUDRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_captain_panel(root)
	_build_enemy_panel(root)
	_build_zone_pill(root)
	_build_hit_vignette(root)
	# Settings/debug controls stay collapsed behind the gear; only the clean combat HUD is visible.
	_build_settings_gear(root)
	_build_settings_panel(root)
	_build_joystick(root)
	_build_share_wheel(root)
	_build_combat_arc(root)
	_build_minimap(root)
	_build_event_banner(root)
	_build_toast(root)
	_build_interact_button(root)
	_build_inventory_strip(root)
	_build_tactical_map(root)
	_build_modal(root)


func _hud_panel_style(bg: Color, border: Color, pad: float = 10.0) -> StyleBoxFlat:
	## Obsidian glass (#0D1321) card with a hairline gold/semantic border.
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.border_width_left = 1
	s.border_width_right = 1
	s.border_width_top = 1
	s.border_width_bottom = 1
	s.corner_radius_top_left = 12
	s.corner_radius_top_right = 12
	s.corner_radius_bottom_left = 12
	s.corner_radius_bottom_right = 12
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	s.shadow_size = 4
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.72
	s.content_margin_bottom = pad * 0.72
	return s


func _build_captain_panel(root: Control) -> void:
	# Top-left: Captain HP, XP/Divine Energy and Divine Covenant 4/4 Squad Rail.
	captain_panel = PanelContainer.new()
	captain_panel.name = "CaptainPanel"
	captain_panel.position = Vector2(18, 16)
	captain_panel.custom_minimum_size = Vector2(318, 0)
	captain_panel.add_theme_stylebox_override("panel", _hud_panel_style(HUD_OBSIDIAN, HUD_GOLD, 11.0))
	root.add_child(captain_panel)

	var tl_v := VBoxContainer.new()
	tl_v.add_theme_constant_override("separation", 3)
	captain_panel.add_child(tl_v)

	var row1 := HBoxContainer.new()
	tl_v.add_child(row1)
	champ_name_label = Label.new()
	champ_name_label.text = "AURELIUS"
	champ_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	champ_name_label.add_theme_font_size_override("font_size", 16)
	champ_name_label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.74))
	row1.add_child(champ_name_label)
	hp_label = Label.new()
	hp_label.text = "140 / 140"
	hp_label.add_theme_font_size_override("font_size", 12)
	hp_label.add_theme_color_override("font_color", HUD_IVORY)
	row1.add_child(hp_label)

	hp_bar = ProgressBar.new()
	hp_bar.show_percentage = false
	hp_bar.custom_minimum_size = Vector2(0, 13)
	hp_bar.add_theme_stylebox_override("background", _bar_style(Color(0.025, 0.035, 0.07, 0.92)))
	hp_bar.add_theme_stylebox_override("fill", _bar_style(Color(0.94, 0.91, 0.82, 1.0)))
	tl_v.add_child(hp_bar)

	var xp_row := HBoxContainer.new()
	xp_row.add_theme_constant_override("separation", 6)
	tl_v.add_child(xp_row)
	xp_label = Label.new()
	xp_label.text = "DIVINE ENERGY  100 / 100"
	xp_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_label.add_theme_font_size_override("font_size", 9)
	xp_label.add_theme_color_override("font_color", HUD_SAPPHIRE_LIGHT)
	xp_row.add_child(xp_label)
	champ_class_label = Label.new()
	champ_class_label.text = "GOD  •  Tank/Support"
	champ_class_label.add_theme_font_size_override("font_size", 9)
	champ_class_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
	xp_row.add_child(champ_class_label)

	xp_bar = ProgressBar.new()
	xp_bar.show_percentage = false
	xp_bar.custom_minimum_size = Vector2(0, 7)
	xp_bar.max_value = 100.0
	xp_bar.value = 100.0
	xp_bar.add_theme_stylebox_override("background", _bar_style(Color(0.025, 0.035, 0.07, 0.92)))
	xp_bar.add_theme_stylebox_override("fill", _bar_style(Color(0.23, 0.51, 0.965, 1.0)))
	tl_v.add_child(xp_bar)

	var row_tags := HBoxContainer.new()
	tl_v.add_child(row_tags)
	affinity_tag_label = Label.new()
	affinity_tag_label.text = "NATIVE +10% PWR"
	affinity_tag_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	affinity_tag_label.add_theme_font_size_override("font_size", 10)
	affinity_tag_label.add_theme_color_override("font_color", HUD_GOLD_BRIGHT)
	row_tags.add_child(affinity_tag_label)
	mobs_left_label = Label.new()
	mobs_left_label.text = "MOBS: 3 / 3"
	mobs_left_label.add_theme_font_size_override("font_size", 10)
	mobs_left_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.62))
	row_tags.add_child(mobs_left_label)

	# Divine Covenant 4/4 Squad Rail (Captain + 3 linked squadmates).
	var cov_header := HBoxContainer.new()
	tl_v.add_child(cov_header)
	var cov_title := Label.new()
	cov_title.text = "DIVINE COVENANT"
	cov_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cov_title.add_theme_font_size_override("font_size", 9)
	cov_title.add_theme_color_override("font_color", HUD_GOLD_BRIGHT)
	cov_header.add_child(cov_title)
	covenant_count_label = Label.new()
	covenant_count_label.text = "4 / 4"
	covenant_count_label.add_theme_font_size_override("font_size", 9)
	covenant_count_label.add_theme_color_override("font_color", HUD_SAPPHIRE_LIGHT)
	cov_header.add_child(covenant_count_label)

	covenant_rail = HBoxContainer.new()
	covenant_rail.name = "CovenantSquadRail"
	covenant_rail.add_theme_constant_override("separation", 4)
	tl_v.add_child(covenant_rail)
	var default_names: Array[String] = ["CAPTAIN", "ALLY II", "ALLY III", "ALLY IV"]
	for i: int in range(4):
		var slot := PanelContainer.new()
		slot.name = "SquadSlot%d" % i
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.custom_minimum_size = Vector2(0, 23)
		var border: Color = HUD_GOLD if i == 0 else Color(0.376, 0.647, 0.98, 0.78)
		slot.add_theme_stylebox_override("panel", _round_style(Color(0.07, 0.10, 0.19, 0.92), border, 8))
		var slbl := Label.new()
		slbl.text = default_names[i]
		slbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slbl.add_theme_font_size_override("font_size", 8)
		slbl.add_theme_color_override("font_color", HUD_GOLD_BRIGHT if i == 0 else HUD_IVORY)
		slbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(slbl)
		covenant_rail.add_child(slot)
		squad_slots.append(slot)
		squad_slot_labels.append(slbl)


func _build_enemy_panel(root: Control) -> void:
	# Top-center Enemy Mob HP Panel.
	enemy_panel = PanelContainer.new()
	enemy_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	enemy_panel.position = Vector2(-145, 16)
	enemy_panel.custom_minimum_size = Vector2(290, 0)
	enemy_panel.add_theme_stylebox_override("panel", _hud_panel_style(Color(0.07, 0.06, 0.10, 0.82), Color(1.0, 0.52, 0.38, 0.82), 9.0))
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


func _build_zone_pill(root: Control) -> void:
	zone_status_panel = PanelContainer.new()
	zone_status_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	zone_status_panel.position = Vector2(-145, 92)
	zone_status_panel.custom_minimum_size = Vector2(290, 0)
	zone_status_panel.add_theme_stylebox_override("panel", _hud_panel_style(Color(0.051, 0.075, 0.129, 0.84), Color(0.28, 0.72, 1.0, 0.78), 6.0))
	root.add_child(zone_status_panel)
	zone_status_label = Label.new()
	zone_status_label.text = "SAFE ZONE: 190m"
	zone_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zone_status_label.add_theme_font_size_override("font_size", 11)
	zone_status_label.add_theme_color_override("font_color", Color(0.68, 0.94, 1.0))
	zone_status_panel.add_child(zone_status_label)


func _build_hit_vignette(root: Control) -> void:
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


func _build_joystick(root: Control) -> void:
	joystick = TouchJoystick.new()
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 34
	joystick.offset_top = -194
	joystick.offset_right = 194
	joystick.offset_bottom = -34
	joystick.base_color = Color(0.051, 0.075, 0.129, 0.62)
	joystick.ring_color = Color(0.831, 0.643, 0.275, 0.80)
	joystick.knob_color = Color(0.376, 0.647, 0.980, 0.86)
	joystick.joystick_changed.connect(func(v: Vector2) -> void: move_input_changed.emit(v))
	root.add_child(joystick)


func _build_share_wheel(root: Control) -> void:
	# Bottom-center: one-thumb Divine Covenant Quick-Share radial wheel.
	share_wheel = CovenantShareWheel.new()
	share_wheel.name = "CovenantShareWheel"
	share_wheel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	share_wheel.offset_left = -68
	share_wheel.offset_top = -198
	share_wheel.offset_right = 68
	share_wheel.offset_bottom = -62
	share_wheel.share_hp_pressed.connect(func() -> void: share_hp_requested.emit())
	share_wheel.share_xp_pressed.connect(func() -> void: share_xp_requested.emit())
	share_wheel.send_resources_pressed.connect(func() -> void: send_resources_requested.emit())
	root.add_child(share_wheel)


func _build_combat_arc(root: Control) -> void:
	# Bottom-right: Balanced Combat Arc — Attack, Weapon Swap, Defence Ward/Parry, Support Pulse
	# with Dash/Jump and the 3 champion ability slots integrated around the arc.
	combat_cluster = Control.new()
	combat_cluster.name = "BalancedCombatArc"
	combat_cluster.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	combat_cluster.offset_left = -402
	combat_cluster.offset_top = -356
	combat_cluster.offset_right = -12
	combat_cluster.offset_bottom = -12
	combat_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(combat_cluster)

	attack_button = Button.new()
	attack_button.name = "AttackButton"
	attack_button.text = "ATTACK"
	attack_button.position = Vector2(266, 228)
	attack_button.size = Vector2(102, 102)
	attack_button.focus_mode = Control.FOCUS_NONE
	_style_combat_button(attack_button, Color(0.09, 0.22, 0.52, 0.94), HUD_GOLD, 51, 17)
	attack_button.add_theme_stylebox_override("pressed", _round_style(Color(0.24, 0.52, 0.98, 0.98), Color.WHITE, 51))
	attack_button.pressed.connect(func() -> void: attack_requested.emit())
	combat_cluster.add_child(attack_button)

	swap_button = Button.new()
	swap_button.name = "WeaponSwapButton"
	swap_button.text = "SWAP\nSWORD\nPISTOL"
	swap_button.position = Vector2(160, 252)
	swap_button.size = Vector2(94, 64)
	swap_button.focus_mode = Control.FOCUS_NONE
	_style_combat_button(swap_button, Color(0.07, 0.095, 0.17, 0.94), HUD_GOLD, 18, 10)
	swap_button.pressed.connect(func() -> void: swap_weapon_requested.emit())
	combat_cluster.add_child(swap_button)

	defence_button = Button.new()
	defence_button.name = "DefenceWardButton"
	defence_button.text = "WARD\nPARRY"
	defence_button.position = Vector2(264, 138)
	defence_button.size = Vector2(96, 68)
	defence_button.focus_mode = Control.FOCUS_NONE
	_style_combat_button(defence_button, Color(0.07, 0.13, 0.25, 0.94), Color(0.376, 0.647, 0.98, 0.92), 18, 11)
	defence_button.pressed.connect(func() -> void: defence_requested.emit())
	combat_cluster.add_child(defence_button)

	support_button = Button.new()
	support_button.name = "SupportDivinePulseButton"
	support_button.text = "DIVINE\nPULSE"
	support_button.position = Vector2(162, 168)
	support_button.size = Vector2(94, 66)
	support_button.focus_mode = Control.FOCUS_NONE
	_style_combat_button(support_button, Color(0.12, 0.11, 0.23, 0.94), Color(0.98, 0.84, 0.48, 0.92), 18, 11)
	support_button.pressed.connect(func() -> void: support_requested.emit())
	combat_cluster.add_child(support_button)

	dash_button = Button.new()
	dash_button.text = "DASH"
	dash_button.position = Vector2(76, 258)
	dash_button.size = Vector2(78, 54)
	dash_button.focus_mode = Control.FOCUS_NONE
	_style_combat_button(dash_button, Color(0.16, 0.12, 0.30, 0.92), Color(0.80, 0.68, 1.0, 0.88), 18, 12)
	dash_button.add_theme_stylebox_override("disabled", _round_style(Color(0.09, 0.10, 0.16, 0.72), Color(0.42, 0.44, 0.52), 18))
	dash_button.pressed.connect(func() -> void: dash_requested.emit())
	combat_cluster.add_child(dash_button)

	jump_button = Button.new()
	jump_button.text = "JUMP"
	jump_button.position = Vector2(78, 182)
	jump_button.size = Vector2(76, 52)
	jump_button.focus_mode = Control.FOCUS_NONE
	_style_combat_button(jump_button, Color(0.07, 0.11, 0.20, 0.92), Color(0.831, 0.643, 0.275, 0.85), 17, 12)
	jump_button.pressed.connect(func() -> void: jump_requested.emit())
	combat_cluster.add_child(jump_button)

	# Champion S1 / S2 / ULT remain reachable as compact circular skill slots on the arc.
	var slot_specs: Array = [
		["s1", Vector2(8, 256), Vector2(62, 62)],
		["s2", Vector2(6, 176), Vector2(62, 62)],
		["ult", Vector2(78, 88), Vector2(76, 76)],
	]
	for spec: Array in slot_specs:
		var slot_id: String = spec[0] as String
		var sb := SkillButton.new()
		sb.ability_slot = slot_id
		sb.is_ultimate = (slot_id == "ult")
		sb.position = spec[1] as Vector2
		sb.size = spec[2] as Vector2
		sb.pressed.connect(func() -> void: ability_requested.emit(slot_id))
		combat_cluster.add_child(sb)
		skill_buttons[slot_id] = sb


func _style_combat_button(btn: Button, bg: Color, border: Color, radius: int, font_size: int) -> void:
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", HUD_IVORY)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_stylebox_override("normal", _round_style(bg, border, radius))
	btn.add_theme_stylebox_override("hover", _round_style(bg.lightened(0.12), border.lightened(0.2), radius))
	btn.add_theme_stylebox_override("pressed", _round_style(bg.lightened(0.25), Color.WHITE, radius))
	btn.add_theme_stylebox_override("disabled", _round_style(Color(0.07, 0.08, 0.14, 0.72), Color(0.38, 0.40, 0.48), radius))


func _build_minimap(root: Control) -> void:
	minimap = BattleMinimap.new()
	minimap.name = "BattleMinimap"
	minimap.position = Vector2(18, 192)
	minimap.size = Vector2(132, 132)
	minimap.map_pressed.connect(func() -> void: toggle_tactical_map())
	root.add_child(minimap)


func _build_event_banner(root: Control) -> void:
	event_banner_panel = PanelContainer.new()
	event_banner_panel.visible = false
	event_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	event_banner_panel.position = Vector2(-180, 128)
	event_banner_panel.custom_minimum_size = Vector2(360, 0)
	event_banner_panel.add_theme_stylebox_override("panel", _hud_panel_style(Color(0.051, 0.075, 0.129, 0.92), Color(0.28, 0.72, 1.0, 0.90), 8.0))
	root.add_child(event_banner_panel)
	event_banner_label = Label.new()
	event_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	event_banner_label.add_theme_font_size_override("font_size", 15)
	event_banner_panel.add_child(event_banner_label)


func _build_toast(root: Control) -> void:
	toast_label = Label.new()
	toast_label.visible = false
	toast_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	toast_label.offset_left = -230
	toast_label.offset_top = -290
	toast_label.offset_right = 230
	toast_label.offset_bottom = -262
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 13)
	toast_label.add_theme_color_override("font_outline_color", Color.BLACK)
	toast_label.add_theme_constant_override("outline_size", 4)
	root.add_child(toast_label)


func _build_interact_button(root: Control) -> void:
	interact_button = _util_btn("[ OPEN CHEST ]", 210)
	interact_button.visible = false
	interact_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	interact_button.offset_left = -105
	interact_button.offset_top = -252
	interact_button.offset_right = 105
	interact_button.offset_bottom = -214
	interact_button.add_theme_stylebox_override("normal", _round_style(Color(0.09, 0.16, 0.14, 0.92), HUD_GOLD, 14))
	interact_button.pressed.connect(func() -> void: interact_requested.emit())
	root.add_child(interact_button)


func _build_inventory_strip(root: Control) -> void:
	# Compact bottom-center consumables/loadout strip (weapon swap lives on the combat arc).
	inventory_panel = PanelContainer.new()
	inventory_panel.name = "LoadoutStrip"
	inventory_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	inventory_panel.offset_left = -190
	inventory_panel.offset_top = -52
	inventory_panel.offset_right = 190
	inventory_panel.offset_bottom = -10
	inventory_panel.add_theme_stylebox_override("panel", _hud_panel_style(Color(0.051, 0.075, 0.129, 0.84), Color(0.831, 0.643, 0.275, 0.72), 7.0))
	root.add_child(inventory_panel)

	var inv_row := HBoxContainer.new()
	inv_row.add_theme_constant_override("separation", 6)
	inventory_panel.add_child(inv_row)

	inv_weapon_label = Label.new()
	inv_weapon_label.text = "Signature Weapon"
	inv_weapon_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv_weapon_label.add_theme_font_size_override("font_size", 10)
	inv_weapon_label.add_theme_color_override("font_color", HUD_IVORY)
	inv_weapon_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	inv_row.add_child(inv_weapon_label)

	medkit_button = _util_btn("MED: 1", 62)
	medkit_button.custom_minimum_size = Vector2(62, 28)
	medkit_button.add_theme_font_size_override("font_size", 10)
	medkit_button.pressed.connect(func() -> void: medkit_requested.emit())
	inv_row.add_child(medkit_button)

	grenade_button = _util_btn("GREN: 1", 68)
	grenade_button.custom_minimum_size = Vector2(68, 28)
	grenade_button.add_theme_font_size_override("font_size", 10)
	grenade_button.pressed.connect(func() -> void: grenade_requested.emit())
	inv_row.add_child(grenade_button)


func _build_tactical_map(root: Control) -> void:
	tactical_map = TacticalMapOverlay.new()
	tactical_map.name = "TacticalMapOverlay"
	root.add_child(tactical_map)


func _build_modal(root: Control) -> void:
	# Victory / Defeat Modal ("REALM CONQUERED" — never "Booyah").
	modal_panel = PanelContainer.new()
	modal_panel.set_anchors_preset(Control.PRESET_CENTER)
	modal_panel.offset_left = -220
	modal_panel.offset_top = -115
	modal_panel.offset_right = 220
	modal_panel.offset_bottom = 115
	modal_panel.add_theme_stylebox_override("panel", _hud_panel_style(Color(0.051, 0.075, 0.129, 0.95), HUD_GOLD, 22.0))
	root.add_child(modal_panel)

	var mv := VBoxContainer.new()
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_theme_constant_override("separation", 12)
	modal_panel.add_child(mv)

	modal_title_label = Label.new()
	modal_title_label.text = "REALM CONQUERED"
	modal_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_title_label.add_theme_font_size_override("font_size", 28)
	modal_title_label.add_theme_color_override("font_color", HUD_GOLD_BRIGHT)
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


func _build_settings_gear(root: Control) -> void:
	## Single clean top-right gear icon replacing the old row of exposed debug buttons.
	gear_button = Button.new()
	gear_button.name = "SettingsGearButton"
	gear_button.text = "⚙"
	gear_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gear_button.offset_left = -58
	gear_button.offset_top = 16
	gear_button.offset_right = -18
	gear_button.offset_bottom = 56
	gear_button.focus_mode = Control.FOCUS_NONE
	gear_button.add_theme_font_size_override("font_size", 22)
	gear_button.add_theme_color_override("font_color", Color(0.96, 0.94, 0.86))
	gear_button.add_theme_stylebox_override("normal", _round_style(Color(0.12, 0.16, 0.30, 0.88), Color(0.90, 0.74, 0.38), 20))
	gear_button.add_theme_stylebox_override("hover", _round_style(Color(0.18, 0.24, 0.42, 0.95), Color(1.0, 0.90, 0.56), 20))
	gear_button.pressed.connect(func() -> void: toggle_settings_panel())
	root.add_child(gear_button)


func _build_settings_panel(root: Control) -> void:
	## Compact Pause/Settings panel opened from the gear icon: holds MTN/GFX/SFX/RESET/LOBBY
	## so the main battle HUD itself stays clean of raw debug controls.
	settings_backdrop = ColorRect.new()
	settings_backdrop.name = "SettingsBackdrop"
	settings_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings_backdrop.color = Color(0.02, 0.02, 0.05, 0.56)
	settings_backdrop.visible = false
	settings_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	settings_backdrop.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			toggle_settings_panel(false)
		elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
			toggle_settings_panel(false)
	)
	root.add_child(settings_backdrop)

	settings_panel = PanelContainer.new()
	settings_panel.name = "SettingsPanel"
	settings_panel.visible = false
	settings_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	settings_panel.offset_left = -246
	settings_panel.offset_top = 62
	settings_panel.offset_right = -18
	settings_panel.offset_bottom = 268
	settings_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	settings_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.08, 0.18, 0.96), Color(0.90, 0.74, 0.36, 0.90), 14.0))
	root.add_child(settings_panel)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	settings_panel.add_child(sv)

	var title := Label.new()
	title.text = "SETTINGS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", Color(0.96, 0.84, 0.50))
	sv.add_child(title)

	motion_button = _util_btn("MTN: FULL", 210)
	motion_button.custom_minimum_size = Vector2(210, 34)
	motion_button.pressed.connect(func() -> void: motion_toggle_requested.emit())
	sv.add_child(motion_button)

	gfx_button = _util_btn("GFX: MED", 210)
	gfx_button.custom_minimum_size = Vector2(210, 34)
	gfx_button.pressed.connect(func() -> void: graphics_toggle_requested.emit())
	sv.add_child(gfx_button)

	audio_button = _util_btn("SFX: ON", 210)
	audio_button.custom_minimum_size = Vector2(210, 34)
	audio_button.pressed.connect(func() -> void: audio_toggle_requested.emit())
	sv.add_child(audio_button)

	var reset_btn := _util_btn("RESET ARENA", 210)
	reset_btn.custom_minimum_size = Vector2(210, 34)
	reset_btn.pressed.connect(func() -> void:
		toggle_settings_panel(false)
		reset_requested.emit()
	)
	sv.add_child(reset_btn)

	var lobby_btn := _util_btn("RETURN TO LOBBY", 210)
	lobby_btn.custom_minimum_size = Vector2(210, 34)
	lobby_btn.pressed.connect(func() -> void:
		toggle_settings_panel(false)
		lobby_requested.emit()
	)
	sv.add_child(lobby_btn)


func toggle_settings_panel(force_open: Variant = null) -> void:
	_settings_open = (force_open as bool) if force_open != null else not _settings_open
	if settings_panel != null:
		settings_panel.visible = _settings_open
	if settings_backdrop != null:
		settings_backdrop.visible = _settings_open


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
	s.border_width_left = 1
	s.border_width_right = 1
	s.border_width_top = 1
	s.border_width_bottom = 1
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	return s
