shader_type spatial;
// Plaza with streets fading into the haze.
// Nearer to the middle than this no lamps are lit.
uniform float clear = 6.0;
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
	// Dashes down the middle of each street, a crossing at each corner, lamplight.
	vec2 from_middle = abs(fract(p / 3.0) - 0.5) * 3.0;
	float corner = step(from_middle.x, 0.34) * step(from_middle.y, 0.34);
	vec2 dash = step(from_middle.xy, vec2(0.014)) * step(0.5, fract(p.yx * 2.5));
	colour = mix(colour, vec3(0.42, 0.4, 0.32), max(dash.x, dash.y) * (1.0 - corner) * 0.7);
	vec2 to_lamp = abs(fract(p / 3.0) - 0.5) * 3.0 - vec2(0.42);
	float lamp = exp(-dot(to_lamp, to_lamp) * 14.0) * smoothstep(clear, clear + 4.0, length(p));
	EMISSION = vec3(1.0, 0.62, 0.28) * lamp * 0.22;
	ALBEDO = colour;
	ROUGHNESS = 0.9;
}
