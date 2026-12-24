extends RefCounted
## Turns a kaiju (genes, age, upbringing) into a body: bones, and the round
## muscles the skin is sculpted over. It faces +Z, stands on y = 0, and is
## described for x >= 0 only; the other side is its mirror. Measurements are
## those of an adult about 3 units tall; `scale` is how big it stands.
const Genes = preload("res://scripts/rules/genes.gd")
const Legends = preload("res://scripts/rules/legends.gd")
const Realm = preload("res://scripts/rules/realm.gd")
const SkinMesher = preload("res://scripts/presentation/kaiju/skin_mesher.gd")

const TAIL_BONES: int = 5

## {name, parent (index), at}
var bones: Array[Dictionary] = []
var bone_index: Dictionary = {}
## Bone -> the same bone on the other side.
var mirror: PackedInt32Array = []
## {a, b, ra, rb, wide, blend, bone, belly, shell}
var muscles: Array[Dictionary] = []
## Head to tail tip along the spine: {at, bone, radius}
var spine: Array[Dictionary] = []
var _flat: SkinMesher.Muscles

var genome: RefCounted
## The form's data from genes.json, or empty before it evolves.
var form: Dictionary = {}
## Its id.
var last_form: String = ""
var realm: int = 0
## What its realms did to its proportions (see `Realm.stretch`).
var _stretch: Dictionary = {}
## The element grown all over it, or "" (see `Kaiju.manifest`).
var shown: String = ""
var element: String = ""
## The legend or species whose growths it has, and how much of them.
var legend: String = ""
var legend_share: float = 1.0
## How far its species pulls the shape it was born with.
var _kin: Dictionary = {}
## Its working organs and how much each shows: 1, or less for a power it was
## only born with. {id, much}
var organs: Array[Dictionary] = []
## Extra heads: {at, size} beside the main one, mirrored to the other side.
var side_head: Dictionary = {}
var second_hand_at := Vector3.ZERO
var second_elbow_at := Vector3.ZERO
var second_shoulder_at := Vector3.ZERO
var _parts: Dictionary = {}
var _forms: Array = []
var growth: float = 1.0
var raised: Dictionary = {}
var scale: float = 1.0
## Final measurements after age and upbringing.
var m: Dictionary = {}
var head_at := Vector3.ZERO
var head_forward := Vector3.BACK
var head_size: float = 1.0
var hand_at := Vector3.ZERO
var hand_forward := Vector3.DOWN
var elbow_at := Vector3.ZERO
var shoulder_at := Vector3.ZERO
var knee_at := Vector3.ZERO
var foot_at := Vector3.ZERO
## Off the ground on a thin leg, which stands on its toes.
var heel_at := Vector3.ZERO
var second_foot_at := Vector3.ZERO
## The middle of the upper jaw and of the lower, [back, front] in head space, how
## much wider than high the lower is, and how far forward the lips part.
var snout: Array[Vector3] = []
var jaw_line: Array[Vector3] = []
var jaw_wide: float = 1.0
## Its thickness at the back and at the front, in head sizes.
var jaw_thick := Vector2.ZERO
var mouth_corner: float = 0.0
## The muscles of only the head and of only the jaw, laid out as in `flat`.
var _alone: Dictionary = {}
## What the left eyelid turns about to close.
var lid_axis := Vector3.RIGHT
var eye_scale: float = 1.0
## How grown the horns, plates and claws are, before upbringing.
var ornament: float = 1.0


