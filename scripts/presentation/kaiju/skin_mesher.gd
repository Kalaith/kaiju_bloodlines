extends RefCounted
## Sculpts one continuous skin over a BodyPlan's muscles (surface nets on a
## grid, worked out in blocks so empty space costs nothing) and weights every
## vertex to the bones it lies over. Only x >= 0 is computed, then mirrored.
## Safe to run on a worker thread: it makes arrays, no nodes.
##
## Vertex data the skin shader reads:
##   UV, UV2.x  rest position, so markings stay put when it moves
##   UV2.y      belly, 0 to 1
##   COLOR      r shell, g tip (hands and feet), b openness (creases are dark),
##              a inside of the mouth
const BLOCK: int = 6
## Blocks near the skin are worked out in smaller ones, so less of the space
## around it is computed.
const PART: int = 3
const FAR: float = 10.0
## Muscles further than this behind the nearest one do not move the skin.
const HOLD: float = 0.15
const CORNERS: Array[Vector3] = [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(0, 1, 1), Vector3(1, 1, 1)]
## The 12 edges of a cell as corner pairs; corner bits are x, y, z.
const EDGES: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 0, 2, 1, 3, 4, 6, 5, 7, 0, 4, 1, 5, 2, 6, 3, 7]
## Which corners are inside (as bits) -> the edges the skin crosses.
static var _crossed: Array[PackedInt32Array] = _list_crossed()


## Part of the grid the skin may pass through, and the muscles that shape it.
class Part:
	var corner: Vector3i
	var muscles: Muscles


## Muscles as flat numbers, squeezed so that `wide` ones are round.
class Muscles:
	var a: PackedVector3Array = []
	var ab: PackedVector3Array = []
	## ab / |ab|^2, so a dot product gives how far along it a point is.
	var along: PackedVector3Array = []
	var ra: PackedFloat32Array = []
	var taper: PackedFloat32Array = []
	var narrow: PackedFloat32Array = []
	var blend: PackedFloat32Array = []
	var index: PackedInt32Array = []


	static func of(list: Array[Dictionary]) -> Muscles:
		var out := Muscles.new()
		for muscle in list:
			var narrow := Vector3(1.0 / muscle.wide, 1, 1)
			var way: Vector3 = (muscle.b - muscle.a) * narrow
			out.index.append(out.a.size())
			out.a.append(muscle.a * narrow)
			out.ab.append(way)
			out.along.append(way / maxf(way.length_squared(), 0.000001))
			out.ra.append(muscle.ra)
			out.taper.append(muscle.rb - muscle.ra)
			out.narrow.append(narrow.x)
			out.blend.append(muscle.blend)
		return out


	func take(from: Muscles, i: int) -> void:
		a.append(from.a[i])
		ab.append(from.ab[i])
		along.append(from.along[i])
		ra.append(from.ra[i])
		taper.append(from.taper[i])
		narrow.append(from.narrow[i])
		blend.append(from.blend[i])
		index.append(from.index[i])


	func distances(p: Vector3) -> PackedFloat32Array:
		var out: PackedFloat32Array = []
		out.resize(a.size())
		for i in range(a.size()):
			var q: Vector3 = Vector3(p.x * narrow[i], p.y, p.z) - a[i]
			var t: float = clampf(q.dot(along[i]), 0.0, 1.0)
			out[i] = (q - ab[i] * t).length() - ra[i] - taper[i] * t
		return out


var plan: RefCounted
var cell: float
var _size := Vector3i.ZERO
var _origin := Vector3.ZERO
var _stride_y: int
var _stride_z: int
var _field: PackedFloat32Array = []
var _all: Muscles
var _parts: Array[Part] = []
## What `step` does next, and how far that has got.
var _stage: Callable = _measure
var _at: int = 0
var _hand: int
var _foot: int
var _hand2: int = -1
## Each head's bone -> its jaw's.
var _jaws: Dictionary = {}
var _bone: PackedInt32Array = []
var _shell: PackedFloat32Array = []
var _belly: PackedVector3Array = []
## Grid cell -> its vertex, or -1.
var _slots: PackedInt32Array = []
var _cells: PackedInt32Array = []
var _points: PackedVector3Array = []
var _normals: PackedVector3Array = []
var _uv: PackedVector2Array = []
var _uv2: PackedVector2Array = []
var _colours: PackedColorArray = []
var _bones: PackedInt32Array = []
var _mirrored: PackedInt32Array = []
var _weights: PackedFloat32Array = []
var _indices: PackedInt32Array = []


