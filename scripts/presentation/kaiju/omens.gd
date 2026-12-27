extends Node3D
## What the city shows of a named boss on its way: a sign of its own beside the
## city, then patrols, warning lights, and on its night searchlights and sirens.
## The morning after a win the lamps burn a steady green. Which stage it is comes
## from rules/boss.gd; all of this is only for show.
const Grounds = preload("res://scripts/presentation/kaiju/training_grounds.gd")
const Tracks = preload("res://scripts/presentation/kaiju/tracks.gd")
const Sound = preload("res://scripts/presentation/sound.gd")
const SHAFT = preload("res://shaders/shaft.gdshader")
const LOOM = preload("res://shaders/loom.gdshader")
const LAMP = preload("res://shaders/lamp.gdshader")
const CAR = preload("res://shaders/car.gdshader")
const STAGES: Array[String] = ["", "sign", "patrol", "warn", "night"]
## Beside the city, clear of the heading, the landmarks and the raid's panel.
const PLACE := Vector3(20.0, 0, -12.5)
const RED := Color("ff2a18")
const GREEN := Color("18a84a")
## Seconds between two soundings of the siren.
const SIREN: float = 24.0
## How much bigger than a car a truck is.
const TRUCK: float = 3.8
## The World Eater's size at first sight and on its night.
const LOOM_FROM: float = 1.8
const LOOM_TO: float = 5.6

## What is shown, to leave it alone when nothing changed.
var _shown: String = ""
var _sign: Node3D
var _guard: Node3D
var _choppers: Array[Node3D] = []
var _beams: Array[Node3D] = []
var _flashes: Array[Node3D] = []
var _night: bool = false
var _siren: float = 0.0
var _time: float = 0.0


## `now` is what boss.nearing says.
func show_stage(now: Dictionary) -> void:
	if str(now) == _shown:
		return
	_shown = str(now)
	for old: Node3D in [_sign, _guard]:
		if old != null:
			old.queue_free()
	_choppers.clear()
	_beams.clear()
	_flashes.clear()
	_sign = Node3D.new()
	_sign.position = PLACE
	add_child(_sign)
	_guard = Node3D.new()
	add_child(_guard)
	var stage: int = STAGES.find(now.stage)
	var night: bool = now.stage == "night"
	if night and not _night:
		_siren = 0.6
	_night = night
	if stage >= 1:
		_raise_sign(now.id, now.days)
	if stage >= 2:
		_send_patrols()
	if stage >= 3:
		_light_lamps(RED, 0.8 if not night else 1.6)
	elif now.clear:
		_light_lamps(GREEN, 0.0)
	if night:
		_sweep()


func _process(delta: float) -> void:
	_time += delta
	for i in range(_choppers.size()):
		var angle: float = _time * 0.16 + i * TAU / _choppers.size()
		_choppers[i].position = Vector3(cos(angle) * 21.0, 3.0 + 0.3 * sin(_time * 1.1 + i), -15.0 + sin(angle) * 7.0)
		_choppers[i].rotation = Vector3(0.12, atan2(-sin(angle) * 21.0, cos(angle) * 7.0), 0)
		_choppers[i].get_child(0).rotation.y = _time * 19.0
	for i in range(_beams.size()):
		_beams[i].rotation = Vector3(0.5 * sin(_time * 0.5 + i * 1.7), 0, 0.6 * sin(_time * 0.37 + i * 2.3))
	for i in range(_flashes.size()):
		_flashes[i].visible = fposmod(_time * 0.9 + i * 0.41, 1.0) < 0.24
	if _night and is_visible_in_tree():
		_siren -= delta
		if _siren <= 0.0:
			_siren = SIREN
			Sound.play("siren")


# --- a sign for each ---

func _raise_sign(id: String, days: int) -> void:
	match id:
		"smokestack":
			_chimney()
		"whiteout":
			_snowfall(3.0)
		"conductor":
			_pylons()
		"undertow":
			_wave()
		"harvest":
			_leaves()
		"winter":
			_snowfall(4.0)
			_spikes()
		_:
			# Closer than it was yesterday.
			_loom(lerpf(LOOM_TO, LOOM_FROM, clampf(days / 10.0, 0.0, 1.0)))


