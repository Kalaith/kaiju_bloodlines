shader_type spatial;
// The surfaces of the paddock, worn away unevenly at their edges.
// UV.x: 0 in the middle, 1 at the edge. Everything is measured in patches.
uniform vec3 tint : source_color;
uniform bool mixed_bath = false;
uniform vec3 first_essence : source_color;
uniform vec3 second_essence : source_color;
uniform int kind = 0; // 0 grass, 1 dirt, 2 stone, 3 track, 4 bank, 5 quilt, 6 road, 7 tar
uniform float room = 3.3;
uniform vec2 middle; // of this place, and half its size
uniform vec2 reach = vec2(1.0);
// Where someone lies on the bed or wades in the tar.
uniform vec3 pressed[16];
uniform int pressed_count = 0;
uniform float worn = 0.1; // how ragged the edge is
varying vec3 spot;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1097));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// x: distance to the nearest stone's middle, y: to the edge between two, z: which.
vec3 stones(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float first = 8.0;
	float second = 8.0;
	float which = 0.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) {
		vec2 g = vec2(float(x), float(y));
		float d = length(g + vec2(hash(i + g), hash(i + g + 19.7)) * 0.7 - f);
		if (d < first) { second = first; first = d; which = hash(i + g + 5.3); } else if (d < second) { second = d; }
	}
	return vec3(first, second - first, which);
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz / room;
}

