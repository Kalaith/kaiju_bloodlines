extends Node3D
## The city around the square: blocks of different buildings with traffic between
## them, a landmark for each district, and what fights and rampages do to it.
const Tracks = preload("res://scripts/presentation/kaiju/tracks.gd")
const Landmarks = preload("res://scripts/presentation/kaiju/landmarks.gd")
const BUILDING = preload("res://shaders/building.gdshader")
const CAR = preload("res://shaders/car.gdshader")
const BLOCK: float = 3.0
const REACH: int = 11
## Walls, and which kinds of building stand there: flat, stepped, gabled, round
## and hall, by how often.
const PLAIN: Dictionary = {"walls": [Color("3a4152"), Color("4b4a55"), Color("54505a"), Color("39495a")], "kinds": [5, 3, 2, 1, 1], "tall": 1.0}
const LOOKS: Dictionary = {
	"towers": {"walls": [Color("35506a"), Color("41627a"), Color("2c3f5c")], "kinds": [3, 6, 0, 2, 0], "tall": 1.9},
	"foundry": {"walls": [Color("5a3f36"), Color("4a3a38"), Color("63483a")], "kinds": [3, 0, 2, 3, 4], "tall": 0.8},
	"barracks": {"walls": [Color("4b5340"), Color("57593f"), Color("40483c")], "kinds": [2, 0, 3, 0, 6], "tall": 0.6},
	"old_walls": {"walls": [Color("6b6354"), Color("77705f"), Color("5c574e")], "kinds": [1, 1, 6, 2, 0], "tall": 0.8},
	"rail_yard": {"walls": [Color("5b4640"), Color("4a4a50"), Color("66523f")], "kinds": [2, 1, 2, 0, 5], "tall": 0.7},
	"night_market": {"walls": [Color("5a3a55"), Color("3f3a62"), Color("6a4048")], "kinds": [3, 1, 6, 0, 1], "tall": 0.7},
	"harbour": {"walls": [Color("3f5a66"), Color("6a5648"), Color("4a6470")], "kinds": [2, 0, 3, 1, 5], "tall": 0.7},
	"reservoir": {"walls": [Color("4a6058"), Color("56625e"), Color("66705f")], "kinds": [2, 1, 5, 1, 1], "tall": 0.6},
}
## The part of the square that stays free, asked for each block.
var is_free: Callable
## {at, tall, parts: [[kind, index, transform]], gone (0 to 1), lean}
var _houses: Array[Dictionary] = []
var _falling: Array[Dictionary] = []
var _many: Dictionary = {}
var _built: Node3D
var _marks: Dictionary = {}
var _plumes: Array[CPUParticles3D] = []
var _damaged: String = ""
var _smoking: String = ""
var _dust: Array[CPUParticles3D] = []
var _next_dust: int = 0
var _traffic: MultiMesh
var _walls: Array[ShaderMaterial] = []
## What the city lives like (see city_hall.look), and the share of cars that dare
## to be out.
var _look: int = 2
var _dares: float = 1.0
## Lit windows and traffic, by look.
const LIT: Array[float] = [0.05, 0.18, 0.34, 0.42, 0.58]
const BUSY: Array[float] = [0.04, 0.3, 0.8, 0.9, 1.0]


func _init(free: Callable) -> void:
	is_free = free
	for i in range(6):
		var puff: CPUParticles3D = Tracks.dust(26)
		puff.lifetime = 1.6
		add_child(puff)
		_dust.append(puff)


## The whole city, in the look of one district or, without one, a bit of all.
func build(district: String = "") -> void:
	if _built != null:
		_built.queue_free()
	_built = Node3D.new()
	add_child(_built)
	_houses.clear()
	_falling.clear()
	_marks.clear()
	_walls.clear()
	var look: Dictionary = LOOKS.get(district, PLAIN)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4 + LOOKS.keys().find(district)
	var lots: Dictionary = {"box": [], "roof": [], "tube": [], "vault": []}
	for x in range(-REACH, REACH + 1):
		for z in range(-REACH, REACH + 1):
			var block := Vector3(x * BLOCK, 0, z * BLOCK)
			if is_free.call(block):
				continue
			for i in range(4):
				if rng.randf() < 0.1:
					continue
				_add_house(lots, look, block + Vector3((i % 2 - 0.5) * 1.15, 0, (i / 2 - 0.5) * 1.15), rng)
	_many = {"box": _raise(BoxMesh.new(), lots.box), "roof": _raise(PrismMesh.new(), lots.roof), "tube": _raise(_tube(), lots.tube), "vault": _raise(_vault(), lots.vault)}
	_add_traffic(rng)
	_liven()


