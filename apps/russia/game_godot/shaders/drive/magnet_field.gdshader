shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float clock = 0.0;
uniform float strength = 1.0;
uniform bool reduced = false;

varying vec2 field;
varying vec3 radii;
varying vec3 gain;

void vertex() {
	field = VERTEX.xz;
	// Start outside. Stagger the first three waves as well as the loop.
	float cycle = reduced ? 0.86 : 0.66 * clock + 0.065;
	vec3 age = fract(max(vec3(0.0), cycle - vec3(0.0, 1.0, 2.0) / 3.0));
	radii = 0.93 - 0.62 * age;
	gain = smoothstep(0.0, 0.21, age) * (1.0 - smoothstep(0.61, 1.0, age));
}

void fragment() {
	float r = length(field);
	vec3 d = r - radii;
	// The sharp edge leads, with a longer, softer wake on the outside.
	vec3 core = 1.0 - smoothstep(0.001, 0.009 + fwidth(r) * 0.72, abs(d));
	vec3 trail = d - 0.065;
	vec3 glow = exp2(-385.0 * d*d) + 0.31 * exp2(-105.0 * trail*trail);
	vec3 gold = mix(vec3(1.0, 0.66, 0.12), vec3(1.0, 0.19, 0.018), smoothstep(0.49, 0.89, r));
	ALBEDO = (gold + vec3(0.20, 0.16, 0.09)) * dot(core, gain) + gold * 0.28 * dot(glow, gain);
	ALPHA = 0.85 * strength * (1.0 - smoothstep(0.92, 1.0, r));
}
