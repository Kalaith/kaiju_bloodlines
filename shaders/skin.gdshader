shader_type spatial;
render_mode cull_back;
// Kaiju hide: element colours, belly, markings and scales in rest space.
uniform vec3 hide : source_color;
uniform vec3 belly : source_color;
uniform vec3 mark : source_color;
uniform vec3 shell : source_color;
uniform vec3 glow : source_color;
uniform int pattern = 0; // 0 stripes, 1 spots, 2 plated, 3 bands, 4 weathered, 5 marbled, 6 ringed
uniform float seed = 0.0;
uniform int fed = 0; // 1 fire, 2 water, 3 electric, 4 nature, 5 ice, 6 void, 7 poison
uniform int fed_too = 0; // the other element of a compound
uniform vec3 vein : source_color;
uniform float burn = 0.0; // light from inside: 0 none, 1 nothing else
uniform float veins = 0.0; // 0 none, 1 blazing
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

// The same, and which way the distance to the edge grows.
vec2 cells_sloped(vec3 p, out vec3 rise) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float first = 8.0;
	float second = 8.0;
	vec3 to_first = vec3(1.0);
	vec3 to_second = vec3(1.0);
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 g = vec3(float(x), float(y), float(z));
		vec3 away = f - g - vec3(hash(i + g), hash(i + g + 17.3), hash(i + g + 41.7)) * 0.75;
		float d = length(away);
		if (d < first) { second = first; to_second = to_first; first = d; to_first = away; } else if (d < second) { second = d; to_second = away; }
	}
	rise = to_second / max(second, 0.001) - to_first / max(first, 0.001);
	return vec2(first, second - first);
}

