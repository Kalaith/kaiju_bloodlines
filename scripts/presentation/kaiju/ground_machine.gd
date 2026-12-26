extends Node3D
## A machine of the lab, standing on its training ground or by the fence, at work: bolted together from what
## was at hand, patched and hand-painted. Sized in patches, at the ground's back.
const Grounds = preload("res://scripts/presentation/kaiju/training_grounds.gd")
const PAINT := Color("c4643c")
const CREAM := Color("e6d9b8")
const STEEL := Color("7b8290")
const DARK := Color("3a3d48")
const WOOD := Color("a07c4c")
const WARN := Color("e0b040")

var id: String
var _clock: float = 0.0
## The part that moves, and what glows.
var _moving: Node3D
var _light: StandardMaterial3D


func _init(which: String) -> void:
	id = which
	_moving = Node3D.new()
	call("_build_" + id)
	add_child(_moving)


func _process(delta: float) -> void:
	_clock += delta
	if id == "spa":
		_moving.position.y = 0.055 * sin(_clock * 2.0)
	elif id == "treatment":
		_moving.rotation.y = _clock * 0.75
	elif id == "garden":
		_moving.rotation.z = sin(_clock * 1.5) * 0.035
	elif id == "academy":
		_moving.rotation.x = sin(_clock * 2.0) * 0.15
	elif id == "press":
		# Down slowly, up with a jerk.
		var part: float = fposmod(_clock * 0.35, 1.0)
		_moving.position.y = 0.62 - 0.26 * (smoothstep(0.0, 0.7, part) - smoothstep(0.8, 0.92, part))
	elif id == "press2":
		_moving.rotation.z = 0.55 * sin(_clock * 1.5)
	elif id == "nest":
		_light.albedo_color = Color("ffb060").lightened(0.12 + 0.08 * sin(_clock * 3.0))
	elif id == "cannon":
		# A slow aim, and a kick as it fires.
		var part: float = fposmod(_clock * 0.3, 1.0)
		_moving.rotation.y = 0.3 * sin(_clock * 0.5)
		_moving.position.z = -0.56 - 0.1 * (smoothstep(0.0, 0.02, part) - smoothstep(0.02, 0.25, part))
	elif id == "lasers":
		_moving.position.y = 0.04 * sin(_clock * 1.7)
		_light.albedo_color = Color("ff4a5c").lightened(0.25 + 0.2 * sin(_clock * 9.0))
	elif id == "tank":
		_moving.rotation.z = 0.7 * sin(_clock * 0.8) + 0.06 * sin(_clock * 17.0)
	elif id == "scales":
		_moving.rotation.z = 0.5 * sin(_clock * 0.6)
	elif id == "meter":
		_moving.rotation.y = _clock * 0.9
		_light.albedo_color = Color.from_hsv(fposmod(_clock * 0.08, 1.0), 0.55, 1.0)
	elif id in ["scanner", "scanner2", "scanner3"]:
		_moving.position.y = 0.4 + 0.26 * sin(_clock * 1.2)


func _tube(into: Node3D, colour: Color, from: Vector3, to: Vector3, thick: float, thick_end: float = -1.0) -> void:
	var tube := CylinderMesh.new()
	tube.bottom_radius = thick
	tube.top_radius = thick if thick_end < 0.0 else thick_end
	tube.height = from.distance_to(to)
	tube.radial_segments = 14
	tube.material = Grounds.plain(colour)
	var node := MeshInstance3D.new()
	node.mesh = tube
	node.position = (from + to) * 0.5
	var way: Vector3 = (to - from).normalized()
	if absf(way.y) < 0.999:
		node.quaternion = Quaternion(Vector3.UP, way)
	into.add_child(node)


