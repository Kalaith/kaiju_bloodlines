extends Node3D
## City Confidence at the edge of the paddock: the same row of shops and the same
## building lots, from boarded up with everyone leaving, through quiet and ordinary
## days and cranes, to a street party under a billboard of the lab's best kaiju.
## How many windows are lit and cars drive is the city's (see city.show_confidence).
## Which look it is comes from rules/city_hall.gd; all of this is only for show.
const Instances = preload("res://addons/hatchery/draw/instances.gd")
const Grounds = preload("res://scripts/presentation/kaiju/training_grounds.gd")
const Tracks = preload("res://scripts/presentation/kaiju/tracks.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Text = preload("res://scripts/core/text.gd")
const CAR = preload("res://shaders/car.gdshader")
const SHUTTERED: int = 0
const QUIET: int = 1
const ORDINARY: int = 2
const BUILDING: int = 3
const PARTY: int = 4
## Between two landmarks each.
const LOTS: Array[Vector3] = [Vector3(-14.8, 0, -24.2), Vector3(0, 0, -25.6), Vector3(14.8, 0, -24.2)]
const SHOPS: int = 13
## Beside the gate, below the landmarks behind it and clear of a boss's sign.
const BOARD := Vector3(-9.7, 0, -17.2)
const PAINTS: Array[Color] = [Color("c8553d"), Color("e0a83e"), Color("3f8f8a"), Color("7a5aa0"), Color("4d8a4a")]
const FLAGS: Array[Color] = [Color("ff5a5a"), Color("ffd24a"), Color("4ad0ff"), Color("7ee06a"), Color("ff8ad0")]

var _look: int = -1
var _star: String = ""
var _built: Node3D
var _jibs: Array[Node3D] = []
var _balloons: Array[Node3D] = []
var _time: float = 0.0
## Pictures the portrait maker fills, and the papers they are then shown on.
var _frames: Array[Array] = []
## A district's favourite and whom it remembers, on banners by its gate.
var _hung: Node3D
var _hung_for: String = ""


## Shows a look of the city, with the `star` (or null) on the billboard of a party.
## `portraits` makes the picture.
func show_look(look: int, star: RefCounted, portraits: Node) -> void:
	var named: String = "" if star == null or look != PARTY else str(star.id, star.genome.name, star.species())
	if look == _look and named == _star:
		return
	_look = look
	_star = named
	if _built != null:
		_built.queue_free()
	_jibs.clear()
	_balloons.clear()
	_built = Node3D.new()
	add_child(_built)
	_open_shops()
	for i in range(LOTS.size()):
		_fill_lot(LOTS[i], i)
	if look == SHUTTERED:
		_evacuate()
	if look == PARTY:
		_celebrate()
		if star != null:
			_raise_board(star, portraits)


func _process(delta: float) -> void:
	_time += delta
	for i in range(_jibs.size()):
		_jibs[i].rotation.y = 0.9 * sin(_time * 0.17 + i * 2.0) + i
	for i in range(_balloons.size()):
		_balloons[i].rotation.z = 0.12 * sin(_time * 0.9 + i * 1.3)
	_frames = _frames.filter(func(one: Array) -> bool: return is_instance_valid(one[0]))
	for one: Array in _frames:
		if one[0].texture != null and one[1].albedo_texture == null:
			one[1].albedo_texture = one[0].texture
			one[1].albedo_color = Color.WHITE


# --- the shops ---

static func _shop_at(index: int) -> Transform3D:
	var angle: float = lerpf(-0.86, 0.72, index / float(SHOPS - 1))
	return Transform3D(Basis(Vector3.UP, -angle), Vector3(sin(angle) * 23.4, 0, -cos(angle) * 23.4))


func _open_shops() -> void:
	for i in range(SHOPS):
		var shop := Node3D.new()
		shop.transform = _shop_at(i)
		_built.add_child(shop)
		var paint: Color = PAINTS[i % PAINTS.size()]
		var closed: bool = _look == SHUTTERED or (_look == QUIET and i % 2 == 0)
		var walls: Color = Color("8b8478").darkened(0.35 if closed else 0.0)
		Grounds._boxes(shop, walls, [[Vector3(0, 0.55, 0), Vector3(1.9, 1.1, 0.9)]])
		Grounds._boxes(shop, paint.darkened(0.45 if closed else 0.0), [[Vector3(0, 1.0, 0.47), Vector3(1.8, 0.26, 0.08)]])
		if closed:
			Grounds._boxes(shop, Color("5d6268"), [[Vector3(0, 0.44, 0.46), Vector3(1.6, 0.8, 0.05)]])
			if _look == SHUTTERED:
				_boards(shop)
			continue
		var glass := MeshInstance3D.new()
		var pane := BoxMesh.new()
		pane.size = Vector3(1.6, 0.66, 0.05)
		pane.material = Grounds.plain(Color("ffd98c") * (1.25 if _look >= BUILDING else 0.95), true)
		glass.mesh = pane
		glass.position = Vector3(0, 0.42, 0.46)
		shop.add_child(glass)
		Grounds._boxes(shop, walls.darkened(0.5), [[Vector3(-0.27, 0.42, 0.49), Vector3(0.06, 0.7, 0.05)], [Vector3(0.27, 0.42, 0.49), Vector3(0.06, 0.7, 0.05)]])
		for stripe in range(6):
			var cloth := MeshInstance3D.new()
			var strip := BoxMesh.new()
			strip.size = Vector3(0.31, 0.05, 0.62)
			strip.material = Grounds.plain(paint if stripe % 2 == 0 else Color("f4ead6"))
			cloth.mesh = strip
			cloth.position = Vector3(-0.775 + stripe * 0.31, 0.86, 0.74)
			cloth.rotation.x = 0.42
			shop.add_child(cloth)


## Planks nailed over the front, crosswise.
func _boards(shop: Node3D) -> void:
	for way: float in [0.42, -0.42]:
		var plank := MeshInstance3D.new()
		var wood := BoxMesh.new()
		wood.size = Vector3(1.75, 0.13, 0.05)
		wood.material = Grounds.plain(Color("c29a5e"))
		plank.mesh = wood
		plank.position = Vector3(0, 0.45, 0.52 + 0.02 * signf(way))
		plank.rotation.z = way
		shop.add_child(plank)


# --- the building lots ---

## Waste ground, then a tower going up under a crane, then the tower.
func _fill_lot(at: Vector3, index: int) -> void:
	var lot := Node3D.new()
	lot.position = at
	_built.add_child(lot)
	Grounds._boxes(lot, Color("6a5a48"), [[Vector3(0, 0.02, 0), Vector3(2.4, 0.04, 2.4)]])
	if _look < BUILDING:
		Grounds._boxes(lot, Color("7d7469"), [[Vector3(-0.5, 0.12, 0.2), Vector3(0.7, 0.24, 0.5), 0.4], [Vector3(0.5, 0.09, -0.3), Vector3(0.5, 0.18, 0.4), 1.1], [Vector3(0.3, 0.07, 0.7), Vector3(0.4, 0.14, 0.3), 2.0]])
		return
	var tall: float = [3.4, 2.7, 3.7][index]
	var done: bool = _look == PARTY
	var high: float = tall if done else tall * 0.6
	var floors: Array = []
	var bands: Array = []
	for i in range(int(high / 0.45)):
		floors.append([Vector3(0, 0.24 + i * 0.45, 0), Vector3(1.3, 0.3, 1.3)])
		bands.append([Vector3(0, 0.44 + i * 0.45, 0), Vector3(1.42, 0.13, 1.42)])
	Grounds._boxes(lot, Color("8fd8ea") if done else Color("9a9486"), floors)
	Grounds._boxes(lot, Color("f3efe4") if done else Color("c4bcaa"), bands)
	if done:
		return
	var poles: Array = []
	for x: float in [-0.85, 0.0, 0.85]:
		for z: float in [-0.85, 0.85]:
			poles.append([Vector3(x, high * 0.55, z), Vector3(0.06, high * 1.1, 0.06)])
	for i in range(1, int(high / 0.6) + 1):
		for z: float in [-0.85, 0.85]:
			poles.append([Vector3(0, i * 0.6, z), Vector3(1.8, 0.05, 0.05)])
		for x: float in [-0.85, 0.85]:
			poles.append([Vector3(x, i * 0.6, 0), Vector3(0.05, 0.05, 1.75)])
	Grounds._boxes(lot, Color("ffb52e"), poles)
	# Its crane, swinging about.
	var foot := Vector3(1.25, 0, 0.9)
	Grounds._boxes(lot, Color("ffcf3a"), [[foot + Vector3(0, tall * 0.5, 0), Vector3(0.17, tall, 0.17)]])
	var jib := Node3D.new()
	jib.position = foot + Vector3(0, tall, 0)
	lot.add_child(jib)
	_jibs.append(jib)
	Grounds._boxes(jib, Color("ffcf3a"), [[Vector3(-0.75, 0.05, 0), Vector3(3.3, 0.14, 0.14)], [Vector3(0, 0.3, 0), Vector3(0.12, 0.5, 0.12)]])
	Grounds._boxes(jib, Color("5a5f66"), [[Vector3(0.75, -0.08, 0), Vector3(0.45, 0.32, 0.3)], [Vector3(-2.0, -0.45, 0), Vector3(0.025, 0.9, 0.025)]])
	Grounds._boxes(jib, Color("c8553d"), [[Vector3(-2.0, -1.0, 0), Vector3(0.5, 0.22, 0.3)]])


# --- leaving ---

## Two lanes out of the city, both the same way, everything on the roof.
func _evacuate() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.1, 0.09, 0.2)
	var paint := ShaderMaterial.new()
	paint.shader = CAR
	box.material = paint
	var bag := BoxMesh.new()
	bag.size = Vector3(0.075, 0.05, 0.12)
	bag.material = paint
	var big: float = 3.0
	for mesh: BoxMesh in [box, bag]:
		var places: Array[Transform3D] = []
		var paints := PackedColorArray()
		var drives := PackedColorArray()
		for i in range(40):
			var lane: float = -1.0 if i % 2 == 0 else 1.0
			var up: float = 0.15 if mesh == box else 0.36
			places.append(Transform3D(Basis(Vector3.UP, PI / 2.0 * lane).scaled(Vector3.ONE * big), Vector3(0, up, -21.2 - 0.55 * lane)))
			paints.append(Color.from_hsv(fposmod(i * 0.37, 1.0), 0.5, 0.75) if mesh == box else Color("8a6a48"))
			drives.append(Color(fposmod((i / 2) / 20.0 + 0.013 * (i % 3), 1.0), 0.22, 30.0 / big, 0))
		var node: MultiMeshInstance3D = Instances.build(mesh, places, paints, drives)
		node.custom_aabb = AABB(Vector3(-40, -1, -40), Vector3(80, 3, 80))
		_built.add_child(node)


