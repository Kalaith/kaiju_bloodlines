extends "res://scripts/presentation/kaiju/demolition/wreck.gd"
## Night Market: a row of old stalls swept away before sundown. Awnings fold and
## frames topple onto each other down the street, under its lanterns.
const STALLS: int = 6
const APART: float = 1.3
const HIGH: float = 1.25
const CLOTHS: Array[Color] = [Color("c8443a"), Color("3f8a86"), Color("d29a3a"), Color("8a4a8c"), Color("4a7ab0"), Color("b8563a")]


func build() -> void:
	for x: float in [-2.6, 0.0, 2.6]:
		places.append({"at": Vector3(x - 0.2, 0, -0.7), "way": Vector3(0.35, 0, 1)})
	room = AABB(Vector3(-4.3, 0, -1.4), Vector3(8.8, 2.5, 4.0))
	tilt = 0.36
	mood = "evening"
	landmark_at = Vector3(0.0, 0, -11.0)
	landmark_size = 1.8
	fixed("box", Vector3(0, 0.01, 0.6), Vector3(12.0, 0.04, 4.6), paint(Color("5d5060"), BRICK, Color("3b3240"), 1.3))
	for i in range(STALLS):
		_stall(i, (i - (STALLS - 1) * 0.5) * APART)
	_lanterns()


func _stall(i: int, x: float) -> void:
	var blow: int = i / 2
	var late: float = 0.04 + 0.3 * (i % 2)
	var wood: ShaderMaterial = paint(Color("8a6240"), PLANK, Color("3c2817"))
	var cloth: ShaderMaterial = paint(CLOTHS[i], CLOTH, Color("f0e2c4"), 0.7)
	var wide: float = APART * 0.8
	# The frame goes over like dominoes, along the street.
	for side: float in [-0.5, 0.5]:
		for deep: float in [-0.42, 0.42]:
			var post: Dictionary = loose("box", Vector3(x + side * wide, HIGH * 0.5, deep), Vector3(0.07, HIGH, 0.07), wood)
			tip(post, blow, late + rng.randf_range(0.0, 0.08), Vector3(x + side * wide, 0.05, deep), Vector3(0.0, rng.randf_range(-0.1, 0.1), -1), rng.randf_range(1.42, 1.52), 0.55)
	for deep: float in [-0.42, 0.42]:
		var beam: Dictionary = loose("box", Vector3(x, HIGH, deep), Vector3(wide + 0.1, 0.07, 0.07), wood)
		throw(beam, blow, late + 0.1, Vector3(rng.randf_range(0.8, 1.6), 0.4, deep * rng.randf_range(0.6, 2.2)), 0.08)
	var shelf: Dictionary = loose("box", Vector3(x, 0.5, 0.36), Vector3(wide, 0.06, 0.44), wood)
	fold(shelf, blow, late + 0.12, Vector3(x + 0.22, 0.2, 0.5), Quaternion.from_euler(Vector3(0.25, rng.randf_range(-0.3, 0.3), -0.28)), 0.35)
	var front: Dictionary = loose("box", Vector3(x, 0.25, 0.54), Vector3(wide, 0.46, 0.05), wood)
	tip(front, blow, late + 0.05, Vector3(x, 0.03, 0.54), Vector3.RIGHT, PI / 2.0 - 0.05, 0.45)
	_awning(x, wide, blow, late, cloth)
	# What was still on sale.
	for n in range(4):
		var fruit: Dictionary = loose("ball", Vector3(x + rng.randf_range(-0.36, 0.36), 0.61, 0.36 + rng.randf_range(-0.12, 0.12)), Vector3.ONE * rng.randf_range(0.13, 0.19), paint([Color("e2803a"), Color("9ec24a"), Color("d8493f")][(i + n) % 3]))
		throw(fruit, blow, late + rng.randf_range(0.1, 0.25), Vector3(rng.randf_range(0.2, 2.2), rng.randf_range(0.8, 2.4), rng.randf_range(0.3, 2.2)))
	var crate: Dictionary = loose("box", Vector3(x + 0.1, 0.17, -0.2), Vector3(0.36, 0.3, 0.32), wood)
	throw(crate, blow, late + 0.05, Vector3(rng.randf_range(0.5, 1.4), 1.2, rng.randf_range(0.4, 1.6)))


## Two panels of cloth over a ridge: they fold shut, then settle on the heap.
func _awning(x: float, wide: float, blow: int, late: float, cloth: ShaderMaterial) -> void:
	for front: float in [1.0, -1.0]:
		var slope := Quaternion(Vector3.RIGHT, front * 0.5)
		var part: Dictionary = loose("box", Vector3(x, HIGH + 0.2, front * 0.3), Vector3(wide + 0.22, 0.035, 0.76), cloth, slope)
		fold(part, blow, late, Vector3(x + 0.35, HIGH * 0.72, front * 0.13), Quaternion(Vector3.FORWARD, 0.5) * Quaternion(Vector3.RIGHT, front * 1.25), 0.28)
		fold(part, blow, late + 0.3, Vector3(x + 0.62, 0.26 + 0.06 * float(front > 0.0), 0.12 + front * 0.26), Quaternion.from_euler(Vector3(front * rng.randf_range(0.05, 0.22), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.16, 0.05))), 0.42)
		if front > 0.0:
			# The scalloped edge in front hangs down with it.
			var edge: Dictionary = loose("box", Vector3(x, HIGH - 0.05, 0.65), Vector3(wide + 0.22, 0.16, 0.03), cloth)
			throw(edge, blow, late + 0.1, Vector3(rng.randf_range(0.5, 1.2), 0.3, rng.randf_range(0.6, 1.3)), 0.03)


func _lanterns() -> void:
	var pole: ShaderMaterial = paint(Color("4a3038"), PLANK, Color("281a20"))
	var wire: ShaderMaterial = paint(Color("2a2228"))
	for x: float in [-4.6, 4.6]:
		for z: float in [-2.9, 1.7]:
			fixed("tube", Vector3(x, 1.15, z), Vector3(0.1, 2.3, 0.1), pole)
	for z: float in [-2.9, 1.7]:
		# In front only the ends, so that nothing hangs before the kaiju.
		for i in range(11):
			var along: float = (i - 5) / 5.0
			var high: float = 1.75 + 0.5 * along * along
			if z < 0.0:
				fixed("box", Vector3(along * 4.6, high + 0.16, z), Vector3(0.96, 0.02, 0.02), wire, Quaternion(Vector3(0, 0, 1), 0.217 * along))
			if z < 0.0 or absi(i - 5) == 5:
				var glow: Color = [Color("ff8a3c"), Color("ff5a4a"), Color("ffc04a")][i % 3]
				fixed("ball", Vector3(along * 4.6, high, z), Vector3(0.24, 0.3, 0.24), paint(glow, PLAIN, Color.BLACK, 1.0, 1.4))
