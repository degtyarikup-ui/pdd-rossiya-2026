shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 core_color : source_color = vec4(1.0, 0.96, 0.72, 1.0);
uniform vec4 tail_color : source_color = vec4(1.0, 0.42, 0.04, 1.0);

void fragment() {
	// Tapered fiery spark streak along UV.x (0=tail, 1=head)
	float dy = abs(UV.y - 0.5) * 2.0;
	float width = mix(0.25, 1.0, UV.x);
	float mask = smoothstep(width, 0.0, dy) * smoothstep(0.0, 0.35, UV.x);
	if (mask < 0.02) {
		discard;
	}
	vec3 col = mix(tail_color.rgb, core_color.rgb, pow(UV.x, 1.4));
	ALBEDO = col * 2.6;
	ALPHA = mask;
}
