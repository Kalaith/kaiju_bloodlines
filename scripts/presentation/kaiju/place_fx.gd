extends RefCounted
## What hangs in the air at a place, and what flies off when a blow lands there.
const ElementFx = preload("res://scripts/presentation/kaiju/element_fx.gd")

## What bursts off: its colour, how big the pieces are and whether they are solid.
const PIECES: Dictionary = {
	"stone": {"colour": Color("9a8f82"), "size": 0.2, "solid": true},
	"straw": {"colour": Color("e6d08a"), "size": 0.12, "solid": true},
	"dust": {"colour": Color(0.72, 0.64, 0.54, 0.5), "size": 0.55, "solid": false},
}


## Pieces fly from where something was struck. Frees itself.
static func puff(into: Node3D, at: Vector3, kind: String, size: float) -> void:
	var piece: Dictionary = PIECES[kind]
	var some: CPUParticles3D = _solid(piece.colour, piece.size) if piece.solid else _soft(piece.colour, piece.size)
	some.position = at
	some.scale = Vector3.ONE * size
	some.one_shot = true
	some.explosiveness = 0.95
	some.amount = 12
	some.lifetime = 0.8
	some.direction = Vector3.UP
	some.spread = 75.0
	some.initial_velocity_min = 1.5
	some.initial_velocity_max = 4.5
	some.gravity = Vector3(0, -9.0 if piece.solid else 0.4, 0)
	some.damping_max = 0.0 if piece.solid else 6.0
	into.add_child(some)
	some.emitting = true
	some.finished.connect(some.queue_free)


## Steam off hot water, or petals coming down, for as long as it is there.
static func around(onto: Node3D, kind: String, patch: float) -> CPUParticles3D:
	var steam: bool = kind == "steam"
	var some: CPUParticles3D = _soft(Color(0.92, 0.98, 1.0, 0.3), 0.3 * patch) if steam else _solid(Color("f2a0be"), 0.03 * patch)
	some.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	some.emission_box_extents = Vector3(0.32, 0.02, 0.3) * patch
	some.position.y = (0.08 if steam else 0.95) * patch
	some.amount = 12 if steam else 14
	some.lifetime = 2.6 if steam else 4.0
	some.direction = Vector3.UP if steam else Vector3.DOWN
	some.spread = 20.0
	some.initial_velocity_min = 0.1 * patch
	some.initial_velocity_max = (0.2 if steam else 0.16) * patch
	some.gravity = Vector3(0.05, 0.05 if steam else -0.12, 0) * patch
	onto.add_child(some)
	some.emitting = true
	return some


## Rings running out over the water from whoever sits in it.
static func foam(onto: Node3D, wide: float) -> Node3D:
	var whole := Node3D.new()
	whole.position.y = 0.06
	onto.add_child(whole)
	for i in range(3):
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.93
		torus.outer_radius = 1.0
		torus.rings = 40
		torus.ring_segments = 6
		var white := StandardMaterial3D.new()
		white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		white.albedo_color = Color(0.9, 1.0, 1.0, 0.0)
		torus.material = white
		ring.mesh = torus
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		whole.add_child(ring)
		var spread := func(far: float) -> void:
			var out: float = fposmod(far + i / 3.0, 1.0)
			ring.scale = Vector3(1, 0.15, 1.15) * wide * (0.9 + 0.9 * out)
			white.albedo_color.a = 0.75 * (1.0 - out) * smoothstep(0.0, 0.1, out)
		ring.create_tween().set_loops().tween_method(spread, 0.0, 1.0, 3.6)
	return whole


## Stops it and lets what is in the air go first.
static func fade(some: CPUParticles3D) -> void:
	some.emitting = false
	var end: Tween = some.create_tween()
	end.tween_interval(some.lifetime)
	end.tween_callback(some.queue_free)


static func _soft(colour: Color, size: float) -> CPUParticles3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = ElementFx._soft_dot()
	quad.material = material
	var some: CPUParticles3D = _some(quad)
	var fades := Gradient.new()
	fades.offsets = [0.0, 0.3, 1.0]
	fades.colors = [Color(colour, 0.0), colour, Color(colour, 0.0)]
	some.color_ramp = fades
	return some


static func _solid(colour: Color, size: float) -> CPUParticles3D:
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 0.45, 0.8) * size
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 1.0
	box.material = material
	var some: CPUParticles3D = _some(box)
	some.particle_flag_rotate_y = true
	some.angle_max = 360.0
	var shrinks := Curve.new()
	shrinks.add_point(Vector2(0, 1))
	shrinks.add_point(Vector2(0.7, 1))
	shrinks.add_point(Vector2(1, 0))
	some.scale_amount_curve = shrinks
	return some


static func _some(mesh: Mesh) -> CPUParticles3D:
	var some := CPUParticles3D.new()
	some.mesh = mesh
	some.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return some
