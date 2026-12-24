extends "res://addons/hatchery/testing/capture_runner.gd"
## Heads from close by, each from the side and from in front, at rest and
## roaring: teeth, gums, eyes and horns must sit on the skin in both.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_heads.gd [-GameArgs '--only=forms']
const LabStage = preload("res://scripts/presentation/kaiju/lab_stage.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const HEADS: Array[String] = ["saurian", "beak", "maw", "mandible", "hammer"]

var stage: LabStage
var _cameras: Array[Camera3D] = []
var _screen: Control


func tour() -> void:
	stage = LabStage.new()
	root.add_child(stage)
	_screen = Control.new()
	root.add_child(_screen)
	for i in range(HEADS.size() * 2):
		var port := SubViewport.new()
		port.size = Vector2i(384, 540)
		port.world_3d = root.world_3d
		port.msaa_3d = Viewport.MSAA_4X
		port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(port)
		var camera := Camera3D.new()
		camera.fov = 24.0
		port.add_child(camera)
		_cameras.append(camera)
		var picture := TextureRect.new()
		picture.texture = port.get_texture()
		picture.position = Vector2(384 * (i % HEADS.size()), 540 * (i / HEADS.size()))
		_screen.add_child(picture)
	var wanted: String = ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			wanted = argument.trim_prefix("--only=")
	if wanted in ["", "grown"]:
		await _show("heads_grown", HEADS.map(func(head: String) -> RefCounted: return _one(head, 1.0)))
	if wanted in ["", "young"]:
		await _show("heads_young", HEADS.map(func(head: String) -> RefCounted: return _one(head, 0.15)))
	if wanted in ["", "forms"]:
		await _show("heads_forms", ["ravager", "hydra", "behemoth", "bastion", "titan"].map(func(form: String) -> RefCounted: return _one("saurian", 1.0).imagined(form)))
	if wanted in ["", "side"]:
		await _show("heads_side", HEADS.map(func(head: String) -> RefCounted: return _one(head, 1.0).imagined("hydra")), true)


func _one(head: String, growth: float) -> RefCounted:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5 + HEADS.find(head)
	var it: RefCounted = Kaiju.make(Genome.wild(rng), growth)
	it.genome.slots.head[0] = head
	it.genome.slots.senses[0] = "none"
	return it


func _show(picture: String, crowd: Array, beside: bool = false) -> void:
	stage.present(crowd, crowd.size())
	# Well apart, so that none stands in front of another.
	for i in range(stage.views.size()):
		stage.views[i].position.x = (i - 2) * 11.0
	var waited: int = 0
	while stage.is_sculpting() and waited < 1500:
		await frames(1)
		waited += 1
	for i in range(stage.views.size()):
		stage.views[i]._look = 0.0
		_aim(i, "head2L" if beside else "head")
	await seconds(0.3)
	await shot(picture)
	for view in stage.views:
		view.roar()
	await seconds(0.9)
	for view in stage.views:
		view.freeze(9.0)
	await frames(2)
	await shot(picture + "_roar")


func _aim(i: int, bone: String) -> void:
	var view: Node3D = stage.views[i]
	var plan: RefCounted = view.plan
	var size: float = plan.head_size * plan.scale
	var middle: Vector3 = view.global_transform * ((plan.bones[plan.bone(bone)].at + Vector3(0, -0.02, 0.22) * plan.head_size) * plan.scale)
	for from in range(2):
		var way: Vector3 = view.global_basis * (Vector3(1, 0.1, 0.45) if from == 0 else Vector3(0.22, 0.05, 1)).normalized()
		var camera: Camera3D = _cameras[i + from * HEADS.size()]
		camera.far = 14.0 * maxf(size, 1.0)
		camera.position = middle + way * size * 3.6
		camera.look_at(middle)
