shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform float clock = 0.0;
uniform float strength = 1.0;
uniform float impact = 0.0;
uniform float rounding = 0.13;

varying vec2 lattice;
varying float sweep;

void vertex() {
	// Equal-area projection centred on the chase view. The grid is attached
	// to the shell, without a UV seam or a pinched pole above the roof.
	vec3 n = VERTEX;
	vec2 plane = vec2(n.x, dot(n.yz, vec2(0.72, 0.694)));
	float depth = dot(n.yz, vec2(0.694, -0.72));
	lattice = 5.32 * plane * inversesqrt(max(0.20, 1.0 + depth));
	sweep = fract(clock * 0.37);

	// Broaden the shoulders for the larger cars.
	vec3 square = VERTEX * VERTEX;
	VERTEX *= 1.0 + rounding * (1.0 - square);
	NORMAL = normalize(NORMAL / (1.0 + rounding * (1.0 - 3.0 * square)));
}

vec2 hex_offset(vec2 p) {
	const vec2 pitch = vec2(1.0, 1.7320508);
	vec2 a = mod(p, pitch) - 0.5 * pitch;
	vec2 b = mod(p + 0.5 * pitch, pitch) - 0.5 * pitch;
	return dot(a,a) < dot(b,b) ? a : b;
}

void fragment() {
	vec2 local = hex_offset(lattice);
	vec2 cell = lattice - local;
	vec2 q = abs(local);
	float dist = 0.5 - max(q.x, dot(q, vec2(0.5, 0.8660254)));
	float aa = clamp(0.5 * length(fwidth(lattice)), 0.008, 0.12);
	float line = 1.0 - smoothstep(0.023 - aa, 0.023 + aa, dist);
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = 1.0 - smoothstep(0.12, 0.76, facing);
	float lip = 1.0 - smoothstep(0.08, 0.26, facing);
	// Fade over the car, including the high roof of the SUV.
	float field = smoothstep(1.94, 3.61, length(lattice));
	float row = cell.y + 0.36 * abs(cell.x);
	float pulse = 1.0 - smoothstep(0.15, 1.6, abs(row - 7.0 + 14.0 * sweep));
	float wave = (1.0 - smoothstep(0.4, 2.6, abs(row + 5.0 - 10.0 * impact))) * step(0.001, impact);
	float energy = field * (0.53 + 0.22 * pulse);
	float edge = line * (energy + wave * 0.60);
	float charge = field * (0.04 + pulse * 0.20);
	vec3 blue = mix(vec3(0.015, 0.28, 0.95), vec3(0.035, 0.66, 1.0), rim * 0.66 + pulse * 0.28);
	float frost = min(1.0, edge * 1.26 + lip * 0.82 + wave * 0.55);
	ALBEDO = mix(blue, vec3(0.82, 0.99, 1.0), frost);
	ALPHA = strength * min(1.0, 0.018 + rim * 0.54 + lip * 0.42 + charge + edge + wave * 0.46);
}
