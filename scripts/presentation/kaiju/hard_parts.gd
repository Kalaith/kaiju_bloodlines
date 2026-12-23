extends RefCounted
## Everything on a kaiju that is not skin: eyes, teeth, horns, claws, back
## and tail gear, and what its upbringing and evolved form add. Every piece
## is seated on the real skin through the plan.
const HardMesh = preload("res://scripts/presentation/kaiju/hard_mesh.gd")
const Genes = preload("res://scripts/rules/genes.gd")

## Outlines for `HardMesh.plate`: [along, out].
const MAPLE: Array = [[-0.42, -0.1], [-0.5, 0.3], [-0.3, 0.36], [-0.34, 0.68], [-0.12, 0.66], [0.04, 1.0], [0.16, 0.62], [0.36, 0.6], [0.3, 0.32], [0.5, 0.2], [0.4, -0.1]]
const SCUTE: Array = [[-0.5, 0.0], [-0.36, 0.42], [0.0, 0.6], [0.36, 0.42], [0.5, 0.0], [0.3, -0.36], [-0.3, -0.36]]
const FIN: Array = [[-0.3, -0.1], [-0.2, 0.35], [0.35, 1.0], [0.3, 0.4], [0.3, -0.1]]

var plan: RefCounted
var mesh: RefCounted
var genome: RefCounted
var horn_root: Color
var horn_tip: Color
var glow: Color
var hide: Color
var mark: Color
var size: float


static func build(body_plan: RefCounted) -> Array:
	var it: RefCounted = load("res://scripts/presentation/kaiju/hard_parts.gd").new()
	it.plan = body_plan
	it.genome = body_plan.genome
	it.mesh = HardMesh.new(body_plan.mirror)
	it._paint()
	it.size = body_plan.ornament
	it._eyes()
	it._mouth()
	it._horns()
	it._arms()
	it._feet()
	it._back()
	it._tail()
	it._upbringing()
	return it.mesh.arrays()


func _paint() -> void:
	var element: Dictionary = Genes.element(genome.element[0])
	var bone := Color(element.horn)
	horn_tip = Color(bone, 0.0)
	horn_root = Color(bone.lerp(Color(element.mark), 0.55), 0.0)
	glow = Color(Color(element.glow), 1.0)
	hide = Color(Color(element.hide[genome.hide]), 0.0)
	mark = Color(Color(element.mark), 0.0)


func _eyes() -> void:
	var h: float = plan.head_size
	var bone: int = plan.bone("head")
	var spots: Array = [[Vector3(0.0, 0.05, 0.14), Vector3(0.85, 0.3, 0.42), 0.062]]
	match genome.part("head"):
		"hammer":
			spots = [[Vector3(0.46, 0.09, 0.1), Vector3(0.45, 0.25, 0.85), 0.07]]
		"mandible":
			spots = [[Vector3(0, 0.05, 0.12), Vector3(0.85, 0.35, 0.45), 0.07], [Vector3(0, 0.08, 0.1), Vector3(0.45, 0.8, 0.65), 0.038], [Vector3(0, 0.02, 0.2), Vector3(0.8, 0.12, 0.55), 0.032]]
		"maw":
			spots = [[Vector3(0, 0.08, 0.16), Vector3(0.7, 0.62, 0.42), 0.052]]
	for spot: Array in spots:
		var way: Vector3 = spot[1].normalized()
		var at: Vector3 = plan.skin(plan.head_point(spot[0].x, spot[0].y, spot[0].z), way)
		var radius: float = spot[2] * h * plan.eye_scale
		mesh.ball(at - way * radius * 0.25, Vector3.ONE * radius, Color(glow, 0.3), bone, true)
		var pupil: Vector3 = (way + Vector3(-0.1, -0.05, 0.55)).normalized()
		mesh.ball(at - way * radius * 0.25 + pupil * radius * 0.72, Vector3(0.34, 0.62, 0.34) * radius, Color(0.03, 0.02, 0.04, 0.0), bone, true)


