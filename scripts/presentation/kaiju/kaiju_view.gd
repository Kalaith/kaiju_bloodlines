extends Node3D
## One living kaiju on the stage. `show_kaiju` sculpts its body on a worker
## thread and swaps it in when ready, so dragging a slider never freezes the
## screen; asking again while one is being sculpted keeps only the newest.
signal sculpted

const BodyPlan = preload("res://scripts/presentation/kaiju/body_plan.gd")
const SkinMesher = preload("res://scripts/presentation/kaiju/skin_mesher.gd")
const HardParts = preload("res://scripts/presentation/kaiju/hard_parts.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const SKIN = preload("res://shaders/skin.gdshader")
const HARD = preload("res://shaders/hard.gdshader")
const OUTLINE = preload("res://shaders/outline.gdshader")
const PATTERNS: Array[String] = ["stripes", "spots", "scales", "bands"]
## The order the skin shader numbers fed elements in, from 1.
const FED: Array[String] = ["fire", "water", "electric", "nature", "ice", "void", "poison"]
const FINE: float = 0.036
const QUICK: float = 0.07

var plan: RefCounted
## Its highest point, horns and wings included, before `plan.scale`.
var top: float = 0.0
var walking: bool = false
var _skeleton: Skeleton3D
var _task: int = -1
var _result: Dictionary = {}
var _waiting: Dictionary = {}
var _clock: float = 0.0
var _act: String = ""
var _act_time: float = 0.0
var _look: float = 0.0


## `cell` is the sculpting detail in units: smaller is finer and slower.
func show_kaiju(kaiju: RefCounted, cell: float = FINE) -> void:
	# A snapshot, so the kaiju can change while the worker sculpts.
	_waiting = {"kaiju": kaiju.from_snapshot(kaiju.snapshot()), "cell": cell}
	_start()


func is_sculpting() -> bool:
	return _task != -1 or not _waiting.is_empty()


func _start() -> void:
	if _task != -1 or _waiting.is_empty():
		return
	var job: Dictionary = _waiting
	_waiting = {}
	_result = {}
	_task = WorkerThreadPool.add_task(_sculpt.bind(job))


func _sculpt(job: Dictionary) -> void:
	_result = sculpt(job.kaiju, job.cell)


## The whole body as mesh arrays. No nodes, so checks can call it too.
static func sculpt(kaiju: RefCounted, cell: float) -> Dictionary:
	var body: RefCounted = BodyPlan.of(kaiju)
	var hard: Array = HardParts.build(body)
	var top: float = body.head_at.y
	for point: Vector3 in hard[Mesh.ARRAY_VERTEX]:
		top = maxf(top, point.y)
	return {"plan": body, "skin": SkinMesher.new(body, cell).build(), "hard": hard, "top": top}


func _exit_tree() -> void:
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _process(delta: float) -> void:
	if _task != -1 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_embody(_result)
		_start()
		if _task == -1:
			sculpted.emit()
	if _skeleton != null:
		_clock += delta
		_pose(delta)


func _embody(result: Dictionary) -> void:
	plan = result.plan
	top = result.top
	if _skeleton != null:
		_skeleton.queue_free()
	_skeleton = Skeleton3D.new()
	add_child(_skeleton)
	for bone: Dictionary in plan.bones:
		_skeleton.add_bone(bone.name)
	for i in range(plan.bones.size()):
		var parent: int = plan.bones[i].parent
		var from: Vector3 = plan.bones[parent].at if parent >= 0 else Vector3.ZERO
		_skeleton.set_bone_parent(i, parent)
		_skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY, plan.bones[i].at - from))
	_skeleton.reset_bone_poses()
	_skeleton.scale = Vector3.ONE * plan.scale
	_add_mesh(result.skin, _skin_material())
	var hard := ShaderMaterial.new()
	hard.shader = HARD
	_add_mesh(result.hard, hard)


