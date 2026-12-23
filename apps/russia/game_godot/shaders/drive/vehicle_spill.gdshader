// Direct light close to the wheels. UVs keep the two lobes aligned on
// both narrow and wide vehicles. Reuse these materials across all traffic.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform bool front = false;
uniform float intensity = 0.18;
varying float fade;

void vertex() {
	fade = 1.0 - smoothstep(30.0, 62.0, -MODELVIEW_MATRIX[3].z);
}

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float z = front ? UV.y : 1.0 - UV.y;
	float dx = (x - (front ? 0.25 : 0.39)) / (0.17 + z * 0.42);
	float lobes = exp2(-dx * dx * 1.6);
	float fall = smoothstep(0.0, 0.14, z) * (1.0 - smoothstep(0.18, 0.99, z));
	float edge = 1.0 - smoothstep(0.65, 1.0, x);
	vec3 colour = front ? vec3(0.93, 0.91, 0.82) : vec3(1.0, 0.055, 0.018);
	ALBEDO = colour * (0.85 * lobes + 0.32 * exp2(-x*x * 4.0)) * edge * fall;
	ALPHA = intensity * fade;
}
