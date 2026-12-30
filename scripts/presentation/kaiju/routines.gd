extends RefCounted
## What everyone in the paddock does at the place it is in: who squares up to whom,
## which boulder it strikes, the laps it runs, and what flies off. `Poses` holds the
## bodies, and the stage walks them where this says.
const Grounds = preload("res://scripts/presentation/kaiju/training_grounds.gd")
const Props = preload("res://scripts/presentation/kaiju/ground_props.gd")
const Poses = preload("res://scripts/presentation/kaiju/poses.gd")
const PlaceFx = preload("res://scripts/presentation/kaiju/place_fx.gd")
const KaijuView = preload("res://scripts/presentation/kaiju/kaiju_view.gd")
const ElementFx = preload("res://scripts/presentation/kaiju/element_fx.gd")
const Sound = preload("res://scripts/presentation/sound.gd")
const Genes = preload("res://scripts/rules/genes.gd")
## Place -> what one does there. Nobody stands on the trail to the wilds: whoever
## takes it is gone.
const ACTS: Dictionary = {"power": "strike", "guard": "brace", "reflex": "sprint", "endurance": "wade", "spa": "soak", "treatment": "absorb",
	"garden": "meditate", "academy": "study", "watch": "sentry", "city": "ready", "rest": "loaf", "meadow": "graze"}
## Where one can sulk or grieve instead of working, now and then.
const TRAINING: Array[String] = ["power", "guard", "reflex", "endurance"]
## Seconds from the start of a blow until it lands.
const LANDS: float = 0.4
## Seconds between two blows of one kaiju.
const BLOWS: float = 2.8
## Seconds a pupil looks on and then tries it, and how many of them it looks on.
const LESSON: float = 10.0
const LOOKS_ON: float = 6.0
## Half the length of a lap, and how wide and deep the way round the tar is.
const LAP: float = 0.52
const ROUND := Vector2(0.46, 0.22)
## How high a runner clears the hurdle, and how far from it the jump starts.
const JUMP: float = 0.2
const LEAP: float = 0.3

var _stage: Node3D
var _clock: float = 0.0
## Place -> the ids of those at work there, in the order they stand.
var _crews: Dictionary = {}
## Which of a kaiju's blows are on their way: {id, at (when it lands), on}
var _landing: Array[Dictionary] = []


func _init(stage: Node3D) -> void:
	_stage = stage


## Once a frame, before anyone is asked what it does.
func begin(delta: float) -> void:
	_clock += delta
	_crews.clear()
	for id: int in _stage._living:
		var life: Dictionary = _stage._living[id]
		if life.view.plan != null and _is_at_work(id, life):
			_crews.get_or_add(life.station, []).append(id)
	for place: String in _crews:
		_crews[place].sort_custom(func(a: int, b: int) -> bool: return _stage._living[a].order < _stage._living[b].order)
	for blow: Dictionary in _landing.duplicate():
		if _clock >= blow.at:
			_landing.erase(blow)
			_land(blow)


func _is_at_work(id: int, life: Dictionary) -> bool:
	var mood: String = _stage._feeling(id).mood
	if mood in ["asleep", "play"] or id == _stage.carried or _stage.view_of(_stage.witnessed) != null:
		return false
	# Too tired to train, it only sits there.
	if life.job == Grounds.REST and life.station in TRAINING + [Grounds.WATCH]:
		return false
	if life.station in TRAINING and mood in ["sulk", "grief"]:
		return fposmod(_clock + id * 3.1, 13.0) < 7.0
	return ACTS.has(life.station)


## What this one does now: {pose, goal, facing, pace (how much faster than a walk),
## and glued (it is pushed about, always facing the same way)}, or {} for nothing.
func doing(id: int, life: Dictionary) -> Dictionary:
	var place: String = life.station
	if id not in _crews.get(place, []):
		if life.job == Grounds.REST and life.station in TRAINING and _stage._feeling(id).mood == "calm":
			return _act("loaf", life.home, 0.5)
		return {}
	var index: int = _crews[place].find(id)
	match place:
		"power":
			return _power(id, life, index)
		"guard":
			return _guard(id, life, index)
		"reflex":
			return _reflex(life, index)
		"endurance":
			return _endurance(index)
		"academy":
			return _academy(id, life)
		"treatment":
			return _act("absorb", life.home, 0.35 * sin(_clock * 0.4 + id))
		"garden":
			return _act("meditate", _on_a_mat(life), 0.2)
		"spa":
			return _act("soak", life.home, 0.3 - 0.5 * signf(life.home.x - _at(place).x))
		"watch":
			return _watch(id, life)
		"city":
			return _city(id, life)
		"meadow":
			return _meadow(id, life)
	return _act("loaf", life.home, 0.5)


