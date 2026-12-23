// Static world: roads, verges, buildings, trees, street furniture.
// Port of the WebView game's road-materials.js patch: a neutral detail map
// (0.5 = keep the colour) per surface kind, R = detail on top faces,
// B = detail on vertical faces, G = coarse variation (macro).
//   COLOR.rgb = colour (sRGB); COLOR.a = 1 -> takes the instance tint
//   (MultiMesh custom data rgb: season colour, facade colour); 0.5 -> roof:
//   turns to snow_color by custom data a (winter = 1)
//   UV  = detail coordinates (metres / tile)
//   UV2 = (kind layer + 1, vertical face 0/1); layer 0 = plain colour
shader_type spatial;
// cull_disabled: the game draws many road polygons double-sided (their
// winding is arbitrary); a one-sided material made patches of asphalt vanish.
render_mode diffuse_lambert, specular_disabled, cull_disabled;

uniform sampler2DArray detail : repeat_enable, filter_linear_mipmap;
uniform float macro[24];
uniform float macro_scale[24];
uniform float gain[24];               // contrast of the detail per kind: the maps are very quiet (about +-3 %)
uniform float detail_texels[24];      // feature density: grain 256, broad window frames 16
uniform vec2 detail_fade = vec2(180.0, 450.0);  // metres: the grain fades to a flat tone with distance, where it would only shimmer
uniform vec3 plain_tint = vec3(1.0);   // tint of a non-instanced mesh (roads)
uniform float plain_snow = 0.0;
#include "res://shaders/seasonal_paint.gdshaderinc"

uniform float road_half = 6.6;
uniform float asphalt_layer = -1.0;
uniform float pavement_layer = -1.0;
uniform float window_layer = -1.0;
uniform float night = 0.0;
uniform float twilight = 0.0;
uniform float lamps = 0.0;
uniform float tunnel = 0.0;
uniform float clock = 0.0;
uniform vec3 sky_tint : source_color;
uniform float texture_periods[24];
uniform float wetness = 0.0;
uniform float grass_layer = -1.0;
uniform float vice_sand : hint_range(0.0, 1.0) = 0.0;
uniform vec3 sand_color : source_color = vec3(0.76, 0.60, 0.42);
varying vec3 surface_position;
varying float pane;
varying vec3 tint;
varying float snow;
varying float up;

void vertex() {
	surface_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (abs(UV2.x - foliage_layer) < 0.25) {
		// Phase belongs to the tree, so neighbouring crowns sway independently.
		float phase = dot(MODEL_MATRIX[3].xz, vec2(0.41, 0.78));
		float gust = sin(clock * 1.7 + phase) + 0.38 * sin(3.8 * clock + VERTEX.y);
		VERTEX.x += gust * 0.085 * smoothstep(0.9, 5.0, VERTEX.y);
	}
	// Each window has a baked shade. An instance offset varies the lit rooms by building.
	pane = fract(COLOR.r * 43.7 + dot(MODEL_MATRIX[3].xz, vec2(0.381, 0.137)));
	up = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
	tint = INSTANCE_CUSTOM.rgb;
	snow = INSTANCE_CUSTOM.a > 0.0001 ? INSTANCE_CUSTOM.a : plain_snow;
}

