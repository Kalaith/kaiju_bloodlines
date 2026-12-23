shader_type spatial;
// Cars driving along +z. INSTANCE_CUSTOM: x where it starts, y how fast, z how far.
varying vec3 local;

void vertex() {
	local = VERTEX;
	VERTEX.z += fract(INSTANCE_CUSTOM.x + TIME * INSTANCE_CUSTOM.y / max(INSTANCE_CUSTOM.z, 1.0)) * INSTANCE_CUSTOM.z;
	if (local.y > 0.0) {
		VERTEX.x *= 0.75;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	float side = step(0.02, abs(local.x));
	EMISSION = vec3(1.0, 0.9, 0.65) * step(0.099, local.z) * side * 2.0 + vec3(1.0, 0.1, 0.05) * step(local.z, -0.099) * side * 1.5;
	ROUGHNESS = 0.5;
}
