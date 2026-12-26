extends RefCounted
## A mouth: gums along the lips, teeth rooted in them, a tongue and nostrils. The
## upper row is seated on the skull alone and the lower on the jaw alone, never
## on the neck or on each other, so that each stays put when the mouth opens.
## `on` is the HardParts building the body.

## Per head: how long a tooth is, in head sizes, and each tooth against that,
## from the corner of the mouth to the front.
const TEETH: Dictionary = {
	"saurian": {"long": 0.085, "upper": [0.6, 0.8, 1.0, 0.8, 1.05, 1.7, 0.9, 0.75], "lower": [0.6, 0.8, 0.95, 0.75, 1.4, 0.8, 0.65]},
	"maw": {"long": 0.1, "upper": [0.7, 0.95, 0.8, 1.1, 1.75, 0.9, 0.75], "lower": [0.6, 0.8, 0.8, 2.7, 0.8, 0.7]},
	"hammer": {"long": 0.075, "upper": [0.6, 0.85, 1.0, 1.6, 0.9, 0.75], "lower": [0.6, 0.8, 1.25, 0.8, 0.65]},
}
const GUM := Color(0.62, 0.22, 0.25, 0.0)
const TONGUE := Color(0.68, 0.3, 0.32, 0.0)
const IVORY := Color(0.96, 0.92, 0.8, 0.0)


static func grow(on: RefCounted) -> void:
	var plan: RefCounted = on.plan
	var kind: String = plan.part("head")
	on.mesh.finish = on.mesh.WET
	if TEETH.has(kind):
		var grown: float = lerpf(0.4, 1.0, on.size)
		for upper: bool in [true, false]:
			var row: Dictionary = teeth(plan, upper, grown, 1.0 + 0.35 * plan.raised.power)
			var bone: int = plan.bone("head" if upper else "jaw")
			var thick: PackedFloat32Array = []
			for i in range(row.gum.size()):
				# Thin where it starts, in the corner of the mouth.
				thick.append(0.024 * plan.head_size * lerpf(0.4, 1.0, minf(i / 3.0, 1.0)))
			var gum: Color = Color(GUM.lerp(on.mark, 0.18), 0.0)
			on.mesh.tube(row.gum, thick, gum, gum, bone, true, 7)
			var tip: Color = on.horn_tip.lerp(IVORY, 0.5)
			for tooth: Dictionary in row.teeth:
				on.mesh.horn(tooth.at, tooth.way, tooth.long, tooth.thick, tooth.bend, tip.lerp(on.horn_root, 0.4 if tooth.tusk else 0.22), tip, bone, true, 7, 0.0)
	else:
		_rim(on)
	if kind != "mandible":
		_tongue(on)
	on.mesh.finish = 0.0
	_nostrils(on, kind)


## One row, for x >= 0: {gum: its line from the corner of the mouth round to the
## front, teeth: [{at, way, long, thick, bend, tusk}]}. Every `at` is on the gum.
static func teeth(plan: RefCounted, upper: bool, grown: float = 1.0, big: float = 1.0) -> Dictionary:
	var h: float = plan.head_size
	var kind: Dictionary = TEETH[plan.part("head")]
	var gum: PackedVector3Array = _lip(plan, upper)
	var lengths: PackedFloat32Array = [0.0]
	for i in range(1, gum.size()):
		lengths.append(lengths[i - 1] + gum[i - 1].distance_to(gum[i]))
	var sizes: Array = kind.upper if upper else kind.lower
	var out: Array[Dictionary] = []
	for i in range(sizes.size()):
		# The last stands half a gap from the middle, where its mirror image is.
		var want: float = lengths[-1] * (i + 0.5) / sizes.size()
		var k: int = 1
		while k < gum.size() - 1 and lengths[k] < want:
			k += 1
		var at: Vector3 = gum[k - 1].lerp(gum[k], (want - lengths[k - 1]) / maxf(lengths[k] - lengths[k - 1], 0.0001))
		var tusk: bool = sizes[i] > 2.0
		var long: float = kind.long * h * grown * sizes[i] * (big if tusk else 1.0)
		var forward: float = float(i) / sizes.size()
		var way: Vector3 = plan.head_way(0.3 if tusk else 0.1 * (1.0 - forward), -1.0 if upper else 1.0, 0.12 * forward)
		out.append({"at": at, "way": way, "long": long + 0.02 * h, "thick": minf(long * (0.2 if tusk else 0.27), 0.034 * h) + 0.004 * h, "tusk": tusk,
			"bend": plan.head_way(0, 0, -1) * 0.14 if not tusk else Vector3(-0.12, 0, 0)})
	return {"gum": gum, "teeth": out}


