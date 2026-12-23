extends "res://scripts/presentation/kaiju/lab_stage.gd"
## The paddock: every kaiju at once, wandering its own patch and acting out
## its job. The camera takes in everyone, or goes close to one of them.
const CLEARING: float = 19.0
const WALKING_JOBS: Array[String] = ["reflex", "endurance", "search"]
## The widest and tallest share of the camera's distance that panels leave clear.
const CLEAR_WIDTH: float = 0.56
const CLEAR_HEIGHT: float = 0.47

## The kaiju the camera is close to, or -1 for the whole paddock.
var focus: int = -1
var selected: int = -1
## id -> {view, body, fine, home, goal, wait, job}
var _living: Dictionary = {}
var _patch: float = 4.0
var _wide: float = 4.0
var _deep: float = 0.0
var _fence: Node3D
var _fenced: float = 0.0
var _ring: MeshInstance3D
var _seen_target: Vector3 = Vector3.ZERO
var _seen_distance: float = 10.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	super()
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.93
	torus.outer_radius = 1.0
	torus.material = _plain(Color("ffd166"), true)
	_ring.mesh = torus
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	overview()


func _clearing() -> float:
	return CLEARING


static func _plain(colour: Color, lit: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 1.0
	if lit:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


## Shows exactly these kaiju. A body is sculpted again only when it changed.
func show_all(kaiju: Array) -> void:
	var gone: Array = _living.keys()
	for one: RefCounted in kaiju:
		gone.erase(one.id)
	for id: int in gone:
		views.erase(_living[id].view)
		_living[id].view.queue_free()
		_living.erase(id)
	_lay_out(kaiju)
	for one: RefCounted in kaiju:
		var life: Dictionary = _living[one.id]
		life.job = "rest" if one.too_tired_for(one.job) else one.job
		var body: String = str([one.growth, one.raised, one.forms, one.fed])
		var fine: bool = one.id == focus or kaiju.size() <= 2
		if life.body != body or (fine and not life.fine):
			life.body = body
			life.fine = fine
			life.view.show_kaiju(one, KaijuView.FINE if fine else KaijuView.QUICK)


## Staggered rows, evolved bodies getting wider patches.
func _lay_out(kaiju: Array) -> void:
	var columns: int = clampi(ceili(sqrt(kaiju.size() * 1.2)), 1, 5)
	var rows: int = ceili(float(kaiju.size()) / columns)
	_patch = 4.1 * _room(kaiju)
	_wide = columns * _patch
	_deep = (rows - 1) * _patch * 1.15
	for i in range(kaiju.size()):
		var row: int = i / columns
		var in_row: int = mini(columns, kaiju.size() - row * columns)
		var home := Vector3((i % columns - (in_row - 1) * 0.5) * _patch, 0, _deep * 0.5 - row * _patch * 1.15)
		var id: int = kaiju[i].id
		if not _living.has(id):
			var view := KaijuView.new()
			add_child(view)
			view.position = home
			view.rotation.y = 0.5
			views.append(view)
			_living[id] = {"view": view, "body": "", "fine": false, "home": home, "goal": home, "wait": _rng.randf_range(0.5, 3.0), "job": "rest"}
		elif _living[id].home != home:
			_living[id].home = home
			_living[id].goal = home
	_build_fence(maxf(Vector2(_wide, _deep + _patch).length() * 0.5 + 0.8, 5.0))


func _build_fence(radius: float) -> void:
	if is_equal_approx(radius, _fenced):
		return
	_fenced = radius
	if _fence != null:
		_fence.queue_free()
	_fence = Node3D.new()
	add_child(_fence)
	var grass := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.02
	disc.radial_segments = 64
	disc.material = _plain(Color("4c6b45"))
	grass.mesh = disc
	_fence.add_child(grass)
	var posts: int = maxi(roundi(radius * 3.0), 12)
	var post := BoxMesh.new()
	post.size = Vector3(0.14, 0.8, 0.14)
	post.material = _plain(Color("8d8798"))
	var rail := BoxMesh.new()
	rail.size = Vector3(TAU * radius / posts, 0.05, 0.05)
	rail.material = _plain(Color("c9a45c"))
	var post_places: Array[Transform3D] = []
	var rail_places: Array[Transform3D] = []
	for i in range(posts):
		var angle: float = TAU * i / posts
		post_places.append(Transform3D(Basis(Vector3.UP, angle), Vector3(sin(angle), 0, cos(angle)) * radius + Vector3(0, 0.4, 0)))
		angle += PI / posts
		for high: float in [0.35, 0.65]:
			rail_places.append(Transform3D(Basis(Vector3.UP, angle), Vector3(sin(angle), 0, cos(angle)) * radius * cos(PI / posts) + Vector3(0, high, 0)))
	_fence.add_child(_many(post, post_places))
	_fence.add_child(_many(rail, rail_places))


static func _many(mesh: Mesh, places: Array[Transform3D]) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for i in range(places.size()):
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	return node


func view_of(id: int) -> KaijuView:
	return _living[id].view if _living.has(id) else null


func overview() -> void:
	focus = -1
	turn = 0.0
	tilt = 0.5
	zoom = 1.0


func go_close(id: int) -> void:
	focus = id
	turn = 0.62
	tilt = 0.16
	zoom = 1.0


func _process(delta: float) -> void:
	for id: int in _living:
		_live(id, _living[id], delta)
	_aim(delta)
	var chosen: KaijuView = view_of(selected)
	_ring.visible = chosen != null and focus == -1 and chosen.plan != null
	if _ring.visible:
		_ring.position = chosen.position + Vector3(0, 0.03, 0)
		var size: float = 0.7 + 1.0 * chosen.plan.scale
		_ring.scale = Vector3(size, 0.4, size)


func _live(id: int, life: Dictionary, delta: float) -> void:
	var view: KaijuView = life.view
	if view.plan == null:
		return
	var facing: float = 0.0 if id == focus else 0.5
	view.walking = false
	life.wait -= delta
	if id == focus:
		# It stands still to be looked at, stepping on the spot if it trains so.
		life.goal = view.position
		view.walking = life.job in WALKING_JOBS
	elif life.goal.distance_to(view.position) > 0.08:
		var way: Vector3 = life.goal - view.position
		facing = atan2(way.x, way.z)
		view.position += way.normalized() * minf(delta * (0.35 + 0.55 * view.plan.scale), way.length())
		view.walking = true
	elif life.wait <= 0.0:
		life.wait = _rng.randf_range(2.5, 6.0)
		if life.job in WALKING_JOBS:
			var angle: float = _rng.randf() * TAU
			life.goal = life.home + Vector3(sin(angle), 0, cos(angle)) * _patch * _rng.randf_range(0.1, 0.24)
			life.wait = _rng.randf_range(0.5, 2.0)
	if life.wait <= 0.0 or (life.wait > 2.4 and life.wait - delta <= 2.4):
		if life.job == "power":
			view.attack()
		elif life.job == "guard":
			view.roar()
	view.rotation.y = lerp_angle(view.rotation.y, facing, minf(delta * 3.0, 1.0))


func _aim(delta: float) -> void:
	var target := Vector3.ZERO
	var distance: float
	var close: KaijuView = view_of(focus)
	if close != null and close.plan != null:
		var plan: RefCounted = close.plan
		var tall: float = maxf(close.top * plan.scale, 0.8)
		var span: float = (plan.head_at.z - plan.spine[-1].at.z) * plan.scale
		target = close.position + Vector3(0, tall * 0.42, 0)
		distance = maxf(span * 1.65, tall * 2.35) + 0.6
	else:
		var tall: float = 1.5
		for view in views:
			if view.plan != null:
				tall = maxf(tall, view.top * view.plan.scale)
		target.y = tall * 0.3
		distance = maxf(_wide / CLEAR_WIDTH, (_deep * sin(0.5) + tall) / CLEAR_HEIGHT) + _deep * 0.3
	distance *= zoom
	var ease: float = 1.0 if _snap else minf(delta * 5.0, 1.0)
	if not views.is_empty() and views[0].plan != null:
		_snap = false
	_seen_target = _seen_target.lerp(target, ease)
	_seen_distance = lerpf(_seen_distance, distance, ease)
	var back := Vector3(sin(turn) * cos(tilt), sin(tilt), cos(turn) * cos(tilt))
	_camera.position = _seen_target + back * _seen_distance
	_camera.position.y = maxf(_camera.position.y, 0.12)
	_camera.look_at(_seen_target)
	_camera.v_offset = -lift * _seen_distance
	# Up close, nobody may stand between the camera and its subject.
	for id: int in _living:
		var away: float = (_camera.position - _living[id].view.position).dot(back)
		_living[id].view.visible = close == null or id == focus or away > _seen_distance * 1.25


## The id of the kaiju under a point on the screen, or -1.
func pick(at: Vector2) -> int:
	var best: int = -1
	var nearest: float = 130.0
	for id: int in _living:
		var view: KaijuView = _living[id].view
		if view.plan == null or not view.visible:
			continue
		var middle: Vector3 = view.global_position + Vector3(0, view.plan.head_at.y * view.plan.scale * 0.5, 0)
		var away: float = _camera.unproject_position(middle).distance_to(at)
		if away < nearest:
			nearest = away
			best = id
	return best


## Where a kaiju's feet are on the screen, for its label.
func label_point(id: int) -> Vector2:
	return _camera.unproject_position(_living[id].view.global_position + Vector3(0, 0, 0.9))