func _mouth() -> void:
	var h: float = plan.head_size
	var head: int = plan.bone("head")
	var jaw: int = plan.bone("jaw")
	var grown: float = lerpf(0.35, 1.0, size)
	var big: float = 1.0 + 0.35 * plan.raised.power
	var kind: String = genome.part("head")
	var upper: int = 0
	var lower: int = 0
	var reach: float = 0.5
	var fang: float = 0.075
	match kind:
		"saurian":
			upper = 6
			lower = 5
		"maw":
			upper = 4
			lower = 5
			reach = 0.4
			fang = 0.1
		"hammer":
			upper = 4
			lower = 3
			reach = 0.32
		"beak":
			_beak(head, jaw)
		"mandible":
			_mandibles(jaw)
	for i in range(upper):
		var t: float = lerpf(0.2, reach, float(i) / maxi(upper - 1, 1))
		var at: Vector3 = plan.skin(plan.head_point(0, -0.01, t), Vector3(0.75, -0.62, 0.12))
		var length: float = fang * h * grown * (1.5 if i == upper - 1 else 1.0)
		mesh.horn(at + Vector3(0, 0.01, 0), Vector3(0.05, -1, 0.05), length, length * 0.3, Vector3.ZERO, horn_tip, horn_tip, head, true, 6)
	for i in range(lower):
		var t: float = lerpf(0.2, reach * 0.94, float(i) / maxi(lower - 1, 1))
		var axis: Vector3 = plan.head_point(0, lerpf(-0.17, -0.3, t / 0.5) - (0.05 if kind == "maw" else 0.0), t)
		var at: Vector3 = plan.skin(axis, Vector3(0.85, 0.5, 0.1))
		var tusk: bool = kind == "maw" and i in [1, 4]
		var length: float = fang * h * grown * (2.7 * big if tusk else 0.85)
		mesh.horn(at - Vector3(0, 0.01, 0), Vector3(0.22 if tusk else 0.05, 1, 0.05).normalized(), length, length * (0.22 if tusk else 0.32), Vector3(0, 0, 0.12), horn_root if tusk else horn_tip, horn_tip, jaw, true, 6)
	if upper > 0:
		# A dark throat with a warm glow behind the teeth.
		mesh.ball(plan.head_point(0, -0.13, 0.12), Vector3(0.13, 0.05, 0.17) * h, Color(glow.lerp(mark, 0.55), 0.35), head, false)


func _beak(head: int, jaw: int) -> void:
	var h: float = plan.head_size
	var path: PackedVector3Array = []
	var radii: PackedFloat32Array = []
	for i in range(8):
		var t: float = i / 7.0
		path.append(plan.head_point(0, 0.03 - 0.3 * t * t * t, 0.2 + 0.46 * sin(t * 1.45)))
		radii.append(h * maxf(0.155 * pow(1.0 - t, 0.62), 0.008))
	mesh.tube(path, radii, horn_root, horn_tip, head, false, 10, Vector3.RIGHT, 0.82)
	mesh.horn(plan.head_point(0, -0.25, 0.24), (plan.head_point(0, -0.33, 0.6) - plan.head_point(0, -0.25, 0.24)).normalized(), 0.26 * h, 0.085 * h, Vector3(0, 0.18, 0), horn_root, horn_tip, jaw, false)


func _mandibles(jaw: int) -> void:
	var h: float = plan.head_size
	var grown: float = lerpf(0.5, 1.0, size) * (1.0 + 0.3 * plan.raised.power)
	var path: PackedVector3Array = []
	var radii: PackedFloat32Array = []
	for i in range(10):
		var t: float = i / 9.0
		path.append(plan.head_point(0.13 + 0.24 * sin(t * 2.7) * grown, -0.1 - 0.06 * t, 0.16 + 0.52 * t * grown))
		radii.append(h * grown * maxf(0.075 * pow(1.0 - t, 0.6), 0.006))
	mesh.tube(path, radii, horn_root, horn_tip, jaw, true, 8)
	for i: int in [4, 6]:
		mesh.horn(path[i], Vector3(-1, 0, 0.35).normalized(), 0.1 * h * grown, 0.03 * h, Vector3.ZERO, horn_root, horn_tip, jaw, true, 6)


