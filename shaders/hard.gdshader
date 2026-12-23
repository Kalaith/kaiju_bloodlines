shader_type spatial;
render_mode cull_disabled;
// Horns, plates, claws, eyes and wing skin: vertex colour, glow in alpha.
uniform float pulse = 1.0;
uniform float burn = 0.0;

void fragment() {
	vec3 colour = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = colour;
	ROUGHNESS = 0.45;
	SPECULAR = 0.4;
	// Undo the back-face flip: always light the side being looked at.
	if (dot(NORMAL, VIEW) < 0.0) {
		NORMAL = -NORMAL;
	}
	EMISSION = colour * COLOR.a * mix(1.0, 1.7, pulse) + mix(colour, vec3(1.0), 0.6) * smoothstep(0.45, 1.0, burn) * 2.2;
}
