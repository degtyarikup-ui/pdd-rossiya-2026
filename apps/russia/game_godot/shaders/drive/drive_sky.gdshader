shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.08, 0.34, 0.68);
uniform vec3 horizon_color : source_color = vec3(0.48, 0.70, 0.88);
uniform vec3 mid_sky_color : source_color = vec3(0.95, 0.36, 0.61);
uniform float vice_sun : hint_range(0.0, 1.0) = 0.0;
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.50;
uniform float cloud_speed = 0.003;
uniform sampler2D cloud_texture : filter_linear_mipmap, repeat_enable;

void sky() {
	vec3 d = normalize(EYEDIR);
	float up = clamp(d.y, 0.0, 1.0);

	// Standard sky gradient
	vec3 base_sky = mix(horizon_color, zenith_color, pow(up, 0.45));

	// Rich 3-band Miami Vice City sunset gradient tuned for vertical 9:16 road camera (d.y 0.0..0.32)
	if (vice_sun > 0.01) {
		float b1 = smoothstep(0.0, 0.11, up);
		float b2 = smoothstep(0.09, 0.28, up);
		vec3 vc_sky = mix(horizon_color, mid_sky_color, b1);
		vc_sky = mix(vc_sky, zenith_color, b2);

		vec3 sun_dir = normalize(vec3(-0.02, 0.115, 1.0));
		float ang = acos(clamp(dot(d, sun_dir), -1.0, 1.0));
		float halo = exp(-ang * 5.6) * 0.65;
		float disc = smoothstep(0.088, 0.075, ang);
		float stripes = 1.0 - step(0.60, fract((d.y - 0.03) * 44.0)) * smoothstep(0.115, 0.055, d.y) * 0.85;
		vec3 sun_disc_col = mix(vec3(1.0, 0.36, 0.54), vec3(1.0, 0.90, 0.44), smoothstep(0.04, 0.16, d.y));
		vc_sky += vec3(1.0, 0.58, 0.36) * halo;
		vc_sky = mix(vc_sky, sun_disc_col, disc * stripes * 0.98);

		base_sky = mix(base_sky, vc_sky, vice_sun);
	}

	if (d.y > 0.01) {
		// Dome UV projection: natural perspective curvature
		vec2 uv = (d.xz / max(d.y + 0.25, 0.16)) * 0.55 + vec2(TIME * cloud_speed, TIME * cloud_speed * 0.35);

		// Sampled cloud texture: primary body + fine fractal edge detail
		float c1 = texture(cloud_texture, uv).r;
		float c2 = texture(cloud_texture, uv * 2.6 + vec2(0.24, 0.58)).r;
		float density = c1 + (c2 - 0.5) * 0.32;

		// Defined fluffy cumulus puffs with smooth horizon fade
		float horizon_fade = smoothstep(0.02, 0.14, d.y);
		float threshold = mix(0.58, 0.36, cloud_coverage);
		float puffs = smoothstep(threshold, threshold + 0.13, density) * horizon_fade;

		// Natural lighting: crisp sunlit white tops by day, soft moonlit indigo at night, warm sunset in Vice City
		float night_amt = (1.0 - smoothstep(0.08, 0.35, dot(zenith_color, vec3(0.299, 0.587, 0.114)))) * (1.0 - vice_sun);
		vec3 sky_col = base_sky;
		if (night_amt > 0.05) {
			// Soft glowing moon disc + halo and subtle twinkling starfield on night sky
			vec3 moon_dir = normalize(vec3(0.24, 0.23, 1.0));
			float mang = acos(clamp(dot(d, moon_dir), -1.0, 1.0));
			float m_halo = exp(-mang * 10.0) * 0.42;
			float m_disc = smoothstep(0.036, 0.028, mang);
			vec2 s_uv = floor(d.xz / max(d.y + 0.15, 0.18) * 140.0);
			float s_hash = fract(sin(dot(s_uv, vec2(127.1, 311.7))) * 43758.5453);
			float twinkle = 0.65 + 0.35 * sin(TIME * 2.2 + s_hash * 30.0);
			float star = step(0.992, s_hash) * smoothstep(0.06, 0.22, d.y) * twinkle;
			sky_col += vec3(0.75, 0.86, 1.0) * star * 0.85 * night_amt;
			sky_col += vec3(0.62, 0.78, 1.0) * m_halo * night_amt;
			sky_col = mix(sky_col, vec3(0.96, 0.98, 1.0), m_disc * 0.95 * night_amt);
		}
		vec3 day_sun = vec3(0.98, 0.98, 1.0);
		vec3 day_shadow = mix(horizon_color, vec3(0.72, 0.80, 0.90), 0.65);
		vec3 cloud_sun = mix(mix(day_sun, vec3(0.20, 0.26, 0.44), night_amt), vec3(1.0, 0.86, 0.74), vice_sun);
		vec3 cloud_shadow = mix(mix(day_shadow, vec3(0.05, 0.07, 0.16), night_amt), vec3(0.56, 0.28, 0.52), vice_sun);
		vec3 cloud_col = mix(cloud_shadow, cloud_sun, smoothstep(threshold + 0.02, threshold + 0.14, density));

		COLOR = mix(sky_col, cloud_col, puffs * mix(0.92, 0.78, vice_sun) * mix(1.0, 0.55, night_amt));
	} else {
		COLOR = horizon_color;
	}
}
