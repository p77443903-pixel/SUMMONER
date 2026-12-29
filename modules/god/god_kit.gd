class_name GodKit
extends RefCounted
## GOD combat kit attached to a Fighter: sword chain, dual pistols, guard/parry and animation.
## Other Champions never create one, so their behaviour is untouched.

signal weapon_mode_changed(pistols: bool)
signal reload_started()

var fighter: Fighter
var animator := GodAnimator.new()
var pistols: bool = false
var combo_step: int = -1
var ammo: int = GodBalance.PISTOL_MAGAZINE
var reload_timer: float = 0.0
var guard_timer: float = 0.0

var _combo_timer: float = 0.0
var _shots: int = 0


func _init(owner_fighter: Fighter) -> void:
	fighter = owner_fighter


func reset() -> void:
	combo_step = -1
	_combo_timer = 0.0
	ammo = GodBalance.PISTOL_MAGAZINE
	reload_timer = 0.0
	guard_timer = 0.0
	_shots = 0
	animator.stop()
	set_pistols(false, false)


func set_pistols(value: bool, animate_draw: bool = true) -> void:
	var changed: bool = pistols != value
	pistols = value
	animator.pistols = value
	GodVisualBuilder.set_pistols_drawn(fighter._rig, value)
	if value:
		fighter._attack_type = "ranged_rifle"
		fighter._slash_color = Color(0.36, 0.70, 1.0, 1.0)
		fighter._projectile_speed = GodBalance.PISTOL_SPEED
		fighter._projectile_lifetime = GodBalance.PISTOL_LIFETIME
	else:
		fighter._attack_type = "melee_cleave"
		fighter._slash_color = fighter.champion_data["slash_color"] as Color
		_apply_step(GodBalance.SWORD_STEPS[0])
	if changed:
		combo_step = -1
		reload_timer = 0.0
		if animate_draw:
			animator.play("draw", 0.28)
		weapon_mode_changed.emit(value)


func toggle_weapon() -> void:
	if not fighter.is_attacking:
		set_pistols(not pistols)


## Called by Fighter.trigger_attack before the shared attack logic. False blocks the attack.
func prepare_attack() -> bool:
	if reload_timer > 0.0:
		return false
	guard_timer = 0.0
	if pistols:
		fighter._attack_damage = GodBalance.PISTOL_DAMAGE
		fighter._attack_knockback = 2.5
		fighter._attack_cooldown = GodBalance.PISTOL_COOLDOWN
		fighter._attack_duration = GodBalance.PISTOL_COOLDOWN * 0.92
		aim_assist()
		return true
	var step: Dictionary
	if not fighter.is_on_floor():
		step = GodBalance.AIR_STEP
		combo_step = -1
		fighter.velocity.y = -9.0
	else:
		combo_step = (combo_step + 1) % GodBalance.SWORD_STEPS.size() if _combo_timer > 0.0 else 0
		step = GodBalance.SWORD_STEPS[combo_step]
	_apply_step(step)
	_combo_timer = float(step["duration"]) + GodBalance.COMBO_RESET_SEC
	animator.play(step["pose"] as String, float(step["duration"]))
	return true


## Called after the shared attack logic has started the swing or fired the first bolt.
func attack_performed() -> void:
	if not pistols:
		fighter._combo_toggle = combo_step != 1 # Trail direction follows the swing.
		return
	_shots += 1
	ammo -= 1
	animator.play("shoot", GodBalance.PISTOL_COOLDOWN)
	var muzzles: Array = fighter._rig.get("muzzles", []) as Array
	if _shots % GodBalance.PISTOL_DUAL_EVERY == 0 and ammo > 0 and muzzles.size() == 2:
		ammo -= 1
		fighter._rig["muzzle_node"] = muzzles[0]
		fighter._fire_rifle_projectile()
		fighter._rig["muzzle_node"] = muzzles[1]
	elif muzzles.size() == 2:
		fighter._rig["muzzle_node"] = muzzles[_shots % 2] # Alternating fire.
	if ammo <= 0:
		reload()


func reload() -> void:
	if reload_timer > 0.0 or ammo >= GodBalance.PISTOL_MAGAZINE:
		return
	reload_timer = GodBalance.PISTOL_RELOAD_SEC
	animator.play("reload", GodBalance.PISTOL_RELOAD_SEC)
	reload_started.emit()


func _apply_step(step: Dictionary) -> void:
	var base: float = float(fighter.champion_data["attack_damage"])
	fighter._attack_damage = base * float(step["dmg"])
	fighter._attack_duration = float(step["duration"])
	fighter._attack_cooldown = float(step["duration"]) * 0.92
	fighter._attack_active_start = float(step["start"])
	fighter._attack_active_end = float(step["end"])
	fighter._attack_knockback = float(step["kb"])
	if fighter.attack_hitbox == null:
		return
	fighter.attack_hitbox.knockback_force = float(step["kb"])
	fighter.attack_hitbox.position = Vector3(0.0, 1.05, float(step["z"]))
	var shape := fighter.attack_hitbox.get_node_or_null("AttackShape") as CollisionShape3D
	if shape != null and shape.shape is BoxShape3D:
		(shape.shape as BoxShape3D).size = step["box"] as Vector3


## Turns the Champion toward the nearest hostile inside the aim cone.
func aim_assist() -> Node3D:
	if fighter.visual_root == null or not fighter.is_inside_tree():
		return null
	var forward: Vector3 = fighter._get_visual_forward()
	var best: Node3D = null
	var best_d: float = GodBalance.PISTOL_AIM_RANGE
	for node: Node in fighter.get_tree().get_nodes_in_group("god_hostile"):
		var target := node as Node3D
		var hp: Variant = target.get("health_component")
		if hp == null or (hp as HealthComponent).is_dead or not target.visible:
			continue
		var to: Vector3 = target.global_position - fighter.global_position
		to.y = 0.0
		if to.length() < best_d and rad_to_deg(forward.angle_to(to)) <= GodBalance.PISTOL_AIM_CONE_DEG:
			best_d = to.length()
			best = target
	if best != null:
		var dir: Vector3 = best.global_position - fighter.global_position
		fighter.visual_root.rotation.y = atan2(dir.x, dir.z)
	return best


## Timed parry first; holding the stance afterwards softens hits.
func defend() -> void:
	if pistols:
		set_pistols(false, false)
	fighter.apply_counterstance(GodBalance.PARRY_WINDOW)
	guard_timer = GodBalance.GUARD_DURATION
	animator.play("guard", GodBalance.GUARD_DURATION)


func on_parry() -> void:
	animator.play("parry", 0.4)


func on_hit() -> void:
	if guard_timer <= 0.0 and not fighter.is_attacking:
		animator.play("hit", 0.25)


func damage_scale() -> float:
	return 1.0 - GodBalance.GUARD_DAMAGE_BLOCKED if guard_timer > 0.0 else 1.0


func update(delta: float) -> void:
	_combo_timer = maxf(0.0, _combo_timer - delta)
	guard_timer = maxf(0.0, guard_timer - delta)
	if reload_timer > 0.0:
		reload_timer = maxf(0.0, reload_timer - delta)
		if reload_timer == 0.0:
			ammo = GodBalance.PISTOL_MAGAZINE
	if fighter.is_dashing and animator.current_action() in ["sword_1", "sword_2", "thrust", "finisher", "air", "guard"]:
		animator.stop()
		guard_timer = 0.0
