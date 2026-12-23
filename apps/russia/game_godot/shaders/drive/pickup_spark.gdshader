shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
varying vec4 tint;

void vertex() {
	tint = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float edge = p.x + p.y + 3.8 * p.x * p.y;
	float core = 1.0 - smoothstep(0.19, 0.92, edge);
	float glow = exp2(-dot(p,p) * 5.0);
	ALBEDO = mix(tint.rgb, vec3(1.0), 0.61 * core);
	ALPHA = tint.a * (core + 0.45 * glow);
}
