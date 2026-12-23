extends "res://addons/hatchery/testing/check_module.gd"
## Breeding passes on only what the parents carry, bloodlines improve, and
## every body sculpts into a closed, outward-facing, properly weighted skin.
const Genes = preload("res://scripts/rules/genes.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Lab = preload("res://scripts/rules/lab.gd")
const KaijuView = preload("res://scripts/presentation/kaiju/kaiju_view.gd")


func check_children_inherit():
	var run: RefCounted = Lab.new_game(5)
	var throwbacks: int = 0
	for i in range(60):
		var child: RefCounted = run.breed().genome
		for slot in Genes.SLOTS:
			var origin: String = child.origins[slot]
			var carried: Array = run.parent_a.genome.slots[slot] + run.parent_b.genome.slots[slot]
			throwbacks += int(origin.ends_with("hidden"))
			if origin != "mutation" and child.part(slot) not in carried:
				_check("%s comes from a parent" % slot, false, child.part(slot))
	_check("hidden genes return", throwbacks > 0)
	return verdict()


## A parent turned nature and evolved can found a nature line with a plain mate,
## and its birth genes still come through sometimes.
func check_children_inherit_what_parents_became():
	var run: RefCounted = Lab.new_game(8)
	for parent: RefCounted in [run.parent_a, run.parent_b]:
		parent.genome.element = ["fire", "water"]
		parent.genome.slots.back = ["wings", "sail"]
	run.parent_a = run.parent_a.imagined("fortress")
	run.parent_a.turned = "nature"
	var born: Dictionary = {}
	var crystals: int = 0
	for i in range(400):
		var child: RefCounted = run.breed()
		born[child.element()] = born.get(child.element(), 0) + 1
		crystals += int(child.genome.part("back") == "crystals")
		if not Kaiju.problems(child.snapshot()).is_empty() or not child.forms.is_empty() or child.turned != "":
			_check("a child is a sound, unevolved newborn", false)
	print("    400 children of a nature Fortress and a fire kaiju: %s, %d with its crystals" % [born, crystals])
	_check("about a third are born nature", born.get("nature", 0) > 100 and born.nature < 180, str(born))
	_check("fire and water still appear", born.get("fire", 0) > 0 and born.get("water", 0) > 0)
	_check("its form's parts pass on too", crystals > 100 and crystals < 180, str(crystals))
	_check("the parent's own genes are untouched", run.parent_a.genome.element == ["fire", "water"])
	return verdict()


func check_bloodlines_grow():
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var a: RefCounted = Genome.wild(rng)
	var b: RefCounted = Genome.wild(rng)
	var start: int = maxi(a.potential.power, b.potential.power)
	for i in range(4):
		var next: RefCounted = Genome.breed(a, b, 1.0, 1.0, rng)
		b = Genome.breed(a, b, 1.0, 1.0, rng)
		a = next
	_check("potential rises over four generations", a.potential.power > start, "%d to %d" % [start, a.potential.power])
	return verdict()


## Every part once, at both ends of life. Coarse, to stay quick.
func check_bodies_sculpt():
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in range(6):
		var genome: RefCounted = Genome.wild(rng)
		for slot in Genes.SLOTS:
			var pool: Array = Genes.parts(slot)
			genome.slots[slot][0] = pool[i % pool.size()]
		var kaiju: RefCounted = Kaiju.make(genome, 0.0 if i % 2 == 0 else 1.0)
		kaiju.raised[Genes.STATS[i % 4]] = 1.0
		var body: Dictionary = KaijuView.sculpt(kaiju, 0.11)
		_check("body %d sculpts" % i, body.has("skin") and body.has("hard"))
		if body.has("skin"):
			_check_skin(body, "body %d" % i)
	return verdict()


## Every form of the tree, and every element, on real bodies.
func check_forms_sculpt():
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var heads: Array = Genes.parts("head")
	var elements: Array = Genes.data().elements.keys() + Genes.data().compounds.keys()
	var i: int = 0
	for id: String in Genes.data().forms:
		var genome: RefCounted = Genome.wild(rng)
		genome.slots.head[0] = heads[i % heads.size()]
		var kaiju: RefCounted = Kaiju.make(genome).imagined(id)
		kaiju.turned = elements[i % elements.size()]
		_check(id + " survives a save", Kaiju.problems(kaiju.snapshot()).is_empty())
		var body: Dictionary = KaijuView.sculpt(kaiju, 0.11)
		_check(id + " sculpts", body.has("skin") and body.has("hard"))
		if body.has("skin"):
			_check_skin(body, id)
		i += 1
	return verdict()


func check_evolving_needs_training():
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var kaiju: RefCounted = Kaiju.make(Genome.wild(rng))
	_check("untrained cannot evolve", not kaiju.evolve("ravager"))
	kaiju.raised.power = 1.0
	_check("cannot skip a form", not kaiju.evolve("asura"))
	_check("trained can evolve", kaiju.evolve("ravager"))
	_check("the next form needs more", kaiju.missing("asura") == ["reflex"])
	kaiju.raised.reflex = 1.0
	kaiju.growth = 0.5
	_check("the young cannot evolve", not kaiju.evolve("asura"))
	kaiju.growth = 1.0
	_check("then it can", kaiju.evolve("asura") and kaiju.next_forms().is_empty())
	return verdict()


func check_sculpting_speed():
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var kaiju: RefCounted = Kaiju.make(Genome.wild(rng))
	for cell: float in [KaijuView.QUICK, KaijuView.FINE]:
		var began: int = Time.get_ticks_msec()
		var body: Dictionary = KaijuView.sculpt(kaiju, cell)
		print("    cell %.3f: %d ms, %d vertices" % [cell, Time.get_ticks_msec() - began, body.skin[Mesh.ARRAY_VERTEX].size()])
	return verdict()


func _check_skin(body: Dictionary, what: String) -> void:
	var points: PackedVector3Array = body.skin[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = body.skin[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = body.skin[Mesh.ARRAY_INDEX]
	var weights: PackedFloat32Array = body.skin[Mesh.ARRAY_WEIGHTS]
	_check(what + " has skin", points.size() > 500, str(points.size()))
	var edges: Dictionary = {}
	var wrong: int = 0
	for i in range(0, indices.size(), 3):
		var a: Vector3 = points[indices[i]]
		var b: Vector3 = points[indices[i + 1]]
		var c: Vector3 = points[indices[i + 2]]
		# Godot's front faces wind clockwise, so the cross product points in.
		if (b - a).cross(c - a).dot(normals[indices[i]] + normals[indices[i + 1]] + normals[indices[i + 2]]) > 0.0000001:
			wrong += 1
		for j in range(3):
			var from: Vector3 = points[indices[i + j]]
			var to: Vector3 = points[indices[i + (j + 1) % 3]]
			var key: Array = [from, to] if from < to else [to, from]
			edges[key] = edges.get(key, 0) + 1
	var open: int = edges.values().filter(func(count: int) -> bool: return count % 2 == 1).size()
	_check(what + " faces outward", wrong < indices.size() / 3 / 100, "%d of %d wrong" % [wrong, indices.size() / 3])
	_check(what + " is closed", open == 0, "%d open edges" % open)
	for i in range(0, weights.size(), 4):
		if absf(weights[i] + weights[i + 1] + weights[i + 2] + weights[i + 3] - 1.0) > 0.01:
			_check(what + " weights add up", false, str(i / 4))
			break
	for value: Vector3 in body.hard[Mesh.ARRAY_VERTEX]:
		if not value.is_finite():
			_check(what + " hard parts are finite", false)
			break
