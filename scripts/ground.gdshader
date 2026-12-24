shader_type spatial;
// Painted forest floor: grass in two tones with little strokes, the enemy path
// with uneven edges, and darker ground outside of the playing field.
render_mode specular_disabled;

const int MAX_POINTS = 8;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D marks : repeat_enable, filter_linear_mipmap;
uniform vec4 grass : source_color;
uniform vec4 grass_shade : source_color;
uniform vec4 stroke : source_color;
uniform vec4 outside : source_color;
uniform vec4 path : source_color;
uniform vec4 path_shade : source_color;
uniform vec4 path_edge : source_color;
uniform vec4 glow : source_color;
uniform float cracks = 0.0;          // width of glowing cracks, 0 = none
uniform float field_half_size = 10.0;
uniform float path_half_width = 0.8;
uniform vec2 path_points[MAX_POINTS];
uniform int path_count = 0;

varying vec2 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float path_distance(vec2 p) {
	float best = 1000.0;
	for (int i = 0; i < path_count - 1; i++) {
		vec2 a = path_points[i];
		vec2 along = path_points[i + 1] - a;
		float t = clamp(dot(p - a, along) / dot(along, along), 0.0, 1.0);
		best = min(best, distance(p, a + along * t));
	}
	return best;
}

void fragment() {
	vec3 large = texture(noise, ground / 26.0).rgb;
	vec3 small = texture(noise, ground / 9.0 + 0.37).rgb;
	vec3 mark = texture(marks, ground / 7.0).rgb;

	vec3 color = mix(grass_shade.rgb, grass.rgb, smoothstep(0.44, 0.5, large.r + (small.g - 0.5) * 0.12));
	color = mix(color, stroke.rgb, mark.r * 0.55);
	color = mix(color, min(grass.rgb * 1.35, vec3(1.0)), mark.g * 0.5);

	float border = max(abs(ground.x), abs(ground.y)) - field_half_size - 0.3 + (small.r - 0.5) * 2.4;
	color = mix(color, outside.rgb * (0.88 + 0.24 * small.g), smoothstep(0.0, 0.5, border));

	float d = path_distance(ground) + (small.g - 0.5) * 0.42;
	float crack = 0.0;
	if (cracks > 0.0) {
		// Only some places are cracked, and the path never is.
		float ridge = texture(noise, ground / 15.0 + 0.11).b;
		crack = smoothstep(1.0 - cracks, 1.0 - cracks * 0.5, ridge) * smoothstep(1.0, 1.4, d) * smoothstep(0.42, 0.55, large.g);
		color = mix(color, glow.rgb, crack);
	}

	vec3 trodden = mix(path.rgb, path_shade.rgb, smoothstep(0.25, 0.7, d + (large.g - 0.5) * 0.5));
	trodden = mix(trodden, path_edge.rgb, mark.b * 0.4);
	color = mix(color, path_edge.rgb, 1.0 - smoothstep(path_half_width + 0.07, path_half_width + 0.13, d));
	color = mix(color, trodden, 1.0 - smoothstep(path_half_width - 0.05, path_half_width, d));

	ALBEDO = color;
	ROUGHNESS = 1.0;
	EMISSION = glow.rgb * crack * 0.9;
}
