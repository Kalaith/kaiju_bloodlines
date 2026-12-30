extends RefCounted
## Everything on a kaiju that is not skin: eyes, teeth, horns, claws, back
## and tail gear, and what its upbringing and element add. Every piece
## is seated on the real skin through the plan.
const HardMesh = preload("res://addons/hatchery/draw/hard_mesh.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const PowerParts = preload("res://scripts/presentation/kaiju/power_parts.gd")
const Mouth = preload("res://scripts/presentation/kaiju/mouth.gd")
const SenseParts = preload("res://scripts/presentation/kaiju/sense_parts.gd")
const FormParts = preload("res://scripts/presentation/kaiju/form_parts.gd")
const BossParts = preload("res://scripts/presentation/kaiju/boss_parts.gd")
const LegendParts = preload("res://scripts/presentation/kaiju/legend_parts.gd")
const Wings = preload("res://scripts/presentation/kaiju/wings.gd")
const ElementParts = preload("res://scripts/presentation/kaiju/element_parts.gd")
const VariationParts = preload("res://scripts/presentation/kaiju/variation_parts.gd")

## Outlines for `HardMesh.plate`: [along, out].
const MAPLE: Array = [[-0.42, -0.1], [-0.5, 0.3], [-0.3, 0.36], [-0.34, 0.68], [-0.12, 0.66], [0.04, 1.0], [0.16, 0.62], [0.36, 0.6], [0.3, 0.32], [0.5, 0.2], [0.4, -0.1]]
const SCUTE: Array = [[-0.5, 0.0], [-0.36, 0.42], [0.0, 0.6], [0.36, 0.42], [0.5, 0.0], [0.3, -0.36], [-0.3, -0.36]]
const FLUKE: Array = [[-0.34, -0.12], [-0.3, 0.3], [-0.05, 0.8], [0.32, 1.15], [0.42, 1.1], [0.3, 0.72], [0.34, 0.36], [0.42, 0.0], [0.2, -0.12]]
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
	SenseParts.grow(it)
	if not body_plan.side_head.is_empty():
		var side: Dictionary = body_plan.side_head
		it.mesh.repeat({body_plan.bone("head"): [body_plan.bone("head2L"), body_plan.bone("head2R")],
			body_plan.bone("lidL"): [body_plan.bone("head2L"), body_plan.bone("head2R")],
			body_plan.bone("lidR"): [body_plan.bone("head2L"), body_plan.bone("head2R")],
			body_plan.bone("jaw"): [body_plan.bone("jaw2L"), body_plan.bone("jaw2R")]}, body_plan.head_at, side.at, side.size)
	it._arms()
	if body_plan.bone_index.has("hand2L"):
		# Only the left hand is copied: `repeat` makes the other side.
		it.mesh.repeat({body_plan.bone("handL"): [body_plan.bone("hand2L"), body_plan.bone("hand2R")]}, body_plan.hand_at, body_plan.second_hand_at, 0.88)
	it._feet()
	if body_plan.bone_index.has("foot2L"):
		it.mesh.repeat({body_plan.bone("footL"): [body_plan.bone("foot2L"), body_plan.bone("foot2R")]}, body_plan.foot_at, body_plan.second_foot_at, 1.0)
	it._back()
	it._tail()
	it._upbringing()
	ElementParts.grow(it)
	PowerParts.grow(it)
	FormParts.grow(it)
	LegendParts.grow(it)
	BossParts.grow(it)
	return it.mesh.arrays()


func _paint() -> void:
	var element: Dictionary = Genes.element(plan.element)
	var bone := Color(element.fed.horn if plan.shown != "" else element.horn)
	horn_tip = Color(bone, 0.0)
	horn_root = Color(bone.lerp(Color(element.mark), 0.55), 0.0)
	glow = Color(Color(element.glow), 1.0)
	hide = Color(Color(element.fed.hide if plan.shown != "" else element.hide[genome.hide]), 0.0)
	mark = Color(Color(element.mark), 0.0)


## The colour of something its element grows: a compound tints both kinds.
func toned(colour: Color) -> Color:
	if Genes.makeup(plan.element).size() == 1:
		return colour
	return Color(colour.lerp(glow if colour.a > 0.2 else horn_tip, 0.55), colour.a)


func _eyes() -> void:
	var h: float = plan.head_size
	var bone: int = plan.bone("head")
	var spots: Array = [[Vector3(0.0, 0.05, 0.14), Vector3(0.85, 0.3, 0.42), 0.062]]
	match plan.part("head"):
		"hammer":
			spots = [[Vector3(0.46, 0.09, 0.1), Vector3(0.45, 0.25, 0.85), 0.07]]
		"mandible":
			spots = [[Vector3(0, 0.05, 0.12), Vector3(0.85, 0.35, 0.45), 0.07], [Vector3(0, 0.08, 0.1), Vector3(0.45, 0.8, 0.65), 0.038], [Vector3(0, 0.02, 0.2), Vector3(0.8, 0.12, 0.55), 0.032]]
		"maw":
			spots = [[Vector3(0, 0.08, 0.16), Vector3(0.7, 0.62, 0.42), 0.052]]
	mesh.finish = mesh.WET
	for spot: Array in spots:
		var way: Vector3 = spot[1].normalized()
		var at: Vector3 = plan.skin(plan.head_point(spot[0].x, spot[0].y, spot[0].z), way)
		var radius: float = spot[2] * h * plan.eye_scale
		mesh.ball(at - way * radius * 0.25, Vector3.ONE * radius, Color(glow, 0.3), bone, true)
		var pupil: Vector3 = (way + Vector3(-0.1, -0.05, 0.55)).normalized()
		mesh.finish = 0.0
		_lids(at - way * radius * 0.25, way, radius, spot == spots[0])
		mesh.finish = mesh.WET
		mesh.ball(at - way * radius * 0.25 + pupil * radius * 0.72, Vector3(0.34, 0.62, 0.34) * radius, Color(0.03, 0.02, 0.04, 0.0), bone, true)
		# A glint, up and forward of the pupil.
		var glint: Vector3 = (way + Vector3(-0.1, 0.42, 0.75)).normalized()
		mesh.ball(at - way * radius * 0.25 + glint * radius * 0.93, Vector3.ONE * radius * 0.13, Color(1, 1, 1, 0.9), bone, true)
	mesh.finish = 0.0


## An upper lid that can close and a lower one that stays. Only the first pair of
## eyes blinks.
func _lids(at: Vector3, way: Vector3, radius: float, blinks: bool) -> void:
	# How far open, and how much lower the lid hangs toward the nose.
	var look: Array = {"saurian": [0.42, 0.45], "beak": [0.5, 0.65], "maw": [0.16, 0.1], "mandible": [0.75, 0.0], "hammer": [0.6, -0.15]}[plan.part("head")]
	var ahead: Vector3 = (Vector3.BACK - way * way.z).normalized()
	var above: Vector3 = (Vector3.UP - way * way.y).normalized()
	var up: Vector3 = (above + ahead * look[1]).normalized()
	# As bright as the skin round it, whose shader takes the same colour as it is.
	var lid: Color = hide
	lid.h = fposmod(lid.h + plan.genome.tint, 1.0)
	lid = lid.linear_to_srgb().darkened(0.12)
	var rim: Color = hide.darkened(0.6)
	var bone: int = plan.bone("lidL") if blinks else plan.bone("head")
	if blinks:
		plan.bones[bone].at = at
		plan.bones[plan.mirror[bone]].at = at * Vector3(-1, 1, 1)
		plan.lid_axis = up.cross(way).normalized()
	mesh.cap(at, radius * 1.16, up.rotated(up.cross(way).normalized(), -look[0]), PI * 0.5, lid, rim, bone, true)
	mesh.cap(at, radius * 1.14, (-above).rotated((-above).cross(way).normalized(), -0.62), PI * 0.5, lid, rim, plan.bone("head"), true)


func _mouth() -> void:
	match plan.part("head"):
		"beak":
			_beak(plan.bone("head"), plan.bone("jaw"))
		"mandible":
			_mandibles(plan.bone("jaw"))
	Mouth.grow(self)


func _beak(head: int, jaw: int) -> void:
	var h: float = plan.head_size
	var path: PackedVector3Array = []
	var radii: PackedFloat32Array = []
	for i in range(14):
		var t: float = i / 13.0
		path.append(plan.head_point(0, 0.03 - 0.3 * t * t * t, 0.2 + 0.46 * sin(t * 1.45)))
		radii.append(h * maxf(0.155 * pow(1.0 - t, 0.62), 0.008))
	mesh.tube(path, radii, horn_root, horn_tip, head, false, 14, Vector3.RIGHT, 0.82)
	# The lower half sheathes the end of the jaw and closes inside the hook.
	path = []
	radii = []
	for i in range(10):
		var t: float = i / 9.0
		path.append(plan.head_point(0, -0.25 - 0.1 * t + 0.07 * t * t, 0.17 + 0.34 * t))
		radii.append(h * maxf(0.108 * pow(1.0 - t, 0.55), 0.006))
	mesh.tube(path, radii, horn_root, horn_tip, jaw, false, 14, Vector3.UP, 0.8)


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
	match plan.part("horns"):
		"brow":
			var at: Vector3 = plan.skin(plan.head_point(0, 0.02, 0.02), Vector3(0.62, 0.8, 0.05))
			mesh.horn(at, Vector3(0.5, 0.62, -0.25).normalized(), 0.62 * grown, 0.085 * grown, Vector3(-0.12, 0.25, 0.42), horn_root, horn_tip, bone, true)
		"lookout":
			# Tall and swept forward over the eyes, with a spur behind.
			var at: Vector3 = plan.skin(plan.head_point(0, 0.02, 0.02), Vector3(0.62, 0.8, 0.05))
			mesh.horn(at, Vector3(0.34, 0.94, -0.1).normalized(), 1.0 * grown, 0.1 * grown, Vector3(-0.1, -0.05, 0.75), horn_root, horn_tip, bone, true, 10)
			mesh.horn(at + Vector3(0.02, -0.02, -0.12) * grown, Vector3(0.6, 0.45, -0.7).normalized(), 0.42 * grown, 0.06 * grown, Vector3(0, 0.3, 0), horn_root, horn_tip, bone, true, 8)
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
			mesh.tube(path, radii, horn_root, horn_tip, bone, true, 11, Vector3.ZERO, 1.0, 1.5)
			if _is_varied("horns", "four_horns"):
				VariationParts.four_horns(self, grown, bone)
		"nose":
			var forward: float = 0.42 if plan.part("head") == "saurian" else 0.24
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
			if _is_varied("horns", "canopy_antlers"):
				VariationParts.canopy(self, at, grown, bone)


func _arms() -> void:
	var girth: float = plan.m.arm_girth
	var bone: int = plan.bone("handL")
	var big: float = lerpf(0.45, 1.0, size) * (1.0 + 0.5 * plan.raised.power)
	var hand: Vector3 = plan.hand_at
	var way: Vector3 = plan.hand_forward
	var low: float = -0.35 if plan.planted() else -0.15
	match plan.part("arms"):
		"broad_claws":
			for i in range(3):
				var side: float = (i - 1) * 0.72
				var out: Vector3 = (way + Vector3(side, low - 0.15, 0)).normalized()
				var at: Vector3 = plan.skin(hand + way * girth * 0.55, out)
				var path: PackedVector3Array = []
				var radii: PackedFloat32Array = []
				var length: float = (0.34 + girth * 0.65) * big
				for j in range(8):
					var t: float = j / 7.0
					path.append(at - out * girth * 0.25 + out * length * t + Vector3(0, -0.22, 0) * length * t * t)
					radii.append(girth * 0.72 * maxf(0.06, pow(1.0 - t, 0.48)))
				mesh.tube(path, radii, horn_root, horn_tip, bone, true, 10, Vector3.UP, 0.4, 1.0)
			if _is_varied("arms", "reaping_claws"):
				VariationParts.reaping(self, big, bone)
		"claws", "fists":
			var heavy: bool = plan.part("arms") == "fists"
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
	if plan.heel_at.y > 0.3:
		mesh.horn(plan.skin(plan.heel_at, Vector3(0, 0.3, -1)), Vector3(0, 0.45, -1).normalized(), girth * 0.9 * size, girth * 0.2, Vector3(0, 0.3, 0), horn_root, horn_tip, bone, true, 7)


func _back() -> void:
	var grown: float = size * (1.0 + 0.4 * plan.raised.guard) * lerpf(0.8, 1.1, clampf(plan.m.chest / 0.6, 0.0, 1.0))
	var tip: Color = horn_tip.lerp(glow, 0.65)
	tip.a = 0.55
	match plan.part("back"):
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
			if _is_varied("back", "geode_shell"):
				VariationParts.geode(self, grown)
		"wings":
			Wings.grow(self, grown)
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


## Whether breeding changed the part it was born with in a slot. The caller draws that
## very part, so a form's own never counts.
func _is_varied(slot: String, id: String) -> bool:
	return genome.variation(slot).get("id", "") == id


func _sail(grown: float) -> void:
	var crested: bool = _is_varied("back", "crested_sail")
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
		if crested:
			# Two swept peaks rise above a deep notch in the membrane.
			tall = (0.12 + [0.0, 0.2, 0.55, 1.15, 1.65, 0.55, 0.35, 0.8, 1.5, 1.15, 0.6, 0.2, 0.0][i]) * grown
		var high: Vector3 = low + (place.up + place.along * (0.3 if crested else 0.18)).normalized() * tall
		mesh.horn(low, (high - low).normalized(), tall * 1.12, 0.032 * grown + 0.008, Vector3.ZERO, horn_root, horn_tip, place.bone, false, 6)
		if i > 0:
			var dip: Vector3 = (last_high + high) * 0.5 - place.up * tall * 0.1
			mesh.triangle(last_low, low, dip, mark, mark, edge, place.bone, false, Vector3.RIGHT)
			mesh.triangle(last_low, dip, last_high, mark, edge, skin, place.bone, false, Vector3.RIGHT)
			mesh.triangle(low, high, dip, mark, skin, edge, place.bone, false, Vector3.RIGHT)
		last_low = low
		last_high = high


func _tail() -> void:
	var grown: float = size * (1.0 + 0.35 * plan.raised.power + 0.15 * plan.raised.guard)
	match plan.part("tail"):
		"fluke":
			# Two flat blades to the sides, as a whale has, with the tail's tip between.
			var place: Dictionary = plan.dorsal(0.95)
			var skin: Color = hide.linear_to_srgb().darkened(0.12)
			for part: Array in [[0.95, 0.12], [0.55, 0.3]]:
				mesh.plate(place.at - place.along * part[1] * grown, (Vector3(0.35, 0.05, -0.9) + place.along * 0.2).normalized(), Vector3(0.9, 0.42, -0.25).normalized(), FLUKE, part[0] * grown, 0.16 * grown * part[0], skin, skin.lerp(mark, 0.35), place.bone, true)
		"whip":
			if _is_varied("tail", "forked_tail"):
				VariationParts.fork(self, grown)
		"club":
			var tip: Vector3 = plan.muscles.filter(func(it: Dictionary) -> bool: return it.shell > 0.5)[0].a
			var bone: int = plan.bone("tail%d" % (plan.TAIL_BONES - 1))
			for turn in range(5):
				var way := Vector3(sin(turn * PI / 4.0), cos(turn * PI / 4.0), -0.25).normalized()
				mesh.crystal(plan.skin(tip, way) - way * 0.03, way, 0.24 * grown, 0.085 * grown, horn_root, horn_tip, bone, turn in [1, 2, 3])
			if _is_varied("tail", "axe_tail"):
				VariationParts.axe(self, tip, grown, bone)
		"thagomizer":
			for i in range(3):
				var place: Dictionary = plan.dorsal(0.82 + 0.07 * i)
				var way: Vector3 = (Vector3(1, 0, 0) + place.up * 0.75 + place.along * 0.25).normalized()
				mesh.horn(plan.skin(place.at, way), way, (0.52 - 0.06 * i) * grown, 0.06 * grown, place.along * 0.2, horn_root, horn_tip, place.bone, true, 8)
		"blade":
			var place: Dictionary = plan.dorsal(0.97)
			var outline: Array = [[-0.32, 0.0], [-0.1, 0.24], [0.45, 0.42], [1.05, 0.16], [0.6, 0.0], [0.95, -0.2], [0.3, -0.26], [-0.12, -0.14]]
			mesh.plate(place.at - place.up * 0.2 * grown, place.along, place.up, outline, 0.72 * grown, 0.05 * grown, horn_root, Color(horn_tip.lerp(glow, 0.5), 0.35), place.bone, false)


## What training adds on top of the inherited parts.
func _upbringing() -> void:
	var guard: float = plan.raised.guard
	var reflex: float = plan.raised.reflex
	var power: float = plan.raised.power
	if guard > 0.2:
		var big: float = guard * size
		for i in range(3):
			var way := Vector3(1.0 - 0.32 * i, 0.55 + 0.35 * i, -0.15).normalized()
			mesh.plate(plan.skin(plan.shoulder_at, way) - way * 0.02, Vector3(0, 0.1, 1).normalized(), (way + Vector3(0.45, 0.5, 0)).normalized(), SCUTE, (0.42 - 0.05 * i) * big, 0.05, horn_root, horn_tip, plan.bone("armL"), true)
		var shin: Vector3 = plan.skin(plan.knee_at, Vector3(0.2, 0.1, 1))
		mesh.plate(shin, Vector3.RIGHT, Vector3(0, 1, 0.35).normalized(), SCUTE, 0.32 * big, 0.06, horn_root, horn_tip, plan.bone("shinL"), true)
	if reflex > 0.2:
		var big: float = reflex * size
		var tip := Color(glow, 0.5)
		mesh.plate(plan.elbow_at, Vector3(0, 0.3, -1).normalized(), Vector3(0.25, 0.9, -0.2).normalized(), FIN, 0.5 * big, 0.02, hide, tip, plan.bone("foreL"), true)
		var calf: Vector3 = plan.skin(plan.knee_at.lerp(plan.foot_at, 0.35), Vector3(0.1, 0, -1))
		mesh.plate(calf, Vector3(0, 0.25, -1).normalized(), Vector3(0.1, 1, -0.1).normalized(), FIN, 0.42 * big, 0.02, hide, tip, plan.bone("shinL"), true)
	if power > 0.3:
		var big: float = power * size
		for i in range(3):
			var at: Vector3 = plan.elbow_at.lerp(plan.hand_at, 0.12 + 0.24 * i)
			var way := Vector3(0.8, 0.55, -0.35).normalized()
			mesh.horn(plan.skin(at, way), way, (0.26 - 0.05 * i) * big, 0.05 * big, Vector3(0, 0.1, -0.35), horn_root, horn_tip, plan.bone("foreL"), true, 7)
