extends "res://scripts/presentation/kaiju/lab_stage.gd"
## Where battles are fought: each fight is a row across the square, the
## player's kaiju on the left and the rivals on the right. It only shows what
## it is told (`strike`, `struck`, `fall`, `join`); the battle is rules code.
const ElementFx = preload("res://scripts/presentation/kaiju/element_fx.gd")
const TILT: float = 0.52
## Shares of the camera's distance that stay clear of panels.
const WIDTH_CHOOSING: float = 0.5
const WIDTH_FIGHTING: float = 0.96
const HEIGHT_CLEAR: float = 0.44
## How far apart neighbouring fights stand, as a share of one fight's width.
const APART: float = 0.84

## Set while watching: the camera uses the whole width.
var fighting: bool = false
## Player's side first: {key, view, side, lane, at (where it belongs), down,
## fallen (0 to 1), push (a fading shove), foe, colour}
var actors: Array[Dictionary] = []
var _lanes: int = 1
var _deep: float = 0.0
var _wide: float = 8.0
var _spread: float = 2.4
var _seen_target: Vector3 = Vector3.ZERO
var _seen_distance: float = 14.0


func _clearing() -> float:
	return 18.5


## The city comes close behind the fights, so that they can break it.
func _is_free(at: Vector3) -> bool:
	return Vector2(at.x / 17.0, at.z / (9.5 if at.z < 0.0 else 18.5)).length() < 1.0


## Which district this battle is in.
func go_to(district: String) -> void:
	city.build(district)
	city.add_landmark(district, Vector3(0, 0, -14.0), 1.7)


## Shows these two teams, each kaiju in its lane. Bodies already here stay.
func show_teams(mine: Array, theirs: Array, my_lanes: Array[int], their_lanes: Array[int]) -> void:
	var before: Dictionary = {}
	for actor in actors:
		before[actor.key] = actor
	actors.clear()
	for side in [0, 1]:
		var team: Array = [mine, theirs][side]
		for i in range(team.size()):
			var key: String = "%d_%d" % [side, team[i].id if side == 0 else i]
			var actor: Dictionary = before.get(key, {})
			before.erase(key)
			if actor.is_empty():
				actor = {"key": key, "view": KaijuView.new(), "side": side, "at": Vector3.INF, "down": false, "fallen": 0.0, "push": Vector3.ZERO, "foe": -1,
					"colour": Color(team[i].Genes.element(team[i].element()).glow)}
				add_child(actor.view)
				actor.view.show_kaiju(team[i], KaijuView.FINE if mine.size() + theirs.size() < 4 else 0.05)
				views.append(actor.view)
			actor.lane = (my_lanes if side == 0 else their_lanes)[i]
			actors.append(actor)
	for gone: Dictionary in before.values():
		views.erase(gone.view)
		gone.view.queue_free()
	_lanes = mini(maxi(mine.size(), 1), theirs.size())
	_spread = 2.5 * _room(mine + theirs)
	_place()


## While choosing, the fights are rows from front to back. Once they start they
## draw apart across the screen, a middle one standing further back. Each side
## fans out around its fight's middle.
func _place() -> void:
	var gap: float = _spread * (1.6 if actors.size() <= _lanes * 2 else 2.05)
	_deep = (_lanes - 1) * gap
	if fighting:
		_deep = 0.0 if _lanes == 1 else gap * 0.9
	var duel: float = _wide
	_wide = 5.0
	for i in range(actors.size()):
		var actor: Dictionary = actors[i]
		if actor.down:
			continue
		var beside: Array = actors.filter(func(other: Dictionary) -> bool: return other.side == actor.side and other.lane == actor.lane and not other.down)
		var from_middle: float = beside.find(actor) - (beside.size() - 1) * 0.5
		var reach: float = 1.2
		var length: float = 2.6
		if actor.view.plan != null:
			var plan: RefCounted = actor.view.plan
			reach = maxf(plan.head_at.z * plan.scale, 0.5) + 0.45
			length = (plan.head_at.z - plan.spine[-1].at.z) * plan.scale
		_wide = maxf(_wide, (length + 0.45) * 2.0)
		var out: float = reach - absf(from_middle) * 0.35
		var middle := Vector3(0, 0, _deep * 0.5 - actor.lane * gap)
		if fighting and _lanes > 1:
			middle.x = (actor.lane - (_lanes - 1) * 0.5) * duel * APART
			middle.z = _deep * (-0.5 if actor.lane == 1 else 0.5)
		actor.at = middle + Vector3(out if actor.side == 1 else -out, 0, from_middle * _spread)


