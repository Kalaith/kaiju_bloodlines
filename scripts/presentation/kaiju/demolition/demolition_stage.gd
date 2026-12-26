extends "res://scripts/presentation/kaiju/lab_stage.gd"
## A finished demolition job, acted out: the crew walks up to its target, lands
## three blows between them and roars over the wreckage. The bodies are those
## that went to work, not what the night made of them.
const Sound = preload("res://scripts/presentation/sound.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const ElementFx = preload("res://scripts/presentation/kaiju/element_fx.gd")
const Wreck = preload("res://scripts/presentation/kaiju/demolition/wreck.gd")
const TARGETS: Dictionary = {
	"towers": preload("res://scripts/presentation/kaiju/demolition/west_tower.gd"),
	"foundry": preload("res://scripts/presentation/kaiju/demolition/blast_furnace.gd"),
	"barracks": preload("res://scripts/presentation/kaiju/demolition/mess_hall.gd"),
	"old_walls": preload("res://scripts/presentation/kaiju/demolition/city_wall.gd"),
	"rail_yard": preload("res://scripts/presentation/kaiju/demolition/old_tracks.gd"),
	"night_market": preload("res://scripts/presentation/kaiju/demolition/old_stalls.gd"),
	"harbour": preload("res://scripts/presentation/kaiju/demolition/old_pier.gd"),
	"reservoir": preload("res://scripts/presentation/kaiju/demolition/spillway.gd"),
}
## Seconds in: when each blow lands, when they roar, and when it is over.
const BLOWS: Array[float] = [2.1, 4.4, 6.7]
const ROAR: float = 9.0
const OVER: float = 11.6
## How long before it lands a blow starts.
const SWING: float = 0.4
## Half of the view that stays clear of the bars and words, by distance.
const WIDE_CLEAR: float = 0.5
const HIGH_CLEAR: float = 0.225

signal over

var target: Wreck
## {view, at, goal, push, way}
var actors: Array[Dictionary] = []
var time: float = 0.0
var _swung: int = 0
## Who stands at each place of a target nobody walks around: the biggest on the
## left, clear of the landmark, and the smallest in front, where it hides least.
var _seats: Array[int] = []
var _struck: int = 0
var _roared: bool = false
var _done: bool = false
var _shake: float = 0.0
var _middle: Vector3
var _far: float = 0.0
var _clouds: Array[CPUParticles3D] = []


func _init(district: String, crew: Array) -> void:
	target = TARGETS[district].new()
	target.rng.seed = hash(district)
	target.unit = _size_for(crew)
	target.scale = Vector3.ONE * target.unit
	target.build()
	super()
	add_child(target)
	city.build(district)
	city.add_landmark(district, target.landmark_at * target.unit, target.landmark_size * target.unit)
	daylight.show_mood(target.mood)
	for one: RefCounted in crew:
		var view := KaijuView.new()
		add_child(view)
		views.append(view)
		view.visible = false
		view.show_kaiju(one, KaijuView.FINE if crew.size() < 3 else 0.05)
		actors.append({"view": view, "at": Vector3.INF, "goal": Vector3.ZERO, "way": Vector3.BACK, "push": Vector3.ZERO})
	for i in range(4):
		_clouds.append(_cloud(110 if i == 3 else 60))


## Bigger crews are sent to bigger targets, up to a point.
static func _size_for(crew: Array) -> float:
	var most: float = 0.0
	for one: RefCounted in crew:
		most = maxf(most, _room([one]) * lerpf(0.6, 1.0, one.growth))
	return clampf(most, 0.75, 2.4)


func _is_free(at: Vector3) -> bool:
	var clear: Vector2 = Vector2(target.clearing.x, target.clearing.y if at.z < 0.0 else maxf(target.clearing.y, 18.5)) * target.unit
	var share := Vector2(absf(at.x) / clear.x, absf(at.z) / clear.y)
	return maxf(share.x, share.y) < 1.0 if target.square else share.length() < 1.0


## Whose blow this is: they take turns.
func _striker(blow: int) -> int:
	return _seats[blow % actors.size()]


func _place(who: int, blow: int) -> void:
	var actor: Dictionary = actors[who]
	var place: Dictionary = target.places[_seats.find(who) if target.stays else blow]
	var plan: RefCounted = actor.view.plan
	var reach: float = maxf((plan.head_at.z + plan.head_size * 0.8), plan.m.chest * 1.1 + 0.3) * plan.scale
	actor.way = place.way.normalized()
	actor.goal = place.at * target.unit - actor.way * reach


func _process(delta: float) -> void:
	if not actors.all(func(actor: Dictionary) -> bool: return actor.view.plan != null):
		return
	if _far == 0.0:
		_begin()
	time += delta
	if _swung < BLOWS.size() and time >= BLOWS[_swung] - SWING:
		actors[_striker(_swung)].view.attack()
		Sound.play("swing")
		var actor: Dictionary = actors[_striker(_swung)]
		var lean := func(far: float) -> void: actor.push = actor.way * far
		var step := create_tween()
		step.tween_method(lean, 0.0, 0.5 * target.unit, 0.16).set_delay(0.26)
		step.tween_method(lean, 0.5 * target.unit, 0.0, 0.6).set_delay(0.25)
		_swung += 1
	if _struck < BLOWS.size() and time >= BLOWS[_struck]:
		_land(_struck)
		_struck += 1
	if not _roared and time >= ROAR:
		_roared = true
		for actor in actors:
			actor.view.roar()
	for i in range(actors.size()):
		_live(i, delta)
	_frame(delta)
	if not _done and time >= OVER:
		_done = true
		over.emit()


func _begin() -> void:
	_seats.assign(range(actors.size()))
	_seats.sort_custom(func(a: int, b: int) -> bool: return actors[a].view.top * actors[a].view.plan.scale > actors[b].view.top * actors[b].view.plan.scale)
	for i in range(actors.size()):
		_place(_seats[i], i)
		var actor: Dictionary = actors[_seats[i]]
		actor.at = actor.goal - actor.way * 1.7 * target.unit
		actor.view.position = actor.at
		actor.view.rotation.y = atan2(actor.way.x, actor.way.z)
		actor.view.visible = true
	_fit()


func _land(blow: int) -> void:
	var actor: Dictionary = actors[_striker(blow)]
	var scale_of: float = actor.view.plan.scale
	target.hit(blow)
	Sound.play("hit_hard", 0.0, Sound.pitch_of(scale_of))
	Sound.play("fall", -4.0 if blow < 2 else 0.0, Sound.pitch_of(scale_of * 1.3))
	actor.view.freeze(0.08)
	_shake = 0.75 if blow < 2 else 1.0
	var at: Vector3 = actor.goal + actor.way * (actor.view.plan.head_at.z + 0.3) * scale_of + Vector3(0, actor.view.plan.head_at.y * scale_of * 0.55, 0)
	for element: String in Genes.makeup(actor.view.plan.element):
		ElementFx.burst(self, at, element, true, 0.8 + 0.3 * scale_of)
	_clouds[blow].position = Vector3(at.x, target.ground + 0.25 * target.unit, at.z)
	_clouds[blow].restart()
	if blow == 2:
		_clouds[3].position = Vector3(target.room.get_center().x * 0.5, target.ground + 0.3, 0.2) * target.unit
		_clouds[3].restart()


## Dust that hangs over the work for a while, and has gone by the end.
func _cloud(count: int) -> CPUParticles3D:
	var some: CPUParticles3D = Tracks.dust(count)
	some.lifetime = 2.6 if count > 80 else 1.9
	some.explosiveness = 0.75
	some.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	some.emission_box_extents = Vector3(1.9, 0.3, 0.8) if count > 80 else Vector3(0.7, 0.4, 0.5)
	some.initial_velocity_max = 1.9
	some.scale_amount_min = 1.0
	some.scale_amount_max = 2.0
	some.scale = Vector3.ONE * target.unit
	var ramp := Gradient.new()
	ramp.offsets = [0.0, 0.35, 1.0]
	ramp.colors = [Color(target.dust, 0.42), Color(target.dust.darkened(0.1), 0.26), Color(target.dust.darkened(0.2), 0.0)]
	some.color_ramp = ramp
	add_child(some)
	return some


func _live(who: int, delta: float) -> void:
	var actor: Dictionary = actors[who]
	var view: KaijuView = actor.view
	if not target.stays and _struck > _seats.find(who) and _struck < BLOWS.size() and _striker(_struck) == who and time > BLOWS[_struck - 1] + 0.7:
		_place(who, _struck)
	var way: Vector3 = actor.goal - actor.at
	view.walking = way.length() > 0.06
	# On its spot in time for its blow, however far that is.
	var left: float = maxf(BLOWS[mini(_struck, 2)] - SWING - 0.15 - time, 0.1)
	actor.at += way.normalized() * minf(maxf(way.length() / left, 1.0) * delta, way.length())
	view.position = actor.at + actor.push
	var facing: Vector3 = way if view.walking and way.length() > 0.5 else actor.way
	if _roared:
		# Over what is left of it, half towards whoever is watching.
		facing = Vector3(actor.way.x, 0, actor.way.z + 0.9)
	view.rotation.y = lerp_angle(view.rotation.y, atan2(facing.x, facing.z), minf(delta * 5.0, 1.0))
	if view.walking:
		tracks.follow(view)


## Works out once where the camera stands to see the target and everyone at it.
func _fit() -> void:
	tilt = target.tilt
	turn = target.turn
	var points: Array[Vector3] = []
	for i in range(8):
		points.append(target.room.get_endpoint(i) * target.unit)
	for i in range(BLOWS.size()):
		var who: int = _striker(i)
		_place(who, i)
		var actor: Dictionary = actors[who]
		# Wings go up and out when it roars.
		var winged: bool = actor.view.plan.bone_index.has("wingL")
		var tall: float = actor.view.top * actor.view.plan.scale * (1.18 if winged else 1.0)
		var side: Vector3 = actor.way.cross(Vector3.UP) * (1.9 if winged else 0.7) * actor.view.plan.scale
		var tail: Vector3 = actor.goal - actor.way * 0.8 * actor.view.plan.scale
		points.append_array([actor.goal + side + Vector3(0, tall, 0), actor.goal - side + Vector3(0, tall, 0), tail])
	for i in range(actors.size()):
		_place(_seats[i], i)
	var back := Vector3(sin(turn) * cos(tilt), sin(tilt), cos(turn) * cos(tilt))
	var right := Vector3(cos(turn), 0, -sin(turn))
	var up: Vector3 = back.cross(right)
	_middle = target.room.get_center() * target.unit
	for round_of in range(6):
		var low := Vector2(INF, INF)
		var high := Vector2(-INF, -INF)
		_far = 1.0
		for point in points:
			var off: Vector3 = point - _middle
			_far = maxf(_far, off.dot(back) + maxf(absf(off.dot(right)) / WIDE_CLEAR, absf(off.dot(up)) / HIGH_CLEAR))
		for point in points:
			var off: Vector3 = point - _middle
			var seen: Vector2 = Vector2(off.dot(right), off.dot(up)) / (_far - off.dot(back))
			low = low.min(seen)
			high = high.max(seen)
		var centre: Vector2 = (low + high) * 0.5 * _far
		_middle += right * centre.x + up * centre.y


func _frame(delta: float) -> void:
	# Drawing slowly nearer all the while.
	var near: float = lerpf(1.08, 0.97, smoothstep(0.0, OVER, time)) * zoom
	var round_by: float = turn + 0.1 * (smoothstep(0.0, OVER, time) - 0.5)
	var back := Vector3(sin(round_by) * cos(tilt), sin(tilt), cos(round_by) * cos(tilt))
	_camera.position = _middle + back * _far * near
	_camera.look_at(_middle)
	_shake = maxf(_shake - delta * 1.5, 0.0)
	var jolt: float = _shake * _shake * _far * 0.009
	_camera.position += Vector3(sin(time * 61.0), cos(time * 73.0), 0) * jolt
	daylight.haze(_far * near)
