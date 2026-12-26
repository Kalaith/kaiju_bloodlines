extends RefCounted
## What each district is known by, from simple shapes: [shape, where its middle
## is, size, colour, glow, pattern, turned]. Each becomes one mesh, made once and
## shared by every screen. A raided one stands there broken and shored up.
const LOOK = preload("res://shaders/landmark.gdshader")
const STONE := Color("7d7464")
const STEEL := Color("6f7a86")
const DARK := Color("3a414c")
const RUST := Color("8a4b32")
const LAMP := Color("ffb45c")
const RED := Color("a83a32")
const WOOD := Color("b08a55")
const PLAIN: int = 0
const WINDOWS: int = 1
const COURSES: int = 2
const RIBS: int = 3

static var _made: Dictionary = {}
static var _shapes: Dictionary = {}
static var _paint: ShaderMaterial


static func mesh(id: String, damaged: bool = false) -> ArrayMesh:
	var key: String = id + ("_damaged" if damaged else "")
	if not _made.has(key):
		_made[key] = _join(_broken(id) if damaged else parts(id))
	return _made[key]


static func parts(id: String) -> Array:
	return {"towers": _towers, "foundry": _foundry, "barracks": _barracks, "old_walls": _old_walls, "rail_yard": _rail_yard,
		"night_market": _night_market, "harbour": _harbour, "reservoir": _reservoir}[id].call()


static func _turned(axis: Vector3, angle: float) -> Quaternion:
	return Quaternion(axis, angle)


static func _towers() -> Array:
	var all: Array = [["box", Vector3(0, 0.12, 0), Vector3(1.5, 0.24, 1.5), Color("59636e")],
		["box", Vector3(0, 1.3, 0), Vector3(1.1, 2.2, 1.1), Color("4d7f9c"), 0.0, WINDOWS], ["box", Vector3(0, 3.0, 0), Vector3(0.8, 1.5, 0.8), Color("5b90ac"), 0.0, WINDOWS],
		["box", Vector3(0, 4.1, 0), Vector3(0.5, 0.9, 0.5), Color("76a8c0"), 0.1, WINDOWS], ["cone", Vector3(0, 5.1, 0), Vector3(0.3, 1.3, 0.3), Color("a9c0ca")], ["ball", Vector3(0, 5.75, 0), Vector3.ONE * 0.14, Color("ff5a4a"), 2.0]]
	for high: Array in [[2.42, 1.2], [3.77, 0.9], [4.57, 0.58]]:
		all.append(["box", Vector3(0, high[0], 0), Vector3(high[1], 0.07, high[1]), Color("9fb2bd")])
	# Fins up the corners, and a bridge to the lower wing.
	for x: float in [-0.56, 0.56]:
		all.append(["box", Vector3(x, 1.75, 0.56), Vector3(0.08, 3.1, 0.08), Color("9fb2bd")])
	all.append_array([["box", Vector3(1.35, 0.6, 0), Vector3(0.8, 1.2, 0.8), Color("4d7f9c"), 0.0, WINDOWS], ["box", Vector3(0.75, 0.95, 0), Vector3(0.5, 0.18, 0.3), Color("9fb2bd")],
		["box", Vector3(0, 0.38, 0.62), Vector3(0.44, 0.06, 0.34), Color("9fb2bd")]])
	return all


