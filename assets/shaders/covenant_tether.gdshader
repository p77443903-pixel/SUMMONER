shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// Golden-sapphire energy beam; bright pulses travel from the Captain to the ally.
uniform vec4 gold : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform vec4 sapphire : source_color = vec4(0.36, 0.7, 1.0, 1.0);

void fragment() {
	float flow = fract(UV.y * 4.0 + TIME * 1.6);
	float pulse = smoothstep(0.55, 0.95, flow);
	ALBEDO = mix(sapphire.rgb, gold.rgb, pulse);
	ALPHA = 0.35 + pulse * 0.6;
}
