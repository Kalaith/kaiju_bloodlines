extends Node3D
## A machine standing on its training ground, at work: bolted together from what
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
	if id == "press":
		# Down slowly, up with a jerk.
		var part: float = fposmod(_clock * 0.35, 1.0)
		_moving.position.y = 0.62 - 0.26 * (smoothstep(0.0, 0.7, part) - smoothstep(0.8, 0.92, part))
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
