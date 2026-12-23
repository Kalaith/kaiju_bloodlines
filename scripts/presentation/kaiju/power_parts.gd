extends RefCounted
## What a power or a quiet organ looks like on the body of whoever has it, in the colours of its
## element: smaller on one that was only born with it. `on` is the HardParts
## building the body.


static func grow(on: RefCounted) -> void:
	var hearts: int = on.plan.organs.filter(func(one: Dictionary) -> bool: return one.id == "heart").size()
	for i in range(hearts):
		_heart(on, i)
	for one: Dictionary in on.plan.organs:
		match one.id:
			"breath":
				_breath(on, one.much)
			"ember":
				_ember(on)


## A glow in the chest with veins running out from it; two hearts, one above the other.
static func _heart(on: RefCounted, which: int) -> void:
	var plan: RefCounted = on.plan
	var chest: int = plan.bone("chest")
	var pitch: float = deg_to_rad(clampf(plan.m.pitch, 2.0, 80.0))
	# Well forward, or it hides under a body that leans.
	var front: Vector3 = Vector3(0, -cos(pitch) * 0.55, sin(pitch) + 0.35).normalized()
	var up := Vector3(0, sin(pitch), cos(pitch))
	var hot: Color = Color(on.glow.lerp(Color(1.0, 0.12, 0.08), 0.72), 0.55)
	var middle: Vector3 = plan.bones[chest].at + up * plan.m.chest * (0.1 - 0.75 * which)
	var size: float = plan.m.chest * (0.24 - 0.05 * which)
	on.mesh.ball(plan.skin(middle, front) - front * size * 0.72, Vector3.ONE * size, hot, chest, false)
	for i in range(6):
		var turn: float = TAU * (i + 0.5) / 6.0
		var way: Vector3 = Vector3.RIGHT * cos(turn) + up * sin(turn)
		var path: PackedVector3Array = []
		var radii: PackedFloat32Array = []
		for k in range(5):
			var bend: Vector3 = Vector3.RIGHT * sin(k * 1.7 + i) * size * 0.16
			path.append(plan.skin(middle + (way * (0.7 + 0.42 * k) * size + bend), front) + front * 0.004)
			radii.append(size * 0.13 * (1.0 - k * 0.2) + 0.004)
		on.mesh.tube(path, radii, hot, hot, chest, false, 5)


## Glands glowing through the skin under the jaw's hinge.
static func _ember(on: RefCounted) -> void:
	var plan: RefCounted = on.plan
	var neck: int = plan.bone("neck")
	var from: Vector3 = plan.bones[neck].at.lerp(plan.head_at, 0.55)
	var hot: Color = Color(on.glow.lerp(Color(1.0, 0.45, 0.1), 0.65), 0.5)
	for i in range(3):
		var way: Vector3 = Vector3(1.0, 0.35 - 0.4 * i, 0.1).normalized()
		var radius: float = plan.m.chest * (0.17 - 0.03 * i)
		on.mesh.ball(plan.skin(from, way) - way * radius * 0.4, Vector3.ONE * radius, hot, neck, true)


## A glowing throat, and vents down both sides of the neck that it shines through.
static func _breath(on: RefCounted, much: float) -> void:
	var plan: RefCounted = on.plan
	var neck: int = plan.bone("neck")
	var low: Vector3 = plan.bones[neck].at
	var way: Vector3 = (plan.head_at - low).normalized()
	var throat := Vector3(0, -way.z, way.y)
	var hot: Color = Color(on.glow.lerp(Color.WHITE, 0.25), 1.0)
	# Scales that shine through down the throat, narrower towards the jaw.
	for i in range(5):
		var at: Vector3 = plan.skin(low.lerp(plan.head_at, 0.3 + 0.12 * i), throat)
		var wide: float = plan.m.chest * (0.42 - 0.05 * i) * much
		on.mesh.plate(at + throat * 0.01, Vector3.RIGHT, (way + throat * 0.25).normalized(), [[-0.5, 0.1], [0.0, -0.3], [0.5, 0.1], [0.32, 0.26], [0.0, 0.1], [-0.32, 0.26]], wide, 0.03, hot, hot, neck, false)
	for i in range(4):
		var side: Vector3 = (Vector3(1, 0, 0) + throat * 0.15).normalized()
		var from: Vector3 = low.lerp(plan.head_at, 0.3 + 0.15 * i)
		var at: Vector3 = plan.skin(from, side)
		var tall: float = plan.m.chest * (0.36 - 0.05 * i) * much
		on.mesh.plate(at - throat * tall * 0.5 + side * 0.012, throat, (side - way * 0.7).normalized(), [[0.0, 0.0], [0.3, 0.2], [0.75, 0.22], [1.1, 0.0], [0.75, -0.08], [0.3, -0.08]], tall, 0.02, hot, hot, neck, true)
