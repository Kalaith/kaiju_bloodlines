extends RefCounted
## How a body holds itself while it does something: soaking, meditating, bracing
## against a wall. Laid over breath, gait and mood, and eased in and out, so any of
## them can follow any other. `Routines` says who does what, and where.
const ALL: Array[String] = ["strike", "brace", "sprint", "wade", "soak", "absorb", "meditate", "study", "teach", "sentry", "ready", "loaf", "graze"]
## Those that go on while it walks.
const MOVING: Array[String] = ["brace", "sprint", "wade"]
## How far legs fold under it, against the height of the hip.
const LYING: float = 0.46
const SITTING: float = 0.62
## How much of the way up to its chest is under water in a bath.
const DEEP: float = 0.64
## Seconds that a blow taken shows.
const FLINCH: float = 0.5

## How far shut its eyes are, 0 to 1, for the body to close.
var eyes: float = 0.0
## Name -> how far it is into that pose, 0 to 1.
var _into: Dictionary = {}
var _struck: float = 0.0
var _view: Node3D
var _plan: RefCounted
var _upright: float = 1.0


func _init(view: Node3D) -> void:
	_view = view


## A blow lands on it.
func flinch() -> void:
	_struck = FLINCH


## Lays what it does over the pose it has. Returns how far that lifts its body.
func apply(delta: float, doing: String, busy: bool, walking: bool, clock: float) -> float:
	_plan = _view.plan
	_upright = 0.0 if _plan.planted() else 1.0
	eyes = 0.0
	var lift: float = 0.0
	for pose: String in ALL:
		var wanted: bool = pose == doing and not busy and (not walking or pose in MOVING)
		var much: float = move_toward(_into.get(pose, 0.0), float(wanted), delta * 1.8)
		_into[pose] = much
		if much > 0.0:
			lift += call("_" + pose, smoothstep(0.0, 1.0, much), clock)
	_struck = maxf(_struck - delta, 0.0)
	if _struck > 0.0:
		var jolt: float = sin(_struck / FLINCH * PI)
		_add("spine", -0.2 * _upright * jolt, 0.12 * jolt)
		_add("neck", -0.25 * jolt)
		_add("head", -0.12 * jolt, 0.0, 0.3 * jolt)
	return lift


func _add(bone: String, x: float, y: float = 0.0, z: float = 0.0) -> void:
	_view._add(bone, x, y, z)


## Both arms the same way, mirrored. Those that walk on theirs keep them down.
func _arms(much: float, upper: Vector3, lower: float) -> void:
	if _upright == 0.0:
		return
	for side: String in ["L", "R"]:
		var hand: float = 1.0 if side == "L" else -1.0
		_add("arm" + side, upper.x * much, upper.y * hand * much, upper.z * hand * much)
		_add("fore" + side, lower * much)


func _tail(root: float, x: float, y: float) -> void:
	for i in range(_plan.TAIL_BONES):
		_add("tail%d" % i, root if i == 0 else x, y)


func _wings(much: float) -> void:
	if _plan.bone_index.has("wingL"):
		for hand: float in [1.0, -1.0]:
			_add("wingL" if hand > 0.0 else "wingR", 0.0, -0.2 * much * hand, 0.5 * much * hand)


## On its toes with its guard up, between two blows.
func _strike(much: float, clock: float) -> float:
	_add("spine", 0.14 * _upright * much, 0.1 * sin(clock * 2.4) * much)
	_add("neck", 0.1 * much)
	_add("head", -0.12 * much)
	_arms(much, Vector3(-0.75 + 0.1 * sin(clock * 4.8), -0.2, 0.1), -0.8)
	_tail(0.12 * much, 0.03 * much, 0.08 * sin(clock * 4.8) * much)
	return absf(sin(clock * 4.8)) * 0.06 * much


## Head down and shoving with all it has, heave after heave.
func _brace(much: float, clock: float) -> float:
	var heave: float = heave_at(clock)
	_add("spine", (0.22 + 0.2 * heave) * _upright * much)
	_add("chest", 0.12 * _upright * much, 0.0, 0.015 * sin(clock * 38.0) * heave * much)
	_add("neck", (0.2 + 0.12 * heave) * much)
	_add("head", (0.16 - 0.1 * heave) * much, 0.0, 0.03 * sin(clock * 35.0) * heave * much)
	_add("jaw", 0.12 * heave * much)
	_arms(much, Vector3(-1.15 - 0.2 * heave, 0.0, 0.12), -0.5 + 0.35 * heave)
	_tail(0.2 * much, 0.05 * heave * much, 0.0)
	eyes = maxf(eyes, 0.45 * heave * much)
	return -0.07 * heave * much


## How hard it is shoving right now, 0 to 1.
static func heave_at(clock: float) -> float:
	return smoothstep(-0.2, 0.7, sin(clock * 1.9))


