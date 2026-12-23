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
	_camera.environment.ambient_light_energy = 0.75
	_stage.add_child(_camera)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.9, 0)
	sun.light_energy = 1.5
	_stage.add_child(sun)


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
	var middle: Vector3
	var wide: float
	var from := Vector3(0.62, 0.12, 1.0).normalized()
	if _now.face:
		middle = (_view.plan.head_at + Vector3(0, 0.05, 0.05) * _view.plan.head_size) * _view.plan.scale
		wide = 1.75 * _view.plan.head_size * _view.plan.scale
	else:
		var room: AABB = _view.room()
		middle = room.get_center()
		wide = maxf(room.size.y, (room.size.x + room.size.z) * 0.66) * 1.24
	_camera.position = middle + from * wide / (2.0 * tan(deg_to_rad(_camera.fov * 0.5)))
	_camera.look_at(middle)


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
