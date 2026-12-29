extends Node3D
## Root coordinator for "SUMMONER: Worlds Collide" (Sprint 1: 5 Champions x 5 Arenas).

@onready var arena_manager: ArenaManager = $ArenaManager
@onready var fighter: PlayerFighter = $PlayerFighter
@onready var camera_rig: ThirdPersonCamera = $ThirdPersonCamera
@onready var lobby: SummonGateLobby = $SummonGateLobby
@onready var hud: BattleHUD = $BattleHUD
@onready var audio: AudioManager = $AudioManager
@onready var vfx: VFXManager = $VFXManager
@onready var ritual: SummoningRitual = $SummoningRitual

var in_match: bool = false
var ritual_active: bool = false
var current_champion_id: String = "aurelius"
var current_arena_id: String = "heaven_kingdom"
var current_matchup: Dictionary = {}
var ability_executor: AbilityExecutor
var playzone: PlayzoneManager
var gfx_settings: GraphicsSettings
var inventory: InventorySystem
var combat_feel: CombatFeel
var covenant: DivineCovenant

var _lobby_orbit_angle: float = 0.0
var _dust_timer: float = 0.0
var _step_timer: float = 0.0
var _low_hp_timer: float = 0.0
# MODULE 01 PASS 1 — placeholder cooldowns for the clean combat-arc Ward/Parry + Support Pulse.
var _ward_cd: float = 0.0
var _divine_pulse_cd: float = 0.0


func _ready() -> void:
	ability_executor = AbilityExecutor.new()
	ability_executor.name = "AbilityExecutor"
	add_child(ability_executor)
	ability_executor.arena_manager = arena_manager
	ability_executor.camera_rig = camera_rig
	ability_executor.vfx = vfx
	ability_executor.audio = audio
	ability_executor.bind_fighter(fighter)

	playzone = PlayzoneManager.new()
	playzone.name = "PlayzoneManager"
	add_child(playzone)

	gfx_settings = GraphicsSettings.new()
	gfx_settings.name = "GraphicsSettings"
	add_child(gfx_settings)

	inventory = InventorySystem.new()
	inventory.name = "InventorySystem"
	add_child(inventory)

	_load_persisted_settings()
	_apply_current_gfx()

	combat_feel = CombatFeel.new()
	combat_feel.fighter = fighter
	combat_feel.camera_rig = camera_rig
	combat_feel.audio = audio
	add_child(combat_feel)

	covenant = DivineCovenant.new()
	covenant.name = "DivineCovenant"
	add_child(covenant)
	covenant.squad_changed.connect(func(alive: int, names: Array) -> void: hud.update_covenant_squad(alive, 4, names))
	covenant.energy_changed.connect(func(cur: float, mx: float) -> void: hud.update_divine_energy(cur, mx))
	covenant.message.connect(func(text: String, col: Color) -> void: hud.show_toast(text, col, 1.6))

	_wire_signals()
	_apply_preview(current_champion_id, current_arena_id)
	_enter_lobby_mode()


func _load_persisted_settings() -> void:
	## Settings Persistence: restore GFX preset, audio mute/volumes, and Reduced Motion from
	## `user://summoner_save.cfg` (via the SaveManager autoload) before anything else applies
	## its own hardcoded defaults. A first-ever launch (no save file yet) is a no-op here --
	## every getter below already returns today's existing default when nothing was saved.
	if gfx_settings != null:
		gfx_settings.current_preset = gfx_settings.preset_from_name(SaveManager.get_graphics_preset())
	if audio != null:
		audio.is_muted = SaveManager.get_audio_muted()
		audio.set_volumes(
			SaveManager.get_audio_master_volume(),
			SaveManager.get_audio_sfx_volume(),
			SaveManager.get_audio_ambient_volume(),
		)
	if camera_rig != null:
		camera_rig.reduced_motion = SaveManager.get_reduced_motion()


func _process(delta: float) -> void:
	if not in_match and not ritual_active and camera_rig != null:
		_lobby_orbit_angle += delta * 0.22
		camera_rig.yaw = _lobby_orbit_angle
		camera_rig.pitch = deg_to_rad(-16.0)
		camera_rig._apply_rotation()


