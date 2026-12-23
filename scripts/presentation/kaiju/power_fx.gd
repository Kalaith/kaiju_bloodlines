extends RefCounted
## What each power looks like in the air of a fight, in its element's colours:
## a wall of water, a bolt, roots, a shell, a pull and a spit. Breath is a plain
## `ElementFx.stream`. Everything here frees itself.
const ElementFx = preload("res://scripts/presentation/kaiju/element_fx.gd")


static func _glowing(element: String, clear: float = 1.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color((ElementFx.LOOKS[element].from as Color).lerp(ElementFx.LOOKS[element].to, 0.3), clear)
	if clear < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


static func _piece(into: Node3D, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	into.add_child(node)
	return node


## A wall as wide as the fight, rolling from one side through the other.
static func wave(into: Node3D, from: Vector3, to: Vector3, element: String, wide: float) -> void:
	var some: CPUParticles3D = ElementFx._particles(element, 2.6)
	var way: Vector3 = Vector3(to.x - from.x, 0, to.z - from.z)
	some.position = Vector3(from.x, 0.7, from.z)
	some.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	some.emission_box_extents = Vector3(0.3, 0.7, wide)
	some.direction = (way.normalized() + Vector3(0, 0.35, 0)).normalized()
	some.spread = 8.0
	some.gravity = Vector3(0, -5.0, 0)
	some.lifetime = 0.75
	some.amount = 240
	some.explosiveness = 0.7
	some.one_shot = true
	some.initial_velocity_min = way.length() * 1.5
	some.initial_velocity_max = way.length() * 2.1
	into.add_child(some)
	some.emitting = true
	some.finished.connect(some.queue_free)


## A jagged line through all these points, drawn three times over.
static func bolt(into: Node3D, points: Array[Vector3], element: String) -> void:
	var mesh := ImmediateMesh.new()
	var node: MeshInstance3D = _piece(into, mesh, _glowing(element), Vector3.ZERO)
	var draw := func() -> void:
		mesh.clear_surfaces()
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(points.size() - 1):
			var last: Vector3 = points[i]
			var long: Vector3 = points[i + 1] - points[i]
			for k in range(1, 9):
				var next: Vector3 = points[i] + long * k / 8.0
				if k < 8:
					next += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.34
				for across: Vector3 in [Vector3(0, 0.07, 0), Vector3(0, 0, 0.07)]:
					for corner: Vector3 in [last - across, last + across, next + across, last - across, next + across, next - across,
							last + across, last - across, next + across, next + across, last - across, next - across]:
						mesh.surface_add_vertex(corner)
				last = next
		mesh.surface_end()
	draw.call()
	var end: Tween = node.create_tween()
	for i in range(5):
		end.tween_interval(0.07)
		end.tween_callback(draw)
	end.tween_interval(0.07)
	end.tween_callback(node.queue_free)


## Roots come up all around someone and hold for a while.
static func roots(into: Node3D, around: Vector3, element: String, wide: float, seconds: float) -> void:
	var stem := CylinderMesh.new()
	stem.top_radius = 0.01
	stem.bottom_radius = 0.13
	stem.height = 1.0
	stem.radial_segments = 6
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 0.2, 0.12).lerp(ElementFx.LOOKS[element].to, 0.45)
	material.emission_enabled = true
	material.emission = ElementFx.LOOKS[element].to
	material.emission_energy_multiplier = 0.35
	for i in range(9):
		var turn: float = TAU * i / 9.0
		var out := Vector3(cos(turn), 0, sin(turn))
		var node: MeshInstance3D = _piece(into, stem, material, Vector3(around.x, 0, around.z) + out * wide)
		node.quaternion = Quaternion(Vector3.UP, (Vector3.UP - out * 0.55).normalized())
		var tall: float = wide * (1.5 + 0.5 * sin(i * 2.4))
		node.scale = Vector3(wide, 0.01, wide)
		var life: Tween = node.create_tween()
		life.tween_property(node, "scale:y", tall, 0.22).set_delay(0.02 * i)
		life.tween_interval(seconds)
		life.tween_property(node, "scale:y", 0.01, 0.3)
		life.tween_callback(node.queue_free)


## A clear shell that turns around someone until `drop` takes it away.
static func shell(onto: Node3D, tall: float, element: String) -> Node3D:
	var whole := Node3D.new()
	whole.position.y = tall * 0.5
	onto.add_child(whole)
	var face := CylinderMesh.new()
	face.top_radius = tall * 0.24
	face.bottom_radius = tall * 0.24
	face.height = 0.03
	face.radial_segments = 6
	var material: StandardMaterial3D = _glowing(element, 0.42)
	for i in range(14):
		var high: float = 1.0 - (i + 0.5) / 7.0
		var out := Vector3(cos(i * 2.4) * sqrt(1.0 - high * high), high, sin(i * 2.4) * sqrt(1.0 - high * high))
		var node: MeshInstance3D = _piece(whole, face, material, out * tall * 0.72)
		node.quaternion = Quaternion(Vector3.UP, out) if absf(out.y) < 0.999 else Quaternion.IDENTITY
	whole.scale = Vector3.ONE * 0.1
	whole.create_tween().tween_property(whole, "scale", Vector3.ONE, 0.25)
	whole.create_tween().set_loops().tween_property(whole, "rotation:y", TAU, 6.0).as_relative()
	return whole


## A ball in a high arc that bursts where it lands.
static func spit(into: Node3D, from: Vector3, to: Vector3, element: String, size: float) -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.24 * size
	ball.height = 0.48 * size
	var node: MeshInstance3D = _piece(into, ball, _glowing(element), from)
	var trail: CPUParticles3D = ElementFx._particles(element, size * 0.7)
	trail.amount = 40
	trail.lifetime = 0.35
	trail.local_coords = false
	trail.spread = 180.0
	trail.initial_velocity_max = 0.5
	node.add_child(trail)
	var fly := func(t: float) -> void: node.position = from.lerp(to, t) + Vector3(0, sin(t * PI) * from.distance_to(to) * 0.22, 0)
	var life: Tween = node.create_tween()
	life.tween_method(fly, 0.0, 1.0, 0.36)
	life.tween_callback(func() -> void: ElementFx.burst(into, to, element, true, 1.6 * size))
	life.tween_callback(node.queue_free)
