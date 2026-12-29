shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// Boss wind-up decal: outlines the real strike area and fills outward until impact.
uniform vec4 warn_color : source_color = vec4(1.0, 0.18, 0.12, 1.0);
uniform float fill : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float border = max(step(abs(UV.x - 0.5), 0.5) * step(0.46, abs(UV.x - 0.5)), step(0.46, abs(UV.y - 0.5)));
	float filled = step(UV.y, fill);
	float front = 1.0 - smoothstep(0.0, 0.05, abs(UV.y - fill));
	float chevron = step(0.72, fract((UV.y - abs(UV.x - 0.5) * 0.5) * 5.0 - TIME * 2.0));
	ALBEDO = mix(warn_color.rgb, vec3(1.0, 0.85, 0.4), front);
	ALPHA = clamp(0.16 + filled * 0.34 + border * 0.6 + front * 0.6 + chevron * 0.14, 0.0, 0.92);
}
