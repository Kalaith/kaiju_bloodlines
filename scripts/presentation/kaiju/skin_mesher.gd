extends RefCounted
## Sculpts one continuous skin over a BodyPlan's muscles (surface nets on a
## grid, worked out in blocks so empty space costs nothing) and weights every
## vertex to the bones it lies over. Only x >= 0 is computed, then mirrored.
## Safe to run on a worker thread: it makes arrays, no nodes.
##
## Vertex data the skin shader reads:
##   UV, UV2.x  rest position, so markings stay put when it moves
##   UV2.y      belly, 0 to 1
##   COLOR      r shell, g tip (hands and feet), b openness (creases are dark)
const BLOCK: int = 6
const FAR: float = 10.0
## The 12 edges of a cell as corner pairs; corner bits are x, y, z.
const EDGES: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 0, 2, 1, 3, 4, 6, 5, 7, 0, 4, 1, 5, 2, 6, 3, 7]

var plan: RefCounted
var cell: float
var _size := Vector3i.ZERO
var _origin := Vector3.ZERO
var _field: PackedFloat32Array = []
var _blocks: Array[Dictionary] = []
var _hand: int
var _foot: int
var _hand2: int = -1


func _init(body_plan: RefCounted, cell_size: float) -> void:
	plan = body_plan
	cell = cell_size
	_hand = plan.bone("handL")
	_foot = plan.bone("footL")
	_hand2 = plan.bone_index.get("hand2L", -1)


## The arrays of one ArrayMesh surface.
func build() -> Array:
	_measure()
	_fill_field()
	return _surface()


func _measure() -> void:
	var low := Vector3(0, INF, INF)
	var high := Vector3(0, -INF, -INF)
	for muscle: Dictionary in plan.muscles:
		for end: Array in [[muscle.a, muscle.ra], [muscle.b, muscle.rb]]:
			var reach := Vector3(end[1] * muscle.wide, end[1], end[1])
			low = low.min(end[0] - reach)
			high = high.max(end[0] + reach)
	low -= Vector3.ONE * cell * 3.0
	high += Vector3.ONE * cell * 3.0
	# Samples sit half a cell off the mirror plane, starting on its far side.
	_origin = Vector3(-cell * 0.5, low.y, low.z)
	for axis in range(3):
		_size[axis] = (int((high[axis] - _origin[axis]) / cell) / BLOCK + 1) * BLOCK + 1
	_field.resize(_size.x * _size.y * _size.z)
	_field.fill(FAR)


func _fill_field() -> void:
	var half: float = (BLOCK + 1) * cell * 0.5 * sqrt(3.0)
	var middle: Vector3 = Vector3.ONE * BLOCK * cell * 0.5
	for bz in range((_size.z - 1) / BLOCK):
		for by in range((_size.y - 1) / BLOCK):
			for bx in range((_size.x - 1) / BLOCK):
				var corner := Vector3i(bx, by, bz) * BLOCK
				var centre: Vector3 = _origin + Vector3(corner) * cell + middle
				var near: Array = []
				var nearest: float = INF
				var blend: float = 0.0
				for muscle: Dictionary in plan.muscles:
					var d: float = _distance_to(muscle, centre)
					near.append([d, muscle])
					if d < nearest:
						nearest = d
					blend = maxf(blend, muscle.blend)
				if nearest > half + blend * 0.5:
					continue
				if nearest < -half - cell:
					_fill_solid(corner)
					continue
				var reach: float = minf(nearest + 2.0 * half, half) + blend
				var used: Array[Dictionary] = []
				for entry: Array in near:
					if entry[0] < reach:
						used.append(entry[1])
				var packed: PackedFloat32Array = _pack(used)
				_fill_block(corner, packed)
				_blocks.append({"corner": corner, "muscles": used, "packed": packed})


func _fill_solid(corner: Vector3i) -> void:
	for z in range(BLOCK):
		for y in range(BLOCK):
			var index: int = corner.x + _size.x * (corner.y + y + _size.y * (corner.z + z))
			for x in range(BLOCK):
				_field[index + x] = -FAR


