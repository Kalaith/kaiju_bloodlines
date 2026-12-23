shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform float width = 0.012;
uniform vec3 ink : source_color = vec3(0.03, 0.025, 0.05);

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = ink;
}
