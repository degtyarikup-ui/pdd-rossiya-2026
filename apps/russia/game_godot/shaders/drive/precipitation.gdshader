// Live City's MultiMesh rain layout, wrapped in road space as the car passes.
// Each layer is one draw. Falling distance is integrated even as wind speed changes.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform int kind = 0; // rain, snow, leaves
uniform float fall = 0.0;
uniform float clock = 0.0;
uniform float amount = 1.0;
varying vec4 tint;

void vertex() {
	vec3 seed = INSTANCE_CUSTOM.rgb;
	float z = mod(seed.z * 58.0 - MODEL_MATRIX[3].z, 58.0) - 6.0;
	float y = mod(seed.y * 16.0 - fall * (0.78 + 0.42 * seed.r), 16.0);
	float x = (seed.x - 0.5) * 31.0;
	float phase = seed.z * 43.0 + clock * (1.3 + seed.y);
	float fade = smoothstep(-6.0, 1.5, z) * (1.0 - smoothstep(30.0, 52.0, z));
	fade *= smoothstep(0.0, 0.75, y) * clamp(amount, 0.0, 1.0);
	vec2 local = VERTEX.xy * (0.68 + seed.y * 0.55);
	if (kind == 0) {
		local.x += local.y * 0.09;
		tint = vec4(0.77, 0.87, 1.0, 0.43 * fade);
	} else {
		x += sin(phase) * 1.6;
		y += 0.32 * sin(phase * 1.35);
		if (kind == 1) {
			tint = vec4(0.94, 0.98, 1.0, 0.90 * fade);
		} else {
			local.x *= 0.28 + 0.72 * abs(cos(phase));
			float angle = phase * 1.6;
			local = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * local;
			vec3 leaf = mix(vec3(0.90, 0.28, 0.04), vec3(1.0, 0.78, 0.16), seed.y);
			tint = vec4(leaf, 0.92 * fade);
		}
	}
	VERTEX = vec3(x, y, z) + vec3(local, 0.0);
}

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float mask;
	if (kind == 0) {
		mask = (1.0 - p.y * p.y) * (1.0 - p.x * p.x);
	} else if (kind == 1) {
		mask = 1.0 - smoothstep(0.15, 1.0, dot(p, p));
	} else {
		mask = 1.0 - smoothstep(0.78, 1.0, p.x + pow(p.y, 1.6));
	}
	ALBEDO = tint.rgb;
	ALPHA = tint.a * mask;
}
