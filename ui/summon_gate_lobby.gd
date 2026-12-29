class_name SummonGateLobby
extends CanvasLayer
## Dark anime glassmorphism "SUMMON GATE" start lobby for 5 Champions x 5 Arenas.

signal selection_changed(champion_id: String, arena_id: String)
signal enter_arena_requested(champion_id: String, arena_id: String)

var selected_champion_id: String = "aurelius"
var selected_arena_id: String = "heaven_kingdom"

var _root: Control
var _champ_cards: Dictionary = {}
var _arena_cards: Dictionary = {}
var _matchup_panel: PanelContainer
var _matchup_label: Label
var _enter_btn: Button
var _champ_detail_label: Label
var _pedestal_container: SubViewportContainer
var _pedestal_preview: SummonPedestalPreview


func _ready() -> void:
	_build_ui()
	_refresh_selection_ui()
	if _pedestal_preview != null:
		_pedestal_preview.show_champion(selected_champion_id)


func show_lobby() -> void:
	visible = true
	_refresh_selection_ui()
	if _pedestal_preview != null:
		_pedestal_preview.show_champion(selected_champion_id)


func hide_lobby() -> void:
	visible = false


func select_champion(champ_id: String) -> void:
	if not ChampionRegistry.CHAMPIONS.has(champ_id):
		return
	selected_champion_id = champ_id
	_refresh_selection_ui()
	if _pedestal_preview != null:
		_pedestal_preview.show_champion(selected_champion_id)
	selection_changed.emit(selected_champion_id, selected_arena_id)


func select_arena(arena_id: String) -> void:
	if not ArenaRegistry.ARENAS.has(arena_id) and not GoldArenaConfig.is_gold_arena(arena_id):
		return
	selected_arena_id = arena_id
	_refresh_selection_ui()
	selection_changed.emit(selected_champion_id, selected_arena_id)


func get_matchup_badge_text() -> String:
	return _matchup_label.text if _matchup_label != null else ""


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "LobbyRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	# Phase 1 Professional Summon Gate Lobby: live 3D SubViewport preview of the selected
	# Champion, rotating on a lit summoning pedestal, positioned behind the dark translucent
	# fantasy UI cards (drawn after it below) so it reads through the glass like a stage light.
	_pedestal_container = SubViewportContainer.new()
	_pedestal_container.name = "SummonPedestalContainer"
	_pedestal_container.stretch = true
	_pedestal_container.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_pedestal_container.offset_left = -180
	_pedestal_container.offset_top = 70
	_pedestal_container.offset_right = 180
	_pedestal_container.offset_bottom = 490
	_pedestal_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_pedestal_container)

	_pedestal_preview = SummonPedestalPreview.new()
	_pedestal_container.add_child(_pedestal_preview)

	# Subtle translucent dark anime glass tint so the live 3D arena AND pedestal preview gleam behind!
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.04, 0.05, 0.12, 0.58)
	_root.add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	_root.add_child(margin)

	var main_vbox := VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 10)
	margin.add_child(main_vbox)

	# Title Header.
	var title_box := VBoxContainer.new()
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 2)
	main_vbox.add_child(title_box)

	var title := Label.new()
	title.text = "SUMMONER: WORLDS COLLIDE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(1.0, 0.91, 0.62))
	title_box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "SUMMON GATE  •  CHOOSE YOUR CHAMPION & DIMENSIONAL ARENA"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0, 0.92))
	title_box.add_child(subtitle)

	# Section A: Choose Your Champion.
	var sec_a_lbl := Label.new()
	sec_a_lbl.text = "A. CHOOSE YOUR CHAMPION"
	sec_a_lbl.add_theme_font_size_override("font_size", 13)
	sec_a_lbl.add_theme_color_override("font_color", Color(0.96, 0.84, 0.50))
	main_vbox.add_child(sec_a_lbl)

	var champ_row := HBoxContainer.new()
	champ_row.add_theme_constant_override("separation", 10)
	champ_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(champ_row)

	for cid: String in ChampionRegistry.get_all_ids():
		var cd: Dictionary = ChampionRegistry.get_champion(cid)
		var btn := _create_card_button(
			"%s\n[%s]\n%s\nHome: %s" % [
				(cd["name"] as String).to_upper(),
				cd["class_name"] as String,
				cd["role"] as String,
				cd["home_realm"] as String,
			],
			cd["accent_color"] as Color
		)
		btn.pressed.connect(func() -> void: select_champion(cid))
		champ_row.add_child(btn)
		_champ_cards[cid] = btn

	# Selected Champion Weapon / Spec Summary.
	_champ_detail_label = Label.new()
	_champ_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_champ_detail_label.add_theme_font_size_override("font_size", 12)
	_champ_detail_label.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0, 0.92))
	main_vbox.add_child(_champ_detail_label)

	# Section B: Choose Your Arena.
	var sec_b_lbl := Label.new()
	sec_b_lbl.text = "B. CHOOSE YOUR ARENA"
	sec_b_lbl.add_theme_font_size_override("font_size", 13)
	sec_b_lbl.add_theme_color_override("font_color", Color(0.62, 0.88, 1.0))
	main_vbox.add_child(sec_b_lbl)

	var arena_row := HBoxContainer.new()
	arena_row.add_theme_constant_override("separation", 10)
	arena_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(arena_row)

	# Module 01 Gold Arena lives in its own config, outside the five-arena registry.
	for aid: String in ArenaRegistry.get_all_ids() + [GoldArenaConfig.ARENA_ID]:
		var ad: Dictionary = GoldArenaConfig.get_arena_data() if GoldArenaConfig.is_gold_arena(aid) else ArenaRegistry.get_arena(aid)
		var btn := _create_card_button(
			"%s\nNative:\n%s" % [
				(ad["name"] as String).to_upper(),
				ad["native_champion_name"] as String,
			],
			ad["accent_color"] as Color
		)
		btn.pressed.connect(func() -> void: select_arena(aid))
		arena_row.add_child(btn)
		_arena_cards[aid] = btn

	# Live Matchup Banner + Primary ENTER ARENA CTA.
	var bottom_bar := VBoxContainer.new()
	bottom_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_bar.add_theme_constant_override("separation", 10)
	main_vbox.add_child(bottom_bar)

	_matchup_panel = PanelContainer.new()
	_matchup_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom_bar.add_child(_matchup_panel)

	_matchup_label = Label.new()
	_matchup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_matchup_label.add_theme_font_size_override("font_size", 15)
	_matchup_panel.add_child(_matchup_label)

	_enter_btn = Button.new()
	_enter_btn.text = "ENTER ARENA"
	_enter_btn.custom_minimum_size = Vector2(280, 52)
	_enter_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_enter_btn.add_theme_font_size_override("font_size", 18)
	_enter_btn.add_theme_color_override("font_color", Color(0.08, 0.08, 0.14))
	_enter_btn.add_theme_stylebox_override("normal", _style_box(Color(0.96, 0.78, 0.26, 0.98), Color(1.0, 0.96, 0.78), 3, 24))
	_enter_btn.add_theme_stylebox_override("hover", _style_box(Color(1.0, 0.86, 0.42, 1.0), Color(1.0, 1.0, 1.0), 3, 24))
	_enter_btn.add_theme_stylebox_override("pressed", _style_box(Color(0.84, 0.62, 0.16, 1.0), Color(1.0, 0.96, 0.78), 3, 24))
	_enter_btn.pressed.connect(func() -> void: enter_arena_requested.emit(selected_champion_id, selected_arena_id))
	bottom_bar.add_child(_enter_btn)


