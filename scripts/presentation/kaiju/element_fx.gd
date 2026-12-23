extends RefCounted
## Fire, gas, spray and sparks: what an element looks like in the air. A stream
## from a mouth, and a cloud that clings to whoever is still suffering from it.

## How each element moves: colours from fresh to spent, how it drifts, its size,
## and whether it shines (adds light) or hangs there (covers).
const LOOKS: Dictionary = {
	"fire": {"from": Color(1.0, 0.62, 0.16), "to": Color(0.85, 0.12, 0.02), "rise": 2.6, "size": 0.5, "shines": true},
	"water": {"from": Color(0.85, 0.98, 1.0), "to": Color(0.15, 0.5, 0.9), "rise": -4.0, "size": 0.34, "shines": false},
	"electric": {"from": Color(1.0, 1.0, 0.85), "to": Color(1.0, 0.8, 0.1), "rise": 0.0, "size": 0.2, "shines": true},
	"nature": {"from": Color(0.85, 1.0, 0.5), "to": Color(0.2, 0.55, 0.12), "rise": 0.8, "size": 0.26, "shines": false},
	"ice": {"from": Color(1.0, 1.0, 1.0), "to": Color(0.55, 0.85, 1.0), "rise": -0.8, "size": 0.4, "shines": false},
	"void": {"from": Color(0.85, 0.5, 1.0), "to": Color(0.16, 0.02, 0.3), "rise": 0.5, "size": 0.44, "shines": false},
	"poison": {"from": Color(0.85, 1.0, 0.35), "to": Color(0.3, 0.5, 0.05), "rise": 0.7, "size": 0.56, "shines": false},
}

static var _dot: GradientTexture2D


static func _soft_dot() -> GradientTexture2D:
	if _dot == null:
		var fade := Gradient.new()
		fade.offsets = [0.0, 0.45, 1.0]
		fade.colors = [Color.WHITE, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)]
		_dot = GradientTexture2D.new()
		_dot.gradient = fade
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.width = 64
		_dot.height = 64
	return _dot


static func _particles(element: String, size: float) -> CPUParticles3D:
	var look: Dictionary = LOOKS[element]
	var some := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size * float(look.size)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if look.shines else BaseMaterial3D.BLEND_MODE_MIX
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# Without this a spent particle, shrunk to nothing, is drawn at full size.
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = _soft_dot()
	material.disable_receive_shadows = true
	quad.material = material
	some.mesh = quad
	some.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	some.gravity = Vector3(0, look.rise, 0)
	var ramp := Gradient.new()
	ramp.offsets = [0.0, 0.5, 1.0]
	# Light adds up, so what shines is thinner.
	var thick: float = 0.42 if look.shines else 0.9
	ramp.colors = [Color(look.from, thick), Color((look.from as Color).lerp(look.to, 0.6), thick * 0.85), Color(look.to, 0.0)]
	some.color_ramp = ramp
	return some


## Blows from `at` to `to` for `seconds`, widening on the way. Frees itself.
static func stream(into: Node3D, at: Vector3, to: Vector3, element: String, seconds: float, size: float) -> void:
	var some: CPUParticles3D = _particles(element, size)
	var way: Vector3 = to - at
	some.position = at
	some.direction = way.normalized()
	some.spread = 9.0
	some.lifetime = 0.5
	some.amount = 110
	some.initial_velocity_min = way.length() / some.lifetime * 0.85
	some.initial_velocity_max = way.length() / some.lifetime * 1.2
	var widen := Curve.new()
	widen.max_value = 3.0
	widen.add_point(Vector2(0, 0.35))
	widen.add_point(Vector2(1, 2.8))
	some.scale_amount_curve = widen
	into.add_child(some)
	some.emitting = true
	var end: Tween = some.create_tween()
	end.tween_interval(seconds)
	end.tween_callback(func() -> void: some.emitting = false)
	end.tween_interval(some.lifetime + 0.1)
	end.tween_callback(some.queue_free)


## A blow landing: a burst of what whoever struck is made of.
static func burst(into: Node3D, at: Vector3, element: String, hard: bool, size: float) -> void:
	var look: Dictionary = LOOKS[element]
	var some: CPUParticles3D = _particles(element, size * (1.3 if hard else 0.85))
	some.position = at
	some.one_shot = true
	some.explosiveness = 0.95
	some.amount = 34 if hard else 16
	some.lifetime = 0.55
	some.direction = Vector3.UP
	some.spread = 180.0
	some.initial_velocity_min = 1.2 * size
	some.initial_velocity_max = (5.0 if hard else 3.0) * size
	some.damping_min = 3.0
	some.damping_max = 5.0
	some.gravity = Vector3(0, float(look.rise) * 1.6, 0)
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1.0))
	shrink.add_point(Vector2(1, 0.15))
	some.scale_amount_curve = shrink
	into.add_child(some)
	some.emitting = true
	some.finished.connect(some.queue_free)


## Clings to a body about this size for `seconds`, moving with it.
static func cling(onto: Node3D, room: Vector3, element: String, seconds: float) -> CPUParticles3D:
	var some: CPUParticles3D = _particles(element, room.y * 0.32)
	some.position.y = room.y * 0.5
	some.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	some.emission_box_extents = room * 0.5
	some.lifetime = 0.9
	some.amount = 34
	some.direction = Vector3.UP
	some.spread = 40.0
	some.initial_velocity_min = 0.1
	some.initial_velocity_max = 0.5
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0.4))
	fade.add_point(Vector2(0.4, 1.0))
	fade.add_point(Vector2(1, 0.3))
	some.scale_amount_curve = fade
	onto.add_child(some)
	some.emitting = true
	var end: Tween = some.create_tween()
	end.tween_interval(seconds)
	end.tween_callback(func() -> void: some.emitting = false)
	end.tween_interval(1.0)
	end.tween_callback(some.queue_free)
	return some
