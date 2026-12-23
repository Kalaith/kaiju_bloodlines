extends RefCounted
## What only one elemental form has on its body, beside its slots' parts.
## `on` is the HardParts building the body.


static func grow(on: RefCounted) -> void:
	match on.plan.last_form:
		"leviathan":
			_leviathan(on)
		"thunderbird":
			_thunderbird(on)
		"greatwood":
			_greatwood(on)
		"frostmaw":
			_frostmaw(on)
		"maw":
			_maw(on)
		"basilisk":
			_basilisk(on)
		"star_drake":
			_star_drake(on)
		"tempest":
			_tempest(on)
		"night_warden":
			_night_warden(on)
		"gravewood":
			_gravewood(on)


## Great flippers, and a fluke at the end of the tail.
static func _leviathan(on: RefCounted) -> void:
	var plan: RefCounted = on.plan
	var web: Color = Color(on.hide.lerp(on.glow, 0.4), 0.1)
	var edge := Color(on.glow, 0.5)
	var flipper: Array = [[-0.22, -0.05], [-0.3, 0.5], [-0.62, 1.1], [-0.5, 1.45], [0.0, 1.05], [0.26, 0.5], [0.24, -0.05]]
	on.mesh.plate(plan.skin(plan.shoulder_at, Vector3(1, -0.1, -0.2)), Vector3(0, 0.15, 1).normalized(), Vector3(1, -0.1, -0.35).normalized(), flipper, 1.05 * on.size, 0.05, web, edge, plan.bone("armL"), true)
	var fluke: Array = [[-0.1, -0.1], [-0.35, 0.5], [-0.95, 1.15], [-0.3, 0.95], [0.12, 0.4], [0.12, -0.1]]
	on.mesh.plate(plan.spine[-1].at, Vector3(0, 0, 1), Vector3(1, 0.12, -0.15).normalized(), fluke, 0.8 * on.size, 0.04, web, edge, plan.bone("tail4"), true)


## A swept crest and a fan of long tail feathers.
static func _thunderbird(on: RefCounted) -> void:
	var plan: RefCounted = on.plan
	var feather: Array = [[0.0, 0.0], [0.4, 0.13], [0.85, 0.12], [1.15, 0.0], [0.85, -0.12], [0.4, -0.13]]
	var dark: Color = Color(on.mark, 0.05)
	var bright := Color(on.glow, 0.8)
	var root: Vector3 = plan.spine[-1].at
	for i in range(4):
		var way := Vector3(0.26 * i, 0.3 - 0.05 * i, -1).normalized()
		on.mesh.plate(root + Vector3(0, 0, 0.12), way, Vector3(way.z, 0, -way.x).normalized(), feather, (1.5 - 0.16 * i) * on.size, 0.025, dark, bright, plan.bone("tail4"), i > 0)
	for i in range(4):
		var way := Vector3(0.14 * i, 0.75 - 0.12 * i, -0.8).normalized()
		on.mesh.plate(plan.skin(plan.head_point(0, 0.03, -0.02), way), way, Vector3(0.2, way.z, -way.y).normalized(), feather, (0.75 - 0.08 * i) * on.size * plan.head_size, 0.02, dark, bright, plan.bone("head"), i > 0)


## Boughs with leaves from its shoulders, and moss hanging under its jaw.
static func _greatwood(on: RefCounted) -> void:
	var plan: RefCounted = on.plan
	var bark := Color(0.3, 0.21, 0.13, 0.0)
	var leaf: Color = Color(on.glow.lerp(Color(0.18, 0.42, 0.1), 0.75), 0.1)
	for i in range(3):
		var way := Vector3(0.75 - 0.25 * i, 0.9, -0.15 - 0.3 * i).normalized()
		var at: Vector3 = plan.skin(plan.shoulder_at, way)
		var tall: float = (1.0 - 0.18 * i) * on.size
		on.mesh.horn(at, way, tall, 0.09 * on.size, Vector3(0.12, 0.25, 0), bark, bark, plan.bone("armL"), true, 7)
		for k in range(4):
			var from: Vector3 = at + way * tall * (0.5 + 0.17 * k) + Vector3(0.12, 0.25, 0) * tall * pow(0.5 + 0.17 * k, 2.0)
			on.mesh.ball(from + Vector3(0.12 * sin(k * 2.3), 0.05, 0.14 * cos(k * 2.9)) * on.size, Vector3(0.2, 0.13, 0.2) * on.size, leaf, plan.bone("armL"), true)
	for i in range(4):
		var from: Vector3 = plan.head_point(0.05 + 0.03 * (i % 2), -0.24, 0.36 - 0.09 * i)
		on.mesh.horn(from, Vector3(0.05, -1, 0), (0.42 - 0.06 * i) * on.size, 0.05 * on.size, Vector3(0, 0, -0.15), leaf, leaf, plan.bone("jaw"), true, 6)


