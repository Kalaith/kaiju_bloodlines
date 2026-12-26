extends "res://scripts/presentation/kaiju/demolition/wreck.gd"
## The Foundry: the old furnace's shell buckles where it is struck, then peels
## open and spills its firebricks over the casting floor.
const STAVES: int = 12
const RINGS: int = 3
const HIGH: float = 0.95
const RADIUS: Array[float] = [1.12, 1.02, 0.86]


func build() -> void:
	stays = true
	places = [{"at": Vector3(-1.1, 0, 0.3), "way": Vector3(1, 0, -0.15)}, {"at": Vector3(1.1, 0, 0.3), "way": Vector3(-1, 0, -0.15)}, {"at": Vector3(0.2, 0, 1.15), "way": Vector3(-0.45, 0, -1)}]
	room = AABB(Vector3(-2.5, 0, -1.4), Vector3(5.0, 4.0, 4.2))
	tilt = 0.26
	mood = "evening"
	landmark_at = Vector3(5.4, 0, -10.0)
	landmark_size = 1.7
	dust = Color(0.6, 0.42, 0.32)
	_casting_floor()
	var shell: ShaderMaterial = paint(Color("6d7075"), PLATE, Color("7c4229"))
	var fire: ShaderMaterial = paint(Color("c97842"), BRICK, Color("5e3524"), 0.9)
	var band: ShaderMaterial = paint(Color("45484e"), PLATE, Color("5a3324"))
	for ring in range(RINGS):
		for i in range(STAVES):
			_stave(ring, i, shell, band)
		_lining(ring, fire)
	_top(shell, band)


func _stave(ring: int, i: int, shell: ShaderMaterial, band: ShaderMaterial) -> void:
	var angle: float = TAU * (i + 0.5) / STAVES
	var out := Vector3(sin(angle), 0, cos(angle))
	var far: float = RADIUS[ring]
	var turned := Quaternion(Vector3.UP, angle)
	var middle: Vector3 = out * far + Vector3(0, (ring + 0.5) * HIGH, 0)
	var size := Vector3(TAU * far / STAVES * 1.06, HIGH, 0.07)
	var plate: Dictionary = loose("box", middle, size, shell, turned)
	var strap: Dictionary = loose("box", middle + Vector3(0, HIGH * 0.46, 0) + out * 0.03, Vector3(size.x * 1.03, 0.1, 0.09), band, turned)
	for blow in range(2):
		# Pushed in on the side that was struck, bulging everywhere else.
		var from: Vector3 = -places[blow].way.normalized()
		var facing: float = out.dot(from)
		var dent: float = (-0.3 * maxf(facing, 0.0) + 0.09 * maxf(-facing, 0.0)) * (1.0 if ring < 2 else 0.6)
		var bent: float = 0.45 * maxf(facing, 0.0) * (1.0 if ring % 2 == 0 else -1.0) + rng.randf_range(-0.08, 0.08)
		for part: Dictionary in [plate, strap]:
			var last: Dictionary = part.moves[-1] if not part.moves.is_empty() else {"at": part.at, "turned": part.turned}
			fold(part, blow, 0.03 * ring, last.at + out * dent - Vector3(0, 0.05 * ring, 0), last.turned * Quaternion(Vector3.RIGHT, bent) * Quaternion(Vector3.FORWARD, rng.randf_range(-0.1, 0.1)), 0.32)
	var late: float = 0.1 + 0.16 * (RINGS - 1 - ring) + rng.randf_range(0.0, 0.1)
	if ring == 0 and out.z < 0.55:
		# The lowest plates open like petals and stay on their foundation.
		var foot: Vector3 = out * far * 0.95
		tip(plate, 2, late, foot, Vector3.UP.cross(out), rng.randf_range(0.9, 1.35), 0.6)
		throw(strap, 2, late, out * rng.randf_range(1.4, 2.4) + Vector3(0, 0.8, 0))
	else:
		throw(plate, 2, late, out * rng.randf_range(1.3, 2.5) + Vector3(0, rng.randf_range(0.2, 1.2), 0.5), 0.05)
		throw(strap, 2, late + 0.04, out * rng.randf_range(1.5, 3.0) + Vector3(0, 1.0, 0.5))