func _physics_process(delta: float) -> void:
	_ward_cd = maxf(0.0, _ward_cd - delta)
	_divine_pulse_cd = maxf(0.0, _divine_pulse_cd - delta)
	if not in_match or ritual_active or fighter == null:
		return

	if camera_rig != null:
		fighter.camera_yaw = camera_rig.yaw

	if fighter.is_dashing and vfx != null:
		_dust_timer += delta
		if _dust_timer >= 0.06:
			_dust_timer = 0.0
			vfx.spawn_dust_puff(fighter.global_position + Vector3(0.0, 0.25, 0.0))
	else:
		_dust_timer = 0.06

	if fighter.is_running and fighter.is_on_floor():
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = 0.34 if not fighter.is_dashing else 0.18
			if audio != null:
				audio.play_sfx(&"footstep", -11.0, randf_range(0.90, 1.12))
			if vfx != null:
				vfx.spawn_dust_puff(fighter.global_position + Vector3(0.0, 0.08, 0.0))

	if _low_hp_timer > 0.0:
		_low_hp_timer = maxf(0.0, _low_hp_timer - delta)
	elif fighter.health_component != null and not fighter.health_component.is_dead:
		var ratio: float = fighter.health_component.current_health / maxf(1.0, fighter.health_component.max_health)
		if ratio <= 0.30 and audio != null:
			_low_hp_timer = 4.5
			audio.play_sfx(&"low_hp", -6.0)

	if hud != null and arena_manager != null:
		var alive: int = arena_manager.get_living_mob_count()
		var total: int = arena_manager.active_mobs.size()
		hud.update_mobs_remaining(alive, total)

		var nearest: SentinelEnemy = arena_manager.get_nearest_living_mob(fighter.global_position)
		if nearest != null:
			hud.set_enemy_panel_visible(true)
			var cur: float = nearest.health_component.current_health if nearest.health_component != null else 0.0
			var mx: float = nearest.health_component.max_health if nearest.health_component != null else 120.0
			hud.update_enemy_hud(nearest.mob_display_name, cur, mx, nearest.get_state_name(), nearest.is_boss)
		else:
			hud.set_enemy_panel_visible(false)

		var near_chest: ArenaLootChest = arena_manager.get_nearest_unopened_chest(fighter.global_position, 6.8)
		hud.set_interact_prompt(near_chest.get_prompt_text() if near_chest != null else "")

		var p_yaw: float = fighter.visual_root.rotation.y if fighter.visual_root != null else 0.0
		var z_cur: float = playzone.current_radius if playzone != null else 190.0
		var z_tgt: float = playzone.target_radius if playzone != null else 140.0
		hud.update_maps(
			fighter.global_position,
			p_yaw,
			z_cur,
			z_tgt,
			arena_manager.current_arena_data,
			arena_manager.get_chests(),
			arena_manager.get_detected_enemies(fighter.global_position, 68.0)
		)


func _unhandled_input(event: InputEvent) -> void:
	if not in_match or ritual_active:
		return
	if event.is_action_pressed(&"reset_arena"):
		reset_match()
	elif event.is_action_pressed(&"toggle_map") and hud != null:
		hud.toggle_tactical_map()
		if audio != null:
			audio.play_sfx(&"ui_click", -7.0)
	elif event.is_action_pressed(&"interact"):
		_try_interact_nearest_chest()


func _try_interact_nearest_chest() -> void:
	if arena_manager == null or fighter == null:
		return
	var chest: ArenaLootChest = arena_manager.get_nearest_unopened_chest(fighter.global_position, 7.2)
	if chest != null:
		chest.open_chest(fighter)


