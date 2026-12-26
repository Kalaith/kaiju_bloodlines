shader_type spatial;
// A district's landmark, all of it one mesh. COLOR is the paint, UV the surface in
// lengths, UV2.x how it shines and UV2.y its pattern: 0 plain, 1 windows, 2 courses of
// brick or stone, 3 ribbed sheet. Patterns melt into plain paint far away.
void fragment() {
	vec3 paint = pow(COLOR.rgb, vec3(2.2));
	float near = 1.0 - smoothstep(0.35, 0.9, max(fwidth(UV.x), fwidth(UV.y)) * 9.0);
	float light = UV2.x;
	vec3 glow = vec3(0.0);
	if (UV2.y > 2.5) {
		paint *= mix(1.0, 0.78 + 0.32 * smoothstep(0.2, 0.8, abs(fract(UV.x * 7.0) - 0.5) * 2.0), near);
	} else if (UV2.y > 1.5) {
		vec2 brick = UV * vec2(5.0, 9.0);
		brick.x += 0.5 * mod(floor(brick.y), 2.0);
		vec2 gap = step(vec2(0.07, 0.13), fract(brick));
		paint *= mix(0.9, mix(0.55, 1.0, gap.x * gap.y), near);
	} else if (UV2.y > 0.5) {
		vec2 pane = UV * vec2(6.0, 5.0);
		vec2 f = fract(pane);
		float glass = step(0.14, f.x) * step(0.22, f.y);
		float lit = step(0.8, fract(sin(dot(floor(pane), vec2(127.1, 311.7))) * 43758.5453));
		paint = mix(paint * 0.78, mix(paint * 0.8, paint * 0.62 + vec3(0.0, 0.012, 0.03), glass), near);
		glow = vec3(1.0, 0.72, 0.38) * glass * lit * near * 0.5;
	}
	// A shade cooler and quieter than anything alive.
	ALBEDO = mix(paint, vec3(dot(paint, vec3(0.3, 0.55, 0.15))) * vec3(0.8, 0.95, 1.2), 0.22) * 1.15;
	EMISSION = paint * light + glow;
	ROUGHNESS = 0.85;
}