# --- the party ---

func _celebrate() -> void:
	var poles: Array = []
	for i in range(SHOPS - 1):
		var from: Vector3 = _shop_at(i) * Vector3(0, 1.75, 0.8)
		var to: Vector3 = _shop_at(i + 1) * Vector3(0, 1.75, 0.8)
		poles.append([Vector3(from.x, 0.9, from.z), Vector3(0.07, 1.8, 0.07)])
		for flag in range(7):
			var share: float = (flag + 0.5) / 7.0
			var cloth := MeshInstance3D.new()
			var shape := PrismMesh.new()
			shape.size = Vector3(0.32, 0.36, 0.03)
			shape.material = Grounds.plain(FLAGS[(i + flag) % FLAGS.size()], true)
			cloth.mesh = shape
			cloth.position = from.lerp(to, share) - Vector3(0, 0.22 + 0.4 * sin(share * PI), 0)
			cloth.rotation = Vector3(0, _shop_at(i).basis.get_euler().y, PI)
			_built.add_child(cloth)
		if i % 2 == 0:
			_let_up_balloon(from + Vector3(0.6, -1.7, 0.3), i)
	Grounds._boxes(_built, Color("e8e2d2"), poles)
	_throw_paper(_built, Vector3(0, 5.0, -20.5), Vector3(18.0, 0.6, 2.5), 140)


