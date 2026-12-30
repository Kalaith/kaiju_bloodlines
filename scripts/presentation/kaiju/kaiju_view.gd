extends Node3D
## One living kaiju on the stage. `show_kaiju` sculpts its body on a worker
## thread, or a little every frame where there are none (browsers), and swaps it
## in when ready, so the screen never freezes; asking again while one is being
## sculpted keeps only the newest. Recent bodies are kept, so showing one again,
## as when coming back to the paddock, costs nothing.
signal sculpted
## A foot came down there, on its way somewhere.
signal stepped(at: Vector3, front: bool)

const BackgroundJob = preload("res://addons/hatchery/core/background_job.gd")
const SculptJob = preload("res://scripts/presentation/kaiju/sculpt_job.gd")
const Sound = preload("res://scripts/presentation/sound.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Gait = preload("res://scripts/presentation/kaiju/gait.gd")
const Poses = preload("res://scripts/presentation/kaiju/poses.gd")
const SKIN = preload("res://shaders/skin.gdshader")
const HARD = preload("res://shaders/hard.gdshader")
const OUTLINE = preload("res://addons/hatchery/draw/outline.gdshader")
const PATTERNS: Array[String] = ["stripes", "spots", "scales", "bands", "weathered", "marbled", "ringed"]
## The order the skin shader numbers elements in, from 1.
const FED: Array[String] = ["fire", "water", "electric", "nature", "ice", "void", "poison"]
const FINE: float = 0.036
const QUICK: float = 0.07
## How many finished bodies are kept.
const KEPT: int = 24
## Without threads, the microseconds of each frame that sculpting may take while
## its kaiju is not on the stage at all.
const FIRST_SHARE: int = 25000
## How each kind of arms strikes.
const MOVES: Dictionary = {"claws": "swipe", "fists": "slam", "scythes": "slash", "pincers": "thrust"}
## Seconds into breathing when it starts to blow, and for how long it does.
const BREATH: float = 0.3
const BLOWS: float = 0.8

## What a body depends on -> {plan, top, skin_mesh, hard_mesh}, oldest first.
static var _made: Dictionary = {}

## Whether its body is kept for the next time.
var keeps: bool = true
## Louder or quieter than usual, in decibels.
var loud: float = 0.0
var _gait: Gait
var _was_at := Vector3.INF
var _move: String = "swipe"
var _blows: int = 0
var _held: float = 0.0
var plan: RefCounted
## Its highest point, horns and wings included, before `plan.scale`.
var top: float = 0.0
var walking: bool = false
## How it feels, one of those in rules/mood.gd. It lies down to sleep, hangs its
## head to sulk and leaps about at play.
var mood: String = "calm"
## Where it looks, in radians to its left, and how much it means to, 0 to 1.
var glance: float = 0.0
var intent: float = 0.0
## How badly hurt it is, 0 to 1: it spares a limb.
var hurt: float = 0.0
## Being carried off: 1 it perks up, -1 it struggles, 0 it does not mind.
var stirred: int = 0
## Something is coming: it shivers and keeps its tail in.
var uneasy: bool = false
## What it is busy with, one of `Poses.ALL`, or "".
var activity: String = ""
## How far off the ground a jump has it now, in the world's units.
var hop: float = 0.0
var _poses := Poses.new(self)
## How far it is into each of these, 0 to 1.
var _asleep: float = 0.0
var _low: float = 0.0
var _merry: float = 0.0
var _hurt: float = 0.0
var _keen: float = 0.0
var _spared: float = 0.0
var _fought: float = 0.0
var _shiver: float = 0.0
var _turned := Vector2.ZERO
var _skeleton: Skeleton3D
var _work := BackgroundJob.new()
## Which entry of `_made` is being sculpted.
var _key: String = ""
var _result: Dictionary = {}
var _waiting: Dictionary = {}
var _clock: float = 0.0
var _act: String = ""
var _act_time: float = 0.0
var _look: float = 0.0
var _burn: float = 0.0
## Seconds until the next blink; below 0 it is blinking.
var _blink: float = 2.0


## Sets where in its breathing and swaying it is.
func start_at(clock: float) -> void:
	_clock = clock


## `cell` is the sculpting detail in units: smaller is finer and slower.
func show_kaiju(kaiju: RefCounted, cell: float = FINE) -> void:
	# A snapshot, so the kaiju can change while the worker sculpts.
	var copy: RefCounted = kaiju.from_snapshot(kaiju.snapshot())
	# Never in a snapshot, as no boss is ever saved.
	copy.boss = kaiju.boss
	_waiting = {"kaiju": copy, "cell": cell}
	_start()


func is_sculpting() -> bool:
	return _is_busy() or not _waiting.is_empty()


func _is_busy() -> bool:
	return _work.is_busy() or not _result.is_empty()


func _start() -> void:
	if _is_busy() or _waiting.is_empty():
		return
	var kaiju: RefCounted = _waiting.kaiju
	var cell: float = _waiting.cell
	_waiting = {}
	_key = key_of(kaiju, cell)
	if _made.has(_key):
		_result = _made[_key]
		return
	_work.start(SculptJob.new(kaiju, cell))


## Everything a body depends on. Only what shows: strength and hardening change
## daily.
static func key_of(kaiju: RefCounted, cell: float) -> String:
	var born: Dictionary = kaiju.genome.snapshot()
	for hidden: String in ["potential", "attuned", "resist"]:
		born.erase(hidden)
	return str([born, kaiju.growth, kaiju.raised, kaiju.forms, kaiju.element(), kaiju.manifest(), kaiju.realm, kaiju.grown, kaiju.woken, kaiju.legend, kaiju.boss, cell])


## The room its body takes up, as it was sculpted.
func room() -> AABB:
	var whole := AABB()
	for node: Node in _skeleton.get_children():
		if node is MeshInstance3D:
			whole = node.mesh.get_aabb() if whole.size == Vector3.ZERO else whole.merge(node.mesh.get_aabb())
	return AABB(whole.position * plan.scale, whole.size * plan.scale)


## The whole body as mesh arrays. No nodes, so checks can call it too.
static func sculpt(kaiju: RefCounted, cell: float) -> Dictionary:
	return SculptJob.new(kaiju, cell).finish()


func _exit_tree() -> void:
	_work.stop()


## True when `_result` holds a body to put on the stage.
func _is_done() -> bool:
	if _work.poll(BackgroundJob.SHARE if _skeleton != null else FIRST_SHARE):
		_result = _work.take()
	return not _result.is_empty()


func _process(delta: float) -> void:
	if _is_done():
		var body: Dictionary = _result
		_result = {}
		_embody(body)
		_start()
		if not _is_busy():
			sculpted.emit()
	_held -= delta
	if _skeleton != null and _held <= 0.0:
		_clock += delta
		_pose(delta)
		_feel(delta)


## Moves this body to the newest end of those kept, dropping the oldest.
func _keep(body: Dictionary) -> void:
	_made.erase(_key)
	_made[_key] = body
	if _made.size() > KEPT:
		_made.erase(_made.keys()[0])


func _embody(result: Dictionary) -> void:
	plan = result.plan
	top = result.top
	if _skeleton != null:
		_light_up(0.0)
		_skeleton.queue_free()
	_gait = Gait.new(plan)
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
	if not result.has("skin_mesh"):
		var hard := ShaderMaterial.new()
		hard.shader = HARD
		result = {"plan": plan, "top": top, "skin_mesh": _mesh(result.skin, _skin_material()), "hard_mesh": _mesh(result.hard, hard)}
	if keeps:
		_keep(result)
	_add_mesh(result.skin_mesh)
	_add_mesh(result.hard_mesh)
	_light_up(_burn)


## Light from inside, breaking through the skin: 0 none, 1 nothing but light.
func burn(much: float) -> void:
	_burn = much
	if _skeleton != null:
		_light_up(much)


## Bodies are kept and shared, so this is put out again before one is let go.
func _light_up(much: float) -> void:
	for node: Node in _skeleton.get_children():
		if node is MeshInstance3D:
			node.mesh.surface_get_material(0).set_shader_parameter("burn", much)


static func _mesh(arrays: Array, material: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh


func _add_mesh(mesh: ArrayMesh) -> void:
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
	if plan.shown != "":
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
	# A compound wears what both its elements do to a hide.
	var worn: Array = [] if plan.shown == "" else Genes.makeup(plan.shown)
	material.set_shader_parameter("fed", FED.find(worn[0]) + 1 if not worn.is_empty() else 0)
	material.set_shader_parameter("fed_too", FED.find(worn[1]) + 1 if worn.size() > 1 else 0)
	# Veins of light, brighter and of another colour in every realm.
	var veins := Color(element.glow)
	veins.h = fposmod(veins.h + 0.13 * (plan.realm - 1), 1.0)
	material.set_shader_parameter("vein", veins)
	material.set_shader_parameter("veins", 1.0 - pow(0.7, plan.realm))
	var outline := ShaderMaterial.new()
	outline.shader = OUTLINE
	material.next_pass = outline
	return material


func roar() -> void:
	if plan != null:
		Sound.roar(plan.element, plan.scale, loud)
	_act = "roar"
	_act_time = 0.0


## The part its blow lands with: its jaws, the end of its tail or its hand.
func striking_point() -> Vector3:
	if _move == "bite":
		return mouths()[0]
	var bone: String = "tail%d" % (plan.TAIL_BONES - 1) if _move == "tail" else "handR"
	var held: Transform3D = _skeleton.global_transform * _skeleton.get_bone_global_pose(plan.bone(bone))
	# Claws and blades reach on from the hand.
	var ahead: Vector3 = global_basis.z.normalized() * (0.0 if _move == "tail" else (0.45 if _move == "slash" else 0.2)) * plan.scale
	return held.origin + ahead


## Rears back, then blows from every mouth it has; the stream starts at BREATH.
func breathe() -> void:
	_act = "breathe"
	_act_time = 0.0


## Where its mouths are now, in the world.
func mouths() -> Array[Vector3]:
	var found: Array[Vector3] = []
	for bone: String in ["head", "head2L", "head2R"]:
		if plan != null and plan.bone_index.has(bone):
			var pose: Transform3D = _skeleton.global_transform * _skeleton.get_bone_global_pose(plan.bone(bone))
			found.append(pose * (Vector3(0, -0.16, 0.42) * plan.head_size * (1.0 if bone == "head" else 0.86)))
	return found


## A blow with one of what it has: its arms mostly, and every third time its
## tail or its jaws. Lands 0.4 seconds in.
func attack() -> void:
	_act = "attack"
	_act_time = 0.0
	_blows += 1
	_move = MOVES.get(plan.part("arms"), "swipe") if plan != null else "swipe"
	if plan != null and _blows % 3 == 0:
		_move = "tail" if _blows % 2 == 0 and plan.part("tail") != "none" and plan.m.tail > 1.0 else "bite"


## Takes a blow in training: its head snaps back.
func flinch() -> void:
	_poses.flinch()


## Stands still for a moment, as a hard blow lands.
func freeze(seconds: float) -> void:
	_held = seconds


## Its mood, over whatever else it does.
func _feel(delta: float) -> void:
	var busy: bool = _act != "" or walking or stirred != 0
	_asleep = move_toward(_asleep, float(mood == "asleep" and not busy), delta * 0.8)
	_low = move_toward(_low, float(mood == "sulk" and _act == "" and stirred == 0), delta)
	_hurt = move_toward(_hurt, float(mood == "grief" and _act == "" and stirred == 0), delta * 0.6)
	_merry = move_toward(_merry, float(mood == "play" and _act == ""), delta * 2.0)
	_keen = move_toward(_keen, float((mood == "glad" or stirred > 0) and _act == ""), delta * (4.0 if stirred != 0 else 1.0))
	_spared = move_toward(_spared, smoothstep(0.0, 0.35, hurt) * float(_act == "") * (1.0 - _asleep), delta * 2.0)
	_fought = move_toward(_fought, float(stirred < 0), delta * 5.0)
	_turned = _turned.lerp(Vector2(clampf(glance, -1.3, 1.3), 1.0) * intent * float(_act == "") * (1.0 - _asleep), minf(delta * 4.0, 1.0))
	var lift: float = -_gait.sunk
	var upright: float = 0.0 if plan.planted() else 1.0
	if _keen > 0.0:
		# Head and tail held high, looking about, with a slow proud wag.
		_add("chest", -0.1 * upright * _keen)
		_add("neck", -0.24 * _keen, sin(_clock * 0.8) * 0.12 * _keen)
		_add("head", (0.1 - 0.06 * sin(_clock * 1.6)) * _keen, 0.0, sin(_clock * 0.8) * 0.12 * _keen)
		for i in range(plan.TAIL_BONES):
			_add("tail%d" % i, (0.26 if i == 0 else 0.1) * _keen, sin(_clock * 2.6 - i * 0.5) * 0.12 * _keen)
	if _merry > 0.0:
		# A few hops, then a rest from them.
		var spell: float = smoothstep(0.1, 0.4, sin(_clock * 0.9)) * _merry
		lift += absf(sin(_clock * 6.0)) * 0.22 * spell
		# In between it bows low in front, its tail up and going fast.
		var bow: float = _merry * (1.0 - spell) * (0.0 if walking else 1.0)
		_add("spine", 0.3 * upright * bow)
		_add("neck", 0.34 * bow)
		_add("head", -0.12 * spell - 0.42 * bow - 0.2 * upright * bow, 0.0, sin(_clock * 3.0) * 0.16 * _merry)
		for i in range(plan.TAIL_BONES):
			_add("tail%d" % i, 0.05 * spell + (0.4 if i == 0 else 0.1) * bow, sin(_clock * 9.0 - i * 0.6) * 0.16 * _merry)
	if _low > 0.0:
		# Hunched, its face turned away, only the end of its tail lashing.
		var lash: float = smoothstep(0.55, 0.8, sin(_clock * 1.1)) * sin(_clock * 11.0)
		_add("spine", 0.12 * upright * _low)
		_add("neck", 0.12 * _low, (-0.5 - _look * 0.5) * _low)
		_add("head", 0.22 * _low, (-0.5 - _look * 0.6) * _low, 0.14 * _low)
		for i in range(plan.TAIL_BONES):
			_add("tail%d" % i, -0.03 * _low, (0.12 + 0.34 * lash * float(i >= plan.TAIL_BONES - 2)) * _low)
	if _hurt > 0.0:
		# Everything hangs, and hardly moves.
		_add("spine", 0.12 * upright * _hurt)
		_add("neck", 0.46 * _hurt, -_look * 0.42 * _hurt)
		_add("head", (0.4 + 0.03 * sin(_clock * 0.6)) * _hurt, -_look * 0.55 * _hurt)
		for i in range(plan.TAIL_BONES):
			_add("tail%d" % i, (-0.14 if i == 0 else 0.03) * _hurt)
			_calm("tail%d" % i, 0.8 * _hurt)
		_furl(0.45 * _hurt)
	if _turned.y > 0.01:
		# Its head goes there, whatever it was looking at.
		_add("chest", 0.0, _turned.x * 0.15)
		_add("neck", -0.06 * _turned.y, _turned.x * 0.45 - _look * 0.5 * _turned.y)
		_add("head", 0.0, _turned.x * 0.45 - _look * 0.6 * _turned.y)
	if _spared > 0.01:
		lift += _spare(_spared)
	if _fought > 0.0:
		# Leaning back, shaking its head, its tail lashing.
		_add("spine", -0.14 * upright * _fought, 0.12 * sin(_clock * 11.0) * _fought)
		_add("neck", -0.2 * _fought, 0.3 * sin(_clock * 13.0) * _fought)
		_add("head", 0.1 * _fought, 0.34 * sin(_clock * 13.0 - 0.5) * _fought)
		_add("jaw", 0.3 * _fought)
		for i in range(plan.TAIL_BONES):
			_add("tail%d" % i, 0.0, 0.2 * sin(_clock * 12.0 - i * 0.7) * _fought)
	_shiver = move_toward(_shiver, float(uneasy and not busy), delta)
	if _shiver > 0.0:
		var fits: float = smoothstep(0.0, 0.5, sin(_clock * 0.9)) * _shiver
		_add("spine", 0.1 * upright * _shiver, 0.02 * sin(_clock * 41.0) * fits)
		_add("neck", 0.12 * _shiver)
		_add("head", -0.1 * _shiver, 0.03 * sin(_clock * 37.0) * fits)
		for i in range(plan.TAIL_BONES):
			_add("tail%d" % i, -0.05 * _shiver, 0.14 * _shiver)
	if stirred > 0:
		# On its toes, more bounce than hop.
		lift += absf(sin(_clock * 7.0)) * 0.1 * _keen
	lift += _poses.apply(delta, activity, _act != "" or stirred != 0 or mood == "asleep", walking, _clock)
	if _asleep > 0.0:
		lift -= _lie_down(smoothstep(0.0, 1.0, _asleep))
	_skeleton.position.y = lift * plan.scale + hop


## Keeps its weight off its right front limb: held off the ground by those who
## walk on it, and against the chest by the others, who sag to that side at every
## step. Returns how far that lifts its body.
func _spare(much: float) -> float:
	var step: float = sin(_gait.phase * TAU) * _gait.much
	if plan.planted():
		_add("armR", -0.75 * much)
		_add("foreR", 1.5 * much)
		_add("handR", -0.25 * much)
		_add("neck", 0.1 * much * maxf(step, 0.0))
		return -0.05 * much * maxf(step, 0.0)
	_add("armR", 0.4 * much, 0.5 * much, 0.0)
	_add("foreR", -0.45 * much)
	_add("handR", 0.5 * much)
	_add("spine", 0.1 * much, 0.0, (0.06 + 0.07 * step) * much)
	_add("neck", 0.08 * much, 0.0, -0.05 * much)
	return -0.06 * much * maxf(step, 0.0)


## Takes away this share of a bone's swing to the sides.
func _calm(bone: String, much: float) -> void:
	var at: int = plan.bone(bone)
	var turned: Vector3 = _skeleton.get_bone_pose_rotation(at).get_euler()
	_skeleton.set_bone_pose_rotation(at, Quaternion.from_euler(Vector3(turned.x, turned.y * (1.0 - much), turned.z * (1.0 - much))))


## Folds its wings back along its body.
func _furl(much: float) -> void:
	if plan.bone_index.has("wingL"):
		for side: float in [1.0, -1.0]:
			_add("wingL" if side > 0.0 else "wingR", 0.0, 0.75 * much * side, -0.55 * much * side)


## Folds its legs under it, lays its head down and curls its tail round. Returns
## how far down that takes its body.
func _lie_down(much: float) -> float:
	var planted: bool = plan.planted()
	var down: float = _crouch(much, Poses.LYING)
	_furl(much)
	if not planted:
		# Its arms lie before it, whatever they end in.
		for side: String in ["L", "R"]:
			_add("arm" + side, 0.35 * much)
			_add("fore" + side, -0.75 * much)
	# Slow, deep breaths, felt all the way through.
	var breath: float = sin(_clock * 0.9)
	_add("spine", (0.02 * breath + (0.04 if planted else 0.3)) * much)
	_add("chest", (0.03 * breath + (0.04 if planted else 0.25)) * much)
	# The head comes down as far as its neck lets it.
	_add("neck", (0.5 if planted else 0.35) * much, (0.3 - _look * 0.5) * much)
	_add("head", 0.05 * much, (0.35 - _look * 0.6) * much, 0.12 * much)
	for i in range(plan.TAIL_BONES):
		_add("tail%d" % i, (0.16 if i == 0 else 0.0) * much, 0.3 * much)
	return down


## Folds every leg it stands on, `deep` of the way from the hip to the ground.
## Returns how far down that takes its body.
func _crouch(much: float, deep: float) -> float:
	var down: float = _above_ground("thighL") * deep * much
	_fold("thigh", "shin", "foot", 1.0, down)
	if plan.bone_index.has("thigh2L"):
		_fold("thigh2", "shin2", "foot2", 1.0, down)
	if plan.planted():
		_fold("arm", "fore", "hand", -1.0, down)
		if plan.bone_index.has("arm2L"):
			_fold("arm2", "fore2", "", -1.0, down)
	return down


## Bends a pair of limbs as much as it takes to bring the body `down`.
func _fold(upper: String, lower: String, end: String, way: float, down: float) -> void:
	var bend: float = acos(clampf(1.0 - down / maxf(_above_ground(upper + "L"), 0.1), 0.2, 1.0))
	for side: String in ["L", "R"]:
		_add(upper + side, -bend * way)
		_add(lower + side, bend * 2.0 * way)
		if end != "":
			_add(end + side, -bend * way)


func _above_ground(bone: String) -> float:
	return plan.bones[plan.bone(bone)].at.y


## Turns a bone further than it was just posed.
func _add(bone: String, x: float, y: float = 0.0, z: float = 0.0) -> void:
	var at: int = plan.bone(bone)
	_skeleton.set_bone_pose_rotation(at, _skeleton.get_bone_pose_rotation(at) * Quaternion.from_euler(Vector3(x, y, z)))


## How far through `length` seconds an act is, eased in and out: 0, 1, 0.
func _swell(length: float, attack_part: float = 0.25) -> float:
	var t: float = _act_time / length
	if t >= 1.0:
		_act = ""
		return 0.0
	return smoothstep(0.0, attack_part, t) * (1.0 - smoothstep(0.72, 1.0, t))


func _turn(bone: String, x: float, y: float = 0.0, z: float = 0.0) -> void:
	_skeleton.set_bone_pose_rotation(plan.bone(bone), Quaternion.from_euler(Vector3(x, y, z)))


## Steps as far as it has come since the last frame, and tells when a foot is down.
func _walk(delta: float) -> void:
	var at: Vector3 = global_position
	var way: Vector3 = (at - _was_at) if _was_at != Vector3.INF else Vector3.ZERO
	_was_at = at
	way.y = 0.0
	var speed: float = way.length() / maxf(delta, 0.001) / plan.scale
	# Put down elsewhere, not walked.
	if way.length() > 1.0:
		speed = 0.0
	_gait.step(delta, walking, speed)
	for end: String in _gait.landed:
		var front: bool = end.begins_with("hand")
		# Only its hind feet are heard, or six legs would patter.
		if end in ["footL", "footR"]:
			Sound.play("step", loud + linear_to_db(clampf(plan.scale, 0.1, 2.5)), clampf(1.5 / plan.scale, 0.6, 1.9))
		if speed > 0.02:
			var foot: Vector3 = _skeleton.global_transform * _skeleton.get_bone_global_pose(plan.bone(end)).origin
			stepped.emit(Vector3(foot.x, 0.0, foot.z), front)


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
	var breathing: float = 0.0
	if _act == "attack":
		var t: float = _act_time / 1.0
		windup = smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.32, 0.46, t))
		lunge = smoothstep(0.32, 0.46, t) * (1.0 - smoothstep(0.62, 1.0, t))
		if t >= 1.0:
			_act = ""
	if _act == "breathe":
		# The roar's open jaws, thrown back first and then forward.
		windup = smoothstep(0.0, 0.22, _act_time) * (1.0 - smoothstep(0.24, 0.36, _act_time)) * 1.5
		var blow: float = smoothstep(0.24, 0.36, _act_time) * (1.0 - smoothstep(BREATH + BLOWS, BREATH + BLOWS + 0.35, _act_time))
		lunge = blow * 0.7
		breathing = blow
		if _act_time > BREATH + BLOWS + 0.4:
			_act = ""
	# What makes one blow unlike another: both arms or one, high, wide or straight.
	var move: String = _move if _act == "attack" else "swipe"
	var both: float = 1.0 if move in ["slam", "thrust"] else 0.35
	var armed: float = 0.25 if move in ["tail", "bite"] else 1.0
	var high: float = 1.9 if move == "slam" else (0.5 if move == "thrust" else 1.0)
	var wide: float = 2.3 if move == "slash" else (0.2 if move in ["slam", "thrust"] else 1.0)
	var bite: float = float(move == "bite")
	var rear: float = windup * (1.0 if move == "slam" else 0.0)
	_skeleton.rotation.y = 0.0
	if move == "tail" and _act == "attack":
		_skeleton.rotation.y = TAU * smoothstep(0.12, 0.72, _act_time)
	var planted: bool = plan.planted()
	_walk(delta)
	var step: float = _gait.phase * TAU
	var walk: float = _gait.much
	_look = lerpf(_look, sin(_clock * 0.43) * 0.32 * (1.0 - roaring), minf(delta * 3.0, 1.0))

	# More legs carry it steadier, and step one after another from behind.
	var many: bool = plan.bone_index.has("thigh2L")
	var sway: float = 0.4 if many else 1.0
	# Its hips stay level, or the feet on the ground would be dragged about.
	_turn("pelvis", 0.0)
	_turn("spine", 0.012 * breath - 0.05 * roaring + (0.1 + 0.16 * float(move == "slam")) * lunge - 0.06 * windup - 0.32 * rear, (-0.16 * windup + 0.2 * lunge) * minf(wide, 1.6) + sin(step) * 0.05 * walk * sway * float(not planted), sin(step) * 0.035 * walk * sway * float(not planted))
	_turn("chest", 0.018 * breath - (0.06 if planted else 0.18) * roaring + 0.1 * lunge - 0.2 * rear, (-0.14 * windup + 0.22 * lunge) * minf(wide, 1.6) - sin(step) * 0.08 * walk * float(not planted), shake)
	_turn("neck", -0.02 * breath - 0.2 * roaring + (0.12 + 0.4 * bite) * lunge - 0.45 * bite * windup - (0.3 * windup if _act == "breathe" else 0.0), _look * 0.5 * (1.0 - breathing))
	_turn("head", -0.32 * roaring - (0.08 + 0.3 * bite) * lunge + sin(_clock * 0.7) * 0.03 - (0.35 * windup if _act == "breathe" else 0.0) + 0.03 * sin(_clock * 31.0) * breathing, _look * 0.6 + shake * 2.0, sin(_clock * 0.31) * 0.05)
	_turn("jaw", 0.03 + 0.03 * breath + 0.52 * roaring + 0.35 * lunge * (1.0 - bite) + 0.7 * bite * windup + 0.35 * breathing)
	_blink -= delta
	if _blink < -0.2:
		_blink = randf_range(1.6, 5.5)
	var shut: float = lerpf(sin(clampf(-_blink / 0.2, 0.0, 1.0) * PI) * 1.15 + 0.3 * lunge - 0.3 * roaring + 0.35 * _low + 0.6 * _hurt - 0.15 * _keen, 1.2, maxf(_asleep, _poses.eyes))
	for side: float in [1.0, -1.0]:
		var axis: Vector3 = plan.lid_axis * Vector3(1, side, side)
		_skeleton.set_bone_pose_rotation(plan.bone("lidL" if side > 0.0 else "lidR"), Quaternion(axis, shut))
	for i in range(plan.TAIL_BONES):
		var wave: float = sin(_clock * (1.1 + walk * 1.6) * heavy - i * 0.75)
		_turn("tail%d" % i, -0.03 * roaring - 0.015 * i * roaring, wave * (0.07 + 0.035 * i))
	for side: String in ["L", "R"]:
		var hand: float = 1.0 if side == "L" else -1.0
		var strikes: float = (1.0 if side == "R" else both) * armed
		var fore: float = armed * float(side == "R" or both > 0.9)
		var gait: float = sin(step + (0.0 if side == "L" else PI))
		if planted:
			_turn("arm" + side, _gait.turns.get("arm" + side, 0.0) - 1.05 * windup * fore * high - 0.75 * lunge * fore - 0.05 * roaring, 0.0, 0.0)
			_turn("fore" + side, _gait.turns.get("fore" + side, 0.0) - 0.35 * windup * fore)
			_turn("hand" + side, _gait.turns.get("hand" + side, 0.0))
			if plan.bone_index.has("arm2L"):
				# The middle legs step against the front ones.
				for bone: String in ["arm2", "fore2"]:
					_turn(bone + side, _gait.turns.get(bone + side, 0.0))
		else:
			_turn("arm" + side, 0.04 * breath + 0.12 * gait * walk - 0.5 * roaring - 1.0 * windup * strikes * high + (-0.9 if move == "thrust" else 0.1) * lunge * strikes, -0.5 * lunge * strikes * hand * wide, (0.42 * roaring + 0.35 * windup * strikes * wide + 0.03 * breath) * hand)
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
			_turn("jaw2" + side, 0.05 + 0.05 * beat + 0.5 * roaring + 0.35 * lunge + 0.35 * breathing)
		for bone: String in ["thigh", "shin", "foot"] + (["thigh2", "shin2", "foot2"] if many else []):
			_turn(bone + side, _gait.turns.get(bone + side, 0.0))
		var flap: float = sin(_clock * 1.3) * 0.06 + 0.5 * roaring + sin(_clock * 9.0) * 0.1 * roaring
		_turn("wing" + side, 0.0, (0.25 - 0.4 * roaring) * hand, flap * hand)
