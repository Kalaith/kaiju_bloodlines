extends "res://scripts/presentation/kaiju/lab_stage.gd"
## The paddock: every kaiju at once, each at the place its job gives it and
## acting that out. The camera takes in everyone, or goes close to one.
const Grounds = preload("res://scripts/presentation/kaiju/training_grounds.gd")
const Omens = preload("res://scripts/presentation/kaiju/omens.gd")
const Skyline = preload("res://scripts/presentation/kaiju/skyline.gd")
const Routines = preload("res://scripts/presentation/kaiju/routines.gd")
const Nest = preload("res://scripts/presentation/kaiju/nest.gd")
const ElementFx = preload("res://scripts/presentation/kaiju/element_fx.gd")
const Genes = preload("res://scripts/rules/genes.gd")
## Seconds that a new legend lights up the paddock.
const GLORY: float = 3.5
const CLEARING: float = 24.0
## The widest and tallest share of the camera's distance that panels leave clear.
const CLEAR_WIDTH: float = 0.9
const CLEAR_HEIGHT: float = 0.375
const TILT: float = 0.56
## Room for a grown kaiju that has not evolved.
const PATCH: float = 3.3

## The kaiju the camera is close to, or -1 for the whole paddock.
var focus: int = -1
var selected: int = -1
var card_open: bool = false
## id -> the kaiju someone still looks like, until its change has been shown.
var before: Dictionary = {}
## What the one looked at is about to turn into, to leave room for both.
var coming: KaijuView = null
## id -> how each one feels (see rules/mood.gd).
var moods: Dictionary = {}
## id -> what each one needs (see mood.needs).
var needs: Dictionary = {}
## Who is being carried, or -1, over which place, and how it takes that (see mood.over).
var carried: int = -1
var carried_over: String = ""
var stirred: int = 0
## id -> {view, body, fine, home, goal, wait, job, place, station (where it stands),
## order (which one there), grown, beats}
var _living: Dictionary = {}
var routines: Routines
var _patch: float = 4.0
var grounds: Grounds
var nest: Nest
var omens: Omens
var skyline: Skyline
## A boss comes tonight: whoever is awake keeps an eye on where from.
var uneasy: bool = false
## Whether the newly hatched come out of the nest, not already at their place.
var opened: bool = false
var _ring: MeshInstance3D
var _seen_target: Vector3 = Vector3.ZERO
var _seen_distance: float = 10.0
var _clock: float = 0.0
## Someone is changing before everyone's eyes: who is awake turns that way. Or -1.
var witnessed: int = -1
## Seconds they keep looking once it is over, or 0 for until told.
var _stare: float = 0.0
var _glory: OmniLight3D
## How far through lighting up the paddock it is, 1 to 0.
var _glory_left: float = 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	super()
	routines = Routines.new(self)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.93
	torus.outer_radius = 1.0
	torus.material = Grounds.plain(Color("ffd166"), true)
	_ring.mesh = torus
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	grounds = Grounds.new()
	add_child(grounds)
	nest = Nest.new()
	add_child(nest)
	omens = Omens.new()
	add_child(omens)
	skyline = Skyline.new()
	add_child(skyline)
	# All districts are in sight beyond the gate.
	for i in range(City.LOOKS.size()):
		var along: float = i - (City.LOOKS.size() - 1) * 0.5
		city.add_landmark(City.LOOKS.keys()[i], Vector3(along * 7.4, 0, -28.0 + absf(along) * 1.2), 1.5)
	for lot: Vector3 in Skyline.LOTS:
		city.clear(lot, 1.7)
	overview()


## How near a boss is (see boss.nearing): its sign, the patrols and the traffic.
func show_boss(now: Dictionary) -> void:
	omens.show_stage(now)
	uneasy = now.stage == "night"
	city.thin_traffic({"warn": 0.35, "night": 0.08}.get(now.stage, 1.0))


func _clearing() -> float:
	return CLEARING


