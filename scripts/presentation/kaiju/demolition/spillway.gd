extends "res://scripts/presentation/kaiju/demolition/wreck.gd"
## The Reservoir: the leaking spillway. Water finds its way through the cracks,
## then the slabs give way from the bottom up. The dam behind it stays whole.
const WIDE: float = 2.6
const ROWS: int = 6
const COLUMNS: int = 3
const TOP := Vector3(0, 1.95, -1.5)
const FOOT := Vector3(0, 0.22, 2.0)

var _slab: ShaderMaterial
var _leaks: Array[Dictionary] = []
var _pool: MeshInstance3D
var _opened: float = 0.25


func build() -> void:
	stays = true
	places = [{"at": Vector3(-1.45, 0, 0.75), "way": Vector3(1, 0, -0.05)}, {"at": Vector3(1.45, 0, 0.75), "way": Vector3(-1, 0, -0.05)}, {"at": Vector3(0.3, 0, 2.3), "way": Vector3(-0.45, 0, -1)}]
	room = AABB(Vector3(-3.4, 0, -2.0), Vector3(6.8, 3.0, 5.0))
	tilt = 0.36
	landmark_at = Vector3(7.5, 0, -13.0)
	landmark_size = 1.5
	clearing = Vector2(12.5, 9.0)
	dust = Color(0.72, 0.76, 0.76)
	_dam()
	_slab = paint(Color("a4a8a2"), CONCRETE, Color("6f7a70"))
	_slab.set_shader_parameter("cracks", _opened)
	var wall: ShaderMaterial = paint(Color("8f948f"), CONCRETE, Color("5f6a62"))
	var way: Vector3 = FOOT - TOP
	var slope := Quaternion(Vector3.RIGHT, atan2(-way.y, way.z))
	var long: float = way.length() / ROWS
	fixed("box", Vector3(0, 0.02, 0.6), Vector3(WIDE + 0.5, 0.08, 3.4), paint(Color("5c5a4a"), CONCRETE, Color("46493a"), 0.6))
	for row in range(ROWS):
		var middle: Vector3 = TOP.lerp(FOOT, (row + 0.5) / ROWS)
		# The foot goes first, then whatever leaned on it.
		var blow: int = 1 if row >= 3 else 2
		var late: float = 0.06 + 0.13 * (ROWS - 1 - row if row >= 3 else 2 - row)
		for column in range(COLUMNS):
			var x: float = (column - 1) * WIDE / COLUMNS
			var slab: Dictionary = loose("box", middle + Vector3(x, 0, 0), Vector3(WIDE / COLUMNS - 0.02, 0.17, long - 0.02), _slab, slope)
			# After the first blow they no longer lie even.
			var shifted: Vector3 = slab.at + Vector3(0, rng.randf_range(-0.07, 0.03), 0)
			fold(slab, 0, rng.randf_range(0.0, 0.15), shifted, slope * Quaternion.from_euler(Vector3(rng.randf_range(-0.09, 0.09), 0, rng.randf_range(-0.09, 0.09))), 0.3)
			throw(slab, blow, late + rng.randf_range(0.0, 0.12), Vector3(x * rng.randf_range(0.3, 1.2), rng.randf_range(0.0, 0.8), rng.randf_range(0.2, 1.5)), rng.randf_range(0.0, 0.2))
			# What carried it.
			if column != 1 and middle.y > 0.5:
				var leg: Dictionary = loose("box", Vector3(x, middle.y * 0.5 - 0.05, middle.z), Vector3(0.2, middle.y - 0.1, 0.2), wall)
				tip(leg, blow, late, Vector3(x, 0.05, middle.z), Vector3(1, 0, rng.randf_range(-0.7, 0.7)), rng.randf_range(1.3, 1.5), 0.5)
		for side: float in [-1.0, 1.0]:
			var curb: Dictionary = loose("box", middle + Vector3(side * (WIDE * 0.5 + 0.07), 0.12, 0), Vector3(0.15, 0.46, long - 0.01), wall, slope)
			throw(curb, blow, late + 0.05, Vector3(side * rng.randf_range(0.3, 1.0), rng.randf_range(0.2, 1.0), rng.randf_range(0.0, 1.0)), 0.04)
	_spring_leaks(slope, way)