func _horns() -> void:
	var h: float = plan.head_size
	var bone: int = plan.bone("head")
	var grown: float = h * size * (1.0 + 0.45 * plan.raised.power)
	match genome.part("horns"):
		"brow":
			var at: Vector3 = plan.skin(plan.head_point(0, 0.02, 0.02), Vector3(0.62, 0.8, 0.05))
			mesh.horn(at, Vector3(0.5, 0.62, -0.25).normalized(), 0.62 * grown, 0.085 * grown, Vector3(-0.12, 0.25, 0.42), horn_root, horn_tip, bone, true)
		"ram":
			var at: Vector3 = plan.skin(plan.head_point(0, 0.03, -0.02), Vector3(0.75, 0.62, -0.1))
			var path: PackedVector3Array = []
			var radii: PackedFloat32Array = []
			for i in range(18):
				var t: float = i / 17.0
				var angle: float = t * 5.0
				var reach: float = 0.23 * (1.0 - 0.5 * t) * grown
				path.append(at + Vector3(0.05 + 0.26 * t, 0, 0) * grown + Vector3(0, cos(angle) - 1.0, -sin(angle)) * reach + Vector3(-0.03, 0.0, 0) * grown)
				radii.append(grown * maxf(0.105 * (1.0 - t * 0.9), 0.01))
			mesh.tube(path, radii, horn_root, horn_tip, bone, true, 9)
		"nose":
			var forward: float = 0.42 if genome.part("head") == "saurian" else 0.24
			var at: Vector3 = plan.skin(plan.head_point(0, 0, forward), Vector3(0, 1, 0.15))
			mesh.horn(at, Vector3(0, 0.75, 0.55).normalized(), 0.62 * grown, 0.1 * grown, Vector3(0, 0.3, -0.25), horn_root, horn_tip, bone, false)
			var second: Vector3 = plan.skin(plan.head_point(0, 0, forward - 0.2), Vector3(0, 1, 0.05))
			mesh.horn(second, Vector3(0, 0.9, 0.3).normalized(), 0.28 * grown, 0.07 * grown, Vector3(0, 0.1, -0.2), horn_root, horn_tip, bone, false)
		"crown":
			for i in range(4):
				var turn: float = i * 0.52
				var way := Vector3(sin(turn), 0.75, -0.55 * cos(turn) + 0.1 * i).normalized()
				var at: Vector3 = plan.skin(plan.head_point(0, 0.03, -0.06), way)
				mesh.horn(at, way, (0.5 - 0.07 * i) * grown, 0.06 * grown, Vector3(0, 0.12, -0.2), horn_root, horn_tip, bone, i > 0)
		"antlers":
			var at: Vector3 = plan.skin(plan.head_point(0, 0.02, -0.02), Vector3(0.5, 0.88, -0.1))
			var way := Vector3(0.62, 0.72, -0.3).normalized()
			var bend := Vector3(-0.1, 0.38, 0.15)
			mesh.horn(at, way, 0.85 * grown, 0.06 * grown, bend, horn_root, horn_tip, bone, true)
			for t: float in [0.3, 0.55, 0.75]:
				var from: Vector3 = at + way * 0.85 * grown * t + bend * 0.85 * grown * t * t
				mesh.horn(from, Vector3(0.25, 0.6, 0.75).normalized(), (0.4 - 0.22 * t) * grown, 0.036 * grown, Vector3(0, 0.3, 0), horn_root, horn_tip, bone, true, 7)