func _init(body_plan: RefCounted, cell_size: float) -> void:
	plan = body_plan
	cell = cell_size
	_hand = plan.bone("handL")
	_foot = plan.bone("footL")
	_hand2 = plan.bone_index.get("hand2L", -1)
	_jaws[plan.bone("head")] = plan.bone("jaw")
	if plan.bone_index.has("head2L"):
		_jaws[plan.bone("head2L")] = plan.bone("jaw2L")


static func _list_crossed() -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	for mask in range(256):
		var edges: PackedInt32Array = []
		for e in range(0, 24, 2):
			if (mask >> EDGES[e]) & 1 != (mask >> EDGES[e + 1]) & 1:
				edges.append_array([EDGES[e], EDGES[e + 1]])
		out.append(edges)
	return out


## The arrays of one ArrayMesh surface.
func build() -> Array:
	while not step():
		pass
	return arrays()


## A small piece of the work, a millisecond or so. True once it is finished.
func step() -> bool:
	if _stage.is_valid():
		_stage.call()
	return not _stage.is_valid()


func _next(stage: Callable) -> void:
	_stage = stage
	_at = 0


func _measure() -> void:
	var low := Vector3(0, INF, INF)
	var high := Vector3(0, -INF, -INF)
	_all = plan.flat()
	for muscle: Dictionary in plan.muscles:
		for end: Array in [[muscle.a, muscle.ra], [muscle.b, muscle.rb]]:
			var reach := Vector3(end[1] * muscle.wide, end[1], end[1])
			low = low.min(end[0] - reach)
			high = high.max(end[0] + reach)
		_bone.append(muscle.bone)
		_shell.append(muscle.shell)
		_belly.append(muscle.belly)
	low -= Vector3.ONE * cell * 3.0
	high += Vector3.ONE * cell * 3.0
	# Samples sit half a cell off the mirror plane, starting on its far side.
	_origin = Vector3(-cell * 0.5, low.y, low.z)
	for axis in range(3):
		_size[axis] = (int((high[axis] - _origin[axis]) / cell) / BLOCK + 1) * BLOCK + 1
	_stride_y = _size.x
	_stride_z = _size.x * _size.y
	_field.resize(_size.x * _size.y * _size.z)
	_field.fill(FAR)
	_slots.resize(_field.size())
	_slots.fill(-1)
	_next(_fill_field)


func _fill_field() -> void:
	var blocks: Vector3i = (_size - Vector3i.ONE) / BLOCK
	if _at >= blocks.x * blocks.y * blocks.z:
		_next(_surface)
		return
	var corner: Vector3i = Vector3i(_at % blocks.x, _at / blocks.x % blocks.y, _at / (blocks.x * blocks.y)) * BLOCK
	_at += 1
	var block: Muscles = _shaping(corner, BLOCK, _all)
	if block == null:
		return
	for z in range(0, BLOCK, PART):
		for y in range(0, BLOCK, PART):
			for x in range(0, BLOCK, PART):
				var part := Part.new()
				part.corner = corner + Vector3i(x, y, z)
				part.muscles = _shaping(part.corner, PART, block)
				if part.muscles != null:
					_fill_part(part)
					_parts.append(part)


## The muscles that shape the skin in a block, or null when it is all inside
## (then filled in here) or all outside.
func _shaping(corner: Vector3i, side: int, among: Muscles) -> Muscles:
	var half: float = (side + 1) * cell * 0.5 * sqrt(3.0)
	var gaps: PackedFloat32Array = among.distances(_origin + (Vector3(corner) + Vector3.ONE * side * 0.5) * cell)
	var nearest: float = INF
	var blend: float = HOLD
	for i in range(gaps.size()):
		nearest = minf(nearest, gaps[i])
		blend = maxf(blend, among.blend[i])
	if nearest > half + blend * 0.5:
		return null
	if nearest < -half - cell:
		_fill_solid(corner, side)
		return null
	var reach: float = minf(nearest + 2.0 * half, half) + blend
	var out := Muscles.new()
	for i in range(gaps.size()):
		if gaps[i] < reach:
			out.take(among, i)
	return out


