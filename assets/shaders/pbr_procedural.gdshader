shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// Mobile-safe procedural PBR surface shader (GL Compatibility / Android).
// No bitmap imports required: every preset writes procedural albedo, bump-like normal
// perturbation, roughness variation and selective emissive pattern from a few uniforms.
// pattern: 0 Royal Ivory Enamel | 1 Burnished Royal Gold | 2 Divine Sapphire Runes
//          3 Weathered Temple Stone | 4 Gilded Brick | 5 Obsidian + Molten Demon Plate
uniform float pattern : hint_range(0.0, 5.0) = 0.0;
uniform vec4 base_color : source_color = vec4(0.97, 0.96, 0.94, 1.0);
uniform vec4 accent_color : source_color = vec4(0.83, 0.64, 0.27, 1.0);
uniform vec4 emissive_color : source_color = vec4(0.23, 0.51, 0.96, 1.0);
uniform float emissive_energy : hint_range(0.0, 8.0) = 0.0;
uniform float roughness_base : hint_range(0.0, 1.0) = 0.5;
uniform float roughness_variation : hint_range(0.0, 0.5) = 0.1;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float bump_strength : hint_range(0.0, 2.0) = 0.4;
uniform float tile_scale : hint_range(0.05, 12.0) = 2.0;
uniform bool world_xz = false;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm3(vec2 p) {
	float v = 0.5 * vnoise(p);
	v += 0.25 * vnoise(p * 2.03 + vec2(11.3, 7.1));
	v += 0.125 * vnoise(p * 4.01 + vec2(3.7, 19.2));
	return v;
}

float grid_line(vec2 p, float width) {
	vec2 q = abs(fract(p) - 0.5);
	return smoothstep(0.5 - width, 0.5, max(q.x, q.y));
}

float brick_mortar(vec2 p, float w) {
	float row = floor(p.y);
	vec2 q = vec2(p.x + mod(row, 2.0) * 0.5, p.y);
	vec2 f = abs(fract(q) - 0.5);
	float h = smoothstep(0.5 - w, 0.5, f.x);
	float v = smoothstep(0.5 - w, 0.5, f.y);
	return max(h, v);
}