## Two uprights, a heavy head that comes down between them, and a dented bed.
func _build_press() -> void:
	Grounds._boxes(self, STEEL, [[Vector3(-0.36, 0.5, -0.62), Vector3(0.12, 1.0, 0.16)], [Vector3(0.36, 0.5, -0.62), Vector3(0.12, 1.0, 0.16)]])
	Grounds._boxes(self, PAINT, [[Vector3(0, 1.02, -0.62), Vector3(0.94, 0.16, 0.24)], [Vector3(0, 0.05, -0.62), Vector3(0.9, 0.1, 0.34)]])
	# A plank nailed over the crack.
	Grounds._boxes(self, WOOD, [[Vector3(0.16, 1.04, -0.485), Vector3(0.34, 0.07, 0.02)]])
	_stripes(self, 0.9, Vector3(0, 0.05, -0.44), 0.09)
	_tube(_moving, CREAM, Vector3(0, 0.0, -0.62), Vector3(0, 0.36, -0.62), 0.06)
	Grounds._boxes(_moving, DARK, [[Vector3(0, -0.04, -0.62), Vector3(0.58, 0.14, 0.26)]])
	_stripes(_moving, 0.58, Vector3(0, -0.04, -0.48), 0.1)


## Hand-painted warning stripes, none quite the same width.
func _stripes(into: Node3D, wide: float, at: Vector3, high: float) -> void:
	var boxes: Array = []
	var count: int = roundi(wide / 0.13)
	for i in range(count):
		boxes.append([at + Vector3((i + 0.5) / count * wide - wide * 0.5, 0, 0), Vector3(0.05 + 0.012 * sin(i * 2.7), high, 0.02)])
	Grounds._boxes(into, WARN, boxes)


## A fat barrel on cart wheels, up on a crate behind the wall it fires over.
func _build_cannon() -> void:
	Grounds._boxes(self, WOOD, [[Vector3(0.0, 0.27, -0.72), Vector3(0.6, 0.54, 0.34)]])
	Grounds._boxes(self, DARK, [[Vector3(0.0, 0.12, -0.545), Vector3(0.62, 0.04, 0.02)], [Vector3(0.0, 0.42, -0.545), Vector3(0.62, 0.04, 0.02)]])
	_moving.position = Vector3(0, 0.68, -0.56)
	_tube(_moving, PAINT, Vector3(0, 0, -0.3), Vector3(0, 0.05, 0.22), 0.15, 0.12)
	_tube(_moving, CREAM, Vector3(0, 0.05, 0.22), Vector3(0, 0.06, 0.32), 0.16)
	_tube(_moving, DARK, Vector3(0, 0.06, 0.31), Vector3(0, 0.061, 0.33), 0.115)
	for side: float in [-0.2, 0.2]:
		_tube(_moving, DARK, Vector3(side - 0.03, -0.05, -0.08), Vector3(side + 0.03, -0.05, -0.08), 0.13)
		_tube(_moving, WARN, Vector3(side - 0.035, -0.05, -0.08), Vector3(side + 0.035, -0.05, -0.08), 0.04)
	# What it has already fired.
	Grounds._balls(self, Grounds.plain(Color("8e4a5c")), [[Vector3(-0.82, 0.07, 0.42), Vector3.ONE * 0.15], [Vector3(-0.66, 0.06, 0.52), Vector3.ONE * 0.13], [Vector3(0.84, 0.07, 0.36), Vector3.ONE * 0.15]], 14)


