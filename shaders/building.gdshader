shader_type spatial;
// Buildings with lit windows. COLOR is the wall. INSTANCE_CUSTOM: x picks which
// windows are lit, y is 1 for parts without any, z is 1 for round ones.
// How many of its windows are lit.
uniform float lit_share = 0.34;
varying vec3 size;
varying vec3 local;
// Flat, as the hash below would blow up any interpolation error into flickering static.
varying flat vec3 pick;
varying vec3 face;

void vertex() {
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	local = VERTEX * size;
	face = NORMAL;
	pick = INSTANCE_CUSTOM.xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 wall = abs(face.x) > 0.5 ? local.zy : local.xy;
	if (pick.z > 0.5) {
		wall.x = atan(local.x, local.z) * size.x * 0.5;
	}
	// Some have small windows, others long bands of glass.
	vec2 grid = wall * mix(vec2(9.0, 8.0), vec2(3.0, 7.0), step(0.72, pick.x));
	vec2 id = floor(grid);
	vec2 f = fract(grid);
	float slim = mix(0.25, 0.08, step(0.72, pick.x));
	// Panes smaller than a pixel would sparkle as the camera moves.
	float near = 1.0 - smoothstep(0.2, 0.5, max(fwidth(grid.x), fwidth(grid.y)));
	float window = step(slim, f.x) * step(f.x, 1.0 - slim) * step(0.3, f.y) * step(f.y, 0.75) * step(abs(face.y), 0.5) * (1.0 - pick.y);
	float lit = step(1.0 - lit_share, hash(id + pick.x * 91.0 + round(face.xz) * (1.0 - pick.z) * 7.0));
	vec3 colour = COLOR.rgb * mix(0.55, 0.8, clamp(local.y + 0.5, 0.0, 1.0));
	// A ledge under the roof, and gravel on top.
	colour *= 1.0 + 0.35 * step(size.y * 0.5 - 0.035, local.y) * step(abs(face.y), 0.5) * (1.0 - pick.y);
	colour *= mix(1.0, 0.75, step(0.5, face.y) * (1.0 - pick.y));
	float glass = step(abs(face.y), 0.5) * (1.0 - pick.y);
	ALBEDO = mix(colour, vec3(0.04, 0.055, 0.09), mix(0.32 * glass, window, near));
	ROUGHNESS = mix(0.9, 0.35, window * near);
	EMISSION = mix(vec3(1.0, 0.72, 0.38), vec3(0.75, 0.88, 1.0), step(0.85, hash(id.yx + pick.x * 13.0))) * mix(0.085 * glass, window * lit, near) * 0.8;
}