func enter_arena(champion_id: String, arena_id: String, play_intro: bool = false) -> void:
	current_champion_id = champion_id
	current_arena_id = arena_id
	current_matchup = ChampionRegistry.get_matchup_info(champion_id, arena_id)
	combat_feel.reset()
	in_match = true

	var champ_data: Dictionary = ChampionRegistry.get_champion(champion_id)
	var dmg_mult: float = float(current_matchup["damage_multiplier"])
	fighter.bonus_weapon_damage = 0.0
	fighter.configure_champion(champion_id, dmg_mult)
	arena_manager.load_arena(arena_id, fighter, true)
	_wire_mob_feedback()

	fighter.reset_fighter(arena_manager.get_player_spawn())
	if fighter.visual_root != null:
		fighter.visual_root.rotation.y = _arena_spawn_yaw() # Legacy arenas: PI (face -Z toward realm mobs)
	if inventory != null:
		inventory.reset_for_champion(champ_data)
	if ability_executor != null:
		ability_executor.configure_for_champion(champion_id)
	_start_playzone_if_enabled()
	if camera_rig != null:
		camera_rig.target = fighter
		camera_rig.reset_camera()
		_face_camera_to_spawn()
	_apply_current_gfx()

	lobby.hide_lobby()
	hud.reset_controls()
	hud.configure_champion_hud(champ_data, current_matchup)
	hud.update_divine_energy(100.0, 100.0)
	hud.update_covenant_squad(4, 4, ["CAPTAIN", "ALLY II", "ALLY III", "ALLY IV"])
	if inventory != null:
		hud.update_inventory_hud(inventory.get_summary())
	_start_god_module()
	if fighter.health_component != null:
		hud.update_player_hp(fighter.health_component.current_health, fighter.health_component.max_health)
	hud.update_mobs_remaining(arena_manager.get_living_mob_count(), arena_manager.active_mobs.size())
	if audio != null:
		hud.set_audio_label(audio.get_button_label())
		audio.play_ambience(arena_id)
	if gfx_settings != null:
		hud.set_graphics_label(gfx_settings.get_preset_label())
	if camera_rig != null:
		# Settings Persistence: keep the HUD's MTN label in sync with the restored toggle the
		# first time the HUD becomes visible, not just after the player taps it in-match.
		hud.set_motion_label(camera_rig.reduced_motion)

	if play_intro and ritual != null:
		# Summoning Ritual plays on top of the already-fully-initialized match: HUD stays
		# hidden/input stays locked until the 3.5s cinematic finishes or SKIP is pressed.
		# Realm mob AI is paused too so nothing can ambush the Champion mid-materialization.
		hud.visible = false
		ritual_active = true
		if arena_manager != null:
			arena_manager.set_mobs_frozen(true)
		var accent: Color = champ_data.get("accent_color", Color(0.42, 0.82, 1.0)) as Color
		ritual.play(fighter, camera_rig, arena_manager.get_arena_geometry(), accent)
		if audio != null:
			audio.play_sfx(&"summon_rumble", 0.0)
	else:
		hud.visible = true
		if audio != null:
			audio.play_sfx(&"boss_roar", -2.0)


func _on_ritual_finished() -> void:
	ritual_active = false
	hud.visible = true
	if arena_manager != null:
		arena_manager.set_mobs_frozen(false)
	if audio != null:
		audio.play_sfx(&"boss_roar", -2.0)


func reset_match() -> void:
	if not in_match:
		return
	combat_feel.reset()
	var champ_data: Dictionary = ChampionRegistry.get_champion(current_champion_id)
	var dmg_mult: float = float(current_matchup["damage_multiplier"])
	if ability_executor != null:
		ability_executor.clear_all()
	fighter.bonus_weapon_damage = 0.0
	fighter.configure_champion(current_champion_id, dmg_mult)
	fighter.reset_fighter(arena_manager.get_player_spawn())
	if fighter.visual_root != null:
		fighter.visual_root.rotation.y = _arena_spawn_yaw()
	if inventory != null:
		inventory.reset_for_champion(champ_data)
	arena_manager.reset_mobs(fighter)
	arena_manager.reset_rivals(fighter)
	_start_playzone_if_enabled()
	if camera_rig != null:
		camera_rig.reset_camera()
		_face_camera_to_spawn()
	hud.reset_controls()
	if inventory != null:
		hud.update_inventory_hud(inventory.get_summary())
	_start_god_module()
	if fighter.health_component != null:
		hud.update_player_hp(fighter.health_component.current_health, fighter.health_component.max_health)


func return_to_lobby() -> void:
	covenant.stop()
	combat_feel.reset()
	if ritual_active and ritual != null:
		ritual.skip()
		ritual_active = false
	if ability_executor != null:
		ability_executor.clear_all()
	if playzone != null:
		playzone.stop_zone()
	if audio != null:
		audio.stop_ambience()
	_enter_lobby_mode()
	_apply_preview(current_champion_id, current_arena_id)


