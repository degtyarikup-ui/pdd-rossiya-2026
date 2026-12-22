shader_type canvas_item;

// The pad occupies the full height of its atlas row. Reveal its enamel from the bottom.
uniform float charge : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float level = smoothstep(0.0, 0.025, UV.y - (1.0 - charge));
	float grey = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	vec3 idle = vec3(0.77, 0.84, 0.97) * grey;
	COLOR.rgb = mix(idle, COLOR.rgb, level);
}