## One of the Foundry's chimneys, out for a walk.
func _chimney() -> void:
	var brick: StandardMaterial3D = Grounds.plain(Color("8a4632"))
	_tube(Vector3(0, 2.6, 0), 0.62, 0.95, 4.0, brick)
	_tube(Vector3(0, 4.3, 0), 0.82, 0.82, 0.35, Grounds.plain(Color("d8c9ae")))
	_tube(Vector3(0, 3.5, 0), 0.76, 0.78, 0.3, Grounds.plain(Color("d8c9ae")))
	_tube(Vector3(0, 4.5, 0), 0.6, 0.6, 0.06, Grounds.plain(Color("ff7a2a"), true))
	for side: float in [-1.0, 1.0]:
		_tube(Vector3(0.5 * side, 0.4, 0.15 * side), 0.3, 0.36, 0.9, brick)
		Grounds._boxes(_sign, Color("3c2a26"), [[Vector3(0.5 * side, 0.1, 0.15 * side + 0.25), Vector3(0.75, 0.22, 1.1)]])
	var smoke: CPUParticles3D = _drift(60, Vector3(0, 4.7, 0), 5.0)
	smoke.direction = Vector3(0.35, 1, 0)
	smoke.spread = 12.0
	smoke.initial_velocity_min = 0.7
	smoke.initial_velocity_max = 1.2
	smoke.gravity = Vector3(0.25, 0.1, 0)
	smoke.scale_amount_min = 1.3
	smoke.scale_amount_max = 2.4
	_colours(smoke, [Color(1.0, 0.5, 0.15, 0.9), Color(0.24, 0.2, 0.22, 0.9), Color(0.16, 0.15, 0.18, 0.0)])


## Its own weather: a cloud, what falls from it, and what lies under it.
func _snowfall(wide: float) -> void:
	_tube(Vector3(0, 0.03, 0), wide * 1.15, wide * 1.15, 0.06, Grounds.plain(Color("e8f3fb")))
	var drifts: Array = []
	var clouds: Array = []
	for i in range(16):
		var angle: float = i * 2.4
		var out: float = wide * 0.22 * sqrt(i)
		clouds.append([Vector3(cos(angle) * out * 1.1, 3.5 + 0.35 * sin(i * 1.9) - 0.05 * i, sin(angle) * out * 0.75), Vector3(1.9, 1.15, 1.6) * wide / 3.0])
		drifts.append([Vector3(cos(angle) * out, 0.1, sin(angle) * out), Vector3(1.5, 0.5 + 0.12 * (i % 3), 1.3)])
	Grounds._balls(_sign, Grounds.plain(Color("f4fbff")), drifts, 12)
	Grounds._balls(_sign, Grounds.plain(Color("76879c")), clouds, 16)
	var snow: CPUParticles3D = _drift(150, Vector3(0, 3.1, 0), 2.4)
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(wide * 0.9, 0.1, wide * 0.7)
	snow.direction = Vector3(0.2, -1, 0)
	snow.spread = 14.0
	snow.initial_velocity_min = 1.1
	snow.initial_velocity_max = 1.6
	snow.gravity = Vector3(0.1, -0.05, 0)
	snow.scale_amount_min = 0.3
	snow.scale_amount_max = 0.55
	_colours(snow, [Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.3)])


func _spikes() -> void:
	var ice: StandardMaterial3D = Grounds.plain(Color("9fdcff"))
	ice.roughness = 0.2
	for i in range(7):
		var angle: float = i * 0.9 + 0.3
		var spike: MeshInstance3D = _tube(Vector3(cos(angle) * 4.2, 0.9 + 0.3 * (i % 3), sin(angle) * 3.2 + 1.0), 0.0, 0.5, 1.9 + 0.7 * (i % 3), ice)
		spike.rotation = Vector3(sin(angle) * 0.3, 0, -cos(angle) * 0.3)


