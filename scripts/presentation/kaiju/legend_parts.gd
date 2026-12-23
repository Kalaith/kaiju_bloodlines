extends RefCounted
const Genes = preload("res://scripts/rules/genes.gd")
## What only a legend and its species have on them: `much` is 1 for the legend
## and less for one born of its line. `on` is the HardParts building the body.


static func grow(on: RefCounted) -> void:
	var much: float = on.plan.legend_share * on.size
	match on.plan.legend:
		"phoenix":
			_phoenix(on, much)
		"king":
			_king(on, much)
		"worldroot":
			_worldroot(on, much)
		"chimera":
			_chimera(on, much)
		"heir":
			_heir(on, much)


## A mane in all seven colours, and scales of each down its back.
static func _chimera(on: RefCounted, much: float) -> void:
	var plan: RefCounted = on.plan
	var elements: Array = Genes.data().elements.keys()
	for i in range(21):
		var place: Dictionary = plan.dorsal(0.06 + 0.036 * i)
		var colour := Color(Color(Genes.element(elements[i % 7]).glow), 0.35)
		var root := Color(Color(Genes.element(elements[i % 7]).mark), 0.05)
		for side: float in ([0.35, 0.95, 1.5] if i < 6 else [0.45, 1.0]):
			var way: Vector3 = (place.up + Vector3(side, 0, 0) + place.along * 0.8).normalized()
			var tall: float = (0.52 if i < 6 else 0.26) * much * (1.0 - 0.12 * side)
			on.mesh.horn(plan.skin(place.at, way), way, tall, tall * 0.2, Vector3(0, -0.35, 0), root, colour, place.bone, true, 5)


## A torn mantle from its shoulders, ash that still glows, and a lamp it carries.
static func _heir(on: RefCounted, much: float) -> void:
	var plan: RefCounted = on.plan
	var chest: int = plan.bone("chest")
	var ash := Color(0.2, 0.19, 0.21, 0.0)
	var edge := Color(1.0, 0.5, 0.18, 0.8)
	var strip: Array = [[-0.13, -0.05], [-0.15, 0.6], [-0.05, 0.86], [-0.08, 1.05], [0.05, 0.92], [0.12, 1.12], [0.15, 0.55], [0.13, -0.05]]
	for i in range(5):
		var place: Dictionary = plan.dorsal(0.2 + 0.012 * i)
		var way: Vector3 = (place.up + Vector3(0.12 + 0.34 * i, 0.1, 0)).normalized()
		var down := Vector3(0.1 + 0.09 * i, -1.0, -0.42 + 0.09 * i).normalized()
		on.mesh.plate(plan.skin(place.at, way) + way * 0.05, Vector3(way.z + 0.6, 0, 0.35 - 0.2 * i).normalized(), down, strip, (1.75 - 0.12 * i) * much, 0.025, ash, edge, chest, true)
	var hand: Vector3 = plan.hand_at + Vector3(0, -0.42, 0.08) * much
	on.mesh.tube(PackedVector3Array([plan.hand_at, hand]), PackedFloat32Array([0.02 * much, 0.02 * much]), ash, ash, plan.bone("handL"), false, 5)
	on.mesh.ball(hand, Vector3(0.14, 0.18, 0.14) * much, Color(1.0, 0.72, 0.3, 1.0), plan.bone("handL"), false)
	for ring: float in [-0.17, 0.17]:
		on.mesh.ball(hand + Vector3(0, ring, 0) * much, Vector3(0.13, 0.035, 0.13) * much, ash, plan.bone("handL"), false)


## A crest and a long train of burning plumes.
static func _phoenix(on: RefCounted, much: float) -> void:
	var plan: RefCounted = on.plan
	var ember := Color(0.85, 0.12, 0.02, 0.6)
	var gold := Color(1.0, 0.74, 0.18, 1.0)
	var last: int = plan.bone("tail4")
	var root: Vector3 = plan.spine[-1].at
	for i in range(4):
		var side: float = 0.12 + 0.2 * i
		var long: float = (2.1 - 0.28 * i) * much
		var path: PackedVector3Array = []
		var radii: PackedFloat32Array = []
		for k in range(10):
			var t: float = k / 9.0
			path.append(root + Vector3(side * sin(t * 2.2), 0.55 * sin(t * 2.6) - 0.12 * i * t, -t) * long)
			radii.append((0.075 - 0.05 * t) * much)
		on.mesh.tube(path, radii, on.toned(ember), on.toned(gold), last, i > 0, 6)
		on.mesh.plate(path[-1], (path[-1] - path[-2]).normalized(), Vector3.UP, [[-0.5, 0.0], [0.0, 0.26], [0.75, 0.0], [0.0, -0.26]], 0.5 * much, 0.02, on.toned(gold), on.toned(ember), last, i > 0)
	var head: int = plan.bone("head")
	for i in range(5):
		var way := Vector3(0.0 if i == 0 else 0.16 * i, 0.9 - 0.12 * i, -0.65).normalized()
		var at: Vector3 = plan.skin(plan.head_point(0, 0.04, 0.02 - 0.03 * i), way)
		on.mesh.horn(at, way, (0.95 - 0.12 * i) * much * plan.head_size, 0.055 * much, Vector3(0, 0.1, -0.45), on.toned(ember), on.toned(gold), head, i > 0, 6)


