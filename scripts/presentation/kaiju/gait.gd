extends RefCounted
## How a kaiju walks. A foot on the ground stays where it was put while the body
## goes over it, so steps are as long and as quick as the way it makes. Each limb
## is solved for where its foot has to be, and the body sinks as far as the
## furthest one needs. All in the plan's own units, before its scale.

## The share of a stride that a foot is on the ground.
const STANDS: float = 0.62
## Steps this far each way, against the height of the hip, and further in a rush.
const REACH: float = 0.46
const RUSH: float = 0.72
## Strides a second it would rather lengthen than go beyond.
const QUICKEST: float = 1.5
## And what it never goes beyond.
const FLAT_OUT: float = 3.5
## How much of a limb's length it can stretch.
const STRETCH: float = 0.995

## Strides since it was made.
var phase: float = 0.0
## How far it is into walking, 0 to 1.
var much: float = 0.0
## How far down the body is.
var sunk: float = 0.0
## Bone -> how far it is turned forward and down.
var turns: Dictionary = {}
## The ends of the legs that came down since the last look, by bone.
var landed: Array[String] = []
var _plan: RefCounted
## {upper, lower, end, at (its place in the stride), a, b (its two lengths, in y and z)}
var _limbs: Array[Dictionary] = []
var _hip: float = 1.0
var _reach: float = 0.0


func _init(plan: RefCounted) -> void:
	_plan = plan
	var planted: bool = plan.planted()
	_add("thigh", "shin", "foot", 0.0)
	_hip = maxf(plan.bones[plan.bone("thighL")].at.y, 0.2)
	if plan.bone_index.has("thigh2L"):
		_add("thigh2", "shin2", "foot2", 0.36 if planted else 0.25)
	if planted:
		_add("arm", "fore", "hand", 0.56)
		if plan.bone_index.has("arm2L") and plan.bone_index.has("hand2L"):
			_add("arm2", "fore2", "hand2", 0.22)


func _add(upper: String, lower: String, end: String, at: float) -> void:
	for side: String in ["L", "R"]:
		var hip: Vector3 = _plan.bones[_plan.bone(upper + side)].at
		var knee: Vector3 = _plan.bones[_plan.bone(lower + side)].at
		var foot: Vector3 = _plan.bones[_plan.bone(end + side)].at
		_limbs.append({"upper": upper + side, "lower": lower + side, "end": end + side, "at": at + (0.0 if side == "L" else 0.5),
			"a": Vector2(knee.y - hip.y, knee.z - hip.z), "b": Vector2(foot.y - knee.y, foot.z - knee.z)})


## `speed` is over the ground, in the plan's units; 0 marches on the spot.
func step(delta: float, walks: bool, speed: float) -> void:
	landed.clear()
	turns.clear()
	much = move_toward(much, float(walks), delta * 4.0)
	if much == 0.0:
		sunk = 0.0
		_reach = 0.0
		return
	# A stride covers the ground its standing foot passes over, both ways.
	var reach: float = REACH * _hip
	var pace: float = 0.7
	if speed > 0.02:
		pace = speed * STANDS / (2.0 * reach)
		if pace > QUICKEST:
			reach = minf(speed * STANDS / (2.0 * QUICKEST), RUSH * _hip)
			pace = minf(speed * STANDS / (2.0 * reach), FLAT_OUT)
		_reach = reach
	elif walks:
		_reach = move_toward(_reach, 0.0, delta * _hip)
	# Coming to a halt it draws its feet in from where they were.
	reach = _reach
	var before: float = phase
	phase += pace * delta
	var ease: float = smoothstep(0.0, 1.0, much)
	var goals: Array[Vector2] = []
	sunk = 0.0
	for limb: Dictionary in _limbs:
		var part: float = fposmod(phase + limb.at, 1.0)
		if walks and floorf(phase + limb.at) > floorf(before + limb.at):
			landed.append(limb.end)
		var ahead: float = reach * (1.0 - 2.0 * part / STANDS)
		var up: float = 0.0
		if part > STANDS:
			var through: float = (part - STANDS) / (1.0 - STANDS)
			ahead = reach * (2.0 * smoothstep(0.0, 1.0, through) - 1.0)
			up = sin(through * PI) * 0.17 * _hip
		var goal: Vector2 = limb.a + limb.b + Vector2(up, ahead) * ease
		goals.append(goal)
		var long: float = (limb.a.length() + limb.b.length()) * STRETCH
		if part <= STANDS:
			sunk = maxf(sunk, -goal.x - sqrt(maxf(long * long - goal.y * goal.y, 0.01)))
	for i in range(_limbs.size()):
		_solve(_limbs[i], goals[i] + Vector2(sunk, 0))


## Bends a limb so that its end is at `goal` from its root, flat on the ground.
func _solve(limb: Dictionary, goal: Vector2) -> void:
	var a: Vector2 = limb.a
	var b: Vector2 = limb.b
	var first: float = maxf(a.length(), 0.001)
	var second: float = maxf(b.length(), 0.001)
	var far: float = clampf(goal.length(), absf(first - second) + 0.001, (first + second) * 0.999)
	goal = goal.normalized() * far
	# The knee stays on the side it is on.
	var side: float = 1.0 if (a + b).cross(a) >= 0.0 else -1.0
	var open: float = acos(clampf((first * first + far * far - second * second) / (2.0 * first * far), -1.0, 1.0))
	var knee: Vector2 = goal.rotated(open * side).normalized() * first
	var upper: float = wrapf(knee.angle() - a.angle(), -PI, PI)
	var lower: float = wrapf((goal - knee).angle() - b.angle(), -PI, PI)
	turns[limb.upper] = upper
	turns[limb.lower] = lower - upper
	turns[limb.end] = -lower
