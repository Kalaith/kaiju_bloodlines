extends Node3D
## The paddock's floor plan: a training ground in each corner, a giant bed in
## the middle, the gate to the city behind, and the fence around it all. It says where each kaiju belongs
## and which place is under a point, and lights places up while one is dragged.
const Machines = preload("res://scripts/rules/machines.gd")
const REST: String = "rest"
const CITY: String = "city"
## Where a visitor waits, off to the side of the bed.
const WILD: String = "wild"
## Standing watch, outside the front fence.
const WATCH: String = "watch"
## How far the watch reaches out in front of the fence, in patches.
const FRONT: float = 1.0
## Where the lab's own machines stand in front of the fence, in patches from the
## middle, clear of the watch.
const LAB: Dictionary = {"scales": -2.05, "meter": -2.75, "scanner": 2.2, "scanner2": 2.85}
## Which corner each ground is in: x left to right, z back to front.
const CORNERS: Dictionary = {"power": Vector2(-1, -1), "guard": Vector2(1, -1), "reflex": Vector2(-1, 1), "endurance": Vector2(1, 1)}
const EARTH: Dictionary = {"power": Color("4a3a30"), "guard": Color("3d4150"), "reflex": Color("7a4a2e"), "endurance": Color("2a3524")}
## How square the fence is: 2 is an ellipse, more fills out the corners.
const SQUARE: float = 4.0

## Half the paddock's width and depth.
var half := Vector2(8, 5)
## job -> {at, half, material}
var spots: Dictionary = {}
var _patch: float = 0.0
var _resting: int = -1
var _built: Node3D
## Machine id -> the machine standing on its ground.
var _machines: Dictionary = {}


## Lays everything out for kaiju needing `patch` of room each, `resting` of
## them in the middle. Rebuilt only when that changes.
func arrange(patch: float, resting: int) -> void:
	var rows: int = _rows(resting)
	if is_equal_approx(patch, _patch) and _resting != -1 and rows == _rows(_resting):
		_resting = resting
		return
	_patch = patch
	_resting = resting
	if _built != null:
		_built.queue_free()
	_built = Node3D.new()
	_machines.clear()
	add_child(_built)
	var extra: float = (rows - 1) * 0.5
	half = Vector2(3.55, 2.1 + extra) * patch
	_build_fence()
	spots.clear()
	for job: String in CORNERS:
		var corner: Vector2 = CORNERS[job]
		var at := Vector3(corner.x * 2.28 * patch, 0, corner.y * (0.98 + extra * 0.6) * patch)
		_add_spot(job, at, Vector2(0.98, 0.72) * patch, EARTH[job])
		var props := Node3D.new()
		props.position = at
		props.scale = Vector3.ONE * patch
		_built.add_child(props)
		call("_furnish_" + job, props)
	_make_bed(Vector3(0, 0, 0.42 * patch), Vector2(1.16, 0.12 + rows * 0.49) * patch)
	_add_spot(CITY, Vector3(0, 0, -(1.5 + extra) * patch), Vector2(1.14, 0.46) * patch, Color("4a3550"))
	_add_spot(WATCH, Vector3(0, 0, half.y + 0.46 * patch), Vector2(1.5, 0.38) * patch, Color("5a4a38"))
	_build_stakes()
	_boxes(_built, Color("8d8798"), [[Vector3(-0.62 * patch, 0.95, -half.y), Vector3(0.3, 1.9, 0.3)], [Vector3(0.62 * patch, 0.95, -half.y), Vector3(0.3, 1.9, 0.3)]])
	_boxes(_built, Color("c9a45c"), [[Vector3(0, 1.8, -half.y), Vector3(1.24 * patch + 0.7, 0.16, 0.2)]])


## Puts these machines on their grounds, where they are not there yet.
func equip(owned: Array[String]) -> void:
	for id: String in owned:
		if _machines.has(id):
			continue
		var machine: Node3D = load("res://scripts/presentation/kaiju/ground_machine.gd").new(id)
		if Machines.one(id).has("ground"):
			machine.position = spots[Machines.one(id).ground].at
		else:
			machine.position = Vector3(LAB[id] * _patch, 0, half.y + 0.42 * _patch)
		machine.scale = Vector3.ONE * _patch
		_built.add_child(machine)
		_machines[id] = machine


func _columns(resting: int) -> int:
	return 3 if resting <= 9 else 4


func _rows(resting: int) -> int:
	return maxi(ceili(float(resting) / _columns(resting)), 1)


