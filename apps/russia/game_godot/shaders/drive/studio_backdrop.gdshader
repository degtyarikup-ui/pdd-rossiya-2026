shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
uniform bool dark = false;
varying vec3 eye;
varying vec3 ray;

void vertex() {
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	ray = VERTEX - eye;
}

void fragment() {
	// The plinth has a constant radius of 2.4 in this space, at any camera distance.
	vec3 direction = normalize(ray);
	vec2 ground = eye.xz + direction.xz * eye.y / max(-direction.y, 0.02);
	float r = length(ground);
	float bounce = smoothstep(-8.0, 12.0, ground.y);
	float wash = 1.0 - smoothstep(0.0, 0.5, abs(direction.y + 0.15));
	vec3 wall = dark ? vec3(0.085, 0.105, 0.145) : vec3(0.74, 0.79, 0.87);
	vec3 softbox = dark ? vec3(0.295, 0.36, 0.465) : vec3(0.90, 0.935, 0.975);
	float light = mix(0.35 + 0.4 * bounce, wash, smoothstep(2.0, 14.0, ground.y));
	light *= 1.0 - smoothstep(0.0, 0.48, abs(direction.x - 0.07));
	float shadow = 0.32 * (1.0 - smoothstep(2.25, 2.7, r))
		+ 0.18 * (1.0 - smoothstep(2.1, 3.4, r));
	ALBEDO = mix(wall, softbox, light) * (1.0 - shadow * (dark ? 1.0 : 0.56));
}