## The same up close, where it stays where it is and faces the camera.
func up_close(id: int, life: Dictionary) -> String:
	if id not in _crews.get(life.station, []):
		return ""
	if life.station == "power" and _is_beat(life, BLOWS, 0.0):
		life.view.attack()
	return "teach" if _teaches(id, life) else ACTS[life.station]


static func _act(pose: String, goal: Vector3, facing: float, pace: float = 1.0, glued: bool = false) -> Dictionary:
	return {"pose": pose, "goal": goal, "facing": facing, "pace": pace, "glued": glued}


func _at(place: String) -> Vector3:
	return _stage.grounds.spots[place].at


static func _way(from: Vector3, to: Vector3) -> float:
	return atan2(to.x - from.x, to.z - from.z)


## How far its nose is ahead of where it stands.
static func _reach(view: KaijuView) -> float:
	return (view.plan.head_at.z + 0.35 * view.plan.head_size) * view.plan.scale


## Whether this moment of its cycle has just come.
func _is_beat(life: Dictionary, every: float, at: float) -> bool:
	var now: float = fposmod(_clock - at, every)
	var key: String = "beat_%.1f_%.1f" % [every, at]
	var before: float = life.beats.get(key, now)
	life.beats[key] = now
	return now < before


## The one it trains with: the first two there take each other on.
func _partner(place: String, index: int) -> int:
	var crew: Array = _crews[place]
	return crew[1 - index] if index < 2 and crew.size() > 1 else -1


## Where each of two stands so that they just meet, halfway between their places.
func _face_off(id: int, other: int, close: float) -> Dictionary:
	var mine: Dictionary = _stage._living[id]
	var theirs: Dictionary = _stage._living[other]
	var middle: Vector3 = (mine.home + theirs.home) * 0.5
	# On Guard a third is at the wall behind them, on Power in front of them.
	if _crews[mine.station].size() > 2:
		middle.z += (0.14 if mine.station == "guard" else -0.12) * _stage._patch
	var side: float = -1.0 if mine.home.x < theirs.home.x else 1.0
	var apart: float = (_reach(mine.view) + _reach(theirs.view)) * close
	# The bigger one has the longer reach, so the middle is where they touch.
	var share: float = _reach(mine.view) / maxf(_reach(mine.view) + _reach(theirs.view), 0.01)
	return {"at": middle + Vector3(side * apart * share, 0, 0), "facing": -side * PI * 0.5}


## The longest necks would have their owners back off the ground altogether.
func _in_reach(place: String, at: Vector3) -> Vector3:
	var middle: Vector3 = _at(place)
	var room: Vector2 = Vector2(0.55, 0.22) * float(_stage._patch)
	return Vector3(clampf(at.x, middle.x - room.x, middle.x + room.x), 0, clampf(at.z, middle.z - room.y - 0.3 * _stage._patch, middle.z + room.y))


func _is_there(life: Dictionary, goal: Vector3) -> bool:
	return life.view.position.distance_to(goal) < 0.12 * _stage._patch


func _strike(id: int, on: Dictionary) -> void:
	_stage._living[id].view.attack()
	_landing.append(on.merged({"id": id, "at": _clock + LANDS}))


## A blow lands: on a boulder, a target, or whoever it spars with.
func _land(blow: Dictionary) -> void:
	var view: KaijuView = _stage.view_of(blow.id)
	if view == null or view.plan == null or not view.visible:
		return
	Sound.play("hit", view.loud - 4.0, Sound.pitch_of(view.plan.scale))
	var struck: KaijuView = _stage.view_of(blow.get("on", -1))
	if struck != null and struck.plan != null:
		struck.flinch()
		PlaceFx.puff(_stage, struck.position.lerp(view.position, 0.4) + Vector3(0, struck.plan.head_at.y * struck.plan.scale * 0.7, 0), "dust", 0.5 * view.plan.scale)
	elif blow.has("point"):
		PlaceFx.puff(_stage, blow.point, blow.kind, 0.35 * _stage._patch * clampf(view.plan.scale, 0.35, 1.2))


