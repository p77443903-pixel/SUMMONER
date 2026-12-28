shader_type spatial;
render_mode cull_back, depth_draw_opaque, specular_disabled;

// Vertex-colored anime cel/toon terrain shader for GL Compatibility (Android).
uniform vec4 shadow_tint : source_color = vec4(0.42, 0.46, 0.66, 1.0);
uniform float shade_threshold : hint_range(-1.0, 1.0) = 0.08;
uniform float shade_softness : hint_range(0.001, 0.35) = 0.06;

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndotl = dot(normalize(NORMAL), normalize(LIGHT));
	float band_main = smoothstep(shade_threshold - shade_softness, shade_threshold + shade_softness, ndotl);
	float band_high = smoothstep(0.75 - shade_softness, 0.75 + shade_softness, ndotl);

	vec3 lit = mix(shadow_tint.rgb, vec3(1.0), band_main);
	lit += vec3(0.05) * band_high;

	DIFFUSE_LIGHT += lit * (LIGHT_COLOR / 3.14159265) * ATTENUATION * 0.90;
}