static func of(kaiju: RefCounted) -> RefCounted:
	var it: RefCounted = load("res://scripts/presentation/kaiju/body_plan.gd").new()
	it.genome = kaiju.genome
	it.growth = clampf(kaiju.growth, 0.0, 1.0)
	it.shown = kaiju.manifest()
	it.element = kaiju.element()
	if kaiju.is_adult():
		for id: String in [kaiju.organ(), kaiju.second_organ()]:
			if id != "none":
				it.organs.append({"id": id, "much": kaiju.power_strength(id) if id in kaiju.powers() else 1.0})
	var kin: String = Legends.species_of(kaiju.genome)
	it.legend = kaiju.legend if kaiju.legend != "" else kin
	if kin != "":
		it._kin = Legends.one(kin)
		it.legend_share = 0.55
	for id: String in kaiju.forms:
		it._forms.append(Genes.form(id))
		it.form = Genes.form(id)
		it.last_form = id
	if kaiju.legend != "":
		it.legend_share = 1.0
		it.form = it.form.merged(Legends.one(kaiju.legend), true)
		it._forms.append(Legends.one(kaiju.legend))
	it.realm = kaiju.realm
	it._stretch = Realm.stretch(kaiju.genome, kaiju.realm)
	it._parts = kaiju.parts()
	for stat in Genes.STATS:
		# Training shows as the body matures.
		it.raised[stat] = clampf(kaiju.raised[stat], 0.0, 1.0) * lerpf(0.35, 1.0, it.growth)
	it._measure()
	it._build()
	return it


## The part in a slot: a form can replace what the kaiju was born with.
func part(slot: String) -> String:
	return _parts[slot]


func planted() -> bool:
	return m.plant > 0.5


func _measure() -> void:
	m = genome.shape.duplicate()
	if not _kin.is_empty():
		for key: String in _kin.shape:
			m[key] = float(_kin.shape[key]) if key == "plant" else lerpf(m[key], _kin.shape[key], 0.8)
	# A form is a new body: it pulls the inherited shape most of the way over.
	for step: Dictionary in _forms:
		for key: String in step.shape:
			m[key] = float(step.shape[key]) if key == "plant" else lerpf(m[key], step.shape[key], 0.85)
	for key: String in _stretch:
		m[key] *= _stretch[key]
	var g: float = growth
	var power: float = raised.power
	var guard: float = raised.guard
	var reflex: float = raised.reflex
	var endurance: float = raised.endurance
	# Babies: big head and eyes, stubby limbs.
	m.head *= lerpf(1.75, 1.0, g)
	eye_scale = lerpf(1.4, 1.0, g)
	ornament = lerpf(0.28, 1.0, g)
	m.neck *= lerpf(0.55, 1.0, g)
	m.tail *= lerpf(0.55, 1.0, g)
	m.arm *= lerpf(0.72, 1.0, g)
	m.leg *= lerpf(0.66, 1.0, g)
	m.torso *= lerpf(0.78, 1.0, g)
	# Upbringing.
	m.arm_girth *= 1.0 + 0.55 * power - 0.12 * reflex + 0.1 * guard
	m.chest *= 1.0 + 0.24 * power + 0.12 * guard - 0.08 * reflex + 0.1 * endurance
	m.arm *= 1.0 + 0.12 * power
	m.head *= 1.0 + 0.08 * power - 0.08 * endurance
	m.leg *= 1.0 + 0.2 * reflex - 0.08 * guard
	m.leg_girth *= 1.0 - 0.1 * reflex + 0.2 * endurance + 0.12 * guard
	m.tail *= 1.0 + 0.22 * reflex
	m.tail_girth *= 1.0 + 0.3 * endurance
	m.hips *= 1.0 + 0.28 * endurance - 0.12 * reflex + 0.1 * guard
	m.torso *= 1.0 + 0.1 * endurance
	m.neck *= 1.0 + 0.12 * reflex
	m.pitch *= 1.0 - 0.15 * reflex + 0.08 * power
	var size: float = lerpf(0.3, 1.0, pow(g, 1.15)) * (1.0 + 0.12 * endurance)
	scale = size * float(form.get("size", 1.0)) * Realm.size(realm)


func bone(bone_name: String) -> int:
	return bone_index[bone_name]


func _add_bone(bone_name: String, parent: String, at: Vector3) -> void:
	bone_index[bone_name] = bones.size()
	bones.append({"name": bone_name, "parent": bone_index.get(parent, -1), "at": at})
	mirror.append(bones.size() - 1)


## A bone on the +X side (L) and its mirror (R). A parent on a side is given
## without its suffix.
func _add_pair(bone_name: String, parent: String, at: Vector3, paired_parent: bool) -> void:
	var left: int = bones.size()
	_add_bone(bone_name + "L", parent + ("L" if paired_parent else ""), at)
	_add_bone(bone_name + "R", parent + ("R" if paired_parent else ""), at * Vector3(-1, 1, 1))
	mirror[left] = left + 1
	mirror[left + 1] = left


