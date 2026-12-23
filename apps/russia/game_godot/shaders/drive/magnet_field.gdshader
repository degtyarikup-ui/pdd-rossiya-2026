shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float clock = 0.0;
uniform float strength = 1.0;
varying vec2 field;
varying float phase;

void vertex() {
	field = VERTEX.xz;
	phase = fract(0.82 * clock + 0.31);
}

// Mirrored, tapered flux lines travel from the adjacent lanes to the car.
vec2 arc(vec2 p, float age) {
	float z = p.y / (0.64 + 0.24 * age);
	float span = max(0.0, 1.0 - z*z);
	float life = smoothstep(0.0, 0.31, age) * (1.0 - smoothstep(0.65, 1.0, age));
	float path = 0.86 - 0.44 * age - z*z * 0.24;
	float d = abs(p.x - path);
	float line = 1.0 - smoothstep(0.0, 0.024 * span + 0.008, d);
	float haze = exp2(-d*d * 178.0);
	return vec2(line, haze) * span * life;
}

void fragment() {
	vec2 p = vec2(abs(field.x), field.y);
	vec2 flux = arc(p, phase) + arc(p, fract(phase + 0.5));
	vec3 warm = mix(vec3(1.0, 0.72, 0.16), vec3(1.0, 0.15, 0.025), smoothstep(0.48, 0.82, p.x));
	ALBEDO = warm * (flux.y * 0.46 + flux.x) + vec3(0.54, 0.53, 0.30) * flux.x;
	ALPHA = strength;
}