## Three masts that hum, with a tune jumping along their wires.
func _pylons() -> void:
	var steel: StandardMaterial3D = Grounds.plain(Color("7d8794"))
	for i in range(3):
		var at := Vector3((i - 1) * 3.0, 0, absf(i - 1.0) * -1.2)
		for foot: Vector3 in [Vector3(-0.45, 0, -0.45), Vector3(0.45, 0, -0.45), Vector3(-0.45, 0, 0.45), Vector3(0.45, 0, 0.45)]:
			_bar(at + foot, at + Vector3(0, 4.3, 0) + foot * 0.12, 0.09, steel)
		for high: float in [2.7, 3.6]:
			_bar(at + Vector3(-1.0, high, 0), at + Vector3(1.0, high, 0), 0.09, steel)
		Grounds._balls(_sign, Grounds.plain(Color("ffe45c"), true), [[at + Vector3(0, 4.4, 0), Vector3.ONE * 0.4]], 12)
	var spark: StandardMaterial3D = Grounds.plain(Color(2.2, 2.0, 0.7), true)
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	for i in range(6):
		var bolt := Node3D.new()
		_sign.add_child(bolt)
		_flashes.append(bolt)
		var from := Vector3((i % 2 - 1) * 3.0, 4.4, -1.2 * float(i % 2 == 0))
		var to := Vector3((i % 2) * 3.0, 4.4, -1.2 * float(i % 2 == 1))
		if i >= 4:
			to = Vector3(luck.randf_range(-4, 4), 0, 2.0)
		var last: Vector3 = from
		for part in range(1, 8):
			var next: Vector3 = from.lerp(to, part / 7.0) + (Vector3(luck.randf_range(-0.3, 0.3), luck.randf_range(-0.4, 0.4), 0) if part < 7 else Vector3.ZERO)
			_bar(last, next, 0.07, spark, bolt)
			last = next


## The Harbour's water, standing up.
func _wave() -> void:
	var water: StandardMaterial3D = Grounds.plain(Color("2f8fb8"))
	water.roughness = 0.15
	var foam: Array = []
	var body: Array = []
	for i in range(11):
		var along: float = (i - 5) * 0.75
		var high: float = 3.9 - 0.075 * along * along
		body.append([Vector3(along, high * 0.42, 0.05 * along * along), Vector3(1.7, high * 1.1, 1.5)])
		foam.append([Vector3(along, high * 0.94, 0.5 + 0.05 * along * along), Vector3(1.1, 0.55, 0.95)])
	Grounds._balls(_sign, water, body, 16)
	Grounds._balls(_sign, Grounds.plain(Color("eafcff")), foam, 12)
	var spray: CPUParticles3D = _drift(60, Vector3(0, 3.6, 0.7), 1.8)
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents = Vector3(3.4, 0.2, 0.3)
	spray.direction = Vector3(0, 1, 0.6)
	spray.gravity = Vector3(0, -2.4, 0)
	spray.scale_amount_min = 0.2
	spray.scale_amount_max = 0.5
	_colours(spray, [Color(0.9, 1, 1, 0.9), Color(0.7, 0.92, 1, 0.6), Color(0.7, 0.92, 1, 0.0)])


## Bare trees, and their leaves going round without them.
func _leaves() -> void:
	var bark: StandardMaterial3D = Grounds.plain(Color("4a3428"))
	for i in range(5):
		var at := Vector3((i - 2) * 1.7, 0, 0.9 * (i % 2))
		_bar(at, at + Vector3(0.1, 2.5, 0), 0.24, bark)
		for branch: Vector3 in [Vector3(0.9, 3.3, 0.2), Vector3(-0.8, 3.1, 0), Vector3(0.1, 3.7, -0.4)]:
			_bar(at + Vector3(0.05, 1.6, 0), at + branch, 0.11, bark)
	var leaves: CPUParticles3D = _drift(130, Vector3(0, 1.6, 0), 4.0)
	leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	leaves.emission_ring_axis = Vector3.UP
	leaves.emission_ring_radius = 3.6
	leaves.emission_ring_inner_radius = 1.6
	leaves.emission_ring_height = 2.0
	leaves.direction = Vector3.UP
	leaves.initial_velocity_min = 0.2
	leaves.initial_velocity_max = 0.7
	leaves.orbit_velocity_min = 0.0
	leaves.tangential_accel_min = 1.0
	leaves.tangential_accel_max = 2.0
	leaves.radial_accel_min = -1.2
	leaves.radial_accel_max = -0.6
	leaves.gravity = Vector3.ZERO
	leaves.scale_amount_min = 0.25
	leaves.scale_amount_max = 0.5
	_colours(leaves, [Color(0.85, 0.12, 0.08, 1), Color(0.95, 0.4, 0.1, 1), Color(0.6, 0.08, 0.1, 0.0)])