## Where the kaiju that is `index` of `count` in a place stands.
func stand(job: String, index: int, count: int) -> Vector3:
	if job == WILD:
		return Vector3(0.95 * _patch, 0, half.y - 0.74 * _patch)
	if spots.has(job) and job != REST:
		var across: float = (index - (count - 1) * 0.5) * (0.76 if job == CITY else 0.96)
		return spots[job].at + Vector3(across, 0, -0.04) * _patch
	var columns: int = _columns(count)
	var row: int = index / columns
	var in_row: int = mini(columns, count - row * columns)
	var step: float = 0.86 if columns == 3 else 0.68
	return Vector3((index % columns - (in_row - 1) * 0.5) * step, 0, ((_rows(count) - 1) * 0.5 - row) * 0.98 + 0.42) * _patch


## The place at a point on the ground: a job, or "" outside the fence.
func place_at(point: Vector3) -> String:
	for job: String in spots:
		var away: Vector3 = (point - spots[job].at).abs()
		if away.x <= spots[job].half.x and away.z <= spots[job].half.y:
			return job
	var out: float = pow(absf(point.x) / half.x, SQUARE) + pow(absf(point.z) / half.y, SQUARE)
	return REST if out <= 1.0 else ""


## Where the nest is: at the front, between the bone and a visitor.
func nest_at() -> Vector3:
	return Vector3(0, 0, half.y - 0.56 * _patch)


## The near edge of a place, where its sign goes. The bed's is off to one
## side, as the nest is in front of it.
func sign_at(job: String) -> Vector3:
	if job == REST:
		return spots[job].at + Vector3(-0.78 * _patch, 0, spots[job].half.y + 0.17 * _patch)
	return spots[job].at + Vector3(0, 0, spots[job].half.y * 1.04)


## Lights a place up in a colour, or puts it back without one.
func glow(job: String, colour: Variant = null) -> void:
	var material: StandardMaterial3D = spots[job].material
	material.albedo_color = spots[job].colour if colour == null else (spots[job].colour as Color).lerp(colour, 0.55)


func _add_spot(job: String, at: Vector3, size: Vector2, colour: Color) -> void:
	var pad := MeshInstance3D.new()
	var material: StandardMaterial3D = plain(colour)
	pad.mesh = _floor(size, material)
	pad.position = at + Vector3(0, 0.025, 0)
	_built.add_child(pad)
	spots[job] = {"at": at, "half": size, "material": material, "colour": colour}