static func _foundry() -> Array:
	var all: Array = [["box", Vector3(0, 0.5, 0), Vector3(2.4, 1.0, 1.4), RUST, 0.0, COURSES], ["ball", Vector3(0.95, 1.0, -0.1), Vector3(0.8, 0.9, 0.8), Color("e0662c"), 0.5],
		["tube", Vector3(0.95, 1.12, -0.1), Vector3(0.88, 0.1, 0.88), DARK], ["box", Vector3(-1.45, 0.3, 0.2), Vector3(0.6, 0.6, 1.0), Color("6a4a42"), 0.0, COURSES]]
	# A saw of glass roofs, each letting out some of the glow.
	for i in range(4):
		var x: float = -1.0 + i * 0.42
		all.append(["box", Vector3(x, 1.12, 0.12), Vector3(0.46, 0.05, 1.1), DARK, 0.0, RIBS, _turned(Vector3.BACK, 0.5)])
		all.append(["box", Vector3(x + 0.18, 1.12, 0.12), Vector3(0.03, 0.22, 1.02), LAMP, 0.6])
	for one: Array in [[-0.85, 2.8], [-0.2, 3.4]]:
		var top: float = 0.3 + one[1]
		all.append_array([["tube", Vector3(one[0], top * 0.5, -0.5), Vector3(0.42, top, 0.42), Color("7a5348"), 0.0, COURSES], ["tube", Vector3(one[0], top * 0.62, -0.5), Vector3(0.46, 0.1, 0.46), DARK],
			["tube", Vector3(one[0], top - 0.04, -0.5), Vector3(0.5, 0.12, 0.5), DARK], ["tube", Vector3(one[0], top + 0.04, -0.5), Vector3(0.34, 0.06, 0.34), LAMP, 1.2]])
	# Loading bays with their doors and platform.
	for i in range(3):
		all.append(["box", Vector3(-0.8 + i * 0.62, 0.34, 0.71), Vector3(0.42, 0.52, 0.04), DARK if i != 1 else LAMP, 0.0 if i != 1 else 0.7, RIBS if i != 1 else PLAIN])
		all.append(["box", Vector3(-0.8 + i * 0.62, 0.66, 0.78), Vector3(0.5, 0.04, 0.2), STEEL])
	all.append_array([["box", Vector3(-0.2, 0.05, 0.86), Vector3(2.0, 0.1, 0.3), Color("6e6a64")], ["box", Vector3(1.35, 0.5, 0.45), Vector3(0.1, 1.0, 0.1), STEEL],
		["tube", Vector3(0.75, 1.75, -0.5), Vector3(0.14, 1.6, 0.14), STEEL, 0.0, PLAIN, _turned(Vector3.BACK, 1.1)]])
	return all


static func _barracks() -> Array:
	var green := Color("5f6b4a")
	var all: Array = [["box", Vector3(1.0, 0.75, -0.4), Vector3(0.5, 0.5, 0.5), Color("59634a"), 0.0, WINDOWS], ["tube", Vector3(1.0, 1.35, -0.4), Vector3(0.14, 0.9, 0.14), STEEL],
		["ball", Vector3(1.0, 2.0, -0.3), Vector3(1.0, 1.0, 0.26), Color("94a0a4")], ["tube", Vector3(1.0, 2.0, -0.08), Vector3(0.04, 0.4, 0.04), STEEL, 0.0, PLAIN, _turned(Vector3.RIGHT, PI / 2.0)], ["ball", Vector3(1.0, 2.0, 0.12), Vector3.ONE * 0.12, Color("ff5a4a"), 1.6]]
	# Rows of huts, end on, with a door each.
	for i in range(3):
		var x: float = -0.55 + i * 0.72
		all.append_array([["box", Vector3(x, 0.24, 0), Vector3(0.58, 0.48, 1.3), Color("6a7050"), 0.0, WINDOWS], ["roof", Vector3(x, 0.63, 0), Vector3(0.68, 0.32, 1.4), Color("414a35"), 0.0, RIBS],
			["box", Vector3(x, 0.17, 0.66), Vector3(0.16, 0.32, 0.03), Color("d9b06a"), 0.35]])
	# The watchtower: legs with braces, a railing and a lamp.
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.2, 0.2]:
			all.append(["box", Vector3(-1.35 + x, 1.0, z), Vector3(0.07, 2.0, 0.07), STEEL])
	for high: float in [0.6, 1.4]:
		all.append(["box", Vector3(-1.35, high, 0.2), Vector3(0.62, 0.05, 0.04), STEEL, 0.0, PLAIN, _turned(Vector3.BACK, 0.9)])
	all.append_array([["box", Vector3(-1.35, 2.02, 0), Vector3(0.74, 0.08, 0.74), DARK], ["box", Vector3(-1.35, 2.28, 0), Vector3(0.5, 0.44, 0.5), green, 0.0, WINDOWS],
		["cone", Vector3(-1.35, 2.68, 0), Vector3(0.95, 0.36, 0.95), Color("414a35")], ["ball", Vector3(-1.35, 2.2, 0.36), Vector3.ONE * 0.16, Color("fff0c0"), 1.4]])
	return all


