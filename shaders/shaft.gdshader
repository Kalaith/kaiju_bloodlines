shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// A shaft of light: strongest through the middle, nothing at its sides.
uniform vec3 colour : source_color = vec3(1.0);
uniform float strength = 0.0;

void fragment() {
	float through = pow(clamp(abs(dot(normalize(NORMAL.xz), normalize(VIEW.xz))), 0.0, 1.0), 2.5);
	ALBEDO = mix(colour, vec3(1.0), 0.3 * through);
	ALPHA = through * strength;
}