## Stretched out low, its tail streaming behind.
func _sprint(much: float, clock: float) -> float:
	var swing: float = sin(_view._gait.phase * TAU) * _view._gait.much
	_add("spine", 0.26 * _upright * much)
	_add("neck", (0.1 - 0.05 * absf(swing)) * much)
	_add("head", -0.26 * _upright * much)
	if _upright > 0.0:
		_arms(much, Vector3(-0.3, 0.0, 0.05), -0.95)
		_add("armL", 0.45 * swing * much)
		_add("armR", -0.45 * swing * much)
	_tail(0.3 * much, 0.03 * much, 0.05 * sin(clock * 9.0) * much)
	return 0.0


## Up to its knees in tar, dragging each foot out, its arms held clear.
func _wade(much: float, _clock: float) -> float:
	var haul: float = sin(_view._gait.phase * TAU) * _view._gait.much
	_add("spine", (0.18 + 0.05 * absf(haul)) * _upright * much, 0.1 * haul * much, 0.12 * haul * _upright * much)
	_add("neck", (0.14 + 0.14 * absf(haul)) * much, -0.08 * haul * much)
	_add("head", 0.08 * much, 0.0, -0.1 * haul * much)
	_add("jaw", (0.16 + 0.12 * absf(haul)) * much)
	_arms(much, Vector3(-0.55, 0.1, 0.55), -0.6)
	_tail(0.3 * much, 0.04 * much, 0.0)
	return -0.42 * _hip() * much


## Sunk into the water to its chest, head back, drifting off.
func _soak(much: float, clock: float) -> float:
	var down: float = _view._crouch(much, LYING)
	var sigh: float = sin(clock * 0.8)
	_add("spine", (-0.1 * _upright + 0.02 * sigh) * much)
	_add("neck", (-0.16 + 0.03 * sigh) * much, 0.0, 0.05 * sin(clock * 0.5) * much)
	_add("head", -0.14 * much, 0.0, 0.12 * sin(clock * 0.5) * much)
	_arms(much, Vector3(-0.45 + 0.08 * sigh, 0.15, 0.7 + 0.08 * sigh), -0.35)
	_tail(0.0, 0.03 * much, 0.12 * sin(clock * 1.1) * much)
	# Now and then it opens an eye.
	eyes = maxf(eyes, much * (0.95 - 0.55 * smoothstep(0.75, 0.95, sin(clock * 0.37))))
	# The water is up to its chest, whatever its build.
	return -maxf(down, DEEP * _view._above_ground("chest") * much) + 0.035 * sin(clock * 1.3) * much


## Arms and wings wide, face to the sky, drinking it in.
func _absorb(much: float, clock: float) -> float:
	var surge: float = smoothstep(0.2, 1.0, sin(clock * 1.5))
	_add("spine", (-0.1 - 0.05 * surge) * _upright * much)
	_add("chest", -0.1 * much, 0.0, 0.02 * sin(clock * 33.0) * surge * much)
	_add("neck", (-0.24 - 0.06 * surge) * much)
	_add("head", (-0.24 - 0.1 * surge) * much)
	_add("jaw", (0.1 + 0.25 * surge) * much)
	_arms(much, Vector3(-0.4, 0.25, 0.85 + 0.15 * surge), -0.3)
	_wings(much * (0.7 + 0.3 * surge))
	_tail(0.2 * much, 0.08 * much, 0.06 * sin(clock * 2.0) * much)
	eyes = maxf(eyes, 0.85 * much)
	return 0.0


## Seated, eyes shut, hands together, and a little off the ground.
func _meditate(much: float, clock: float) -> float:
	var down: float = _view._crouch(much, SITTING if _upright > 0.0 else LYING)
	var breath: float = sin(clock * 0.7)
	_add("spine", 0.02 * breath * much)
	_add("chest", -0.04 * breath * much)
	_add("neck", (0.04 - 0.02 * breath) * much)
	_add("head", 0.14 * much)
	_arms(much, Vector3(-0.3, -0.4, 0.0), -0.5)
	_tail(0.1 * much, 0.0, 0.26 * much)
	eyes = maxf(eyes, much)
	return -down + (0.2 + 0.07 * sin(clock * 0.9)) * much


## A hand to its chin, tilting its head, then nodding as it sinks in.
func _study(much: float, clock: float) -> float:
	var nod: float = smoothstep(0.4, 0.7, sin(clock * 0.8)) * sin(clock * 6.0)
	_add("neck", -0.08 * much)
	_add("head", 0.16 * nod * much, 0.0, 0.26 * sin(clock * 0.55) * much)
	if _upright > 0.0:
		_add("armR", -0.7 * much, 0.45 * much)
		_add("foreR", -1.25 * much)
		_add("armL", -0.35 * much, -0.3 * much)
		_add("foreL", -0.7 * much)
	_tail(0.0, 0.0, 0.08 * sin(clock * 2.0) * much)
	return 0.0


