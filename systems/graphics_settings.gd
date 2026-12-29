class_name GraphicsSettings
extends Node
## Mobile graphics scalability controller (LOW / MED / HIGH) adjusting real Godot rendering properties.

enum Preset {
	LOW,
	MED,
	HIGH,
}

signal preset_changed(label: String)

var current_preset: Preset = Preset.MED


func get_preset_label() -> String:
	match current_preset:
		Preset.LOW:
			return "GFX: LOW"
		Preset.MED:
			return "GFX: MED"
		Preset.HIGH:
			return "GFX: HIGH"
	return "GFX: MED"


## Settings Persistence: stable String name for a preset, independent of enum ordering,
## so SaveManager never has to store/compare raw enum ints across engine versions.
func preset_to_name(preset: Preset) -> String:
	match preset:
		Preset.LOW:
			return "LOW"
		Preset.HIGH:
			return "HIGH"
		_:
			return "MED"


func preset_from_name(preset_name: String) -> Preset:
	match preset_name:
		"LOW":
			return Preset.LOW
		"HIGH":
			return Preset.HIGH
		_:
			return Preset.MED


func cycle_preset(sun: DirectionalLight3D, env: Environment, camera: Camera3D, viewport: Viewport) -> void:
	match current_preset:
		Preset.HIGH:
			apply_preset(Preset.LOW, sun, env, camera, viewport)
		Preset.LOW:
			apply_preset(Preset.MED, sun, env, camera, viewport)
		Preset.MED:
			apply_preset(Preset.HIGH, sun, env, camera, viewport)


func apply_preset(preset: Preset, sun: DirectionalLight3D, env: Environment, camera: Camera3D, viewport: Viewport) -> void:
	current_preset = preset
	match preset:
		Preset.LOW:
			if sun != null:
				sun.shadow_enabled = false
			if env != null:
				env.fog_enabled = false
			if camera != null:
				camera.far = 250.0
			if viewport != null:
				viewport.scaling_3d_scale = 0.72
		Preset.MED:
			if sun != null:
				sun.shadow_enabled = true
				# MODULE 01 PASS 1: tight shadow frustum around the 3rd-person view (2048 map).
				sun.directional_shadow_max_distance = 62.0
			if env != null:
				env.fog_enabled = true
			if camera != null:
				camera.far = 380.0
			if viewport != null:
				viewport.scaling_3d_scale = 0.88
		Preset.HIGH:
			if sun != null:
				sun.shadow_enabled = true
				sun.directional_shadow_max_distance = 74.0
			if env != null:
				env.fog_enabled = true
			if camera != null:
				camera.far = 540.0
			if viewport != null:
				viewport.scaling_3d_scale = 1.0
	preset_changed.emit(get_preset_label())
