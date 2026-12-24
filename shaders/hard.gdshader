shader_type spatial;
render_mode cull_disabled;
// Horns, plates, claws, eyes and wing skin: vertex colour, glow in alpha.
uniform float pulse = 1.0;
uniform float burn = 0.0;

void fragment() {
	vec3 colour = pow(COLOR.rgb, vec3(2.2));
	// Growth rings round a horn, worn smooth toward its tip and lost far away.
	float ring = UV.x * 5.0;
	float ridged = clamp(UV.y, 0.0, 1.5) * smoothstep(2.0, 0.6, fwidth(ring));
	float groove = pow(0.5 + 0.5 * sin(ring + 0.8 * sin(ring * 0.37)), 3.0);
	colour *= 1.0 - 0.42 * groove * ridged;
	ALBEDO = colour;
	float wet = step(UV.y, -0.5);
	ROUGHNESS = mix(0.45 + 0.25 * groove * ridged, 0.14, wet);
	SPECULAR = mix(0.4, 0.55, wet);
	// Undo the back-face flip: always light the side being looked at.
	if (dot(NORMAL, VIEW) < 0.0) {
		NORMAL = -NORMAL;
	}
	EMISSION = colour * COLOR.a * mix(1.0, 1.7, pulse) + mix(colour, vec3(1.0), 0.6) * smoothstep(0.45, 1.0, burn) * 2.2;
}