static func _throw_paper(onto: Node3D, at: Vector3, room: Vector3, count: int) -> void:
	var paper: CPUParticles3D = Tracks.dust(count)
	paper.one_shot = false
	paper.explosiveness = 0.0
	paper.lifetime = 6.0
	paper.preprocess = 6.0
	paper.position = at
	paper.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	paper.emission_box_extents = room
	paper.direction = Vector3(0.2, -1, 0)
	paper.initial_velocity_min = 0.5
	paper.initial_velocity_max = 0.9
	paper.damping_min = 0.0
	paper.damping_max = 0.0
	paper.gravity = Vector3(0.05, -0.05, 0)
	paper.scale_amount_min = 0.16
	paper.scale_amount_max = 0.3
	var fade := Gradient.new()
	fade.colors = [Color.WHITE, Color(1, 1, 1, 0.8)]
	paper.color_ramp = fade
	var many := Gradient.new()
	many.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	many.offsets = [0.0, 0.2, 0.4, 0.6, 0.8]
	many.colors = FLAGS
	paper.color_initial_ramp = many
	onto.add_child(paper)
	paper.emitting = true


func _let_up_balloon(at: Vector3, index: int) -> void:
	var string := Node3D.new()
	string.position = at
	_built.add_child(string)
	_balloons.append(string)
	var high: float = 2.9 + 0.5 * (index % 3)
	Grounds._boxes(string, Color("e8e2d2"), [[Vector3(0, high * 0.5, 0), Vector3(0.025, high, 0.025)]])
	var skin: StandardMaterial3D = Grounds.plain(FLAGS[index / 2 % FLAGS.size()])
	skin.roughness = 0.3
	Grounds._balls(string, skin, [[Vector3(0, high + 0.4, 0), Vector3(0.75, 0.92, 0.75)]], 16)


