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
			"wave":
				_wave(on, one.much)
			"bolt":
				_bolt(on, one.much)
			"roots":
				_roots(on, one.much)
			"armour":
				_armour(on, one.much)
			"pull":
				_pull(on, one.much)
			"spit":
				_spit(on, one.much)
			"ember":
				_ember(on)


## Gills that glow, fanned behind the jaw.
static func _wave(on: RefCounted, much: float) -> void:
	var plan: RefCounted = on.plan
	var low: Vector3 = plan.bones[plan.bone("neck")].at
	var way: Vector3 = (plan.head_at - low).normalized()
	for i in range(4):
		var out := Vector3(1, -0.1 + 0.12 * i, 0).normalized()
		var at: Vector3 = plan.skin(low.lerp(plan.head_at, 0.35 + 0.14 * i), out)
		on.mesh.plate(at - out * 0.03, (Vector3(0, 1, 0) - way * way.y).normalized() if absf(way.y) < 0.9 else Vector3(0, 0, 1), (out - way * 0.9).normalized(), [[-0.5, 0.0], [-0.42, 0.5], [0.0, 0.72], [0.42, 0.5], [0.5, 0.0]], plan.m.chest * (0.62 - 0.05 * i) * much, 0.02, Color(on.hide.lerp(on.glow, 0.45), 0.25), Color(on.glow, 1.0), plan.bone("neck"), true)


## Two coils on its shoulders, a spark on the end of each.
static func _bolt(on: RefCounted, much: float) -> void:
	var plan: RefCounted = on.plan
	var place: Dictionary = plan.dorsal(0.24)
	var way: Vector3 = (place.up + Vector3(0.7, 0, 0) - place.along * 0.2).normalized()
	var at: Vector3 = plan.skin(place.at, way)
	var tall: float = plan.m.chest * 1.15 * much
	on.mesh.horn(at, way, tall, tall * 0.1, Vector3.ZERO, on.horn_root, on.horn_root, place.bone, true, 8)
	for i in range(4):
		on.mesh.ball(at + way * tall * (0.25 + 0.18 * i), Vector3(1.0, 0.45, 1.0) * tall * (0.19 - 0.022 * i), Color(on.glow, 0.45), place.bone, true)
	on.mesh.ball(at + way * tall * 1.02, Vector3.ONE * tall * 0.16, Color(on.glow.lerp(Color.WHITE, 0.4), 1.0), place.bone, true)


## Roots wound around its forearms, with buds that glow.
static func _roots(on: RefCounted, much: float) -> void:
	var plan: RefCounted = on.plan
	var bark := Color(0.34, 0.23, 0.14, 0.0)
	var along: Vector3 = plan.hand_at - plan.elbow_at
	var side: Vector3 = along.cross(Vector3.UP).normalized() if along.normalized().abs().y < 0.95 else Vector3.RIGHT
	var other: Vector3 = along.cross(side).normalized()
	for turn: float in [0.0, PI]:
		var path: PackedVector3Array = []
		var radii: PackedFloat32Array = []
		for i in range(12):
			var t: float = i / 11.0
			var out: Vector3 = side * cos(turn + t * 8.0) + other * sin(turn + t * 8.0)
			path.append(plan.skin(plan.elbow_at + along * t * 0.95, out) + out * 0.01)
			radii.append(plan.m.arm_girth * 0.2 * much * (1.0 - 0.5 * t) + 0.008)
			if i % 4 == 2:
				on.mesh.ball(path[-1] + out * 0.03, Vector3.ONE * plan.m.arm_girth * 0.24 * much, Color(on.glow, 0.9), plan.bone("foreL"), true)
		on.mesh.tube(path, radii, bark, bark, plan.bone("foreL"), true, 6)


## Slabs grown over its shoulders, bright where they meet.
static func _armour(on: RefCounted, much: float) -> void:
	var plan: RefCounted = on.plan
	for i in range(3):
		var way := Vector3(0.95 - 0.3 * i, 0.4 + 0.35 * i, 0.3 - 0.25 * i).normalized()
		var at: Vector3 = plan.skin(plan.shoulder_at, way)
		var wide: float = plan.m.chest * (0.85 - 0.12 * i) * much
		on.mesh.plate(at + way * 0.03 * (i + 1), Vector3(0, -way.z, way.y).normalized() if absf(way.x) < 0.95 else Vector3.UP, way.cross(Vector3(0, -way.z, way.y)).normalized(), [[-0.5, 0.0], [-0.25, 0.43], [0.25, 0.43], [0.5, 0.0], [0.25, -0.43], [-0.25, -0.43]], wide, 0.12 * wide, Color(on.glow.lerp(on.horn_tip, 0.6), 0.15), Color(on.glow, 0.9), plan.bone("armL"), true)


## A hole in its chest with a bright rim, and stones that circle it.
static func _pull(on: RefCounted, much: float) -> void:
	var plan: RefCounted = on.plan
	var place: Dictionary = plan.dorsal(0.3)
	var middle: Vector3 = plan.skin(place.at, place.up) + place.up * plan.m.chest * 0.75 * much
	var radius: float = plan.m.chest * 0.42 * much
	on.mesh.ball(middle, Vector3.ONE * radius * 0.8, Color(0.0, 0.0, 0.01, 0.0), place.bone, false)
	var ring: PackedVector3Array = []
	var radii: PackedFloat32Array = []
	for i in range(21):
		var turn: float = TAU * i / 20.0
		ring.append(middle + (Vector3.RIGHT * cos(turn) + (place.along + place.up * 0.35).normalized() * sin(turn)) * radius * 1.35)
		radii.append(radius * 0.09)
	on.mesh.tube(ring, radii, Color(on.glow, 1.0), Color(on.glow, 1.0), place.bone, false, 6)
	for i in range(5):
		var turn: float = TAU * i / 5.0 + 0.4
		on.mesh.crystal(middle + (Vector3.RIGHT * cos(turn) + place.along * sin(turn)) * radius * 1.9 + place.up * 0.1 * sin(i * 2.0), Vector3(sin(i * 1.3), 1, cos(i * 2.1)).normalized(), radius * 0.4, radius * 0.16, on.horn_root, Color(on.glow, 0.5), place.bone, false)


## Swollen sacs at the hinge of its jaw.
static func _spit(on: RefCounted, much: float) -> void:
	var plan: RefCounted = on.plan
	for i in range(3):
		var way := Vector3(1.0, -0.45 + 0.25 * i, -0.1).normalized()
		var radius: float = plan.head_size * (0.17 - 0.035 * i) * much
		var at: Vector3 = plan.skin(plan.head_point(0, -0.12 + 0.03 * i, 0.02 - 0.12 * i), way)
		on.mesh.ball(at + way * radius * 0.25, Vector3.ONE * radius, Color(on.glow.lerp(on.hide, 0.25), 0.7), plan.bone("head"), true)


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
