class_name GodAnimator
extends RefCounted
## Pose-blended animation state machine for the GOD rig. Angles are radians (pitch, yaw, roll).

const JOINTS: Array[String] = ["spine", "chest", "neck", "left_arm", "right_arm", "left_forearm", "right_forearm", "left_leg", "right_leg", "left_shin", "right_shin"]
const BLEND_SPEED: float = 16.0

## One-shot poses: keyframes [time 0..1, {joint: Vector3}].
const CLIPS: Dictionary = {
	"sword_1": [[0.0, {"right_arm": Vector3(-1.2, -1.3, 0.5), "chest": Vector3(0, -0.6, 0), "right_forearm": Vector3(-0.5, 0, 0)}], [0.55, {"right_arm": Vector3(-1.4, 1.2, 0.3), "chest": Vector3(0.1, 0.6, 0)}], [1.0, {"right_arm": Vector3(-0.6, 0.8, 0), "chest": Vector3(0, 0.25, 0)}]],
	"sword_2": [[0.0, {"right_arm": Vector3(-1.4, 1.3, -0.2), "chest": Vector3(0, 0.6, 0)}], [0.55, {"right_arm": Vector3(-1.3, -1.1, 0.5), "chest": Vector3(0.1, -0.6, 0), "right_forearm": Vector3(-0.3, 0, 0)}], [1.0, {"right_arm": Vector3(-0.5, -0.6, 0.2), "chest": Vector3(0, -0.2, 0)}]],
	"thrust": [[0.0, {"right_arm": Vector3(0.6, 0, 0.2), "right_forearm": Vector3(-1.9, 0, 0), "chest": Vector3(0, -0.7, 0)}], [0.4, {"right_arm": Vector3(-1.55, 0, 0), "right_forearm": Vector3(-0.05, 0, 0), "chest": Vector3(0.28, 0.35, 0), "left_leg": Vector3(-0.7, 0, 0), "right_leg": Vector3(0.45, 0, 0), "left_shin": Vector3(0.6, 0, 0)}], [1.0, {"right_arm": Vector3(-1.3, 0, 0), "chest": Vector3(0.1, 0.2, 0)}]],
	"finisher": [[0.0, {"right_arm": Vector3(-2.6, -0.9, 0.4), "left_arm": Vector3(-2.2, 0.5, -0.3), "chest": Vector3(-0.25, -0.9, 0)}], [0.35, {"right_arm": Vector3(-2.4, -1.4, 0.6), "chest": Vector3(-0.2, -1.2, 0)}], [0.65, {"right_arm": Vector3(-1.1, 1.5, 0), "chest": Vector3(0.35, 1.3, 0), "left_leg": Vector3(-0.5, 0, 0), "left_shin": Vector3(0.7, 0, 0)}], [1.0, {"right_arm": Vector3(-0.4, 0.9, 0), "chest": Vector3(0.15, 0.4, 0)}]],
	"air": [[0.0, {"right_arm": Vector3(-3.0, 0, 0), "left_arm": Vector3(-2.7, 0, -0.3), "chest": Vector3(-0.35, 0, 0), "left_shin": Vector3(1.2, 0, 0), "right_shin": Vector3(1.0, 0, 0)}], [0.55, {"right_arm": Vector3(-0.5, 0, 0), "chest": Vector3(0.6, 0, 0)}], [1.0, {"right_arm": Vector3(-0.3, 0, 0), "chest": Vector3(0.3, 0, 0)}]],
	"shoot": [[0.0, {"right_arm": Vector3(-1.78, 0, 0), "left_arm": Vector3(-1.55, 0, 0), "chest": Vector3(-0.05, 0, 0)}], [0.4, {"right_arm": Vector3(-1.55, 0, 0), "left_arm": Vector3(-1.55, 0, 0)}], [1.0, {"right_arm": Vector3(-1.55, 0, 0), "left_arm": Vector3(-1.55, 0, 0)}]],
	"reload": [[0.0, {"right_arm": Vector3(-0.6, 0.5, 0), "left_arm": Vector3(-0.6, -0.5, 0), "right_forearm": Vector3(-1.4, 0, 0), "left_forearm": Vector3(-1.4, 0, 0)}], [0.5, {"right_arm": Vector3(-0.3, 0.7, 0), "left_arm": Vector3(-0.3, -0.7, 0), "right_forearm": Vector3(-1.9, 0, 0), "left_forearm": Vector3(-1.9, 0, 0), "neck": Vector3(0.3, 0, 0)}], [1.0, {"right_arm": Vector3(-0.6, 0.3, 0), "left_arm": Vector3(-0.6, -0.3, 0), "right_forearm": Vector3(-1.0, 0, 0), "left_forearm": Vector3(-1.0, 0, 0)}]],
	"draw": [[0.0, {"right_arm": Vector3(-2.7, 0, 0.5), "right_forearm": Vector3(-1.6, 0, 0)}], [1.0, {"right_arm": Vector3(-0.5, 0, 0.1)}]],
	"guard": [[0.0, {"right_arm": Vector3(-1.2, 0.75, 0), "right_forearm": Vector3(-1.25, 0, 0), "left_arm": Vector3(-1.1, -0.7, 0), "left_forearm": Vector3(-1.1, 0, 0), "spine": Vector3(0.12, 0, 0), "left_leg": Vector3(-0.35, 0, -0.12), "right_leg": Vector3(0.25, 0, 0.12), "left_shin": Vector3(0.45, 0, 0)}]],
	"parry": [[0.0, {"right_arm": Vector3(-1.5, 0.9, 0), "right_forearm": Vector3(-1.0, 0, 0), "chest": Vector3(0, 0.5, 0)}], [0.4, {"right_arm": Vector3(-2.2, -0.8, 0.4), "chest": Vector3(-0.15, -0.6, 0)}], [1.0, {"right_arm": Vector3(-0.8, -0.3, 0.2)}]],
	"hit": [[0.0, {"spine": Vector3(-0.35, 0, 0), "neck": Vector3(-0.3, 0, 0), "left_arm": Vector3(0.4, 0, -0.5), "right_arm": Vector3(0.4, 0, 0.5)}], [1.0, {}]],
	"skyward": [[0.0, {"right_arm": Vector3(-0.3, 0, 0)}], [0.35, {"right_arm": Vector3(-3.05, 0, -0.1), "right_forearm": Vector3(0, 0, 0), "left_arm": Vector3(-0.4, 0, -0.9), "chest": Vector3(-0.22, 0, 0), "neck": Vector3(-0.35, 0, 0)}], [0.8, {"right_arm": Vector3(-3.05, 0, -0.1), "left_arm": Vector3(-0.4, 0, -0.9), "chest": Vector3(-0.22, 0, 0)}], [1.0, {"right_arm": Vector3(-1.0, 0, 0)}]],
	"support": [[0.0, {}], [0.3, {"left_arm": Vector3(-1.6, -0.35, 0), "left_forearm": Vector3(0, 0, 0), "chest": Vector3(0, -0.25, 0)}], [0.8, {"left_arm": Vector3(-1.6, -0.35, 0), "chest": Vector3(0, -0.25, 0)}], [1.0, {}]],
	"victory": [[0.0, {"right_arm": Vector3(-1.4, 0.5, 0), "right_forearm": Vector3(-1.5, 0, 0)}], [0.3, {"right_arm": Vector3(-2.95, 0, -0.15), "right_forearm": Vector3(0, 0, 0), "left_arm": Vector3(0.1, 0, -0.25), "chest": Vector3(-0.12, 0, 0), "neck": Vector3(-0.15, 0, 0)}], [1.0, {"right_arm": Vector3(-2.95, 0, -0.15), "left_arm": Vector3(0.1, 0, -0.25), "chest": Vector3(-0.12, 0, 0), "neck": Vector3(-0.15, 0, 0)}]],
}

