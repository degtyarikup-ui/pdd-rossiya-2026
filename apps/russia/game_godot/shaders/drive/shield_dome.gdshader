shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 shield_color : source_color = vec4(0.08, 0.58, 1.0, 1.0);
uniform float clock = 0.0;

// Clean procedural hexagonal grid line mask
float hex_grid(vec2 p) {
	vec2 r = vec2(1.0, 1.7320508);
	vec2 h = r * 0.5;
	vec2 a = mod(p, r) - h;
	vec2 b = mod(p - h, r) - h;
	vec2 gv = dot(a, a) < dot(b, b) ? a : b;
	float edge = max(abs(gv.x), dot(abs(gv), normalize(vec2(1.0, 1.7320508))));
	return smoothstep(0.42, 0.49, edge);
}

void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.0);

	// Crisp hexagonal honeycomb + animated front-to-back scan wave
	float hx = hex_grid(UV * vec2(16.0, 8.0));
	float scan = pow(max(0.0, sin(UV.x * 18.0 - clock * 4.5) * 0.5 + 0.5), 6.0);

	// Clear center so car stays sharp and vibrant; crisp glowing rim & hex wireframe
	float rim_alpha = fresnel * 0.86;
	float hex_alpha = hx * (0.14 + fresnel * 0.52 + scan * 0.34);
	float alpha = rim_alpha + hex_alpha;

	vec3 edge_tint = mix(shield_color.rgb, vec3(0.55, 0.88, 1.0), fresnel * 0.65 + scan * 0.35);
	ALBEDO = edge_tint * (0.85 + fresnel * 1.1 + scan * 0.45);
	ALPHA = clamp(alpha, 0.0, 0.88);
}