func _arms() -> void:
	var girth: float = plan.m.arm_girth
	var bone: int = plan.bone("handL")
	var big: float = lerpf(0.45, 1.0, size) * (1.0 + 0.5 * plan.raised.power)
	var hand: Vector3 = plan.hand_at
	var way: Vector3 = plan.hand_forward
	var low: float = -0.35 if plan.planted() else -0.15
	match genome.part("arms"):
		"claws", "fists":
			var heavy: bool = genome.part("arms") == "fists"
			var palm: float = girth * (1.4 if heavy else 0.9)
			for i in range(4 if not heavy else 3):
				var side: float = -0.85 + (0.56 if not heavy else 0.85) * i
				var out: Vector3 = (way + Vector3(side, low, 0)).normalized()
				var at: Vector3 = plan.skin(hand + way * palm * 0.5, out)
				if heavy:
					mesh.crystal(at, (out + Vector3(0, 0.45, 0)).normalized(), 0.16 * big, 0.09 * big, horn_root, horn_tip, bone, true)
				else:
					mesh.horn(at, out, (0.24 + girth * 0.5) * big, girth * 0.27, Vector3(0, -0.35, 0), horn_root, horn_tip, bone, true, 7)
		"scythes":
			var root: Vector3 = plan.skin(hand, Vector3(0.35, 0.7, 0.2))
			var up: Vector3 = Vector3(0.12, 0.85, 0.5).normalized()
			var path: PackedVector3Array = []
			var radii: PackedFloat32Array = []
			var length: float = (0.75 + plan.m.arm * 0.35) * big
			for i in range(12):
				var t: float = i / 11.0
				path.append(root - up * 0.08 + up * length * 0.55 * sin(t * 2.0) + Vector3(0.05, -0.18 * t * t, 0.95 * t * t).normalized() * length * 0.85 * t * t)
				radii.append(maxf(0.13 * big * pow(1.0 - t, 0.55) * (0.65 + 0.5 * sin(t * PI)), 0.006))
			mesh.tube(path, radii, horn_root, Color(glow, 0.45), bone, true, 10, Vector3.RIGHT, 0.24)
			for i in range(2):
				var out: Vector3 = (way + Vector3(-0.4 + 0.8 * i, low, 0)).normalized()
				mesh.horn(plan.skin(hand, out), out, 0.16 * big, girth * 0.2, Vector3(0, -0.3, 0), horn_root, horn_tip, bone, true, 7)
		"pincers":
			var base: Vector3 = hand + way * girth * 0.5
			var side: Vector3 = way.cross(Vector3.UP).normalized()
			for face: float in [1.0, -1.0]:
				var path: PackedVector3Array = []
				var radii: PackedFloat32Array = []
				var length: float = (0.46 + girth * 0.7) * lerpf(1.0, big, 0.6) * (1.0 if face > 0.0 else 0.8)
				for i in range(10):
					var t: float = i / 9.0
					path.append(base + way * length * t + side * face * sin(t * 2.75 + 0.15) * 0.24 * length * 1.15 + Vector3(0, 0.03, 0))
					radii.append(maxf(length * 0.21 * pow(1.0 - t, 0.55), 0.008))
				mesh.tube(path, radii, hide.lerp(horn_root, 0.5), horn_tip, bone, true, 9, Vector3.UP, 0.85)


func _feet() -> void:
	var girth: float = plan.m.leg_girth
	var sole: float = girth * 0.5
	var bone: int = plan.bone("footL")
	for i in range(3):
		var side: float = (i - 1) * 0.55
		var toe: Vector3 = plan.foot_at + Vector3(side * sole * 1.3, sole * 0.4 - 0.13, sole * 1.7)
		var way := Vector3(side * 0.5, -0.12, 1).normalized()
		mesh.horn(plan.skin(toe, way), way, sole * 0.85 * lerpf(0.5, 1.0, size), sole * 0.26, Vector3(0, -0.18, 0), horn_root, horn_tip, bone, true, 7)