func _add_mesh(arrays: Array, material: Material) -> void:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.custom_aabb = AABB(Vector3(-5, -1, -6), Vector3(10, 8, 12))
	_skeleton.add_child(node)
	node.skin = _skeleton.create_skin_from_rest_transforms()
	node.skeleton = NodePath("..")


func _skin_material() -> ShaderMaterial:
	var genome: RefCounted = plan.genome
	var element: Dictionary = Genes.element(plan.element)
	var hide := Color(element.hide[genome.hide])
	hide.h = fposmod(hide.h + genome.tint, 1.0)
	var paint: Dictionary = element
	if plan.fed != "":
		paint = element.fed
		hide = Color(paint.hide)
	var material := ShaderMaterial.new()
	material.shader = SKIN
	material.set_shader_parameter("hide", hide)
	material.set_shader_parameter("belly", Color(paint.belly))
	material.set_shader_parameter("mark", Color(paint.mark))
	material.set_shader_parameter("shell", Color(paint.horn).lerp(Color(paint.mark), 0.5))
	material.set_shader_parameter("glow", Color(element.glow))
	material.set_shader_parameter("pattern", PATTERNS.find(plan.part("pattern")))
	material.set_shader_parameter("seed", float(genome.seed_value % 97))
	material.set_shader_parameter("fed", FED.find(plan.fed) + 1)
	var outline := ShaderMaterial.new()
	outline.shader = OUTLINE
	material.next_pass = outline
	return material


func roar() -> void:
	_act = "roar"
	_act_time = 0.0


func attack() -> void:
	_act = "attack"
	_act_time = 0.0


## How far through `length` seconds an act is, eased in and out: 0, 1, 0.
func _swell(length: float, attack_part: float = 0.25) -> float:
	var t: float = _act_time / length
	if t >= 1.0:
		_act = ""
		return 0.0
	return smoothstep(0.0, attack_part, t) * (1.0 - smoothstep(0.72, 1.0, t))


func _turn(bone: String, x: float, y: float = 0.0, z: float = 0.0) -> void:
	_skeleton.set_bone_pose_rotation(plan.bone(bone), Quaternion.from_euler(Vector3(x, y, z)))