## One landmark, this big, on ground cleared for it.
func add_landmark(id: String, at: Vector3, size: float) -> void:
	clear(at, 2.1 * size)
	var mark := Node3D.new()
	mark.position = at
	mark.scale = Vector3.ONE * size
	_built.add_child(mark)
	_marks[id] = mark
	var whole := MeshInstance3D.new()
	whole.mesh = Landmarks.mesh(id)
	mark.add_child(whole)


## Nothing stands within this of a spot.
func clear(at: Vector3, reach: float) -> void:
	for house in _houses:
		if house.at.distance_to(at) < reach:
			_hide(house)


## How much the city trusts the lab shows in its windows and on its streets.
func show_confidence(look: int) -> void:
	_look = look
	_liven()


## Last night's job leaves a low cloud of dust over its district for the day.
## A raided landmark stands broken and burning until the repair crews finish.
func smoke_over(id: String, damaged: String) -> void:
	if id == _smoking and damaged == _damaged:
		return
	if _marks.has(_damaged):
		_marks[_damaged].get_child(0).mesh = Landmarks.mesh(_damaged)
	_smoking = id
	_damaged = damaged
	for plume: CPUParticles3D in _plumes:
		plume.queue_free()
	_plumes.clear()
	if _marks.has(id):
		_add_smoke(id, false)
	if _marks.has(damaged):
		_marks[damaged].get_child(0).mesh = Landmarks.mesh(damaged, true)
		_add_smoke(damaged, true)


func _add_smoke(id: String, emergency: bool) -> void:
	var plume: CPUParticles3D = Tracks.dust(72 if emergency else 46)
	_plumes.append(plume)
	plume.one_shot = false
	plume.explosiveness = 0.0
	plume.lifetime = 7.0
	plume.preprocess = 7.0
	plume.direction = Vector3(0.25, 1, 0)
	plume.spread = 9.0
	plume.initial_velocity_min = 0.9
	plume.initial_velocity_max = 1.5
	plume.damping_min = 0.0
	plume.damping_max = 0.1
	plume.gravity = Vector3(0.12, 0.05, 0)
	plume.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	plume.emission_sphere_radius = 0.7
	plume.scale_amount_min = 1.8
	plume.scale_amount_max = 3.2
	var ramp := Gradient.new()
	ramp.offsets = [0.0, 0.12, 0.6, 1.0]
	ramp.colors = [Color(1.0, 0.45, 0.12, 0.8), Color(0.86, 0.19, 0.04, 0.95), Color(0.09, 0.06, 0.1, 0.85), Color(0.3, 0.3, 0.32, 0.0)]
	if not emergency:
		# Pale dust that never gets far off the ground.
		ramp.colors = [Color(0.72, 0.64, 0.52, 0.0), Color(0.72, 0.64, 0.52, 0.5), Color(0.62, 0.57, 0.5, 0.3), Color(0.55, 0.52, 0.48, 0.0)]
		plume.lifetime = 4.5
		plume.preprocess = 4.5
		plume.spread = 70.0
		plume.initial_velocity_min = 0.25
		plume.initial_velocity_max = 0.7
		plume.gravity = Vector3(0.06, -0.03, 0)
		plume.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		plume.emission_box_extents = Vector3(2.4, 0.2, 0.8)
		plume.scale_amount_min = 1.4
		plume.scale_amount_max = 2.6
	plume.color_ramp = ramp
	plume.position = _marks[id].position + (Vector3(0, 0.6, 0) if emergency else Vector3(0, 0.4, 1.6))
	_built.add_child(plume)
	plume.emitting = true


