extends Node3D
## The city square the kaiju stand on, its light, and a camera that frames
## whoever is on it and turns when dragged.
const KaijuView = preload("res://scripts/presentation/kaiju/kaiju_view.gd")
const BUILDING = preload("res://shaders/building.gdshader")
const GROUND = preload("res://shaders/ground.gdshader")

var views: Array[KaijuView] = []
var turn: float = 0.62
var tilt: float = 0.16
var zoom: float = 1.0
## Share of the screen width the subject is moved right of centre.
var shift: float = 0.0
## Raises the picture, as a share of the camera's distance, to clear a tall bar.
var lift: float = 0.0
var _camera: Camera3D
var _city: MultiMeshInstance3D
var _span: float = 3.0
var _height: float = 3.0
var _seen_span: float = 4.0
var _seen_height: float = 3.0
var _snap: bool = true
var _row: bool = false
var _gap: float = 3.5


func _init() -> void:
	_camera = Camera3D.new()
	_camera.fov = 34.0
	add_child(_camera)
	_light()
	_build_square()


func _light() -> void:
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("1c2044")
	sky.sky_horizon_color = Color("b0604f")
	sky.ground_horizon_color = Color("8a5150")
	sky.ground_bottom_color = Color("6b4450")
	sky.sky_curve = 0.12
	sky.sun_angle_max = 0.0
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("7f86ad")
	environment.ambient_light_energy = 0.42
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.5
	environment.fog_enabled = true
	environment.fog_light_color = Color("7a4a55")
	environment.fog_density = 0.007
	environment.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var key := DirectionalLight3D.new()
	key.light_color = Color("ffe2bd")
	key.light_energy = 1.45
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 80.0
	key.rotation = Vector3(-0.8, 0.75, 0.0)
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color("6f9bff")
	rim.light_energy = 0.85
	rim.rotation = Vector3(-0.35, 3.7, 0.0)
	add_child(rim)


## How far from the middle the city starts.
func _clearing() -> float:
	return 5.5


func _build_square() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(160, 160)
	var paving := ShaderMaterial.new()
	paving.shader = GROUND
	plane.material = paving
	ground.mesh = plane
	add_child(ground)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var places: Array[Transform3D] = []
	for x in range(-11, 12):
		for z in range(-11, 12):
			var block := Vector3(x * 3.0, 0, z * 3.0)
			if block.length() < _clearing():
				continue
			for i in range(4):
				if rng.randf() < 0.12:
					continue
				var tall: float = rng.randf_range(0.35, 1.0) + maxf(block.length() - 12.0, 0.0) * rng.randf_range(0.0, 0.09)
				var wide := Vector3(rng.randf_range(0.6, 0.95), tall, rng.randf_range(0.6, 0.95))
				var at: Vector3 = block + Vector3((i % 2 - 0.5) * 1.15, tall * 0.5, (i / 2 - 0.5) * 1.15)
				places.append(Transform3D(Basis.from_scale(wide), at))
	var box := BoxMesh.new()
	var walls := ShaderMaterial.new()
	walls.shader = BUILDING
	box.material = walls
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = box
	many.instance_count = places.size()
	for i in range(places.size()):
		many.set_instance_transform(i, places[i])
		many.set_instance_custom_data(i, Color(rng.randf(), 0, 0, 0))
	_city = MultiMeshInstance3D.new()
	_city.multimesh = many
	add_child(_city)


