extends RefCounted
## Senses, on whatever head they grow: a third eye, antennae or heat pits. `on`
## is the HardParts building the body.


static func grow(on: RefCounted) -> void:
	match on.plan.part("senses"):
		"eye":
			_eye(on)
		"antennae":
			_antennae(on)
		"pits":
			_pits(on)


## One tall eye in the middle of the brow, brighter than the others.
static func _eye(on: RefCounted) -> void:
	var plan: RefCounted = on.plan
	var head: int = plan.bone("head")
	var way: Vector3 = (plan.head_forward + Vector3.UP * 0.95).normalized()
	var at: Vector3 = plan.skin(plan.head_point(0, 0.05, 0.1), way)
	var radius: float = 0.1 * plan.head_size * plan.eye_scale
	on.mesh.ball(at - way * radius * 0.35, Vector3.ONE * radius * 1.28, Color(on.horn_root.darkened(0.45), 0.0), head, false)
	on.mesh.ball(at + way * radius * 0.12, Vector3.ONE * radius, Color(on.glow.lerp(Color.WHITE, 0.1), 0.4), head, false)
	on.mesh.ball(at + way * radius * 0.92, Vector3(0.2, 0.6, 0.3) * radius, Color(0.03, 0.02, 0.04, 0.0), head, false)


## Two long feelers, beaded towards glowing tips.
static func _antennae(on: RefCounted) -> void:
	var plan: RefCounted = on.plan
	var head: int = plan.bone("head")
	var long: float = plan.head_size * on.size * 1.05
	var at: Vector3 = plan.skin(plan.head_point(0, 0.03, 0.12), Vector3(0.35, 0.9, 0.3))
	var way := Vector3(0.34, 0.72, 0.6).normalized()
	var path: PackedVector3Array = []
	var radii: PackedFloat32Array = []
	for i in range(13):
		var t: float = i / 12.0
		path.append(at + (way * t + Vector3(0.22, -0.42, 0.3) * t * t) * long)
		radii.append(long * (0.032 - 0.018 * t) * (1.35 if i % 2 == 1 else 0.85))
	on.mesh.tube(path, radii, on.horn_root, on.horn_tip, head, true, 7)
	on.mesh.ball(path[-1], Vector3.ONE * long * 0.06, Color(on.glow, 1.0), head, true)


## A row of glowing pits along each side of the snout.
static func _pits(on: RefCounted) -> void:
	var plan: RefCounted = on.plan
	var head: int = plan.bone("head")
	for i in range(4):
		var way: Vector3 = Vector3(1.0, 0.12, 0.15).normalized()
		var at: Vector3 = plan.skin(plan.head_point(0, -0.03, 0.12 + 0.08 * i), way)
		var radius: float = plan.head_size * (0.042 - 0.005 * i)
		on.mesh.ball(at - way * radius * 0.45, Vector3.ONE * radius * 1.3, Color(on.horn_root.darkened(0.6), 0.0), head, true)
		on.mesh.ball(at + way * radius * 0.35, Vector3.ONE * radius * 0.75, Color(on.glow, 1.0), head, true)
