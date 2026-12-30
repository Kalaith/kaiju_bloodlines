extends RefCounted
## What stands on and around the paddock's grounds, worn by the kaiju that use it.
## Everything is sized in patches; `Grounds` says where it goes.
const Grounds = preload("res://scripts/presentation/kaiju/training_grounds.gd")
const HAZARD := Color("e0a832")
const DARK := Color("2f323b")
const SIGN := Color("e07a2a")

## The boulders on the power ground: {where, how big}.
const BOULDERS: Array = [
	[Vector3(-0.72, 0.16, -0.5), Vector3(0.5, 0.46, 0.44)], [Vector3(-0.3, 0.12, -0.6), Vector3(0.36, 0.32, 0.34)],
	[Vector3(0.42, 0.2, -0.56), Vector3(0.56, 0.54, 0.46)], [Vector3(0.8, 0.1, -0.42), Vector3(0.3, 0.26, 0.3)],
	[Vector3(0.86, 0.06, 0.4), Vector3(0.24, 0.2, 0.22)]]

static var _rock: ArrayMesh


## A boulder with faces knocked off it: a ball cut by planes, so its edges are
## where the blows met.
static func rock() -> ArrayMesh:
	if _rock != null:
		return _rock
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var cuts: Array = []
	for i in range(15):
		var up: float = lerpf(-0.8, 0.95, (i + 0.5) / 15.0)
		var angle: float = i * 2.4
		cuts.append([Vector3(cos(angle) * sqrt(1.0 - up * up), up, sin(angle) * sqrt(1.0 - up * up)), rng.randf_range(0.37, 0.47)])
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 26
	ball.rings = 14
	var arrays: Array = ball.get_mesh_arrays()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		var way: Vector3 = arrays[Mesh.ARRAY_VERTEX][index].normalized()
		var far: float = 0.5
		var deepest: float = 0.0
		for cut: Array in cuts:
			var facing: float = way.dot(cut[0])
			if facing > 0.1 and cut[1] / facing < far:
				far = cut[1] / facing
				deepest = 0.5 - far
		# Fresh stone is paler where a piece came off.
		tool.set_color(Color.WHITE.darkened(0.3 - minf(deepest * 3.4, 0.3)))
		tool.add_vertex(way * far)
	tool.generate_normals()
	_rock = tool.commit()
	return _rock


static func _rocks(into: Node3D, colour: Color, list: Array) -> void:
	var stone: StandardMaterial3D = Grounds.plain(colour)
	stone.vertex_color_use_as_albedo = true
	var mesh: ArrayMesh = rock().duplicate()
	mesh.surface_set_material(0, stone)
	var places: Array[Transform3D] = []
	for one: Array in list:
		places.append(Transform3D(Basis(Vector3(0.3, 1, 0.2).normalized(), one[0].x * 9.0).scaled_local(one[1]), one[0]))
	into.add_child(Grounds.many(mesh, places))


## Boulders to smash, with the splinters of earlier blows round them.
static func power(into: Node3D) -> void:
	_rocks(into, Color("857a6e"), BOULDERS + [
		[Vector3(-0.88, 0.04, 0.3), Vector3(0.18, 0.14, 0.18)], [Vector3(0.02, 0.03, 0.55), Vector3(0.14, 0.1, 0.14)],
		[Vector3(0.12, 0.05, 0.5), Vector3(0.1, 0.1, 0.12)]])
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var chips: Array = []
	for middle: Vector3 in [Vector3(-0.66, 0, -0.24), Vector3(0.42, 0, -0.27), Vector3(0.74, 0, -0.2)]:
		for i in range(6):
			chips.append([middle + Vector3(rng.randf_range(-0.2, 0.2), 0.012, rng.randf_range(-0.05, 0.13)), Vector3(1, 0.7, 1) * rng.randf_range(0.03, 0.07)])
	_rocks(into, Color("9a8f82"), chips)


