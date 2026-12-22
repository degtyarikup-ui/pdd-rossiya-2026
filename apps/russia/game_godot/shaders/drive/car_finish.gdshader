// Thin reflected layer for the garage and the player's car only. The original
// Live City material still owns all paint colours, patterns and light states.
shader_type spatial;
render_mode blend_mix, depth_draw_never, diffuse_lambert, specular_schlick_ggx;

uniform int surface_kind = 0; // shared vertex colours, Cyber body, Cyber glass
varying float glass;
varying float clearcoat;
varying float pane_height;
varying vec3 world_pos;

void vertex() {
	// build_vehicles.py: the panes have a blue vertical gradient and no paint mask.
	glass = float(surface_kind == 2 || (surface_kind == 0 && COLOR.a < 0.25
		&& COLOR.b - COLOR.r > 0.10 && COLOR.g > 0.18));
	clearcoat = float(surface_kind == 1 || (surface_kind == 0 && COLOR.a > 0.25));
	pane_height = surface_kind == 2 ? smoothstep(0.8, 1.45, VERTEX.y) : smoothstep(0.21, 0.36, COLOR.g);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 reflected = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
	float grazing = 1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0);
	float sky = smoothstep(-0.14, 0.5, reflected.y);
	sky = mix(sky, 0.13 + 0.76 * pane_height, glass);
	// A broad moving reflection follows the road, without a screen grab or cube map.
	float glint = dot(reflected, vec3(0.74, 0.42, -0.52)) + world_pos.z * 0.037;
	float band = smoothstep(0.66, 1.0, cos(glint * 4.0 + world_pos.x * 1.6 + pane_height * 1.7));
	ALBEDO = mix(vec3(0.06, 0.10, 0.17), vec3(0.62, 0.81, 0.98), sky);
	ALBEDO += vec3(0.32, 0.25, 0.17) * band;
	EMISSION = vec3(0.05, 0.085, 0.13) * (sky + band * 0.38);
	ROUGHNESS = 0.38;
	SPECULAR = 0.55;
	float edge = grazing * grazing;
	ALPHA = glass * (0.24 + 0.30 * edge + 0.15 * band) + clearcoat * (0.06 + 0.22 * edge + 0.06 * band);
}