var state: String = "idle"
var pistols: bool = false
var _action: String = ""
var _action_time: float = 0.0
var _action_length: float = 0.0
var _time: float = 0.0
var _land_timer: float = 0.0
var _was_airborne: bool = false


## Plays a one-shot clip over locomotion.
func play(clip: String, length: float) -> void:
	_action = clip
	_action_time = 0.0
	_action_length = maxf(0.05, length)


func stop() -> void:
	_action = ""


func current_action() -> String:
	return _action


func animate(f: Fighter, rig: Dictionary, delta: float) -> void:
	var horiz: float = Vector2(f.velocity.x, f.velocity.z).length()
	var airborne: bool = not f.is_on_floor()
	if _was_airborne and not airborne:
		_land_timer = 0.18
	_was_airborne = airborne
	_land_timer = maxf(0.0, _land_timer - delta)

	var pose: Dictionary = {}
	var bob: float = 0.0
	if f.is_dashing:
		state = "dash"
		_time += delta * 14.0
		pose = {"spine": Vector3(0.45, 0, 0), "right_arm": Vector3(0.9, 0, 0.3), "left_arm": Vector3(0.9, 0, -0.3), "left_leg": Vector3(-0.9, 0, 0), "right_leg": Vector3(0.7, 0, 0), "right_shin": Vector3(0.8, 0, 0)}
	elif airborne:
		state = "jump" if f.velocity.y > 0.0 else "fall"
		var rising: bool = f.velocity.y > 0.0
		pose = {"left_leg": Vector3(-0.8 if rising else -0.25, 0, 0), "right_leg": Vector3(0.2, 0, 0), "left_shin": Vector3(1.2 if rising else 0.35, 0, 0), "right_shin": Vector3(0.7 if rising else 0.3, 0, 0), "left_arm": Vector3(-0.4, 0, -0.55), "right_arm": Vector3(-0.3, 0, 0.55)}
	elif horiz > 0.35:
		var running: bool = horiz > 3.2
		state = "run" if running else "walk"
		_time += delta * (10.5 if running else 7.0)
		var amp: float = 0.75 if running else 0.42
		var s: float = sin(_time)
		pose = {"left_leg": Vector3(s * amp, 0, 0), "right_leg": Vector3(-s * amp, 0, 0), "left_shin": Vector3(maxf(0.0, -cos(_time)) * amp * 1.5, 0, 0), "right_shin": Vector3(maxf(0.0, cos(_time)) * amp * 1.5, 0, 0), "left_arm": Vector3(-s * amp * 0.8, 0, -0.08), "right_arm": Vector3(s * amp * 0.5, 0, 0.08), "left_forearm": Vector3(-0.6 if running else -0.25, 0, 0), "right_forearm": Vector3(-0.6 if running else -0.25, 0, 0), "spine": Vector3(0.16 if running else 0.05, 0, 0), "chest": Vector3(0, s * 0.12, 0)}
		bob = absf(cos(_time)) * (0.07 if running else 0.035)
	else:
		state = "idle"
		_time += delta * 2.0
		var breathe: float = sin(_time) * 0.025
		pose = {"chest": Vector3(breathe, 0, 0), "left_arm": Vector3(0, 0, -0.10 - breathe), "right_arm": Vector3(-0.15, 0, 0.14 + breathe), "right_forearm": Vector3(-0.35, 0, 0), "left_leg": Vector3(0, 0, -0.04), "right_leg": Vector3(0, 0, 0.04)}
		bob = breathe * 0.4
	if _land_timer > 0.0:
		state = "land"
		pose.merge({"left_leg": Vector3(-0.6, 0, 0), "right_leg": Vector3(-0.6, 0, 0), "left_shin": Vector3(1.1, 0, 0), "right_shin": Vector3(1.1, 0, 0), "spine": Vector3(0.3, 0, 0)}, true)
		bob = -0.12

	var speed: float = BLEND_SPEED
	if _action != "":
		_action_time += delta
		var t: float = _action_time / _action_length
		if t >= 1.0:
			_action = ""
		else:
			state = _action
			pose.merge(_sample(CLIPS[_action] as Array, t), true)
			speed = 30.0

	var weight: float = minf(1.0, delta * speed)
	for joint: String in JOINTS:
		var node := rig.get(joint) as Node3D
		if node == null:
			continue
		var target: Vector3 = pose.get(joint, Vector3.ZERO) as Vector3
		node.rotation = node.rotation.lerp(target, weight)
	var body := rig["body"] as Node3D
	body.position.y = lerpf(body.position.y, bob, weight)
	_animate_cape(f, rig, horiz, weight)


