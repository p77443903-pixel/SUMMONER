shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// Glowing ground shockwave / soul vortex on a PlaneMesh.
uniform vec4 fx_color : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float swirl = 0.0; // 0 = radiant shockwave, >0 = spiral vortex arms.

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float rim = smoothstep(0.80, 0.95, r) * (1.0 - smoothstep(0.95, 1.0, r));
	float rays = pow(0.5 + 0.5 * sin(a * 24.0), 6.0) * smoothstep(0.35, 0.9, r) * step(r, 0.95);
	float arms = pow(0.5 + 0.5 * sin(a * 5.0 + r * 11.0 - TIME * 4.0), 3.0) * step(r, 0.95) * smoothstep(0.1, 0.5, r);
	float inner = mix(rays * 0.65, arms * 0.6 + 0.12 * step(r, 0.95), clamp(swirl, 0.0, 1.0));
	ALBEDO = mix(fx_color.rgb * 1.2, vec3(1.0), rim * 0.45);
	ALPHA = clamp((rim + inner) * fade, 0.0, 1.0);
}
