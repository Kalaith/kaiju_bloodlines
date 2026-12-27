extends Node3D
## The paddock's floor plan: a training ground in each corner, a giant bed in
## the middle, the gate to the city behind, and the fence around it all. It says where each kaiju belongs
## and which place is under a point, and lights places up while one is dragged.
const Genes = preload("res://scripts/rules/genes.gd")
const Props = preload("res://scripts/presentation/kaiju/ground_props.gd")
const Machines = preload("res://scripts/rules/machines.gd")
const PAD = preload("res://shaders/pad.gdshader")
const TUFT = preload("res://shaders/tuft.gdshader")
const REST: String = "rest"
const CITY: String = "city"
## Where the retired still are, behind the fence.
const MEADOW: String = "meadow"
## Standing watch, outside the front fence.
const WATCH: String = "watch"
## The trail into the wilds, outside the front fence on the left.
const WILDS: String = "wilds"
## How far the watch reaches out in front of the fence, in patches.
const FRONT: float = 1.0
## Where the lab's own machines stand in front of the fence, in patches from the
## middle, clear of the watch.
const LAB: Dictionary = {"scales": -2.05, "meter": -2.75, "scanner": 2.2, "scanner2": 2.85, "scanner3": 3.5}
## Which corner each ground is in: x left to right, z back to front.
const WINGS: Dictionary = {"spa": Vector2(-4.5, -1.52), "garden": Vector2(-4.5, 1.08), "treatment": Vector2(4.5, -1.52), "academy": Vector2(4.5, 1.08)}
const SURFACES: Dictionary = {"spa": Color("34b7bb"), "garden": Color("80ab54"), "treatment": Color("9674af"), "academy": Color("d19a53")}
const CORNERS: Dictionary = {"power": Vector2(-1, -1), "guard": Vector2(1, -1), "reflex": Vector2(-1, 1), "endurance": Vector2(1, 1)}
const EARTH: Dictionary = {"power": Color("5a4433"), "guard": Color("4a505e"), "reflex": Color("8a4a30"), "endurance": Color("3a3a26")}
## What each place is made of, as `kind` in pad.gdshader.
const GRASS: int = 0
const TAR: int = 7
## As many as pad.gdshader has room for.
const PRESSED: int = 16
const MADE_OF: Dictionary = {"spa": 4, "garden": 0, "academy": 3, "treatment": 2, "power": 1, "guard": 2, "reflex": 3, "endurance": 4, "rest": 5, "city": 6, "watch": 1, "wilds": 1}
## How square the fence is: 2 is an ellipse, more fills out the corners.
const SQUARE: float = 4.0
## How far round a place a drop still counts for it, in patches.
const BORDER: float = 0.13

## Half the paddock's width and depth.
var half := Vector2(8, 5)
## job -> {at, half, material}
var spots: Dictionary = {}
var _patch: float = 0.0
var _resting: int = -1
var _built: Node3D
var _tar: ShaderMaterial
## The bed's fat rim, which hides whoever lies behind it from a low camera.
var bed_rim: MeshInstance3D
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
		match job:
			"power":
				Props.power(props)
			"guard":
				Props.guard(props)
			"reflex":
				Props.reflex(props)
			_:
				_furnish_endurance(props)
	_make_bed(Vector3(0, 0, 0.42 * patch), Vector2(1.16, 0.12 + rows * 0.49) * patch)
	_add_spot(CITY, Vector3(0, 0, -(1.5 + extra) * patch), Vector2(1.14, 0.46) * patch, Color("3a3d48"))
	_add_spot(WATCH, Vector3(0, 0, half.y + 0.46 * patch), Vector2(1.5, 0.38) * patch, Color("5a4a38"))
	_add_spot(WILDS, Vector3(-3.0 * patch, 0, half.y + 0.88 * patch), Vector2(0.62, 0.32) * patch, Color("2f3a2c"))
	_build_trail()
	_build_stakes()
	_grow_tufts()
	Props.gate(_built, patch, half.y)