void fragment() {
	vec2 p = spot.xz;
	float broad = noise(p * 3.0) * 0.6 + noise(p * 7.0 + 4.0) * 0.4;
	float fine = noise(p * 46.0);
	float edge = UV.x + (broad - 0.5) * worn * 2.0 + (fine - 0.5) * worn * 0.5;
	if (edge > 1.0) {
		discard;
	}
	vec3 colour = tint * mix(0.75, 1.25, broad);
	float rough = 1.0;
	vec3 lit = vec3(0.0);
	if (kind == 0) {
		// Mown grass: clumps, dry patches and paths trodden bare.
		colour = mix(colour, tint * vec3(1.35, 1.2, 0.7), smoothstep(0.55, 0.8, noise(p * 1.7 + 9.0)) * 0.6);
		colour *= mix(0.72, 1.2, noise(vec2(p.x * 60.0, p.y * 26.0)));
		colour = mix(colour, vec3(0.13, 0.095, 0.06), smoothstep(0.62, 0.75, noise(p * 2.4 + 30.0)) * 0.45);
	} else if (kind == 1) {
		vec3 s = stones(p * 15.0);
		float pebble = smoothstep(0.32, 0.22, s.x) * step(0.78, s.z);
		colour *= mix(0.82, 1.12, fine);
		colour = mix(colour, tint * 1.5 * mix(0.7, 1.1, s.z), pebble * 0.7);
		// Long scars from claws.
		colour *= 1.0 - 0.35 * smoothstep(0.86, 0.95, noise(vec2(p.x * 5.0 + p.y * 3.0, p.y * 30.0 - p.x * 16.0)));
	} else if (kind == 2) {
		vec3 s = stones(p * 5.5);
		colour = tint * mix(0.7, 1.35, s.z) * mix(0.88, 1.08, fine);
		colour *= mix(0.35, 1.0, smoothstep(0.02, 0.09, s.y));
		colour = mix(colour, vec3(0.07, 0.11, 0.04), smoothstep(0.09, 0.02, s.y) * smoothstep(0.45, 0.7, broad) * 0.8);
	} else if (kind == 3) {
		colour = tint * mix(0.8, 1.15, fine) * mix(0.9, 1.1, broad);
		// Rake marks along the lanes, scuffed where most feet land.
		colour *= 0.92 + 0.08 * sin(p.y * 260.0);
		colour = mix(colour, tint * 0.55, smoothstep(0.6, 0.85, noise(vec2(p.x * 7.0, p.y * 18.0))) * 0.55);
		// Kicked up most at both ends, where they push off and turn.
		float ends = smoothstep(0.55, 0.95, abs(p.x - middle.x) / reach.x);
		float scuff = smoothstep(0.58, 0.72, noise(vec2(p.x * 26.0, p.y * 9.0)) * (0.62 + 0.5 * ends));
		colour = mix(colour, tint * vec3(1.45, 1.6, 1.7) * 0.8, scuff * 0.6);
	} else if (kind == 4) {
		colour = mix(colour, tint * 0.45, smoothstep(0.7, 0.5, UV.x + (broad - 0.5) * 0.3));
		colour *= mix(0.8, 1.15, fine);
		rough = mix(0.35, 1.0, smoothstep(0.6, 0.9, UV.x));
	} else if (kind == 5) {
		vec2 q = vec2(p.x + p.y, p.x - p.y) * 5.0;
		vec2 seam = abs(fract(q) - 0.5);
		float puff = smoothstep(0.5, 0.2, max(seam.x, seam.y));
		colour = tint * mix(0.62, 1.12, puff) * mix(0.94, 1.05, fine);
		// Flattened and darker under a sleeper, creased around it, and a little
		// wherever they have slept before.
		float hollow = smoothstep(0.45, 0.8, noise(p * 2.6 + 3.0)) * 0.35;
		for (int i = 0; i < pressed_count; i++) {
			vec2 off = (p - pressed[i].xz) * vec2(1.0, 1.25);
			float away = length(off);
			hollow = max(hollow, smoothstep(0.42, 0.2, away));
			float crease = noise(vec2(atan(off.y, off.x) * 5.0, 1.0 + float(i)));
			colour *= 1.0 - 0.22 * smoothstep(0.55, 0.8, crease) * smoothstep(0.3, 0.38, away) * smoothstep(0.52, 0.42, away);
		}
		colour = mix(colour, tint * mix(0.62, 0.8, puff), hollow * 0.6);
		// The outermost row of the quilt is faded and pulled.
		colour = mix(colour, tint * 1.25, smoothstep(0.8, 0.93, UV.x) * noise(p * 9.0) * 0.4);
	} else if (kind == 6) {
		colour = tint * mix(0.82, 1.12, fine);
		colour *= mix(0.45, 1.0, smoothstep(0.01, 0.03, abs(noise(p * 3.5 + 50.0) - 0.5)));
		float dash = step(abs(fract(p.y * 5.0) - 0.5), 0.28) * step(abs(p.x), 0.022);
		float faded = smoothstep(0.25, 0.6, noise(p * 13.0 + 8.0));
		colour = mix(colour, vec3(0.75, 0.62, 0.3), dash * 0.8 * mix(0.35, 1.0, faded));
		// Kerb lines, a hatched stop line before the gate and tyre marks through it.
		vec2 q = p - middle;
		float kerb = step(abs(abs(q.x) - 0.6), 0.014) * step(abs(q.y), reach.y * 0.86);
		colour = mix(colour, vec3(0.72, 0.7, 0.62), kerb * 0.75 * smoothstep(0.35, 0.6, noise(p * 11.0)));
		float bar = step(abs(q.y + reach.y * 0.72), 0.05) * step(abs(q.x), 0.56);
		float hatch = step(0.5, fract((q.x + q.y) * 7.0));
		colour = mix(colour, mix(vec3(0.03), vec3(0.72, 0.47, 0.06), hatch), bar * 0.85 * mix(0.5, 1.0, faded));
		float tyre = smoothstep(0.045, 0.015, abs(abs(q.x + 0.03 * sin(q.y * 5.0)) - 0.24)) * (0.6 + 0.4 * step(0.4, fract(q.y * 34.0)));
		colour *= 1.0 - 0.42 * tyre * step(bar, 0.5);
	} else {
		// Slow bubbles that swell and burst.
		vec3 s = stones(p * 7.0);
		float life = fract(TIME * mix(0.12, 0.3, s.z) + s.z * 7.0);
		float big = 0.3 * smoothstep(0.0, 0.8, life) * step(life, 0.93) * step(0.45, s.z);
		float ring = smoothstep(big, big - 0.05, s.x) * step(0.02, big);
		colour = mix(tint, tint * 3.2 + vec3(0.02), ring * smoothstep(big - 0.12, big, s.x));
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(noise(p * 9.0 + TIME * 0.12) - 0.5, 0.0, noise(p * 9.0 - TIME * 0.1 + 7.0) - 0.5, 0.0)).xyz * 0.5);
		// Rings running out from whoever wades in it.
		for (int i = 0; i < pressed_count; i++) {
			float away = length((p - pressed[i].xz) * vec2(1.0, 1.15));
			float ripple = sin(away * 70.0 - TIME * 3.2 + float(i) * 2.0);
			float there = smoothstep(0.42, 0.14, away);
			colour += vec3(0.075, 0.062, 0.055) * smoothstep(0.55, 1.0, ripple) * there;
			NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((p.x - pressed[i].x), 0.0, (p.y - pressed[i].z), 0.0)).xyz * ripple * there * 0.8);
		}
		rough = 0.22;
	}
	if (mixed_bath) {
		// Two moving ribbons of the ingredients on the compound-coloured water.
		float flow = noise(p * 2.5 + vec2(TIME * 0.17, 0.0));
		float wave = sin(p.y * 16.0 + flow * 5.0 + sin(p.x * 6.0 + TIME) + TIME * 1.3);
		colour = mix(colour, first_essence, 0.82 * smoothstep(0.35, 0.98, wave));
		colour = mix(colour, second_essence, 0.72 * smoothstep(0.48, 0.98, -wave));
	}
	// Trodden and dirty towards the edge.
	if (kind != 0 && kind != 5) {
		colour *= mix(1.0, 0.7, smoothstep(0.82, 1.0, edge));
	}
	ALBEDO = colour;
	ROUGHNESS = rough;
	SPECULAR = kind == 7 ? 0.3 : 0.2;
}