## Tusks of ice from its cheeks, and icicles along its belly.
static func _frostmaw(on: RefCounted) -> void:
	var plan: RefCounted = on.plan
	var deep := Color(on.glow.lerp(on.mark, 0.5), 0.1)
	var clear := Color(on.glow.lerp(Color.WHITE, 0.5), 0.4)
	for i in range(2):
		var way := Vector3(0.6, -0.55 + 0.4 * i, 0.75).normalized()
		on.mesh.horn(plan.skin(plan.head_point(0, -0.06, 0.24 - 0.12 * i), way), way, (0.85 - 0.25 * i) * on.size * plan.head_size, 0.11 * on.size, Vector3(-0.15, 0.55, 0.15), deep, clear, plan.bone("head"), true, 6)
	for i in range(5):
		var place: Dictionary = plan.dorsal(0.24 + 0.075 * i)
		var way: Vector3 = (-place.up + Vector3(0.45, 0, 0)).normalized()
		on.mesh.crystal(plan.skin(place.at, way), Vector3(0.1, -1, 0).normalized(), (0.34 - 0.05 * absf(i - 2.0)) * on.size, 0.055 * on.size, deep, clear, place.bone, true)


## A second mouth down its chest, with nothing at all behind the teeth.
static func _maw(on: RefCounted) -> void:
	var plan: RefCounted = on.plan
	var chest: int = plan.bone("chest")
	var pitch: float = deg_to_rad(clampf(plan.m.pitch, 2.0, 80.0))
	var front: Vector3 = Vector3(0, -cos(pitch) * 0.5, sin(pitch) + 0.35).normalized()
	var up := Vector3(0, front.z, -front.y)
	var middle: Vector3 = plan.bones[chest].at - up * plan.m.chest * 0.1
	var tall: float = plan.m.chest * 0.85
	var black := Color(0.01, 0.0, 0.02, 0.0)
	on.mesh.ball(plan.skin(middle, front) - front * tall * 0.2, Vector3(0.42, 1.0, 0.36) * tall, black, chest, false)
	for i in range(9):
		var turn: float = PI * (i + 0.5) / 9.0
		var out: Vector3 = Vector3.RIGHT * sin(turn) * 0.5 + up * cos(turn) * 1.05
		var at: Vector3 = plan.skin(middle + out * tall * 0.95, front)
		on.mesh.horn(at, (front * 0.7 - out * 0.75).normalized(), 0.34 * tall, 0.075 * tall, -out * 0.25, on.horn_root, on.horn_tip, chest, true, 6)


## A hood spread from its neck, with an eye drawn on either side.
static func _basilisk(on: RefCounted) -> void:
	var plan: RefCounted = on.plan
	var neck: int = plan.bone("neck")
	var low: Vector3 = plan.bones[neck].at
	var way: Vector3 = (plan.head_at - low).normalized()
	var web: Color = Color(on.hide.lerp(on.mark, 0.4), 0.05)
	var edge := Color(on.glow, 0.6)
	var hood: Array = [[-0.1, 0.0], [0.05, 0.42], [0.45, 0.66], [0.85, 0.5], [1.05, 0.0]]
	var out := Vector3(1, 0, -0.12).normalized()
	var from: Vector3 = low.lerp(plan.head_at, 0.1)
	on.mesh.plate(from, way, out, hood, 1.15 * on.size, 0.05, web, edge, neck, true)
	var front: Vector3 = way.cross(out).normalized()
	if front.z < 0.0:
		front = -front
	var eye: Vector3 = from + (way * 0.52 + out * 0.36) * 1.15 * on.size
	on.mesh.ball(eye, Vector3(0.12, 0.12, 0.09) * on.size, edge, neck, true)
	on.mesh.ball(eye + front * 0.05 * on.size, Vector3(0.05, 0.09, 0.07) * on.size, Color(0.02, 0.02, 0.02, 0.0), neck, true)


## Small suns along its back, each in a ring.
static func _star_drake(on: RefCounted) -> void:
	var plan: RefCounted = on.plan
	var core: Color = Color(on.glow.lerp(Color(1.0, 0.95, 0.75), 0.6), 1.0)
	for i in range(6):
		var place: Dictionary = plan.dorsal(0.14 + 0.13 * i)
		var radius: float = (0.17 - 0.017 * i) * on.size
		var at: Vector3 = plan.skin(place.at, place.up) + place.up * radius * 2.1
		on.mesh.ball(at, Vector3.ONE * radius, core, place.bone, false)
		var ring: PackedVector3Array = []
		var radii: PackedFloat32Array = []
		for k in range(17):
			var turn: float = TAU * k / 16.0
			ring.append(at + (Vector3(1, 0.4 * sin(i * 1.9), 0).normalized() * cos(turn) + place.along * sin(turn)) * radius * 1.8)
			radii.append(radius * 0.13)
		on.mesh.tube(ring, radii, Color(on.glow, 0.9), Color(on.glow, 0.9), place.bone, false, 5)