## Thin water over the slabs: a trickle at first, sheets of it after a blow.
func _spring_leaks(slope: Quaternion, way: Vector3) -> void:
	for i in range(7):
		var along: float = rng.randf_range(0.06, 0.5)
		var long: float = way.length() * rng.randf_range(0.35, 0.48)
		var x: float = (i - 3) * 0.33 + rng.randf_range(-0.1, 0.1)
		var start: Vector3 = TOP + way * along + Vector3(x, 0.13, 0)
		var node: MeshInstance3D = water(start, Vector3.ONE, Vector2(0.0, 0.6), Color("1b5367"))
		_leaks.append({"node": node, "from": start, "slope": slope, "long": long, "wide": rng.randf_range(0.06, 0.13), "seen": 0.35 if i % 3 == 0 else 0.0})
	_pool = water(Vector3(0, 0.07, 2.3), Vector3(0.6, 0.03, 0.3), Vector2(0.05, 0.3), Color("123f4e"), "tube")


func live(delta: float) -> void:
	var broken: bool = since[2] >= 0.0
	var much: float = 0.35
	if since[0] >= 0.0:
		much = 1.0
		_opened = move_toward(_opened, 1.0, delta * 1.6)
		_slab.set_shader_parameter("cracks", _opened)
	for leak in _leaks:
		var wanted: float = much if leak.seen > 0.0 or since[0] >= 0.0 else 0.0
		if since[1] >= 0.0:
			wanted = 0.0
		leak.seen = move_toward(leak.seen, wanted, delta * (0.7 if wanted > 0.0 else 4.0))
		leak.node.visible = leak.seen > 0.02
		var long: float = maxf(leak.long * leak.seen, 0.01)
		var down: Vector3 = leak.slope * Vector3(0, 0, long * 0.5)
		leak.node.transform = Transform3D(Basis(leak.slope).scaled_local(Vector3(leak.wide * (0.6 + leak.seen), 0.02, long)), leak.from + down)
	var spill: float = 0.35 if since[0] < 0.0 else (1.0 if since[1] < 0.0 else (2.0 if not broken else 2.7))
	var size: Vector3 = _pool.scale.lerp(Vector3(1.9 * spill, 0.03, 0.72 * spill), minf(delta * 1.2, 1.0))
	_pool.scale = size
	_pool.position.z = 2.3 - 0.12 * spill


func _dam() -> void:
	var stone: ShaderMaterial = paint(Color("b0b5b0"), CONCRETE, Color("7c867e"), 1.6)
	var rim: ShaderMaterial = paint(Color("8c938f"), CONCRETE, Color("646d67"))
	fixed("box", Vector3(0, 1.2, -2.2), Vector3(18.0, 2.4, 1.0), stone)
	fixed("box", Vector3(0, 2.45, -2.2), Vector3(18.0, 0.14, 1.2), rim)
	for i in range(9):
		var x: float = (i - 4) * 2.1
		if absf(x) > 0.5:
			fixed("box", Vector3(x, 1.0, -1.6), Vector3(0.36, 2.0, 0.5), rim)
			fixed("box", Vector3(x, 2.7, -1.75), Vector3(0.1, 0.4, 0.1), rim)
	fixed("box", Vector3(0, 2.85, -1.75), Vector3(18.0, 0.06, 0.06), rim)
	# The closed gate at the head of the spillway.
	fixed("box", Vector3(0, 2.05, -1.66), Vector3(WIDE, 0.7, 0.1), paint(Color("3f6a7a"), PLATE, Color("7a4a2c")))
	water(Vector3(0, 1.0, -6.6), Vector3(18.0, 2.0, 7.8))