## The lab's best, larger than life.
func _raise_board(star: RefCounted, portraits: Node) -> void:
	var board := Node3D.new()
	board.position = BOARD
	board.rotation.y = 0.12
	_built.add_child(board)
	Grounds._boxes(board, Color("4a4f58"), [[Vector3(-1.9, 0.5, -0.1), Vector3(0.18, 1.0, 0.18)], [Vector3(1.9, 0.5, -0.1), Vector3(0.18, 1.0, 0.18)]])
	Grounds._boxes(board, Color("ffd24a"), [[Vector3(0, 2.05, -0.08), Vector3(5.9, 2.5, 0.14)]])
	Grounds._boxes(board, Color("1d3a55"), [[Vector3(0, 2.05, 0.0), Vector3(5.65, 2.25, 0.1)]])
	_portray(star, board, Vector3(-1.65, 2.05, 0.07), 2.2, portraits)
	_write(board, star.genome.name, Vector3(1.1, 2.6, 0.08), 0.86, Style.palette.accent, 3.1)
	_write(board, Text.label("hall_star"), Vector3(1.1, 1.65, 0.08), 0.52, Color("f4ead6"), 3.1)


## Its picture, once it is made, on a clear square.
func _portray(kaiju: RefCounted, onto: Node3D, at: Vector3, wide: float, portraits: Node) -> void:
	var picture := TextureRect.new()
	picture.hide()
	onto.add_child(picture)
	var paper: StandardMaterial3D = Grounds.plain(Color(1, 1, 1, 0), true)
	paper.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_frames.append([picture, paper])
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * wide
	quad.material = paper
	var face := MeshInstance3D.new()
	face.mesh = quad
	face.position = at
	onto.add_child(face)
	portraits.ask(kaiju, picture)


# --- a district's own ---

## Hangs a cloth for each of `banners` (see favourites.banners) by the Night
## Market's gate. They are the market's, whatever the city thinks of the lab.
func show_banners(banners: Array[Dictionary], portraits: Node) -> void:
	var now: String = str(banners.map(func(one: Dictionary) -> Array: return [one.kaiju.id, one.kaiju.genome.name, one.kaiju.species(), one.kaiju.growth, one.memorial, one.lantern, one.party]))
	if now == _hung_for:
		return
	_hung_for = now
	if _hung != null:
		_hung.queue_free()
	_hung = Node3D.new()
	add_child(_hung)
	for one: Dictionary in banners:
		_hang(one, Vector3(12.3, 0, -16.9) if one.memorial else Vector3(8.6, 0, -17.2), 0.78 if one.memorial else 1.0, portraits)
		if one.party:
			_light_up()