## Trading blows, or knocking pieces off a boulder.
func _power(id: int, life: Dictionary, index: int) -> Dictionary:
	var other: int = _partner("power", index)
	if other != -1:
		var stand: Dictionary = _face_off(id, other, 1.1)
		if _is_beat(life, BLOWS, index * BLOWS * 0.5) and _is_there(life, stand.at):
			_strike(id, {"on": other})
		return _act("strike", stand.at, stand.facing)
	var rock: Array = Props.BOULDERS[0 if index == 0 else 4]
	var middle: Vector3 = _at("power") + rock[0] * _stage._patch
	# From the side, to be seen doing it.
	var from: Vector3 = Vector3(1.0, 0, 0.5).normalized() if index == 0 else Vector3(-1.0, 0, 0.1).normalized()
	var at: Vector3 = middle * Vector3(1, 0, 1) + from * (rock[1].x * 0.5 * _stage._patch + _reach(life.view))
	at = _in_reach("power", at)
	if _is_beat(life, BLOWS * 0.75, id * 0.4) and _is_there(life, at):
		_strike(id, {"point": middle + from * rock[1].x * 0.45 * _stage._patch + Vector3(0, 0.1 * _stage._patch, 0), "kind": "stone"})
	return _act("strike", at, _way(at, middle))


## Shoving each other back and forth, or the wall.
func _guard(id: int, life: Dictionary, index: int) -> Dictionary:
	var other: int = _partner("guard", index)
	if other != -1:
		var stand: Dictionary = _face_off(id, other, 0.9)
		var gives: float = 0.1 * sin(_clock * 0.9) + 0.05 * sin(_clock * 2.3)
		return _act("brace", stand.at + Vector3(gives * _stage._patch, 0, 0), stand.facing, 0.8, true)
	var wall: float = _at("guard").z - 0.5 * _stage._patch
	var turned: float = PI - 0.75
	var at := Vector3(life.home.x - 0.12 * _stage._patch, 0, wall + _reach(life.view) * 0.85 * cos(0.75))
	at = _in_reach("guard", at)
	var view: KaijuView = life.view
	if _is_there(life, at) and _is_beat(life, 1.6, id * 0.3) and view.visible:
		_stage.tracks.puff(view.position, 0.5 * view.plan.scale)
	return _act("brace", at, turned)


## Sprints from end to end in lanes of their own, over the hurdle in the middle.
func _reflex(life: Dictionary, index: int) -> Dictionary:
	var crew: int = _crews["reflex"].size()
	var side: float = life.get_or_add("side", 1.0)
	var lane: float = 0.05 + (index - (crew - 1) * 0.5) * (0.42 if crew < 3 else 0.32)
	var end: Vector3 = _at("reflex") + Vector3(side * LAP, 0, lane) * _stage._patch
	if _is_there(life, end):
		side = -side
		life.side = side
		end = _at("reflex") + Vector3(side * LAP, 0, lane) * _stage._patch
	var off: float = absf(life.view.position.x - _at("reflex").x) / _stage._patch
	var aligned: bool = absf(life.view.position.z - end.z) < 0.15 * _stage._patch
	life.view.hop = JUMP * _stage._patch * cos(off / LEAP * PI * 0.5) if off < LEAP and aligned else 0.0
	# Slow until it has come round, or it would run sideways.
	var ahead: float = cos(angle_difference(life.view.rotation.y, side * PI * 0.5))
	return _act("sprint", end, side * PI * 0.5, 2.3 * clampf(ahead, 0.08, 1.0))


## Round and round through the tar, slowly.
func _endurance(index: int) -> Dictionary:
	var turn: float = _clock * 0.28 + TAU * index / _crews["endurance"].size()
	return _act("wade", _at("endurance") + Vector3(cos(turn) * ROUND.x, 0, -sin(turn) * ROUND.y) * _stage._patch, atan2(-sin(turn) * ROUND.x, -cos(turn) * ROUND.y), 0.6, true)


