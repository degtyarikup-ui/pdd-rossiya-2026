// View-facing slice through the cone. The Y axis joins the actual lamp to
// the spot, so the beam stays attached even as the helicopter banks.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform float alert = 0.0;
uniform float radius = 2.25;
varying vec2 local;

void vertex() {
	vec3 axis = MODELVIEW_MATRIX[1].xyz;
	vec3 across = normalize(vec3(-axis.y, axis.x, 0.0001));
	local = vec2(VERTEX.x, 0.5 - VERTEX.y);
	VERTEX = MODELVIEW_MATRIX[3].xyz + axis * VERTEX.y + across * VERTEX.x;
}

void fragment() {
	float t = local.y;
	float x = local.x / mix(0.33, radius, t);
	float density = (1.0 - smoothstep(0.32, 1.06, abs(x))) * (0.32 - t * 0.135);
	density += 0.10 * exp2(-x*x * 1.9) * (1.0 - 0.52 * t);
	float flare = exp2(-local.x * local.x * 3.2 - t * t * 142.0);
	ALBEDO = mix(vec3(0.83, 0.92, 1.0), vec3(1.0, 0.38, 0.14), alert * t);
	ALPHA = (density + flare * 0.55) * (1.0 - smoothstep(0.94, 1.0, t));
}
