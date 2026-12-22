shader_type sky;

uniform vec3 zenith_color : source_color;
uniform vec3 horizon_color : source_color;
uniform vec3 mid_sky_color : source_color;
uniform float vice_sun = 0.0;
uniform float twilight = 0.0;
uniform float night = 0.0;
uniform float overcast = 0.0;
uniform float cloud_coverage = 0.45;
uniform float clock = 0.0;
uniform sampler2D cloud_texture : filter_linear_mipmap, repeat_enable;

void sky() {
	vec3 d = normalize(EYEDIR);
	float up = max(d.y, 0.0);
	float warm = max(twilight, vice_sun);
	vec3 base = mix(horizon_color, zenith_color, 1.0 - exp(-up * 5.8));
	vec3 middle = mix(vec3(0.94, 0.55, 0.51), mid_sky_color, vice_sun);
	vec3 evening = mix(horizon_color, middle, smoothstep(0.0, 0.13, up));
	evening = mix(evening, zenith_color, smoothstep(0.08, 0.34, up));
	base = mix(base, evening, warm);

	// A broad wash of light on the sunward side. Only the two sunsets have a low sun.
	vec3 sun = normalize(mix(vec3(0.12, 0.115, 1.0), vec3(-0.024, 0.12, 1.0), vice_sun));
	float angle = length(d - sun);
	float daylight = (1.0 - night) * (1.0 - overcast);
	base += vec3(0.28, 0.16, 0.055) * exp(-length(d - normalize(vec3(0.32, 0.24, 1.0))) * 5.0) * daylight;
	base += vec3(0.46, 0.31, 0.115) * exp(-angle * 6.4) * warm;
	if (night > 0.001 && up > 0.0) {
		float moon = length(d - normalize(vec3(-0.13, 0.17, 1.0)));
		vec2 cell = d.xy * 94.0;
		float seed = fract(sin(dot(floor(cell), vec2(127.1, 311.7))) * 43758.5453);
		float star = step(0.952, seed) * (1.0 - smoothstep(0.02, 0.15, length(fract(cell) - 0.5)));
		base += night * (1.0 - overcast) * vec3(0.62, 0.77, 1.0) * (star * smoothstep(0.08, 0.25, up) * 0.53 + exp(-moon * 11.0) * 0.48);
		base = mix(base, vec3(0.94, 0.97, 1.0), (1.0 - smoothstep(0.021, 0.024, moon)) * night * (1.0 - overcast));
	}

	// Shared Live City cloud map. Two scales drift at different speeds.
	vec2 uv = d.xz / (up + 0.28) * 0.39;
	vec2 drift = clock * vec2(0.0028, 0.0009);
	float body = texture(cloud_texture, uv + drift).r;
	float detail = texture(cloud_texture, uv * 2.35 + drift * 1.55 + vec2(0.24, 0.58)).r;
	float density = body * 0.82 + detail * 0.18;
	float edge = mix(0.65, 0.33, cloud_coverage);
	float opacity = smoothstep(edge - 0.03, edge + 0.14, density) * smoothstep(0.015, 0.14, up);
	vec3 shade = mix(vec3(0.70, 0.82, 0.95), vec3(0.68, 0.38, 0.57), warm);
	vec3 rim = mix(vec3(1.0, 0.99, 0.94), vec3(1.0, 0.83, 0.65), warm);
	vec3 cloud = mix(shade, rim, smoothstep(edge + 0.02, edge + 0.24, density));
	cloud = mix(cloud, mix(vec3(0.43, 0.52, 0.65), vec3(0.82, 0.87, 0.92), detail), overcast * 0.87);
	cloud = mix(cloud, mix(vec3(0.12, 0.17, 0.30), vec3(0.31, 0.35, 0.55), body), night);
	base = mix(base, cloud, opacity * mix(0.89, 0.52, night));
	if (warm > 0.001) {
		float radius = mix(0.031, 0.076, vice_sun);
		float disc = 1.0 - smoothstep(radius - 0.002, radius + 0.002, angle);
		float stripes = smoothstep(0.55, 0.65, fract((up - 0.03) * 44.0)) * (1.0 - smoothstep(0.055, 0.12, up));
		vec3 colour = mix(vec3(1.0, 0.54, 0.33), vec3(1.0, 0.97, 0.69), smoothstep(0.03, 0.165, up));
		base = mix(base, colour, warm * disc * (1.0 - stripes * vice_sun) * (1.0 - opacity * 0.32));
	}
	COLOR = base;
}
