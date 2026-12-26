shader_type sky;
// The sky over the city. Its foot has the colour of the haze, so that the ground
// runs into it without an edge.
uniform vec4 top : source_color;
uniform vec4 horizon : source_color;
uniform vec4 haze : source_color;
uniform vec4 below : source_color;

void sky() {
	float up = EYEDIR.y;
	vec3 colour = mix(haze.rgb, horizon.rgb, smoothstep(-0.01, 0.075, up));
	colour = mix(colour, top.rgb, 1.0 - exp(-max(up - 0.05, 0.0) * 4.2));
	COLOR = mix(colour, below.rgb, smoothstep(-0.05, -0.6, up));
}
