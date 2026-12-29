shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// Vertical summoning energy column for an open CylinderMesh.
uniform vec4 beam_color : source_color = vec4(0.4, 0.85, 1.0, 1.0);
uniform float intensity = 1.0;

void fragment() {
	float height_fade = smoothstep(0.0, 0.85, UV.y);
	float streak = 0.55 + 0.45 * sin(UV.x * TAU * 9.0 + sin(UV.y * 11.0 + TIME * 5.0) * 2.0);
	float pulse = 0.75 + 0.25 * sin(UV.y * 26.0 + TIME * 14.0);
	ALBEDO = beam_color.rgb;
	ALPHA = clamp(height_fade * streak * pulse * intensity, 0.0, 1.0);
}