## A thick wall to lean into, braced, banded and dented by everyone who has.
static func guard(into: Node3D) -> void:
	Grounds._boxes(into, Color("7d8292"), [[Vector3(0, 0.24, -0.6), Vector3(1.6, 0.48, 0.16)]])
	Grounds._boxes(into, Color("4a4d5a"), [[Vector3(-0.8, 0.29, -0.6), Vector3(0.14, 0.58, 0.24)], [Vector3(0, 0.27, -0.6), Vector3(0.1, 0.54, 0.22)],
		[Vector3(0.8, 0.29, -0.6), Vector3(0.14, 0.58, 0.24)]])
	# The bands sag where the wall behind them gave.
	for high: float in [0.38, 0.12]:
		var parts: Array[Transform3D] = []
		for i in range(8):
			var x: float = -0.7 + i * 0.2
			var bent: float = 0.05 * sin(i * 2.6 + high * 9.0)
			parts.append(Transform3D(Basis(Vector3.BACK, bent * 1.4).scaled_local(Vector3(0.21, 0.05, 0.03)), Vector3(x, high + bent * 0.22, -0.51)))
		var band := BoxMesh.new()
		band.material = Grounds.plain(Color("c9a45c"))
		into.add_child(Grounds.many(band, parts))
	# Dents: a dark hollow under a pale, pushed-out lip.
	for one: Array in [[-0.5, 0.25, 0.2], [-0.24, 0.3, 0.13], [0.34, 0.23, 0.22], [0.58, 0.29, 0.12]]:
		Grounds._balls(into, Grounds.plain(Color("9ba0ae")), [[Vector3(one[0], one[1] - one[2] * 0.07, -0.52), Vector3(one[2] * 1.12, one[2] * 0.82, 0.012)]], 16)
		var hollow := SphereMesh.new()
		hollow.radius = 0.5
		hollow.height = 1.0
		hollow.radial_segments = 14
		hollow.rings = 6
		hollow.material = Grounds.plain(Color("5b5f6e"))
		var places: Array[Transform3D] = [Transform3D(Basis.from_scale(Vector3(one[2], one[2] * 0.7, 0.02)), Vector3(one[0], one[1], -0.518))]
		into.add_child(Grounds.many(hollow, places))
		var cracks: Array[Transform3D] = []
		for i in range(4):
			var turn: float = i * 1.7 + one[0] * 5.0
			cracks.append(Transform3D(Basis(Vector3.BACK, turn).scaled_local(Vector3(one[2] * 0.42, 0.007, 0.006)), Vector3(one[0], one[1], -0.516) + Vector3(cos(turn), sin(turn) * 0.75, 0) * one[2] * 0.62))
		var line := BoxMesh.new()
		line.material = Grounds.plain(DARK)
		into.add_child(Grounds.many(line, cracks))


## Lanes to race along, their paint kicked away in places, and hurdles.
static func reflex(into: Node3D) -> void:
	var lines: Array = []
	for i in range(4):
		var x: float = -0.86
		var n: int = i * 3
		while x < 0.86:
			var long: float = minf([0.52, 0.2, 0.38, 0.11, 0.3][n % 5], 0.86 - x)
			lines.append([Vector3(x + long * 0.5, 0.012, -0.5 + i * 0.34), Vector3(long, 0.008, 0.022 if n % 3 != 1 else 0.013)])
			x += long + [0.0, 0.035, 0.012, 0.05][n % 4]
			n += 1
	Grounds._boxes(into, Color("e8dcc4"), lines)
	var hurdles: Array = []
	for x: float in [-0.75, 0.0, 0.75]:
		hurdles.append([Vector3(x, 0.17, -0.6), Vector3(0.44, 0.045, 0.03)])
		hurdles.append([Vector3(x - 0.2, 0.09, -0.6), Vector3(0.03, 0.18, 0.03)])
		hurdles.append([Vector3(x + 0.2, 0.09, -0.6), Vector3(0.03, 0.18, 0.03)])
	# A long low one across the lanes, which runners clear.
	hurdles.append([Vector3(0, 0.1, 0.05), Vector3(0.03, 0.03, 0.96)])
	for z: float in [-0.42, 0.05, 0.52]:
		hurdles.append([Vector3(0, 0.05, z), Vector3(0.03, 0.1, 0.03)])
	Grounds._boxes(into, Color("d8d2c4"), hurdles)


