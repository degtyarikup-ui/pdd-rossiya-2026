shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 beam_color : source_color = vec4(0.05, 0.52, 1.0, 0.55);
uniform vec4 accent_color : source_color = vec4(0.87, 1.0, 0.07, 0.65);

void fragment() {
	// Cylinder UV.y: 0 at top, 1 at bottom
	float v_fade = smoothstep(0.0, 0.85, UV.y);
	float base_glow = smoothstep(0.75, 1.0, UV.y);
	float scan = 0.80 + 0.20 * sin(UV.y * 42.0 + TIME * 6.5);
	float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float edge = mix(0.28, 1.0, 1.0 - ndv);
	vec3 col = mix(beam_color.rgb, accent_color.rgb, base_glow * 0.65);
	ALBEDO = col * (1.25 * scan);
	ALPHA = v_fade * edge * beam_color.a;
}