func _apply_current_gfx() -> void:
	if gfx_settings == null:
		return
	var env: Environment = arena_manager.world_environment.environment if arena_manager != null and arena_manager.world_environment != null else null
	var sun: DirectionalLight3D = arena_manager.sun_light if arena_manager != null else null
	var cam3d: Camera3D = camera_rig.camera if camera_rig != null else null
	gfx_settings.apply_preset(gfx_settings.current_preset, sun, env, cam3d, get_viewport())
	if hud != null:
		hud.set_graphics_label(gfx_settings.get_preset_label())


func _enter_lobby_mode() -> void:
	in_match = false
	ritual_active = false
	if ritual != null:
		ritual.visible = false
	hud.visible = false
	hud.hide_modal()
	lobby.show_lobby()
	_lobby_orbit_angle = 0.25


func _arena_spawn_yaw() -> float:
	## Legacy arenas default to PI (face -Z toward realm mobs); Gold Arena supplies its own yaw.
	if arena_manager == null:
		return PI
	return float(arena_manager.current_arena_data.get("spawn_yaw", PI))


func _face_camera_to_spawn() -> void:
	## Puts the camera behind the Champion (no change for legacy arenas, whose yaw is PI).
	camera_rig.yaw = wrapf(_arena_spawn_yaw() - PI, -PI, PI)
	camera_rig.snap_to_target()


func _start_playzone_if_enabled() -> void:
	## Legacy arenas run the shrinking battle-royale Playzone; Gold Arena opts out (PvE campaign).
	if playzone == null:
		return
	if arena_manager == null or not bool(arena_manager.current_arena_data.get("playzone_enabled", true)):
		playzone.stop_zone()
		return
	var arena_r: float = float(arena_manager.current_arena_data.get("radius", 200.0))
	playzone.start_zone(fighter, maxf(24.0, arena_r - 10.0))


func _apply_preview(champion_id: String, arena_id: String) -> void:
	current_champion_id = champion_id
	current_arena_id = arena_id
	current_matchup = ChampionRegistry.get_matchup_info(champion_id, arena_id)
	fighter.configure_champion(champion_id, float(current_matchup["damage_multiplier"]))
	arena_manager.load_arena(arena_id, fighter, false)
	fighter.reset_fighter(arena_manager.get_player_spawn())
	if fighter.visual_root != null:
		fighter.visual_root.rotation.y = _arena_spawn_yaw()
	if camera_rig != null:
		camera_rig.target = fighter
		camera_rig.snap_to_target()


func _wire_mob_feedback() -> void:
	for mob: SentinelEnemy in arena_manager.active_mobs:
		if not is_instance_valid(mob):
			continue
		mob.telegraph_started.connect(
			func() -> void:
				if audio != null:
					if mob.is_boss:
						audio.play_sfx(&"boss_windup", -1.0)
					else:
						audio.play_sfx(&"enemy_telegraph", -5.5)
		)
		mob.damaged_at.connect(
			func(pos: Vector3, dmg: float) -> void:
				if vfx != null:
					vfx.spawn_damage_number(pos, dmg, false)
		)
		if mob.is_boss:
			mob.defeated.connect(func() -> void: combat_feel.boss_down(mob))
	for rival: RivalChampion in arena_manager.active_rivals:
		if not is_instance_valid(rival):
			continue
		rival.attack_started.connect(
			func(atk_type: String) -> void:
				if audio != null:
					audio.play_sfx(&"sword_swing", -8.0, 1.55 if atk_type == "ranged_rifle" else randf_range(0.82, 0.96))
		)
		rival.damaged_at.connect(
			func(pos: Vector3, dmg: float) -> void:
				if vfx != null:
					vfx.spawn_hit_sparks(pos, Color(1.0, 0.62, 0.24))
					vfx.spawn_damage_number(pos, dmg, false)
				if audio != null:
					audio.play_sfx(&"hit_impact", -3.0, randf_range(1.02, 1.18))
		)