## The gate to the city is the entrance of a work site: striped posts, a striped
## bar with lamps over the road, boards and cones beside it, and the city's
## orange sign. The way through and the ground before it stay clear.
static func gate(into: Node3D, patch: float, back: float) -> void:
	var site := Node3D.new()
	site.name = "WorkSite"
	site.position.z = -back
	into.add_child(site)
	var side: float = 0.62 * patch
	for x: float in [-side, side]:
		_striped(site, Vector3(x, 0.95, 0), Vector3(0.3, 1.9, 0.3), 7, true)
		Grounds._boxes(site, DARK, [[Vector3(x, 0.09, 0), Vector3(0.5, 0.18, 0.5)]])
	_striped(site, Vector3(0, 1.8, 0), Vector3(1.24 * patch + 0.7, 0.18, 0.2), 15, false)
	Grounds._balls(site, Grounds.plain(Color("ffb03a"), true), [[Vector3(-side, 2.02, 0), Vector3.ONE * 0.22], [Vector3(side, 2.02, 0), Vector3.ONE * 0.22]], 12)
	for way: float in [-1.0, 1.0]:
		var x: float = way * 0.93 * patch
		_striped(site, Vector3(x, 0.62, 0.35), Vector3(0.36 * patch, 0.2, 0.06), 6, false)
		Grounds._boxes(site, DARK, [[Vector3(x - 0.14 * patch, 0.36, 0.35), Vector3(0.07, 0.72, 0.07)], [Vector3(x + 0.14 * patch, 0.36, 0.35), Vector3(0.07, 0.72, 0.07)]])
		for i in range(2):
			_cone(site, Vector3(way * (0.72 + 0.3 * i) * patch, 0, 0.72 + 0.12 * i))
	_sign(site, Vector3(1.17 * patch, 0, -0.1), patch)


## A length of alternating hazard paint.
static func _striped(into: Node3D, at: Vector3, size: Vector3, count: int, upright: bool) -> void:
	var paints: Array = [[], []]
	for i in range(count):
		var along: float = (i + 0.5) / count - 0.5
		if upright:
			paints[i % 2].append([at + Vector3(0, along * size.y, 0), Vector3(size.x, size.y / count, size.z)])
		else:
			paints[i % 2].append([at + Vector3(along * size.x, 0, 0), Vector3(size.x / count, size.y, size.z)])
	Grounds._boxes(into, HAZARD, paints[0])
	Grounds._boxes(into, DARK, paints[1])


static func _cone(into: Node3D, at: Vector3) -> void:
	for one: Array in [[0.0, 0.24, 0.5, SIGN], [0.17, 0.155, 0.13, Color("f0e8d8")]]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.02 if one[0] == 0.0 else 0.1
		cone.bottom_radius = 0.18 if one[0] == 0.0 else 0.145
		cone.height = one[2]
		cone.radial_segments = 12
		cone.material = Grounds.plain(one[3])
		var node := MeshInstance3D.new()
		node.mesh = cone
		node.position = at + Vector3(0, one[0] + one[2] * 0.5 + 0.03, 0)
		into.add_child(node)
	Grounds._boxes(into, SIGN.darkened(0.25), [[at + Vector3(0, 0.03, 0), Vector3(0.42, 0.06, 0.42)]])


