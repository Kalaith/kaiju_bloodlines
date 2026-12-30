extends RefCounted
## What breeding alone makes of an ordinary part (see rules/variations.gd): added to
## that part, on the same bone. `on` is the HardParts building the body.


## A shell split open by the crystals growing in it, far taller than either.
static func geode(on: RefCounted, grown: float) -> void:
	var root := Color(on.glow.lerp(on.mark, 0.7), 0.15)
	var tip := Color(on.glow, 0.95)
	for step: Array in [[0.2, 0.62, 0.35], [0.31, 1.25, 0.12], [0.42, 1.6, -0.1], [0.53, 1.0, -0.35]]:
		var place: Dictionary = on.plan.dorsal(step[0])
		var out: Vector3 = (place.up - place.along * step[2]).normalized()
		var tall: float = step[1] * grown
		on.mesh.crystal(on.plan.skin(place.at, out) - out * 0.08, out, tall, tall * 0.15, root, tip, on.plan.bone("spine"), false)
		var side: Vector3 = (place.up - place.along * step[2] + Vector3(0.62, 0, 0)).normalized()
		on.mesh.crystal(on.plan.skin(place.at, side) - side * 0.08, side, tall * 0.62, tall * 0.11, root, tip, on.plan.bone("spine"), true)


## Two long prongs that part before the end of a whip tail.
static func fork(on: RefCounted, grown: float) -> void:
	var place: Dictionary = on.plan.dorsal(0.86)
	var girth: float = maxf(on.plan.m.tail_girth * 0.5, 0.1)
	var length: float = (0.55 + 0.42 * on.plan.m.tail) * lerpf(0.75, 1.0, on.size)
	# As bright as the skin it leaves, whose shader takes the same colour as it is.
	var skin: Color = on.hide.linear_to_srgb().darkened(0.12)
	var path: PackedVector3Array = []
	var radii: PackedFloat32Array = []
	for i in range(14):
		var t: float = i / 13.0
		var at: Vector3 = place.at + place.along * length * t + Vector3(0.62 * sin(t * 1.9), 0.75 * t * t, 0) * length
		var radius: float = girth * (1.0 - 0.72 * t)
		at.y = maxf(at.y, radius + 0.03)
		path.append(at)
		radii.append(radius)
	on.mesh.tube(path, radii, skin, skin.darkened(0.25), place.bone, true, 10)
	var way: Vector3 = (path[-1] - path[-3]).normalized()
	on.mesh.horn(path[-1] - way * 0.05, way, 0.4 * grown, radii[-1] * 1.15, Vector3(-0.2, 0.2, 0), on.horn_root, on.horn_tip, place.bone, true, 8)
	for t: int in [5, 8, 11]:
		on.mesh.horn(path[t], Vector3(0.5, 0.85, -0.2).normalized(), 0.2 * grown, 0.045 * grown, Vector3.ZERO, on.horn_root, on.horn_tip, place.bone, true, 7)