## Two posts with coloured lamps on and red beams between them.
func _build_lasers() -> void:
	_light = Grounds.plain(Color("ff4a5c"), true)
	var beam := BoxMesh.new()
	beam.material = _light
	var beams: Array[Transform3D] = []
	for i in range(4):
		var low: float = 0.14 + i * 0.11
		beams.append(Transform3D(Basis(Vector3.BACK, 0.1 * (1 if i % 2 == 0 else -1)).scaled_local(Vector3(1.72, 0.016, 0.016)), Vector3(0, low, -0.52)))
	_moving.add_child(Grounds.many(beam, beams))
	for side: float in [-0.88, 0.88]:
		Grounds._boxes(self, STEEL, [[Vector3(side, 0.3, -0.52), Vector3(0.09, 0.6, 0.11)]])
		Grounds._boxes(self, PAINT, [[Vector3(side, 0.05, -0.52), Vector3(0.24, 0.1, 0.24)], [Vector3(side, 0.62, -0.52), Vector3(0.16, 0.07, 0.16)]])
		Grounds._balls(self, _light, [[Vector3(side, 0.7, -0.52), Vector3.ONE * 0.12]], 14)
	# One post is held up by a plank.
	_tube(self, WOOD, Vector3(0.88, 0.4, -0.56), Vector3(0.72, 0.0, -0.74), 0.025)


## A boiler lying across the back of the pool, with a porthole and a gauge.
func _build_tank() -> void:
	var low := Node3D.new()
	# Low, not to hide the ground behind it.
	low.scale = Vector3(1.0, 0.68, 0.8)
	low.position.z = -0.14
	add_child(low)
	_tube(low, PAINT, Vector3(-0.62, 0.36, -0.68), Vector3(0.5, 0.36, -0.68), 0.27)
	for at: float in [-0.56, -0.06, 0.44]:
		_tube(low, DARK, Vector3(at - 0.025, 0.36, -0.68), Vector3(at + 0.025, 0.36, -0.68), 0.283)
	Grounds._balls(low, Grounds.plain(PAINT), [[Vector3(-0.62, 0.36, -0.68), Vector3.ONE * 0.53], [Vector3(0.5, 0.36, -0.68), Vector3.ONE * 0.53]], 18)
	# A square patch where it once burst.
	Grounds._boxes(low, CREAM, [[Vector3(-0.32, 0.44, -0.425), Vector3(0.2, 0.16, 0.03)]])
	_tube(low, STEEL, Vector3(0.18, 0.4, -0.44), Vector3(0.18, 0.4, -0.39), 0.12)
	_tube(low, Color("5fc7d8"), Vector3(0.18, 0.4, -0.4), Vector3(0.18, 0.4, -0.38), 0.085)
	# The pipe into the pool, and a chimney.
	_tube(low, STEEL, Vector3(0.74, 0.36, -0.68), Vector3(0.84, 0.36, -0.42), 0.045)
	_tube(low, STEEL, Vector3(0.84, 0.36, -0.42), Vector3(0.8, 0.0, -0.2), 0.045)
	_tube(low, DARK, Vector3(-0.4, 0.6, -0.68), Vector3(-0.4, 0.84, -0.68), 0.05)
	_tube(low, CREAM, Vector3(0.1, 0.7, -0.62), Vector3(0.1, 0.7, -0.59), 0.13)
	_moving.position = Vector3(0.1, 0.476, -0.6)
	Grounds._boxes(_moving, Color("b03030"), [[Vector3(0, 0.04, 0), Vector3(0.022, 0.13, 0.01)]])


## A crane at the side, with a ball on a chain that never quite stops.
func _build_press2() -> void:
	Grounds._boxes(self, PAINT, [[Vector3(-0.8, 0.08, -0.5), Vector3(0.3, 0.16, 0.3)], [Vector3(-0.62, 1.16, -0.5), Vector3(0.56, 0.07, 0.08)]])
	_tube(self, STEEL, Vector3(-0.8, 0.1, -0.5), Vector3(-0.8, 1.18, -0.5), 0.05)
	_tube(self, STEEL, Vector3(-0.8, 0.8, -0.5), Vector3(-0.5, 1.15, -0.5), 0.022)
	_moving.position = Vector3(-0.42, 1.13, -0.5)
	_tube(_moving, DARK, Vector3.ZERO, Vector3(0, -0.5, 0), 0.014)
	Grounds._balls(_moving, Grounds.plain(DARK), [[Vector3(0, -0.6, 0), Vector3.ONE * 0.26]], 16)