func _process(delta: float) -> void:
	_place()
	for actor in actors:
		_live(actor, delta)
	_frame(delta)


func _live(actor: Dictionary, delta: float) -> void:
	var view: KaijuView = actor.view
	view.visible = view.plan != null
	if view.plan == null:
		return
	actor.push = actor.push.lerp(Vector3.ZERO, minf(delta * 5.0, 1.0))
	if actor.down:
		actor.fallen = minf(actor.fallen + delta * 1.6, 1.0)
		var eased: float = actor.fallen * actor.fallen
		view.rotation.z = eased * 1.45 * (1.0 if actor.side == 0 else -1.0)
		view.position.y = eased * 0.32 * view.plan.scale
		return
	if not actor.has("placed"):
		actor.placed = actor.at
		view.position = actor.at
	var way: Vector3 = actor.at - actor.placed
	view.walking = way.length() > 0.12
	actor.placed += way.normalized() * minf(delta * 5.0, way.length())
	view.position = actor.placed + actor.push
	if view.walking:
		tracks.follow(view)
	var facing: Vector3 = Vector3(1.0 if actor.side == 0 else -1.0, 0, 0)
	if view.walking and way.length() > 1.0 and actor.foe == -1:
		facing = way
	elif actor.foe != -1:
		facing = actors[actor.foe].view.position - view.position
	else:
		# Before the fight they show a little of their faces.
		facing.z = 0.45
	view.rotation.y = lerp_angle(view.rotation.y, atan2(facing.x, facing.z), minf(delta * 5.0, 1.0))


func _frame(delta: float) -> void:
	var tall: float = 1.5
	for view in views:
		if view.plan != null:
			tall = maxf(tall, view.top * view.plan.scale)
	var width: float = _wide + 1.0 + (_wide * APART * (_lanes - 1) if fighting else 0.0)
	var most: float = WIDTH_FIGHTING if fighting else WIDTH_CHOOSING
	var fans: float = _spread if actors.size() > _lanes * 2 else 0.0
	var distance: float = maxf(width / most, ((_deep + fans) * sin(TILT) + tall) / HEIGHT_CLEAR) + (_deep + fans) * 0.4
	distance *= zoom
	var target := Vector3(0, tall * 0.35, 0)
	var ease: float = 1.0 if _snap else minf(delta * 2.5, 1.0)
	_snap = _snap and not views.any(func(view: KaijuView) -> bool: return view.plan != null)
	_seen_target = _seen_target.lerp(target, ease)
	_seen_distance = lerpf(_seen_distance, distance, ease)
	var back := Vector3(sin(turn) * cos(tilt), sin(tilt), cos(turn) * cos(tilt))
	_camera.position = _seen_target + back * _seen_distance
	_camera.look_at(_seen_target)
	_camera.v_offset = -lift * _seen_distance
	daylight.haze(_seen_distance)


## Back to the view across the rows.
func face_on() -> void:
	turn = 0.0
	tilt = TILT
	zoom = 1.0


# --- what happens in a battle ---

func roar_all() -> void:
	for actor in actors:
		if actor.view.plan != null:
			actor.view.roar()


## The start of a blow, which lands about 0.4 seconds later.
func strike(by: int, to: int) -> void:
	var actor: Dictionary = actors[by]
	if actor.down or actor.view.plan == null:
		return
	actor.foe = to
	actor.view.attack()
	var way: Vector3 = actors[to].view.position - actor.view.position
	var lean := func(far: float) -> void: actor.push = way.normalized() * far
	create_tween().tween_method(lean, 0.0, 0.55, 0.16).set_delay(0.26)


