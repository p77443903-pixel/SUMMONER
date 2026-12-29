class_name CombatFeel
extends Node3D
## Impact "juice" director: hit-stop, directional camera kick, impact particles and sounds,
## dash afterimages, jump/landing dust and the Boss defeat beat.

const HIT_STOP_MS: int = 40
const BOSS_KILL_STOP_MS: int = 140
const HIT_STOP_SCALE: float = 0.05
const COMBO_WINDOW_MS: int = 1400
const HEAVY_DAMAGE: float = 40.0
const HEAVY_PLAYER_DAMAGE: float = 20.0
const GHOST_INTERVAL: float = 0.05

var fighter: Fighter
var camera_rig: ThirdPersonCamera
var audio: AudioManager
var combo_count: int = 0
var hit_stops_triggered: int = 0

var _stop_until_ms: int = 0
var _stopping: bool = false
var _last_hit_ms: int = -100000
var _ghost_timer: float = 0.0


func _init() -> void:
	name = "CombatFeel"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	_end_stop()


func _process(_delta: float) -> void:
	# Real-time clock: the freeze must not stretch itself by the time scale it sets.
	if _stopping and Time.get_ticks_msec() >= _stop_until_ms:
		_end_stop()


func _physics_process(delta: float) -> void:
	if fighter == null or not fighter.is_dashing or get_tree().paused:
		_ghost_timer = 0.0
		return
	_ghost_timer -= delta
	if _ghost_timer <= 0.0:
		_ghost_timer = GHOST_INTERVAL
		var model := fighter.get_node_or_null("VisualRoot/ChampionModel") as Node3D
		if model != null:
			CombatFX.afterimage(self, model, fighter.champion_data.get("accent_color", Color.WHITE) as Color)


func hit_stop(ms: int = HIT_STOP_MS) -> void:
	_stop_until_ms = maxi(_stop_until_ms, Time.get_ticks_msec() + ms)
	hit_stops_triggered += 1
	_stopping = true
	Engine.time_scale = HIT_STOP_SCALE


func is_hit_stopped() -> bool:
	return _stopping


func _end_stop() -> void:
	if _stopping:
		_stopping = false
		_stop_until_ms = 0
		Engine.time_scale = 1.0


func reset() -> void:
	_end_stop()
	combo_count = 0
	_last_hit_ms = -100000
	for child: Node in get_children():
		child.queue_free()


## A strike by the player Champion (weapon, projectile or ability) connected at `pos`.
func enemy_hit(pos: Vector3, damage: float) -> void:
	if fighter == null:
		return
	var now: int = Time.get_ticks_msec()
	var finisher: bool = false
	# Only weapon swings build the combo; ability ticks must not freeze the game.
	if fighter.is_attacking and fighter._attack_type != "ranged_rifle":
		if now - _last_hit_ms > COMBO_WINDOW_MS:
			combo_count = 0
		if combo_count == 0 or now - _last_hit_ms > 120: # One swing through a crowd counts once.
			combo_count += 1
			finisher = combo_count % 3 == 0
			_last_hit_ms = now
	var heavy: bool = damage >= HEAVY_DAMAGE or finisher

	var dir: Vector3 = pos - fighter.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.001 else Vector3.FORWARD
	var contact: Vector3 = pos - dir * 0.45
	var color: Color = fighter.champion_data.get("slash_color", Color(1.0, 0.85, 0.3)) as Color
	CombatFX.sparks(self, contact, dir, color, 24 if heavy else 14)

	var scythe: bool = fighter.champion_id == "vesper"
	if scythe:
		CombatFX.souls(self, contact, dir, 16 if heavy else 8)
	if audio != null:
		var sound: StringName = &"impact_scythe" if scythe else (&"hit_impact" if fighter._attack_type == "ranged_rifle" else &"impact_sword")
		audio.play_sfx(sound, 0.0 if heavy else -3.0, randf_range(0.82, 0.90) if heavy else randf_range(0.96, 1.08))
	if camera_rig != null:
		camera_rig.kick(dir, 0.22 if heavy else 0.10)
	if heavy:
		hit_stop()


func player_hit(damage: float, source_position: Vector3) -> void:
	if fighter == null:
		return
	combo_count = 0
	var dir: Vector3 = fighter.global_position - source_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.001 else Vector3.BACK
	CombatFX.sparks(self, fighter.global_position + Vector3(0.0, 1.1, 0.0), dir, Color(1.0, 0.3, 0.3), 12)
	if camera_rig != null:
		camera_rig.kick(dir, 0.30)
	if damage >= HEAVY_PLAYER_DAMAGE:
		hit_stop()


func boss_down(boss: SentinelEnemy) -> void:
	hit_stop(BOSS_KILL_STOP_MS)
	var pos: Vector3 = boss.global_position
	var color: Color = fighter.champion_data.get("slash_color", Color(1.0, 0.85, 0.3)) as Color
	CombatFX.ground_fx(self, pos, 9.0, color, 0.9)
	for i: int in range(6):
		var dir := Vector3(cos(TAU * float(i) / 6.0), 0.4, sin(TAU * float(i) / 6.0))
		CombatFX.sparks(self, pos + Vector3(0.0, 1.6, 0.0), dir, color, 14)
	CombatFX.souls(self, pos + Vector3(0.0, 1.5, 0.0), Vector3.UP, 30)
	if camera_rig != null:
		camera_rig.trigger_shake(0.4, 0.55)
	if audio != null:
		audio.play_sfx(&"boss_death", 1.0)


func jumped() -> void:
	if fighter != null:
		CombatFX.dust(self, fighter.global_position + Vector3(0.0, 0.12, 0.0), 0.8)


func landed(impact_speed: float) -> void:
	if fighter != null:
		CombatFX.dust(self, fighter.global_position + Vector3(0.0, 0.12, 0.0), clampf(impact_speed / 9.0, 0.8, 1.8))