## Shows exactly these kaiju, the `party` at the gate, eggs and machines, with
## the `worn` resting on their feet and the `elders` in the meadow. A body is sculpted again only when it changed.
func show_all(kaiju: Array, party: Array[int] = [], eggs: Array[Dictionary] = [], worn: Array[int] = [], machines: Array[String] = [], elders: Array[RefCounted] = [], works: Array = []) -> void:
	var gone: Array = _living.keys()
	for one: RefCounted in kaiju:
		gone.erase(one.id)
	for id: int in gone:
		views.erase(_living[id].view)
		_living[id].view.queue_free()
		_living.erase(id)
	_lay_out(kaiju, party, elders, machines + works)
	grounds.show_meadow(not elders.is_empty())
	nest.position = grounds.nest_at()
	nest.scale = Vector3.ONE * _patch
	nest.show_eggs(eggs)
	opened = true
	for now: RefCounted in kaiju:
		var one: RefCounted = before.get(now.id, now)
		var life: Dictionary = _living[one.id]
		life.job = "rest" if one.id in worn else one.job
		life.place = one.job
		life.view.mood = _feeling(one.id).mood
		life.grown = one.is_adult()
		var body: String = str([one.growth, one.raised, one.forms, one.manifest(), one.realm, one.grown, one.woken, one.legend])
		var fine: bool = (one.id == focus or kaiju.size() <= 2) and one == now
		if life.body != body or (fine and not life.fine):
			life.body = body
			life.fine = fine
			life.view.show_kaiju(one, KaijuView.FINE if fine else KaijuView.QUICK)


## Everyone at its place, bigger bodies making the whole paddock roomier.
func _lay_out(kaiju: Array, party: Array[int], elders: Array[RefCounted], owned: Array) -> void:
	var most: float = 0.0
	var crowd: Dictionary = {}
	var hatched: Array = kaiju.filter(func(one: RefCounted) -> bool: return opened and one.growth == 0.0 and (not one.parents.is_empty() or one.found != "")).map(func(one: RefCounted) -> int: return one.id)
	for one: RefCounted in kaiju:
		most = maxf(most, _room([one]) * lerpf(0.7, 1.0, one.growth))
		var place: String = Grounds.CITY if one.id in party else (Grounds.MEADOW if one in elders else one.job)
		crowd[place] = crowd.get(place, []) + [one.id]
	_patch = PATCH * snappedf(most, 0.1)
	grounds.arrange(_patch, crowd.get(Grounds.REST, []).size())
	grounds.equip(owned)
	var spots: Dictionary = {}
	var stations: Dictionary = {}
	var behind: Array[int] = []
	for place: String in crowd:
		for i in range(crowd[place].size()):
			spots[crowd[place][i]] = grounds.stand(place, i, crowd[place].size())
			stations[crowd[place][i]] = [place, i]
			if place in Grounds.WINGS and i >= 2:
				behind.append(crowd[place][i])
	for one: RefCounted in kaiju:
		if _feeling(one.id).mood == "asleep" and stations.get(one.id, [""])[0] == Grounds.REST:
			spots[one.id] = _on_the_mat(one, spots[one.id])
	for one: RefCounted in kaiju:
		_settle(one.id, _beside(one, kaiju, spots), one.id in hatched)
		_living[one.id].behind = one.id in behind
		_living[one.id].station = stations[one.id][0]
		_living[one.id].order = stations[one.id][1]


func _feeling(id: int) -> Dictionary:
	return moods.get(id, {"mood": "calm", "with": 0})


## Its own spot, or right up against the parent it sleeps with.
func _beside(one: RefCounted, kaiju: Array, spots: Dictionary) -> Vector3:
	var with: int = _feeling(one.id).with
	if _feeling(one.id).mood != "asleep" or not spots.has(with):
		return spots[one.id]
	var nestlings: Array = kaiju.filter(func(other: RefCounted) -> bool: return _feeling(other.id).mood == "asleep" and _feeling(other.id).with == with)
	var parent: RefCounted = kaiju.filter(func(other: RefCounted) -> bool: return other.id == with)[0]
	var at: int = nestlings.find(one)
	var near: float = 0.95 * _room([parent]) + 0.3
	# On its inner side first, so that nobody lies across the rim.
	var inward: float = -signf(spots[with].x) if absf(spots[with].x) > 0.1 else 1.0
	var spot: Vector3 = spots[with] + Vector3(near * inward * (1.0 if at % 2 == 0 else -1.0), 0, near * 0.6 - 0.7 * floori(at * 0.5))
	return _on_the_mat(one, spot) if one.job == Grounds.REST else spot