## The start of a breath over all these enemies, which reaches them about 0.4
## seconds later. A compound blows both its elements at once.
func breathe(by: int, foes: Array, elements: Array) -> void:
	var actor: Dictionary = actors[by]
	if actor.down or actor.view.plan == null or foes.is_empty():
		return
	actor.foe = foes[0]
	actor.view.breathe()
	# A step back first, so that there is air to cross.
	var way: Vector3 = (actors[foes[0]].view.position - actor.view.position).normalized()
	var back: float = 0.7 + 0.5 * actor.view.plan.scale
	var step := create_tween()
	step.tween_method(func(far: float) -> void: actor.push = -way * far, 0.0, back, 0.25)
	step.tween_method(func(_far: float) -> void: actor.push = -way * back, 0.0, 1.0, KaijuView.BLOWS)
	var blow := func() -> void:
		if actor.down:
			return
		var mouths: Array[Vector3] = actor.view.mouths()
		for i in range(maxi(mouths.size(), foes.size())):
			var to: Vector3 = _middle(foes[i % foes.size()])
			for element: String in elements:
				ElementFx.stream(self, mouths[i % mouths.size()], to, element, KaijuView.BLOWS / maxf(1.0, foes.size() * 0.6), 1.0 + 0.3 * actor.view.plan.scale)
	create_tween().tween_callback(blow).set_delay(KaijuView.BREATH - 0.05)


## What an element left on it, for as long as it lasts.
func afflict(who: int, element: String, seconds: float) -> void:
	var actor: Dictionary = actors[who]
	if actor.down or actor.view.plan == null:
		return
	var old: Variant = actor.get("on_" + element)
	if is_instance_valid(old):
		old.queue_free()
	var tall: float = actor.view.plan.head_at.y * actor.view.plan.scale
	actor["on_" + element] = ElementFx.cling(actor.view, Vector3(tall * 0.6, tall, tall * 0.8), element, seconds)


func struck(by: int, to: int, hard: bool) -> void:
	var actor: Dictionary = actors[to]
	var way: Vector3 = (actor.view.position - actors[by].view.position).normalized()
	actor.push = way * (0.6 if hard else 0.32)
	if actor.foe == -1:
		actor.foe = by
	if hard:
		city.shock(actor.view.position, 13.0, 1)
	_burst(_middle(to) - way * 0.5, actors[by].colour, 26 if hard else 14)


func fall(who: int) -> void:
	actors[who].down = true
	actors[who].view.walking = false
	city.shock(actors[who].view.position, 15.0, 4)
	tracks.puff(actors[who].view.position, 2.2)
	for key: String in actors[who]:
		if key.begins_with("on_") and is_instance_valid(actors[who][key]):
			actors[who][key].emitting = false
	for actor in actors:
		if actor.foe == who:
			actor.foe = -1


func join(who: int, lane: int) -> void:
	actors[who].lane = lane
	actors[who].foe = -1


func _middle(who: int) -> Vector3:
	var view: KaijuView = actors[who].view
	return view.position + Vector3(0, 0.8 if view.plan == null else view.plan.head_at.y * view.plan.scale * 0.7, 0)


func _burst(at: Vector3, colour: Color, count: int) -> void:
	var sparks := CPUParticles3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.07
	ball.height = 0.14
	ball.radial_segments = 6
	ball.rings = 3
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = colour
	ball.material = glow
	sparks.mesh = ball
	sparks.position = at
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = count
	sparks.lifetime = 0.6
	sparks.spread = 180.0
	sparks.initial_velocity_min = 1.5
	sparks.initial_velocity_max = 4.5
	sparks.gravity = Vector3(0, -7, 0)
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	sparks.scale_amount_curve = shrink
	add_child(sparks)
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)


## Above a kaiju's back on the screen, for its name and health.
func head_point(who: int) -> Vector2:
	var view: KaijuView = actors[who].view
	var high: float = 1.5 if view.plan == null else minf(view.top, view.plan.head_at.y + 1.0) * view.plan.scale
	return _camera.unproject_position(view.position + Vector3(0, high + 0.15, 0))


func pick(at: Vector2) -> int:
	var best: int = -1
	var nearest: float = 150.0
	for i in range(actors.size()):
		var away: float = _camera.unproject_position(_middle(i)).distance_to(at)
		if actors[i].view.plan != null and away < nearest:
			nearest = away
			best = i
	return best