func _wire_signals() -> void:
	lobby.selection_changed.connect(
		func(cid: String, aid: String) -> void:
			if not in_match:
				_apply_preview(cid, aid)
	)
	lobby.enter_arena_requested.connect(func(cid: String, aid: String) -> void: enter_arena(cid, aid, true))
	ritual.ritual_finished.connect(_on_ritual_finished)

	arena_manager.all_mobs_defeated.connect(
		func() -> void:
			if not in_match:
				return
			if audio != null:
				audio.play_sfx(&"seal_collect", -2.0)
			if vfx != null:
				vfx.spawn_seal_burst(fighter.global_position + Vector3(0.0, 1.2, 0.0))
			if fighter.kit != null:
				fighter.kit.set_pistols(false, false)
				fighter.kit.animator.play("victory", 3.0)
			var is_native: bool = bool(current_matchup.get("is_native", false))
			var aname: String = arena_manager.current_arena_data.get("name", "Arena") as String
			hud.show_victory(is_native, aname)
	)

	fighter.health_component.health_changed.connect(
		func(cur: float, mx: float) -> void:
			hud.update_player_hp(cur, mx)
	)
	fighter.dash_cooldown_updated.connect(
		func(rem: float, tot: float) -> void:
			hud.update_dash_cooldown(rem, tot)
	)
	fighter.jumped.connect(
		func() -> void:
			if audio != null:
				audio.play_sfx(&"jump", -6.0)
			combat_feel.jumped()
	)
	fighter.landed.connect(
		func(impact_speed: float) -> void:
			if audio != null:
				audio.play_sfx(&"footstep", -6.0, clampf(0.76 - impact_speed * 0.008, 0.58, 0.85))
			combat_feel.landed(impact_speed)
			if camera_rig != null and impact_speed > 9.0:
				camera_rig.trigger_shake(clampf(impact_speed * 0.007, 0.05, 0.14), 0.12)
	)
	fighter.hit_landed_on.connect(
		func(pos: Vector3, dmg: float) -> void:
			combat_feel.enemy_hit(pos, dmg)
			if covenant.active:
				covenant.on_captain_hit_landed()
			_on_god_weapon_changed(false)
	)
	fighter.dashed.connect(
		func() -> void:
			if audio != null:
				audio.play_sfx(&"sword_swing", -5.0, 1.32)
			if vfx != null:
				vfx.spawn_seal_burst(fighter.global_position + Vector3(0.0, 0.9, 0.0))
	)
	fighter.attack_started.connect(
		func(atk_type: String) -> void:
			if audio != null:
				match fighter.champion_id:
					"aurelius":
						if atk_type == "ranged_rifle":
							audio.play_sfx(&"sapphire_shot", -5.0, randf_range(0.95, 1.08))
						else:
							audio.play_sfx(&"swing_sword", -4.0, randf_range(0.92, 1.04))
					"vesper":
						audio.play_sfx(&"swing_scythe", -4.0, randf_range(0.94, 1.06))
					_:
						audio.play_sfx(&"sword_swing", -4.0, 1.55 if atk_type == "ranged_rifle" else randf_range(0.95, 1.12))
	)
	fighter.damaged_at.connect(
		func(pos: Vector3, dmg: float) -> void:
			if vfx != null:
				vfx.spawn_damage_number(pos, dmg, true)
			if hud != null:
				hud.trigger_hit_flash(clampf(dmg / 40.0, 0.32, 0.72))
			if camera_rig != null:
				camera_rig.trigger_shake(0.10, 0.14)
			if audio != null:
				audio.play_sfx(&"hit_impact", -2.5, 0.82)
	)
	fighter.hurtbox.hit_received.connect(
		func(dmg: float, _knockback: Vector3, source: Vector3) -> void:
			combat_feel.player_hit(dmg, source)
			if covenant.active:
				covenant.captain_engaged()
	)
	fighter.defeated.connect(
		func() -> void:
			if in_match:
				hud.show_defeat()
	)

	fighter.damage_blocked.connect(
		func(reason: String, pos: Vector3) -> void:
			if vfx != null:
				var col: Color = Color(0.28, 1.0, 0.64) if reason == "PARRY" else (Color(1.0, 0.86, 0.30) if reason == "BLOCK" else Color(0.62, 0.90, 1.0))
				vfx.spawn_status_popup(pos, reason, col)
			if audio != null and reason == "BLOCK":
				audio.play_sfx(&"ability_parry", -4.0, 0.92)
	)
	fighter.ability_requested.connect(
		func(slot: String) -> void:
			_god_ability_pose(slot)
			if in_match and ability_executor != null:
				ability_executor.trigger_ability(slot)
	)
	if ability_executor != null:
		ability_executor.cooldown_updated.connect(
			func(slot: String, rem: float, tot: float) -> void:
				hud.update_ability_cooldown(slot, rem, tot)
		)

	if playzone != null:
		playzone.zone_updated.connect(
			func(_cur: float, _tgt: float, _ph: int, _shr: bool, _gr: float) -> void:
				if in_match and hud != null and fighter != null:
					hud.update_playzone_text(playzone.get_status_text(), playzone.is_position_outside(fighter.global_position))
		)
		playzone.zone_damage_tick.connect(
			func(dmg: float) -> void:
				if vfx != null and fighter != null:
					vfx.spawn_damage_number(fighter.global_position, dmg, true)
		)
		playzone.zone_event_banner.connect(
			func(text: String, col: Color) -> void:
				if in_match and hud != null:
					hud.show_event_banner(text, col)
				if audio != null:
					audio.play_sfx(&"zone_warning", -4.5)
		)

	if inventory != null:
		inventory.inventory_changed.connect(
			func(summary: Dictionary) -> void:
				if fighter != null:
					fighter.bonus_weapon_damage = inventory.get_damage_bonus()
				if hud != null:
					hud.update_inventory_hud(summary)
		)
		inventory.item_picked_up.connect(
			func(text: String, col: Color) -> void:
				if hud != null:
					hud.show_toast(text, col)
		)

	arena_manager.chest_opened.connect(
		func(chest: ArenaLootChest, loot: Dictionary, _by: Node3D) -> void:
			if inventory != null:
				inventory.add_loot(loot)
			if audio != null:
				audio.play_sfx(&"weapon_pickup", -3.0)
				audio.play_sfx(&"chest_open", -4.0)
			if vfx != null and is_instance_valid(chest):
				vfx.spawn_seal_burst(chest.global_position + Vector3(0.0, 1.0, 0.0))
	)
	arena_manager.trap_triggered.connect(
		func(_kind: String, pos: Vector3) -> void:
			if audio != null:
				audio.play_sfx(&"trap_trigger", -2.5)
			if vfx != null:
				vfx.spawn_hit_sparks(pos + Vector3(0.0, 0.8, 0.0), Color(1.0, 0.42, 0.16))
	)
	arena_manager.boss_defeated.connect(
		func(pos: Vector3) -> void:
			if hud != null:
				hud.show_event_banner("BOSS DEFEATED  •  MYTHIC CHEST DROPPED!", Color(1.0, 0.84, 0.24), 4.0)
			if audio != null:
				audio.play_sfx(&"chest_open", -1.5)
			if vfx != null:
				vfx.spawn_seal_burst(pos + Vector3(0.0, 1.4, 0.0))
	)
	arena_manager.rival_defeated.connect(
		func(rival_name: String, remaining: int, pos: Vector3) -> void:
			if hud != null:
				hud.show_toast("%s ELIMINATED  •  RIVALS LEFT: %d" % [rival_name.to_upper(), remaining], Color(1.0, 0.62, 0.24), 3.4)
			if audio != null:
				audio.play_sfx(&"seal_collect", -3.0, 1.12)
			if vfx != null:
				vfx.spawn_seal_burst(pos + Vector3(0.0, 1.2, 0.0))
	)

	hud.move_input_changed.connect(func(v: Vector2) -> void: fighter.set_virtual_move(v))
	hud.attack_requested.connect(func() -> void: if in_match: fighter.trigger_attack())
	hud.dash_requested.connect(func() -> void: if in_match: fighter.trigger_dash())
	hud.jump_requested.connect(func() -> void: if in_match: fighter.trigger_jump())
	hud.ability_requested.connect(
		func(slot: String) -> void:
			if in_match and ability_executor != null:
				_god_ability_pose(slot)
				ability_executor.trigger_ability(slot)
	)
	hud.interact_requested.connect(_try_interact_nearest_chest)
	hud.swap_weapon_requested.connect(
		func() -> void:
			if in_match and fighter.kit != null:
				fighter.kit.toggle_weapon()
				if audio != null:
					audio.play_sfx(&"ui_click", -5.0)
				return
			if in_match and inventory != null:
				var w: Dictionary = inventory.cycle_weapon()
				if not w.is_empty() and hud != null:
					hud.show_toast("EQUIPPED: %s" % (w["name"] as String), WeaponRegistry.get_rarity_color(int(w.get("rarity", 0))), 1.8)
				if audio != null:
					audio.play_sfx(&"ui_click", -5.0)
	)
	hud.medkit_requested.connect(
		func() -> void:
			if in_match and inventory != null and inventory.use_medkit(fighter):
				if audio != null:
					audio.play_sfx(&"pickup_orb", -3.0)
				if vfx != null:
					vfx.spawn_seal_burst(fighter.global_position + Vector3(0.0, 1.0, 0.0))
	)
	hud.grenade_requested.connect(
		func() -> void:
			if in_match and inventory != null and inventory.use_grenade(ability_executor):
				if audio != null:
					audio.play_sfx(&"ability_explosion", -4.0)
	)
	# MODULE 01 PASS 1 — clean HUD controls mapped to existing systems (Covenant hooks land in Pass 2).
	hud.defence_requested.connect(_on_defence_requested)
	hud.support_requested.connect(_on_support_requested)
	hud.share_hp_requested.connect(func() -> void: _on_covenant_quick_share("hp"))
	hud.share_xp_requested.connect(func() -> void: _on_covenant_quick_share("xp"))
	hud.send_resources_requested.connect(func() -> void: _on_covenant_quick_share("resources"))
	hud.reset_requested.connect(reset_match)
	hud.lobby_requested.connect(return_to_lobby)
	hud.audio_toggle_requested.connect(
		func() -> void:
			if audio != null:
				audio.toggle_mute()
				hud.set_audio_label(audio.get_button_label())
				# Settings Persistence: save mute state immediately so it survives app restart.
				SaveManager.save_audio(audio.is_muted, audio.master_volume, audio.sfx_volume, audio.ambient_volume)
	)
	hud.graphics_toggle_requested.connect(
		func() -> void:
			if gfx_settings != null:
				var env: Environment = arena_manager.world_environment.environment if arena_manager != null and arena_manager.world_environment != null else null
				var sun: DirectionalLight3D = arena_manager.sun_light if arena_manager != null else null
				var cam3d: Camera3D = camera_rig.camera if camera_rig != null else null
				gfx_settings.cycle_preset(sun, env, cam3d, get_viewport())
				hud.set_graphics_label(gfx_settings.get_preset_label())
				# Settings Persistence: save the new GFX preset immediately.
				SaveManager.save_graphics_preset(gfx_settings.preset_to_name(gfx_settings.current_preset))
				if audio != null:
					audio.play_sfx(&"ui_click", -6.0)
	)
	hud.motion_toggle_requested.connect(
		func() -> void:
			if camera_rig != null:
				camera_rig.reduced_motion = not camera_rig.reduced_motion
				hud.set_motion_label(camera_rig.reduced_motion)
				# Settings Persistence: save the Reduced Motion toggle immediately.
				SaveManager.save_reduced_motion(camera_rig.reduced_motion)
				if audio != null:
					audio.play_sfx(&"ui_click", -6.0)
	)


