shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Something that swallows light: black, with a burning rim and slow stars turning
// inside it.
uniform vec3 rim : source_color = vec3(0.6, 0.25, 1.0);
varying vec3 local;

void vertex() {
	local = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	vec2 grid = vec2(atan(local.x, local.z) * 9.0 + TIME * 0.12, local.y * 14.0);
	vec2 cell = floor(grid);
	float star = smoothstep(0.16, 0.0, length(fract(grid) - 0.5)) * step(0.86, hash(cell));
	ALBEDO = vec3(0.012, 0.006, 0.03) + rim * (edge * 1.5 + star * 0.9 + 0.3 * smoothstep(0.12, 0.0, local.y));
}
