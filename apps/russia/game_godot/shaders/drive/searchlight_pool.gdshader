shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform float alert = 0.0;
uniform float radius = 2.25;
varying vec2 local;

void vertex() {
	local = VERTEX.xz / radius;
}

void fragment() {
	float r2 = dot(local, local);
	// The bright pool matches the catch radius. Only its penumbra stretches
	// towards the aircraft, so a neighbouring lane is unambiguously safe.
	float pool = 1.0 - smoothstep(0.34, 1.26, r2);
	vec2 penumbra = local * vec2(1.0, 0.76);
	float scatter = exp2(-1.86 * dot(penumbra, penumbra));
	ALBEDO = mix(vec3(1.0, 0.91, 0.70), vec3(1.0, 0.16, 0.035), alert);
	ALPHA = 0.28 * pool + 0.46 * scatter;
}