func _muscle(a: Vector3, b: Vector3, ra: float, rb: float, on: String, blend: float = 0.12, wide: float = 1.0, belly: Vector3 = Vector3.ZERO, shell: float = 0.0) -> void:
	muscles.append({"a": a, "b": b, "ra": ra, "rb": rb, "bone": bone(on), "blend": blend,
		"wide": wide, "belly": belly, "shell": shell})


func _build() -> void:
	var pitch: float = deg_to_rad(clampf(m.pitch, 2.0, 80.0))
	var pelvis := Vector3(0, m.leg * 0.97 + m.hips * 0.15, 0)
	var along := Vector3(0, sin(pitch), cos(pitch))
	var hump: Vector3 = Vector3(0, cos(pitch), -sin(pitch)) * 0.1 * m.torso
	var middle: Vector3 = pelvis + along * m.torso * 0.5 + hump
	var chest: Vector3 = pelvis + along * m.torso + hump * 0.4
	var neck_pitch: float = lerpf(deg_to_rad(38), deg_to_rad(66), clampf(m.pitch / 60.0, 0.0, 1.0))
	var neck_way := Vector3(0, sin(neck_pitch), cos(neck_pitch))
	head_size = m.head * 0.95
	head_at = chest + neck_way * (m.chest * 0.55 + m.neck + head_size * 0.1)
	head_forward = Vector3(0, -0.16, 1).normalized()

	_add_bone("pelvis", "", pelvis)
	_add_bone("spine", "pelvis", middle)
	_add_bone("chest", "spine", chest)
	_add_bone("neck", "chest", chest + neck_way * m.chest * 0.4)
	_add_bone("head", "neck", head_at)
	_add_bone("jaw", "head", head_at + Vector3(0, -0.09, 0.02) * head_size)
	# Moved onto the eyes once those are seated on the skin.
	_add_pair("lid", "head", head_at, false)
	_build_tail(pelvis, pitch)
	_build_arms(chest)
	if part("limbs") == "arms":
		_build_second_arms(chest, middle)
	_build_legs(pelvis, pitch)
	_add_pair("wing", "chest", chest + Vector3(m.chest * 0.45, m.chest * 0.5, -m.chest * 0.45), false)

	var front := Vector3(0, -cos(pitch), sin(pitch))
	_muscle(pelvis, middle, m.hips * 0.82, lerpf(m.hips, m.chest, 0.5) * 0.92, "pelvis", 0.2, 1.12, front)
	_muscle(middle, chest, lerpf(m.hips, m.chest, 0.5) * 0.92, m.chest * 0.86, "spine", 0.2, 1.16, front)
	_muscle(chest, chest + neck_way * m.chest * 0.15, m.chest * 0.84, m.chest * 0.72, "chest", 0.2, 1.2, front)
	# Pectorals and shoulder blades.
	_muscle(chest + front * m.chest * 0.42 + Vector3(m.chest * 0.3, 0, 0),
		chest + front * m.chest * 0.3 + Vector3(m.chest * 0.62, 0.02, 0), m.chest * 0.42, m.chest * 0.36, "chest", 0.1, 1.0, front)
	var throat := Vector3(0, -neck_way.z, neck_way.y)
	_muscle(chest + neck_way * m.chest * 0.4, head_at - head_forward * 0.08 * head_size,
		m.chest * 0.56, 0.23 * head_size, "neck", 0.18, 1.0, throat)
	if part("back") == "shell":
		var back: Vector3 = -front
		var bulge: float = lerpf(0.6, 1.0, ornament) * (1.0 + 0.22 * raised.guard)
		_muscle(pelvis + back * m.hips * 0.36 + along * 0.05, chest + back * m.chest * 0.36,
			m.hips * 0.85 * bulge, m.chest * 0.88 * bulge, "spine", 0.03, 1.28, Vector3.ZERO, 1.0)
	_build_head()
	if part("limbs") == "heads":
		_build_side_heads(chest)

	spine.append({"at": head_at, "bone": bone("head")})
	spine.append({"at": chest + neck_way * m.chest * 0.4, "bone": bone("neck")})
	spine.append({"at": chest, "bone": bone("chest")})
	spine.append({"at": middle, "bone": bone("spine")})
	spine.append({"at": pelvis, "bone": bone("pelvis")})
	for i in range(1, TAIL_BONES + 1):
		spine.append({"at": _tail[i], "bone": bone("tail%d" % mini(i, TAIL_BONES - 1))})


