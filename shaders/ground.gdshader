shader_type spatial;
// Plaza with streets fading into the haze.
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	vec2 street = abs(fract(p / 3.0) - 0.5);
	float road = 1.0 - smoothstep(0.09, 0.11, min(street.x, street.y));
	vec2 slab = abs(fract(p * 1.2) - 0.5);
	float joint = smoothstep(0.47, 0.49, max(slab.x, slab.y));
	vec3 colour = mix(vec3(0.085, 0.10, 0.13), vec3(0.04, 0.048, 0.068), road);
	colour *= 1.0 - 0.3 * joint * (1.0 - road);
	ALBEDO = colour;
	ROUGHNESS = 0.9;
}