## A wall of firebrick behind the plates, some of it spilling at every blow.
func _lining(ring: int, fire: ShaderMaterial) -> void:
	for row in range(3):
		for i in range(10):
			var angle: float = TAU * (i + 0.5 * (row % 2)) / 10.0
			var out := Vector3(sin(angle), 0, cos(angle))
			var brick: Dictionary = loose("box", out * (RADIUS[ring] - 0.24) + Vector3(0, ring * HIGH + 0.16 + row * 0.31, 0), Vector3(0.44, 0.27, 0.24), fire, Quaternion(Vector3.UP, angle))
			var blow: int = 2
			if ring == 2 and out.z > 0.5:
				blow = 1
			var push: Vector3 = out * rng.randf_range(0.6, 2.4) + Vector3(0, rng.randf_range(0.2, 1.6), rng.randf_range(0.6, 2.6))
			throw(brick, blow, 0.12 + rng.randf_range(0.0, 0.45) + 0.1 * (RINGS - ring), push, rng.randf_range(0.0, 0.3))


func _top(shell: ShaderMaterial, band: ShaderMaterial) -> void:
	var high: float = RINGS * HIGH
	var hood: Dictionary = loose("cone", Vector3(0, high + 0.36, 0), Vector3(1.75, 0.75, 1.75), shell)
	var neck: Dictionary = loose("tube", Vector3(0, high + 0.72, 0), Vector3(0.42, 0.8, 0.42), band)
	# The pipe that carried its gas away.
	var arm: Dictionary = loose("tube", Vector3(0.6, high + 0.98, -0.3), Vector3(0.26, 1.4, 0.26), band, Quaternion(Vector3(0, 0, 1), PI / 2.0 - 0.25))
	for part: Dictionary in [hood, neck, arm]:
		var last_at: Vector3 = part.at
		var last_turned: Quaternion = part.turned
		for blow in range(2):
			var lean := Quaternion(Vector3(0, 0, 1), -0.16 if blow == 0 else 0.34)
			last_at = Vector3(0, high, 0) + lean * (last_at - Vector3(0, high, 0)) - Vector3(0, 0.12, 0)
			last_turned = (lean * last_turned).normalized()
			fold(part, blow, 0.06, last_at, last_turned, 0.4)
	throw(arm, 2, 0.05, Vector3(2.6, 0.6, -0.6))
	throw(neck, 2, 0.15, Vector3(1.0, 0.4, 2.6), 0.1)
	throw(hood, 2, 0.2, Vector3(-0.3, 0.2, 1.7), 0.35)


func _casting_floor() -> void:
	fixed("box", Vector3(0, 0.02, 0.6), Vector3(7.6, 0.07, 6.4), paint(Color("4a3a33"), CONCRETE, Color("2c2320")))
	fixed("tube", Vector3(0, 0.07, 0), Vector3(2.9, 0.12, 2.9), paint(Color("5c5550"), CONCRETE, Color("38312e")))
	# Runners for the iron, still warm out of habit.
	var iron: ShaderMaterial = paint(Color("d8591e"), PLAIN, Color.BLACK, 1.0, 0.9)
	var sand: ShaderMaterial = paint(Color("6b5444"))
	for x: float in [-1.9, 1.9]:
		for i in range(5):
			fixed("box", Vector3(x * (0.55 + 0.16 * i), 0.07, 2.5 + 0.0 * i), Vector3(0.2, 0.07, 0.9), sand)
	fixed("box", Vector3(0, 0.06, 1.95), Vector3(3.8, 0.05, 0.1), iron)
	fixed("box", Vector3(0, 0.06, 1.7), Vector3(0.1, 0.05, 0.5), iron)