## A wall of old mattresses, tied up with string.
func _build_cannon2() -> void:
	for i in range(3):
		var colour: Color = [CREAM, Color("8fb0c8"), Color("d8a0a8")][i]
		Grounds._boxes(self, colour, [[Vector3(-0.86 + 0.03 * i, 0.11 + 0.2 * i, -0.2), Vector3(0.2, 0.18, 0.6)], [Vector3(0.86 - 0.03 * i, 0.11 + 0.2 * i, -0.2), Vector3(0.2, 0.18, 0.6)]])
	for side: float in [-0.84, 0.84]:
		Grounds._boxes(self, WOOD, [[Vector3(side, 0.32, -0.32), Vector3(0.24, 0.66, 0.025)], [Vector3(side, 0.32, -0.06), Vector3(0.24, 0.66, 0.025)]])


## Tall mirrors in mismatched frames, at the back.
func _build_lasers2() -> void:
	for i in range(4):
		var at := Vector3(-0.6 + 0.4 * i, 0.4, -0.68)
		Grounds._boxes(self, [WOOD, PAINT, WARN, STEEL][i], [[at, Vector3(0.32, 0.8 - 0.1 * (i % 2), 0.04), 0.12 * (i - 1.5)]])
		Grounds._boxes(self, Color("bfe4f0"), [[at + Vector3(0, 0, 0.024), Vector3(0.25, 0.7 - 0.1 * (i % 2), 0.03), 0.12 * (i - 1.5)]])


## Sacks of salts beside the pool, and a duck.
func _build_tank2() -> void:
	Grounds._balls(self, Grounds.plain(CREAM), [[Vector3(-0.84, 0.12, -0.4), Vector3(0.24, 0.26, 0.2)], [Vector3(-0.72, 0.1, -0.56), Vector3(0.22, 0.22, 0.2)], [Vector3(-0.8, 0.28, -0.48), Vector3(0.2, 0.18, 0.18)]], 12)
	Grounds._balls(self, Grounds.plain(Color("ffd84a")), [[Vector3(0.62, 0.1, 0.36), Vector3(0.2, 0.14, 0.15)], [Vector3(0.69, 0.2, 0.36), Vector3.ONE * 0.11]], 12)
	Grounds._boxes(self, PAINT, [[Vector3(0.76, 0.19, 0.36), Vector3(0.06, 0.025, 0.06)]])


## Pillows along the head of the bed.
func _build_bed() -> void:
	for i in range(3):
		Grounds._balls(self, Grounds.plain([CREAM, Color("8fb0c8"), Color("d8a0a8")][i]), [[Vector3(-0.62 + 0.62 * i, 0.2, 0.12), Vector3(0.5, 0.2, 0.3)]], 16)


## A heat lamp leaning over the eggs.
func _build_nest() -> void:
	_light = Grounds.plain(Color("ffb060"), true)
	_tube(self, STEEL, Vector3(0.52, 0, -0.1), Vector3(0.46, 0.56, -0.08), 0.022)
	_tube(self, STEEL, Vector3(0.46, 0.56, -0.08), Vector3(0.24, 0.64, -0.02), 0.018)
	_tube(self, PAINT, Vector3(0.24, 0.65, -0.02), Vector3(0.2, 0.53, 0.0), 0.04, 0.12)
	Grounds._balls(self, _light, [[Vector3(0.2, 0.52, 0.0), Vector3.ONE * 0.14]], 12)


## A kennel far too small for anyone here.
func _build_pens() -> void:
	Grounds._boxes(self, WOOD, [[Vector3(0, 0.16, 0), Vector3(0.36, 0.32, 0.36)]])
	Grounds._boxes(self, DARK, [[Vector3(0, 0.13, 0.182), Vector3(0.16, 0.22, 0.01)]])
	for side: float in [-1.0, 1.0]:
		var roof := BoxMesh.new()
		roof.size = Vector3(0.3, 0.035, 0.44)
		roof.material = Grounds.plain(PAINT)
		var node := MeshInstance3D.new()
		node.mesh = roof
		node.position = Vector3(side * 0.11, 0.4, 0)
		node.rotation.z = -side * 0.7
		add_child(node)


