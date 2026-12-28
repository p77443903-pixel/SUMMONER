shader_type spatial;
render_mode cull_back, depth_draw_opaque, specular_disabled;

// Stylized anime-inspired cel/toon shader compatible with GL Compatibility (Android) and Vulkan Mobile.
uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 shadow_tint : source_color = vec4(0.42, 0.46, 0.68, 1.0);
uniform vec4 rim_color : source_color = vec4(0.82, 0.92, 1.0, 1.0);
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy : hint_range(0.0, 8.0) = 0.0;
uniform float shade_threshold : hint_range(-1.0, 1.0) = 0.12;
uniform float shade_softness : hint_range(0.001, 0.35) = 0.04;
uniform float rim_power : hint_range(0.5, 8.0) = 3.5;
uniform float rim_strength : hint_range(0.0, 2.0) = 0.25;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	vec3 base_col = mix(albedo_color.rgb, flash_color.rgb, flash_amount);
	ALBEDO = base_col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;

	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - ndotv, rim_power) * rim_strength;
	EMISSION = emission_color.rgb * emission_energy + rim_color.rgb * rim * 0.16 + flash_color.rgb * flash_amount * 0.75;
}

void light() {
	float ndotl = dot(normalize(NORMAL), normalize(LIGHT));
	float band_main = smoothstep(shade_threshold - shade_softness, shade_threshold + shade_softness, ndotl);
	float band_high = smoothstep(0.75 - shade_softness, 0.75 + shade_softness, ndotl);

	vec3 lit = mix(shadow_tint.rgb, vec3(1.0), band_main);
	lit += vec3(0.06) * band_high;

	// Normalize LIGHT_COLOR by PI (3.14159) because Godot 4 passes pre-multiplied light energy into light().
	DIFFUSE_LIGHT += lit * (LIGHT_COLOR / 3.14159265) * ATTENUATION * 0.92;
}
