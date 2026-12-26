extends "res://scripts/presentation/kaiju/demolition/wreck.gd"
## The Rail Yard: the disused tracks at platform nine. Rails bend up where they
## are struck and their sleepers lift, beside the platform and its sign.
const Text = preload("res://scripts/core/text.gd")
const LONG: float = 8.4
const PARTS: int = 48
const TRACKS: Array[float] = [-0.35, 1.0]
const GAUGE: float = 0.32
## Where along the tracks each blow lands.
const HITS: Array[float] = [-2.1, 2.1, 0.0]


func build() -> void:
	for x: float in HITS:
		places.append({"at": Vector3(x, 0, -0.75), "way": Vector3(0, 0, 1)})
	room = AABB(Vector3(-4.3, 0, -1.4), Vector3(8.6, 1.8, 5.2))
	tilt = 0.46
	landmark_at = Vector3(5.4, 0, -10.0)
	landmark_size = 1.6
	dust = Color(0.55, 0.5, 0.45)
	fixed("box", Vector3(0, 0.03, 0.3), Vector3(LONG + 3.0, 0.1, 2.9), paint(Color("5f5a55"), CONCRETE, Color("3e3a37"), 0.4))
	var wood: ShaderMaterial = paint(Color("7a5a3e"), PLANK, Color("37281b"))
	var iron: ShaderMaterial = paint(Color("7d6a5e"), PLAIN, Color.BLACK, 0.4)
	var weed: ShaderMaterial = paint(Color("5f8a45"))
	for z: float in TRACKS:
		for i in range(21):
			_sleeper(-LONG * 0.5 + i * LONG / 20.0, z, wood)
		for side: float in [-1.0, 1.0]:
			_rail(z + side * GAUGE, iron)
		for i in range(7):
			fixed("cone", Vector3(rng.randf_range(-4.0, 4.0), 0.16, z + rng.randf_range(-0.2, 0.2)), Vector3(0.12, 0.24, 0.12), weed)
	_buffer(wood)
	_platform()


func _nearest(x: float) -> int:
	var best: int = 0
	for i in range(HITS.size()):
		if absf(x - HITS[i]) < absf(x - HITS[best]):
			best = i
	return best


func _sleeper(x: float, z: float, wood: ShaderMaterial) -> void:
	var part: Dictionary = loose("box", Vector3(x, 0.11, z), Vector3(0.2, 0.08, 1.05), wood)
	var blow: int = _nearest(x)
	var away: float = absf(x - HITS[blow])
	var late: float = 0.02 + away * 0.12
	if away < 0.75:
		throw(part, blow, late, Vector3(signf(x - HITS[blow] + 0.01) * rng.randf_range(0.3, 1.5), rng.randf_range(1.8, 3.6), rng.randf_range(-0.2, 1.4)), 0.05)
	else:
		# Pulled up by the rail and left leaning.
		fold(part, blow, late, part.at + Vector3(0, 0.14, rng.randf_range(-0.12, 0.12)), Quaternion.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.5, 0.5), rng.randf_range(-0.6, 0.6))), 0.3)


## How high the broken rail stands at `x` once a blow has landed, and its slope.
static func _curl(x: float, hit: float, high: float) -> float:
	return high * pow(maxf(1.0 - absf(x - hit) / 1.25, 0.0), 1.7)


func _rail(z: float, iron: ShaderMaterial) -> void:
	var step: float = LONG / PARTS
	var heights: Array[float] = []
	var lean: Array[float] = []
	for i in range(HITS.size()):
		heights.append(rng.randf_range(0.7, 1.15))
		lean.append(rng.randf_range(-0.5, 0.5))
	for i in range(PARTS):
		var x: float = (i + 0.5) * step - LONG * 0.5
		var part: Dictionary = loose("box", Vector3(x, 0.2, z), Vector3(step * 1.04, 0.1, 0.07), iron)
		var hit: int = _nearest(x)
		# The torn ends stand up on both sides of where it was struck.
		var up: float = _curl(x, HITS[hit], heights[hit])
		if up <= 0.001:
			continue
		var ends: Array[Vector3] = []
		for edge: float in [x - step * 0.5, x + step * 0.5]:
			var high: float = _curl(edge, HITS[hit], heights[hit])
			ends.append(Vector3(edge + signf(x - HITS[hit]) * 0.22 * high, 0.2 + high, z + lean[hit] * high))
		var way: Vector3 = ends[1] - ends[0]
		fold(part, hit, 0.02, (ends[0] + ends[1]) * 0.5, Quaternion(Vector3.RIGHT, way.normalized()), 0.38, Vector3(way.length() + 0.05, 0.1, 0.07))


## Where the line ends.
func _buffer(wood: ShaderMaterial) -> void:
	var red: ShaderMaterial = paint(Color("a33a34"), CLOTH, Color("e8dcc0"), 0.8)
	for z: float in TRACKS:
		fixed("box", Vector3(LONG * 0.5 + 0.2, 0.55, z), Vector3(0.14, 0.24, 1.0), red)
		for side: float in [-0.35, 0.35]:
			fixed("box", Vector3(LONG * 0.5 + 0.32, 0.35, z + side), Vector3(0.12, 0.6, 0.12), wood)


func _platform() -> void:
	fixed("box", Vector3(0, 0.2, 2.75), Vector3(LONG + 3.0, 0.36, 1.5), paint(Color("8a8378"), BRICK, Color("5a554d"), 1.6))
	fixed("box", Vector3(0, 0.39, 2.1), Vector3(LONG + 3.0, 0.03, 0.14), paint(Color("e2c04e")))
	var post: ShaderMaterial = paint(Color("3d4a55"))
	for x: float in [-3.55, -2.25]:
		fixed("tube", Vector3(x, 0.85, 2.7), Vector3(0.08, 1.0, 0.08), post)
	fixed("box", Vector3(-2.9, 1.3, 2.7), Vector3(1.6, 0.5, 0.08), paint(Color("24506a")))
	words(Text.label("job_platform"), Vector3(-2.9, 1.3, 2.745), 0.3, Color("fff3da"))
	for x: float in [1.6, 2.9]:
		fixed("box", Vector3(x, 0.55, 2.8), Vector3(0.9, 0.06, 0.32), paint(Color("7a5a3e"), PLANK, Color("37281b")))
		fixed("box", Vector3(x, 0.46, 2.8), Vector3(0.7, 0.16, 0.08), post)
