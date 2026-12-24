shader_type spatial;
// Bar over an enemy's head, always facing the camera.
render_mode unshaded, shadows_disabled, depth_test_disabled;

instance uniform float fill : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 border = vec2(0.03, 0.2);
	vec2 inner = (UV - border) / (1.0 - 2.0 * border);
	bool inside = inner.x > 0.0 && inner.x < 1.0 && inner.y > 0.0 && inner.y < 1.0;
	vec3 full = mix(vec3(0.75, 0.05, 0.04), vec3(0.16, 0.6, 0.08), smoothstep(0.25, 0.6, fill));
	ALBEDO = inside && inner.x < fill ? full : vec3(0.025, 0.012, 0.007);
}
