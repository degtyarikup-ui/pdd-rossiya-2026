shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

uniform float ice_mode : hint_range(0.0, 1.0) = 0.0;
uniform float seed_val = 0.0;
uniform vec4 water_color : source_color = vec4(0.18, 0.34, 0.50, 0.72);
uniform vec4 ice_color : source_color = vec4(0.76, 0.90, 0.99, 0.76);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	// Stretch slightly along Z (UV.y) for natural elongated lane puddle
	p.x *= 1.15;
	p.y *= 1.0;

	float ang = atan(p.y, p.x);
	float dist = length(p);

	// Organic multi-lobed puddle boundary (zero geometric oval!)
	float wobble = 0.14 * sin(ang * 3.0 + seed_val * 2.7)
		+ 0.09 * cos(ang * 5.0 - seed_val * 1.9)
		+ 0.05 * sin(ang * 7.0 + seed_val * 4.3);
	float edge = 0.78 + wobble;

	float wet_rim = 1.0 - smoothstep(edge - 0.02, edge + 0.18, dist);
	float body_mask = 1.0 - smoothstep(edge - 0.14, edge + 0.02, dist);

	// Animated raindrop ripple rings (disabled on frozen winter ice)
	float t = TIME;
	float r1 = length(p - vec2(sin(seed_val * 3.1) * 0.25, cos(seed_val * 1.7) * 0.35));
	float r2 = length(p - vec2(cos(seed_val * 2.3) * 0.22, sin(seed_val * 4.1) * 0.28));
	float phase1 = fract(t * 0.75 + seed_val * 0.37);
	float phase2 = fract(t * 0.62 + seed_val * 0.71 + 0.5);
	float ring1 = smoothstep(0.06, 0.0, abs(r1 - phase1 * 0.55)) * (1.0 - phase1);
	float ring2 = smoothstep(0.05, 0.0, abs(r2 - phase2 * 0.48)) * (1.0 - phase2);
	float ripples = (ring1 + ring2) * (1.0 - ice_mode);

	// Sky reflection glint across puddle center
	float sky_grad = smoothstep(-0.6, 0.8, p.y + p.x * 0.35);
	vec3 liquid_col = mix(vec3(0.08, 0.14, 0.22), water_color.rgb + vec3(0.18, 0.26, 0.34) * sky_grad, body_mask);
	liquid_col += vec3(0.45, 0.62, 0.78) * ripples * 0.65;

	// Crystalline ice facets & frost rim for winter
	float facet = abs(sin(p.x * 9.0 + p.y * 6.0 + seed_val) * cos(p.y * 8.0 - p.x * 5.0));
	float crack = smoothstep(0.05, 0.0, abs(sin(p.x * 4.5 + p.y * 2.2 + seed_val * 1.5)));
	vec3 frost_col = mix(vec3(0.56, 0.74, 0.88), ice_color.rgb, 0.6 + 0.4 * facet);
	frost_col += vec3(0.95, 0.99, 1.0) * (crack * 0.35 + (1.0 - body_mask) * 0.28);

	vec3 final_col = mix(liquid_col, frost_col, ice_mode);
	float rim_dark = wet_rim * (1.0 - body_mask);
	vec3 col = mix(vec3(0.06, 0.08, 0.11), final_col, body_mask);
	float alpha = max(rim_dark * (0.42 * (1.0 - ice_mode) + 0.25 * ice_mode), body_mask * mix(water_color.a, ice_color.a, ice_mode));

	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 0.88);
}