void fragment() {
	vec3 t = tint;
	float s = snow;
	// Non-instanced meshes read zero custom data.
	if (t.r + t.g + t.b <= 0.0) {
		t = plain_tint;
		s = plain_snow;
	}
	vec3 base = seasonal_colour(COLOR, t, s, up, UV2.x);
	int layer = int(UV2.x + 0.5) - 1;
	if (vice_sand > 0.001 && abs(float(layer + 1) - grass_layer) < 0.25) {
		base = mix(base, sand_color, vice_sand);
	}
	vec2 detail_uv = UV;
	vec3 light = vec3(0.0);
	if (layer >= 0) {
		bool asphalt = abs(UV2.x - asphalt_layer) < 0.25;
		if (asphalt || abs(UV2.x - pavement_layer) < 0.25) {
			detail_uv = surface_position.xz / texture_periods[layer];
		}
		float side = step(0.5, UV2.y);
		vec4 d = texture(detail, vec3(detail_uv, float(layer)));
		float g = gain[layer];
		float fine = 0.5 + (mix(d.r, d.b, side) - 0.5) * g;
		float large = 0.5 + (mix(texture(detail, vec3(detail_uv * macro_scale[layer] + vec2(0.31, 0.17), float(layer))).g, 0.5, side) - 0.5) * g;
		// Far away a texel is smaller than a pixel: the detail flickers as the camera moves. It is faded.
		// Anti-shimmer: how many effective detail texels fall into one screen
		// pixel. Where a texel is smaller than a pixel the detail cannot be shown, only flicker
		// (tile joints, grass blades): it fades to the flat tone. Works at any distance and angle.
		float texels = max(length(dFdx(detail_uv)), length(dFdy(detail_uv))) * detail_texels[layer];
		// The coarse variation (macro, metres-wide patches) is sampled at macro_scale and stays
		// visible: it is larger than a pixel, so it gives the surface life without shimmer.
		float far = max(smoothstep(3.0, 10.0, texels), smoothstep(detail_fade.x, detail_fade.y, -VERTEX.z));
		float far_large = smoothstep(3.0, 10.0, texels * macro_scale[layer]);
		fine = mix(fine, 0.5, far);
		large = mix(large, 0.5, far_large);
		base *= mix(1.0, fine * 2.0 * (1.0 + (large * 2.0 - 1.0) * macro[layer]), clamp(1.0 + UV2.y, 0.0, 1.0));
		if (abs(UV2.x - window_layer) < 0.25) {
			// Illuminate the actual glass in the Live City facade map, keeping its frame dark.
			float glass = 1.0 - smoothstep(0.43, 0.66, d.r);
			float lit = smoothstep(0.54, 0.69, pane) * glass * lamps;
			light = lit * mix(vec3(0.34, 0.57, 0.80), vec3(1.0, 0.68, 0.34), step(0.18, fract(pane * 7.3)));
			light *= (0.44 + 0.39 * fract(pane * 12.0)) * (1.0 - far * 0.7);
		}
		if (asphalt) {
			// Soft darkening near the kerb and subtle tyre wear in each lane.
			float lateral = abs(surface_position.x);
			float kerb = smoothstep(road_half - 0.8, road_half, lateral);
			float wheel = abs(abs(mod(surface_position.x, 3.2) - 1.6) - 0.81);
			float tracks = (1.0 - smoothstep(0.02, 0.42, wheel)) * (1.0 - smoothstep(16.0, 70.0, -VERTEX.z));
			base *= 1.0 - 0.07 * tracks - 0.21 * kerb;
			float rail = exp(-abs(road_half - lateral) * 1.7);
			vec3 edge = mix(vec3(0.018, 0.16, 0.29), vec3(0.45, 0.055, 0.19), vice_sand * step(0.0, surface_position.x));
			light += rail * edge * max(night, vice_sand) * (1.0 - tunnel);
			if (tunnel > 0.001) {
				// Strong warm overhead lamp pools spaced every 15m matching arched ribs
				float pool = 0.5 + 0.5 * cos((surface_position.z - 6.0) * 0.418879);
				float lane_hi = exp(-abs(surface_position.x - 3.6) * 0.32) + exp(-abs(surface_position.x + 3.6) * 0.32);
				light += tunnel * vec3(0.18, 0.15, 0.105) * (0.30 + 0.70 * pool) * (0.65 + 0.45 * lane_hi) * (1.0 - kerb * 0.6);
				// Subtle orange safety curb reflection inside tunnel
				light += tunnel * vec3(0.16, 0.09, 0.02) * exp(-abs(road_half - lateral) * 3.8);
			}
			// Winter snow frost accumulation along outer road shoulders (never inside tunnel!)
			if (s > 0.01 && tunnel < 0.5) {
				float frost = smoothstep(road_half - 1.15, road_half - 0.05, lateral);
				float clump = 0.65 + 0.35 * sin(surface_position.z * 0.27 + surface_position.x * 1.1);
				base = mix(base, vec3(0.84, 0.89, 0.94), frost * clump * s * 0.78);
			}
			if (wetness > 0.001) {
				vec3 ray = surface_position - CAMERA_POSITION_WORLD;
				float sheen = 1.0 - smoothstep(0.06, 1.0, -normalize(ray).y);
				float rough = clamp(0.5 + (large - 0.5) * 4.0 + (fine - 0.5) * 1.5, 0.15, 1.0);
				base *= 1.0 - wetness * 0.38;
				light += wetness * sky_tint * (0.09 + 0.29 * sheen) * (0.54 + 0.66 * rough);
				// Reflect the staggered 5.16 m lamps in road space, broken up by asphalt grain.
				vec2 hit = surface_position.xz + ray.xz * (5.16 / max(CAMERA_POSITION_WORLD.y, 1.0));
				float offset = hit.x > 0.0 ? 30.0 : 10.0;
				float dz = mod(hit.y - offset + 20.0, 40.0) - 20.0;
				float dx = abs(hit.x) - (road_half - 0.33) + (rough - 0.5) * 1.2;
				float glint = exp2(-dx * dx * 1.55 - dz * dz * 0.012);
				light += lamps * wetness * vec3(0.73, 0.45, 0.20) * glint * rough;
			}
			light += vec3(0.24, 0.13, 0.065) * twilight * smoothstep(0.28, 0.95, VIEW.z) * (1.0 - kerb) * 0.32;
		}
	} else if (surface_position.y < 0.06 && COLOR.r > 0.8) {
		// Retroreflective road paint remains legible at night.
		light += COLOR.rgb * (0.33 * night + 0.11 * tunnel);
	}
	EMISSION = light;
	ALBEDO = clamp(base, 0.0, 1.0);
	ROUGHNESS = mix(0.9, 0.35, wetness);
}
