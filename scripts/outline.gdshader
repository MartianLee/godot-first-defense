shader_type spatial;
// Ink line around a character: the mesh, slightly inflated, seen from the inside.
// Vertex alpha scales the width; face details have 0 and get no line.
render_mode unshaded, cull_front, shadows_disabled;

uniform vec4 ink : source_color;
uniform float width;

void vertex() {
	VERTEX += NORMAL * width * COLOR.a;
}

void fragment() {
	ALBEDO = ink.rgb;
}
