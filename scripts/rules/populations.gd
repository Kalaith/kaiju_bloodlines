extends RefCounted
## Who lives out in each region of the wilds. A region has its own tendency (data/
## wilds.json) and in each game a family of founders made from it, always the same
## for a seed and only when asked for. Eggs found out there are theirs.
## Wild hatchlings carry no record of which gene came from whom, so nothing that
## only breeding can give is ever found, and their potential is any wild one's.
## Rules code: no scene tree, no Time and no global randomness.
const Genome = preload("res://scripts/rules/genome.gd")
const Genes = preload("res://scripts/rules/genes.gd")

const PATH: String = "res://data/wilds.json"


static func regions() -> Dictionary:
	return load("res://scripts/rules/wilds.gd").data().regions


static func _luck(what: Array) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(what)
	return rng


## What a founder is called where parents are: a number no kaiju of the lab has.
static func code(region: String, index: int) -> int:
	return -(regions().keys().find(region) * 100 + index + 1)


## One of the region's own. Each gene is the family's, the region's or anything wild.
static func founder(seed_value: int, region: String, index: int) -> RefCounted:
	var ways: Dictionary = regions()[region]
	var family: RefCounted = _native(ways, _luck([seed_value, region, "family"]))
	var rng: RandomNumberGenerator = _luck([seed_value, region, "founder", index])
	var it: RefCounted = _native(ways, rng)
	for slot: String in Genes.SLOTS:
		for i in range(2):
			if rng.randf() < float(ways.family):
				it.slots[slot][i] = family.slots[slot][rng.randi_range(0, 1)]
	for i in range(2):
		if rng.randf() < float(ways.family):
			it.element[i] = family.element[rng.randi_range(0, 1)]
	for key: String in Genes.SHAPE:
		if key != "plant":
			it.shape[key] = lerpf(it.shape[key], family.shape[key], float(ways.family))
	return it


static func _native(ways: Dictionary, rng: RandomNumberGenerator) -> RefCounted:
	var it: RefCounted = Genome.wild(rng)
	for slot: String in ways.parts:
		for i in range(2):
			if rng.randf() < float(ways.leaning):
				it.slots[slot][i] = ways.parts[slot][rng.randi_range(0, ways.parts[slot].size() - 1)]
	for i in range(2):
		if rng.randf() < float(ways.leaning):
			it.element[i] = ways.elements[rng.randi_range(0, ways.elements.size() - 1)]
	return it


## An egg of two of them: {genome (a snapshot), kin (who laid it, as codes)}.
static func egg(seed_value: int, region: String, rng: RandomNumberGenerator) -> Dictionary:
	var count: int = int(regions()[region].founders)
	var a: int = rng.randi_range(0, count - 1)
	var b: int = (a + rng.randi_range(1, count - 1)) % count
	return {"genome": hatchling(founder(seed_value, region, a), founder(seed_value, region, b), rng).snapshot(), "kin": [code(region, a), code(region, b)]}


## A child of these two that grew up with nobody watching.
static func hatchling(a: RefCounted, b: RefCounted, rng: RandomNumberGenerator) -> RefCounted:
	var it: RefCounted = Genome.breed(a, b, 0.0, 0.0, rng)
	it.generation = 0
	it.origins.clear()
	it.hidden_origins.clear()
	it.attuned = 0.0
	it.resist.clear()
	it.potential = Genome.wild(rng).potential
	return it


static func problems(found: Variant) -> Array[String]:
	if not found is Dictionary or found.size() < 2:
		return ["wilds.json: the regions are damaged"]
	var errors: Array[String] = []
	for id: String in found:
		var one: Variant = found[id]
		if not one is Dictionary or not one.has_all(["name", "tracks", "founders", "family", "leaning", "elements", "parts"]) or int(one.founders) < 2:
			errors.append("wilds.json: %s is damaged" % id)
		elif not one.elements.all(func(element: Variant) -> bool: return Genes.data().elements.has(element)) \
				or not one.parts.keys().all(func(slot: String) -> bool: return slot in Genes.SLOTS and one.parts[slot].all(func(part: Variant) -> bool: return part in Genes.rolled_parts(slot))):
			errors.append("wilds.json: %s has a part nobody is born with" % id)
	return errors
