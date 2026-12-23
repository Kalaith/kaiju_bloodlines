shader_type spatial;
render_mode cull_back;
// Kaiju hide: element colours, belly, markings and scales in rest space.
uniform vec3 hide : source_color;
uniform vec3 belly : source_color;
uniform vec3 mark : source_color;
uniform vec3 shell : source_color;
uniform vec3 glow : source_color;
uniform int pattern = 0; // 0 stripes, 1 spots, 2 plated, 3 bands
uniform float seed = 0.0;
uniform float vein = 0.0;
varying vec3 rest;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// x: distance to the nearest cell point, y: to the edge between cells.
vec2 cells(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float first = 8.0;
	float second = 8.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 g = vec3(float(x), float(y), float(z));
		vec3 o = vec3(hash(i + g), hash(i + g + 17.3), hash(i + g + 41.7)) * 0.75;
		float d = length(g + o - f);
		if (d < first) { second = first; first = d; } else if (d < second) { second = d; }
	}
	return vec2(first, second - first);
}

void vertex() {
	rest = vec3(UV.x, UV.y, UV2.x);
}

void fragment() {
	vec3 p = vec3(abs(rest.x), rest.y, rest.z);
	float soft = UV2.y * (1.0 - COLOR.r);
	float blotch = noise(p * 2.3 + seed) * 0.6 + noise(p * 5.0 + seed) * 0.4;
	vec3 colour = hide * mix(0.8, 1.2, blotch);
	float ink = 0.0;
	if (pattern == 0) {
		float wave = sin((p.z * 7.5 - p.y * 3.0) + noise(p * 2.6 + seed) * 5.0);
		ink = smoothstep(0.35, 0.6, wave);
	} else if (pattern == 1) {
		vec2 c = cells(p * 3.6 + seed);
		ink = smoothstep(0.42, 0.34, c.x) * (0.55 + 0.45 * smoothstep(0.12, 0.2, c.x));
	} else if (pattern == 2) {
		ink = smoothstep(0.16, 0.04, cells(p * 4.2 + seed).y) * 0.85;
	} else {
		ink = smoothstep(0.1, 0.3, sin(p.y * 2.6 + p.z * 4.6 + seed)) * 0.75;
	}
	colour = mix(colour, mark, ink * 0.75 * (1.0 - soft));
	colour = mix(colour, belly * mix(0.88, 1.06, blotch), soft);
	// Belly folds.
	colour *= 1.0 - 0.22 * soft * smoothstep(0.75, 1.0, sin(p.y * 34.0 + p.z * 12.0));
	colour = mix(colour, mark, COLOR.g * 0.4);
	vec2 plates = cells(p * 5.0);
	vec3 horny = shell * mix(0.5, 1.12, smoothstep(0.02, 0.2, plates.y)) * mix(0.85, 1.1, blotch);
	colour = mix(colour, horny, COLOR.r);
	// Small scales, as a bump the light catches.
	vec2 scale = cells(p * 15.0);
	float relief = smoothstep(0.0, 0.3, scale.y);
	colour *= mix(0.84, 1.05, mix(relief, 1.0, soft * 0.6));
	float crease = mix(0.42, 1.0, smoothstep(0.1, 0.95, COLOR.b));
	ALBEDO = colour * crease;
	ROUGHNESS = mix(0.8, 0.5, relief * 0.7);
	SPECULAR = 0.35;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5);
	float crack = smoothstep(0.055, 0.01, cells(p * 2.4 + 3.1).y) * smoothstep(0.3, 0.6, noise(p * 1.9 + seed)) * (0.5 + 0.5 * noise(p * 3.0 + TIME * 0.7));
	EMISSION = glow * crack * vein * (1.0 - soft * 0.5) * 2.2 + mix(hide, glow, 0.4) * rim * 0.28 * crease;
}
