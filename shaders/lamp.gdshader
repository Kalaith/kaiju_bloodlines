shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Lamps. INSTANCE_CUSTOM.x is when in the beat each one lights up.
uniform vec3 colour : source_color = vec3(1.0, 0.1, 0.05);
// Blinks a second, or 0 for a steady light.
uniform float beat = 1.0;
varying flat float at;

void vertex() {
	at = INSTANCE_CUSTOM.x;
}

void fragment() {
	float on = beat == 0.0 ? 1.0 : smoothstep(0.45, 0.6, abs(fract(TIME * beat + at) * 2.0 - 1.0));
	ALBEDO = colour * mix(0.18, 2.2, on);
}
