shader_type spatial;
render_mode unshaded, cull_disabled;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// UV.x = 1.0 at the sandy shoreline edge (+X side of ocean plane), 0.0 far out at sea
	float shore = clamp(UV.x, 0.0, 1.0);
	float deep_mix = pow(1.0 - shore, 0.65);

	vec3 aqua_shallow = vec3(0.10, 0.72, 0.72);
	vec3 ocean_deep = vec3(0.03, 0.36, 0.52);
	vec3 col = mix(aqua_shallow, ocean_deep, deep_mix);

	// Animated coastal foam & rolling surf edge
	float wave_edge = 0.94 + sin(wpos.z * 0.14 + TIME * 2.4) * 0.018 + sin(wpos.z * 0.31 - TIME * 1.5) * 0.008;
	float foam = smoothstep(wave_edge - 0.025, wave_edge + 0.010, shore);
	float foam2 = smoothstep(wave_edge - 0.075, wave_edge - 0.055, shore) * (0.5 + 0.5 * sin(wpos.z * 0.22 + TIME * 2.0));
	col = mix(col, vec3(0.94, 0.97, 1.0), clamp(foam * 0.85 + foam2 * 0.28, 0.0, 1.0));

	// Subtle shimmering wave ripples
	float r1 = sin(wpos.z * 0.45 + TIME * 1.8 + wpos.x * 0.25);
	float r2 = sin(wpos.z * 0.90 - TIME * 2.2 + wpos.x * 0.55);
	float ripple = smoothstep(0.65, 1.0, (r1 + r2) * 0.5);
	col += vec3(0.28, 0.42, 0.46) * ripple * (1.0 - foam) * 0.35;

	// Warm sunset horizon reflection shimmer
	float shimmer = smoothstep(0.75, 0.98, sin(wpos.z * 0.18 + TIME * 1.3) * 0.5 + 0.5) * (1.0 - shore) * 0.18;
	col += vec3(1.0, 0.58, 0.72) * shimmer;

	ALBEDO = col;
}