// Tilts a normal by a height that grows along `rise` in rest space `p`. Only
// places are compared between pixels, as they change evenly.
vec3 bumped(vec3 normal, vec3 at, vec3 p, vec3 rise) {
	vec3 right = dFdx(at);
	vec3 up = dFdy(at);
	vec3 across = cross(up, normal);
	vec3 along = cross(normal, right);
	float size = dot(right, across);
	vec3 slope = sign(size) * (dot(rise, dFdx(p)) * across + dot(rise, dFdy(p)) * along);
	return normalize(abs(size) * normal - slope);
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
	} else if (pattern == 3) {
		ink = smoothstep(0.1, 0.3, sin(p.y * 2.6 + p.z * 4.6 + seed)) * 0.75;
	} else if (pattern == 4) {
		// Long pale scars in fours, over a hide bleached in patches.
		vec3 raked = vec3(p.x + p.y * 0.55 - p.z * 0.35, p.y * 0.4 + p.z * 0.4, p.z * 0.4);
		float claws = smoothstep(0.8, 0.95, abs(sin(raked.x * 19.0 + noise(p * 2.0) * 1.5)));
		float where = smoothstep(0.56, 0.64, noise(raked * vec3(2.1, 1.7, 2.0) + seed));
		colour = mix(colour, mix(colour, belly, 0.5), smoothstep(0.45, 0.7, noise(p * 1.5 + seed + 4.0)));
		colour = mix(colour, belly * 1.1, claws * where * (1.0 - soft));
	} else if (pattern == 5) {
		// Slow veins of dark and pale, as in polished stone.
		float flow = p.y * 1.6 + p.z * 1.1 + noise(p * 1.4 + seed) * 4.5 + noise(p * 4.0 + seed) * 0.9;
		ink = smoothstep(0.55, 0.95, sin(flow * 2.4)) * 0.8;
		colour = mix(colour, belly, smoothstep(0.8, 1.0, sin(flow * 2.4 + 2.6)) * 0.75);
	} else {
		// Ring within ring, like raked sand round a stone.
		float ring = cells(p * 1.25 + seed).x;
		ink = smoothstep(0.35, 0.05, ring) * 0.35;
		colour = mix(colour, belly, smoothstep(0.55, 0.85, sin(ring * 34.0)) * smoothstep(0.75, 0.5, ring) * 0.8);
	}
	colour = mix(colour, mark, ink * 0.75 * (1.0 - soft));
	colour = mix(colour, belly * mix(0.88, 1.06, blotch), soft);
	// Belly folds.
	colour *= 1.0 - 0.22 * soft * smoothstep(0.75, 1.0, sin(p.y * 34.0 + p.z * 12.0));
	colour = mix(colour, mark, COLOR.g * 0.4);
	// What a fed element does to the hide itself. Up is where dust settles.
	float up = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, -1.0, 1.0);
	float patchy = noise(p * 3.4 + 9.0) * 0.65 + noise(p * 8.0) * 0.35;
	vec3 lit = vec3(0.0);
	float gloss = 0.0;
	vec3 plain = colour;
	for (int layer = 0; layer < 2; layer++) {
		int worn = layer == 0 ? fed : fed_too;
		if (worn == 1) {
			// Scorched black at the hands and feet, hotter toward the chest.
			float soot = clamp(COLOR.g * 1.2 + smoothstep(0.55, 0.75, patchy) * 0.55 * (1.0 - soft), 0.0, 1.0);
			colour = mix(colour, vec3(0.018, 0.012, 0.012), soot * 0.85);
			lit += vec3(1.0, 0.25, 0.03) * soft * 0.22;
		} else if (worn == 2) {
			colour = mix(colour, vec3(0.02, 0.32, 0.42), smoothstep(0.4, 0.7, patchy) * 0.5 * (1.0 - soft));
			gloss = max(gloss, 0.6);
		} else if (worn == 3) {
			colour = mix(colour, mark, smoothstep(0.35, 0.8, up) * 0.75);
		} else if (worn == 4) {
			float moss = smoothstep(0.15, 0.6, up + patchy - 0.45);
			colour = mix(mix(colour, vec3(0.13, 0.08, 0.035), 0.45), vec3(0.09, 0.22, 0.03) * mix(0.6, 1.4, noise(p * 22.0)), moss);
		} else if (worn == 5) {
			colour = mix(colour, vec3(0.92, 0.97, 1.0), smoothstep(0.2, 0.55, up + patchy - 0.5));
			gloss = max(gloss, 0.45);
		} else if (worn == 6) {
			float star = smoothstep(0.1, 0.03, cells(p * 7.0 + 2.0).x);
			lit += mix(vec3(0.8, 0.85, 1.0), glow, hash(floor(p * 7.0))) * star * (0.6 + 0.4 * sin(TIME * 2.0 + p.y * 9.0));
			lit += glow * smoothstep(0.5, 0.85, noise(p * 1.6 + 5.0)) * 0.1;
		} else if (worn == 7) {
			float wart = smoothstep(0.34, 0.2, cells(p * 4.4 + 6.0).x);
			colour = mix(colour, vec3(0.38, 0.62, 0.04), wart * (1.0 - soft) * 0.85);
			gloss = max(gloss, 0.4);
		}
	}
	// A compound keeps more of its own colour under the two.
	if (fed_too > 0) {
		colour = mix(plain, colour, 0.55);
		lit *= 0.7;
	}
	if (veins > 0.0) {
		vec3 bent = p * 1.9 + (noise(p * 3.0 + seed) - 0.5) * 0.9 + seed;
		float crack = smoothstep(0.075, 0.0, cells(bent).y);
		float halo = smoothstep(0.28, 0.0, cells(bent).y);
		float beat = 0.75 + 0.25 * sin(TIME * 1.7 + p.z * 2.5);
		colour = mix(colour, vein, crack * veins * 0.8);
		lit += vein * (crack * 1.5 + halo * 0.3) * veins * beat;
	}
	vec2 plates = cells(p * 5.0);
	vec3 horny = shell * mix(0.5, 1.12, smoothstep(0.02, 0.2, plates.y)) * mix(0.85, 1.1, blotch);
	colour = mix(colour, horny, COLOR.r);
	// Small scales, as a bump the light catches.
	vec3 rise;
	vec2 scale = cells_sloped(p * 15.0, rise);
	float relief = smoothstep(0.0, 0.3, scale.y);
	colour *= mix(0.84, 1.05, mix(relief, 1.0, soft * 0.6));
	float crease = mix(0.42, 1.0, smoothstep(0.1, 0.95, COLOR.b));
	// Flesh inside the mouth, lit by what burns further down.
	float mouth = smoothstep(0.25, 0.75, COLOR.a);
	colour = mix(colour, vec3(0.2, 0.022, 0.03) * mix(0.75, 1.1, blotch), mouth);
	lit = mix(lit, glow * 0.07 * pow(1.0 - COLOR.b, 2.0), mouth);
	ALBEDO = colour * crease;
	ROUGHNESS = mix(mix(mix(0.8, 0.5, relief * 0.7), 0.18, gloss), 0.35, mouth);
	// Too small to see, scales would only shimmer.
	float near = smoothstep(0.5, 0.12, fwidth(p.x) * 15.0 + fwidth(p.y) * 15.0 + fwidth(p.z) * 15.0);
	float dip = (1.0 - smoothstep(0.1, 0.32, scale.y)) * near * (1.0 - mouth) * (1.0 - soft * 0.5);
	// Never in a branch: neighbouring pixels must all work out their slopes.
	NORMAL = bumped(NORMAL, VERTEX, p, rise * dip * 0.3);
	SPECULAR = mix(0.35, 0.12, mouth);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5);
	if (burn > 0.0) {
		float gap = smoothstep(0.02 + burn * 0.3, 0.0, cells(p * 2.4 + 9.0).y) * smoothstep(0.0, 0.2, burn);
		float all = smoothstep(0.6, 1.0, burn);
		lit += mix(glow, vec3(1.0), 0.35 + 0.65 * all) * max(gap * 1.8, all * 2.4);
	}
	EMISSION = lit + mix(hide, glow, 0.4) * rim * 0.28 * crease * (1.0 - mouth);
}
