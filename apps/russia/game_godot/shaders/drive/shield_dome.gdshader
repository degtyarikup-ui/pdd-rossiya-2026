shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform float clock = 0.0;
uniform float strength = 1.0;
uniform float impact = 0.0;

varying float shine;
varying float wave;

void vertex() {
	// Light runs down the shoulders in pairs. On a hit the plates separate.
	float order = (1.0 - UV2.y) * 0.5;
	shine = smoothstep(0.52, 1.0, cos(clock * 2.42 - order * 5.2));
	wave = (1.0 - smoothstep(0.08, 0.46, abs(order - 1.0 + impact))) * step(0.001, impact);
	VERTEX += vec3(UV2.x, UV2.y * 0.72, UV2.y * 0.694) * wave * (1.0 - impact) * 0.23;
}

void fragment() {
	float v = UV.y;
	float side = min(UV.x, 1.0 - UV.x);
	float inset = abs(0.5 - UV.x) * 0.14;
	float join = 1.0 - smoothstep(0.0, 0.048, side);
	float bevel = 1.0 - smoothstep(0.31, 0.34, v + inset);
	float lip = 1.0 - smoothstep(0.016, 0.098, abs(v - 0.27 + inset));
	float facet = 1.0 - smoothstep(0.45, 0.50, v);
	float trim = 1.0 - smoothstep(0.01, 0.052, abs(v - 0.58 + 1.8 * inset));
	float bright = 0.28 * shine + 0.60 * wave;
	vec3 blue = mix(vec3(0.02, 0.29, 0.99), vec3(0.065, 0.76, 1.0), facet * 0.56 + bright);
	vec3 col = mix(blue, vec3(0.49, 0.97, 1.0), bevel * 0.64 + join * 0.48);
	ALBEDO = mix(col, vec3(0.94, 1.0, 1.0), min(1.0, lip * (0.61 + shine) + wave * 0.77 + trim * shine));
	float mask = smoothstep(-0.45, 0.04, v) * (1.0 - smoothstep(0.42, 1.04 + wave * 0.3, v));
	ALPHA = strength * mask * min(1.0, 0.42 + bright + facet * 0.26 + bevel * 0.44 + lip + join * 0.42 + trim * shine);
}