var _tail: Array[Vector3] = []


func _build_tail(pelvis: Vector3, pitch: float) -> void:
	var length: float = m.tail / TAIL_BONES
	var way := Vector3(0, -sin(pitch) * 0.75 - 0.12, -cos(pitch) - 0.25).normalized()
	_tail = [pelvis + Vector3(0, -0.02, -m.hips * 0.3)]
	for i in range(TAIL_BONES):
		var next: Vector3 = _tail[i] + way * length
		var radius: float = _tail_radius(i + 1)
		if next.y < radius + 0.03:
			next.y = radius + 0.03
		_tail.append(next)
		way = way.lerp(Vector3(0, 0.28 if i > 1 else -0.12, -1), 0.45).normalized()
	for i in range(TAIL_BONES):
		_add_bone("tail%d" % i, "pelvis" if i == 0 else "tail%d" % (i - 1), _tail[i])
	for i in range(TAIL_BONES):
		_muscle(_tail[i], _tail[i + 1], _tail_radius(i), _tail_radius(i + 1), "tail%d" % i, 0.1, 1.0, Vector3.DOWN)
	if part("tail") == "club":
		var tip: Vector3 = _tail[TAIL_BONES]
		var size: float = 0.27 * lerpf(0.6, 1.0, growth) * (1.0 + 0.4 * raised.power)
		tip.y = maxf(tip.y, size * 0.95)
		_muscle(tip, tip + Vector3(0, 0, -0.12), size, size * 0.85, "tail%d" % (TAIL_BONES - 1), 0.06, 1.25, Vector3.ZERO, 1.0)


func _tail_radius(i: int) -> float:
	return lerpf(m.tail_girth * 1.05, 0.045, pow(float(i) / TAIL_BONES, 0.8))


func _build_arms(chest: Vector3) -> void:
	var girth: float = m.arm_girth
	shoulder_at = chest + Vector3(m.chest * 1.02, m.chest * 0.12, 0.03)
	var upper: float = m.arm * 0.48
	var lower: float = m.arm * 0.52
	if planted():
		hand_at = Vector3(shoulder_at.x * 1.12, girth * 0.75, shoulder_at.z + 0.12)
		var reach: float = shoulder_at.distance_to(hand_at)
		var stretch: float = maxf(1.0, reach * 1.04 / (upper + lower))
		upper *= stretch
		lower *= stretch
		elbow_at = _bend(shoulder_at, hand_at, upper, lower, Vector3(0.55, 0, -1))
		hand_forward = Vector3(0.1, -0.25, 1).normalized()
	else:
		elbow_at = shoulder_at + Vector3(0.38, -0.82, 0.12).normalized() * upper
		hand_at = elbow_at + Vector3(-0.12, -0.18, 1).normalized() * lower
		hand_forward = Vector3(-0.12, -0.45, 1).normalized()
		if part("limbs") == "arms":
			# Held high and wide, clear of the pair below.
			elbow_at = shoulder_at + Vector3(0.95, 0.12, -0.1).normalized() * upper
			hand_at = elbow_at + Vector3(0.12, 0.62, 0.7).normalized() * lower
			hand_forward = Vector3(-0.1, 0.35, 1).normalized()
	_add_pair("arm", "chest", shoulder_at, false)
	_add_pair("fore", "arm", elbow_at, true)
	_add_pair("hand", "fore", hand_at, true)
	_muscle(chest + Vector3(m.chest * 0.5, m.chest * 0.1, 0), shoulder_at, m.chest * 0.5, girth * 1.35, "chest", 0.14)
	_muscle(shoulder_at, elbow_at, girth * 1.32, girth * 0.95, "armL", 0.07)
	_muscle(elbow_at, elbow_at.lerp(hand_at, 0.4), girth * 0.92, girth * 1.12, "foreL", 0.06)
	_muscle(elbow_at.lerp(hand_at, 0.4), hand_at, girth * 1.12, girth * 0.74, "foreL", 0.06)
	var palm: float = girth * ((1.12 if planted() else 1.4) if part("arms") == "fists" else 0.9)
	_muscle(hand_at, hand_at + hand_forward * palm * 0.7, palm * 0.95, palm * 0.8, "handL", 0.05, 1.0)


