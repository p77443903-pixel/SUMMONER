shader_type sky;

// Procedural biome sky dome: gold/sapphire west -> ash twilight horizon -> obsidian crimson east.
// Also contributes IBL/reflections when paired with Environment.reflected_light_source = SKY.
uniform vec3 zenith_color : source_color = vec3(0.10, 0.28, 0.78);
uniform vec3 horizon_color : source_color = vec3(0.94, 0.84, 0.72);
uniform vec3 west_color : source_color = vec3(1.0, 0.84, 0.52);
uniform vec3 east_color : source_color = vec3(0.32, 0.07, 0.09);
uniform vec3 ground_color : source_color = vec3(0.42, 0.58, 0.86);
uniform vec3 sun_glow_color : source_color = vec3(1.0, 0.90, 0.68);
uniform float horizon_band = 0.42;
uniform float energy = 1.0;

void sky() {
	vec3 dir = normalize(EYEDIR);
	float y = dir.y;

	// West (x < 0) -> gold/sapphire daylight; East (x > 0) -> obsidian crimson.
	float east_mix = smoothstep(-0.55, 0.78, dir.x);
	vec3 side_horizon = mix(west_color, east_color, east_mix);

	// Ash twilight border near the horizon in every direction.
	vec3 low_sky = mix(horizon_color, side_horizon, 0.45);
	float band = 1.0 - smoothstep(0.0, 0.24, abs(y));
	low_sky = mix(low_sky, horizon_color, band * horizon_band);

	// Zenith gradient (deeper sapphire overhead, tinted toward crimson on the east).
	vec3 top = mix(zenith_color, east_color * 0.75, east_mix * 0.35);
	vec3 sky_col = mix(low_sky, top, pow(clamp(y, 0.0, 1.0), 0.55));

	// Ground hemisphere blends from horizon haze into the biome ground tone.
	vec3 ground = mix(ground_color, side_horizon, smoothstep(-0.55, 0.0, y));
	vec3 col = mix(ground, sky_col, smoothstep(-0.025, 0.025, y));

	// Directional sun/moon glow disc (also feeds the sky radiance cubemap for IBL).
	if (LIGHT0_ENABLED) {
		float sd = max(dot(dir, normalize(LIGHT0_DIRECTION)), 0.0);
		vec3 glow = sun_glow_color * (pow(sd, 18.0) * 0.22 + pow(sd, 220.0) * 1.35);
		col += glow * LIGHT0_ENERGY;
	}

	COLOR = col * energy;
}