## Puts these machines on their grounds, where they are not there yet.
func equip(owned: Array) -> void:
	for id: String in owned:
		if _machines.has(id) or (id not in Machines.works() and Machines.one(id).has("mixes")):
			continue
		var machine: Node3D = load("res://scripts/presentation/kaiju/ground_machine.gd").new(id)
		if id in WINGS:
			var wing: Vector2 = WINGS[id]
			machine.position = Vector3(wing.x, 0, wing.y) * _patch
			_add_spot(id, machine.position, Vector2(0.91, 0.77) * _patch, SURFACES[id])
		elif id in Machines.works():
			machine.position = _work_at(id)
		elif Machines.one(id).has("ground"):
			machine.position = spots[Machines.one(id).ground].at
		else:
			machine.position = Vector3(LAB[id] * _patch, 0, half.y + 0.42 * _patch)
		machine.scale *= _patch
		_built.add_child(machine)
		_machines[id] = machine


## Use the element as the base colour so drag highlights restore the current bath.
func tint_facilities(active: Dictionary) -> void:
	for place: String in WINGS:
		if not spots.has(place):
			continue
		var colour: Color = SURFACES[place]
		var material: ShaderMaterial = spots[place].material
		material.set_shader_parameter("mixed_bath", false)
		if active.has(place):
			var tint := Color(Genes.element(active[place].element).glow)
			if active[place].element in Genes.data().compounds:
				tint = tint.lerp(Color(Genes.element(active[place].element).belly), 0.38)
				if place == "spa":
					var parts: Array = Genes.makeup(active[place].element)
					material.set_shader_parameter("first_essence", Color(Genes.element(parts[0]).glow).darkened(0.35))
					material.set_shader_parameter("second_essence", Color(Genes.element(parts[1]).glow).darkened(0.35))
					material.set_shader_parameter("mixed_bath", true)
			colour = tint.darkened(0.32)
		spots[place].colour = colour
		glow(place)


func framing_width() -> float:
	for id: String in WINGS:
		if spots.has(id):
			return 5.38 * _patch
	return half.x


## Where what each work built stands.
func _work_at(id: String) -> Vector3:
	match id:
		"bed":
			return spots[REST].at + Vector3(0, 0, -spots[REST].half.y)
		"nest":
			return nest_at()
		"walls":
			return Vector3(0, 0, half.y + 0.82 * _patch)
	return Vector3(-half.x + 0.1 * _patch, 0, 0)


func _meadow_at() -> Vector3:
	return Vector3(2.3 * _patch, 0, -half.y - 0.6 * _patch)


## A green place with flowers behind the fence, once anyone lives there.
func show_meadow(there: bool) -> void:
	if not there or _built.has_node("Meadow"):
		return
	var meadow := Node3D.new()
	meadow.name = "Meadow"
	meadow.position = _meadow_at()
	_built.add_child(meadow)
	var grass := MeshInstance3D.new()
	grass.mesh = _floor(Vector2(1.5, 0.52) * _patch, _surface(GRASS, Color("5c7a44"), 0.0))
	grass.position.y = 0.02
	meadow.add_child(grass)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for colour: String in ["ffd84a", "f4f0ff", "ff8fb0"]:
		var bloom := SphereMesh.new()
		bloom.radius = 0.035
		bloom.height = 0.05
		bloom.radial_segments = 6
		bloom.rings = 3
		bloom.material = plain(Color(colour))
		var places: Array[Transform3D] = []
		for i in range(40):
			places.append(Transform3D(Basis().scaled(Vector3.ONE * _patch * rng.randf_range(0.6, 1.2)), _outline(Vector2(1.46, 0.49) * _patch * sqrt(rng.randf()), rng.randf()) + Vector3(0, 0.05 * _patch, 0)))
		meadow.add_child(many(bloom, places))


func _columns(resting: int) -> int:
	return 3 if resting <= 9 else 4


func _rows(resting: int) -> int:
	return maxi(ceili(float(resting) / _columns(resting)), 1)


