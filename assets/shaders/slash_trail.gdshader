shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// Crescent weapon trail. UV.x runs tail -> head along the arc, UV.y inner -> outer edge.
uniform vec4 trail_color : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 1.0; // Head of the sweep.
uniform float fade : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float head = progress * 1.25;
	float behind = head - UV.x;
	float body = step(0.0, behind) * (1.0 - smoothstep(0.3, 0.9, behind));
	float edge = smoothstep(0.55, 0.95, UV.y);
	float wisp = 0.75 + 0.25 * sin(UV.x * 38.0 - TIME * 30.0 + UV.y * 9.0);
	ALBEDO = mix(trail_color.rgb, vec3(1.0, 0.97, 0.85), smoothstep(0.90, 0.99, UV.y));
	ALPHA = clamp(body * mix(0.68 * wisp, 1.0, edge) * fade, 0.0, 1.0);
}