static func plain(colour: Color, unshaded: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 1.0
	if unshaded:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


## A point on the rounded outline of a place, `share` of the way round.
static func _outline(size: Vector2, share: float) -> Vector3:
	var x: float = sin(share * TAU)
	var z: float = cos(share * TAU)
	return Vector3(signf(x) * pow(absf(x), 2.0 / SQUARE) * size.x, 0, signf(z) * pow(absf(z), 2.0 / SQUARE) * size.y)


static func _floor(size: Vector2, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for i in range(96):
		tool.add_vertex(Vector3.ZERO)
		tool.add_vertex(_outline(size, (i + 1) / 96.0))
		tool.add_vertex(_outline(size, i / 96.0))
	var mesh: ArrayMesh = tool.commit()
	mesh.surface_set_material(0, material)
	return mesh


## A row of sharpened stakes leaning out at whoever comes, too low to hide
## the ones behind it.
func _build_stakes() -> void:
	var stake := CylinderMesh.new()
	stake.top_radius = 0.0
	stake.bottom_radius = 0.05
	stake.height = 0.42
	stake.radial_segments = 6
	stake.material = plain(Color("a07c4c"))
	var places: Array[Transform3D] = []
	for i in range(23):
		var along: float = (i / 22.0 - 0.5) * 2.0
		var bend: float = 1.0 - pow(absf(along), 3.0) * 0.35
		var lean := Basis(Vector3.RIGHT, 0.2) * Basis(Vector3.BACK, 0.16 * sin(i * 2.3))
		places.append(Transform3D(lean.scaled(Vector3.ONE * _patch), Vector3(along * 1.62, 0.14, 0.0) * _patch + Vector3(0, 0, half.y + 0.95 * bend * _patch)))
	_built.add_child(many(stake, places))


# --- the fence ---

func _build_fence() -> void:
	var grass := MeshInstance3D.new()
	grass.mesh = _floor(half, plain(Color("4c6b45")))
	grass.position.y = 0.01
	_built.add_child(grass)
	var post := BoxMesh.new()
	post.size = Vector3(0.14, 0.8, 0.14)
	post.material = plain(Color("8d8798"))
	var rail := BoxMesh.new()
	rail.size = Vector3(1.0, 0.05, 0.05)
	rail.material = plain(Color("c9a45c"))
	var corners: Array[Vector3] = _even_steps(1.1)
	var posts: Array[Transform3D] = []
	var rails: Array[Transform3D] = []
	for i in range(corners.size()):
		var from: Vector3 = corners[i]
		var to: Vector3 = corners[(i + 1) % corners.size()]
		var way: Vector3 = to - from
		# The gate stands open.
		var middle: Vector3 = (from + to) * 0.5
		if middle.z < 0.0 and absf(middle.x) < 0.62 * _patch:
			continue
		# So does the front, where the watch stands.
		if middle.z > 0.0 and absf(middle.x) < 0.8 * _patch:
			continue
		posts.append(Transform3D(Basis(), from + Vector3(0, 0.4, 0)))
		var along := Basis(Vector3.UP, atan2(-way.z, way.x)).scaled_local(Vector3(way.length(), 1, 1))
		for high: float in [0.35, 0.65]:
			rails.append(Transform3D(along, (from + to) * 0.5 + Vector3(0, high, 0)))
	_built.add_child(many(post, posts))
	_built.add_child(many(rail, rails))


## Points about `gap` apart along the fence.
func _even_steps(gap: float) -> Array[Vector3]:
	var length: float = 0.0
	for i in range(4000):
		length += _outline(half, i / 4000.0).distance_to(_outline(half, (i + 1) / 4000.0))
	var step: float = length / roundi(length / gap)
	var found: Array[Vector3] = []
	var walked: float = 0.0
	for i in range(4000):
		if walked >= found.size() * step - 0.001 and (found.size() + 0.5) * step < length:
			found.append(_outline(half, i / 4000.0))
		walked += _outline(half, i / 4000.0).distance_to(_outline(half, (i + 1) / 4000.0))
	return found


static func many(mesh: Mesh, places: Array[Transform3D]) -> MultiMeshInstance3D:
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.mesh = mesh
	all.instance_count = places.size()
	for i in range(places.size()):
		all.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = all
	return node


# --- the bed ---

## A dog bed for kaiju: a cushion, a fat rim that dips at the front to step
## over, and a bone to chew.
func _make_bed(at: Vector3, size: Vector2) -> void:
	_add_spot(REST, at, size, Color("7a5560"))
	var rim := MeshInstance3D.new()
	rim.mesh = _rim(size, 0.13 * _patch, plain(Color("35507a")))
	rim.position = at
	_built.add_child(rim)
	var bone := Node3D.new()
	bone.position = Vector3(-1.0 * _patch, 0, half.y - 0.44 * _patch)
	bone.rotation.y = 0.35
	bone.scale = Vector3.ONE * _patch
	_built.add_child(bone)
	var ivory: StandardMaterial3D = plain(Color("cfc4a8"))
	_boxes(bone, Color("cfc4a8"), [[Vector3(0, 0.05, 0), Vector3(0.36, 0.07, 0.08)]])
	_balls(bone, ivory, [[Vector3(-0.19, 0.05, -0.05), Vector3.ONE * 0.12], [Vector3(-0.19, 0.05, 0.05), Vector3.ONE * 0.12],
		[Vector3(0.19, 0.05, -0.05), Vector3.ONE * 0.12], [Vector3(0.19, 0.05, 0.05), Vector3.ONE * 0.12]], 14)


## A tube round the outline of a place, flattened at the middle of the front.
static func _rim(size: Vector2, thick: float, material: Material) -> ArrayMesh:
	var around: int = 128
	var facets: int = 10
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(around + 1):
		var on: Vector3 = _outline(size, i / float(around))
		var along: Vector3 = (_outline(size, (i + 0.5) / around) - _outline(size, (i - 0.5) / around)).normalized()
		var out: Vector3 = Vector3.UP.cross(along)
		var dip: float = 1.0 - 0.72 * (1.0 - smoothstep(0.3, 0.55, absf(on.x) / size.x)) * (1.0 if on.z > 0.0 else 0.0)
		for k in range(facets + 1):
			var angle: float = TAU * k / facets
			tool.set_normal((out * cos(angle) + Vector3.UP * sin(angle)).normalized())
			tool.add_vertex(on + out * cos(angle) * thick + Vector3.UP * (sin(angle) + 0.75) * thick * dip)
	for i in range(around):
		for k in range(facets):
			var a: int = i * (facets + 1) + k
			var b: int = a + facets + 1
			for corner: int in [a, b, a + 1, b, b + 1, a + 1]:
				tool.add_index(corner)
	var mesh: ArrayMesh = tool.commit()
	mesh.surface_set_material(0, material)
	return mesh


# --- what stands on each ground, in patches ---

static func _boxes(into: Node3D, colour: Color, boxes: Array) -> void:
	var box := BoxMesh.new()
	box.material = plain(colour)
	var places: Array[Transform3D] = []
	for one: Array in boxes:
		places.append(Transform3D(Basis(Vector3.UP, one[2] if one.size() > 2 else 0.0).scaled_local(one[1]), one[0]))
	into.add_child(many(box, places))


static func _balls(into: Node3D, material: Material, balls: Array, facets: int = 7) -> void:
	var ball := SphereMesh.new()
	ball.radial_segments = facets
	ball.rings = 4
	ball.material = material
	var places: Array[Transform3D] = []
	for one: Array in balls:
		places.append(Transform3D(Basis(Vector3(0.3, 1, 0.2).normalized(), one[0].x * 9.0).scaled_local(one[1]), one[0]))
	into.add_child(many(ball, places))


## Boulders to smash, some already in pieces.
func _furnish_power(into: Node3D) -> void:
	_balls(into, plain(Color("6f655b")), [
		[Vector3(-0.72, 0.16, -0.5), Vector3(0.5, 0.46, 0.44)], [Vector3(-0.3, 0.12, -0.6), Vector3(0.36, 0.32, 0.34)],
		[Vector3(0.42, 0.2, -0.56), Vector3(0.56, 0.54, 0.46)], [Vector3(0.8, 0.1, -0.42), Vector3(0.3, 0.26, 0.3)],
		[Vector3(-0.88, 0.04, 0.3), Vector3(0.18, 0.14, 0.18)], [Vector3(0.02, 0.03, 0.55), Vector3(0.14, 0.1, 0.14)],
		[Vector3(0.12, 0.05, 0.5), Vector3(0.1, 0.1, 0.12)], [Vector3(0.88, 0.04, 0.42), Vector3(0.2, 0.14, 0.16)]])


## A thick wall to lean into, braced and banded.
func _furnish_guard(into: Node3D) -> void:
	_boxes(into, Color("7d8292"), [[Vector3(0, 0.24, -0.6), Vector3(1.6, 0.48, 0.16)]])
	_boxes(into, Color("4a4d5a"), [[Vector3(-0.8, 0.29, -0.6), Vector3(0.14, 0.58, 0.24)], [Vector3(0, 0.27, -0.6), Vector3(0.1, 0.54, 0.22)],
		[Vector3(0.8, 0.29, -0.6), Vector3(0.14, 0.58, 0.24)]])
	_boxes(into, Color("c9a45c"), [[Vector3(0, 0.38, -0.51), Vector3(1.6, 0.05, 0.03)], [Vector3(0, 0.12, -0.51), Vector3(1.6, 0.05, 0.03)]])


## Lanes to race along, with hurdles.
func _furnish_reflex(into: Node3D) -> void:
	var lines: Array = []
	for i in range(4):
		lines.append([Vector3(0, 0.012, -0.5 + i * 0.34), Vector3(1.72, 0.008, 0.022)])
	_boxes(into, Color("e8dcc4"), lines)
	var hurdles: Array = []
	for x: float in [-0.75, 0.0, 0.75]:
		hurdles.append([Vector3(x, 0.17, -0.6), Vector3(0.44, 0.045, 0.03)])
		hurdles.append([Vector3(x - 0.2, 0.09, -0.6), Vector3(0.03, 0.18, 0.03)])
		hurdles.append([Vector3(x + 0.2, 0.09, -0.6), Vector3(0.03, 0.18, 0.03)])
	_boxes(into, Color("d8d2c4"), hurdles)


## A pool of tar to wade through.
func _furnish_endurance(into: Node3D) -> void:
	var tar: StandardMaterial3D = plain(Color("14111a"))
	tar.roughness = 0.15
	tar.metallic_specular = 0.8
	var pool := MeshInstance3D.new()
	pool.mesh = _floor(Vector2(0.88, 0.56), tar)
	pool.position.y = 0.01
	into.add_child(pool)
	_balls(into, tar, [[Vector3(-0.6, 0.01, 0.36), Vector3(0.13, 0.1, 0.13)], [Vector3(0.05, 0.01, -0.36), Vector3(0.17, 0.13, 0.17)],
		[Vector3(0.66, 0.01, 0.3), Vector3(0.1, 0.08, 0.1)], [Vector3(-0.1, 0.01, 0.42), Vector3(0.08, 0.06, 0.08)]], 14)
	_balls(into, plain(Color("5d6a4a")), [[Vector3(-0.86, 0.04, -0.52), Vector3(0.24, 0.2, 0.2)], [Vector3(0.84, 0.05, -0.54), Vector3(0.28, 0.24, 0.22)]])
