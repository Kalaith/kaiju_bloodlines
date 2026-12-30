extends Node
## Pictures of kaiju for the screens: a face or a whole body on a clear ground.
## Each body has to be sculpted, so they are made one at a time, the latest asked
## for first, and kept as pictures. Whoever asks hands over the TextureRect to fill.
const KaijuView = preload("res://scripts/presentation/kaiju/kaiju_view.gd")
const SIZE: int = 256
## How many pictures are kept.
const KEPT: int = 240

static var _pictures: Dictionary = {}

var _stage: SubViewport
var _camera: Camera3D
var _view: KaijuView
## {key, kaiju, face, onto (TextureRects)}, the latest last.
var _asked: Array[Dictionary] = []
var _now: Dictionary = {}
var _frames: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_stage = SubViewport.new()
	_stage.size = Vector2i(SIZE, SIZE)
	_stage.own_world_3d = true
	_stage.transparent_bg = true
	_stage.msaa_3d = Viewport.MSAA_4X
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_stage)
	_camera = Camera3D.new()
	_camera.fov = 26.0
	_camera.environment = Environment.new()
	_camera.environment.background_mode = Environment.BG_CLEAR_COLOR
	_camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_camera.environment.ambient_light_color = Color(0.72, 0.74, 0.9)
	_camera.environment.ambient_light_energy = 0.95
	_stage.add_child(_camera)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.9, 0)
	sun.light_energy = 1.5
	_stage.add_child(sun)
	# Dark hides and horns stand out from dark panels by their edges.
	var rim := DirectionalLight3D.new()
	rim.rotation = Vector3(-0.35, 3.75, 0)
	rim.light_color = Color(0.72, 0.85, 1.0)
	rim.light_energy = 2.2
	_stage.add_child(rim)


## Fills `onto` with a picture of a kaiju, now or once it is made.
func ask(kaiju: RefCounted, onto: TextureRect, face: bool = true) -> void:
	var key: String = KaijuView.key_of(kaiju, KaijuView.QUICK) + str(face)
	if _pictures.has(key):
		onto.texture = _pictures[key]
		return
	for one: Dictionary in _asked + ([_now] if not _now.is_empty() else []):
		if one.key == key:
			one.onto.append(onto)
			return
	_asked.append({"key": key, "kaiju": kaiju, "face": face, "onto": [onto]})


func is_busy() -> bool:
	return not _asked.is_empty() or not _now.is_empty()


func _process(_delta: float) -> void:
	if _now.is_empty():
		_next()
		return
	if _view.plan == null:
		return
	_frames += 1
	if _frames == 1:
		_aim()
		_stage.render_target_update_mode = SubViewport.UPDATE_ONCE
	elif _frames == 3:
		_take()


## The next one still wanted by somebody on the screen.
func _next() -> void:
	while not _asked.is_empty() and _now.is_empty():
		var one: Dictionary = _asked.pop_back()
		if one.onto.any(is_instance_valid):
			_now = one
	if _now.is_empty():
		return
	_frames = 0
	_view = KaijuView.new()
	_view.keeps = false
	_stage.add_child(_view)
	_view.show_kaiju(_now.kaiju, KaijuView.QUICK)


func _aim() -> void:
	var plan: RefCounted = _view.plan
	var from := Vector3(0.62, 0.12, 1.0).normalized()
	_camera.position = from
	_camera.look_at(Vector3.ZERO)
	var seen: Basis = _camera.basis.inverse()
	var half: float = tan(deg_to_rad(_camera.fov * 0.5))
	if _now.face:
		# Its eyes a little above the middle, room for the snout and the foot of its horns.
		var h: float = plan.head_size * plan.scale
		var middle: Vector3 = plan.head_at * plan.scale + Vector3(0, 0.1, 0.2) * h
		_camera.position = middle + from * 0.7 * h / half
		return
	var points: PackedVector3Array = _points(seen)
	var eye := Vector3(0, 0, 0)
	for at in points:
		eye.z = maxf(eye.z, at.length() * 2.0 / half)
	# Nearer and more to the middle until it fills the picture.
	for i in range(5):
		var low := Vector2.INF
		var high := -Vector2.INF
		for at in points:
			var on := Vector2(at.x - eye.x, at.y - eye.y) / maxf(eye.z - at.z, 0.01)
			low = low.min(on)
			high = high.max(on)
		var middle: Vector2 = (low + high) * 0.5 * eye.z
		eye.x += middle.x
		eye.y += middle.y
		eye.z *= maxf(high.x - low.x, high.y - low.y) * 0.5 * 1.08 / half
	_camera.position = _camera.basis * eye


## Some points all over the body, as they lie before the camera.
func _points(seen: Basis) -> PackedVector3Array:
	var out: PackedVector3Array = []
	for node: Node in _view._skeleton.get_children():
		if node is MeshInstance3D:
			var points: PackedVector3Array = node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for i in range(0, points.size(), maxi(points.size() / 700, 1)):
				out.append(seen * (points[i] * _view.plan.scale))
	return out


func _take() -> void:
	var image: Image = _stage.get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	if image != null:
		image.generate_mipmaps()
		_pictures[_now.key] = ImageTexture.create_from_image(image)
		if _pictures.size() > KEPT:
			_pictures.erase(_pictures.keys()[0])
		for onto: Variant in _now.onto:
			if is_instance_valid(onto):
				onto.texture = _pictures[_now.key]
	_view.queue_free()
	_view = null
	_now = {}


## A live portrait has its own camera but shares the ordinary portrait lighting.
func exhibit(kaiju: RefCounted, onto: TextureRect) -> void:
	set_process(false)
	_stage.size = Vector2i(onto.size)
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	onto.texture = _stage.get_texture()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_view = KaijuView.new()
	_stage.add_child(_view)
	_view.show_kaiju(kaiju, KaijuView.FINE)


## All exhibits in a row use one world scale and a common floor.
static func arrange(row: Array, angle: float) -> void:
	var width: float = 0.0
	var height: float = 0.0
	for portrait: Node in row:
		if portrait._view.plan == null:
			return
		var bounds: AABB = portrait._view.room()
		width = maxf(width, Vector2(bounds.size.x, bounds.size.z).length())
		height = maxf(height, bounds.end.y)
	for portrait: Node in row:
		var bounds: AABB = portrait._view.room()
		var camera: Camera3D = portrait._camera
		var aspect: float = float(portrait._stage.size.y) / portrait._stage.size.x
		camera.size = maxf(width * aspect, height + width * 0.1) * 1.12
		var centre := Vector3(0, height * 0.5, bounds.get_center().z)
		camera.position = centre + Vector3(sin(angle), 0.1, cos(angle)) * (width + height)
		camera.look_at(centre)
