extends "res://scripts/presentation/kaiju/demolition/wreck.gd"
## The Barracks: the condemned mess hall goes flat. Its walls fall outward and
## its roof folds over the long tables, beside the parade ground.
const LONG: float = 5.6
const DEEP: float = 2.4
const WALL: float = 1.0
const RIDGE: float = 1.75
const BAYS: int = 6


func build() -> void:
	places = [{"at": Vector3(-1.85, 0, -1.25), "way": Vector3(0, 0, 1)}, {"at": Vector3(1.85, 0, -1.25), "way": Vector3(0, 0, 1)}, {"at": Vector3(0, 0, -1.25), "way": Vector3(0, 0, 1)}]
	room = AABB(Vector3(-3.4, 0, -1.6), Vector3(7.6, 2.4, 4.8))
	tilt = 0.4
	landmark_at = Vector3(-6.5, 0, -10.5)
	landmark_size = 1.7
	_parade_ground()
	fixed("box", Vector3(0, 0.03, 0), Vector3(LONG + 0.3, 0.08, DEEP + 0.3), paint(Color("7a776c"), CONCRETE, Color("55534b")))
	_tables()
	var wall: ShaderMaterial = paint(Color("8a8b6a"), PLANK, Color("55583f"))
	var frame: ShaderMaterial = paint(Color("5b4a35"), PLANK, Color("33291c"))
	var sheet: ShaderMaterial = paint(Color("65704e"), PLATE, Color("7a4a2c"))
	var wide: float = LONG / BAYS
	for bay in range(BAYS):
		var blow: int = [0, 0, 2, 2, 1, 1][bay]
		var x: float = (bay - (BAYS - 1) * 0.5) * wide
		var late: float = 0.08 + 0.1 * (bay % 2)
		for front: float in [1.0, -1.0]:
			_wall_bay(x, wide, front, blow, late, wall, frame)
			_roof_bay(x, wide, front, blow, late, sheet)
	for end: float in [-1.0, 1.0]:
		var blow: int = 0 if end < 0.0 else 1
		var gable: Dictionary = loose("box", Vector3(end * LONG * 0.5, WALL * 0.5, 0), Vector3(0.07, WALL, DEEP), wall)
		var peak: Dictionary = loose("roof", Vector3(end * LONG * 0.5, WALL + (RIDGE - WALL) * 0.5, 0), Vector3(DEEP, RIDGE - WALL, 0.07), wall, Quaternion(Vector3.UP, PI / 2.0))
		for part: Dictionary in [gable, peak]:
			tip(part, blow, 0.1, Vector3(end * LONG * 0.5, 0.07, 0), Vector3(0, 0, -end), PI / 2.0 - 0.04, 0.75)


## In front it is mostly doors and windows, so the tables show.
func _wall_bay(x: float, wide: float, front: float, blow: int, late: float, wall: ShaderMaterial, frame: ShaderMaterial) -> void:
	var z: float = front * DEEP * 0.5
	var parts: Array[Dictionary] = []
	if front > 0.0:
		parts.append(loose("box", Vector3(x, WALL - 0.1, z), Vector3(wide - 0.02, 0.2, 0.07), wall))
		parts.append(loose("box", Vector3(x - wide * 0.5 + 0.07, WALL * 0.5, z), Vector3(0.12, WALL, 0.09), frame))
		if absf(x) > wide:
			parts.append(loose("box", Vector3(x, 0.15, z), Vector3(wide - 0.02, 0.26, 0.07), wall))
	else:
		parts.append(loose("box", Vector3(x, WALL * 0.5, z), Vector3(wide - 0.02, WALL, 0.07), wall))
	for part in parts:
		tip(part, blow, late, Vector3(x, 0.07, z), Vector3(front, 0, 0), PI / 2.0 - rng.randf_range(0.02, 0.12), 0.6)


## Each sheet slides off the ridge and lies down over what is under it.
func _roof_bay(x: float, wide: float, front: float, blow: int, late: float, sheet: ShaderMaterial) -> void:
	var run: float = DEEP * 0.5 + 0.18
	var slope: float = atan2(RIDGE - WALL, DEEP * 0.5)
	var long: float = run / cos(slope)
	var middle := Vector3(x, RIDGE - sin(slope) * long * 0.5 + 0.03, front * cos(slope) * long * 0.5)
	var part: Dictionary = loose("box", middle, Vector3(wide - 0.015, 0.05, long), sheet, Quaternion(Vector3.RIGHT, front * slope))
	# First the ridge gives and the two halves hang in a V, then they go down.
	var sag := Quaternion(Vector3.RIGHT, -front * 0.3)
	fold(part, blow, late, Vector3(x, 0.92, front * long * 0.44), sag, 0.3)
	var lies := Quaternion.from_euler(Vector3(front * rng.randf_range(0.02, 0.2), rng.randf_range(-0.16, 0.16), rng.randf_range(-0.14, 0.14)))
	fold(part, blow, late + 0.3, Vector3(x + rng.randf_range(-0.08, 0.08), 0.46 + 0.06 * float(front < 0.0), front * long * 0.36 - 0.22), lies, 0.4)


func _tables() -> void:
	var top: ShaderMaterial = paint(Color("b98a55"), PLANK, Color("5a3d22"))
	var leg: ShaderMaterial = paint(Color("6e7378"))
	var cloth: ShaderMaterial = paint(Color("e8dcc0"))
	for i in range(BAYS):
		var x: float = (i - (BAYS - 1) * 0.5) * LONG / BAYS
		fixed("box", Vector3(x, 0.38, 0.1), Vector3(0.36, 0.05, DEEP * 0.88), top)
		for side: float in [-1.0, 1.0]:
			fixed("box", Vector3(x + side * 0.3, 0.22, 0.1), Vector3(0.13, 0.04, DEEP * 0.84), top)
			fixed("box", Vector3(x, 0.2, 0.1 + side * DEEP * 0.36), Vector3(0.3, 0.32, 0.05), leg)
		for z: float in [0.5, 0.85]:
			fixed("tube", Vector3(x + rng.randf_range(-0.08, 0.08), 0.42, z), Vector3(0.15, 0.02, 0.15), cloth)


func _parade_ground() -> void:
	fixed("box", Vector3(0.3, 0.005, 3.1), Vector3(9.4, 0.04, 3.2), paint(Color("6e6a58"), CONCRETE, Color("57543f")))
	var line: ShaderMaterial = paint(Color("d8d2b4"))
	for i in range(9):
		fixed("box", Vector3(-3.7 + i, 0.03, 3.1), Vector3(0.06, 0.02, 1.7), line)
	fixed("box", Vector3(0.3, 0.03, 2.15), Vector3(8.6, 0.02, 0.06), line)
	fixed("tube", Vector3(3.8, 1.3, 1.9), Vector3(0.06, 2.6, 0.06), paint(Color("c9ccd0")))
	fixed("box", Vector3(4.16, 2.36, 1.9), Vector3(0.66, 0.4, 0.02), paint(Color("a33a34"), CLOTH, Color("e0b64a"), 2.0))