func _on_defence_requested() -> void:
	## MODULE 01 PASS 1 — Defence Ward / Parry maps onto the existing Fighter parry stance.
	if not in_match or fighter == null or _ward_cd > 0.0:
		return
	if fighter.kit != null:
		_ward_cd = GodBalance.DEFENCE_COOLDOWN
		fighter.kit.defend()
		if audio != null:
			audio.play_sfx(&"ability_parry", -8.0)
		return
	_ward_cd = 0.9
	fighter.apply_counterstance(0.65)
	if vfx != null:
		vfx.spawn_seal_burst(fighter.global_position + Vector3(0.0, 1.0, 0.0))
	if audio != null:
		audio.play_sfx(&"ui_click", -8.0)


func _on_support_requested() -> void:
	## MODULE 01 PASS 1 — Support / Divine Pulse placeholder heal+shield (full Covenant pulse in Pass 2).
	if not in_match or fighter == null or _divine_pulse_cd > 0.0:
		return
	if covenant.active:
		if covenant.pulse():
			_divine_pulse_cd = 2.0
			fighter.kit.animator.play("support", 0.8)
			if audio != null:
				audio.play_sfx(&"ability_pulse", -4.0, 1.2)
		return
	_divine_pulse_cd = 6.0
	fighter.apply_shield(2.0)
	if fighter.health_component != null and not fighter.health_component.is_dead:
		fighter.health_component.heal(fighter.health_component.max_health * 0.10)
		if hud != null:
			hud.update_player_hp(fighter.health_component.current_health, fighter.health_component.max_health)
	if vfx != null:
		vfx.spawn_heal_burst(fighter.global_position + Vector3(0.0, 1.0, 0.0))
	if hud != null:
		hud.show_toast("DIVINE PULSE  •  ALLIES RESTORED", Color(0.55, 0.80, 1.0), 1.5)
	if audio != null:
		audio.play_sfx(&"ability_pulse", -4.0, 1.2)