func _create_card_button(text: String, accent: Color) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 112)
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.add_theme_font_size_override("font_size", 12)
	btn.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	btn.set_meta("accent", accent)
	return btn


func _refresh_selection_ui() -> void:
	for cid: String in _champ_cards.keys():
		var btn := _champ_cards[cid] as Button
		var accent: Color = btn.get_meta("accent") as Color
		var is_sel: bool = (cid == selected_champion_id)
		btn.add_theme_stylebox_override(
			"normal",
			_style_box(Color(0.12, 0.16, 0.30, 0.94) if is_sel else Color(0.06, 0.08, 0.18, 0.72), accent if is_sel else Color(0.45, 0.50, 0.66, 0.45), 3 if is_sel else 1, 14)
		)
		btn.add_theme_stylebox_override(
			"hover",
			_style_box(Color(0.16, 0.22, 0.38, 0.96), accent, 3, 14)
		)

	for aid: String in _arena_cards.keys():
		var btn := _arena_cards[aid] as Button
		var accent: Color = btn.get_meta("accent") as Color
		var is_sel: bool = (aid == selected_arena_id)
		btn.add_theme_stylebox_override(
			"normal",
			_style_box(Color(0.12, 0.16, 0.30, 0.94) if is_sel else Color(0.06, 0.08, 0.18, 0.72), accent if is_sel else Color(0.45, 0.50, 0.66, 0.45), 3 if is_sel else 1, 14)
		)
		btn.add_theme_stylebox_override(
			"hover",
			_style_box(Color(0.16, 0.22, 0.38, 0.96), accent, 3, 14)
		)

	var cd: Dictionary = ChampionRegistry.get_champion(selected_champion_id)
	if _champ_detail_label != null:
		var ab: Dictionary = cd.get("abilities", {}) as Dictionary
		var s1_name: String = (ab.get("s1", {}) as Dictionary).get("name", "S1") as String
		var s2_name: String = (ab.get("s2", {}) as Dictionary).get("name", "S2") as String
		var ult_name: String = (ab.get("ult", {}) as Dictionary).get("name", "ULT") as String
		_champ_detail_label.text = "HP: %d  •  Speed: %s  •  Weapon: %s\nS1: %s   •   S2: %s   •   ULT: %s" % [
			int(cd["max_hp"]),
			cd["speed_label"] as String,
			cd["weapon_name"] as String,
			s1_name,
			s2_name,
			ult_name,
		]

	var info: Dictionary = ChampionRegistry.get_matchup_info(selected_champion_id, selected_arena_id)
	if _matchup_panel != null and _matchup_label != null:
		var bcol: Color = info["badge_color"] as Color
		var bgcol: Color = info["bg_color"] as Color
		var box := _style_box(bgcol, bcol, 2, 16)
		box.content_margin_left = 22.0
		box.content_margin_right = 22.0
		box.content_margin_top = 8.0
		box.content_margin_bottom = 8.0
		_matchup_panel.add_theme_stylebox_override("panel", box)
		_matchup_label.text = info["badge_text"] as String
		_matchup_label.add_theme_color_override("font_color", bcol)


func _style_box(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_right = border_w
	sb.border_width_top = border_w
	sb.border_width_bottom = border_w
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	return sb
