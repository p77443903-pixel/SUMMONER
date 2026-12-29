class_name DivineCovenant
extends Node3D
## The GOD Captain's four-member Covenant: local AI allies, tethers and resource sharing.
## This is a single-device simulation. State changes go through the share_* / pulse methods so a
## network layer can drive them later; nothing here claims to be multiplayer.

signal squad_changed(alive: int, names: Array)
signal energy_changed(current: float, maximum: float)
signal message(text: String, color: Color)

const ALLY_SCENE: PackedScene = preload("res://modules/god/covenant_ally.tscn")
const GOLD := Color(1.0, 0.80, 0.30)
const SAPPHIRE := Color(0.36, 0.70, 1.0)
# Captain-local slots (+Z = the way the Captain spawns facing): flanking, so none blocks the camera.
const SLOTS: Array[Vector3] = [Vector3(-3.0, 0.0, 1.0), Vector3(3.0, 0.0, 1.0), Vector3(-4.6, 0.0, 3.2)]

var captain: Fighter
var allies: Array[CovenantAlly] = []
var active: bool = false
var energy: float = GodBalance.ENERGY_MAX
var xp_pool: int = 0
var ally_xp: int = 0

var _tethers: Array[MeshInstance3D] = []
var _rings: Array[MeshInstance3D] = []
var _share_cd: float = 0.0
var _resource_cd: float = 0.0
var _assist_timer: float = 0.0
var _hud_timer: float = 0.0


func start(new_captain: Fighter) -> void:
	stop()
	captain = new_captain
	active = true
	energy = GodBalance.ENERGY_MAX
	xp_pool = 0
	ally_xp = 0
	_share_cd = 0.0
	_resource_cd = 0.0
	_assist_timer = 0.0
	for i: int in range(GodBalance.ALLY_CHAMPIONS.size()):
		var ally := ALLY_SCENE.instantiate() as CovenantAlly
		add_child(ally)
		ally.captain = captain
		var yaw: float = captain.visual_root.rotation.y if captain.visual_root != null else 0.0
		ally.slot_offset = SLOTS[i].rotated(Vector3.UP, yaw)
		ally.configure_champion(GodBalance.ALLY_CHAMPIONS[i], GodBalance.ALLY_DAMAGE_MULT)
		ally.reset_fighter(captain.global_position + ally.slot_offset)
		ally.tag.text = "AI ALLY  •  %s" % (ally.champion_data["name"] as String).to_upper()
		allies.append(ally)
		_tethers.append(_make_tether())
		_rings.append(CombatFX.ground_fx(self, ally.global_position, 0.9, SAPPHIRE, 1.0, 1.0, true))
	_rings.append(CombatFX.ground_fx(self, captain.global_position, 1.3, GOLD, 1.0, 1.0, true))
	energy_changed.emit(energy, GodBalance.ENERGY_MAX)
	_emit_squad()


func stop() -> void:
	active = false
	allies.clear()
	_tethers.clear()
	_rings.clear()
	for child: Node in get_children():
		child.queue_free()


## The Captain engaged or was attacked: allies may now fight.
func captain_engaged() -> void:
	_assist_timer = GodBalance.ALLY_ASSIST_MEMORY


func on_captain_hit_landed() -> void:
	captain_engaged()
	_set_energy(energy + GodBalance.ENERGY_PER_HIT)


func on_kill(is_boss: bool) -> void:
	if active:
		xp_pool += GodBalance.XP_PER_BOSS if is_boss else GodBalance.XP_PER_KILL


func living_allies() -> Array[CovenantAlly]:
	var out: Array[CovenantAlly] = []
	for ally: CovenantAlly in allies:
		if ally.is_alive():
			out.append(ally)
	return out


func share_hp() -> bool:
	if not _can_share():
		return false
	var target: CovenantAlly = null
	for ally: CovenantAlly in living_allies():
		if ally.health_component.get_health_ratio() < 0.99 and (target == null or ally.health_component.get_health_ratio() < target.health_component.get_health_ratio()):
			target = ally
	if target == null:
		message.emit("COVENANT QUICK-SHARE: HP  •  ALLIES ALREADY FULL", GOLD)
		return false
	var hp: HealthComponent = captain.health_component
	var amount: float = minf(GodBalance.SHARE_HP_AMOUNT, hp.current_health - 1.0)
	if amount <= 0.0:
		return false
	hp.current_health -= amount
	hp.health_changed.emit(hp.current_health, hp.max_health)
	target.health_component.heal(amount)
	_orb(captain, target, GOLD)
	_share_cd = GodBalance.SHARE_COOLDOWN
	message.emit("COVENANT QUICK-SHARE: %d HP → %s" % [int(amount), (target.champion_data["name"] as String).to_upper()], GOLD)
	_emit_squad()
	return true


func share_xp() -> bool:
	if not _can_share():
		return false
	var living: Array[CovenantAlly] = living_allies()
	if xp_pool <= 0 or living.is_empty():
		message.emit("COVENANT QUICK-SHARE: XP  •  DEFEAT ENEMIES TO EARN XP", SAPPHIRE)
		return false
	ally_xp += xp_pool / living.size()
	message.emit("COVENANT QUICK-SHARE: %d XP SHARED  •  SQUAD LV %d" % [xp_pool, squad_level()], SAPPHIRE)
	xp_pool = 0
	for ally: CovenantAlly in living:
		ally.bonus_weapon_damage = float(ally.champion_data["attack_damage"]) * GodBalance.ALLY_DAMAGE_PER_LEVEL * (squad_level() - 1)
		_orb(captain, ally, SAPPHIRE)
	_share_cd = GodBalance.SHARE_COOLDOWN
	return true


