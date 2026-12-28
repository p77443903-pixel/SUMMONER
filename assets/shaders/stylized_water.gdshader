shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// Lightweight animated stylized ocean shader for Android GL Compatibility.
uniform vec4 deep_color : source_color = vec4(0.09, 0.36, 0.62, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.24, 0.68, 0.84, 1.0);
uniform vec4 foam_color : source_color = vec4(0.88, 0.96, 1.0, 1.0);
uniform float wave_speed : hint_range(0.0, 3.0) = 0.85;
uniform float wave_scale : hint_range(0.05, 1.5) = 0.22;

varying vec3 world_pos;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(wp.x * 0.28 + TIME * wave_speed) * 0.14 + cos(wp.z * 0.24 + TIME * wave_speed * 0.8) * 0.12;
	world_pos = wp;
}

void fragment() {
	float dist = length(world_pos.xz);
	float shore_factor = 1.0 - smoothstep(42.0, 56.0, dist);
	float wave = sin(world_pos.x * wave_scale * 2.5 + TIME * wave_speed) * cos(world_pos.z * wave_scale * 2.2 - TIME * wave_speed * 0.7);
	float foam = smoothstep(0.68, 0.88, wave + shore_factor * 0.55);

	vec3 col = mix(deep_color.rgb, shallow_color.rgb, clamp(shore_factor * 0.9 + wave * 0.12, 0.0, 1.0));
	col = mix(col, foam_color.rgb, foam * 0.55);
	ALBEDO = col;
	ROUGHNESS = 0.45;
	SPECULAR = 0.25;
}