## Where the kaiju that is `index` of `count` in a place stands.
func stand(job: String, index: int, count: int) -> Vector3:
	if job == MEADOW:
		return _meadow_at() + Vector3((index - 1) * 0.92, 0, 0.05) * _patch
	if job in WINGS and count > 2:
		var back: bool = index >= 2
		var centered: bool = back and count == 3
		var x: float = 0.0 if centered else (-0.44 if index % 2 == 0 else 0.44)
		return spots[job].at + Vector3(x, 0, -0.38 if back else 0.34) * _patch
	if spots.has(job) and job != REST:
		var across: float = (index - (count - 1) * 0.5) * (0.76 if job == CITY else (0.96 if count < 3 else 0.68))
		return spots[job].at + Vector3(across, 0, -0.04) * _patch
	var columns: int = _columns(count)
	var row: int = index / columns
	var in_row: int = mini(columns, count - row * columns)
	var step: float = 0.86 if columns == 3 else 0.68
	return Vector3((index % columns - (in_row - 1) * 0.5) * step, 0, ((_rows(count) - 1) * 0.5 - row) * 0.98 + 0.42) * _patch


## The nearest point to this one that is still inside a place.
func within(job: String, point: Vector3) -> Vector3:
	if not spots.has(job):
		return point
	var away: Vector3 = point - spots[job].at
	var room: Vector2 = spots[job].half
	return spots[job].at + Vector3(clampf(away.x, -room.x, room.x), away.y, clampf(away.z, -room.y, room.y))


## The place at a point on the ground: a job, or "" outside the fence.
func place_at(point: Vector3) -> String:
	for job: String in spots:
		var away: Vector3 = (point - spots[job].at).abs()
		if away.x <= spots[job].half.x and away.z <= spots[job].half.y:
			return job
	var out: float = pow(absf(point.x) / half.x, SQUARE) + pow(absf(point.z) / half.y, SQUARE)
	return REST if out <= 1.0 else ""


## What a kaiju held over a point could be meant for: {direct (the place there, or
## ""), near (the nearest whose border it is on, or ""), grass}.
func target_at(point: Vector3) -> Dictionary:
	var found: Dictionary = {"direct": "", "near": "", "grass": place_at(point) == REST}
	var least: float = BORDER * _patch
	for job: String in spots:
		var away: Vector3 = (point - spots[job].at).abs()
		var out: float = Vector2(maxf(away.x - spots[job].half.x, 0.0), maxf(away.z - spots[job].half.y, 0.0)).length()
		if out == 0.0:
			found.direct = job
			return found
		if out <= least:
			least = out
			found.near = job
	return found


## Where the nest is: at the front, beside the bone.
func nest_at() -> Vector3:
	return Vector3(0, 0, half.y - 0.56 * _patch)


## The near edge of a place, where its sign goes. The bed's is off to one
## side, as the nest is in front of it.
func sign_at(job: String) -> Vector3:
	if job == REST:
		return spots[job].at + Vector3(-0.78 * _patch, 0, spots[job].half.y + 0.17 * _patch)
	return spots[job].at + Vector3(0, 0, spots[job].half.y * 1.04)


## Tells the bed and the tar where weight presses on them now: {place: [points]}.
func press(at: Dictionary) -> void:
	for place: String in [REST, "endurance"]:
		var material: ShaderMaterial = spots[REST].material if place == REST else _tar
		var points: PackedVector3Array = []
		for one: Vector3 in at.get(place, []).slice(0, PRESSED):
			points.append(one / _patch)
		material.set_shader_parameter("pressed_count", points.size())
		if not points.is_empty():
			points.resize(PRESSED)
			material.set_shader_parameter("pressed", points)


## The middle of the beam over the gate.
func over_gate() -> Vector3:
	return spots[CITY].at + Vector3(0, 0.86 * _patch, -spots[CITY].half.y)