func squad_level() -> int:
	return 1 + ally_xp / GodBalance.XP_PER_LEVEL


## Allies send healing and divine energy back to the Captain.
func send_resources() -> bool:
	if not active or captain.health_component.is_dead:
		return false
	var living: Array[CovenantAlly] = living_allies()
	if _resource_cd > 0.0 or living.is_empty():
		message.emit("COVENANT QUICK-SHARE: SUPPLIES IN %ds" % ceili(_resource_cd), GOLD)
		return false
	_resource_cd = GodBalance.RESOURCE_COOLDOWN
	for ally: CovenantAlly in living:
		captain.health_component.heal(GodBalance.RESOURCE_HEAL_PER_ALLY)
		_set_energy(energy + GodBalance.RESOURCE_ENERGY_PER_ALLY)
		_orb(ally, captain, SAPPHIRE)
	message.emit("COVENANT QUICK-SHARE: SQUAD SENT SUPPLIES", Color(0.55, 0.94, 0.80))
	return true


func pulse() -> bool:
	if not active or captain.health_component.is_dead:
		return false
	if energy < GodBalance.PULSE_COST:
		message.emit("DIVINE PULSE NEEDS %d ENERGY" % int(GodBalance.PULSE_COST), SAPPHIRE)
		return false
	_set_energy(energy - GodBalance.PULSE_COST)
	var members: Array[Fighter] = [captain]
	members.append_array(living_allies())
	for member: Fighter in members:
		member.health_component.heal(member.health_component.max_health * GodBalance.PULSE_HEAL_RATIO)
		member.apply_shield(GodBalance.PULSE_SHIELD_SEC)
		CombatFX.ground_fx(self, member.global_position, 2.2, SAPPHIRE, 0.6)
		if member != captain:
			_orb(captain, member, GOLD)
	CombatFX.ground_fx(self, captain.global_position, 7.0, GOLD, 0.8)
	message.emit("DIVINE PULSE  •  COVENANT RESTORED", SAPPHIRE)
	_emit_squad()
	return true


func shield_allies(duration: float) -> void:
	for ally: CovenantAlly in living_allies():
		ally.apply_shield(duration)
		_orb(captain, ally, SAPPHIRE)


func _can_share() -> bool:
	return active and _share_cd <= 0.0 and not captain.health_component.is_dead


func _set_energy(value: float) -> void:
	energy = clampf(value, 0.0, GodBalance.ENERGY_MAX)
	energy_changed.emit(energy, GodBalance.ENERGY_MAX)


func _emit_squad() -> void:
	var names: Array = ["CAPTAIN"]
	for ally: CovenantAlly in allies:
		var short: String = (ally.champion_data["name"] as String).left(5)
		names.append("%s %d%%" % [short, roundi(ally.health_component.get_health_ratio() * 100.0)] if ally.is_alive() else short + " DOWN")
	squad_changed.emit(1 + living_allies().size(), names)


func _physics_process(delta: float) -> void:
	if not active or captain == null:
		return
	_share_cd = maxf(0.0, _share_cd - delta)
	_resource_cd = maxf(0.0, _resource_cd - delta)
	_assist_timer = maxf(0.0, _assist_timer - delta)
	_set_energy(energy + GodBalance.ENERGY_REGEN * delta)
	_hud_timer -= delta
	if _hud_timer <= 0.0:
		_hud_timer = 0.25
		_emit_squad()
	var chest: Vector3 = captain.global_position + Vector3(0.0, 1.2, 0.0)
	for i: int in range(allies.size()):
		var ally: CovenantAlly = allies[i]
		ally.assist = _assist_timer > 0.0
		var end: Vector3 = ally.global_position + Vector3(0.0, 1.1, 0.0)
		var length: float = chest.distance_to(end)
		var tether: MeshInstance3D = _tethers[i]
		tether.visible = ally.is_alive() and not captain.health_component.is_dead and length > 0.2
		if tether.visible:
			var up: Vector3 = (end - chest) / length
			var side: Vector3 = up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized()
			tether.global_transform = Transform3D(Basis(side, up * length, side.cross(up)), (chest + end) * 0.5)
		_rings[i].visible = ally.is_alive()
		_rings[i].global_position = ally.global_position + Vector3(0.0, 0.12, 0.0)
	_rings[allies.size()].global_position = captain.global_position + Vector3(0.0, 0.10, 0.0)


func _make_tether() -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.035
	mesh.bottom_radius = 0.035
	mesh.height = 1.0
	mesh.radial_segments = 6
	mesh.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = CombatFX.shader_material("res://assets/shaders/covenant_tether.gdshader", {"gold": GOLD, "sapphire": SAPPHIRE})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Travelling pulse that shows which way a resource flows.
func _orb(from: Node3D, to: Node3D, color: Color) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.17
	mesh.height = 0.34
	mesh.radial_segments = 8
	mesh.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	var orb := MeshInstance3D.new()
	orb.name = "ResourceOrb"
	orb.mesh = mesh
	orb.material_override = mat
	add_child(orb)
	var start: Vector3 = from.global_position + Vector3(0.0, 1.2, 0.0)
	orb.global_position = start
	var tw := orb.create_tween()
	tw.tween_method(
		func(t: float) -> void:
			if is_instance_valid(to):
				orb.global_position = start.lerp(to.global_position + Vector3(0.0, 1.1, 0.0), t) + Vector3(0.0, sin(t * PI) * 0.8, 0.0),
		0.0, 1.0, 0.55)
	tw.tween_callback(orb.queue_free)