## Puts these kaiju on the square: one in the middle, or several in rows of
## `per_row`, all facing the camera's side.
func present(kaiju: Array, per_row: int = 1, cell: float = KaijuView.FINE) -> void:
	for view in views:
		view.queue_free()
	views.clear()
	var alone: bool = kaiju.size() == 1
	_row = not alone
	_city.visible = alone
	# Evolved bodies are bigger and need more room.
	var gap: float = 3.5 * _room(kaiju) * (1.12 if kaiju.size() > 4 and _room(kaiju) > 1.0 else 1.0)
	_gap = gap
	for i in range(kaiju.size()):
		var view := KaijuView.new()
		add_child(view)
		var in_row: int = mini(per_row, kaiju.size())
		var column: int = i % per_row
		var line: int = i / per_row
		view.position = Vector3((column - (in_row - 1) * 0.5) * gap, 0, -line * gap * 1.72)
		if not alone:
			view.rotation.y = 0.6
			# A newborn stands in front of its parents, not between them.
			if kaiju[i].growth < 0.5:
				view.position.z += 1.6
		view.show_kaiju(kaiju[i], cell)
		views.append(view)
	turn = 0.62 if alone else 0.0
	tilt = 0.16 if alone else (0.2 if kaiju.size() <= per_row else 0.55)
	zoom = 1.0
	_snap = true


static func _room(kaiju: Array) -> float:
	var most: float = 1.0
	for one: RefCounted in kaiju:
		if one.form() != "":
			most = maxf(most, float(one.Genes.form(one.form()).size) * 1.02 * one.Realm.size(one.realm))
	return most


func _process(delta: float) -> void:
	_measure()
	var ease: float = 1.0 if _snap else minf(delta * 4.0, 1.0)
	_seen_span = lerpf(_seen_span, _span, ease)
	_seen_height = lerpf(_seen_height, _height, ease)
	var distance: float = maxf(_seen_span * 1.35, _seen_height * 2.35) * zoom + 0.6
	if not _row:
		distance += _seen_span * 0.3
	var target := Vector3(0, _seen_height * 0.42, 0)
	if _row and views.size() > 4:
		target.z = -_gap * 0.62
		target.y = _seen_height * 0.2
	_camera.position = target + Vector3(sin(turn) * cos(tilt), sin(tilt), cos(turn) * cos(tilt)) * distance
	_camera.position.y = maxf(_camera.position.y, 0.12)
	_camera.look_at(target)
	_camera.h_offset = -shift * distance
	_camera.v_offset = -lift * distance


func _measure() -> void:
	var tall: float = 0.0
	var ready: bool = false
	var longest: float = 0.0
	for view in views:
		if view.plan == null:
			continue
		ready = true
		var plan: RefCounted = view.plan
		tall = maxf(tall, view.top * plan.scale)
		longest = maxf(longest, (plan.head_at.z - plan.spine[-1].at.z) * plan.scale)
	if not ready:
		return
	if _row:
		_span = mini(views.size(), 4) * _gap * (1.16 if views.size() > 4 else 0.92)
	else:
		_span = longest
	_height = maxf(tall, 0.8)
	if _snap and _row == (views.size() > 1):
		_seen_span = _span
		_seen_height = _height
		_snap = false


func drag(by: Vector2) -> void:
	turn = wrapf(turn - by.x * 0.007, -PI, PI)
	tilt = clampf(tilt + by.y * 0.005, 0.0, 1.2)


func scroll(steps: float) -> void:
	zoom = clampf(zoom * pow(0.9, steps), 0.45, 2.2)


func is_sculpting() -> bool:
	return views.any(func(view: KaijuView) -> bool: return view.is_sculpting())


## Which kaiju is under a point on the screen, or -1.
func pick(at: Vector2) -> int:
	var best: int = -1
	var nearest: float = INF
	for i in range(views.size()):
		if views[i].plan == null:
			continue
		var middle: Vector3 = views[i].global_position + Vector3(0, views[i].plan.head_at.y * views[i].plan.scale * 0.5, 0)
		var away: float = _camera.unproject_position(middle).distance_to(at)
		if away < nearest:
			nearest = away
			best = i
	return best if nearest < 260.0 else -1


## Where a kaiju's feet are on the screen, for its label.
func label_point(index: int) -> Vector2:
	return _camera.unproject_position(views[index].global_position + Vector3(0, -0.1, 0.9))
