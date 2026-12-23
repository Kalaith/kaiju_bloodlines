extends RefCounted
## What a power looks like on the body of whoever has it, in the colours of its
## element: smaller on one that was only born with it. `on` is the HardParts
## building the body.


static func grow(on: RefCounted) -> void:
	match on.plan.power:
		"breath":
			_breath(on, on.plan.power_strength)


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
