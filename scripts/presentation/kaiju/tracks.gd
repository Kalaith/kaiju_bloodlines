extends Node3D
## What heavy feet leave behind: prints that fade, and puffs of dust.
const PRINT = preload("res://shaders/footprint.gdshader")
const KaijuView = preload("res://scripts/presentation/kaiju/kaiju_view.gd")
const MOST: int = 160
const PUFFS: int = 8
## Lighter ones than this leave no dust.
const HEAVY: float = 0.75

var _prints := MultiMesh.new()
var _look := ShaderMaterial.new()
var _next: int = 0
var _puffs: Array[CPUParticles3D] = []
var _puff: int = 0
var _now: float = 0.0
## View -> {at: where it last put a foot down, side}
var _walked: Dictionary = {}


func _init() -> void:
	_look.shader = PRINT
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	quad.material = _look
	_prints.transform_format = MultiMesh.TRANSFORM_3D
	_prints.use_custom_data = true
	_prints.mesh = quad
	_prints.instance_count = MOST
	for i in range(MOST):
		_prints.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -5, 0)))
		_prints.set_instance_custom_data(i, Color(-1000, 0, 0, 0))
	var all := MultiMeshInstance3D.new()
	all.multimesh = _prints
	all.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# It never leaves the ground plane, whatever its first prints say.
	all.custom_aabb = AABB(Vector3(-60, -6, -60), Vector3(120, 8, 120))
	add_child(all)
	for i in range(PUFFS):
		var puff: CPUParticles3D = dust(12)
		add_child(puff)
		_puffs.append(puff)


func _process(delta: float) -> void:
	_now += delta
	_look.set_shader_parameter("now", _now)


## Follows a kaiju that is on its way, foot by foot.
func follow(view: KaijuView) -> void:
	if view.plan == null:
		return
	if not _walked.has(view):
		_walked[view] = {"at": view.position, "side": 1.0}
		view.tree_exited.connect(func() -> void: _walked.erase(view))
		return
	var last: Dictionary = _walked[view]
	var way: Vector3 = view.position - last.at
	var stride: float = 0.75 * view.plan.scale
	if way.length() < stride:
		return
	last.at = view.position
	last.side = -last.side
	# Carried off or put down elsewhere, not walked.
	if way.length() > stride * 4.0:
		return
	var turned := Basis(Vector3.UP, atan2(way.x, way.z))
	var foot: Vector3 = view.position + turned * Vector3(0.3 * last.side * view.plan.scale, 0, 0)
	step(foot, turned, view.plan.scale)


func step(at: Vector3, turned: Basis, size: float) -> void:
	_prints.set_instance_transform(_next, Transform3D(turned.scaled_local(Vector3(0.5, 1, 0.6) * size), Vector3(at.x, 0.045, at.z)))
	_prints.set_instance_custom_data(_next, Color(_now, clampf(0.25 + 0.3 * size, 0.2, 0.65), 0, 0))
	_next = (_next + 1) % MOST
	if size >= HEAVY:
		puff(at, size * 0.7)


func puff(at: Vector3, size: float) -> void:
	var one: CPUParticles3D = _puffs[_puff]
	_puff = (_puff + 1) % PUFFS
	one.position = at
	one.scale = Vector3.ONE * size
	one.restart()


static func dust(count: int) -> CPUParticles3D:
	var some := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.7
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = load("res://scripts/presentation/kaiju/element_fx.gd")._soft_dot()
	quad.material = material
	some.mesh = quad
	some.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	some.emitting = false
	some.one_shot = true
	some.explosiveness = 0.9
	some.amount = count
	some.lifetime = 0.9
	some.direction = Vector3.UP
	some.spread = 80.0
	some.initial_velocity_min = 0.4
	some.initial_velocity_max = 1.3
	some.damping_min = 1.0
	some.damping_max = 2.0
	some.gravity = Vector3(0, 0.3, 0)
	var swell := Curve.new()
	swell.max_value = 2.0
	swell.add_point(Vector2(0, 0.4))
	swell.add_point(Vector2(1, 1.8))
	some.scale_amount_curve = swell
	var ramp := Gradient.new()
	ramp.colors = [Color(0.62, 0.54, 0.44, 0.38), Color(0.5, 0.46, 0.42, 0.0)]
	some.color_ramp = ramp
	return some