## An orange diamond with a wrecking ball swinging at a wall.
static func _sign(into: Node3D, at: Vector3, patch: float) -> void:
	var board := Node3D.new()
	board.position = at
	board.scale = Vector3.ONE * clampf(patch / 3.3, 0.9, 1.6)
	into.add_child(board)
	Grounds._boxes(board, Color("8d8798"), [[Vector3(0, 0.7, 0), Vector3(0.1, 1.4, 0.1)]])
	var plate := BoxMesh.new()
	for one: Array in [[1.02, DARK, 0.05], [0.9, SIGN, 0.07]]:
		var face: BoxMesh = plate.duplicate()
		face.material = Grounds.plain(one[1])
		var places: Array[Transform3D] = [Transform3D(Basis(Vector3.BACK, PI / 4.0).scaled_local(Vector3(one[0], one[0], one[2])), Vector3(0, 1.75, 0.04))]
		board.add_child(Grounds.many(face, places))
	var arm: Array[Transform3D] = []
	for one: Array in [[Vector3(-0.2, 1.72, 0.1), Vector3(0.06, 0.62, 0.02), 0.0], [Vector3(-0.03, 2.0, 0.1), Vector3(0.4, 0.055, 0.02), 0.25], [Vector3(0.05, 1.86, 0.1), Vector3(0.025, 0.34, 0.02), -0.35], [Vector3(-0.2, 1.4, 0.1), Vector3(0.3, 0.1, 0.02), 0.0],
			[Vector3(0.3, 1.5, 0.1), Vector3(0.18, 0.12, 0.02), 0.0], [Vector3(0.33, 1.64, 0.1), Vector3(0.12, 0.1, 0.02), 0.2]]:
		arm.append(Transform3D(Basis(Vector3.BACK, one[2]).scaled_local(one[1]), one[0]))
	plate.material = Grounds.plain(DARK)
	board.add_child(Grounds.many(plate, arm))
	Grounds._balls(board, Grounds.plain(DARK), [[Vector3(0.0, 1.66, 0.1), Vector3(0.18, 0.18, 0.03)]], 14)


## Stitches along the bed's rim, a patch sewn over a tear, and where it has gone
## thin from being stepped on.
static func bed_wear(into: Node3D, at: Vector3, size: Vector2, patch: float) -> void:
	var stitch := BoxMesh.new()
	stitch.size = Vector3(0.05, 0.006, 0.012) * patch
	stitch.material = Grounds.plain(Color("7f9cc4"))
	var places: Array[Transform3D] = []
	var thick: float = 0.13 * patch
	var count: int = roundi((size.x + size.y) * 4.0 / (0.09 * patch))
	for i in range(count):
		var on: Vector3 = Grounds._outline(size, i / float(count))
		var next: Vector3 = Grounds._outline(size, (i + 0.5) / count)
		var dip: float = Grounds.rim_dip(on, size)
		var out: Vector3 = Vector3.UP.cross((next - on).normalized())
		# A little outward of the top, all the way round.
		places.append(Transform3D(Basis(Vector3.UP, atan2(-(next - on).z, (next - on).x)), at + on + out * thick * 0.3 + Vector3(0, 1.71 * thick * dip, 0)))
	into.add_child(Grounds.many(stitch, places))
	for one: Array in [[0.31, Color("4d6a96"), 0.2], [0.69, Color("6b5f86"), 0.16]]:
		var on: Vector3 = Grounds._outline(size, one[0])
		var dip: float = Grounds.rim_dip(on, size)
		var cloth := SphereMesh.new()
		cloth.radius = 0.5
		cloth.height = 1.0
		cloth.radial_segments = 4
		cloth.rings = 6
		cloth.material = Grounds.plain(one[1])
		var lie: Array[Transform3D] = [Transform3D(Basis(Vector3.UP, 0.5).scaled_local(Vector3(one[2], 0.035, one[2]) * patch), at + on + Vector3(0, 1.735 * thick * dip, 0))]
		into.add_child(Grounds.many(cloth, lie))
