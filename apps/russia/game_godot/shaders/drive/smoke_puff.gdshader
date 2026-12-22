shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 puff_color : source_color = vec4(0.46, 0.48, 0.54, 0.65);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	// Spherical billboard preserving local scale (from MODEL_MATRIX basis lengths)
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	float sz = length(MODEL_MATRIX[2].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(INV_VIEW_MATRIX[0].xyz) * sx, 0.0),
		vec4(normalize(INV_VIEW_MATRIX[1].xyz) * sy, 0.0),
		vec4(normalize(INV_VIEW_MATRIX[2].xyz) * sz, 0.0),
		MODEL_MATRIX[3]
	);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	// Soft multi-lobe billowing cloud silhouette
	float ang = atan(p.y, p.x);
	float lobe = 0.09 * sin(ang * 3.0 + 1.2) + 0.06 * cos(ang * 5.0 - 0.7);
	float core = 1.0 - smoothstep(0.18, 0.92 + lobe, r);
	float rim = smoothstep(0.95, 0.35, r);
	float alpha = core * rim * puff_color.a * COLOR.a;
	if (alpha < 0.01) {
		discard;
	}
	// Slight sunlit top highlight inside puff for volume
	float lit = clamp(0.75 + (-p.y) * 0.28, 0.55, 1.15);
	ALBEDO = puff_color.rgb * lit;
	ALPHA = alpha;
}