## The nearest spot in the bed where all of it lies within the rim.
func _on_the_mat(one: RefCounted, spot: Vector3) -> Vector3:
	var bed: Dictionary = grounds.spots[Grounds.REST]
	var long: float = _room([one]) * lerpf(0.5, 1.0, one.growth)
	var room := Vector2(maxf(bed.half.x - 2.3 * long, 0.1), maxf(bed.half.y - 0.7 * long, 0.1))
	return bed.at + Vector3(clampf(spot.x - bed.at.x, -room.x, room.x), 0, clampf(spot.z - bed.at.z, -room.y, room.y))


## A newcomer appears at its place, or in the nest if it just hatched; anyone
## else walks there.
func _settle(id: int, home: Vector3, hatched: bool) -> void:
	if not _living.has(id):
		var view := KaijuView.new()
		add_child(view)
		view.position = grounds.nest_at() if hatched else home
		view.rotation.y = 0.5
		# No two breathe or wag in step.
		view.start_at(id * 3.7)
		views.append(view)
		_living[id] = {"view": view, "body": "", "fine": false, "home": home, "goal": home, "wait": _rng.randf_range(0.5, 3.0), "job": "rest", "place": "rest", "station": "rest", "order": 0, "grown": true, "beats": {}}
	elif not _living[id].home.is_equal_approx(home):
		_living[id].home = home
		_living[id].goal = home


func view_of(id: int) -> KaijuView:
	return _living[id].view if _living.has(id) else null


func overview() -> void:
	if _living.has(focus):
		_living[focus].goal = _living[focus].home
	focus = -1
	turn = 0.0
	tilt = TILT
	zoom = 1.0


func go_close(id: int) -> void:
	focus = id
	turn = 0.62
	tilt = 0.16
	zoom = 1.0


func _process(delta: float) -> void:
	_clock += delta
	if _stare > 0.0:
		_stare -= delta
		if _stare <= 0.0:
			witnessed = -1
	if _glory_left > 0.0:
		_glory_left = maxf(_glory_left - delta / GLORY, 0.0)
		_glory.light_energy = 7.0 * smoothstep(0.0, 0.8, _glory_left)
	routines.begin(delta)
	for id: int in _living:
		_live(id, _living[id], delta)
		routines.dress(id, _living[id])
	_press_down()
	_aim(delta)
	var chosen: KaijuView = view_of(selected)
	_ring.visible = chosen != null and focus == -1 and chosen.plan != null
	if _ring.visible:
		_ring.position = chosen.position + Vector3(0, 0.03, 0)
		var size: float = 0.7 + 1.0 * chosen.plan.scale
		_ring.scale = Vector3(size, 0.4, size)


## Whoever is in the bed or the tar leaves a mark there.
func _press_down() -> void:
	var at: Dictionary = {Grounds.REST: [], "endurance": []}
	for life: Dictionary in _living.values():
		if at.has(life.place) and life.view.plan != null and life.view.position.distance_to(life.home if life.place == Grounds.REST else grounds.spots[life.place].at) < _patch * 0.6:
			at[life.place].append(life.view.position)
	grounds.press(at)


