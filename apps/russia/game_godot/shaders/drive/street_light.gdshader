shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float intensity = 0.0;
varying float strength;

void vertex() {
	// Live City lamp glow with a range limit so distant lights don't stack in the fog.
	vec3 centre = MODELVIEW_MATRIX[3].xyz;
	strength = intensity * (1.0 - smoothstep(42.0, 125.0, -centre.z));
	MODELVIEW_MATRIX = mat4(1.0);
	MODELVIEW_MATRIX[3] = vec4(centre + vec3(0.0, -0.04, 0.15), 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r2 = dot(p, p);
	float core = 1.0 - smoothstep(0.001, 0.015, r2);
	ALBEDO = mix(vec3(1.0, 0.64, 0.28), vec3(1.0, 0.97, 0.78), core);
	ALPHA = strength * min(1.0, core + 0.52 * exp2(-r2 * 8.0));
}