## The blow is felt around: up to `most` of the nearest buildings come down.
func shock(at: Vector3, reach: float, most: int) -> void:
	var near: Array = _houses.filter(func(house: Dictionary) -> bool: return house.gone == 0.0 and house.at.distance_to(at) < reach)
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.distance_to(at) < b.at.distance_to(at))
	for house: Dictionary in near.slice(0, most):
		house.gone = 0.001
		house.lean = (house.at - at).normalized()
		_falling.append(house)
		var puff: CPUParticles3D = _dust[_next_dust]
		_next_dust = (_next_dust + 1) % _dust.size()
		puff.position = house.at + Vector3(0, 0.2, 0)
		puff.scale = Vector3.ONE * (0.9 + house.tall * 0.5)
		puff.restart()


func standing() -> int:
	return _houses.filter(func(house: Dictionary) -> bool: return house.gone == 0.0).size()


func _process(delta: float) -> void:
	for house in _falling:
		house.gone = minf(house.gone + delta * 1.1, 1.0)
		var down: float = house.gone * house.gone
		var pivot := Transform3D(Basis(Vector3.UP.cross(house.lean).normalized(), down * 0.5), house.at)
		for part: Array in house.parts:
			var local := Transform3D(part[2].basis, part[2].origin - house.at)
			var moved: Transform3D = pivot * local
			# What is left is a low heap.
			moved.origin.y -= down * house.tall * 0.86
			_many[part[0]].set_instance_transform(part[1], moved)
	_falling = _falling.filter(func(house: Dictionary) -> bool: return house.gone < 1.0)


func _hide(house: Dictionary) -> void:
	house.gone = 1.0
	for part: Array in house.parts:
		_many[part[0]].set_instance_transform(part[1], Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -3, 0)))


func _add_house(lots: Dictionary, look: Dictionary, at: Vector3, rng: RandomNumberGenerator) -> void:
	var tall: float = (rng.randf_range(0.4, 1.0) + maxf(at.length() - 12.0, 0.0) * rng.randf_range(0.0, 0.09)) * float(look.tall)
	var wide: float = rng.randf_range(0.6, 0.95)
	var deep: float = rng.randf_range(0.6, 0.95)
	var walls: Color = look.walls[rng.randi_range(0, look.walls.size() - 1)].lightened(rng.randf_range(0.0, 0.12))
	var top: Color = walls.darkened(0.45)
	var parts: Array = []
	var put := func(kind: String, middle: Vector3, size: Vector3, colour: Color, blank: bool = false) -> void:
		var where := Transform3D(Basis.from_scale(size), at + middle)
		parts.append([kind, lots[kind].size(), where])
		lots[kind].append([where, colour, Color(rng.randf(), 1.0 if blank else 0.0, 1.0 if kind == "tube" else 0.0, 0)])
	match rng.rand_weighted(PackedFloat32Array(look.kinds)):
		1:
			put.call("box", Vector3(0, tall * 0.35, 0), Vector3(wide, tall * 0.7, deep), walls)
			put.call("box", Vector3(0, tall * 0.9, 0), Vector3(wide * 0.7, tall * 0.5, deep * 0.7), walls)
			put.call("box", Vector3(0, tall * 1.25, 0), Vector3(wide * 0.4, tall * 0.3, deep * 0.4), walls)
			put.call("tube", Vector3(0, tall * 1.55, 0), Vector3(0.03, tall * 0.4, 0.03), top, true)
		2:
			tall *= 0.75
			put.call("box", Vector3(0, tall * 0.4, 0), Vector3(wide, tall * 0.8, deep), walls)
			put.call("roof", Vector3(0, tall * 0.8 + 0.14, 0), Vector3(wide * 1.1, 0.28, deep * 1.06), Color("6a4038").lerp(top, rng.randf()), true)
		3:
			put.call("tube", Vector3(0, tall * 0.5, 0), Vector3(wide, tall, wide), walls)
			put.call("tube", Vector3(0, tall + 0.03, 0), Vector3(wide * 0.8, 0.06, wide * 0.8), top, true)
		4:
			tall = minf(tall, 0.6)
			put.call("box", Vector3(0, tall * 0.35, 0), Vector3(1.05, tall * 0.7, deep), walls)
			put.call("vault", Vector3(0, tall * 0.7, 0), Vector3(1.05, tall * 0.55, deep), top.lightened(0.15), true)
		_:
			put.call("box", Vector3(0, tall * 0.5, 0), Vector3(wide, tall, deep), walls)
			put.call("box", Vector3(wide * 0.2, tall + 0.05, -deep * 0.15), Vector3(0.22, 0.1, 0.18), top, true)
			if rng.randf() < 0.3:
				# A water tank on legs.
				put.call("tube", Vector3(-wide * 0.2, tall + 0.18, deep * 0.15), Vector3(0.2, 0.2, 0.2), Color("6b4a35"), true)
	_houses.append({"at": at, "tall": tall, "parts": parts, "gone": 0.0, "lean": Vector3.FORWARD})


