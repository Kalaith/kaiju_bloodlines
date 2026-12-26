shader_type spatial;
// What the city's demolition targets are made of. Unit meshes are stretched to
// size, so the pattern is laid in world lengths and keeps its scale on every piece.
// kind: 0 plain, 1 glass storeys, 2 bricks or stone, 3 planks, 4 concrete, 5 riveted
// plates, 6 striped cloth.
uniform int kind = 0;
uniform vec4 colour : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform vec4 second : source_color = vec4(0.2, 0.2, 0.2, 1.0);
// How big the whole target stands, and how large its pattern is.
uniform float unit = 1.0;
uniform float grain = 1.0;
uniform float glow = 0.0;
uniform float cracks = 0.0;
// Tells pieces apart. Set once for each: worked out from its size or interpolated, the
// smallest rounding error would turn the hashed panes into flickering static.
instance uniform float own = 0.0;
varying vec3 size;
varying vec3 local;
varying vec3 face;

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
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)) / unit;
	local = VERTEX * size;
	face = NORMAL;
}

void fragment() {
	vec3 side = abs(face);
	vec2 at = side.y > max(side.x, side.z) ? local.xz : (side.x > side.z ? local.zy : local.xy);
	vec2 half_size = 0.5 * (side.y > max(side.x, side.z) ? size.xz : (side.x > side.z ? size.zy : size.xy));
	float upright = step(side.y, 0.6);
	vec3 paint = colour.rgb;
	float shine = 0.0;
	float light = glow;
	float rough = 0.85;
	paint *= 0.86 + 0.28 * noise(at * 6.0 / grain + own * 9.0);
	if (kind == 1) {
		// As tall as a storey, so no sliver of glass shows below the frame.
		vec2 pane = at / vec2(0.24, 0.52) / grain;
		vec2 in_pane = fract(pane + vec2(0.0, 0.5));
		float frame = max(step(in_pane.x, 0.1), step(in_pane.y, 0.07)) * upright;
		float tint = hash(floor(pane) + own * 17.0);
		paint = mix(colour.rgb * (0.65 + 0.7 * tint), second.rgb, frame);
		rough = mix(0.18, 0.7, frame);
		shine = (1.0 - frame) * 0.35;
		light = (1.0 - frame) * step(0.9, tint) * 0.35 * upright;
	} else if (kind == 2) {
		vec2 brick = at / vec2(0.36, 0.18) / grain;
		brick.x += 0.5 * mod(floor(brick.y), 2.0);
		vec2 in_brick = fract(brick);
		float gap = max(step(in_brick.x, 0.07), step(in_brick.y, 0.12));
		paint = mix(paint * (0.75 + 0.5 * hash(floor(brick))), second.rgb, gap);
	} else if (kind == 3) {
		float along = size.x > size.z ? at.x : at.y;
		float across = size.x > size.z ? at.y : at.x;
		paint *= 0.75 + 0.4 * noise(vec2(along * 1.5, across * 26.0) / grain + own * 31.0);
		paint = mix(paint, second.rgb, smoothstep(0.035, 0.01, half_size.x - abs(at.x)) * 0.5);
	} else if (kind == 4) {
		float stain = smoothstep(0.35, 0.85, noise(vec2(at.x * 5.0, at.y * 0.9) / grain));
		paint = mix(paint, second.rgb, 0.4 * stain);
		float seam = min(half_size.x - abs(at.x), half_size.y - abs(at.y));
		paint *= mix(0.55, 1.0, smoothstep(0.0, 0.03, seam));
		// Lines where two sheets of noise meet.
		float split = abs(noise(at * 5.2 + own * 40.0) - noise(at * 6.1 + 17.0 + own * 40.0));
		float open = 1.0 - smoothstep(0.006, 0.02 + 0.03 * cracks, split);
		paint = mix(paint, vec3(0.03, 0.04, 0.045), open * smoothstep(0.0, 0.35, cracks));
	} else if (kind == 5) {
		vec2 plate = fract(at / vec2(0.5, 0.62) / grain + 0.5);
		float seam = max(step(plate.x, 0.05), step(plate.y, 0.045));
		vec2 rivet = fract(at / 0.125 / grain) - 0.5;
		float stud = step(length(rivet), 0.2) * max(step(plate.y, 0.17), step(plate.x, 0.2));
		float rust = smoothstep(0.45, 0.8, noise(vec2(at.x * 7.0, at.y * 2.0) / grain + own * 5.0));
		paint = mix(paint, second.rgb, rust);
		paint *= 1.0 - 0.5 * seam + 0.35 * stud;
		rough = 0.6;
		shine = 0.25;
	} else if (kind == 6) {
		paint = mix(paint, second.rgb, step(0.5, fract(local.x / 0.32 / grain + 0.25)));
	}
	// Worn, paler edges.
	float edge = min(half_size.x - abs(at.x), half_size.y - abs(at.y));
	paint *= 1.0 + 0.22 * (1.0 - smoothstep(0.0, 0.025, edge));
	// Pale stone would outshine the kaiju in the sun.
	ALBEDO = paint * (kind == 2 || kind == 4 ? 0.55 : 0.8);
	ROUGHNESS = rough;
	METALLIC = shine;
	EMISSION = colour.rgb * light * (kind == 1 ? 3.0 : 1.0);
}
