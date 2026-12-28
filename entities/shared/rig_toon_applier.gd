class_name RigToonApplier
extends RefCounted
## Converts imported Blender glTF materials to SUMMONER's PI-normalized toon_cel.gdshader
## and locates the AnimationPlayer and optional glowing Core material.


static func apply(root_node: Node, core_material_name: String = "") -> Dictionary:
	var toon_shader := load("res://assets/shaders/toon_cel.gdshader") as Shader
	var materials: Array[ShaderMaterial] = []
	var core_mat: ShaderMaterial = null
	var anim_player: AnimationPlayer = null

	var result := {
		"materials": materials,
		"core_material": core_mat,
		"animation_player": anim_player,
	}
	_walk(root_node, toon_shader, core_material_name, result)
	return result


static func _walk(node: Node, toon_shader: Shader, core_name: String, out: Dictionary) -> void:
	if node is AnimationPlayer and out["animation_player"] == null:
		out["animation_player"] = node

	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var mesh: Mesh = mi.mesh
		if mesh != null:
			for surf_idx: int in range(mesh.get_surface_count()):
				var src_mat: Material = mi.get_surface_override_material(surf_idx)
				if src_mat == null:
					src_mat = mesh.surface_get_material(surf_idx)
				var s_mat := ShaderMaterial.new()
				s_mat.shader = toon_shader

				var albedo := Color(0.85, 0.85, 0.90, 1.0)
				var emit := Color(0.0, 0.0, 0.0, 1.0)
				var emit_energy: float = 0.0
				var mat_name: String = ""

				if src_mat is BaseMaterial3D:
					var bm := src_mat as BaseMaterial3D
					mat_name = bm.resource_name
					albedo = bm.albedo_color
					if bm.emission_enabled:
						emit = bm.emission
						emit_energy = clampf(bm.emission_energy_multiplier * 0.65, 0.0, 2.2)

				s_mat.set_shader_parameter("albedo_color", albedo)
				s_mat.set_shader_parameter("shadow_tint", Color(0.36, 0.40, 0.60, 1.0))
				s_mat.set_shader_parameter("rim_color", Color(0.82, 0.92, 1.0, 1.0))
				s_mat.set_shader_parameter("rim_strength", 0.22)
				s_mat.set_shader_parameter("emission_color", emit)
				s_mat.set_shader_parameter("emission_energy", emit_energy)
				s_mat.set_shader_parameter("flash_amount", 0.0)

				mi.set_surface_override_material(surf_idx, s_mat)
				(out["materials"] as Array[ShaderMaterial]).append(s_mat)

				if core_name != "" and (mi.name.contains(core_name) or mat_name.contains(core_name)):
					if out["core_material"] == null:
						out["core_material"] = s_mat

	for child: Node in node.get_children():
		_walk(child, toon_shader, core_name, out)


static func configure_looping(anim_player: AnimationPlayer, loop_names: Array[String]) -> void:
	if anim_player == null:
		return
	for anim_name: String in anim_player.get_animation_list():
		var anim: Animation = anim_player.get_animation(anim_name)
		if anim == null:
			continue
		if anim_name in loop_names:
			anim.loop_mode = Animation.LOOP_LINEAR
		else:
			anim.loop_mode = Animation.LOOP_NONE
