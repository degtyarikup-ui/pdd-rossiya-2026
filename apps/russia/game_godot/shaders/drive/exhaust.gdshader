// Two plumes and their embers share one draw. Local -Z points out of the pipes.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform float spread = 0.38;
uniform float clock = 0.0;
uniform float throttle = 0.0;
uniform float hot = 0.0;
uniform float motion = 1.0;
varying float phase;
varying float ember;

void vertex() {
	float id = float(INSTANCE_ID);
	float side = mod(id, 2.0) * 2.0 - 1.0;
	vec3 axis = -normalize(MODELVIEW_MATRIX[2].xyz);
	// A ribbon turns with the exhaust but keeps a visible cross-section during a stunt.
	vec3 across = normalize(vec3(-axis.y, axis.x, 0.001));
	vec3 origin = MODELVIEW_MATRIX[3].xyz + MODELVIEW_MATRIX[0].xyz * side * spread;
	float x = UV.x * 2.0 - 1.0;
	phase = side * 3.67;
	float pulse = sin(clock * 23.0 + phase) + 0.6 * sin(clock * 39.0 + phase * 2.6);
	float reach = (1.07 + motion * (1.13 + 0.15 * pulse)) * throttle;
	ember = -1.0;
	if (INSTANCE_ID < 2) {
		float z = mix(-0.26, reach, UV.y);
		VERTEX = origin + axis * z + across * x * 0.43;
	} else {
		// Short, independently timed trails. No per-particle CPU work.
		float seed = fract(id * 0.618034);
		float life = fract(clock * (3.6 + 1.9 * seed) + id * 0.413);
		float offset = fract(id * 0.347) - 0.5;
		float z = (0.24 + life * (1.16 + 0.82 * seed)) * reach;
		float drift = life * (0.78 * offset + 0.09 * sin(id + clock * 8.0));
		float span = (0.08 + seed * 0.14) * (1.0 - 0.68 * life);
		VERTEX = origin + axis * (z + (UV.y - 0.5) * span) + across * (drift + x * 0.016);
		ember = smoothstep(0.05, 0.27, life) * (1.0 - smoothstep(0.28, 0.91, life)) * seed;
	}
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	if (ember >= 0.0) {
		ALBEDO = mix(vec3(0.20, 0.70, 1.0), vec3(1.0, 0.42, 0.08), hot);
		ALPHA = ember * throttle * (1.0 - x*x) * (1.0 - abs(UV.y * 2.0 - 1.0));
	} else {
		float t = (UV.y - 0.10) / 0.90;
		float u = max(t, 0.0);
		float wave = u * 20.0 - clock * 35.0 + phase;
		float drift = sin(wave * 0.72) * 0.088 + sin(wave * 1.31) * 0.055;
		float flow = x + drift * u;
		float r = abs(flow);
		float flutter = sin(wave + flow * 5.0) * 0.08 + sin(wave * 1.84 - flow * 11.0) * 0.05;
		float width = (0.29 + 0.15 * smoothstep(0.0, 0.16, u)) * (1.0 - u);
		width += (0.028 + u * 0.10) * sin(wave * 1.1) * (1.0 - u);
		float heat = 1.0 - smoothstep(-0.14, 0.15, r - width + flutter * (0.36 + u));
		float core = (1.0 - smoothstep(0.01, 0.23, r + u * 0.30 + flutter * 0.5));
		float halo = exp2(-5.8 * x*x - 4.0 * u);
		float tip = 1.0 - smoothstep(0.51, 1.0, u + flutter);
		float throat = smoothstep(-0.09, 0.015, t);
		vec3 fuel = mix(vec3(0.035, 0.51, 1.0), vec3(1.0, 0.23, 0.025), hot);
		vec3 tail = mix(vec3(0.22, 0.075, 1.0), vec3(1.0, 0.065, 0.008), hot);
		vec3 fire = mix(fuel, tail, smoothstep(0.26, 0.90, u + flutter));
		vec3 inner = mix(vec3(0.47, 0.99, 1.0), vec3(1.0, 0.88, 0.39), hot);
		vec3 flame = fire * (1.06 * heat + 0.33 * halo) + inner * core * 1.3;
		// Blue-white ignition at the exhaust lip.
		float ignition = exp2(-18.0 * x*x - 165.0 * t*t);
		ALBEDO = flame * throat * tip + ignition * vec3(0.51, 0.90, 1.65);
		ALPHA = throttle * smoothstep(-0.10, -0.025, t) * (1.0 - smoothstep(0.93, 1.0, u));
	}
}
