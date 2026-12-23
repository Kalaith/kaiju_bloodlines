shader_type spatial;
// Toy tower blocks with lit windows; INSTANCE_CUSTOM.x picks which are lit.
varying vec3 size;
varying vec3 local;
varying float pick;
varying vec3 face;

void vertex() {
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	local = VERTEX * size;
	face = NORMAL;
	pick = INSTANCE_CUSTOM.x;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 wall = abs(face.x) > 0.5 ? local.zy : local.xy;
	vec2 grid = wall * vec2(9.0, 8.0);
	vec2 id = floor(grid);
	vec2 f = fract(grid);
	float window = step(0.25, f.x) * step(f.x, 0.75) * step(0.3, f.y) * step(f.y, 0.75) * step(abs(face.y), 0.5);
	float lit = step(0.62, hash(id + pick * 91.0 + face.xz * 7.0));
	vec3 wall_colour = mix(vec3(0.10, 0.11, 0.16), vec3(0.20, 0.18, 0.22), pick);
	ALBEDO = mix(wall_colour, vec3(0.05, 0.06, 0.1), window);
	ROUGHNESS = 0.85;
	EMISSION = vec3(1.0, 0.72, 0.38) * window * lit * 0.85;
}
