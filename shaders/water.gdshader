shader_type spatial;
// Harbour, lake and leak: slow bands of light over deep water. `flow` moves them.
uniform vec4 deep : source_color = vec4(0.05, 0.2, 0.28, 1.0);
uniform vec4 crest : source_color = vec4(0.45, 0.78, 0.86, 1.0);
uniform vec2 flow = vec2(0.12, 0.05);
uniform float grain = 1.0;
varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (world.xz + vec2(0.0, world.y)) / grain;
	float one = noise(p * vec2(0.9, 2.1) - flow * TIME * 4.0);
	float two = noise(p * vec2(1.7, 3.3) + 11.0 - flow * TIME * 7.0);
	float band = smoothstep(0.035, 0.0, abs(one - two));
	// Far off the bands would only shimmer.
	band *= 1.0 - smoothstep(14.0, 34.0, length(VERTEX));
	ALBEDO = mix(deep.rgb * (0.8 + 0.5 * one), crest.rgb, band * 0.55);
	ROUGHNESS = 0.25;
	METALLIC = 0.1;
	EMISSION = crest.rgb * band * 0.12;
}