static func _old_walls() -> Array:
	var tile := Color("66463f")
	var all: Array = [["box", Vector3(0, 0.8, 0), Vector3(2.0, 1.6, 0.5), STONE, 0.0, COURSES], ["box", Vector3(0, 1.64, 0), Vector3(2.0, 0.08, 0.62), Color("8d8472")],
		["box", Vector3(0, 0.5, 0.2), Vector3(0.6, 1.0, 0.2), LAMP, 0.4], ["tube", Vector3(0, 0.98, 0.22), Vector3(0.6, 0.18, 0.6), LAMP, 0.4, PLAIN, _turned(Vector3.RIGHT, PI / 2.0)]]
	for x: float in [-0.2, 0.0, 0.2]:
		all.append(["box", Vector3(x, 0.62, 0.33), Vector3(0.03, 1.2, 0.03), DARK])
	for i in range(6):
		all.append(["box", Vector3(-0.8 + i * 0.32, 1.78, 0.2), Vector3(0.18, 0.2, 0.14), STONE])
	for side: float in [-1.2, 1.2]:
		all.append_array([["tube", Vector3(side, 1.3, 0), Vector3(0.9, 2.6, 0.9), STONE, 0.0, COURSES], ["tube", Vector3(side, 2.56, 0), Vector3(1.06, 0.14, 1.06), Color("8d8472")],
			["cone", Vector3(side, 3.1, 0), Vector3(1.12, 0.95, 1.12), tile, 0.0, RIBS], ["box", Vector3(side, 1.9, 0.44), Vector3(0.1, 0.32, 0.06), LAMP, 0.8],
			["box", Vector3(side, 1.0, 0.44), Vector3(0.1, 0.32, 0.06), LAMP, 0.8], ["box", Vector3(side, 3.75, 0), Vector3(0.03, 0.5, 0.03), DARK], ["box", Vector3(side + 0.15, 3.9, 0), Vector3(0.28, 0.16, 0.02), RED]])
	return all


static func _rail_yard() -> Array:
	var roof := Color("5d747f")
	var all: Array = [["box", Vector3(0, 0.36, 0), Vector3(2.9, 0.72, 1.5), Color("76543f"), 0.0, COURSES], ["tube", Vector3(0, 0.7, 0), Vector3(1.5, 2.86, 1.5), roof, 0.0, PLAIN, _turned(Vector3.BACK, PI / 2.0)],
		["tube", Vector3(0, 1.46, 0), Vector3(0.22, 2.7, 0.22), Color("b8d0d6"), 0.35, PLAIN, _turned(Vector3.BACK, PI / 2.0)], ["box", Vector3(1.75, 1.3, 0.3), Vector3(0.5, 2.6, 0.5), Color("7a5644"), 0.0, COURSES],
		["box", Vector3(1.75, 2.62, 0.3), Vector3(0.6, 0.08, 0.6), DARK], ["cone", Vector3(1.75, 2.86, 0.3), Vector3(0.6, 0.42, 0.6), DARK], ["tube", Vector3(1.75, 2.2, 0.56), Vector3(0.38, 0.05, 0.38), Color("fff0c0"), 0.9, PLAIN, _turned(Vector3.RIGHT, PI / 2.0)],
		["box", Vector3(1.75, 2.26, 0.6), Vector3(0.03, 0.14, 0.02), DARK], ["box", Vector3(1.79, 2.2, 0.6), Vector3(0.1, 0.03, 0.02), DARK]]
	# Iron ribs over the shed.
	for i in range(6):
		all.append(["tube", Vector3(-1.35 + i * 0.54, 0.7, 0), Vector3(1.58, 0.07, 1.58), DARK, 0.0, PLAIN, _turned(Vector3.BACK, PI / 2.0)])
	# Bays with a train waiting in one, and carriages outside for scale.
	for i in range(4):
		all.append(["box", Vector3(-1.08 + i * 0.66, 0.3, 0.76), Vector3(0.42, 0.52, 0.04), DARK if i % 2 == 0 else LAMP, 0.0 if i % 2 == 0 else 0.5])
	all.append(["box", Vector3(-0.1, 0.62, 0.95), Vector3(3.0, 0.05, 0.42), DARK])
	for i in range(4):
		all.append(["box", Vector3(-1.5 + i * 0.94, 0.3, 0.98), Vector3(0.05, 0.6, 0.05), STEEL])
	for i in range(3):
		all.append_array([["box", Vector3(-1.4 + i * 1.02, 0.24, 1.36), Vector3(0.96, 0.26, 0.3), RED, 0.0, WINDOWS], ["box", Vector3(-1.4 + i * 1.02, 0.39, 1.36), Vector3(0.9, 0.05, 0.26), Color("cfc4a8")]])
	for z: float in [1.24, 1.48]:
		all.append(["box", Vector3(0, 0.04, z), Vector3(4.6, 0.04, 0.03), STEEL])
	return all


