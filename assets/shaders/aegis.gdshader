shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;

// Hexagonal sapphire-gold barrier ward.
uniform vec4 gold : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform vec4 sapphire : source_color = vec4(0.3, 0.62, 1.0, 1.0);

void fragment() {
	vec2 p = UV * vec2(22.0, 10.0);
	vec2 r = vec2(1.0, 1.732);
	vec2 a = mod(p, r) - r * 0.5;
	vec2 b = mod(p - r * 0.5, r) - r * 0.5;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	vec2 q = abs(g);
	float edge = smoothstep(0.40, 0.48, max(q.x, dot(q, normalize(r))));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float sweep = smoothstep(0.85, 1.0, fract(UV.y - TIME * 0.6));
	ALBEDO = mix(sapphire.rgb, gold.rgb, edge);
	ALPHA = clamp(0.05 + edge * 0.45 + rim * 0.45 + sweep * 0.2, 0.0, 0.85);
}
