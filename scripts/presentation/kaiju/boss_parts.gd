extends RefCounted
## What only a named boss has on its body, so that nobody takes it for a raider
## from afar. `on` is the HardParts building the body. In a colour, alpha is how
## much it glows.
const DARK := Color(0.08, 0.07, 0.1, 0.0)
const SNOW := Color(0.9, 0.95, 1.0, 0.05)


static func grow(on: RefCounted) -> void:
	match on.plan.boss:
		"smokestack":
			_chimneys(on)
			_grate(on)
		"whiteout":
			_drift(on)
			_icicles(on)
		"conductor":
			_pylon(on)
			_baton(on)
		"world_eater":
			_belly_maw(on)
			_skyline(on)
			_halo(on)
		"undertow":
			_lantern(on)
			_mast(on)
		"harvest":
			_leaves(on)
		"winter":
			_pines(on)
			_icicles(on)


static func _post(on: RefCounted, from: Vector3, to: Vector3, thick: float, colour: Color, bone: int, pair: bool, sides: int = 8, tip: float = 1.0) -> void:
	on.mesh.tube(PackedVector3Array([from, to]), PackedFloat32Array([thick, thick * tip]), colour, colour, bone, pair, sides)


## Brick chimneys along its back, the tallest first, with fire in them.
static func _chimneys(on: RefCounted) -> void:
	var brick := Color(0.42, 0.17, 0.11, 0.0)
	var rows: Array = [[0.24, 0.0, 1.9, 0.24], [0.34, 0.42, 1.35, 0.19], [0.46, 0.0, 1.1, 0.2], [0.5, 0.36, 0.8, 0.15]]
	for row: Array in rows:
		var place: Dictionary = on.plan.dorsal(row[0])
		var way: Vector3 = (place.up + Vector3(row[1], 0, 0)).normalized()
		var foot: Vector3 = on.plan.skin(place.at, way)
		var up: Vector3 = Vector3(row[1] * 0.25, 1.0, -0.12).normalized()
		var top: Vector3 = foot + up * row[2]
		var pair: bool = row[1] > 0.0
		_post(on, foot - up * 0.25, top, row[3], brick, place.bone, pair, 10, 0.78)
		for ring: float in [0.45, 0.72, 0.97]:
			_post(on, foot + up * row[2] * (ring - 0.03), foot + up * row[2] * (ring + 0.03), row[3] * (1.18 - 0.22 * ring), brick.darkened(0.4), place.bone, pair, 10)
		on.mesh.ball(top, Vector3(row[3], row[3] * 0.55, row[3]) * 0.68, Color(1.0, 0.5, 0.12, 1.0), place.bone, pair)


## A furnace door in its chest: bars with the fire behind them.
static func _grate(on: RefCounted) -> void:
	var chest: int = on.plan.bone("chest")
	var middle: Vector3 = on.plan.spine[2].at
	var way := Vector3(0, -0.25, 1).normalized()
	var at: Vector3 = on.plan.skin(middle, way)
	var wide: float = on.plan.m.chest * 0.42
	on.mesh.ball(at - way * 0.05, Vector3(wide, wide * 0.8, 0.16), Color(1.0, 0.45, 0.08, 1.0), chest, false)
	for i in range(-2, 3):
		var x: float = i * wide * 0.4
		_post(on, at + Vector3(x, -wide * 0.8, 0.13), at + Vector3(x, wide * 0.8, 0.1), 0.05, DARK, chest, false, 6)


## Snow lies thick along its back.
static func _drift(on: RefCounted) -> void:
	for i in range(9):
		var place: Dictionary = on.plan.dorsal(0.2 + 0.05 * i)
		var wide: float = on.plan.m.chest * (0.62 - 0.035 * i)
		on.mesh.ball(on.plan.skin(place.at, place.up) - place.up * 0.02, Vector3(wide, 0.16 + 0.05 * (i % 3), 0.3), SNOW, place.bone, false)
		for side: float in [0.7]:
			var way: Vector3 = (place.up + Vector3(side, 0, 0)).normalized()
			on.mesh.ball(on.plan.skin(place.at, way), Vector3(wide * 0.5, 0.13, 0.26), SNOW, place.bone, true)


## Ice hangs from its jaw, its arms and its belly.
static func _icicles(on: RefCounted) -> void:
	var clear := Color(0.72, 0.9, 1.0, 0.25)
	var jaw: int = on.plan.bone("jaw")
	for i in range(6):
		var from: Vector3 = on.plan.head_point(0.04 + 0.05 * i, -0.2, 0.45 - 0.09 * i)
		on.mesh.horn(from, Vector3.DOWN, (0.5 if i % 2 == 0 else 0.3) * on.plan.head_size, 0.05, Vector3.ZERO, clear, SNOW, jaw, true, 6)
	for i in range(4):
		var at: Vector3 = on.plan.shoulder_at.lerp(on.plan.elbow_at, 0.2 + 0.2 * i)
		on.mesh.horn(at + Vector3(0, -0.12, 0), Vector3.DOWN, 0.45 - 0.06 * i, 0.06, Vector3.ZERO, clear, SNOW, on.plan.bone("armL"), true, 6)
	for i in range(4):
		var spot: Dictionary = on.plan.spine[2 + i / 2]
		var under: Vector3 = on.plan.skin(spot.at + Vector3(0, 0, -0.2 * (i % 2)), Vector3(0.45, -1, 0).normalized())
		on.mesh.horn(under, Vector3.DOWN, 0.4 - 0.05 * i, 0.06, Vector3.ZERO, clear, SNOW, spot.bone, true, 6)