static func _night_market() -> Array:
	var lacquer := Color("a5362e")
	var all: Array = [["box", Vector3(0, 2.52, 0), Vector3(3.0, 0.16, 0.34), lacquer], ["box", Vector3(0, 2.66, 0), Vector3(3.4, 0.12, 0.5), DARK, 0.0, RIBS], ["box", Vector3(0, 1.98, 0), Vector3(2.5, 0.14, 0.2), lacquer],
		["box", Vector3(0, 2.25, 0.03), Vector3(0.5, 0.42, 0.14), Color("3d2a35")], ["box", Vector3(0, 2.25, 0.11), Vector3(0.34, 0.26, 0.02), Color("ffc04a"), 0.8]]
	for side: float in [-1.0, 1.0]:
		all.append_array([["tube", Vector3(side * 1.1, 1.2, 0), Vector3(0.24, 2.4, 0.24), lacquer], ["tube", Vector3(side * 1.1, 0.12, 0), Vector3(0.4, 0.24, 0.4), DARK],
			["box", Vector3(side * 1.72, 2.76, 0), Vector3(0.3, 0.1, 0.44), DARK, 0.0, PLAIN, _turned(Vector3.BACK, side * 0.5)]])
	for i in range(5):
		var x: float = (i - 2) * 0.4
		all.append_array([["box", Vector3(x, 1.8, 0.08), Vector3(0.02, 0.24, 0.02), DARK], ["ball", Vector3(x, 1.55, 0.08), Vector3(0.28, 0.36, 0.28), [Color("ff8a3c"), Color("ff5a4a"), Color("ffc04a")][i % 3], 1.1]])
	# Stalls crowding up to both its feet.
	for i in range(4):
		var x: float = [-1.9, -1.55, 1.55, 1.95][i]
		var z: float = 0.2 if i % 2 == 0 else -0.4
		all.append_array([["box", Vector3(x, 0.2, z), Vector3(0.44, 0.4, 0.4), Color("6d4a3a"), 0.15], ["roof", Vector3(x, 0.52, z), Vector3(0.58, 0.2, 0.52), [Color("3f7a78"), Color("b87a34"), Color("76427a"), Color("46699a")][i], 0.0, RIBS]])
	return all


static func _harbour() -> Array:
	var chalk := Color("bdb9ae")
	var crane := Color("b07a2a")
	var all: Array = [["tube", Vector3(-0.9, 1.5, 0), Vector3(0.66, 3.0, 0.66), chalk], ["tube", Vector3(-0.9, 0.12, 0), Vector3(1.2, 0.24, 1.2), Color("6b7072"), 0.0, COURSES], ["tube", Vector3(-0.9, 0.95, 0), Vector3(0.68, 0.5, 0.68), RED],
		["tube", Vector3(-0.9, 2.05, 0), Vector3(0.68, 0.5, 0.68), RED], ["tube", Vector3(-0.9, 3.03, 0), Vector3(0.94, 0.08, 0.94), DARK], ["tube", Vector3(-0.9, 3.25, 0), Vector3(0.44, 0.4, 0.44), Color("fff2b0"), 1.5],
		["cone", Vector3(-0.9, 3.6, 0), Vector3(0.62, 0.34, 0.62), RED], ["box", Vector3(-0.9, 0.42, 0.33), Vector3(0.18, 0.36, 0.05), DARK]]
	# The crane: four legs, a latticed arm, a cabin and a load.
	for x: float in [0.62, 1.12]:
		for z: float in [-0.25, 0.25]:
			all.append(["box", Vector3(x, 0.9, z), Vector3(0.08, 1.8, 0.08), crane])
	all.append_array([["box", Vector3(0.87, 1.82, 0), Vector3(0.66, 0.1, 0.62), crane], ["box", Vector3(0.87, 2.2, 0), Vector3(0.24, 0.8, 0.24), crane], ["box", Vector3(1.4, 2.72, 0.1), Vector3(2.6, 0.06, 0.06), crane], ["box", Vector3(1.4, 2.72, -0.1), Vector3(2.6, 0.06, 0.06), crane],
		["box", Vector3(1.4, 2.92, 0), Vector3(2.4, 0.05, 0.05), crane], ["box", Vector3(1.1, 2.5, 0.2), Vector3(0.3, 0.28, 0.26), Color("5f7f90"), 0.2], ["box", Vector3(0.22, 2.6, 0), Vector3(0.3, 0.34, 0.34), DARK],
		["box", Vector3(2.3, 2.05, 0), Vector3(0.03, 1.3, 0.03), STEEL], ["box", Vector3(2.3, 1.3, 0), Vector3(0.7, 0.3, 0.3), Color("3a6a8a"), 0.0, RIBS]])
	for i in range(8):
		all.append(["box", Vector3(0.4 + i * 0.29, 2.82, 0), Vector3(0.04, 0.26, 0.04), crane, 0.0, PLAIN, _turned(Vector3.BACK, 0.7 if i % 2 == 0 else -0.7)])
	for i in range(5):
		all.append(["box", Vector3(1.7 + (i % 3) * 0.05 + 0.72 * float(i == 2 or i == 4), 0.15 + 0.3 * float(i == 1 or i == 4), -0.3 + 0.36 * float(i == 3)), Vector3(0.68, 0.28, 0.3), [RED, Color("3f7a78"), Color("b87a34"), Color("46699a"), Color("76705f")][i], 0.0, RIBS])
	return all


