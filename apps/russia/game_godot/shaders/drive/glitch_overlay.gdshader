shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float clock = 0.0;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	if (strength <= 0.01) {
		discard;
	}
	vec2 uv = SCREEN_UV;
	float band = floor(uv.y * 28.0 + floor(clock * 18.0));
	float rnd = hash11(band);
	float jitter = step(0.82, rnd) * (hash11(band + 7.13) - 0.5) * 0.06 * strength;
	uv.x = clamp(uv.x + jitter, 0.0, 1.0);

	float split = (0.008 + sin(clock * 22.0) * 0.003) * strength;
	float r = texture(screen_tex, vec2(clamp(uv.x + split, 0.0, 1.0), uv.y)).r;
	float g = texture(screen_tex, uv).g;
	float b = texture(screen_tex, vec2(clamp(uv.x - split, 0.0, 1.0), uv.y)).b;

	float scan = sin(uv.y * 420.0 + clock * 40.0) * 0.06 * strength;
	vec3 col = vec3(r, g, b) - scan;
	// Subtle neon-magenta tint on edges
	float edge = smoothstep(0.32, 0.72, distance(SCREEN_UV, vec2(0.5)));
	col = mix(col, vec3(0.92, 0.18, 0.95), edge * strength * 0.34);
	COLOR = vec4(col, strength * 0.88);
}
