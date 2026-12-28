shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled;

// Glowing rotating arcane rune circle for the Summoning Ritual intro.
// Drawn on a flat quad/disc laid on the arena floor beneath the materializing Champion.
// GL Compatibility / Mobile renderer safe: no texture lookups required (procedural rings + spokes),
// optional noise texture only adds grain, never required.

uniform vec4 rune_color : source_color = vec4(0.42, 0.82, 1.0, 1.0);
uniform vec4 rune_color_b : source_color = vec4(0.86, 0.46, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 4.0) = 1.0;
uniform float rotation_speed : hint_range(-4.0, 4.0) = 0.35;
uniform float radius : hint_range(0.05, 1.0) = 0.92;
uniform float spoke_count : hint_range(3.0, 32.0) = 12.0;
uniform float time_scale : hint_range(0.0, 4.0) = 1.0;
uniform sampler2D noise_tex : hint_default_white;
uniform float use_noise : hint_range(0.0, 1.0) = 0.0;

varying vec2 local_uv;

void vertex() {
	local_uv = UV * 2.0 - 1.0; // -1..1 centered
}

float ring(float d, float r, float w) {
	return smoothstep(w, 0.0, abs(d - r));
}

void fragment() {
	float t = TIME * time_scale;
	float ang = atan(local_uv.y, local_uv.x) + t * rotation_speed;
	float dist = length(local_uv);

	// Outer + inner ring bands.
	float r_outer = ring(dist, radius, 0.012);
	float r_inner = ring(dist, radius * 0.62, 0.010);
	float r_core = ring(dist, radius * 0.22, 0.016);

	// Rotating rune spokes (angular teeth) between inner and outer ring.
	float spoke = sin(ang * spoke_count) * 0.5 + 0.5;
	float spoke_band = step(0.78, spoke) * smoothstep(radius * 0.95, radius * 0.60, dist) * smoothstep(radius * 0.58, radius * 0.90, dist);

	// Secondary slower counter-rotating glyph ring for depth.
	float ang2 = atan(local_uv.y, local_uv.x) - t * rotation_speed * 0.6;
	float spoke2 = sin(ang2 * (spoke_count * 0.5) + 1.57) * 0.5 + 0.5;
	float spoke_band2 = step(0.82, spoke2) * ring(dist, radius * 0.80, 0.05);

	float mask = r_outer + r_inner + r_core + spoke_band * 0.85 + spoke_band2 * 0.7;
	mask *= smoothstep(radius * 1.05, radius * 0.98, dist); // hard clip past outer radius

	float grain = 1.0;
	if (use_noise > 0.5) {
		grain = texture(noise_tex, local_uv * 0.5 + 0.5 + vec2(t * 0.03, 0.0)).r * 0.4 + 0.8;
	}

	vec3 col = mix(rune_color.rgb, rune_color_b.rgb, 0.5 + 0.5 * sin(t * 0.8));
	float pulse = 0.75 + 0.25 * sin(t * 2.2);

	ALBEDO = col;
	EMISSION = col * mask * intensity * pulse * grain;
	ALPHA = clamp(mask * intensity, 0.0, 1.0);
}