static func _reservoir() -> Array:
	var wall := Color("7d837f")
	var all: Array = [["box", Vector3(0, 0.8, 0), Vector3(3.6, 1.6, 0.4), wall, 0.0, COURSES], ["box", Vector3(0, 1.64, 0), Vector3(3.7, 0.08, 0.56), Color("949a96")], ["box", Vector3(0, 0.03, 1.0), Vector3(3.2, 0.06, 1.5), Color("2a6a84"), 0.1],
		["box", Vector3(0, 0.72, 0.26), Vector3(0.6, 1.36, 0.06), Color("5fb0cc"), 0.3, RIBS], ["box", Vector3(0, 0.1, 0.5), Vector3(0.9, 0.12, 0.5), Color("a8d4e0"), 0.2]]
	for i in range(7):
		var x: float = -1.5 + i * 0.5
		if i != 3:
			all.append(["box", Vector3(x, 0.6, 0.28), Vector3(0.1, 1.2, 0.24), Color("6d736f")])
			all.append(["box", Vector3(x, 0.28, 0.41), Vector3(0.1, 0.56, 0.12), Color("6d736f")])
	for x: float in [-0.5, 0.5]:
		all.append_array([["box", Vector3(x, 1.35, 0.06), Vector3(0.34, 1.5, 0.6), Color("868c88"), 0.0, COURSES], ["box", Vector3(x, 2.2, 0.06), Vector3(0.36, 0.36, 0.5), Color("5f7f80"), 0.0, WINDOWS], ["roof", Vector3(x, 2.48, 0.06), Vector3(0.5, 0.22, 0.6), DARK]])
	for i in range(13):
		all.append(["box", Vector3(-1.8 + i * 0.3, 1.76, 0.24), Vector3(0.02, 0.18, 0.02), STEEL])
	all.append(["box", Vector3(0, 1.84, 0.24), Vector3(3.62, 0.025, 0.025), STEEL])
	return all


