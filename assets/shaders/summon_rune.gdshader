shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// Procedural rotating arcane circle for a PlaneMesh. No textures, GL Compatibility safe.
uniform vec4 rune_color : source_color = vec4(0.4, 0.85, 1.0, 1.0);
uniform float intensity = 1.0;
uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform float spin = 0.6;

float ring(float r, float at, float width) {
	return smoothstep(width, 0.0, abs(r - at));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x) / TAU;
	float glow = ring(r, 0.96, 0.018) + ring(r, 0.88, 0.008) + ring(r, 0.62, 0.012) + ring(r, 0.30, 0.008);

	// Glyph blocks between the two outer rings.
	float g = fract((a + TIME * spin * 0.05) * 36.0);
	float id = floor(fract(a + TIME * spin * 0.05) * 36.0);
	float row = floor((r - 0.66) / 0.066);
	float on = step(0.45, fract(sin(id * 12.9898 + row * 78.233) * 43758.5453));
	float band = step(0.66, r) * step(r, 0.858);
	glow += band * on * step(0.22, g) * step(g, 0.78) * step(0.2, fract((r - 0.66) / 0.066)) * 0.8;

	// Two counter-rotating triangles (hexagram).
	for (int i = 0; i < 2; i++) {
		float ang = TIME * spin * 0.4 + float(i) * PI / 3.0;
		float d = 0.0;
		for (int k = 0; k < 3; k++) {
			float th = ang + float(k) * TAU / 3.0;
			d = max(d, dot(p, vec2(cos(th), sin(th))));
		}
		glow += ring(d, 0.30, 0.008) * step(r, 0.61);
	}

	float mask = step(fract(a + 0.25), reveal);
	ALBEDO = rune_color.rgb * intensity;
	ALPHA = clamp(glow, 0.0, 1.0) * mask * rune_color.a;
}
