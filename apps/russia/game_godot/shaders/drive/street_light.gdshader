shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float intensity = 0.0;
uniform float mist = 0.0;
varying float strength;
varying vec2 local;

void vertex() {
	vec3 centre = MODELVIEW_MATRIX[3].xyz;
	strength = intensity * (1.0 - smoothstep(42.0, 132.0, -centre.z));
	// Keep a compact glow around the diffuser and more room for haze below it.
	local = VERTEX.xy - vec2(0.0, 1.55);
	MODELVIEW_MATRIX = mat4(1.0);
	MODELVIEW_MATRIX[3] = vec4(centre + vec3(0.0, -0.04, 0.21), 1.0);
	VERTEX.xy = local;
	if (strength < 0.001) { VERTEX = vec3(0.0); }
}

void fragment() {
	float r2 = dot(local, local);
	float core = exp2(-19.0 * local.x * local.x - 84.0 * local.y * local.y);
	float aura = 0.65 * exp2(-5.0 * r2) + 0.19 * exp2(-1.32 * r2);
	float down = max(-local.y, 0.0);
	float across = local.x / (0.46 + down * 0.37);
	float haze = exp2(-across * across * 1.66) * (1.0 - smoothstep(0.0, 4.6, down)) * smoothstep(0.0, 0.65, down);
	ALBEDO = core * vec3(1.25, 1.09, 0.88) + vec3(1.0, 0.58, 0.23) * (aura + haze * (0.10 + 0.10 * mist));
	ALPHA = strength;
}