## A lower pair of arms, or a middle pair of legs on a planted body.
func _build_second_arms(chest: Vector3, middle: Vector3) -> void:
	var girth: float = m.arm_girth * 0.9
	var from: Vector3 = chest.lerp(middle, 0.85)
	second_shoulder_at = from + Vector3(m.chest * 0.92, -m.chest * 0.05, 0.02)
	if planted():
		second_hand_at = Vector3(hand_at.x * 1.04, hand_at.y, second_shoulder_at.z + 0.08)
		var half: float = second_shoulder_at.distance_to(second_hand_at) * 0.54
		second_elbow_at = _bend(second_shoulder_at, second_hand_at, half, half, Vector3(0.7, 0, 0.6))
	else:
		second_elbow_at = second_shoulder_at + Vector3(0.5, -0.8, 0.1).normalized() * m.arm * 0.42
		second_hand_at = second_elbow_at + Vector3(-0.1, -0.12, 1).normalized() * m.arm * 0.46
	_add_pair("arm2", "spine", second_shoulder_at, false)
	_add_pair("fore2", "arm2", second_elbow_at, true)
	_add_pair("hand2", "fore2", second_hand_at, true)
	_muscle(from + Vector3(m.chest * 0.4, 0, 0), second_shoulder_at, m.chest * 0.42, girth * 1.3, "spine", 0.12)
	_muscle(second_shoulder_at, second_elbow_at, girth * 1.25, girth * 0.95, "arm2L", 0.07)
	_muscle(second_elbow_at, second_hand_at, girth * 1.02, girth * 0.74, "fore2L", 0.06)
	_muscle(second_hand_at, second_hand_at + hand_forward * girth * 0.6, girth * 0.85, girth * 0.72, "hand2L", 0.05)


## The main head's muscles again on a neck of their own. Only this side is
## described, so each muscle is added both ways round the new head's middle.
func _build_side_heads(chest: Vector3) -> void:
	var size: float = 0.86
	var out: float = m.chest * 0.55 + head_size * (0.72 if part("head") == "hammer" else 0.52)
	var at: Vector3 = head_at + Vector3(out, -0.34 * head_size - 0.1, 0.1)
	side_head = {"at": at, "size": size}
	var root: Vector3 = chest + Vector3(m.chest * 0.62, m.chest * 0.3, m.chest * 0.2)
	_add_pair("neck2", "chest", root, false)
	_add_pair("head2", "neck2", at, true)
	_add_pair("jaw2", "head2", at + (bones[bone("jaw")].at - head_at) * size, true)
	for i in range(muscles.size()):
		var from: Dictionary = muscles[i]
		if from.bone != bone("head") and from.bone != bone("jaw"):
			continue
		# One down the middle is its own mirror image; twice would swell it.
		for way: float in ([1.0] if from.a.x == 0.0 and from.b.x == 0.0 else [1.0, -1.0]):
			var copy: Dictionary = from.duplicate()
			var flip := Vector3(way, 1, 1)
			copy.a = at + (from.a - head_at) * flip * size
			copy.b = at + (from.b - head_at) * flip * size
			copy.ra *= size
			copy.rb *= size
			copy.bone = bone("head2L" if from.bone == bone("head") else "jaw2L")
			muscles.append(copy)
	_muscle(root, at - head_forward * 0.08 * head_size, m.chest * 0.42, 0.21 * head_size, "neck2L", 0.14, 1.0, Vector3(0, -0.5, 0.86))


