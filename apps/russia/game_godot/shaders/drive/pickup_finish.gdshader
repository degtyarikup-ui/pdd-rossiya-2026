shader_type spatial;
render_mode unshaded, shadows_disabled;

// View-space softboxes keep small silhouettes legible through day/night changes.
// UV.x marks luminous inlays, UV.y is the weight of the rocket's exhaust tip.
uniform float clock = 0.0;
varying float height;

void vertex() {
	height = VERTEX.y;
	if (UV.y > 0.0) {
		float pulse = sin(clock * 23.0) + 0.55 * sin(clock * 39.0);
		VERTEX.y += pulse * UV.y * 0.058;
	}
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 r = reflect(-VIEW, n);
	float light = clamp(dot(n, vec3(-0.46, 0.76, 0.45)), -1.0, 1.0);
	float sky = smoothstep(-0.33, 0.49, r.y);
	float rim = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 paint = COLOR.rgb * (0.78 + 0.18 * light + 0.16 * sky + 0.043 * height);
	paint *= mix(vec3(0.91, 0.83, 0.97), vec3(1.03, 1.0, 1.0), sky);
	vec2 glint = (r.xy - vec2(-0.48, 0.59)) * vec2(2.5, 4.8);
	float catchlight = 1.0 - smoothstep(0.16, 1.0, dot(glint, glint));
	float strip = smoothstep(0.79, 1.0, r.x) * smoothstep(-0.18, 0.38, r.y);
	paint += vec3(1.0, 0.98, 0.91) * catchlight * smoothstep(0.0, 0.43, r.z) * 0.81;
	paint += vec3(0.61, 0.84, 1.0) * (0.25 * strip + 0.36 * rim * rim);
	ALBEDO = mix(paint, COLOR.rgb, UV.x);
}