func _back() -> void:
	var grown: float = size * (1.0 + 0.4 * plan.raised.guard) * lerpf(0.8, 1.1, clampf(plan.m.chest / 0.6, 0.0, 1.0))
	var tip: Color = horn_tip.lerp(glow, 0.65)
	tip.a = 0.55
	match genome.part("back"):
		"plates":
			for i in range(13):
				var t: float = lerpf(0.13, 0.93, i / 12.0)
				var place: Dictionary = plan.dorsal(t)
				var tall: float = (0.16 + 0.62 * pow(sin(PI * clampf(t * 1.15, 0.0, 1.0)), 1.5)) * grown
				var lean: float = 0.2 if i % 2 == 0 else -0.2
				var out: Vector3 = (place.up + Vector3(lean, 0, 0)).normalized()
				mesh.plate(plan.skin(place.at, out), place.along, out, MAPLE, tall, 0.05 * tall + 0.012, mark.lerp(hide, 0.45), tip, place.bone, false)
				if i > 1 and i < 9 and i % 2 == 0:
					var side: Vector3 = (place.up + Vector3(0.62, 0, 0)).normalized()
					mesh.plate(plan.skin(place.at, side), place.along, side, MAPLE, tall * 0.42, 0.025, mark.lerp(hide, 0.45), tip, place.bone, true)
		"spikes":
			for i in range(9):
				var t: float = lerpf(0.14, 0.86, i / 8.0)
				var place: Dictionary = plan.dorsal(t)
				var tall: float = (0.16 + 0.5 * sin(PI * clampf(t * 1.2, 0.0, 1.0))) * grown
				for side: float in ([0.0, 0.75] if i < 6 else [0.0]):
					var out: Vector3 = (place.up + Vector3(side, 0, 0)).normalized()
					mesh.horn(plan.skin(place.at, out), out, tall * (1.0 - side * 0.35), tall * 0.17, place.along * 0.3, horn_root, horn_tip, place.bone, side > 0.0, 8)
		"shell":
			for i in range(5):
				var place: Dictionary = plan.dorsal(lerpf(0.24, 0.52, i / 4.0))
				for side: float in [0.0, 0.8, 1.9]:
					var out: Vector3 = (place.up + Vector3(side, 0, 0)).normalized()
					var at: Vector3 = plan.skin(place.at, out)
					var tall: float = 0.2 * grown * (1.0 + 0.6 * plan.raised.guard)
					mesh.crystal(at - out * 0.06, out, tall, 0.13 * grown, horn_root.lerp(mark, 0.4), horn_tip.lerp(hide, 0.3), plan.bone("spine"), side > 0.0)
		"wings":
			_wings(grown)
		"crystals":
			for i in range(8):
				var place: Dictionary = plan.dorsal(lerpf(0.17, 0.66, i / 7.0))
				var tall: float = (0.26 + 0.6 * sin(PI * (i + 0.7) / 8.4)) * grown
				var lean: Vector3 = place.along * (0.35 if i % 2 == 0 else -0.05)
				var out: Vector3 = (place.up + lean).normalized()
				mesh.crystal(plan.skin(place.at, out), out, tall, tall * 0.17, Color(glow.lerp(mark, 0.6), 0.2), Color(glow, 0.95), place.bone, false)
				var side: Vector3 = (place.up + lean + Vector3(0.75, 0, 0)).normalized()
				mesh.crystal(plan.skin(place.at, side), side, tall * 0.6, tall * 0.12, Color(glow.lerp(mark, 0.6), 0.2), Color(glow, 0.85), place.bone, true)
		"sail":
			_sail(grown)


func _sail(grown: float) -> void:
	var last_low := Vector3.ZERO
	var last_high := Vector3.ZERO
	var skin: Color = hide.lerp(glow, 0.45)
	skin.a = 0.12
	var edge: Color = Color(glow, 0.4)
	for i in range(13):
		var t: float = lerpf(0.12, 0.74, i / 12.0)
		var place: Dictionary = plan.dorsal(t)
		var low: Vector3 = plan.skin(place.at, place.up) - place.up * 0.04
		var tall: float = (0.1 + 0.95 * pow(sin(PI * clampf(i / 12.0 * 0.92 + 0.06, 0.0, 1.0)), 0.8)) * grown
		var high: Vector3 = low + (place.up + place.along * 0.18).normalized() * tall
		mesh.horn(low, (high - low).normalized(), tall * 1.12, 0.032 * grown + 0.008, Vector3.ZERO, horn_root, horn_tip, place.bone, false, 6)
		if i > 0:
			var dip: Vector3 = (last_high + high) * 0.5 - place.up * tall * 0.1
			mesh.triangle(last_low, low, dip, mark, mark, edge, place.bone, false, Vector3.RIGHT)
			mesh.triangle(last_low, dip, last_high, mark, edge, skin, place.bone, false, Vector3.RIGHT)
			mesh.triangle(low, high, dip, mark, skin, edge, place.bone, false, Vector3.RIGHT)
		last_low = low
		last_high = high