## A tower on either side of the watch, with a lamp.
func _build_walls() -> void:
	_light = Grounds.plain(Color("fff0b0"), true)
	# Low, not to hide the grounds behind them.
	scale.y = 0.6
	for side: float in [-1.8, 1.8]:
		for leg: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			_tube(self, WOOD, Vector3(side + leg.x * 0.14, 0, leg.y * 0.14), Vector3(side + leg.x * 0.09, 0.66, leg.y * 0.09), 0.022)
		Grounds._boxes(self, WOOD, [[Vector3(side, 0.68, 0), Vector3(0.34, 0.05, 0.34)], [Vector3(side, 0.8, 0.15), Vector3(0.34, 0.12, 0.03)], [Vector3(side, 0.8, -0.15), Vector3(0.34, 0.12, 0.03)]])
		Grounds._boxes(self, PAINT, [[Vector3(side, 1.06, 0), Vector3(0.4, 0.05, 0.4)]])
		_tube(self, STEEL, Vector3(side, 0.7, 0), Vector3(side, 1.05, 0), 0.02)
		Grounds._balls(self, _light, [[Vector3(side, 0.92, 0.1), Vector3.ONE * 0.13]], 12)


## A cattle scale with a big dial, and a chart of someone's growth.
func _build_scales() -> void:
	Grounds._boxes(self, WOOD, [[Vector3(0, 0.04, 0.0), Vector3(0.56, 0.08, 0.4)]])
	Grounds._boxes(self, STEEL, [[Vector3(0, 0.1, 0.0), Vector3(0.48, 0.04, 0.32)], [Vector3(-0.16, 0.32, -0.2), Vector3(0.05, 0.64, 0.05)]])
	_tube(self, PAINT, Vector3(-0.16, 0.62, -0.21), Vector3(-0.16, 0.62, -0.17), 0.16)
	_tube(self, CREAM, Vector3(-0.16, 0.62, -0.18), Vector3(-0.16, 0.62, -0.16), 0.13)
	_moving.position = Vector3(-0.16, 0.62, -0.15)
	Grounds._boxes(_moving, Color("b03030"), [[Vector3(0, 0.04, 0), Vector3(0.018, 0.12, 0.01)]])
	Grounds._boxes(self, WOOD, [[Vector3(0.16, 0.3, -0.24), Vector3(0.03, 0.6, 0.03)]])
	Grounds._boxes(self, CREAM, [[Vector3(0.16, 0.48, -0.215), Vector3(0.28, 0.34, 0.015)]])
	var bars: Array = []
	for i in range(4):
		var tall: float = 0.07 + i * 0.05
		bars.append([Vector3(0.07 + i * 0.06, 0.34 + tall * 0.5, -0.2), Vector3(0.035, tall, 0.01)])
	Grounds._boxes(self, PAINT, bars)


