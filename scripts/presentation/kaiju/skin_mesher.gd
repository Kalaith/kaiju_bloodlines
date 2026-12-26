extends "res://addons/hatchery/draw/skin_mesher.gd"
## Sculpts a BodyPlan's skin with the toolkit's mesher and paints what the skin
## shader reads:
##   UV, UV2.x  rest position, so markings stay put when it moves
##   UV2.y      belly, 0 to 1
##   COLOR      r shell, g tip (hands and feet), b openness (creases are dark),
##              a inside of the mouth
var plan: RefCounted
var _hand: int
var _foot: int
var _hand2: int = -1
## Each head's bone -> its jaw's.
var _jaws: Dictionary = {}
var _shell: PackedFloat32Array = []
var _belly: PackedVector3Array = []
## How much the vertex being painted is inside a mouth.
var _mouth: float = 0.0


func _init(body_plan: RefCounted, cell_size: float) -> void:
	plan = body_plan
	var bones: PackedInt32Array = []
	for muscle: Dictionary in plan.muscles:
		bones.append(muscle.bone)
		_shell.append(muscle.shell)
		_belly.append(muscle.belly)
	super(plan.flat(), bones, cell_size, plan.mirror)
	_hand = plan.bone("handL")
	_foot = plan.bone("footL")
	_hand2 = plan.bone_index.get("hand2L", -1)
	_jaws[plan.bone("head")] = plan.bone("jaw")
	if plan.bone_index.has("head2L"):
		_jaws[plan.bone("head2L")] = plan.bone("jaw2L")


func _reserve(point: Vector3, normal: Vector3, held: PackedInt32Array, pull: PackedFloat32Array) -> void:
	_mouth = _part_lips(point, normal, held, pull)


func _paint(point: Vector3, normal: Vector3, near: PackedInt32Array, shares: PackedFloat32Array, total: float) -> void:
	var soft: float = 0.0
	var shell: float = 0.0
	var tip: float = 0.0
	for i in range(near.size()):
		var muscle: int = near[i]
		shell += shares[i] * _shell[muscle]
		if _belly[muscle] != Vector3.ZERO:
			soft += shares[i] * smoothstep(0.25, 0.6, normal.dot(_belly[muscle]))
		if _bone[muscle] == _hand or _bone[muscle] == _foot or _bone[muscle] == _hand2:
			tip += shares[i]
	_uv.append(Vector2(point.x, point.y))
	_uv2.append(Vector2(point.z, soft / total))
	_colours.append(Color(shell / total, tip / total, _openness(point, normal), _mouth))


## In front of the corner of the mouth, skin goes with the head or with the jaw,
## not with both, so that lips part cleanly. Returns how much this is inside.
func _part_lips(point: Vector3, normal: Vector3, held: PackedInt32Array, pull: PackedFloat32Array) -> float:
	var head: int = -1
	for bone: int in _jaws:
		if held.has(bone) or held.has(_jaws[bone]):
			head = bone
	if head == -1:
		return 0.0
	var at: Vector3 = point
	if head != plan.bone("head"):
		at = plan.head_at + (point - plan.side_head.at) / plan.side_head.size
	at = plan.in_head(at)
	var ahead: float = smoothstep(plan.mouth_corner - 0.12, plan.mouth_corner + 0.02, at.z)
	var above: int = held.find(head)
	var below: int = held.find(_jaws[head])
	var share: float = 0.0
	if above != -1 and below != -1:
		var both: float = pull[above] + pull[below]
		share = pull[below] / both
		var sharp: float = lerpf(1.0, 7.0, ahead)
		share = pow(share, sharp) / (pow(share, sharp) + pow(1.0 - share, sharp))
		pull[above] = both * (1.0 - share)
		pull[below] = both * share
	elif below != -1:
		share = 1.0
	# Between the two jaws, and facing the other one or out of the throat.
	var along: float = clampf(inverse_lerp(plan.jaw_line[0].z, plan.jaw_line[1].z, at.z), 0.0, 1.0)
	var over: float = lerpf(plan.jaw_line[0].y, plan.jaw_line[1].y, along)
	# 1 at the side of the jaw.
	var aside: float = absf(at.x) / (lerpf(plan.jaw_thick.x, plan.jaw_thick.y, along) * plan.jaw_wide)
	if at.y < over or at.y > plan.snout[0].y or at.z > plan.snout[1].z + 0.2:
		return 0.0
	var facing: float = normal.dot(plan.head_way(0, 1, 0)) * (1.0 if share > 0.5 else -1.0)
	# How far it faces so at the gums, which run along the edge.
	var edge: float = Vector2(0.8 / (plan.jaw_wide * plan.jaw_wide), 0.62).normalized().y
	var inside: float = smoothstep(edge - 0.06, edge + 0.06, facing) * smoothstep(1.4, 1.2, aside) * ahead
	var throat: float = smoothstep(0.1, 0.45, normal.dot(plan.head_forward)) * smoothstep(0.95, 0.7, aside) * smoothstep(-0.08, -0.12, at.y) * smoothstep(plan.mouth_corner + 0.14, plan.mouth_corner + 0.06, at.z)
	# Never down over the chin.
	throat *= smoothstep(over - 0.05, over + 0.01, at.y)
	return maxf(inside, throat * smoothstep(plan.mouth_corner - 0.2, plan.mouth_corner - 0.1, at.z))