static func _distance_to(muscle: Dictionary, p: Vector3) -> float:
	var wide: float = muscle.wide
	var a := Vector3(muscle.a.x / wide, muscle.a.y, muscle.a.z)
	var ab: Vector3 = Vector3(muscle.b.x / wide, muscle.b.y, muscle.b.z) - a
	var q := Vector3(p.x / wide, p.y, p.z) - a
	var t: float = clampf(q.dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
	return (q - ab * t).length() - lerpf(muscle.ra, muscle.rb, t)


## Muscles as flat numbers, ten each: a, ab, 1/|ab|^2, ra, rb - ra, 1/wide; and the blend.
static func _pack(muscles: Array[Dictionary]) -> PackedFloat32Array:
	var out: PackedFloat32Array = []
	for muscle in muscles:
		var a := Vector3(muscle.a.x / muscle.wide, muscle.a.y, muscle.a.z)
		var ab: Vector3 = Vector3(muscle.b.x / muscle.wide, muscle.b.y, muscle.b.z) - a
		out.append_array([a.x, a.y, a.z, ab.x, ab.y, ab.z, 1.0 / maxf(ab.length_squared(), 0.000001),
			muscle.ra, muscle.rb - muscle.ra, 1.0 / muscle.wide, muscle.blend])
	return out


func _fill_block(corner: Vector3i, packed: PackedFloat32Array) -> void:
	var count: int = packed.size() / 11
	for z in range(BLOCK):
		var pz: float = _origin.z + (corner.z + z) * cell
		for y in range(BLOCK):
			var py: float = _origin.y + (corner.y + y) * cell
			var index: int = corner.x + _size.x * (corner.y + y + _size.y * (corner.z + z))
			for x in range(BLOCK):
				var px: float = absf(_origin.x + (corner.x + x) * cell)
				var d: float = FAR
				var o: int = 0
				for i in range(count):
					var qx: float = px * packed[o + 9] - packed[o]
					var qy: float = py - packed[o + 1]
					var qz: float = pz - packed[o + 2]
					var ax: float = packed[o + 3]
					var ay: float = packed[o + 4]
					var az: float = packed[o + 5]
					var t: float = clampf((qx * ax + qy * ay + qz * az) * packed[o + 6], 0.0, 1.0)
					qx -= ax * t
					qy -= ay * t
					qz -= az * t
					var near: float = sqrt(qx * qx + qy * qy + qz * qz) - packed[o + 7] - packed[o + 8] * t
					var k: float = packed[o + 10]
					var h: float = k - absf(d - near)
					d = minf(d, near)
					if h > 0.0:
						d -= h * h * 0.25 / k
					o += 11
				_field[index + x] = d


func _surface() -> Array:
	var stride_y: int = _size.x
	var stride_z: int = _size.x * _size.y
	var corners: PackedInt32Array = []
	for i in range(8):
		corners.append((i & 1) + ((i >> 1) & 1) * stride_y + (i >> 2) * stride_z)
	var slots: PackedInt32Array = []
	slots.resize(_field.size())
	slots.fill(-1)
	var points: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var belly: PackedVector2Array = []
	var colours: PackedColorArray = []
	var bones: PackedInt32Array = []
	var weights: PackedFloat32Array = []
	var cells: PackedInt32Array = []
	var v: PackedFloat32Array = []
	v.resize(8)
	for block in _blocks:
		var c: Vector3i = block.corner
		for z in range(c.z, c.z + BLOCK):
			for y in range(c.y, c.y + BLOCK):
				for x in range(c.x, c.x + BLOCK):
					var base: int = x + stride_y * y + stride_z * z
					var mask: int = 0
					for i in range(8):
						v[i] = _field[base + corners[i]]
						if v[i] < 0.0:
							mask |= 1 << i
					if mask == 0 or mask == 255:
						continue
					var sum := Vector3.ZERO
					var crossings: int = 0
					for e in range(0, 24, 2):
						var i: int = EDGES[e]
						var j: int = EDGES[e + 1]
						if (v[i] < 0.0) == (v[j] < 0.0):
							continue
						var t: float = v[i] / (v[i] - v[j])
						sum += Vector3(i & 1, (i >> 1) & 1, i >> 2).lerp(Vector3(j & 1, (j >> 1) & 1, j >> 2), t)
						crossings += 1
					var inside: Vector3 = sum / crossings
					# The field's slope, blended across the cell, is the normal.
					var u: Vector3 = inside
					var w: Vector3 = Vector3.ONE - inside
					var normal := Vector3(
						((v[1] - v[0]) * w.y + (v[3] - v[2]) * u.y) * w.z + ((v[5] - v[4]) * w.y + (v[7] - v[6]) * u.y) * u.z,
						((v[2] - v[0]) * w.x + (v[3] - v[1]) * u.x) * w.z + ((v[6] - v[4]) * w.x + (v[7] - v[5]) * u.x) * u.z,
						((v[4] - v[0]) * w.x + (v[5] - v[1]) * u.x) * w.y + ((v[6] - v[2]) * w.x + (v[7] - v[3]) * u.x) * u.y).normalized()
					var point: Vector3 = _origin + (Vector3(x, y, z) + inside) * cell
					# The first cells straddle the mirror plane: sit on it.
					if x == 0:
						point.x = 0.0
						normal.x = 0.0
						normal = normal.normalized()
					slots[base] = points.size()
					points.append(point)
					normals.append(normal)
					cells.append(base)
					_dress(point, normal, block, belly, colours, bones, weights)
	return _finish(points, normals, belly, colours, bones, weights, cells, slots, stride_y, stride_z)


## Skin weights and paint for one vertex.
func _dress(point: Vector3, normal: Vector3, block: Dictionary, belly: PackedVector2Array, colours: PackedColorArray, bones: PackedInt32Array, weights: PackedFloat32Array) -> void:
	var muscles: Array[Dictionary] = block.muscles
	var gaps: PackedFloat32Array = []
	var nearest: float = INF
	for muscle in muscles:
		var d: float = _distance_to(muscle, point)
		gaps.append(d)
		nearest = minf(nearest, d)
	var by_bone: Dictionary = {}
	var total: float = 0.0
	var soft: float = 0.0
	var shell: float = 0.0
	var tip: float = 0.0
	for i in range(muscles.size()):
		var weight: float = exp((nearest - gaps[i]) * 26.0)
		if weight < 0.02:
			continue
		var muscle: Dictionary = muscles[i]
		by_bone[muscle.bone] = by_bone.get(muscle.bone, 0.0) + weight
		total += weight
		shell += weight * muscle.shell
		if muscle.belly != Vector3.ZERO:
			soft += weight * smoothstep(0.25, 0.6, normal.dot(muscle.belly))
		if muscle.bone == _hand or muscle.bone == _foot or muscle.bone == _hand2:
			tip += weight
	var order: Array = by_bone.keys()
	order.sort_custom(func(a: int, b: int) -> bool: return by_bone[a] > by_bone[b])
	var kept: float = 0.0
	for i in range(mini(4, order.size())):
		kept += by_bone[order[i]]
	for i in range(4):
		bones.append(order[i] if i < order.size() else 0)
		weights.append(by_bone[order[i]] / kept if i < order.size() else 0.0)
	belly.append(Vector2(point.z, soft / total))
	colours.append(Color(shell / total, tip / total, _openness(point, normal), 1.0))


## 1 in the open, less in creases: the field a little way off the skin.
func _openness(point: Vector3, normal: Vector3) -> float:
	var total: float = 0.0
	for step: float in [0.1, 0.24]:
		var at: Vector3 = (point + normal * step - _origin) / cell
		at.x = absf(at.x - 0.5) + 0.5
		var x: int = clampi(roundi(at.x), 0, _size.x - 1)
		var y: int = clampi(roundi(at.y), 0, _size.y - 1)
		var z: int = clampi(roundi(at.z), 0, _size.z - 1)
		total += clampf(_field[x + _size.x * (y + _size.y * z)] / step, 0.0, 1.0)
	return total * 0.5


func _finish(points: PackedVector3Array, normals: PackedVector3Array, belly: PackedVector2Array, colours: PackedColorArray, bones: PackedInt32Array, weights: PackedFloat32Array, cells: PackedInt32Array, slots: PackedInt32Array, stride_y: int, stride_z: int) -> Array:
	var count: int = points.size()
	var indices: PackedInt32Array = []
	for n in range(count):
		var base: int = cells[n]
		var x: int = base % stride_y
		var here: float = _field[base]
		# Each crossed grid edge joins the four cells around it.
		if (here < 0.0) != (_field[base + 1] < 0.0) and x > 0:
			_quad(indices, slots[base], slots[base - stride_y], slots[base - stride_y - stride_z], slots[base - stride_z], here < 0.0, count)
		if x == 0:
			continue
		if (here < 0.0) != (_field[base + stride_y] < 0.0):
			_quad(indices, slots[base], slots[base - stride_z], slots[base - stride_z - 1], slots[base - 1], here < 0.0, count)
		if (here < 0.0) != (_field[base + stride_z] < 0.0):
			_quad(indices, slots[base], slots[base - 1], slots[base - 1 - stride_y], slots[base - stride_y], here < 0.0, count)
	# The mirrored half: same order, offset by `count`.
	var uv: PackedVector2Array = []
	for side in range(2):
		for n in range(count):
			var p: Vector3 = points[n]
			uv.append(Vector2(p.x if side == 0 else -p.x, p.y))
			if side == 1:
				points.append(Vector3(-p.x, p.y, p.z))
				normals.append(normals[n] * Vector3(-1, 1, 1))
	belly.append_array(belly.duplicate())
	colours.append_array(colours.duplicate())
	weights.append_array(weights.duplicate())
	var flip: PackedInt32Array = plan.mirror
	for n in range(count * 4):
		bones.append(flip[bones[n]])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = belly
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


## One quad and its mirror image, facing out of the body.
static func _quad(indices: PackedInt32Array, a: int, b: int, c: int, d: int, inside_first: bool, count: int) -> void:
	if a < 0 or b < 0 or c < 0 or d < 0:
		return
	if not inside_first:
		indices.append_array([a, b, c, a, c, d, a + count, c + count, b + count, a + count, d + count, c + count])
	else:
		indices.append_array([a, c, b, a, d, c, a + count, b + count, c + count, a + count, c + count, d + count])
