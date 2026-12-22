shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 field_blue : source_color = vec4(0.02, 0.45, 0.97, 1.0);
uniform vec4 field_gold : source_color = vec4(1.0, 0.65, 0.24, 1.0);
uniform float clock = 0.0;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p);

	// Smooth outer & inner cutout so car chassis stays crisp
	float mask = smoothstep(0.50, 0.34, r) * smoothstep(0.10, 0.22, r);

	// Animated inward-contracting magnetic wave pulses
	float wave = fract(r * 4.2 + clock * 1.35);
	float ring = smoothstep(0.06, 0.16, wave) * smoothstep(0.46, 0.18, wave);

	// Rotating 4-arc energy sweep
	float ang = atan(p.y, p.x);
	float arcs = 0.55 + 0.45 * sin(ang * 4.0 - clock * 3.8);

	// Outer precision perimeter line
	float outer_line = smoothstep(0.465, 0.480, r) * smoothstep(0.498, 0.482, r);

	vec3 col = mix(field_gold.rgb, field_blue.rgb, smoothstep(0.18, 0.42, r));
	float alpha = (ring * arcs * mask * 0.72) + (outer_line * 0.55);

	ALBEDO = col * (0.95 + outer_line * 0.6);
	ALPHA = clamp(alpha, 0.0, 0.78);
}
