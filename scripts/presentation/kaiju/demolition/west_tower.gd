extends "res://scripts/presentation/kaiju/demolition/wreck.gd"
## Glass Towers: the vacant west tower comes down floor by floor from below,
## while the east tower looks on across the plaza.
const FLOORS: int = 8
const HIGH: float = 0.62
const WIDE: float = 1.9
## How many floors each blow takes.
const TAKES: Array[int] = [2, 3, 3]


func build() -> void:
	stays = true
	places = [{"at": Vector3(-0.95, 0, 0.25), "way": Vector3(1, 0, -0.12)}, {"at": Vector3(0.95, 0, 0.25), "way": Vector3(-1, 0, -0.12)}, {"at": Vector3(0.1, 0, 0.98), "way": Vector3(-0.45, 0, -1)}]
	room = AABB(Vector3(-2.4, 0, -1.4), Vector3(4.8, 5.7, 3.6))
	tilt = 0.17
	landmark_at = Vector3(6.6, 0, -9.0)
	landmark_size = 1.35
	dust = Color(0.66, 0.68, 0.72)
	_plaza()
	var glass: ShaderMaterial = paint(Color("3f7391"), GLASS, Color("22303c"))
	var stone: ShaderMaterial = paint(Color("8d939a"), CONCRETE, Color("5a6068"))
	var board: ShaderMaterial = paint(Color("9a7a52"), PLANK, Color("4a3826"))
	# When each floor gives way, counted from the bottom.
	var ends: Array = []
	for blow in range(BLOWS):
		for i in range(TAKES[blow]):
			ends.append({"blow": blow, "delay": 0.04 + 0.4 * i})
	for storey in range(FLOORS):
		var base: float = storey * HIGH
		for i in range(4):
			var out := Vector3(i % 2 - 0.5, 0, i / 2 - 0.5)
			var middle: Vector3 = Vector3(0, base + 0.27, 0) + out * WIDE * 0.5
			var part: Dictionary = loose("box", middle, Vector3(WIDE * 0.5 - 0.01, 0.52, WIDE * 0.5 - 0.01), glass)
			_give_way(part, storey, ends, out)
			if storey == 0:
				# Nobody has rented the ground floor for years.
				_give_way(loose("box", middle + Vector3(0, -0.03, out.z * WIDE * 0.5), Vector3(0.62, 0.34, 0.04), board), storey, ends, out)
		for side: float in [-0.5, 0.5]:
			var slab: Dictionary = loose("box", Vector3(side * WIDE * 0.54, base + 0.575, 0), Vector3(WIDE * 0.54, 0.09, WIDE * 1.08), stone)
			_give_way(slab, storey, ends, Vector3(side, 0, rng.randf_range(-0.5, 0.5)))
	var top: float = FLOORS * HIGH
	var steel: ShaderMaterial = paint(Color("6f7a86"))
	for one: Array in [["box", Vector3(-0.4, top + 0.13, -0.3), Vector3(0.7, 0.26, 0.6)], ["tube", Vector3(0.5, top + 0.2, 0.35), Vector3(0.4, 0.4, 0.4)], ["tube", Vector3(0.1, top + 0.5, -0.4), Vector3(0.05, 1.0, 0.05)]]:
		var cap: Dictionary = loose(one[0], one[1], one[2], steel)
		_give_way(cap, FLOORS, ends, Vector3(signf(one[1].x) * 0.6, 0, 0.4))


## Sinks as each floor below it goes, until its own turn.
func _give_way(part: Dictionary, storey: int, ends: Array, out: Vector3) -> void:
	for below in range(mini(storey, FLOORS)):
		drop(part, ends[below].blow, ends[below].delay, HIGH)
	var own: Dictionary = ends[mini(storey, FLOORS - 1)]
	var late: float = 0.12 if storey == FLOORS else 0.0
	var push := Vector3(out.x * rng.randf_range(1.6, 3.6), rng.randf_range(0.6, 1.9), out.z * rng.randf_range(1.8, 4.2))
	throw(part, own.blow, own.delay + late, push, rng.randf_range(0.0, 0.12) + 0.05 * storey)


func _plaza() -> void:
	var tiles: ShaderMaterial = paint(Color("4e5866"), BRICK, Color("394250"), 2.2)
	fixed("box", Vector3(1.6, 0.01, -1.6), Vector3(9.6, 0.05, 8.0), tiles)
	var pot: ShaderMaterial = paint(Color("767d86"), CONCRETE, Color("50565e"))
	var leaf: ShaderMaterial = paint(Color("3f7a52"))
	for x: float in [3.2, 4.8]:
		for z: float in [-3.6, -1.2]:
			fixed("box", Vector3(x, 0.14, z), Vector3(0.5, 0.24, 0.5), pot)
			fixed("ball", Vector3(x, 0.48, z), Vector3(0.52, 0.6, 0.52), leaf)
	fixed("tube", Vector3(4.0, 0.12, -2.4), Vector3(1.3, 0.2, 1.3), pot)
	water(Vector3(4.0, 0.2, -2.4), Vector3(0.8, 0.08, 0.8), Vector2(0.3, 0.3), Color("2a6f8a"))
