shader_type spatial;
render_mode cull_disabled;
// Tufts of grass, swaying at their tips. INSTANCE_CUSTOM.x picks the shade.
varying float high;
varying float shade;

void vertex() {
	high = UV.y;
	shade = INSTANCE_CUSTOM.x;
	vec3 at = MODEL_MATRIX[3].xyz;
	VERTEX.x += sin(TIME * 1.6 + at.x * 0.7 + at.z * 0.5) * 0.1 * high * high;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec3 colour = mix(vec3(0.045, 0.09, 0.04), mix(vec3(0.13, 0.25, 0.08), vec3(0.3, 0.3, 0.1), shade), high);
	ALBEDO = colour;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