## A bank of cloud around its shoulders, with lightning under it.
static func _tempest(on: RefCounted) -> void:
	var plan: RefCounted = on.plan
	var chest: int = plan.bone("chest")
	var cloud := Color(on.hide.lerp(Color(0.75, 0.82, 0.9), 0.55), 0.03)
	var dark := Color(on.mark.lerp(cloud, 0.45), 0.0)
	for i in range(9):
		var turn: float = PI * i / 8.0
		var way := Vector3(sin(turn), 0.5, -cos(turn)).normalized()
		var at: Vector3 = plan.skin(plan.bones[plan.bone("neck")].at, way) + way * 0.12 * on.size
		on.mesh.ball(at, Vector3(0.3, 0.2, 0.3) * (1.0 + 0.3 * sin(i * 2.6)) * on.size, cloud if i % 2 == 0 else dark, chest, true)
		if i % 3 == 1:
			var last: Vector3 = at
			for k in range(3):
				var next: Vector3 = last + Vector3(0.09 * (1 if k % 2 == 0 else -1), -0.26, 0.05) * on.size
				on.mesh.tube(PackedVector3Array([last, next]), PackedFloat32Array([0.026 * on.size, 0.018 * on.size]), Color(on.glow, 1.0), Color(on.glow, 1.0), chest, true, 5)
				last = next


## A dark sun behind its head, rimmed with light, and a mantle of shards.
static func _night_warden(on: RefCounted) -> void:
	var plan: RefCounted = on.plan
	var head: int = plan.bone("head")
	var middle: Vector3 = plan.head_at + Vector3(0, 0.35, -0.42) * plan.head_size
	var radius: float = 0.8 * plan.head_size * on.size
	var rim: PackedVector3Array = []
	var radii: PackedFloat32Array = []
	for i in range(33):
		var turn: float = TAU * i / 32.0
		rim.append(middle + Vector3(cos(turn), sin(turn), 0) * radius)
		radii.append(0.045 * on.size)
	on.mesh.ball(middle, Vector3(1.0, 1.0, 0.06) * radius, Color(0.0, 0.0, 0.01, 0.0), head, false)
	on.mesh.tube(rim, radii, Color(on.glow, 1.0), Color(on.glow, 1.0), head, false, 6)
	for i in range(8):
		var turn: float = TAU * (i + 0.5) / 16.0
		var way := Vector3(sin(turn), cos(turn), 0)
		on.mesh.horn(middle + way * radius * 1.05, way, (0.42 if i % 2 == 0 else 0.22) * radius, 0.05 * on.size, Vector3.ZERO, Color(on.glow, 0.9), Color(on.glow, 0.4), head, true, 5)


## Dead boughs from its back, hung with lights, and ribs that show.
static func _gravewood(on: RefCounted) -> void:
	var plan: RefCounted = on.plan
	var bark: Color = Color(on.mark.lerp(Color(0.34, 0.3, 0.3), 0.5), 0.0)
	for i in range(4):
		var place: Dictionary = plan.dorsal(0.2 + 0.1 * i)
		var way: Vector3 = (place.up + Vector3(0.45 + 0.12 * (i % 2), 0, 0) + place.along * 0.2).normalized()
		var at: Vector3 = plan.skin(place.at, way)
		var tall: float = (1.15 - 0.17 * i) * on.size
		on.mesh.horn(at, way, tall, 0.1 * on.size, Vector3(0.2, 0.15, -0.1), bark, bark, place.bone, true, 7)
		for k in range(3):
			var t: float = 0.45 + 0.2 * k
			var from: Vector3 = at + way * tall * t + Vector3(0.2, 0.15, -0.1) * tall * t * t
			var twig := Vector3(0.6 if k % 2 == 0 else -0.5, 0.5, 0.45).normalized()
			on.mesh.horn(from, twig, tall * 0.34, 0.035 * on.size, Vector3(0, -0.5, 0), bark, bark, place.bone, true, 5)
			on.mesh.ball(from + twig * tall * 0.32 + Vector3(0, -0.24, 0) * tall, Vector3(0.06, 0.09, 0.06) * on.size, Color(on.glow, 1.0), place.bone, true)
	for i in range(5):
		var place: Dictionary = plan.dorsal(0.22 + 0.055 * i)
		var path: PackedVector3Array = []
		var radii: PackedFloat32Array = []
		for k in range(7):
			var turn: float = 0.9 + 0.27 * k
			var way: Vector3 = (place.up * cos(turn) + Vector3.RIGHT * sin(turn)).normalized()
			path.append(plan.skin(place.at, way) + way * 0.015)
			radii.append(0.05 * on.size * (1.0 - 0.1 * k))
		on.mesh.tube(path, radii, on.horn_tip, on.horn_tip, place.bone, true, 6)