float pattern_height(vec2 p, float pat) {
	if (pat < 0.5) {
		// Enamel panel lines.
		return 0.62 - grid_line(p * 1.0, 0.022) * 0.42 + fbm3(p * 1.4) * 0.08;
	} else if (pat < 1.5) {
		// Gold filigree scroll ridges.
		float warp = fbm3(p * 0.8);
		float a = sin((p.x + warp * 1.8) * 6.2831) * sin((p.y - warp * 1.3) * 6.2831);
		float ridge = 1.0 - smoothstep(0.0, 0.24, abs(a));
		float fine = 0.5 + 0.5 * sin((p.x - p.y) * 18.0 + warp * 9.0);
		return 0.45 + ridge * 0.45 + smoothstep(0.72, 1.0, fine) * 0.22;
	} else if (pat < 2.5) {
		// Sapphire rune lattice.
		float gl = grid_line(p * 0.5, 0.045);
		float diag = smoothstep(0.45, 0.5, abs(fract((p.x + p.y) * 0.5) - 0.5));
		float nodes = smoothstep(0.20, 0.04, length(fract(p * 0.5) - 0.5));
		return 0.35 + max(gl, max(diag * 0.75, nodes * 0.9));
	} else if (pat < 3.5) {
		// Weathered temple stone blocks + crevices.
		float mortar = brick_mortar(p * 0.5, 0.032);
		float grain = fbm3(p * 0.9);
		float crack = 1.0 - smoothstep(0.0, 0.035, abs(fbm3(p * 0.55 + vec2(5.2, 1.7)) - 0.5));
		return 0.62 - mortar * 0.45 + (grain - 0.5) * 0.22 - crack * 0.16;
	} else if (pat < 4.5) {
		// Gilded brick with raised gold seams.
		float mortar = brick_mortar(p * 0.6, 0.045);
		float grain = fbm3(p * 1.1);
		return 0.50 - mortar * 0.35 + (grain - 0.5) * 0.18 + mortar * 0.10;
	}
	// Obsidian plate with molten fissures.
	float warp = fbm3(p * 0.45 + vec2(2.1, 8.4));
	float n1 = fbm3(p * 0.8 + vec2(warp * 0.9, 0.0));
	float vein = 1.0 - smoothstep(0.0, 0.065, abs(n1 - 0.52));
	float n2 = fbm3(p * 1.6 + vec2(7.1, 3.3));
	float vein2 = 1.0 - smoothstep(0.0, 0.035, abs(n2 - 0.5));
	float scale = grid_line(p * 0.5, 0.028);
	float lava = clamp(max(vein, vein2 * 0.55), 0.0, 1.0);
	return 0.68 + (fbm3(p * 2.0) - 0.5) * 0.16 - lava * 0.55 - scale * 0.12;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = (world_xz ? world_pos.xz : UV) * tile_scale;
	float pat = pattern;
	vec3 base = base_color.rgb;
	vec3 accent = accent_color.rgb;
	vec3 emit = vec3(0.0);
	float rough = roughness_base;
	float metal = metallic;

	float n = fbm3(uv * 1.35 + vec2(3.1, 9.2));
	float grain = vnoise(uv * 7.0);

	if (pat < 0.5) {
		// Royal Ivory Enamel: satin ivory panels with fine engraved lines.
		float line = grid_line(uv, 0.022);
		vec3 col = base * (0.98 + (n - 0.5) * 0.07);
		col = mix(col, accent * 0.72, line * 0.55);
		ALBEDO = col;
		ROUGHNESS = clamp(rough + (n - 0.5) * roughness_variation * 2.0 + line * 0.08, 0.05, 1.0);
		METALLIC = metal;
		EMISSION = emit;
	} else if (pat < 1.5) {
		// Burnished Royal Gold: etched filigree, high metalness, tight glossy ridges.
		float warp = fbm3(uv * 0.8);
		float a = sin((uv.x + warp * 1.8) * 6.2831) * sin((uv.y - warp * 1.3) * 6.2831);
		float ridge = 1.0 - smoothstep(0.0, 0.24, abs(a));
		float filigree = smoothstep(0.60, 1.0, 0.5 + 0.5 * sin((uv.x - uv.y) * 18.0 + warp * 9.0));
		float motif = max(ridge, filigree * 0.7);
		vec3 col = mix(base * 0.66, base * 1.12 + accent * 0.10, motif);
		col *= 0.94 + (n - 0.5) * 0.10;
		ALBEDO = clamp(col, 0.0, 1.0);
		ROUGHNESS = clamp(rough + (1.0 - motif) * roughness_variation - motif * 0.05, 0.06, 1.0);
		METALLIC = metal;
		EMISSION = emit;
	} else if (pat < 2.5) {
		// Divine Sapphire Core/Runes: deep sapphire with glowing rune lattice.
		float gl = grid_line(uv * 0.5, 0.045);
		float diag = smoothstep(0.45, 0.5, abs(fract((uv.x + uv.y) * 0.5) - 0.5));
		float nodes = smoothstep(0.20, 0.04, length(fract(uv * 0.5) - 0.5));
		float rune = clamp(max(gl, max(diag * 0.75, nodes * 0.95)), 0.0, 1.0);
		vec3 col = mix(base * 0.42, base * 1.05 + accent * 0.12, rune * 0.85);
		ALBEDO = clamp(col, 0.0, 1.0);
		ROUGHNESS = clamp(rough - rune * 0.08 + (grain - 0.5) * 0.04, 0.05, 1.0);
		METALLIC = metal;
		EMISSION = emissive_color.rgb * rune * emissive_energy;
	} else if (pat < 3.5) {
		// Weathered Temple Stone: matte blocks, dark mortar, cracks and optional rune veins.
		float mortar = brick_mortar(uv * 0.5, 0.032);
		float shade = 0.82 + (n - 0.5) * 0.32 + (grain - 0.5) * 0.08;
		float crack = 1.0 - smoothstep(0.0, 0.035, abs(fbm3(uv * 0.55 + vec2(5.2, 1.7)) - 0.5));
		vec3 col = base * shade;
		col = mix(col, accent * 0.70, mortar * 0.75);
		col = mix(col, accent * 0.42, crack * 0.65);
		ALBEDO = clamp(col, 0.0, 1.0);
		ROUGHNESS = clamp(rough + (n - 0.5) * roughness_variation * 2.0 + mortar * 0.06, 0.25, 1.0);
		METALLIC = metal;
		float vein = (1.0 - smoothstep(0.0, 0.022, abs(fbm3(uv * 0.35 + vec2(12.7, 4.3)) - 0.57)));
		EMISSION = emissive_color.rgb * vein * emissive_energy;
	} else if (pat < 4.5) {
		// Gilded Brick: golden masonry seams wrapping weathered brick.
		float mortar = brick_mortar(uv * 0.6, 0.045);
		float shade = 0.80 + (n - 0.5) * 0.28 + (grain - 0.5) * 0.08;
		vec3 col = base * shade;
		col = mix(col, accent, smoothstep(0.35, 1.0, mortar) * 0.85);
		ALBEDO = clamp(col, 0.0, 1.0);
		ROUGHNESS = clamp(mix(rough + (n - 0.5) * roughness_variation, 0.24, mortar), 0.05, 1.0);
		METALLIC = clamp(mix(metal, 0.88, mortar), 0.0, 1.0);
		EMISSION = emissive_color.rgb * emissive_energy * 0.15;
	} else {
		// Obsidian & Molten Demon Plate: dark glass plate split by glowing crimson lava veins.
		float warp = fbm3(uv * 0.45 + vec2(2.1, 8.4));
		float n1 = fbm3(uv * 0.8 + vec2(warp * 0.9, 0.0));
		float vein = 1.0 - smoothstep(0.0, 0.065, abs(n1 - 0.52));
		float n2 = fbm3(uv * 1.6 + vec2(7.1, 3.3));
		float vein2 = 1.0 - smoothstep(0.0, 0.035, abs(n2 - 0.5));
		float scale = grid_line(uv * 0.5, 0.028);
		float lava = clamp(max(vein, vein2 * 0.55), 0.0, 1.0);
		vec3 col = base * (0.82 + (n - 0.5) * 0.30);
		col = mix(col, accent * 0.75, lava * 0.60);
		col = mix(col, base * 1.6, scale * 0.20);
		ALBEDO = clamp(col, 0.0, 1.0);
		ROUGHNESS = clamp(mix(rough + (n - 0.5) * roughness_variation, 0.58, lava), 0.05, 1.0);
		METALLIC = clamp(metal - lava * 0.25, 0.0, 1.0);
		EMISSION = emissive_color.rgb * lava * emissive_energy;
	}

	// Bump-like normal perturbation from the procedural height field (mirrors a tangent-space map).
	float eps = 0.012;
	float h0 = pattern_height(uv, pat);
	float hx = pattern_height(uv + vec2(eps, 0.0), pat);
	float hy = pattern_height(uv + vec2(0.0, eps), pat);
	float ddx = (h0 - hx) / eps;
	float ddy = (h0 - hy) / eps;
	vec3 N = normalize(NORMAL);
	vec3 dp1 = dFdx(VERTEX);
	vec3 dp2 = dFdy(VERTEX);
	vec2 duv1 = dFdx(uv);
	vec2 duv2 = dFdy(uv);
	vec3 dp2perp = cross(dp2, N);
	vec3 dp1perp = cross(N, dp1);
	vec3 T = dp2perp * duv1.x + dp1perp * duv2.x;
	vec3 B = dp2perp * duv1.y + dp1perp * duv2.y;
	float invmax = inversesqrt(max(dot(T, T), dot(B, B)) + 1e-8);
	vec3 bump = normalize(vec3(ddx * bump_strength, ddy * bump_strength, 1.0));
	NORMAL = normalize(mat3(T * invmax, B * invmax, N) * bump);
}