func _wings(grown: float) -> void:
	var bone: int = plan.bone("wingL")
	var root: Vector3 = plan.bones[bone].at
	var span: float = (1.5 + 0.5 * plan.raised.reflex) * grown
	var wrist: Vector3 = root + Vector3(0.62, 0.72, -0.28) * span
	var arm: PackedVector3Array = [root, root.lerp(wrist, 0.5) + Vector3(0, 0.05, -0.05) * span, wrist]
	mesh.tube(arm, PackedFloat32Array([0.1 * grown, 0.075 * grown, 0.06 * grown]), hide, hide, bone, true, 9)
	mesh.horn(wrist, Vector3(0.2, 1, 0.35).normalized(), 0.22 * span, 0.045 * grown, Vector3(0, 0, 0.2), horn_root, horn_tip, bone, true, 7)
	var tips: Array[Vector3] = [Vector3(1.55, 0.62, -0.5), Vector3(1.42, 0.0, -0.62), Vector3(0.98, -0.42, -0.66), Vector3(0.42, -0.5, -0.58)]
	var skin: Color = hide.lerp(glow, 0.3)
	skin.a = 0.06
	var edge := Color(glow, 0.3)
	var away := Vector3(0, 0.2, 1)
	var last: Vector3 = root + tips[0] * span
	for i in range(tips.size()):
		var tip: Vector3 = root + tips[i] * span
		var knuckle: Vector3 = wrist.lerp(tip, 0.5) + Vector3(0, 0.07, 0.07) * span
		mesh.tube(PackedVector3Array([wrist, knuckle, tip]), PackedFloat32Array([0.045 * grown, 0.03 * grown, 0.008]), hide, horn_tip, bone, true, 7)
		if i > 0:
			var before: Vector3 = wrist.lerp(last, 0.5) + Vector3(0, 0.07, 0.07) * span
			var dip: Vector3 = (last + tip) * 0.5 + (wrist - (last + tip) * 0.5) * 0.24
			mesh.triangle(wrist, before, knuckle, mark, skin, skin, bone, true, away)
			mesh.triangle(before, dip, knuckle, skin, edge, skin, bone, true, away)
			mesh.triangle(before, last, dip, skin, edge, edge, bone, true, away)
			mesh.triangle(knuckle, dip, tip, skin, edge, edge, bone, true, away)
		last = tip
	var foot: Vector3 = root + Vector3(0.05, -0.32, -0.12) * span
	mesh.triangle(wrist, last, foot, mark, edge, skin, bone, true, away)
	mesh.triangle(wrist, foot, root, mark, skin, mark, bone, true, away)


func _tail() -> void:
	var grown: float = size * (1.0 + 0.35 * plan.raised.power + 0.15 * plan.raised.guard)
	match genome.part("tail"):
		"club":
			var tip: Vector3 = plan.muscles.filter(func(it: Dictionary) -> bool: return it.shell > 0.5)[0].a
			var bone: int = plan.bone("tail%d" % (plan.TAIL_BONES - 1))
			for turn in range(5):
				var way := Vector3(sin(turn * PI / 4.0), cos(turn * PI / 4.0), -0.25).normalized()
				mesh.crystal(plan.skin(tip, way) - way * 0.03, way, 0.24 * grown, 0.085 * grown, horn_root, horn_tip, bone, turn in [1, 2, 3])
		"thagomizer":
			for i in range(3):
				var place: Dictionary = plan.dorsal(0.82 + 0.07 * i)
				var way: Vector3 = (Vector3(1, 0, 0) + place.up * 0.75 + place.along * 0.25).normalized()
				mesh.horn(plan.skin(place.at, way), way, (0.52 - 0.06 * i) * grown, 0.06 * grown, place.along * 0.2, horn_root, horn_tip, place.bone, true, 8)
		"blade":
			var place: Dictionary = plan.dorsal(0.97)
			var outline: Array = [[-0.32, 0.0], [-0.1, 0.24], [0.45, 0.42], [1.05, 0.16], [0.6, 0.0], [0.95, -0.2], [0.3, -0.26], [-0.12, -0.14]]
			mesh.plate(place.at - place.up * 0.2 * grown, place.along, place.up, outline, 0.72 * grown, 0.05 * grown, horn_root, Color(horn_tip.lerp(glow, 0.5), 0.35), place.bone, false)