## A piece of the horizon that is nearer than it should be, with bits of city
## going round it.
func _loom(wide: float) -> void:
	var dark := ShaderMaterial.new()
	dark.shader = LOOM
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 1.0
	ball.is_hemisphere = true
	ball.radial_segments = 48
	ball.rings = 20
	ball.material = dark
	var dome := MeshInstance3D.new()
	dome.mesh = ball
	dome.scale = Vector3.ONE * wide
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sign.position.x += wide * 0.35
	_sign.add_child(dome)
	var bits: Array = []
	for i in range(26):
		var angle: float = i * 2.4
		var high: float = 0.12 + 0.03 * i
		var out: float = wide * (sqrt(maxf(1.0 - high * high, 0.0)) + 0.14 + 0.05 * (i % 4))
		bits.append([Vector3(cos(angle) * out, wide * high, sin(angle) * out), Vector3(0.06, 0.1 + 0.024 * (i % 3), 0.06) * wide, i * 1.3])
	Grounds._boxes(_sign, Color("6f7890"), bits)


# --- the city's answer ---

func _send_patrols() -> void:
	for i in range(3):
		var chopper := Node3D.new()
		_guard.add_child(chopper)
		_choppers.append(chopper)
		var blades := Node3D.new()
		chopper.add_child(blades)
		Grounds._boxes(blades, Color("20262c"), [[Vector3(0, 0.42, 0), Vector3(2.0, 0.03, 0.12)], [Vector3(0, 0.42, 0), Vector3(0.12, 0.03, 2.0)]])
		Grounds._boxes(chopper, Color("6d7a3c"), [[Vector3(0, 0, 0.1), Vector3(0.5, 0.5, 0.95)], [Vector3(0, 0.1, -0.85), Vector3(0.16, 0.18, 1.1)], [Vector3(0, 0.3, -1.35), Vector3(0.07, 0.45, 0.25)]])
		Grounds._boxes(chopper, Color("a8dcf0"), [[Vector3(0, 0.08, 0.56), Vector3(0.42, 0.3, 0.12)]])
		Grounds._boxes(chopper, Color("20262c"), [[Vector3(-0.24, -0.36, 0.1), Vector3(0.06, 0.06, 1.0)], [Vector3(0.24, -0.36, 0.1), Vector3(0.06, 0.06, 1.0)]])
		chopper.add_child(_lamps([Transform3D(Basis.from_scale(Vector3.ONE * 0.16), Vector3(0, -0.3, 0.4))], RED, 1.5))
		chopper.add_child(_beam(Color("dfeaff"), 1.1, 3.4, true, 0.22))
	# Columns of trucks going round the square.
	var box := BoxMesh.new()
	box.size = Vector3(0.1, 0.09, 0.2)
	var paint := ShaderMaterial.new()
	paint.shader = CAR
	box.material = paint
	var trucks := MultiMesh.new()
	trucks.transform_format = MultiMesh.TRANSFORM_3D
	trucks.use_custom_data = true
	trucks.use_colors = true
	trucks.mesh = box
	trucks.instance_count = 15
	for i in range(15):
		var line: int = i / 5
		var start: Vector3 = [Vector3(-30, 0.2, -22.4), Vector3(30, 0.2, -19.6), Vector3(25.4, 0.2, -24)][line]
		trucks.set_instance_transform(i, Transform3D(Basis(Vector3.UP, [PI / 2.0, -PI / 2.0, 0.0][line]).scaled(Vector3.ONE * TRUCK), start))
		trucks.set_instance_color(i, Color("5f6d38"))
		trucks.set_instance_custom_data(i, Color(line * 0.3 + (i % 5) * 0.03, 0.45, [60.0, 60.0, 40.0][line] / TRUCK, 0))
	var column := MultiMeshInstance3D.new()
	column.multimesh = trucks
	column.custom_aabb = AABB(Vector3(-40, -1, -40), Vector3(80, 3, 80))
	_guard.add_child(column)