func _build_legs(pelvis: Vector3, pitch: float) -> void:
	var hip: Vector3 = pelvis + Vector3(m.hips * 0.72, -m.hips * 0.12, 0)
	var forward: float = 0.0 if planted() else m.torso * cos(pitch) * 0.32
	foot_at = Vector3(hip.x + m.leg_girth * 0.35, 0.13, forward)
	knee_at = _leg(hip, foot_at, "", "pelvis")
	heel_at = bones[bone("footL")].at
	if part("limbs") == "legs":
		# A second pair behind, under the root of the tail.
		var rump: Vector3 = pelvis + Vector3(0, -m.hips * 0.12, -m.hips * 0.95 - m.leg_girth * 0.9)
		_muscle(pelvis, rump, m.hips * 0.84, m.hips * 0.66, "pelvis", 0.2, 1.1, Vector3.DOWN)
		var back: Vector3 = rump + Vector3(m.hips * 0.6, -m.hips * 0.05, 0)
		second_foot_at = Vector3(back.x + m.leg_girth * 0.4, 0.13, back.z - m.leg * 0.12)
		_leg(back, second_foot_at, "2", "pelvis")


## One leg from hip to toes, and where its knee is. Long thin ones stand on
## their toes, the heel off the ground.
func _leg(hip: Vector3, foot: Vector3, name_end: String, parent: String) -> Vector3:
	var girth: float = m.leg_girth
	var raised_heel: float = 0.0 if planted() else smoothstep(3.0, 4.8, m.leg / girth)
	var heel: Vector3 = foot + Vector3(0, 0.27, -0.22) * hip.distance_to(foot) * raised_heel
	var half: float = hip.distance_to(heel) * lerpf(0.54, 0.57, raised_heel)
	var knee: Vector3 = _bend(hip, heel, half, half, Vector3(0.3, 0, 1))
	_add_pair("thigh" + name_end, parent, hip, false)
	_add_pair("shin" + name_end, "thigh" + name_end, knee, true)
	_add_pair("foot" + name_end, "shin" + name_end, heel, true)
	var thigh: String = "thigh%sL" % name_end
	var shin: String = "shin%sL" % name_end
	var sole_bone: String = "foot%sL" % name_end
	# A full thigh, a knee that stands out, and a calf behind the shin.
	_muscle(hip, hip.lerp(knee, 0.5), girth * 1.22, girth * 1.1, thigh, 0.12)
	_muscle(hip.lerp(knee, 0.5), knee, girth * 1.08, girth * 0.62, thigh, 0.08)
	_muscle(knee + Vector3(0, 0, girth * 0.12), knee.lerp(heel, 0.12) + Vector3(0, 0, girth * 0.1), girth * 0.66, girth * 0.55, shin, 0.05)
	var calf := Vector3(0, 0, -girth * 0.2)
	_muscle(knee.lerp(heel, 0.2) + calf, knee.lerp(heel, 0.5) + calf, girth * 0.66, girth * 0.58, shin, 0.07)
	var ankle: float = girth * lerpf(0.52, 0.36, raised_heel)
	_muscle(knee, heel + Vector3(0, 0.04, 0), girth * 0.56, ankle, shin, 0.07)
	if raised_heel > 0.05:
		_muscle(heel, foot, ankle * 1.08, girth * 0.4, sole_bone, 0.05)
	var sole: float = girth * 0.5
	_muscle(foot + Vector3(0, sole * 0.6 - 0.13, -sole * 0.4), foot + Vector3(0, sole * 0.5 - 0.13, sole * 1.3), sole * 0.95, sole * 0.75, sole_bone, 0.06, 1.0)
	for i in range(3):
		var side: float = (i - 1) * 0.55
		var toe: Vector3 = foot + Vector3(side * sole * 1.3, sole * 0.42 - 0.13, sole * 1.2)
		_muscle(toe, toe + Vector3(side * 0.5, -0.02, 1).normalized() * sole * 1.0, sole * 0.46, sole * 0.38, sole_bone, 0.03)
	return knee


## The middle joint of a two-part limb, pushed toward `way`.
static func _bend(from: Vector3, to: Vector3, upper: float, lower: float, way: Vector3) -> Vector3:
	var line: Vector3 = to - from
	var length: float = minf(line.length(), upper + lower - 0.001)
	var direction: Vector3 = line.normalized()
	var along: float = (upper * upper - lower * lower + length * length) / (2.0 * length)
	var out: float = sqrt(maxf(upper * upper - along * along, 0.0))
	var side: Vector3 = (way - direction * way.dot(direction)).normalized()
	return from + direction * along + side * out