## Secondary motion: each segment trails further back with speed and ripples over time.
func _animate_cape(f: Fighter, rig: Dictionary, horiz: float, weight: float) -> void:
	var lift: float = clampf(horiz / 10.0, 0.0, 1.0) * 0.55 + clampf(-f.velocity.y / 20.0, 0.0, 0.5)
	var wave: float = Time.get_ticks_msec() * 0.004
	var side: float = -1.0
	for chain: Array in rig["cape_chains"] as Array:
		for i: int in range(chain.size()):
			var seg := chain[i] as Node3D
			var target_x: float = 0.07 + lift * (0.9 if i == 0 else 0.35) + sin(wave - i * 0.9 + side) * (0.03 + lift * 0.14)
			seg.rotation.x = lerpf(seg.rotation.x, target_x, weight * 0.6)
			seg.rotation.z = lerpf(seg.rotation.z, side * 0.05 * (i + 1) * (0.4 + lift), weight * 0.6)
		side = 1.0


static func _sample(keys: Array, t: float) -> Dictionary:
	var prev: Array = keys[0] as Array
	for key: Array in keys:
		if t <= float(key[0]):
			var span: float = float(key[0]) - float(prev[0])
			var k: float = 0.0 if span <= 0.0 else (t - float(prev[0])) / span
			var out: Dictionary = {}
			var a: Dictionary = prev[1] as Dictionary
			var b: Dictionary = key[1] as Dictionary
			for joint: String in a.keys() + b.keys():
				out[joint] = (a.get(joint, Vector3.ZERO) as Vector3).lerp(b.get(joint, Vector3.ZERO) as Vector3, smoothstep(0.0, 1.0, k))
			return out
		prev = key
	return prev[1] as Dictionary