## Crossbars stand out of its back like a mast for power lines, glass on their ends.
static func _pylon(on: RefCounted) -> void:
	var steel := Color(0.35, 0.38, 0.44, 0.0)
	var spark := Color(1.0, 0.92, 0.45, 1.0)
	var place: Dictionary = on.plan.dorsal(0.24)
	var foot: Vector3 = on.plan.skin(place.at, place.up)
	var top: Vector3 = foot + Vector3(0, 2.3, -0.5)
	for lean: float in [0.16]:
		_post(on, foot + Vector3(lean, -0.2, 0), top + Vector3(0.04, 0, 0), 0.05, steel, place.bone, true, 5)
	for i in range(3):
		var bar: Vector3 = foot.lerp(top, 0.45 + 0.24 * i)
		var wide: float = 1.35 - 0.3 * i
		_post(on, bar, bar + Vector3(wide, 0.06, 0), 0.045, steel, place.bone, true, 5)
		_post(on, foot.lerp(top, 0.3 + 0.24 * i) + Vector3(0.1, 0, 0), bar + Vector3(wide * 0.65, 0.03, 0), 0.03, steel, place.bone, true, 5)
		for end: float in [0.55, 0.98]:
			on.mesh.ball(bar + Vector3(wide * end, -0.13, 0), Vector3(0.08, 0.13, 0.08), spark, place.bone, true)


## A long pale baton in each hand.
static func _baton(on: RefCounted) -> void:
	var hand: int = on.plan.bone("handL")
	var from: Vector3 = on.plan.hand_at
	on.mesh.ball(from, Vector3.ONE * 0.12, DARK, hand, true)
	on.mesh.horn(from, Vector3(0.15, 0.55, 1.0).normalized(), 1.7, 0.05, Vector3.ZERO, Color(1.0, 0.97, 0.88, 0.1), Color(1.0, 0.95, 0.6, 0.9), hand, true, 6)


## A second mouth down its whole front, lit from within.
static func _belly_maw(on: RefCounted) -> void:
	var glow := Color(0.3, 0.03, 0.4, 0.45)
	var tooth := Color(0.93, 0.9, 0.98, 0.0)
	var rows: int = 9
	for i in range(rows):
		var t: float = i / float(rows - 1)
		var middle: Vector3 = on.plan.spine[2].at.lerp(on.plan.spine[4].at, t)
		var bone: int = on.plan.spine[2 if t < 0.35 else (3 if t < 0.7 else 4)].bone
		var gape: float = sin(PI * (0.12 + 0.76 * t)) * on.plan.m.chest * 0.42
		var at: Vector3 = on.plan.skin(middle, Vector3(0, -0.1, 1).normalized())
		on.mesh.ball(at - Vector3(0, 0, 0.1), Vector3(gape, 0.2, 0.13), glow, bone, false)
		var edge: Vector3 = on.plan.skin(middle + Vector3(gape * 0.95, 0, 0), Vector3(0.12, -0.1, 1).normalized())
		on.mesh.horn(edge, Vector3(-1.0, -0.1, 0.4).normalized(), 0.34 + 0.2 * sin(PI * t), 0.08, Vector3(0, 0, -0.3), tooth, tooth.lightened(0.3), bone, true, 6)


## What is left of the last city, stuck in its back with the lights still on.
static func _skyline(on: RefCounted) -> void:
	var lit := Color(1.0, 0.8, 0.4, 0.9)
	for i in range(7):
		var place: Dictionary = on.plan.dorsal(0.2 + 0.05 * i)
		var side: float = [0.0, 0.5, 0.25, 0.65, 0.0, 0.45, 0.2][i]
		var way: Vector3 = (place.up + Vector3(side, 0, 0)).normalized()
		var foot: Vector3 = on.plan.skin(place.at, way)
		var tall: float = [1.35, 0.85, 1.1, 0.6, 1.0, 0.6, 0.7][i]
		var lean: Vector3 = (way + Vector3(0, 0.5, -0.2 + 0.1 * (i % 3))).normalized()
		var wall := Color(0.2, 0.2, 0.28, 0.0).lightened(0.04 * (i % 3))
		var wide: float = 0.2 - 0.012 * i
		_post(on, foot - lean * 0.2, foot + lean * tall, wide, wall, place.bone, side > 0.0, 4)
		for floor_at: float in [0.3, 0.55, 0.8]:
			_post(on, foot + lean * tall * floor_at, foot + lean * (tall * floor_at + 0.06), wide * 1.04, lit, place.bone, side > 0.0, 4)