## A direction in head space.
func head_way(x: float, y: float, z: float) -> Vector3:
	return (Vector3(x, 0, 0) + Vector3(0, head_forward.z, -head_forward.y) * y + head_forward * z).normalized()


## The other way round: a place in head space, for the main head.
func in_head(p: Vector3) -> Vector3:
	var from: Vector3 = (p - head_at) / head_size
	return Vector3(from.x, from.dot(Vector3(0, head_forward.z, -head_forward.y)), from.dot(head_forward))


## A point in head space: x out, y up, z forward, in head sizes.
func head_point(x: float, y: float, z: float) -> Vector3:
	var up: Vector3 = Vector3(0, head_forward.z, -head_forward.y)
	return head_at + (Vector3(x, 0, 0) + up * y + head_forward * z) * head_size


func _build_head() -> void:
	var h: float = head_size
	_muscle(head_point(0, 0.02, -0.05), head_point(0, 0.03, 0.1), 0.27 * h, 0.25 * h, "head", 0.08, 1.05)
	snout = [Vector3(0, 0.01, 0.12), Vector3(0, -0.03, 0.56)]
	match part("head"):
		"saurian":
			_muscle(head_point(0, 0.01, 0.12), head_point(0, -0.03, 0.56), 0.2 * h, 0.115 * h, "head", 0.06, 1.15)
			_muscle(head_point(0.07, 0.04, 0.54), head_point(0.07, 0.03, 0.58), 0.05 * h, 0.05 * h, "head", 0.03)
			_jaw(0.0, 0.52, 0.12, 0.085, 1.15)
		"beak":
			snout = [Vector3(0, 0.02, 0.1), Vector3(0, 0.0, 0.3)]
			_muscle(head_point(0, 0.02, 0.1), head_point(0, 0.0, 0.3), 0.2 * h, 0.13 * h, "head", 0.05, 0.95)
			_jaw(0.0, 0.28, 0.1, 0.07, 0.95)
		"maw":
			snout = [Vector3(0, 0.03, 0.1), Vector3(0, 0.02, 0.36)]
			_muscle(head_point(0, 0.03, 0.1), head_point(0, 0.02, 0.36), 0.24 * h, 0.19 * h, "head", 0.06, 1.4)
			_jaw(-0.05, 0.46, 0.17, 0.15, 1.5)
		"mandible":
			snout = [Vector3(0, 0.0, 0.1), Vector3(0, -0.04, 0.3)]
			_muscle(head_point(0, 0.0, 0.1), head_point(0, -0.04, 0.3), 0.23 * h, 0.15 * h, "head", 0.05, 1.1)
			_jaw(0.03, 0.2, 0.09, 0.06, 0.9)
		"hammer":
			snout = [Vector3(0, 0.0, 0.1), Vector3(0, -0.01, 0.36)]
			_muscle(head_point(0, 0.05, 0.12), head_point(0.5, 0.09, 0.1), 0.17 * h, 0.115 * h, "head", 0.07)
			_muscle(head_point(0, 0.0, 0.1), head_point(0, -0.01, 0.36), 0.2 * h, 0.13 * h, "head", 0.06, 1.2)
			_jaw(0.0, 0.34, 0.11, 0.08, 1.2)
	if part("head") != "hammer":
		_muscle(head_point(0.1, 0.2, 0.06), head_point(0.17, 0.15, 0.24), 0.07 * h, 0.055 * h, "head", 0.05)
	mouth_corner = _find_corner()


## How far forward the lips come apart.
func _find_corner() -> float:
	var z: float = 0.1
	while z < jaw_line[1].z - 0.1:
		var above: float = lerpf(snout[0].y, snout[1].y, clampf(inverse_lerp(snout[0].z, snout[1].z, z), 0.0, 1.0))
		var below: float = lerpf(jaw_line[0].y, jaw_line[1].y, inverse_lerp(jaw_line[0].z, jaw_line[1].z, z))
		var lip: Vector3 = skin_of("head", head_point(0, above, z), head_way(0, -1, 0))
		var gum: Vector3 = skin_of("jaw", head_point(0, below, z), head_way(0, 1, 0))
		if in_head(lip).y - in_head(gum).y > 0.01:
			break
		z += 0.02
	return z


