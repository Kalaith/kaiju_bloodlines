extends RefCounted
## Makes one kaiju's body as mesh arrays, a small `step` at a time, so a browser
## without threads can spread the work over many frames. No nodes: safe to run
## on a worker thread.
const BodyPlan = preload("res://scripts/presentation/kaiju/body_plan.gd")
const SkinMesher = preload("res://scripts/presentation/kaiju/skin_mesher.gd")
const HardParts = preload("res://scripts/presentation/kaiju/hard_parts.gd")

## {plan, skin, hard, top}, once `step` has returned true.
var result: Dictionary = {}
var _kaiju: RefCounted
var _cell: float
var _mesher: RefCounted


func _init(kaiju: RefCounted, cell: float) -> void:
	_kaiju = kaiju
	_cell = cell


## True once the body is finished.
func step() -> bool:
	if _mesher == null:
		var body: RefCounted = BodyPlan.of(_kaiju)
		var hard: Array = HardParts.build(body)
		var top: float = body.head_at.y
		for point: Vector3 in hard[Mesh.ARRAY_VERTEX]:
			top = maxf(top, point.y)
		result = {"plan": body, "hard": hard, "top": top}
		_mesher = SkinMesher.new(body, _cell)
		return false
	if not _mesher.step():
		return false
	result.skin = _mesher.arrays()
	return true


func finish() -> Dictionary:
	while not step():
		pass
	return result
