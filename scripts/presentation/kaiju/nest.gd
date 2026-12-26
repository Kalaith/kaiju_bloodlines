extends Node3D
## The nest at the front of the paddock, with every egg that waits to hatch in
## it. An egg wears the colours of the kaiju inside, pops in when it is laid
## and rocks harder as its day comes.
const Grounds = preload("res://scripts/presentation/kaiju/training_grounds.gd")
const Genes = preload("res://scripts/rules/genes.gd")

## Everything below is in patches, the room one kaiju has.
const WIDE: float = 0.44
const EGG := Vector3(0.21, 0.29, 0.21)
## More eggs than this lie in a second row, and so on.
const IN_ROW: int = 4

## seed of the kaiju inside -> {node, days, born (seconds since it was laid)}
var _eggs: Dictionary = {}
## The seeds in the order of the run's eggs.
var _order: Array = []
var _time: float = 0.0
var _filled: bool = false


func _init() -> void:
	var straw := RandomNumberGenerator.new()
	straw.seed = 7
	# Old straw under new, the newest on top, and what was kicked out round it.
	for heap: Array in [[Color("7f6630"), 90, 0.0, 0.5], [Color("a8873f"), 120, 0.3, 0.5], [Color("c7a758"), 50, 0.75, 0.9]]:
		var stalk := BoxMesh.new()
		stalk.size = Vector3(0.3, 0.018, 0.018)
		stalk.material = Grounds.plain(heap[0])
		var places: Array[Transform3D] = []
		for i in range(heap[1]):
			var angle: float = straw.randf() * TAU
			var high: float = lerpf(heap[2], 1.0, straw.randf())
			var out: float = WIDE - 0.06 * high + straw.randf_range(-0.05, 0.05)
			var lie := Basis(Vector3.UP, angle + PI * 0.5 + straw.randf_range(-heap[3], heap[3])) * Basis(Vector3.BACK, straw.randf_range(-0.3, 0.3))
			places.append(Transform3D(lie.scaled_local(Vector3(straw.randf_range(0.6, 1.1), 1, 1)), Vector3(cos(angle) * out, 0.03 + high * 0.11, sin(angle) * out * 0.8)))
		for i in range(14):
			# Flat on the floor of it, under the eggs, and a few strays outside.
			var angle: float = straw.randf() * TAU
			var out: float = straw.randf_range(0.02, 0.34) if i < 11 else straw.randf_range(0.54, 0.62)
			places.append(Transform3D(Basis(Vector3.UP, straw.randf() * TAU).scaled_local(Vector3(0.6, 0.7, 0.7)), Vector3(cos(angle) * out, 0.044 if i < 11 else 0.015, sin(angle) * out * 0.8)))
		add_child(Grounds.many(stalk, places))
	var floor := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = WIDE
	disc.bottom_radius = WIDE
	disc.height = 0.04
	disc.material = Grounds.plain(Color("6b5228"))
	floor.mesh = disc
	floor.position.y = 0.02
	floor.scale.z = 0.8
	add_child(floor)


## Shows exactly these eggs (as in `run.eggs`). Those there from the start do
## not pop in.
func show_eggs(eggs: Array[Dictionary]) -> void:
	_order = eggs.map(func(egg: Dictionary) -> int: return int(egg.genome.seed))
	for id: int in _eggs.keys():
		if id not in _order:
			_eggs[id].node.queue_free()
			_eggs.erase(id)
	var rows: int = ceili(float(eggs.size()) / IN_ROW)
	var size: float = 1.0 if eggs.size() <= 3 else (0.8 if rows <= 2 else 1.6 / rows)
	for i in range(eggs.size()):
		var id: int = _order[i]
		if not _eggs.has(id):
			_eggs[id] = {"node": _make_egg(eggs[i].genome), "born": 0.0 if _filled else 9.0}
		var row: int = i / IN_ROW
		var in_row: int = mini(IN_ROW, eggs.size() - row * IN_ROW)
		_eggs[id].days = eggs[i].days
		_eggs[id].size = size
		_eggs[id].node.position = Vector3((i % IN_ROW - (in_row - 1) * 0.5) * 0.235 * size, 0.04, (row - (rows - 1) * 0.5) * 0.26 * size)
	_filled = true


func _make_egg(genome: Dictionary) -> Node3D:
	var colours: Dictionary = Genes.element(genome.element[0])
	var node := Node3D.new()
	add_child(node)
	var shell := SphereMesh.new()
	shell.radius = 0.5
	shell.height = 1.0
	shell.radial_segments = 28
	shell.rings = 14
	shell.material = Grounds.plain(Color(colours.belly))
	(shell.material as StandardMaterial3D).roughness = 0.45
	var body := MeshInstance3D.new()
	body.mesh = shell
	body.scale = EGG
	body.position.y = EGG.y * 0.5
	node.add_child(body)
	# Flat spots lying on the shell.
	var spot := SphereMesh.new()
	spot.radius = 0.5
	spot.height = 1.0
	spot.radial_segments = 12
	spot.rings = 6
	spot.material = Grounds.plain(Color(colours.hide[0]))
	var chance := RandomNumberGenerator.new()
	chance.seed = int(genome.seed)
	var places: Array[Transform3D] = []
	for i in range(16):
		var up: float = lerpf(-0.6, 0.92, (i + 0.5) / 16.0)
		var angle: float = i * 2.4 + chance.randf_range(-0.4, 0.4)
		var way := Vector3(cos(angle) * sqrt(1.0 - up * up), up, sin(angle) * sqrt(1.0 - up * up))
		var wide: float = chance.randf_range(0.14, 0.3)
		places.append(Transform3D(Basis(Quaternion(Vector3.UP, way)).scaled_local(Vector3(wide, 0.05, wide)), way * 0.49))
	body.add_child(Grounds.many(spot, places))
	return node


func _process(delta: float) -> void:
	_time += delta
	for id: int in _eggs:
		var egg: Dictionary = _eggs[id]
		egg.born += delta
		# Out of nothing, a little too big, then right.
		var pop: float = clampf(egg.born / 0.5, 0.0, 1.0)
		egg.node.scale = Vector3.ONE * maxf(egg.size * (pop + sin(pop * PI) * 0.45), 0.001)
		# A short rocking now and then, all but constant on the last day.
		var beat: float = fposmod(_time + id % 7 * 0.6, 1.2 if egg.days <= 1 else 3.5)
		egg.node.rotation.z = sin(beat * 22.0) * maxf(0.7 - beat, 0.0) * (0.42 if egg.days <= 1 else 0.14)


## Above the egg at that place in the run's list, for the days it has left.
func over_egg(index: int) -> Vector3:
	var egg: Dictionary = _eggs[_order[index]]
	return to_global(egg.node.position + Vector3(0, EGG.y * egg.size + 0.03, 0))


## The near edge, for its sign.
func front() -> Vector3:
	return to_global(Vector3(0, 0, WIDE * 0.8 + 0.06))