## In the garden one alone takes the right mat, not the grass between the two.
func _on_a_mat(life: Dictionary) -> Vector3:
	var middle: Vector3 = _at("garden")
	return middle + Vector3(0.46 * _stage._patch, 0, 0) if is_equal_approx(life.home.x, middle.x) and _crews.garden.size() == 1 else life.home


## A grown kaiju with someone younger there teaches.
func _teaches(id: int, life: Dictionary) -> bool:
	return life.station == "academy" and life.grown and _crews.academy.any(func(other: int) -> bool: return other != id and not _stage._living[other].grown)


## Pupils look at the board, then try it on the target beside it.
func _academy(id: int, life: Dictionary) -> Dictionary:
	var middle: Vector3 = _at("academy")
	var side: float = 1.0 if life.home.x > middle.x + 0.01 else -1.0
	if _teaches(id, life):
		if _is_beat(life, LESSON, LOOKS_ON - 1.6):
			life.view.attack()
		return _act("teach", life.home, -side * 0.7)
	var patch: float = _stage._patch
	if fposmod(_clock, LESSON) < LOOKS_ON:
		return _act("study", life.home, -side * 1.75)
	var target: Vector3 = middle + Vector3(side * 0.73, 0, 0.1) * patch
	var at: Vector3 = target - Vector3(side * minf(_reach(life.view) + 0.05 * patch, absf(target.x - middle.x)), 0, 0)
	# No further in than its own place, or two would be in each other's way.
	at.x = middle.x + side * maxf(side * (at.x - middle.x), side * (life.home.x - middle.x))
	for blow: float in [LOOKS_ON + 1.3, LOOKS_ON + 2.7]:
		if _is_beat(life, LESSON, blow) and _is_there(life, at):
			_strike(id, {"point": target + Vector3(0, 0.36 * patch, 0), "kind": "straw"})
	return _act("strike", at, side * PI * 0.5)


## A short beat along the stakes, with a long look out at each end.
func _watch(id: int, life: Dictionary) -> Dictionary:
	var end: float = 1.0 if fposmod(_clock + id * 2.3, 15.0) < 7.5 else -1.0
	var at: Vector3 = life.home + Vector3(end * 0.13 * _stage._patch, 0, 0)
	if _is_beat(life, 15.0, 5.5 - id * 2.3) and _is_there(life, at):
		life.view.roar()
	return _act("sentry", at, 0.12 * end)


## Stamping before the gate, now at the city and now back at whoever keeps it waiting.
func _city(id: int, life: Dictionary) -> Dictionary:
	if _is_beat(life, 8.0, 1.6 - id * 1.3):
		life.view.roar()
	return _act("ready", life.home, 0.5 if fposmod(_clock + id * 1.3, 8.0) < 5.0 else PI - 0.6)


## From one patch of flowers to the next, or lying among them.
func _meadow(id: int, life: Dictionary) -> Dictionary:
	var spell: int = floori((_clock + id * 5.0) / 14.0)
	var at: Vector3 = life.home + Vector3(sin(spell * 2.4 + id), 0, 0.5 * cos(spell * 1.7)) * 0.14 * _stage._patch
	return _act("loaf" if (spell + id) % 3 == 0 else "graze", at, 0.8 * sin(spell * 1.9 + id))


## Steam, petals and essence round those who are where they should be.
func dress(id: int, life: Dictionary) -> void:
	var there: bool = id in _crews.get(life.station, []) and not life.view.walking and life.view.visible
	var kind: String = {"spa": "steam", "garden": "petals"}.get(life.station, "") if there else ""
	if life.get("air", "") != kind:
		life.air = kind
		if is_instance_valid(life.get("mist")):
			PlaceFx.fade(life.mist)
		life.mist = PlaceFx.around(life.view, kind, _stage._patch) if kind != "" else null
		if is_instance_valid(life.get("foam")):
			life.foam.queue_free()
		life.foam = PlaceFx.foam(life.view, 0.62 * life.view.plan.scale) if kind == "steam" else null
	if there and life.station == "treatment" and _is_beat(life, 3.0, id * 0.7):
		var fed: String = _stage.grounds.infused.get("treatment", {}).get("element", life.view.plan.element)
		var tall: float = life.view.top * life.view.plan.scale
		for element: String in Genes.makeup(fed):
			ElementFx.cling(life.view, Vector3(0.8, 1.0, 0.8) * tall, element, 1.4)