## Every bone, every frame: breath, sway and gait, with acts on top. Turning
## +x tips a part forward and down.
func _pose(delta: float) -> void:
	_act_time += delta
	var heavy: float = lerpf(1.6, 0.85, clampf(plan.scale, 0.0, 1.0))
	var breath: float = sin(_clock * 1.5 * heavy)
	var roaring: float = _swell(2.2) if _act == "roar" else 0.0
	var shake: float = sin(_clock * 46.0) * 0.022 * roaring
	var lunge: float = 0.0
	var windup: float = 0.0
	if _act == "attack":
		var t: float = _act_time / 1.0
		windup = smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.32, 0.46, t))
		lunge = smoothstep(0.32, 0.46, t) * (1.0 - smoothstep(0.62, 1.0, t))
		if t >= 1.0:
			_act = ""
	var planted: bool = plan.planted()
	var step: float = _clock * 3.4 * heavy
	var walk: float = 1.0 if walking else 0.0
	_look = lerpf(_look, sin(_clock * 0.43) * 0.32 * (1.0 - roaring), minf(delta * 3.0, 1.0))

	_turn("pelvis", 0.0, sin(step) * 0.06 * walk, sin(step) * 0.035 * walk)
	_turn("spine", 0.012 * breath - 0.05 * roaring + 0.1 * lunge - 0.06 * windup, -0.16 * windup + 0.2 * lunge)
	_turn("chest", 0.018 * breath - (0.06 if planted else 0.18) * roaring + 0.1 * lunge, -0.14 * windup + 0.22 * lunge - sin(step) * 0.08 * walk, shake)
	_turn("neck", -0.02 * breath - 0.2 * roaring + 0.12 * lunge, _look * 0.5)
	_turn("head", -0.32 * roaring - 0.08 * lunge + sin(_clock * 0.7) * 0.03, _look * 0.6 + shake * 2.0, sin(_clock * 0.31) * 0.05)
	_turn("jaw", 0.03 + 0.03 * breath + 0.52 * roaring + 0.35 * lunge)
	for i in range(plan.TAIL_BONES):
		var wave: float = sin(_clock * (1.1 + walk * 1.6) * heavy - i * 0.75)
		_turn("tail%d" % i, -0.03 * roaring - 0.015 * i * roaring, wave * (0.07 + 0.035 * i))
	for side: String in ["L", "R"]:
		var hand: float = 1.0 if side == "L" else -1.0
		var strikes: float = 1.0 if side == "R" else 0.35
		var gait: float = sin(step + (0.0 if side == "L" else PI))
		if planted:
			var lift: float = maxf(-cos(step + (PI if side == "L" else 0.0)), 0.0) * walk
			_turn("arm" + side, gait * 0.3 * walk - 1.05 * windup * float(side == "R") - 0.75 * lunge * float(side == "R") - 0.05 * roaring, 0.0, 0.0)
			_turn("fore" + side, -0.4 * lift - 0.35 * windup * float(side == "R"))
			_turn("hand" + side, 0.25 * lift)
			if plan.bone_index.has("arm2L"):
				# The middle legs step against the front ones.
				var other: float = maxf(cos(step + (PI if side == "L" else 0.0)), 0.0) * walk
				_turn("arm2" + side, -gait * 0.3 * walk)
				_turn("fore2" + side, -0.4 * other)
		else:
			_turn("arm" + side, 0.04 * breath + 0.12 * gait * walk - 0.5 * roaring - 1.0 * windup * strikes + 0.1 * lunge * strikes, -0.5 * lunge * strikes * hand, (0.42 * roaring + 0.35 * windup * strikes + 0.03 * breath) * hand)
			_turn("fore" + side, -0.05 * breath + 0.3 * roaring - 0.2 * windup * strikes + 0.45 * lunge * strikes)
			_turn("hand" + side, 0.08 * sin(_clock * 0.9 + hand) - 0.3 * roaring + 0.4 * lunge * strikes)
			if plan.bone_index.has("arm2L"):
				var late: float = sin(_clock * 1.5 * heavy - 0.9)
				_turn("arm2" + side, 0.05 * late - 0.35 * roaring - 0.7 * windup + 0.1 * lunge, -0.4 * lunge * hand, (0.3 * roaring + 0.04 * late) * hand)
				_turn("fore2" + side, 0.2 * roaring + 0.4 * lunge)
		if plan.bone_index.has("neck2L"):
			var beat: float = sin(_clock * 0.9 + hand * 1.4)
			_turn("neck2" + side, 0.05 * beat - 0.18 * roaring + 0.1 * lunge, 0.1 * sin(_clock * 0.6 + hand))
			_turn("head2" + side, 0.07 * beat - 0.3 * roaring, 0.22 * sin(_clock * 0.5 + hand * 2.0) + shake * 2.0)
			_turn("jaw2" + side, 0.05 + 0.05 * beat + 0.5 * roaring + 0.35 * lunge)
		var swing: float = -gait if planted else gait * -1.0
		var raise: float = maxf(cos(step + (0.0 if side == "L" else PI)), 0.0) * walk
		_turn("thigh" + side, swing * 0.36 * walk - 0.2 * raise)
		_turn("shin" + side, 0.55 * raise)
		_turn("foot" + side, -0.3 * raise - swing * 0.2 * walk)
		var flap: float = sin(_clock * 1.3) * 0.06 + 0.5 * roaring + sin(_clock * 9.0) * 0.1 * roaring
		_turn("wing" + side, 0.0, (0.25 - 0.4 * roaring) * hand, flap * hand)
