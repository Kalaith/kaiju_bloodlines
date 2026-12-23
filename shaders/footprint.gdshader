shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled, unshaded;
// A three-toed print that fades. INSTANCE_CUSTOM: x when it was made, y how deep.
uniform float now = 0.0;
varying float made;
varying float deep;

void vertex() {
	made = INSTANCE_CUSTOM.x;
	deep = INSTANCE_CUSTOM.y;
}

float blob(vec2 p, vec2 at, vec2 size) {
	return smoothstep(1.0, 0.7, length((p - at) / size));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float print = blob(p, vec2(0.0, -0.35), vec2(0.42, 0.45));
	print = max(print, blob(p, vec2(0.0, 0.45), vec2(0.17, 0.42)));
	print = max(print, blob(p, vec2(-0.48, 0.25), vec2(0.17, 0.36)));
	print = max(print, blob(p, vec2(0.48, 0.25), vec2(0.17, 0.36)));
	ALBEDO = vec3(0.035, 0.028, 0.03);
	ALPHA = print * deep * clamp(1.0 - (now - made) / 40.0, 0.0, 1.0);
}