func _fill_solid(corner: Vector3i, side: int) -> void:
	for z in range(side):
		for y in range(side):
			var index: int = corner.x + _stride_y * (corner.y + y) + _stride_z * (corner.z + z)
			for x in range(side):
				_field[index + x] = -FAR


func _fill_part(part: Part) -> void:
	var corner: Vector3i = part.corner
	var a: PackedVector3Array = part.muscles.a
	var ab: PackedVector3Array = part.muscles.ab
	var along: PackedVector3Array = part.muscles.along
	var ra: PackedFloat32Array = part.muscles.ra
	var taper: PackedFloat32Array = part.muscles.taper
	var narrow: PackedFloat32Array = part.muscles.narrow
	var blend: PackedFloat32Array = part.muscles.blend
	var count: int = a.size()
	for z in range(PART):
		for y in range(PART):
			var index: int = corner.x + _stride_y * (corner.y + y) + _stride_z * (corner.z + z)
			for x in range(PART):
				var p: Vector3 = _origin + Vector3(corner.x + x, corner.y + y, corner.z + z) * cell
				var px: float = absf(p.x)
				var d: float = FAR
				for i in range(count):
					p.x = px * narrow[i]
					var q: Vector3 = p - a[i]
					var t: float = clampf(q.dot(along[i]), 0.0, 1.0)
					var near: float = (q - ab[i] * t).length() - ra[i] - taper[i] * t
					var h: float = blend[i] - absf(d - near)
					if near < d:
						d = near
					if h > 0.0:
						d -= h * h * 0.25 / blend[i]
				_field[index + x] = d


## The vertices of one part: one in every cell the skin passes through.
func _surface() -> void:
	if _at >= _parts.size():
		_next(_join)
		return
	var part: Part = _parts[_at]
	_at += 1
	var c: Vector3i = part.corner
	for z in range(c.z, c.z + PART):
		for y in range(c.y, c.y + PART):
			for x in range(c.x, c.x + PART):
				var base: int = x + _stride_y * y + _stride_z * z
				var v0: float = _field[base]
				var v1: float = _field[base + 1]
				var v2: float = _field[base + _stride_y]
				var v3: float = _field[base + _stride_y + 1]
				var v4: float = _field[base + _stride_z]
				var v5: float = _field[base + _stride_z + 1]
				var v6: float = _field[base + _stride_z + _stride_y]
				var v7: float = _field[base + _stride_z + _stride_y + 1]
				var mask: int = int(v0 < 0.0) | int(v1 < 0.0) << 1 | int(v2 < 0.0) << 2 | int(v3 < 0.0) << 3 | int(v4 < 0.0) << 4 | int(v5 < 0.0) << 5 | int(v6 < 0.0) << 6 | int(v7 < 0.0) << 7
				if mask == 0 or mask == 255:
					continue
				var v: Array[float] = [v0, v1, v2, v3, v4, v5, v6, v7]
				var edges: PackedInt32Array = _crossed[mask]
				var sum := Vector3.ZERO
				for e in range(0, edges.size(), 2):
					var i: int = edges[e]
					var j: int = edges[e + 1]
					sum += CORNERS[i].lerp(CORNERS[j], v[i] / (v[i] - v[j]))
				# The field's slope, blended across the cell, is the normal.
				var u: Vector3 = sum / (edges.size() / 2)
				var w: Vector3 = Vector3.ONE - u
				var normal := Vector3(
					((v1 - v0) * w.y + (v3 - v2) * u.y) * w.z + ((v5 - v4) * w.y + (v7 - v6) * u.y) * u.z,
					((v2 - v0) * w.x + (v3 - v1) * u.x) * w.z + ((v6 - v4) * w.x + (v7 - v5) * u.x) * u.z,
					((v4 - v0) * w.x + (v5 - v1) * u.x) * w.y + ((v6 - v2) * w.x + (v7 - v3) * u.x) * u.y)
				var point: Vector3 = _origin + (Vector3(x, y, z) + u) * cell
				# The first cells straddle the mirror plane: sit on it.
				if x == 0:
					point.x = 0.0
					normal.x = 0.0
				normal = normal.normalized()
				_slots[base] = _points.size()
				_cells.append(base)
				_points.append(point)
				_normals.append(normal)
				_dress(point, normal, part.muscles)


