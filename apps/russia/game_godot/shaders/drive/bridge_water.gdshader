shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float ice_amount : hint_range(0.0, 1.0) = 0.0;
uniform float autumn_amount : hint_range(0.0, 1.0) = 0.0;
uniform float night_amount : hint_range(0.0, 1.0) = 0.0;
uniform float dusk_amount : hint_range(0.0, 1.0) = 0.0;
uniform float clock = 0.0;

varying vec3 wpos;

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

void fragment() {
	vec2 p = wpos.xz;
	// Summer river: turquoise-blue moving ripples + sun glint + shore foam
	float w1 = sin(p.y * 0.28 + clock * 1.65 + p.x * 0.14);
	float w2 = sin(p.y * 0.56 - clock * 1.25 + p.x * 0.31);
	float w3 = vnoise(p * vec2(0.09, 0.07) + vec2(0.0, clock * 0.18));
	float ripple = clamp((w1 * 0.35 + w2 * 0.25 + (w3 - 0.5) * 0.8), -1.0, 1.0);

	vec3 summer_deep = vec3(0.08, 0.42, 0.68);
	vec3 summer_crest = vec3(0.24, 0.66, 0.86);
	vec3 summer_col = mix(summer_deep, summer_crest, smoothstep(-0.35, 0.75, ripple));
	// Sun sparkles
	float glint = smoothstep(0.68, 0.96, ripple) * (1.0 - night_amount) * (1.0 - ice_amount);
	summer_col += vec3(0.45, 0.55, 0.62) * glint * 0.55;

	// Shoreline foam along embankment (x near 6.6 or 27.5) and viaduct (-23.5)
	float edge_emb = smoothstep(2.6, 0.2, abs(p.x - 27.4)) + smoothstep(2.2, 0.1, abs(p.x - 6.8));
	float edge_via = smoothstep(2.2, 0.2, abs(p.x + 23.5));
	float edge_br = smoothstep(2.4, 0.1, abs(p.x + 6.8));
	float foam = clamp((edge_emb + edge_via * 0.7 + edge_br) * (0.55 + 0.45 * sin(p.y * 0.45 + clock * 2.1)), 0.0, 1.0);
	summer_col = mix(summer_col, vec3(0.86, 0.93, 0.98), foam * 0.45);

	// Autumn water: cool slate-steel with warm golden reflections
	vec3 autumn_col = mix(vec3(0.14, 0.26, 0.36), vec3(0.32, 0.40, 0.44), smoothstep(-0.3, 0.7, ripple));
	autumn_col += vec3(0.62, 0.40, 0.18) * smoothstep(0.45, 0.92, ripple) * 0.32;
	autumn_col = mix(autumn_col, vec3(0.80, 0.76, 0.68), foam * 0.28);

	// Combine summer / autumn water
	vec3 water_col = mix(summer_col, autumn_col, autumn_amount);

	// Dusk warm horizon shimmer on open water
	if (dusk_amount > 0.01) {
		float sh = smoothstep(0.25, 0.92, sin(p.y * 0.16 + clock * 1.1) * 0.5 + 0.5);
		water_col = mix(water_col, water_col + vec3(0.55, 0.28, 0.12) * sh, dusk_amount * 0.55);
	}

	// Night water: deep indigo with shimmering bridge lamp & embankment reflections
	vec3 night_base = mix(vec3(0.03, 0.06, 0.14), vec3(0.08, 0.13, 0.26), smoothstep(-0.4, 0.8, ripple));
	float lamp_z = mod(p.y + 15.0, 30.0) - 15.0;
	float lamp_ref_r = exp(-lamp_z * lamp_z * 0.045) * exp(-abs(p.x + 12.5) * 0.18);
	float lamp_ref_l = exp(-lamp_z * lamp_z * 0.045) * exp(-abs(p.x - 16.5) * 0.16);
	float pier_cyan = exp(-pow(mod(p.y + 30.0, 60.0) - 30.0, 2.0) * 0.08) * exp(-abs(p.x + 10.5) * 0.22);
	float streak = 0.65 + 0.35 * sin(p.y * 1.8 + clock * 2.8 + p.x * 0.6);
	night_base += (vec3(1.0, 0.72, 0.32) * (lamp_ref_r + lamp_ref_l) * 0.65 + vec3(0.18, 0.62, 1.0) * pier_cyan * 0.55) * streak;
	water_col = mix(water_col, night_base, night_amount);

	// Winter frozen river: bright blue-white ice sheets, snow drifts & crisp cracks
	float n_large = vnoise(p * 0.045);
	float n_med = vnoise(p * 0.16 + vec2(7.3, 2.1));
	float crack_field = abs(vnoise(p * 0.13 + vec2(n_large * 1.2, -n_med * 0.8)) - 0.5);
	float crack = 1.0 - smoothstep(0.008, 0.032, crack_field);
	vec3 ice_base = mix(vec3(0.62, 0.78, 0.90), vec3(0.86, 0.92, 0.96), smoothstep(0.28, 0.74, n_large));
	// Snow patches piled over ice
	float snow_patch = smoothstep(0.42, 0.72, n_med * 0.7 + n_large * 0.45);
	ice_base = mix(ice_base, vec3(0.92, 0.95, 0.98), snow_patch * 0.68);
	// Dark translucent ice fractures
	ice_base = mix(ice_base, vec3(0.32, 0.50, 0.66), crack * 0.55);
	// Crisp specular glint across ice surface
	float ice_glint = smoothstep(0.76, 0.94, n_med) * (1.0 - snow_patch) * 0.18;
	ice_base += vec3(0.25, 0.30, 0.35) * ice_glint;
	// Subtle blue tint if night + winter
	ice_base = mix(ice_base, ice_base * vec3(0.42, 0.52, 0.72), night_amount * 0.75);

	ALBEDO = mix(water_col, ice_base, ice_amount);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
