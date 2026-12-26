extends Node3D
## Something the city wants gone, made of loose pieces that wait for the crew's
## three blows. Every piece knows beforehand what each blow does to it: fly off,
## tip over a hinge, fold into another shape or drop as what held it goes. Which
## way is fixed by the target's own seed, so a job always looks the same.
## Nothing here touches the game.
const TARGET = preload("res://shaders/target.gdshader")
const WATER = preload("res://shaders/water.gdshader")
const Tracks = preload("res://scripts/presentation/kaiju/tracks.gd")
const PLAIN: int = 0
const GLASS: int = 1
const BRICK: int = 2
const PLANK: int = 3
const CONCRETE: int = 4
const PLATE: int = 5
const CLOTH: int = 6
const BLOWS: int = 3
const GRAVITY: float = 9.0

## How big it stands: bigger crews get bigger targets.
var unit: float = 1.0
## Where the three blows land: {at (on the target's edge), way (the direction
## the kaiju faces)}. With `stays` nobody changes places between two blows.
var places: Array[Dictionary] = []
var stays: bool = false
## What the camera must take in at least, and how it looks at it.
var room := AABB(Vector3(-3, 0, -2), Vector3(6, 3, 4))
var tilt: float = 0.3
var turn: float = 0.0
## The district's landmark behind it, and how large.
var landmark_at := Vector3(5.5, 0, -12.0)
var landmark_size: float = 1.5
var mood: String = "morning"
## Ground kept free of other buildings, on the x and z axes.
var clearing := Vector2(9.0, 7.0)
## Whether that ground is a rectangle, as a basin is, and not an oval.
var square: bool = false
## The height that fallen pieces come to rest at.
var ground: float = 0.0
## What flies up where a blow lands.
var dust: Color = Color(0.62, 0.55, 0.46)
var rng := RandomNumberGenerator.new()
## {node, at, turned, size, moves, on (index of the move under way), from}
var pieces: Array[Dictionary] = []
## Seconds since each blow landed; below 0 it has not.
var since: Array[float] = [-1.0, -1.0, -1.0]
var _materials: Dictionary = {}
var _meshes: Dictionary = {}


## Fills it with pieces; each target has its own.
func build() -> void:
	pass


## What only happens on a blow, beside its pieces.
func on_blow(_blow: int) -> void:
	pass


## Each frame, for what flows or grows.
func live(_delta: float) -> void:
	pass


func hit(blow: int) -> void:
	since[blow] = 0.0
	on_blow(blow)


func _process(delta: float) -> void:
	for i in range(BLOWS):
		if since[i] >= 0.0:
			since[i] += delta
	for piece in pieces:
		_move(piece)
	live(delta)


# --- making it ---

func paint(colour: Color, kind: int = PLAIN, second: Color = Color("2a2c33"), grain: float = 1.0, glow: float = 0.0) -> ShaderMaterial:
	var key: Array = [colour, kind, second, grain, glow]
	if not _materials.has(key):
		var made := ShaderMaterial.new()
		made.shader = TARGET
		made.set_shader_parameter("kind", kind)
		made.set_shader_parameter("colour", colour)
		made.set_shader_parameter("second", second)
		made.set_shader_parameter("grain", grain)
		made.set_shader_parameter("glow", glow)
		made.set_shader_parameter("unit", unit)
		_materials[key] = made
	return _materials[key]


func water(at: Vector3, size: Vector3, flow: Vector2 = Vector2(0.12, 0.05), deep: Color = Color("0a2c39"), shape: String = "box") -> MeshInstance3D:
	var made := ShaderMaterial.new()
	made.shader = WATER
	made.set_shader_parameter("flow", flow)
	made.set_shader_parameter("deep", deep)
	made.set_shader_parameter("grain", unit)
	var node: MeshInstance3D = _add(shape, at, size, made, Quaternion.IDENTITY)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Something that stays where it is.