## The lower jaw, hanging open a little.
func _jaw(drop: float, length: float, ra: float, rb: float, wide: float) -> void:
	jaw_line = [Vector3(0, -0.17 + drop, 0.04), Vector3(0, -0.31 + drop, length)]
	jaw_wide = wide
	jaw_thick = Vector2(ra, rb)
	_muscle(head_point(0, -0.17 + drop, 0.04), head_point(0, -0.31 + drop, length), ra * head_size, rb * head_size, "jaw", 0.025, wide, Vector3.DOWN)


## Distance from the skin; negative inside.
func distance(p: Vector3) -> float:
	return _distance_to(flat(), p)


static func _distance_to(on: SkinMesher.Muscles, p: Vector3) -> float:
	var gaps: PackedFloat32Array = on.distances(Vector3(absf(p.x), p.y, p.z))
	var d: float = 1000.0
	for i in range(gaps.size()):
		var k: float = on.blend[i]
		var h: float = maxf(k - absf(d - gaps[i]), 0.0)
		d = minf(d, gaps[i]) - h * h * 0.25 / k
	return d


## The finished body's muscles, laid out for fast sums.
func flat() -> SkinMesher.Muscles:
	if _flat == null:
		_flat = SkinMesher.Muscles.of(muscles)
	return _flat


## Where the skin is, going from `inside` toward `way`.
func skin(inside: Vector3, way: Vector3) -> Vector3:
	return _march(flat(), inside, way)


## Where the skin of the "head" or the "jaw" would be if it had nothing else.
func skin_of(alone: String, inside: Vector3, way: Vector3) -> Vector3:
	return _march(_only(alone), inside, way)


## Distance from the skin of the "head" or the "jaw" alone; negative inside.
func distance_to(alone: String, p: Vector3) -> float:
	return _distance_to(_only(alone), p)


func _only(alone: String) -> SkinMesher.Muscles:
	if not _alone.has(alone):
		var on: int = bone(alone)
		_alone[alone] = SkinMesher.Muscles.of(muscles.filter(func(one: Dictionary) -> bool: return one.bone == on))
	return _alone[alone]


static func _march(on: SkinMesher.Muscles, inside: Vector3, way: Vector3) -> Vector3:
	var out: Vector3 = way.normalized()
	var t: float = 0.0
	for i in range(28):
		var d: float = _distance_to(on, inside + out * t)
		if d > -0.004:
			break
		t += maxf(-d * 0.85, 0.006)
	return inside + out * t


func skin_normal(p: Vector3) -> Vector3:
	var e: float = 0.02
	return Vector3(
		distance(p + Vector3(e, 0, 0)) - distance(p - Vector3(e, 0, 0)),
		distance(p + Vector3(0, e, 0)) - distance(p - Vector3(0, e, 0)),
		distance(p + Vector3(0, 0, e)) - distance(p - Vector3(0, 0, e))).normalized()


## A place on the spine, 0 at the head and 1 at the tail tip:
## {at (inside), up (out of the back), along (toward the tail), bone}
func dorsal(t: float) -> Dictionary:
	var lengths: Array[float] = [0.0]
	for i in range(1, spine.size()):
		lengths.append(lengths[i - 1] + spine[i - 1].at.distance_to(spine[i].at))
	var want: float = clampf(t, 0.0, 1.0) * lengths[-1]
	var i: int = 1
	while i < spine.size() - 1 and lengths[i] < want:
		i += 1
	var part: float = (want - lengths[i - 1]) / maxf(lengths[i] - lengths[i - 1], 0.0001)
	var before: Vector3 = spine[maxi(i - 2, 0)].at
	var after: Vector3 = spine[mini(i + 1, spine.size() - 1)].at
	var here: Vector3 = (spine[i].at - spine[i - 1].at).normalized()
	var way: Vector3 = here.lerp((after - before).normalized(), 0.5).normalized()
	return {"at": spine[i - 1].at.lerp(spine[i].at, part), "along": way,
		"up": Vector3(0, -way.z, way.y), "bone": spine[i - 1].bone if part < 0.5 or i >= spine.size() - 1 else spine[i].bone}