## Skin weights and paint for one vertex.
func _dress(point: Vector3, normal: Vector3, muscles: Muscles) -> void:
	var gaps: PackedFloat32Array = muscles.distances(point)
	var nearest: float = INF
	for gap in gaps:
		nearest = minf(nearest, gap)
	var held: PackedInt32Array = []
	var pull: PackedFloat32Array = []
	var total: float = 0.0
	var soft: float = 0.0
	var shell: float = 0.0
	var tip: float = 0.0
	for i in range(gaps.size()):
		if gaps[i] - nearest > HOLD:
			continue
		var weight: float = exp((nearest - gaps[i]) * 26.0)
		var muscle: int = muscles.index[i]
		var bone: int = _bone[muscle]
		var place: int = held.find(bone)
		if place == -1:
			held.append(bone)
			pull.append(weight)
		else:
			pull[place] += weight
		total += weight
		shell += weight * _shell[muscle]
		if _belly[muscle] != Vector3.ZERO:
			soft += weight * smoothstep(0.25, 0.6, normal.dot(_belly[muscle]))
		if bone == _hand or bone == _foot or bone == _hand2:
			tip += weight
	var mouth: float = _part_lips(point, normal, held, pull)
	# A vertex can follow four bones: let go of the weakest.
	var kept: float = total
	while held.size() > 4:
		var weakest: int = 0
		for i in range(1, pull.size()):
			if pull[i] < pull[weakest]:
				weakest = i
		kept -= pull[weakest]
		held.remove_at(weakest)
		pull.remove_at(weakest)
	for i in range(4):
		var used: bool = i < held.size()
		_bones.append(held[i] if used else 0)
		_mirrored.append(plan.mirror[held[i] if used else 0])
		_weights.append(pull[i] / kept if used else 0.0)
	_uv.append(Vector2(point.x, point.y))
	_uv2.append(Vector2(point.z, soft / total))
	_colours.append(Color(shell / total, tip / total, _openness(point, normal), mouth))


## In front of the corner of the mouth, skin goes with the head or with the jaw,
## not with both, so that lips part cleanly. Returns how much this is inside.
func _part_lips(point: Vector3, normal: Vector3, held: PackedInt32Array, pull: PackedFloat32Array) -> float:
	var head: int = -1
	for bone: int in _jaws:
		if held.has(bone) or held.has(_jaws[bone]):
			head = bone
	if head == -1:
		return 0.0
	var at: Vector3 = point
	if head != plan.bone("head"):
		at = plan.head_at + (point - plan.side_head.at) / plan.side_head.size
	at = plan.in_head(at)
	var ahead: float = smoothstep(plan.mouth_corner - 0.12, plan.mouth_corner + 0.02, at.z)
	var above: int = held.find(head)
	var below: int = held.find(_jaws[head])
	var share: float = 0.0
	if above != -1 and below != -1:
		var both: float = pull[above] + pull[below]
		share = pull[below] / both
		var sharp: float = lerpf(1.0, 7.0, ahead)
		share = pow(share, sharp) / (pow(share, sharp) + pow(1.0 - share, sharp))
		pull[above] = both * (1.0 - share)
		pull[below] = both * share
	elif below != -1:
		share = 1.0
	# Between the two jaws, and facing the other one or out of the throat.
	var along: float = clampf(inverse_lerp(plan.jaw_line[0].z, plan.jaw_line[1].z, at.z), 0.0, 1.0)
	var over: float = lerpf(plan.jaw_line[0].y, plan.jaw_line[1].y, along)
	# 1 at the side of the jaw.
	var aside: float = absf(at.x) / (lerpf(plan.jaw_thick.x, plan.jaw_thick.y, along) * plan.jaw_wide)
	if at.y < over or at.y > plan.snout[0].y or at.z > plan.snout[1].z + 0.2:
		return 0.0
	var facing: float = normal.dot(plan.head_way(0, 1, 0)) * (1.0 if share > 0.5 else -1.0)
	# How far it faces so at the gums, which run along the edge.
	var edge: float = Vector2(0.8 / (plan.jaw_wide * plan.jaw_wide), 0.62).normalized().y
	var inside: float = smoothstep(edge - 0.06, edge + 0.06, facing) * smoothstep(1.4, 1.2, aside) * ahead
	var throat: float = smoothstep(0.1, 0.45, normal.dot(plan.head_forward)) * smoothstep(0.95, 0.7, aside) * smoothstep(-0.08, -0.12, at.y) * smoothstep(plan.mouth_corner + 0.14, plan.mouth_corner + 0.06, at.z)
	return maxf(inside, throat * smoothstep(plan.mouth_corner - 0.2, plan.mouth_corner - 0.1, at.z))


