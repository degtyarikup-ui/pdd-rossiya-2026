shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;

uniform float strength : hint_range(0.0, 1.0) = 1.0;

// The quad follows the lens, with half a metre for the fringe on each edge.
varying vec2 local;
varying vec2 axis;

void vertex() {
	local = VERTEX.xy;
	vec2 half_lens = abs(local) - vec2(0.5);
	axis = (half_lens - min(half_lens.x, half_lens.y)) * 0.78;
}

void fragment() {
	// Distance to the luminous strip, vertical on the Mini and horizontal elsewhere.
	vec2 delta = max(abs(local) - axis, vec2(0.0));
	float d2 = dot(delta, delta);
	float core = exp2(-d2 * 360.0);
	float spill = (1.0 - smoothstep(0.05, 0.23, d2)) / (1.0 + 65.0 * d2);
	// Ordinary alpha blending preserves red even on blue or white bodywork.
	ALBEDO = mix(vec3(1.0, 0.035, 0.015), vec3(1.0, 0.78, 0.69), core);
	ALPHA = strength * min(1.0, 0.95 * spill + 0.3 * core);
}