## A crystal turning in a brass cage on a garden table.
func _build_meter() -> void:
	Grounds._boxes(self, WOOD, [[Vector3(0, 0.27, 0), Vector3(0.46, 0.04, 0.34)], [Vector3(-0.18, 0.13, 0.12), Vector3(0.04, 0.26, 0.04)], [Vector3(0.18, 0.13, 0.12), Vector3(0.04, 0.26, 0.04)],
		[Vector3(-0.18, 0.13, -0.12), Vector3(0.04, 0.26, 0.04)], [Vector3(0.18, 0.13, -0.12), Vector3(0.04, 0.26, 0.04)]])
	_light = Grounds.plain(Color.WHITE, true)
	_moving.position = Vector3(-0.06, 0.5, 0)
	for up: float in [1.0, -1.0]:
		var half := CylinderMesh.new()
		half.bottom_radius = 0.09
		half.top_radius = 0.0
		half.height = 0.16
		half.radial_segments = 6
		half.material = _light
		var node := MeshInstance3D.new()
		node.mesh = half
		node.position.y = 0.08 * up
		node.rotation.x = 0.0 if up > 0.0 else PI
		_moving.add_child(node)
	for i in range(3):
		var angle: float = TAU * i / 3.0 + 0.5
		_tube(self, WARN, Vector3(-0.06 + sin(angle) * 0.14, 0.29, cos(angle) * 0.14), Vector3(-0.06, 0.74, 0), 0.012)
	Grounds._boxes(self, PAINT, [[Vector3(0.15, 0.36, 0), Vector3(0.12, 0.14, 0.18)]])
	Grounds._boxes(self, CREAM, [[Vector3(0.15, 0.37, 0.093), Vector3(0.08, 0.07, 0.01)]])


## The same again, with a dish on top that listens.
func _build_scanner2() -> void:
	_build_scanner()
	_light.albedo_color = Color("d9a0ff")
	_tube(self, CREAM, Vector3(-0.1, 0.96, 0.02), Vector3(-0.1, 1.04, 0.12), 0.03, 0.2)
	_tube(self, STEEL, Vector3(-0.1, 0.82, 0), Vector3(-0.1, 0.98, 0.03), 0.02)


func _build_scanner3() -> void:
	_build_scanner()
	_light.albedo_color = Color("ffd166")
	# A double spiral on top, slowly wound.
	for i in range(9):
		var turn: float = i * 0.7
		Grounds._balls(self, _light if i % 2 == 0 else Grounds.plain(CREAM), [[Vector3(-0.24 + i * 0.06, 0.96 + 0.07 * sin(turn), 0.07 * cos(turn)), Vector3.ONE * 0.035], [Vector3(-0.24 + i * 0.06, 0.96 - 0.07 * sin(turn), -0.07 * cos(turn)), Vector3.ONE * 0.035]], 8)


## A hoop big enough to walk through, with a ring of light going up and down.
func _build_scanner() -> void:
	for side: float in [-0.32, 0.32]:
		_tube(self, STEEL, Vector3(side, 0, 0), Vector3(side, 0.76, 0), 0.045)
		Grounds._boxes(self, PAINT, [[Vector3(side, 0.05, 0), Vector3(0.18, 0.1, 0.2)]])
	Grounds._boxes(self, PAINT, [[Vector3(0, 0.79, 0), Vector3(0.78, 0.1, 0.16)]])
	Grounds._boxes(self, CREAM, [[Vector3(-0.12, 0.79, 0.085), Vector3(0.3, 0.06, 0.01)]])
	_tube(self, DARK, Vector3(0.24, 0.84, 0), Vector3(0.34, 1.02, 0), 0.012)
	_light = Grounds.plain(Color("7dffb0"), true)
	Grounds._balls(self, _light, [[Vector3(0.34, 1.03, 0), Vector3.ONE * 0.05]], 10)
	var beam := BoxMesh.new()
	beam.material = _light
	_moving.add_child(Grounds.many(beam, [Transform3D(Basis.from_scale(Vector3(0.58, 0.014, 0.014)), Vector3.ZERO)] as Array[Transform3D]))