## Lamps on posts all along the edge of the city.
func _light_lamps(colour: Color, beat: float) -> void:
	var heads: Array[Transform3D] = []
	var posts: Array = []
	for i in range(25):
		var angle: float = lerpf(-0.62, 0.62, i / 24.0) * PI
		var at := Vector3(sin(angle) * 21.5, 0, -cos(angle) * 15.5 - 3.0)
		posts.append([at + Vector3(0, 0.55, 0), Vector3(0.09, 1.1, 0.09)])
		heads.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.42), at + Vector3(0, 1.25, 0)))
	Grounds._boxes(_guard, Color("2a2f38"), posts)
	_guard.add_child(_lamps(heads, colour, beat))


## Searchlights from behind the houses, looking for it.
func _sweep() -> void:
	for x: float in [-19.0, -9.5, 0.0, 9.5, 16.0]:
		var mount := Node3D.new()
		mount.position = Vector3(x, 0.4, -22.0 + absf(x) * 0.25)
		mount.add_child(_beam(Color("f1f6ff"), 1.5, 15.0, false, 0.4))
		_guard.add_child(mount)
		_beams.append(mount)


# --- shapes ---

static func _lamps(places: Array[Transform3D], colour: Color, beat: float) -> MultiMeshInstance3D:
	var ball := SphereMesh.new()
	ball.radial_segments = 12
	ball.rings = 6
	var glow := ShaderMaterial.new()
	glow.shader = LAMP
	glow.set_shader_parameter("colour", colour)
	glow.set_shader_parameter("beat", beat)
	ball.material = glow
	return Grounds.many(ball, places, true)


static func _beam(colour: Color, wide: float, long: float, down: bool, strong: float) -> MeshInstance3D:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.08 if down else wide
	cone.bottom_radius = wide if down else 0.08
	cone.height = long
	cone.cap_top = false
	cone.cap_bottom = false
	var glow := ShaderMaterial.new()
	glow.shader = SHAFT
	glow.set_shader_parameter("colour", colour)
	glow.set_shader_parameter("strength", strong)
	cone.material = glow
	var beam := MeshInstance3D.new()
	beam.mesh = cone
	beam.position.y = long * (-0.5 if down else 0.5)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return beam


func _tube(at: Vector3, top: float, bottom: float, tall: float, material: Material) -> MeshInstance3D:
	var tube := CylinderMesh.new()
	tube.top_radius = top
	tube.bottom_radius = bottom
	tube.height = tall
	tube.radial_segments = 20
	tube.material = material
	var node := MeshInstance3D.new()
	node.mesh = tube
	node.position = at
	_sign.add_child(node)
	return node


func _bar(from: Vector3, to: Vector3, thick: float, material: Material, into: Node3D = null) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(thick, from.distance_to(to), thick)
	box.material = material
	var node := MeshInstance3D.new()
	node.mesh = box
	node.transform = Transform3D(Basis(Quaternion(Vector3.UP, (to - from).normalized())), (from + to) * 0.5)
	(_sign if into == null else into).add_child(node)


func _drift(count: int, at: Vector3, life: float) -> CPUParticles3D:
	var some: CPUParticles3D = Tracks.dust(count)
	some.one_shot = false
	some.explosiveness = 0.0
	some.lifetime = life
	some.preprocess = life
	some.damping_min = 0.0
	some.damping_max = 0.1
	some.position = at
	_sign.add_child(some)
	some.emitting = true
	return some


static func _colours(some: CPUParticles3D, three: Array[Color]) -> void:
	var ramp := Gradient.new()
	ramp.offsets = [0.0, 0.5, 1.0]
	ramp.colors = three
	some.color_ramp = ramp