func fixed(shape: String, at: Vector3, size: Vector3, material: Material, turned: Quaternion = Quaternion.IDENTITY) -> MeshInstance3D:
	return _add(shape, at, size, material, turned)


## Something that comes down. Returns the piece, for the functions below.
func loose(shape: String, at: Vector3, size: Vector3, material: Material, turned: Quaternion = Quaternion.IDENTITY) -> Dictionary:
	var piece: Dictionary = {"node": _add(shape, at, size, material, turned), "at": at, "turned": turned, "size": size, "moves": [], "on": -1}
	pieces.append(piece)
	return piece


func _add(shape: String, at: Vector3, size: Vector3, material: Material, turned: Quaternion) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _shape(shape)
	node.material_override = material
	if material is ShaderMaterial and material.shader == TARGET:
		node.set_instance_shader_parameter("own", fmod(get_child_count() * 0.37, 1.0))
	node.transform = Transform3D(Basis(turned).scaled_local(size), at)
	add_child(node)
	return node


func _shape(id: String) -> Mesh:
	if not _meshes.has(id):
		var mesh: Mesh
		match id:
			"tube", "cone":
				mesh = CylinderMesh.new()
				mesh.top_radius = 0.5 if id == "tube" else 0.0
				mesh.bottom_radius = 0.5
				mesh.height = 1.0
				mesh.radial_segments = 14
				mesh.rings = 1
			"ball":
				mesh = SphereMesh.new()
				mesh.radius = 0.5
				mesh.height = 1.0
				mesh.radial_segments = 14
				mesh.rings = 7
			"roof":
				mesh = PrismMesh.new()
			_:
				mesh = BoxMesh.new()
		_meshes[id] = mesh
	return _meshes[id]


func words(text: String, at: Vector3, size: float, colour: Color, onto: Node3D = self) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = preload("res://assets/fonts/barlow/Barlow-Bold.ttf")
	label.font_size = 96
	label.pixel_size = size / 96.0
	label.modulate = colour
	label.outline_size = 0
	label.shaded = true
	label.double_sided = false
	label.position = at
	onto.add_child(label)
	return label


# --- what a blow does to a piece ---

## Flies off along `push` (units a second), tumbling, and comes to rest flat.
func throw(piece: Dictionary, blow: int, delay: float, push: Vector3, pile: float = 0.0) -> void:
	piece.moves.append({"kind": "throw", "blow": blow, "delay": delay, "push": push, "pile": pile, "yaw": rng.randf() * TAU,
		"tip": Vector2(rng.randf_range(-0.16, 0.16), rng.randf_range(-0.16, 0.16)), "spin": rng.randi_range(0, 1)})


## Tips over a line through `pivot`, faster and faster, and shudders to a stop.
func tip(piece: Dictionary, blow: int, delay: float, pivot: Vector3, axis: Vector3, angle: float, seconds: float = 0.7) -> void:
	piece.moves.append({"kind": "tip", "blow": blow, "delay": delay, "pivot": pivot, "axis": axis.normalized(), "angle": angle, "seconds": seconds})


## Bends, folds or slides into another place and shape.
func fold(piece: Dictionary, blow: int, delay: float, at: Vector3, turned: Quaternion, seconds: float = 0.35, size: Vector3 = Vector3.ZERO) -> void:
	piece.moves.append({"kind": "fold", "blow": blow, "delay": delay, "at": at, "turned": turned, "seconds": seconds, "size": piece.size if size == Vector3.ZERO else size})


## What held it up is gone: straight down by this much.
func drop(piece: Dictionary, blow: int, delay: float, by: float) -> void:
	piece.moves.append({"kind": "drop", "blow": blow, "delay": delay, "by": by, "seconds": sqrt(2.0 * by / GRAVITY)})