func _raise(mesh: PrimitiveMesh, lots: Array) -> MultiMesh:
	var walls := ShaderMaterial.new()
	walls.shader = BUILDING
	_walls.append(walls)
	mesh.material = walls
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = lots.size()
	for i in range(lots.size()):
		many.set_instance_transform(i, lots[i][0])
		many.set_instance_color(i, lots[i][1])
		many.set_instance_custom_data(i, lots[i][2])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	_built.add_child(node)
	return many


static func _tube(top: float = 0.5) -> CylinderMesh:
	var tube := CylinderMesh.new()
	tube.top_radius = top
	tube.bottom_radius = 0.5
	tube.height = 1.0
	tube.radial_segments = 14
	tube.rings = 1
	return tube


## A round hall roof: a wide, half sunken ball, cut square enough by its size.
static func _vault() -> SphereMesh:
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 14
	ball.rings = 7
	return ball


## Cars on the streets between blocks, each driving up and down one free stretch.
func _add_traffic(rng: RandomNumberGenerator) -> void:
	var cars: Array = []
	for line in range(-REACH, REACH):
		for along: bool in [true, false]:
			var from: int = -REACH
			while from < REACH:
				var to: int = from
				while to < REACH and not _on_square(line, to, along):
					to += 1
				if to - from >= 3:
					for i in range(rng.randi_range(1, 5)):
						var side: float = 1.0 if rng.randf() < 0.5 else -1.0
						var start := Vector3((line + 0.5) * BLOCK + 0.12 * side, 0.05, (from if side > 0.0 else to) * BLOCK)
						var way := Basis() if side > 0.0 else Basis(Vector3.UP, PI)
						if not along:
							start = Vector3(start.z, start.y, (line + 0.5) * BLOCK - 0.12 * side)
							way = Basis(Vector3.UP, PI / 2.0 if side > 0.0 else -PI / 2.0)
						cars.append([Transform3D(way, start), Color.from_hsv(rng.randf(), 0.55, 0.6), Color(rng.randf(), rng.randf_range(0.4, 0.9), (to - from) * BLOCK, 0)])
				from = to + 1
	var box := BoxMesh.new()
	box.size = Vector3(0.1, 0.09, 0.2)
	var paint := ShaderMaterial.new()
	paint.shader = CAR
	box.material = paint
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.use_colors = true
	many.mesh = box
	many.instance_count = cars.size()
	# In any order, so that a part of them is a little everywhere.
	for i in range(cars.size() - 1, 0, -1):
		var other: int = rng.randi_range(0, i)
		var car: Array = cars[i]
		cars[i] = cars[other]
		cars[other] = car
	for i in range(cars.size()):
		many.set_instance_transform(i, cars[i][0])
		many.set_instance_color(i, cars[i][1])
		many.set_instance_custom_data(i, cars[i][2])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.custom_aabb = AABB(Vector3(-40, -1, -40), Vector3(80, 3, 80))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_built.add_child(node)
	_traffic = many


## Leaves at most this share of all traffic on the streets.
func thin_traffic(share: float) -> void:
	_dares = share
	_liven()


func _liven() -> void:
	_traffic.visible_instance_count = roundi(_traffic.instance_count * minf(BUSY[_look], _dares))
	for wall: ShaderMaterial in _walls:
		wall.set_shader_parameter("lit_share", LIT[_look])


func _on_square(line: int, step: int, along: bool) -> bool:
	var at := Vector3((line + 0.5) * BLOCK, 0, (step + 0.5) * BLOCK)
	return is_free.call(at if along else Vector3(at.z, 0, at.x))
