shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform float spread = 0.38;
uniform float throttle = 0.0;
uniform float hot = 0.0;

varying vec2 p;

void vertex() {
	p = VERTEX.xz;
}

void fragment() {
	float x = abs(p.x) - spread;
	float z = 1.45 - p.y;
	float width = 3.9 + 5.5 * (1.0 - smoothstep(0.0, 0.6, abs(z - 0.60)));
	float direct = exp2(-width * x*x - 1.6 * (z - 0.56) * (z - 0.56));
	float haze = exp2(-1.9 * p.x*p.x - 0.56 * p.y*p.y);
	ALBEDO = mix(vec3(0.035, 0.47, 1.0), vec3(1.0, 0.22, 0.035), hot);
	ALPHA = throttle * (direct * 0.40 + haze * 0.19);
}