func _on_covenant_quick_share(kind: String) -> void:
	## MODULE 01 PASS 1 — One-thumb Covenant Quick-Share (HP / XP / Resources) UI + intent hook.
	if hud == null:
		return
	if covenant.active:
		var sent: bool = false
		match kind:
			"hp":
				sent = covenant.share_hp()
			"xp":
				sent = covenant.share_xp()
			"resources":
				sent = covenant.send_resources()
		if sent:
			fighter.kit.animator.play("support", 0.7)
		return
	var title: String = kind.to_upper()
	var col: Color = Color(0.98, 0.82, 0.45)
	if kind == "xp":
		col = Color(0.42, 0.68, 1.0)
	elif kind == "resources":
		col = Color(0.55, 0.94, 0.80)
	hud.show_toast("COVENANT QUICK-SHARE: %s  •  LINKS IN PASS 2" % title, col, 1.5)
	if audio != null:
		audio.play_sfx(&"ui_click", -7.0)


## MODULE 01 PASS 2: Covenant squad and GOD weapon HUD for the GOD Champion only.
func _start_god_module() -> void:
	covenant.stop()
	_spawn_gold_training()
	_tag_hostiles()
	if fighter.kit == null:
		hud.update_covenant_squad(4, 4, ["CAPTAIN", "ALLY II", "ALLY III", "ALLY IV"]) # Pass 1 placeholder rail
		return
	hud.set_weapon_mode(false, fighter.kit.ammo, false)
	if not fighter.kit.weapon_mode_changed.is_connected(_on_god_weapon_changed):
		fighter.kit.weapon_mode_changed.connect(_on_god_weapon_changed)
		fighter.kit.reload_started.connect(func() -> void: _on_god_weapon_changed(true))
	if current_arena_id in GodBalance.COVENANT_ARENAS:
		covenant.start(fighter)
	else:
		hud.update_covenant_squad(4, 4, ["CAPTAIN", "ALLY II", "ALLY III", "ALLY IV"]) # Pass 1 placeholder rail