## A crown of coral, barnacles on the shoulders and a beard of feelers.
static func _king(on: RefCounted, much: float) -> void:
	var plan: RefCounted = on.plan
	var head: int = plan.bone("head")
	var coral := Color(0.95, 0.42, 0.36, 0.12)
	var pale := Color(1.0, 0.86, 0.74, 0.1)
	for i in range(6):
		var turn: float = i * 0.55
		var way := Vector3(sin(turn) * 0.8, 0.85, 0.35 - 0.5 * (1.0 - cos(turn))).normalized()
		var at: Vector3 = plan.skin(plan.head_point(0, 0.06, 0.0), way)
		var tall: float = (0.62 if i % 2 == 0 else 0.4) * much * plan.head_size
		on.mesh.horn(at, way, tall, 0.075 * much, Vector3(0.0, 0.2, 0.0), coral, pale, head, i > 0, 7)
		for fork: float in [-0.5, 0.5]:
			on.mesh.horn(at + way * tall * 0.5, (way + Vector3(fork, 0.2, fork * 0.4)).normalized(), tall * 0.5, 0.04 * much, Vector3(0, 0.25, 0), coral, pale, head, i > 0, 6)
	var jaw: int = plan.bone("jaw")
	for i in range(5):
		var from: Vector3 = plan.head_point(0.03 + 0.05 * i, -0.24, 0.42 - 0.07 * i)
		var path: PackedVector3Array = []
		var radii: PackedFloat32Array = []
		for k in range(8):
			var t: float = k / 7.0
			path.append(from + Vector3(0.12 * t * i * 0.5, -t, 0.2 * sin(t * 3.0 + i)) * 0.85 * much * plan.head_size)
			radii.append((0.055 - 0.042 * t) * much)
		on.mesh.tube(path, radii, on.hide, on.toned(Color(0.45, 0.9, 0.95, 0.4)), jaw, true, 6)
	var shoulder: int = plan.bone("armL")
	for i in range(7):
		var way := Vector3(0.6 + 0.3 * sin(i * 2.1), 0.65 + 0.3 * cos(i * 1.7), 0.5 * sin(i * 3.3)).normalized()
		var at: Vector3 = plan.skin(plan.shoulder_at, way)
		var wide: float = (0.09 + 0.035 * (i % 3)) * much
		on.mesh.tube(PackedVector3Array([at - way * 0.03, at + way * wide * 1.1]), PackedFloat32Array([wide, wide * 0.55]), pale, coral, shoulder, true, 8)


## A tree on its back, with roots down its sides.
static func _worldroot(on: RefCounted, much: float) -> void:
	var plan: RefCounted = on.plan
	var bark := Color(0.3, 0.2, 0.12, 0.0)
	var leaf := Color(0.2, 0.46, 0.13, 0.05)
	var light := Color(0.5, 0.76, 0.26, 0.12)
	var place: Dictionary = plan.dorsal(0.36)
	var foot: Vector3 = plan.skin(place.at, place.up)
	var tall: float = 1.7 * much
	var crown: Vector3 = foot + Vector3(0, tall, -0.08 * tall)
	on.mesh.tube(PackedVector3Array([foot - place.up * 0.1, foot + Vector3(0.05, 0.4, 0.03) * tall, crown]), PackedFloat32Array([0.26 * much, 0.15 * much, 0.1 * much]), bark, bark, place.bone, false, 9)
	for i in range(4):
		var way := Vector3(0.75 - 0.1 * i, 0.55 + 0.1 * i, 0.7 - 0.5 * i).normalized()
		var tip: Vector3 = foot + Vector3(0, (0.55 + 0.1 * i) * tall, 0) + way * 0.55 * tall
		on.mesh.tube(PackedVector3Array([foot + Vector3(0, (0.45 + 0.1 * i) * tall, 0), tip]), PackedFloat32Array([0.07 * much, 0.03 * much]), bark, bark, place.bone, true, 6)
		on.mesh.ball(tip, Vector3(0.46, 0.33, 0.46) * tall * (0.85 - 0.06 * i), leaf if i % 2 == 0 else light, place.bone, true)
	on.mesh.ball(crown, Vector3(0.62, 0.42, 0.62) * tall, light, place.bone, false)
	for i in range(5):
		var along: Dictionary = plan.dorsal(0.22 + 0.08 * i)
		var path: PackedVector3Array = [foot]
		var radii: PackedFloat32Array = [0.1 * much]
		for k in range(4):
			var way: Vector3 = (along.up * (0.9 - 0.4 * k) + Vector3(0.35 + 0.3 * k, 0, 0)).normalized()
			path.append(plan.skin(along.at, way) + way * 0.02)
			radii.append((0.075 - 0.016 * k) * much)
		on.mesh.tube(path, radii, bark, bark, along.bone, true, 6)
