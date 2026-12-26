extends "res://scripts/presentation/kaiju/demolition/wreck.gd"
## Old Walls: a gap the width of a gate through the stone, with both its sides
## and the guard towers left standing.
const HIGH: float = 1.9
const THICK: float = 0.6
const GAP: float = 2.6
const FAR: float = 4.1
const ROWS: int = 5


func build() -> void:
	places = [{"at": Vector3(-0.95, 0, -0.35), "way": Vector3(0.3, 0, 1)}, {"at": Vector3(0.95, 0, -0.35), "way": Vector3(-0.3, 0, 1)}, {"at": Vector3(0, 0, -0.35), "way": Vector3(0, 0, 1)}]
	room = AABB(Vector3(-4.4, 0, -1.2), Vector3(8.8, 3.2, 3.8))
	tilt = 0.27
	landmark_at = Vector3(0, 0, -14.0)
	landmark_size = 1.9
	dust = Color(0.7, 0.64, 0.52)
	var stone: ShaderMaterial = paint(Color("9a8f78"), BRICK, Color("5a5344"), 1.5)
	var block: ShaderMaterial = paint(Color("a2967e"), CONCRETE, Color("6d6550"))
	var tile: ShaderMaterial = paint(Color("7a4a3e"), PLATE, Color("5c3a33"), 0.7)
	fixed("box", Vector3(0, 0.01, 1.7), Vector3(3.0, 0.04, 3.6), paint(Color("7d7461"), BRICK, Color("58513f"), 1.4))
	for side: float in [-1.0, 1.0]:
		var long: float = FAR - GAP * 0.5
		fixed("box", Vector3(side * (GAP * 0.5 + long * 0.5), HIGH * 0.5, 0), Vector3(long, HIGH, THICK), stone)
		fixed("box", Vector3(side * (GAP * 0.5 + long * 0.5), 0.12, 0), Vector3(long, 0.24, THICK + 0.16), block)
		for i in range(4):
			fixed("box", Vector3(side * (GAP * 0.5 + 0.3 + i * 0.66), HIGH + 0.14, 0.18), Vector3(0.34, 0.28, 0.24), block)
		fixed("tube", Vector3(side * FAR, 1.35, 0), Vector3(1.3, 2.7, 1.3), stone)
		fixed("tube", Vector3(side * FAR, 2.74, 0), Vector3(1.5, 0.2, 1.5), block)
		fixed("cone", Vector3(side * FAR, 3.3, 0), Vector3(1.6, 0.95, 1.6), tile)
		fixed("box", Vector3(side * FAR, 1.9, 0.62), Vector3(0.18, 0.42, 0.1), paint(Color("ffb45c"), PLAIN, Color.BLACK, 1.0, 1.1))
		# Teeth of the broken courses, hidden inside the wall until then.
		for row in range(0, ROWS, 2):
			fixed("box", Vector3(side * (GAP * 0.5 - 0.08), (row + 0.5) * HIGH / ROWS, 0), Vector3(0.24, HIGH / ROWS * 0.94, THICK * 0.9), block)
	var tall: float = HIGH / ROWS
	for row in range(ROWS):
		var count: int = 5 if row % 2 == 0 else 6
		var wide: float = (GAP - (0.4 if row % 2 == 0 else 0.0)) / count
		for i in range(count):
			var x: float = (i - (count - 1) * 0.5) * wide
			for deep: float in [-0.5, 0.5]:
				_block(loose("box", Vector3(x, (row + 0.5) * tall, deep * THICK * 0.5), Vector3(wide * 0.985, tall * 0.98, THICK * 0.49), block), row, x)
	for i in range(4):
		var x: float = (i - 1.5) * 0.66
		_block(loose("box", Vector3(x, HIGH + 0.14, 0.18), Vector3(0.34, 0.28, 0.24), block), ROWS, x)


## The upper courses go where the first two strike, the rest with the last.
func _block(part: Dictionary, row: int, x: float) -> void:
	var blow: int = 2
	if row >= 2:
		blow = 0 if x < 0.0 else 1
	elif rng.randf() < 0.2:
		blow = 0 if x < 0.0 else 1
	var late: float = 0.03 * absf(x) + 0.03 * row + rng.randf_range(0.0, 0.1)
	var push := Vector3(x * rng.randf_range(0.2, 0.9) + rng.randf_range(-0.4, 0.4), rng.randf_range(0.4, 2.0), rng.randf_range(1.6, 3.9))
	# Spread to either side, so that the way through is open.
	if absf(x) < 0.7 and row < 3:
		push.x += signf(x + 0.01) * rng.randf_range(0.8, 1.7)
	throw(part, blow, late, push, rng.randf_range(0.0, 0.18))