## Along the edge of one lip, a little under the skin.
static func _lip(plan: RefCounted, upper: bool) -> PackedVector3Array:
	var axis: Array = plan.snout if upper else plan.jaw_line
	var side: String = "head" if upper else "jaw"
	var y: float = -0.62 if upper else 0.62
	var path: PackedVector3Array = []
	var ways: Array[Vector3] = []
	var from: float = inverse_lerp(axis[0].z, axis[1].z, plan.mouth_corner - 0.03)
	for i in range(8):
		path.append(axis[0].lerp(axis[1], lerpf(from, 1.0, i / 7.0)))
		ways.append(Vector3(0.8, y, 0))
	# Round the front.
	for i in range(1, 7):
		var turn: float = PI * 0.5 * i / 6.0
		path.append(axis[1])
		ways.append(Vector3(0.8 * cos(turn), y, 0.8 * sin(turn)))
	for i in range(path.size()):
		var way: Vector3 = plan.head_way(ways[i].x, ways[i].y, ways[i].z)
		path[i] = plan.skin_of(side, plan.head_point(path[i].x, path[i].y, path[i].z), way) - way * 0.008 * plan.head_size
	return path


## A mouth without teeth is still edged: horn under a beak, hide between mandibles.
static func _rim(on: RefCounted) -> void:
	var plan: RefCounted = on.plan
	var edge: Color = on.horn_root if plan.part("head") == "beak" else Color(on.hide.darkened(0.45), 0.0)
	for upper: bool in [true, false]:
		var line: PackedVector3Array = _lip(plan, upper)
		var thick: PackedFloat32Array = []
		for i in range(line.size()):
			thick.append(0.034 * plan.head_size * lerpf(0.5, 1.0, minf(i / 3.0, 1.0)))
		on.mesh.tube(line, thick, edge, edge, plan.bone("head" if upper else "jaw"), true, 7)


static func _tongue(on: RefCounted) -> void:
	var plan: RefCounted = on.plan
	var h: float = plan.head_size
	var from: Vector3 = plan.jaw_line[0]
	var to: Vector3 = plan.jaw_line[1]
	var path: PackedVector3Array = []
	var radii: PackedFloat32Array = []
	for i in range(9):
		var t: float = i / 8.0
		var axis: Vector3 = from.lerp(to, lerpf(0.2, 1.0, t))
		path.append(plan.skin_of("jaw", plan.head_point(0, axis.y, axis.z), plan.head_way(0, 1, 0)) + plan.head_way(0, 1, 0) * h * (0.004 + 0.02 * t * t))
		radii.append(h * plan.jaw_wide * 0.07 * (1.35 if plan.part("head") == "maw" else 1.0) * maxf(sqrt(1.0 - pow(t, 4.0)), 0.1))
	on.mesh.tube(path, radii, TONGUE.darkened(0.5), TONGUE, plan.bone("jaw"), false, 10, Vector3.UP, 0.4)


static func _nostrils(on: RefCounted, kind: String) -> void:
	var plan: RefCounted = on.plan
	var spots: Dictionary = {
		"saurian": [Vector3(0.07, 0.03, 0.56), Vector3(0.55, 0.5, 0.65), 0.022],
		"maw": [Vector3(0.08, 0.03, 0.36), Vector3(0.3, 0.42, 0.85), 0.03],
		"hammer": [Vector3(0.04, 0.0, 0.36), Vector3(0.5, 0.4, 0.75), 0.02],
	}
	if not spots.has(kind):
		return
	var spot: Array = spots[kind]
	var way: Vector3 = plan.head_way(spot[1].x, spot[1].y, spot[1].z)
	var at: Vector3 = plan.skin_of("head", plan.head_point(spot[0].x, spot[0].y, spot[0].z), way)
	on.mesh.ball(at - way * 0.62 * spot[2] * plan.head_size, Vector3(0.7, 0.75, 1.3) * spot[2] * plan.head_size, Color(on.hide.darkened(0.8), 0.0), plan.bone("head"), true)