## What a raid leaves of it: its upper half torn off along a slope and lying at
## its foot, and everything still up held by props until the repairs are done.
static func _broken(id: String) -> Array:
	var whole: Array = parts(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var tall: float = 0.0
	var wide: float = 0.0
	for part: Array in whole:
		tall = maxf(tall, part[1].y + part[2].y * 0.5)
		wide = maxf(wide, absf(part[1].x) + part[2].x * 0.5)
	wide = minf(wide, 2.0)
	var all: Array = []
	for one: Array in whole:
		var part: Array = one.duplicate()
		while part.size() < 7:
			part.append([0.0, PLAIN, Quaternion.IDENTITY][part.size() - 4])
		var breaks: float = tall * (0.5 - 0.16 * signf(part[1].x) * minf(absf(part[1].x), 1.0))
		part[4] = part[4] * 0.12
		part[3] = (part[3] as Color).darkened(0.22)
		var bottom: float = part[1].y - part[2].y * 0.5
		if part[1].y + part[2].y * 0.5 <= breaks or part[5] == PLAIN and part[1].y < 0.3:
			all.append(part)
			continue
		if bottom < breaks - 0.2 and part[6] == Quaternion.IDENTITY:
			# Its stump stays up, a little askew.
			var stump: Array = part.duplicate()
			stump[2] = Vector3(part[2].x, breaks - bottom, part[2].z)
			stump[1] = Vector3(part[1].x, bottom + stump[2].y * 0.5, part[1].z)
			stump[6] = Quaternion(Vector3.BACK, rng.randf_range(-0.07, 0.07))
			all.append(stump)
			for i in range(3):
				# Jagged where it tore.
				all.append(["box", Vector3(part[1].x + (i - 1) * part[2].x * 0.3, breaks + rng.randf_range(0.0, 0.12), part[1].z + part[2].z * 0.2), Vector3(part[2].x * 0.26, rng.randf_range(0.2, 0.5), part[2].z * 0.4), part[3], 0.0, part[5], Quaternion(Vector3.BACK, rng.randf_range(-0.3, 0.3))])
			part[2] = Vector3(part[2].x, minf(part[2].y - stump[2].y, 0.9), part[2].z)
		if rng.randf() < 0.5:
			continue
		var small: float = minf(part[2].x, part[2].z) * 0.5
		part[1] = Vector3(clampf(part[1].x, -1.2, 1.2) + rng.randf_range(0.2, 0.9), maxf(small * 0.7, 0.08), 0.75 + rng.randf_range(0.0, 0.5))
		part[6] = Quaternion.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, PI / 2.0 + rng.randf_range(-0.3, 0.3)))
		all.append(part)
	# Raking props on both sides, with a striped barrier in front.
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.1, 0.55]:
			all.append(["box", Vector3(side * (wide + 0.1), tall * 0.22, z), Vector3(0.09, tall * 0.56, 0.09), WOOD, 0.0, PLAIN, Quaternion(Vector3.BACK, side * 0.55)])
		all.append(["box", Vector3(side * (wide + 0.12), tall * 0.2, 0.22), Vector3(0.07, 0.07, 0.8), WOOD])
	for i in range(8):
		all.append(["box", Vector3((i - 3.5) * wide * 0.27, 0.24, 1.55), Vector3(wide * 0.26, 0.16, 0.05), Color("e08a2c") if i % 2 == 0 else Color("e6ddc8"), 0.25 if i % 2 == 0 else 0.1])
	return all


# --- one mesh from all of them ---

static func _join(list: Array) -> ArrayMesh:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = LOOK
	var points: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var colours: PackedColorArray = []
	var where: PackedVector2Array = []
	var look: PackedVector2Array = []
	var order: PackedInt32Array = []
	for part: Array in list:
		var arrays: Array = _shape(part[0])
		var size: Vector3 = part[2]
		var turned := Basis(part[6] if part.size() > 6 else Quaternion.IDENTITY)
		var pattern := Vector2(part[4] if part.size() > 4 else 0.0, part[5] if part.size() > 5 else 0)
		var first: int = points.size()
		for i in range(arrays[Mesh.ARRAY_VERTEX].size()):
			var point: Vector3 = arrays[Mesh.ARRAY_VERTEX][i] * size
			var face: Vector3 = arrays[Mesh.ARRAY_NORMAL][i]
			points.append(part[1] + turned * point)
			normals.append((turned * (face / size)).normalized())
			colours.append(part[3])
			look.append(pattern)
			if part[0] in ["tube", "cone", "ball"]:
				where.append(Vector2(atan2(point.x, point.z) * size.x * 0.5, point.y))
			elif absf(face.y) > 0.9:
				where.append(Vector2(point.x, 0.05))
			else:
				where.append(Vector2(point.z if absf(face.x) > 0.6 else point.x, point.y))
		for index: int in arrays[Mesh.ARRAY_INDEX]:
			order.append(first + index)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_TEX_UV] = where
	arrays[Mesh.ARRAY_TEX_UV2] = look
	arrays[Mesh.ARRAY_INDEX] = order
	var joined := ArrayMesh.new()
	joined.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	joined.surface_set_material(0, _paint)
	return joined


static func _shape(id: String) -> Array:
	if not _shapes.has(id):
		var made: PrimitiveMesh
		match id:
			"tube", "cone":
				made = CylinderMesh.new()
				made.top_radius = 0.5 if id == "tube" else 0.0
				made.bottom_radius = 0.5
				made.height = 1.0
				made.radial_segments = 14
				made.rings = 1
			"ball":
				made = SphereMesh.new()
				made.radius = 0.5
				made.height = 1.0
				made.radial_segments = 14
				made.rings = 7
			"roof":
				made = PrismMesh.new()
			_:
				made = BoxMesh.new()
		_shapes[id] = made.get_mesh_arrays()
	return _shapes[id]