## Broken pieces of the city circle its head.
static func _halo(on: RefCounted) -> void:
	var head: int = on.plan.bone("head")
	var middle: Vector3 = on.plan.head_at + Vector3(0, 0.35, -0.35) * on.plan.head_size
	var ring: float = on.plan.head_size * 1.15
	for i in range(8):
		var turn: float = PI * (0.06 + 0.88 * i / 7.0) - PI * 0.5
		var way := Vector3(cos(turn), sin(turn), 0.0)
		var big: float = 0.2 + 0.09 * ((i * 5) % 3)
		on.mesh.crystal(middle + way * ring, way.rotated(Vector3.BACK, 0.7), big * 1.7, big * 0.5, Color(0.12, 0.08, 0.2, 0.0), Color(0.7, 0.3, 1.0, 0.85), head, true)


## A light on a stalk before its mouth.
static func _lantern(on: RefCounted) -> void:
	var head: int = on.plan.bone("head")
	var path: PackedVector3Array = []
	var radii: PackedFloat32Array = []
	for k in range(9):
		var t: float = k / 8.0
		path.append(on.plan.head_point(0, 0.24, 0.0) + Vector3(0, 1.1 * sin(t * 2.5), 1.7 * t) * on.plan.head_size)
		radii.append(0.07 - 0.045 * t)
	on.mesh.tube(path, radii, on.hide, on.hide, head, false, 6)
	on.mesh.ball(path[-1] - Vector3(0, 0.14, 0), Vector3(0.2, 0.24, 0.2), Color(0.55, 1.0, 0.9, 1.0), head, false)


## The mast of something it swallowed, with a torn sail.
static func _mast(on: RefCounted) -> void:
	var wood := Color(0.34, 0.23, 0.14, 0.0)
	var cloth := Color(0.82, 0.78, 0.66, 0.0)
	var place: Dictionary = on.plan.dorsal(0.42)
	var foot: Vector3 = on.plan.skin(place.at, place.up)
	var top: Vector3 = foot + Vector3(0.25, 2.5, -0.55)
	_post(on, foot - Vector3(0, 0.3, 0), top, 0.09, wood, place.bone, false, 7, 0.6)
	for row: Array in [[0.55, 0.95], [0.85, 0.6]]:
		var bar: Vector3 = foot.lerp(top, row[0])
		_post(on, bar - Vector3(row[1], 0.1, 0), bar + Vector3(row[1], 0.06, 0), 0.05, wood, place.bone, false, 6)
		on.mesh.plate(bar, Vector3.RIGHT, Vector3.DOWN, [[-0.5, 0.0], [-0.46, 0.55], [-0.2, 0.42], [-0.08, 0.78], [0.12, 0.5], [0.3, 0.72], [0.5, 0.36], [0.5, 0.0]], row[1] * 1.7, 0.02, cloth, cloth.darkened(0.35), place.bone, false)


## A ragged coat of the leaves it took.
static func _leaves(on: RefCounted) -> void:
	var shades: Array[Color] = [Color(0.75, 0.16, 0.08, 0.1), Color(0.9, 0.42, 0.1, 0.1), Color(0.55, 0.1, 0.12, 0.1)]
	var leaf: Array = [[-0.1, 0.0], [-0.42, 0.35], [-0.3, 0.62], [0.0, 1.0], [0.3, 0.62], [0.42, 0.35], [0.1, 0.0]]
	for i in range(14):
		var place: Dictionary = on.plan.dorsal(0.14 + 0.034 * i)
		for k in range(3):
			var way: Vector3 = (place.up + Vector3(0.25 + 0.55 * k, 0, 0)).normalized()
			var out: Vector3 = (way + place.along * 0.9 + Vector3(0, -0.12 * k, 0)).normalized()
			on.mesh.plate(on.plan.skin(place.at, way), out.cross(way).normalized(), out, leaf, 0.72 - 0.02 * i, 0.03, shades[(i + k) % 3], shades[(i + k + 1) % 3], place.bone, true)


## A wood in snow on its shoulders and back.
static func _pines(on: RefCounted) -> void:
	var green := Color(0.1, 0.24, 0.17, 0.0)
	for i in range(6):
		var place: Dictionary = on.plan.dorsal(0.18 + 0.055 * i)
		var side: float = [0.75, 0.2, 0.9, 0.0, 0.6, 0.3][i]
		var foot: Vector3 = on.plan.skin(place.at, (place.up + Vector3(side, 0, 0)).normalized())
		var tall: float = [1.3, 1.0, 0.9, 1.4, 1.0, 0.8][i]
		_post(on, foot - Vector3(0, 0.15, 0), foot + Vector3(0, tall * 0.3, 0), 0.06, Color(0.25, 0.16, 0.1, 0.0), place.bone, side > 0.0, 6)
		for tier in range(3):
			var at: Vector3 = foot + Vector3(0, tall * (0.2 + 0.25 * tier), 0)
			on.mesh.horn(at, Vector3.UP, tall * 0.42, tall * (0.27 - 0.06 * tier), Vector3.ZERO, green, SNOW, place.bone, side > 0.0, 8)
