shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
uniform float clock = 0.0;
uniform bool reduced = false;
varying vec3 tint;
varying float ground;
varying float pulse;
varying float fade;
varying float small;
varying float shimmer;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	ground = float(VERTEX.y == 0.0);
	small = float(MODEL_MATRIX[0].x < 0.7);
	tint = INSTANCE_CUSTOM.rgb;
	float phase = center.z * 0.35 + center.x;
	shimmer = reduced ? 0.0 : smoothstep(0.44, 1.0, sin(clock * 4.1 - phase));
	pulse = reduced ? 0.0 : sin(clock * 3.5 + phase);
	fade = 1.0 - smoothstep(49.0, 72.0, length(center - CAMERA_POSITION_WORLD));
	if (ground > 0.5) {
		VERTEX.y = (0.054 - center.y) / MODEL_MATRIX[1].y;
		fade *= INSTANCE_CUSTOM.a;
	}
}

float sparkle(vec2 p) {
	vec2 q = abs(p);
	float cross_ray = q.x + q.y + 58.0 * q.x * q.y;
	return 1.0 - smoothstep(0.012, 0.154, cross_ray);
}

void fragment() {
	float d2 = dot(UV, UV);
	float glow;
	float twinkle = 0.0;
	if (ground > 0.5) {
		float band = abs(d2 - 0.29 - pulse * 0.025);
		float line = 1.0 - smoothstep(0.002, 0.032 + fwidth(d2), band);
		glow = 0.35 * exp2(-d2 * 6.4) + 0.41 * line * (1.0 - small);
	} else {
		glow = exp2(-d2 * 5.4) * (0.42 + 0.06 * pulse);
		twinkle = shimmer * sparkle(UV - vec2(0.56, 0.32 + pulse * 0.052));
		twinkle += 0.74 * (1.0 - small) * max(0.0, pulse) * sparkle(UV + vec2(0.54, 0.21));
	}
	ALBEDO = mix(tint, vec3(1.0), twinkle);
	ALPHA = fade * (glow + twinkle) * (1.0 - smoothstep(0.68,1.0,d2));
}