## Pointing things out to its class with one arm, or its nose without any to spare.
func _teach(much: float, clock: float) -> float:
	var point: float = smoothstep(-0.3, 0.4, sin(clock * 1.1))
	_add("chest", -0.06 * much, 0.16 * sin(clock * 1.1) * much)
	_add("neck", -0.14 * much, 0.2 * sin(clock * 1.1) * much)
	_add("head", 0.12 * sin(clock * 5.0) * (1.0 - point) * much)
	_add("jaw", (0.1 + 0.1 * sin(clock * 9.0)) * much)
	if _upright > 0.0:
		_add("armL", -1.5 * point * much, 0.0, (0.4 + 0.12 * sin(clock * 7.0)) * point * much)
		_add("foreL", (-0.2 - 0.5 * (1.0 - point)) * much)
		_add("armR", 0.25 * much, 0.0, -0.3 * much)
		_add("foreR", -0.9 * much)
	return 0.0


## Drawn up tall, sweeping the horizon, at times with a hand over its eyes.
func _sentry(much: float, clock: float) -> float:
	var sweep: float = clampf(sin(clock * 0.55) * 1.5, -1.0, 1.0)
	_add("spine", -0.06 * _upright * much)
	_add("chest", -0.08 * much, 0.14 * sweep * much)
	_add("neck", -0.18 * much, 0.4 * sweep * much)
	_add("head", 0.1 * much, 0.45 * sweep * much)
	if _upright > 0.0:
		var peer: float = smoothstep(0.1, 0.5, sin(clock * 0.31)) * much
		_add("armR", -1.7 * peer, 0.35 * peer)
		_add("foreR", -1.3 * peer)
	_tail(0.16 * much, 0.04 * much, 0.1 * sin(clock * 1.6) * much)
	return 0.0


## It can't wait: stamping one foot after the other and pumping its arms.
func _ready(much: float, clock: float) -> float:
	var beat: float = sin(clock * 5.0)
	for side: String in ["L", "R"]:
		var up: float = maxf(beat if side == "L" else -beat, 0.0) * much
		_add("thigh" + side, -0.5 * up)
		_add("shin" + side, 0.8 * up)
		_add("foot" + side, -0.3 * up)
		if _upright > 0.0:
			_add("arm" + side, (-0.6 - 0.5 * up) * much)
			_add("fore" + side, (-1.0 + 0.4 * up) * much)
	if _upright == 0.0:
		# Pawing at the road with one front foot.
		var paw: float = maxf(sin(clock * 5.0), 0.0) * smoothstep(-0.2, 0.2, sin(clock * 0.9)) * much
		_add("armR", -0.6 * paw)
		_add("foreR", 1.1 * paw)
		_add("handR", -0.3 * paw)
	_add("spine", 0.1 * _upright * much, 0.0, 0.05 * beat * _upright * much)
	_add("neck", -0.08 * much)
	_add("head", 0.08 * absf(beat) * much)
	_tail(0.24 * much, 0.06 * much, 0.1 * beat * much)
	return 0.0


## Lying down with its head up, idly looking about, and a yawn now and then.
func _loaf(much: float, clock: float) -> float:
	var down: float = _view._crouch(much, LYING)
	var yawn: float = smoothstep(0.93, 0.99, sin(clock * 0.45)) * much
	_add("spine", 0.12 * _upright * much)
	_add("neck", -0.05 * much - 0.2 * yawn)
	_add("head", 0.06 * much - 0.3 * yawn)
	_add("jaw", 0.6 * yawn)
	_arms(much, Vector3(-0.2, 0.0, 0.1), -0.7)
	_view._furl(0.7 * much)
	_tail(0.14 * much, 0.0, (0.2 + 0.06 * sin(clock * 0.9)) * much)
	eyes = maxf(eyes, maxf(0.3 * much, yawn))
	return -down


## Its nose among the flowers, coming up to chew.
func _graze(much: float, clock: float) -> float:
	var low: float = smoothstep(-0.4, 0.3, sin(clock * 0.6)) * much
	_add("spine", 0.4 * _upright * low)
	_add("chest", 0.2 * _upright * low)
	_add("neck", 0.5 * low, 0.18 * sin(clock * 0.9) * low)
	_add("head", 0.2 * low + 0.04 * sin(clock * 7.0) * low)
	_add("jaw", (0.12 + 0.1 * sin(clock * 7.0)) * much)
	_tail(0.1 * low, 0.0, 0.08 * sin(clock * 1.4) * much)
	return 0.0


func _hip() -> float:
	return _view._above_ground("thighL")