## A stone-lined pool, bamboo spout and bubbles riding the surface.
func _build_spa() -> void:
	var stones: Array = []
	for i in range(32):
		var angle: float = TAU * i / 32
		var size: float = 0.21 + sin(i * 3.7) * 0.025
		var point := Vector3(cos(angle) * 0.88, 0.04, sin(angle) * 0.74)
		stones.append([point, Vector3(size, size * 0.42, size)])
	Grounds._balls(self, Grounds.plain(Color("898781")), stones)
	var bamboo := Color("b6be66")
	_tube(self, bamboo, Vector3(-0.48, 0, -0.58), Vector3(-0.48, 0.48, -0.58), 0.06)
	_tube(self, bamboo, Vector3(-0.48, 0.43, -0.62), Vector3(-0.48, 0.37, -0.29), 0.05)
	_tube(self, Color("86eef6"), Vector3(-0.48, 0.37, -0.29), Vector3(-0.48, 0, -0.23), 0.023)
	var bubbles: Array = []
	for i in range(16):
		var radius: float = 0.025 + i % 4 * 0.011
		bubbles.append([Vector3(sin(i * 3.0) * 0.72, 0.09 + sin(i) * 0.07, cos(i) * 0.45), Vector3.ONE * radius])
	Grounds._balls(_moving, Grounds.plain(Color("c2fbff"), true), bubbles)


## A ring of suspended crystals around a tiled treatment circle.
func _build_treatment() -> void:
	for i in range(7):
		var angle: float = TAU * i / 7
		var foot := Vector3(cos(angle) * 0.68, 0.18, sin(angle) * 0.68)
		var colour := Color.from_hsv(i / 7.0, 0.65, 1.0)
		_tube(_moving, colour, foot, foot + Vector3.UP * 0.17, 0.073, 0.0)
		_tube(_moving, colour.darkened(0.22), foot - Vector3.UP * 0.12, foot, 0.0, 0.073)
	for side: float in [-1.0, 1.0]:
		var base := Vector3(side * 0.65, 0, -0.48)
		_tube(self, DARK, base, base + Vector3.UP * 0.57, 0.12, 0.08)
		_tube(self, Color("7ce7e4"), base + Vector3.UP * 0.4, base + Vector3.UP * 0.52, 0.099)


## Blossoms over a pair of woven mats.
func _build_garden() -> void:
	for side: float in [-1.0, 1.0]:
		var mat := Vector3(side * 0.46, 0.04, 0)
		_tube(self, Color("ad8055"), mat, mat + Vector3.UP * 0.015, 0.33)
		var base := Vector3(side * 0.56, 0, -0.5)
		var fork := base + Vector3(-side * 0.12, 0.46, 0)
		_tube(self, WOOD, base, fork, 0.085, 0.045)
		for i in range(4):
			var twig := fork + Vector3((i - 1.5) * 0.15, 0.12 + sin(i) * 0.17, cos(i) * 0.12)
			_tube(self, WOOD, fork, twig, 0.035, 0.019)
			var blossom := Color("d26f92").lightened(i * 0.05)
			Grounds._balls(_moving, Grounds.plain(blossom), [[twig, Vector3(0.42, 0.17, 0.4)]])


## A chalkboard and hanging targets for demonstrations.
func _build_academy() -> void:
	Grounds._boxes(self, WOOD, [[Vector3(0, 0.48, -0.56), Vector3(1.13, 0.61, 0.08)]])
	Grounds._boxes(self, Color("16443f"), [[Vector3(0, 0.48, -0.51), Vector3(1.04, 0.52, 0.03)]])
	for i in range(5):
		var start := Vector3(-0.43 + i * 0.16, 0.32, -0.48)
		_tube(self, CREAM, start, start + Vector3.UP * (0.09 + i * 0.05), 0.027)
	for side: float in [-1.0, 1.0]:
		var base := Vector3(side * 0.48, 0, -0.56)
		_tube(self, WOOD, base, base + Vector3.UP * 0.84, 0.04)
		var pole := Vector3(side * 0.73, 0, 0.1)
		_tube(self, WOOD, pole, pole + Vector3.UP * 0.36, 0.035)
		var center := pole + Vector3.UP * 0.36
		for i in range(3):
			_tube(_moving, PAINT if i != 1 else CREAM, center, center + Vector3.BACK * (0.05 + i * 0.01), 0.16 - 0.05 * i)