## What training and evolving add on top of the inherited parts.
func _upbringing() -> void:
	var guard: float = plan.raised.guard
	var reflex: float = plan.raised.reflex
	var power: float = plan.raised.power
	var evolved: float = 1.45 if plan.form != "" else 1.0
	if guard > 0.2:
		var big: float = guard * size * (evolved if plan.form == "guard" else 1.0)
		for i in range(3):
			var way := Vector3(1.0 - 0.32 * i, 0.55 + 0.35 * i, -0.15).normalized()
			mesh.plate(plan.skin(plan.shoulder_at, way) - way * 0.02, Vector3(0, 0.1, 1).normalized(), (way + Vector3(0.45, 0.5, 0)).normalized(), SCUTE, (0.42 - 0.05 * i) * big, 0.05, horn_root, horn_tip, plan.bone("armL"), true)
		var shin: Vector3 = plan.skin(plan.knee_at, Vector3(0.2, 0.1, 1))
		mesh.plate(shin, Vector3.RIGHT, Vector3(0, 1, 0.35).normalized(), SCUTE, 0.32 * big, 0.06, horn_root, horn_tip, plan.bone("shinL"), true)
	if reflex > 0.2:
		var big: float = reflex * size * (evolved if plan.form == "reflex" else 1.0)
		var tip := Color(glow, 0.5)
		mesh.plate(plan.elbow_at, Vector3(0, 0.3, -1).normalized(), Vector3(0.25, 0.9, -0.2).normalized(), FIN, 0.5 * big, 0.02, hide, tip, plan.bone("foreL"), true)
		var calf: Vector3 = plan.skin(plan.knee_at.lerp(plan.foot_at, 0.35), Vector3(0.1, 0, -1))
		mesh.plate(calf, Vector3(0, 0.25, -1).normalized(), Vector3(0.1, 1, -0.1).normalized(), FIN, 0.42 * big, 0.02, hide, tip, plan.bone("shinL"), true)
	if power > 0.3:
		var big: float = power * size * (evolved if plan.form == "power" else 1.0)
		for i in range(3):
			var at: Vector3 = plan.elbow_at.lerp(plan.hand_at, 0.12 + 0.24 * i)
			var way := Vector3(0.8, 0.55, -0.35).normalized()
			mesh.horn(plan.skin(at, way), way, (0.26 - 0.05 * i) * big, 0.05 * big, Vector3(0, 0.1, -0.35), horn_root, horn_tip, plan.bone("foreL"), true, 7)
	match plan.form:
		"power":
			for i in range(3):
				var way := Vector3(0.75, 0.5 + 0.25 * i, -0.2 - 0.25 * i).normalized()
				mesh.horn(plan.skin(plan.shoulder_at, way), way, (0.62 - 0.12 * i) * size, 0.1 * size, Vector3(0.05, 0.35, 0), horn_root, Color(glow, 0.6), plan.bone("armL"), true)
		"guard":
			for i in range(4):
				var place: Dictionary = plan.dorsal(0.2 + 0.1 * i)
				var way: Vector3 = (Vector3(1, 0, 0) + place.up * 0.35).normalized()
				mesh.plate(plan.skin(place.at, way) - way * 0.02, place.along, (way + place.up * 0.7).normalized(), SCUTE, 0.5 * size, 0.06, horn_root, Color(horn_tip.lerp(glow, 0.3), 0.25), place.bone, true)
		"reflex":
			for i in range(3):
				var way := Vector3(0.7, 0.15 + 0.28 * i, -0.65).normalized()
				mesh.plate(plan.skin(plan.head_point(0, 0, -0.02), way), way, Vector3(0, 1, -0.2).normalized(), FIN, 0.42 * size * plan.head_size, 0.015, hide, Color(glow, 0.7), plan.bone("head"), true)
		"endurance":
			# A molten heart, and vents along the flanks.
			var chest: Vector3 = plan.bones[plan.bone("chest")].at
			var front := Vector3(0, -cos(deg_to_rad(plan.m.pitch)), sin(deg_to_rad(plan.m.pitch)))
			mesh.ball(plan.skin(chest, front) - front * 0.07, Vector3(0.2, 0.2, 0.12) * plan.m.chest * 1.6, Color(glow, 1.0), plan.bone("chest"), false)
			for i in range(4):
				var place: Dictionary = plan.dorsal(0.22 + 0.09 * i)
				var way: Vector3 = (Vector3(1, 0, 0) + place.up * 0.8).normalized()
				mesh.crystal(plan.skin(place.at, way), way, 0.2 * size, 0.1 * size, horn_root, Color(glow, 1.0), place.bone, true)