func _live(id: int, life: Dictionary, delta: float) -> void:
	var view: KaijuView = life.view
	if view.plan == null:
		return
	var facing: float = 0.0 if id == focus else 0.5
	view.walking = false
	# The whole paddock at once is a murmur.
	view.loud = 0.0 if id == focus else -15.0
	if _living.has(focus) and id != focus:
		# Near the one looked at, the others recede with their distance.
		view.loud = -11.0 - clampf(view.position.distance_to(_living[focus].view.position) * 0.8, 0.0, 12.0)
	life.wait -= delta
	view.hop = 0.0
	var act: Dictionary = {} if id == focus else routines.doing(id, life)
	# Off to the nest and back, it does nothing else.
	var roams: bool = needs.get(id, {}).get("nest", false) and life.station == Grounds.REST
	if not act.is_empty() and not roams:
		life.goal = act.goal
		life.away = true
	elif life.get("away", false) and id != carried and witnessed == -1 and id != focus:
		# Done with it, back to its own spot.
		life.goal = life.home
		life.away = false
	view.activity = act.get("pose", "")
	if id == focus:
		# It stands still to be looked at, doing on the spot what it does there.
		life.goal = view.position
		view.activity = routines.up_close(id, life)
		view.walking = view.activity in ["sprint", "wade"]
	elif act.get("glued", false) and life.goal.distance_to(view.position) < _patch * 0.35:
		# Pushed about, or going round in a ring, but never turning to its next step.
		view.walking = life.goal.distance_to(view.position) > 0.002
		view.position = view.position.move_toward(life.goal, delta * act.pace * (0.5 + 0.7 * view.plan.scale) * maxf(1.0, _patch / PATCH))
		facing = act.facing
		tracks.follow(view)
	elif life.goal.distance_to(view.position) > 0.08:
		var way: Vector3 = life.goal - view.position
		facing = atan2(way.x, way.z)
		view.position += way.normalized() * minf(delta * act.get("pace", 1.0) * (0.5 + 0.7 * view.plan.scale + (way.length() if way.length() > _patch * 0.4 else 0.0)), way.length())
		view.walking = true
		tracks.follow(view)
	elif _feeling(id).mood == "play" and life.wait <= 0.0:
		_play(id, life)
	elif life.wait <= 0.0:
		life.wait = _rng.randf_range(2.5, 6.0)
		if needs.get(id, {}).get("nest", false) and life.place == Grounds.REST and _feeling(id).mood == "calm":
			# Over to the nest for a look, and back.
			life.goal = _by_the_nest(id) if life.goal.is_equal_approx(life.home) else life.home
	if not act.is_empty() and not view.walking:
		facing = act.facing
	if _feeling(id).mood == "asleep" and not view.walking:
		# Lengthwise, so that neither head nor tail lies across a rim.
		facing = 0.3 if life.place == Grounds.REST else 0.15
	elif _feeling(id).mood == "sulk" and id != focus and not view.walking:
		# Its back to everyone.
		facing = 2.6
	facing = _show_needs(id, view, facing)
	view.rotation.y = lerp_angle(view.rotation.y, facing, minf(delta * (8.0 if view.activity == "sprint" else 3.0), 1.0))


## Its wounds, a longing look at the bed, an eye for a mate, or what it makes of
## being carried where it is held now. Returns where it faces.
func _show_needs(id: int, view: KaijuView, facing: float) -> float:
	var need: Dictionary = needs.get(id, {"weary": false, "hurt": 0.0, "fond": 0, "nest": false, "due": false})
	view.hurt = need.hurt
	view.stirred = stirred if id == carried else 0
	view.intent = 0.0
	view.uneasy = uneasy and id != focus
	if view.stirred != 0:
		var there: Vector3 = grounds.spots[carried_over].at - view.position
		# Towards what it loves, and away from what it does not.
		if there.length() > 0.5:
			facing = atan2(there.x, there.z) + (0.0 if stirred > 0 else PI)
			facing = clampf(wrapf(facing, -PI, PI), -1.2, 1.2)
		return facing
	if need.due and witnessed != id:
		_flicker(id, view)
	elif _living[id].erase("beat"):
		view.burn(0.0)
	if id == focus or view.walking:
		return facing
	if view_of(witnessed) != null and _feeling(id).mood != "asleep":
		var there: Vector3 = view_of(witnessed).position - view.position
		_look_to(view, atan2(there.x, there.z))
		return lerp_angle(facing, atan2(there.x, there.z), 0.7)
	if uneasy and _feeling(id).mood != "asleep" and sin(_clock * 0.6 + id * 2.1) > -0.4:
		var way: Vector3 = Omens.PLACE - view.position
		_look_to(view, atan2(way.x, way.z))
		return facing
	var mate: KaijuView = view_of(need.fond)
	if mate != null and mate.plan != null and sin(_clock * 0.7 + mini(id, need.fond)) > -0.2:
		var way: Vector3 = mate.position - view.position
		var to: float = atan2(way.x, way.z)
		_look_to(view, to)
		return lerp_angle(facing, to, 0.5)
	if need.nest and _feeling(id).mood != "asleep" and (_living[id].goal != _living[id].home or sin(_clock * 0.7 + id * 1.3) > 0.0):
		var way: Vector3 = grounds.nest_at() - view.position
		_look_to(view, atan2(way.x, way.z))
		return atan2(way.x, way.z) if _living[id].goal != _living[id].home else facing
	if need.weary and sin(_clock * 0.8 + id * 1.9) > 0.1:
		var way: Vector3 = grounds.spots[Grounds.REST].at - view.position
		_look_to(view, atan2(way.x, way.z))
	return facing


## Beside the nest, each parent on a side of its own.
func _by_the_nest(id: int) -> Vector3:
	var side: float = 1.0 if id % 2 == 0 else -1.0
	for other: int in _living:
		if other != id and needs.get(other, {}).get("nest", false):
			side = 1.0 if id > other else -1.0
	return grounds.nest_at() + Vector3(side * 0.95, 0, -0.05) * _patch


