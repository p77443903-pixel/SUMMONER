shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// Stylized anime cel/toon shader compatible with GL Compatibility (Android) and Vulkan Mobile.
// Supports distinct material light response (matte stone/sand, warm wood/cloth, crisp gold/metal/crystal)
// via tunable cel specular bands, roughness-mapped highlight width, and shade separation.
uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 shadow_tint : source_color = vec4(0.42, 0.46, 0.68, 1.0);
uniform vec4 rim_color : source_color = vec4(0.82, 0.92, 1.0, 1.0);
uniform vec4 specular_color : source_color = vec4(1.0, 0.98, 0.92, 1.0);
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy : hint_range(0.0, 8.0) = 0.0;
uniform float shade_threshold : hint_range(-1.0, 1.0) = 0.10;
uniform float shade_softness : hint_range(0.001, 0.35) = 0.045;
uniform float rim_power : hint_range(0.5, 8.0) = 3.5;
uniform float rim_strength : hint_range(0.0, 2.0) = 0.25;
uniform float specular_strength : hint_range(0.0, 1.5) = 0.16;
uniform float specular_size : hint_range(0.005, 0.55) = 0.12;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
// Surfaces closer than this to the camera dissolve (screen-door). 0 = off; used on Bosses.
uniform float camera_fade_distance = 0.0;

void fragment() {
	if (camera_fade_distance > 0.0) {
		float keep = smoothstep(camera_fade_distance * 0.7, camera_fade_distance, length(VERTEX));
		float dither = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (keep <= dither) {
			discard;
		}
	}
	vec3 base_col = mix(albedo_color.rgb, flash_color.rgb, flash_amount);
	ALBEDO = base_col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;

	// Subtle cool-tinted fresnel rim keeps silhouettes distinct even inside shadow bands.
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - ndotv, rim_power) * rim_strength;
	EMISSION = emission_color.rgb * emission_energy + rim_color.rgb * rim * 0.22 + flash_color.rgb * flash_amount * 0.78;
}

void light() {
	vec3 n = normalize(NORMAL);
	vec3 l = normalize(LIGHT);
	vec3 v = normalize(VIEW);
	vec3 h = normalize(l + v);

	float ndotl = dot(n, l);
	float band_main = smoothstep(shade_threshold - shade_softness, shade_threshold + shade_softness, ndotl);
	float band_mid = smoothstep(0.45 - shade_softness, 0.45 + shade_softness, ndotl);
	float band_high = smoothstep(0.78 - shade_softness, 0.78 + shade_softness, ndotl);

	// 3-step anime value ramp so lit faces, mid-slopes, and shaded sides separate clearly.
	vec3 lit = mix(shadow_tint.rgb, vec3(0.92), band_main);
	lit = mix(lit, vec3(1.02), band_mid * 0.45);
	lit += vec3(0.05) * band_high;

	// Material-distinct cel specular highlight (tight crisp glint for metal/gold/crystal, soft/off for stone).
	float ndoth = max(dot(n, h), 0.0);
	float spec_cut = 1.0 - clamp(specular_size, 0.005, 0.55);
	float spec_edge = max(0.008, shade_softness * 0.65);
	float spec_band = smoothstep(spec_cut - spec_edge, spec_cut + spec_edge, ndoth) * band_main;

	// Normalize LIGHT_COLOR by PI (3.14159) because Godot 4 passes pre-multiplied light energy into light().
	vec3 lcol = (LIGHT_COLOR / 3.14159265) * ATTENUATION;
	DIFFUSE_LIGHT += lit * lcol * 0.90;
	SPECULAR_LIGHT += specular_color.rgb * spec_band * specular_strength * lcol * 0.85;
}