## Lights a place up in a colour, or puts it back without one.
func glow(job: String, colour: Variant = null) -> void:
	var material: ShaderMaterial = spots[job].material
	material.set_shader_parameter("tint", spots[job].colour if colour == null else (spots[job].colour as Color).lerp(colour, 0.55))


func _add_spot(job: String, at: Vector3, size: Vector2, colour: Color) -> void:
	var pad := MeshInstance3D.new()
	var material: ShaderMaterial = _surface(MADE_OF[job], colour, 0.0 if job == REST else 0.09)
	material.set_shader_parameter("middle", Vector2(at.x, at.z) / _patch)
	material.set_shader_parameter("reach", size / _patch)
	pad.mesh = _floor(size, material)
	pad.position = at + Vector3(0, 0.025, 0)
	_built.add_child(pad)
	spots[job] = {"at": at, "half": size, "material": material, "colour": colour}


## One of the paddock's surfaces.
func _surface(kind: int, colour: Color, worn: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = PAD
	material.set_shader_parameter("tint", colour)
	material.set_shader_parameter("kind", kind)
	material.set_shader_parameter("room", _patch)
	material.set_shader_parameter("worn", worn)
	material.set_shader_parameter("middle", Vector2.ZERO)
	return material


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
		tool.set_uv(Vector2.ZERO)
		tool.add_vertex(Vector3.ZERO)
		tool.set_uv(Vector2(1, 0))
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


## Dark firs crowding the trail into the wilds, and a sign with a claw mark.
func _build_trail() -> void:
	var trail := Node3D.new()
	trail.position = spots[WILDS].at
	trail.scale = Vector3.ONE * _patch
	_built.add_child(trail)
	var fir := CylinderMesh.new()
	fir.top_radius = 0.0
	fir.bottom_radius = 0.13
	fir.height = 0.34
	fir.radial_segments = 7
	fir.material = plain(Color("24402f"))
	var firs: Array[Transform3D] = []
	var trunks: Array = []
	for one: Array in [[-0.7, -0.22, 1.1], [-0.84, 0.06, 1.35], [-0.66, 0.34, 0.9], [-0.44, -0.36, 0.95], [-1.04, -0.2, 1.5], [-1.08, 0.3, 1.2]]:
		var tall: float = one[2]
		trunks.append([Vector3(one[0], 0.06, one[1]), Vector3(0.05, 0.14, 0.05)])
		for i in range(3):
			var wide: float = tall * (1.0 - i * 0.24)
			firs.append(Transform3D(Basis(Vector3.UP, one[0] * 9.0 + i).scaled(Vector3(wide, tall, wide)), Vector3(one[0], 0.1 + tall * (0.17 + i * 0.17), one[1])))
	trail.add_child(many(fir, firs))
	_boxes(trail, Color("4a3828"), trunks)
	_boxes(trail, Color("8a6a44"), [[Vector3(0.6, 0.14, -0.2), Vector3(0.04, 0.28, 0.04)], [Vector3(0.6, 0.26, -0.17), Vector3(0.28, 0.15, 0.03)]])
	_boxes(trail, Color("d9523f"), [[Vector3(0.54, 0.26, -0.15), Vector3(0.02, 0.1, 0.01)], [Vector3(0.6, 0.26, -0.15), Vector3(0.02, 0.12, 0.01)], [Vector3(0.66, 0.26, -0.15), Vector3(0.02, 0.1, 0.01)]])


## Tufts of grass wherever nothing else is, thickest along the fence.
func _grow_tufts() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(5):
		var way := Basis(Vector3.UP, i * TAU / 5.0)
		tool.set_uv(Vector2(0, 0))
		tool.add_vertex(way * Vector3(-0.012, 0, 0.01))
		tool.add_vertex(way * Vector3(0.012, 0, 0.01))
		tool.set_uv(Vector2(0, 1))
		tool.add_vertex(way * Vector3(0, 0.075 + 0.012 * (i % 3), 0.05))
	tool.generate_normals()
	var tuft: ArrayMesh = tool.commit()
	var look := ShaderMaterial.new()
	look.shader = TUFT
	tuft.surface_set_material(0, look)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var places: Array[Transform3D] = []
	for i in range(2600):
		var on: Vector3 = _outline(half * (0.985 if i % 3 == 0 else sqrt(rng.randf()) * 0.97), rng.randf())
		var inside: bool = spots.keys().any(func(job: String) -> bool:
			var away: Vector3 = (on - spots[job].at).abs()
			return pow(away.x / (spots[job].half.x * 1.03), SQUARE) + pow(away.z / (spots[job].half.y * 1.03), SQUARE) < 1.0)
		if not inside:
			places.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * _patch * rng.randf_range(0.5, 1.15)), on))
	var all: MultiMeshInstance3D = many(tuft, places, true)
	all.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_built.add_child(all)