## What it is made of flares up in it for a moment, every few seconds.
func _flicker(id: int, view: KaijuView) -> void:
	var beat: float = fposmod(_clock + id * 1.7, 4.2)
	var before_now: float = _living[id].get("beat", beat)
	_living[id].beat = beat
	view.burn(0.0 if beat > 0.9 else 0.22 * sin(beat / 0.9 * PI) * (0.7 + 0.3 * sin(_clock * 37.0)))
	if beat < before_now:
		var tall: float = view.top * view.plan.scale
		for element: String in Genes.makeup(view.plan.element):
			ElementFx.burst(self, view.position + Vector3(_rng.randf_range(-0.3, 0.3), 0.6, 0.25) * tall, element, false, tall * 0.4)


## Everyone keeps looking at someone for a while.
func stare_at(id: int, seconds: float) -> void:
	witnessed = id
	_stare = seconds


## A new legend lights up the whole paddock for a moment.
func light_up(id: int, colour: Color) -> void:
	if view_of(id) == null:
		return
	if _glory == null:
		_glory = OmniLight3D.new()
		_glory.omni_attenuation = 0.6
		add_child(_glory)
	_glory.light_color = colour
	_glory.omni_range = 9.0 * _patch
	_glory.position = view_of(id).position + Vector3(0, 1.6 * _patch, 0)
	_glory_left = 1.0


static func _look_to(view: KaijuView, to: float) -> void:
	view.glance = angle_difference(view.rotation.y, to)
	view.intent = 1.0


## Someone is held over a place, or nobody any more.
func carry(id: int, over: String, how: int) -> void:
	carried = id
	carried_over = over
	stirred = how


## After its playmate and round it, or round and round on its own, but
## never out of the place it is in.
func _play(id: int, life: Dictionary) -> void:
	var angle: float = _rng.randf() * TAU
	var middle: Vector3 = life.home
	var with: KaijuView = view_of(_feeling(id).with)
	if with != null and with.plan != null and with.position.distance_to(life.home) < _patch * 1.6:
		middle = with.position + Vector3(0, 0, 0.3)
	life.goal = grounds.within(life.place, middle + Vector3(sin(angle), 0, cos(angle)) * _patch * _rng.randf_range(0.16, 0.3))
	life.wait = _rng.randf_range(0.4, 2.6)


func _aim(delta: float) -> void:
	var back := Vector3(sin(turn) * cos(tilt), sin(tilt), cos(turn) * cos(tilt))
	var target := Vector3.ZERO
	var distance: float
	var close: KaijuView = view_of(focus)
	if close != null and close.plan != null:
		var tall: float = maxf(close.top * close.plan.scale, 0.8)
		var span: float = _length(close)
		if coming != null and coming.plan != null:
			tall = maxf(tall, coming.top * coming.plan.scale)
			span = maxf(span, _length(coming))
		target = close.position + Vector3(0, tall * 0.42, 0)
		distance = maxf(span * 2.3, tall * 2.6) + 0.7
	else:
		var tall: float = 1.5
		for view in views:
			if view.plan != null:
				tall = maxf(tall, view.top * view.plan.scale)
		target = Vector3(0, tall * 0.3, Grounds.FRONT * 0.5 * _patch)
		distance = maxf(grounds.framing_width() * 2.0 / CLEAR_WIDTH, ((grounds.half.y * 2.0 + Grounds.FRONT * _patch) * sin(TILT) + tall * 0.5) / CLEAR_HEIGHT)
		if card_open:
			# Fit the same roster on every selection. Use assigned positions so
			# walking, breathing and changing pages never move the camera.
			var right := Vector3(cos(turn), 0, -sin(turn))
			var room := _card_framing(target, right, back, distance)
			target += right * room.x
			distance = room.y
	distance *= zoom
	var ease: float = 1.0 if _snap else minf(delta * 5.0, 1.0)
	if not views.is_empty() and views[0].plan != null:
		_snap = false
	_seen_target = _seen_target.lerp(target, ease)
	_seen_distance = lerpf(_seen_distance, distance, ease)
	_camera.position = _seen_target + back * _seen_distance
	_camera.position.y = maxf(_camera.position.y, 0.12)
	_camera.look_at(_seen_target)
	_camera.v_offset = -lift * _seen_distance
	daylight.haze(_seen_distance)
	# Up close, nobody may stand between the camera and its subject.
	for id: int in _living:
		var away: float = (_camera.position - _living[id].view.position).dot(back)
		_living[id].view.visible = close == null or id == focus or (away > _seen_distance * 1.25 and not _is_in_the_way(_living[id].view, close))
	if grounds.bed_rim != null:
		grounds.bed_rim.visible = close == null
	nest.visible = close == null or (close.position - nest.position).dot(back) > -_patch * 0.2