func _spawn_gold_training() -> void:
	if not GoldArenaConfig.is_gold_arena(current_arena_id):
		return
	var base: Vector3 = arena_manager.get_player_spawn()
	var forward := Vector3(0.0, 0.0, 1.0).rotated(Vector3.UP, _arena_spawn_yaw())
	var side := forward.rotated(Vector3.UP, PI * 0.5)
	var spots: Array[Vector3] = []
	for offset: float in [-3.5, 0.0, 3.5]:
		spots.append(base + forward * (9.0 + absf(offset) * 0.3) + side * offset)
	arena_manager.spawn_training_targets(fighter, spots)
	for mob: SentinelEnemy in arena_manager.training_targets:
		mob.damaged_at.connect(
			func(pos: Vector3, dmg: float) -> void:
				if vfx != null:
					vfx.spawn_damage_number(pos, dmg, false)
		)


func _tag_hostiles() -> void:
	for mob: SentinelEnemy in arena_manager.active_mobs + arena_manager.training_targets:
		if is_instance_valid(mob):
			mob.add_to_group("god_hostile")
			if not mob.defeated.is_connected(covenant.on_kill):
				mob.defeated.connect(covenant.on_kill.bind(mob.is_boss))
	for rival: RivalChampion in arena_manager.active_rivals:
		if is_instance_valid(rival):
			rival.add_to_group("god_hostile")


func _on_god_weapon_changed(_pistols: bool) -> void:
	if fighter.kit != null:
		hud.set_weapon_mode(fighter.kit.pistols, fighter.kit.ammo, fighter.kit.reload_timer > 0.0)


func _god_ability_pose(slot: String) -> void:
	if not in_match or fighter.kit == null or ability_executor.get_cooldown_remaining(slot) > 0.0:
		return
	fighter.kit.set_pistols(false, false)
	fighter.kit.animator.play("guard" if slot == "s2" else "skyward", 0.9)
	if slot == "s2" and covenant.active:
		covenant.shield_allies(3.0)
