shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform bool dark = false;
varying vec3 local;
varying float lid;

void vertex() {
	local = VERTEX;
	lid = NORMAL.y;
}

void fragment() {
	vec3 satin = dark ? vec3(0.28, 0.325, 0.40) : vec3(0.71, 0.74, 0.775);
	float r = length(local.xz);
	if (lid > 0.5) {
		float lip = smoothstep(0.977, 0.996, r);
		ALBEDO = satin * (0.56 - 0.09 * r + 0.13 * lip);
		// Retain a soft face under the road sun's directional shadow.
		EMISSION = satin * (dark ? 0.51 : 0.74);
	} else {
		float key = 1.0 - smoothstep(0.0, 0.46, abs(local.x - 0.45));
		float bevel = smoothstep(0.05, 0.09, local.y);
		ALBEDO = satin * (0.5 + 0.28 * key + 0.4 * bevel);
		EMISSION = satin * (dark ? 0.085 : 0.61);
	}
}