# --- the fence ---

func _build_fence() -> void:
	var grass := MeshInstance3D.new()
	grass.mesh = _floor(half, _surface(GRASS, Color("4a6340"), 0.02))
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


## With `varied`, each gets a number of its own from 0 to 1 for its shader.
static func many(mesh: Mesh, places: Array[Transform3D], varied: bool = false) -> MultiMeshInstance3D:
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.use_custom_data = varied
	all.mesh = mesh
	all.instance_count = places.size()
	for i in range(places.size()):
		all.set_instance_transform(i, places[i])
		if varied:
			all.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), 0, 0, 0))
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
	bed_rim = rim
	Props.bed_wear(rim, Vector3.ZERO, size, _patch)
	var bone := Node3D.new()
	bone.position = Vector3(-1.0 * _patch, 0, half.y - 0.44 * _patch)
	bone.rotation.y = 0.35
	bone.scale = Vector3.ONE * _patch
	_built.add_child(bone)
	var ivory: StandardMaterial3D = plain(Color("cfc4a8"))
	_boxes(bone, Color("cfc4a8"), [[Vector3(0, 0.05, 0), Vector3(0.36, 0.07, 0.08)]])
	_balls(bone, ivory, [[Vector3(-0.19, 0.05, -0.05), Vector3.ONE * 0.12], [Vector3(-0.19, 0.05, 0.05), Vector3.ONE * 0.12],
		[Vector3(0.19, 0.05, -0.05), Vector3.ONE * 0.12], [Vector3(0.19, 0.05, 0.05), Vector3.ONE * 0.12]], 14)


## How much of its height the bed's rim has here: it is trodden flat in front.
static func rim_dip(on: Vector3, size: Vector2) -> float:
	return 1.0 - 0.72 * (1.0 - smoothstep(0.3, 0.55, absf(on.x) / size.x)) * (1.0 if on.z > 0.0 else 0.0)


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
		var dip: float = rim_dip(on, size)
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


## A pool of tar to wade through.
func _furnish_endurance(into: Node3D) -> void:
	var tar: StandardMaterial3D = plain(Color("14111a"))
	tar.roughness = 0.15
	tar.metallic_specular = 0.8
	var pool := MeshInstance3D.new()
	_tar = _surface(TAR, Color("2c2119"), 0.03)
	pool.mesh = _floor(Vector2(0.88, 0.56), _tar)
	pool.position.y = 0.01
	into.add_child(pool)
	_balls(into, tar, [[Vector3(-0.6, 0.01, 0.36), Vector3(0.13, 0.1, 0.13)], [Vector3(0.05, 0.01, -0.36), Vector3(0.17, 0.13, 0.17)],
		[Vector3(0.66, 0.01, 0.3), Vector3(0.1, 0.08, 0.1)], [Vector3(-0.1, 0.01, 0.42), Vector3(0.08, 0.06, 0.08)]], 14)
	_balls(into, plain(Color("5d6a4a")), [[Vector3(-0.86, 0.04, -0.52), Vector3(0.24, 0.2, 0.2)], [Vector3(0.84, 0.05, -0.54), Vector3(0.28, 0.24, 0.22)]])