## 1 in the open, less in creases: the field a little way off the skin.
func _openness(point: Vector3, normal: Vector3) -> float:
	var total: float = 0.0
	for step_out: float in [0.1, 0.24]:
		var at: Vector3 = (point + normal * step_out - _origin) / cell
		at.x = absf(at.x - 0.5) + 0.5
		var on: Vector3i = Vector3i(at.round()).clamp(Vector3i.ZERO, _size - Vector3i.ONE)
		total += clampf(_field[on.x + _stride_y * on.y + _stride_z * on.z] / step_out, 0.0, 1.0)
	return total * 0.5


## Joins the vertices up, some at a time.
func _join() -> void:
	var count: int = _points.size()
	for n in range(_at, mini(_at + 200, count)):
		var base: int = _cells[n]
		var inside: bool = _field[base] < 0.0
		var in_first: bool = base % _stride_y == 0
		# Each crossed grid edge joins the four cells around it.
		if not in_first and inside != (_field[base + 1] < 0.0):
			_quad(_slots[base], _slots[base - _stride_y], _slots[base - _stride_y - _stride_z], _slots[base - _stride_z], inside, count)
		if in_first:
			continue
		if inside != (_field[base + _stride_y] < 0.0):
			_quad(_slots[base], _slots[base - _stride_z], _slots[base - _stride_z - 1], _slots[base - 1], inside, count)
		if inside != (_field[base + _stride_z] < 0.0):
			_quad(_slots[base], _slots[base - 1], _slots[base - 1 - _stride_y], _slots[base - _stride_y], inside, count)
	_at += 200
	if _at >= count:
		_mirror()
		_next(Callable())


## One quad and its mirror image, facing out of the body.
func _quad(a: int, b: int, c: int, d: int, inside_first: bool, count: int) -> void:
	if a < 0 or b < 0 or c < 0 or d < 0:
		return
	if not inside_first:
		_indices.append_array([a, b, c, a, c, d, a + count, c + count, b + count, a + count, d + count, c + count])
	else:
		_indices.append_array([a, c, b, a, d, c, a + count, b + count, c + count, a + count, c + count, d + count])


## Adds the other half of every vertex list: same order, other side.
func _mirror() -> void:
	var flip := Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)
	_points.append_array(flip * _points)
	_normals.append_array(flip * _normals)
	_uv.append_array(Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO) * _uv)
	_uv2.append_array(_uv2.duplicate())
	_colours.append_array(_colours.duplicate())
	_weights.append_array(_weights.duplicate())
	_bones.append_array(_mirrored)


func arrays() -> Array:
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = _points
	out[Mesh.ARRAY_NORMAL] = _normals
	out[Mesh.ARRAY_TEX_UV] = _uv
	out[Mesh.ARRAY_TEX_UV2] = _uv2
	out[Mesh.ARRAY_COLOR] = _colours
	out[Mesh.ARRAY_BONES] = _bones
	out[Mesh.ARRAY_WEIGHTS] = _weights
	out[Mesh.ARRAY_INDEX] = _indices
	return out