func _move(piece: Dictionary) -> void:
	var last: int = piece.on
	for i in range(maxi(last, 0), piece.moves.size()):
		var move: Dictionary = piece.moves[i]
		if since[move.blow] < 0.0 or since[move.blow] < move.delay:
			break
		if i > piece.on:
			if piece.on >= 0:
				_pose(piece, piece.moves[piece.on], INF)
			piece.on = i
			_start(piece, move)
	if piece.on < 0 or piece.get("still", -1) == piece.on:
		return
	var now: Dictionary = piece.moves[piece.on]
	if _pose(piece, now, since[now.blow] - now.delay):
		piece["still"] = piece.on


func _start(piece: Dictionary, move: Dictionary) -> void:
	move["from"] = piece.at
	move["was"] = piece.turned
	move["wide"] = piece.size
	if move.kind == "throw":
		# Its thinnest side ends up below.
		var size: Vector3 = piece.size
		var flat := Quaternion.IDENTITY
		var thin: float = size.y
		if size.x < size.y and size.x <= size.z:
			flat = Quaternion(Vector3.FORWARD, PI / 2.0)
			thin = size.x
		elif size.z < size.y and size.z < size.x:
			flat = Quaternion(Vector3.RIGHT, PI / 2.0)
			thin = size.z
		move["rest"] = Quaternion.from_euler(Vector3(move.tip.x, 0, move.tip.y)) * Quaternion(Vector3.UP, move.yaw) * flat
		move["floor"] = minf(ground + thin * 0.5 + move.pile, piece.at.y)
		var high: float = piece.at.y - move.floor
		move["lands"] = maxf((move.push.y + sqrt(move.push.y * move.push.y + 2.0 * GRAVITY * high)) / GRAVITY, 0.08)


## Puts it where it is this long into a move. True once it will not move again.
func _pose(piece: Dictionary, move: Dictionary, time: float) -> bool:
	var over: bool = false
	match move.kind:
		"throw":
			var part: float = minf(time / move.lands, 1.0)
			var t: float = minf(time, move.lands)
			piece.at = move.from + move.push * t - Vector3(0, 0.5 * GRAVITY * t * t, 0)
			piece.turned = (Quaternion(Vector3(move.push.z, 0.3, -move.push.x).normalized(), TAU * move.spin * part) * move.was.slerp(move.rest, part)).normalized()
			var after: float = time - move.lands
			if after >= 0.0:
				# One low bounce, sliding on a little.
				var hop: float = minf(after / 0.24, 1.0)
				piece.at.y = move.floor + 0.22 * hop * (1.0 - hop) * minf(move.lands, 1.0)
				piece.at += Vector3(move.push.x, 0, move.push.z) * 0.09 * (1.0 - (1.0 - hop) * (1.0 - hop))
				piece.turned = move.rest
				over = hop >= 1.0
		"tip":
			var part: float = minf(time / move.seconds, 1.0)
			var after: float = maxf(time - move.seconds, 0.0)
			var swing: float = part * part - 0.05 * sin(minf(after * 14.0, PI)) * float(after > 0.0)
			var by := Quaternion(move.axis, move.angle * swing)
			piece.at = move.pivot + by * (move.from - move.pivot)
			piece.turned = (by * move.was).normalized()
			over = after > 0.25
		"fold":
			var part: float = clampf(time / move.seconds, 0.0, 1.0)
			var eased: float = 1.0 - pow(1.0 - part, 3.0)
			piece.at = (move.from as Vector3).lerp(move.at, eased)
			piece.turned = (move.was as Quaternion).slerp(move.turned, eased)
			piece.size = (move.wide as Vector3).lerp(move.size, eased)
			over = part >= 1.0
		"drop":
			var part: float = minf(time / move.seconds, 1.0)
			piece.at = move.from - Vector3(0, move.by * part * part, 0)
			over = part >= 1.0
	piece.node.transform = Transform3D(Basis(piece.turned).scaled_local(piece.size), piece.at)
	return over