static func _length(view: KaijuView) -> float:
	return (view.plan.head_at.z - view.plan.spine[-1].at.z) * view.plan.scale


## At the overview field of view, the left edge has about half a camera
## distance of room and the dock leaves a fifth on the right. Only pan
## when a resident needs that space. Keep the original view for the starters.
func _card_framing(center: Vector3, right: Vector3, back: Vector3, distance: float) -> Vector2:
	var left_limit: float = 0.0
	var right_limit: float = 0.0
	for life: Dictionary in _living.values():
		var relative: Vector3 = life.home - center
		var across: float = relative.dot(right)
		var near: float = relative.dot(back)
		var margin: float = _patch * 0.5
		left_limit = maxf(left_limit, -across + margin + near * 0.5)
		right_limit = maxf(right_limit, across + margin + near * 0.2)
	var fit: float = maxf(distance, (left_limit + right_limit) / 0.7)
	return Vector2(maxf(0.0, right_limit - fit * 0.2), fit)


## Too big and too near the one looked at to see past.
static func _is_in_the_way(other: KaijuView, close: KaijuView) -> bool:
	if other.plan == null or close.plan == null:
		return false
	return other.position.distance_to(close.position) < (other.plan.scale + close.plan.scale) * 2.6


## The id of the kaiju under a point on the screen, or -1.
func pick(at: Vector2) -> int:
	var best: int = -1
	var nearest: float = INF
	for id: int in _living:
		var view: KaijuView = _living[id].view
		if view.plan == null or not view.visible:
			continue
		var middle: Vector3 = view.global_position + Vector3(0, view.plan.head_at.y * view.plan.scale * 0.5, 0)
		var away: float = _camera.unproject_position(middle).distance_to(at)
		# Within its own size on the screen, but never too small to hit.
		var reach: float = maxf(_camera.unproject_position(middle + Vector3(0, view.top * view.plan.scale * 0.6, 0)).distance_to(_camera.unproject_position(middle)), 60.0)
		if away < reach and away < nearest:
			nearest = away
			best = id
	return best


## In two-row facilities the back guests' feet are hidden by the front row.
func name_point(id: int) -> Vector2:
	if _living[id].behind:
		return head_point(id) - Vector2(0, 40)
	return label_point(id)


## Where a kaiju's feet are on the screen, for its label.
func label_point(id: int) -> Vector2:
	return _camera.unproject_position(_living[id].view.global_position + Vector3(0, 0, 0.9))


## The place under a point on the screen: a job, or "" outside the fence.
func place_at(at: Vector2) -> String:
	var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(_camera.project_ray_origin(at), _camera.project_ray_normal(at))
	return "" if hit == null else grounds.place_at(hit)


## What a drop there could mean (see grounds.target_at).
func target_at(at: Vector2) -> Dictionary:
	var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(_camera.project_ray_origin(at), _camera.project_ray_normal(at))
	return {"direct": "", "near": "", "grass": false} if hit == null else grounds.target_at(hit)


## Where a training ground's sign goes on the screen.
func sign_point(job: String) -> Vector2:
	return _camera.unproject_position(grounds.sign_at(job))


## Where its sign hangs: over the gate, and elsewhere where it is dropped.
func sign_place(job: String) -> Vector2:
	return _camera.unproject_position(grounds.over_gate()) - Vector2(0, 36) if job == Grounds.CITY else sign_point(job)


## Above one of the eggs on the screen, and where the nest's sign goes.
func egg_point(index: int) -> Vector2:
	return _camera.unproject_position(nest.over_egg(index))


func nest_point() -> Vector2:
	return _camera.unproject_position(nest.front())


## Above a kaiju's head on the screen, for what it gained.
func head_point(id: int) -> Vector2:
	var view: KaijuView = _living[id].view
	var tall: float = 1.0 if view.plan == null else view.top * view.plan.scale
	return _camera.unproject_position(view.global_position + Vector3(0, tall, 0))