func _hang(one: Dictionary, at: Vector3, size: float, portraits: Node) -> void:
	var stand := Node3D.new()
	stand.position = at
	stand.rotation.y = -0.2
	stand.scale = Vector3.ONE * size
	_hung.add_child(stand)
	var wood := Color("8a2f2a")
	Grounds._boxes(stand, wood, [[Vector3(-1.55, 2.1, -0.08), Vector3(0.14, 4.2, 0.14)], [Vector3(1.55, 2.1, -0.08), Vector3(0.14, 4.2, 0.14)], [Vector3(0, 4.15, -0.08), Vector3(3.6, 0.16, 0.18)]])
	Grounds._boxes(stand, Color("e8b84a"), [[Vector3(0, 2.4, -0.05), Vector3(2.8, 3.3, 0.05)]])
	Grounds._boxes(stand, Color("4a3a5e") if one.memorial else Color("6b2f66"), [[Vector3(0, 2.4, 0.0), Vector3(2.6, 3.1, 0.05)]])
	_portray(one.kaiju, stand, Vector3(0, 2.75, 0.05), 2.3, portraits)
	_write(stand, one.kaiju.genome.name, Vector3(0, 1.25, 0.06), 0.6, Color("ffe2a0"), 2.4)
	if one.memorial:
		# A ribbon across a corner, and a candle at its foot.
		var ribbon := MeshInstance3D.new()
		var cloth := BoxMesh.new()
		cloth.size = Vector3(1.5, 0.26, 0.03)
		cloth.material = Grounds.plain(Color("e8b84a") if one.get("honoured", false) else Color("14121a"))
		ribbon.mesh = cloth
		ribbon.position = Vector3(0.95, 3.6, 0.09)
		ribbon.rotation.z = -0.78
		stand.add_child(ribbon)
		Grounds._boxes(stand, Color("f4ead6"), [[Vector3(-0.5, 0.25, 0.3), Vector3(0.2, 0.5, 0.2)], [Vector3(0.1, 0.18, 0.4), Vector3(0.2, 0.36, 0.2)]])
		Grounds._balls(stand, Grounds.plain(Color("ffc04a"), true), [[Vector3(-0.5, 0.62, 0.3), Vector3(0.16, 0.26, 0.16)], [Vector3(0.1, 0.48, 0.4), Vector3(0.16, 0.26, 0.16)]], 8)
	if one.lantern:
		for side: float in [-1.0, 1.0]:
			_lantern(stand, Vector3(side * 1.95, 3.55, 0.05), 0.55, Color("ff8a3c"))


func _lantern(onto: Node3D, at: Vector3, wide: float, colour: Color) -> void:
	Grounds._balls(onto, Grounds.plain(colour, true), [[at, Vector3(wide, wide * 1.2, wide)]], 12)
	Grounds._boxes(onto, Color("2a2030"), [[at + Vector3(0, wide * 0.6, 0), Vector3(wide * 0.5, wide * 0.14, wide * 0.5)], [at - Vector3(0, wide * 0.6, 0), Vector3(wide * 0.5, wide * 0.14, wide * 0.5)]])


## The night of the festival: strings of lanterns over the market, and paper in the air.
func _light_up() -> void:
	for line in range(3):
		for i in range(9):
			var share: float = i / 8.0
			var at := Vector3(4.6 + share * 12.0, 5.4 + line * 0.9 - 1.3 * sin(share * PI), -19.0 - line * 1.6)
			_lantern(_hung, at, 0.5, [Color("ff8a3c"), Color("ff5a4a"), Color("ffc04a")][(i + line) % 3])
	_throw_paper(_hung, Vector3(10.0, 6.5, -18.0), Vector3(6.5, 0.6, 2.0), 90)


## Never wider than `most`.
static func _write(onto: Node3D, text: String, at: Vector3, tall: float, colour: Color, most: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = Style.BOLD
	label.font_size = 96
	label.outline_size = 0
	label.modulate = colour
	label.shaded = false
	label.position = at
	var wide: float = 1.0
	for line: String in text.split("\n"):
		wide = maxf(wide, Style.BOLD.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x)
	label.pixel_size = minf(tall / 96.0, most / wide)
	onto.add_child(label)
