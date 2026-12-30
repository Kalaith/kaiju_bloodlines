extends RefCounted
## What breeding alone makes of an ordinary part (see rules/variations.gd): added to
## that part, on the same bone. `on` is the HardParts building the body.

## Outlines for `HardMesh.plate`: [along, out].
const HAND: Array = [[-0.12, -0.08], [-0.14, 0.18], [-0.2, 0.62], [0.02, 0.3], [0.1, 0.36], [0.12, 0.86], [0.27, 0.42], [0.36, 0.44], [0.48, 0.92], [0.55, 0.4], [0.64, 0.36], [0.86, 0.72], [0.8, 0.2], [1.1, 0.26], [0.72, -0.06], [0.3, -0.16]]
const AXE: Array = [[-0.16, -0.1], [-0.2, 0.35], [-0.75, 0.78], [-0.4, 0.98], [0.0, 1.06], [0.4, 0.98], [0.75, 0.78], [0.2, 0.35], [0.16, -0.1]]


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


## Antlers that end in a pair of great hands, wider than the body.
static func canopy(on: RefCounted, at: Vector3, grown: float, bone: int) -> void:
	var beam := Vector3(0.88, 0.5, -0.12).normalized()
	var palm: Vector3 = at + beam * 0.75 * grown + Vector3(0, 0.08, 0) * grown
	on.mesh.tube(PackedVector3Array([at - beam * 0.05 * grown, at + beam * 0.4 * grown - Vector3(0, 0.05, 0) * grown, palm]),
			PackedFloat32Array([0.1 * grown, 0.085 * grown, 0.1 * grown]), on.horn_root, on.horn_root.lerp(on.horn_tip, 0.5), bone, true, 9, Vector3.ZERO, 1.0, 1.0)
	on.mesh.plate(palm, Vector3(0.93, 0.32, -0.18).normalized(), Vector3(-0.3, 0.92, 0.25).normalized(), HAND, 1.15 * grown, 0.12 * grown,
			on.horn_root.lerp(on.horn_tip, 0.45), on.horn_tip, bone, true)
	on.mesh.horn(at + beam * 0.35 * grown, Vector3(0.35, 0.35, 0.9).normalized(), 0.5 * grown, 0.06 * grown, Vector3(0, 0.4, 0), on.horn_root, on.horn_tip, bone, true, 8)


## A blade that runs back along the forearm, over claws that can dig.
static func reaping(on: RefCounted, big: float, bone: int) -> void:
	var plan: RefCounted = on.plan
	var girth: float = plan.m.arm_girth
	var arm: Vector3 = (plan.elbow_at - plan.hand_at).normalized()
	var root: Vector3 = plan.skin(plan.hand_at, Vector3(0.75, 0.5, 0.1))
	var length: float = (0.85 + plan.m.arm * 0.5) * big
	var path: PackedVector3Array = []
	var radii: PackedFloat32Array = []
	for i in range(14):
		var t: float = i / 13.0
		path.append(root - arm * 0.1 + (arm * 0.75 * t + Vector3(0.55, 0.25, 0) * sin(t * 1.7) + Vector3(0, 0.35, -0.5) * t * t) * length)
		radii.append(maxf((0.12 + girth * 0.35) * big * pow(1.0 - t, 0.5) * (0.6 + 0.55 * sin(t * PI)), 0.006))
	on.mesh.tube(path, radii, on.horn_root, Color(on.glow, 0.45), bone, true, 10, arm.cross(Vector3(0.5, 0.5, 0)).normalized(), 0.22)


## Straight horns that rise between the ram's curls.
static func four_horns(on: RefCounted, grown: float, bone: int) -> void:
	var at: Vector3 = on.plan.skin(on.plan.head_point(0, 0.03, 0.02), Vector3(0.36, 0.92, 0.05))
	on.mesh.horn(at, Vector3(0.24, 0.95, -0.12).normalized(), 1.05 * grown, 0.095 * grown, Vector3(0.14, 0, -0.3), on.horn_root, on.horn_tip, bone, true, 10)


## A club split by two great blades, above and below, and one to each side.
static func axe(on: RefCounted, tip: Vector3, grown: float, bone: int) -> void:
	var edge := Color(on.horn_tip.lerp(on.glow, 0.5), 0.35)
	for way: Vector3 in [Vector3.UP, Vector3(1, 0.12, 0).normalized()]:
		on.mesh.plate(on.plan.skin(tip, way) - way * 0.08, Vector3.BACK, way, AXE, 0.85 * grown, 0.12 * grown, on.horn_root, edge, bone, way.x > 0.5)
