extends RefCounted
## Days out in the city: the districts on offer each day, and what a kaiju
## brings home from one. Part of the growth goes to the district's stat and the
## rest lands where the kaiju's nature takes it. The offers follow only from
## the game's seed and the day, so they never need saving.
## Rules code: no scene tree, no Time and no global randomness.
const Genes = preload("res://scripts/rules/genes.gd")
const PATH: String = "res://data/rampages.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


static func district(id: String) -> Dictionary:
	return data().districts[id]


## The day's districts, each for a different stat and with an element of its
## own as far as they go round: {id, element}.
static func offers(seed_value: int, day: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, day, "rampage"])
	var left: Array = data().districts.keys()
	var made: Array[Dictionary] = []
	while made.size() < int(data().offers) and not left.is_empty():
		var id: String = left[rng.randi_range(0, left.size() - 1)]
		var elements: Array = district(id).elements.filter(func(one: String) -> bool:
			return not made.any(func(offer: Dictionary) -> bool: return offer.element == one))
		if elements.is_empty():
			elements = district(id).elements
		made.append({"id": id, "element": elements[rng.randi_range(0, elements.size() - 1)]})
		left = left.filter(func(other: String) -> bool: return district(other).stat != district(id).stat)
	return made


## The contract City Hall adds for a lab it trusts: a district for the stat the
## regular ones leave out, {id, element}.
static func premium(seed_value: int, day: int) -> Dictionary:
	var taken: Array = offers(seed_value, day).map(func(one: Dictionary) -> String: return district(one.id).stat)
	var left: Array = data().districts.keys().filter(func(id: String) -> bool: return district(id).stat not in taken)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, day, "premium"])
	var id: String = left[rng.randi_range(0, left.size() - 1)]
	return {"id": id, "element": district(id).elements[rng.randi_range(0, district(id).elements.size() - 1)]}


## What the rebuilders pay for a day of this kaiju in a district. More for each
## form and realm it has, never for its strength, which has no end.
static func pay(kaiju: RefCounted, id: String) -> int:
	return roundi(float(district(id).pay) * (1.0 + float(data().evolved_pay) * (kaiju.forms.size() + kaiju.realm)))


## The most any district tires a kaiju; fit for one, it is fit for all.
static func most_fatigue() -> int:
	var most: int = 0
	for id: String in data().districts:
		most = maxi(most, int(district(id).fatigue))
	return most


## Grows a kaiju by a day out. Returns the points gained, by stat.
static func grow(kaiju: RefCounted, id: String, rng: RandomNumberGenerator) -> Dictionary:
	var before: Dictionary = {}
	for stat in Genes.STATS:
		before[stat] = kaiju.stat_value(stat)
	var much: float = float(data().growth) * float(district(id).growth) * kaiju.readiness()
	kaiju.grow(district(id).stat, much * float(data().aimed))
	for i in range(int(data().lots)):
		kaiju.grow(_leaning(kaiju, rng), much * (1.0 - float(data().aimed)) / int(data().lots))
	var gained: Dictionary = {}
	for stat in Genes.STATS:
		if kaiju.stat_value(stat) > before[stat]:
			gained[stat] = kaiju.stat_value(stat) - before[stat]
	return gained


## A stat at random, the one it loves most often.
static func _leaning(kaiju: RefCounted, rng: RandomNumberGenerator) -> String:
	var weights: PackedFloat32Array = []
	for stat in Genes.STATS:
		weights.append(data().leaning.loved if stat == kaiju.loves() else (data().leaning.disliked if stat == kaiju.dislikes() else data().leaning.other))
	return Genes.STATS[rng.rand_weighted(weights)]


static func problems() -> Array[String]:
	var errors: Array[String] = []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary:
		return ["rampages.json is not a JSON object"]
	for key: String in ["team_size", "offers", "from_growth", "growth", "aimed", "lots", "leaning", "extra_chance", "evolved_pay", "districts"]:
		if not parsed.has(key):
			errors.append("rampages.json: %s is missing" % key)
	if not errors.is_empty():
		return errors
	if int(parsed.offers) >= Genes.STATS.size():
		errors.append("rampages.json: the regular offers must leave a stat for the premium contract")
	var found: Dictionary = {}
	for id: String in parsed.districts:
		var one: Dictionary = parsed.districts[id]
		for key: String in ["name", "text", "stat", "elements", "growth", "fatigue", "pay", "thanks"]:
			if not one.has(key):
				errors.append("rampages.json: %s has no %s" % [id, key])
		if one.get("stat") not in Genes.STATS:
			errors.append("rampages.json: %s trains an unknown stat" % id)
		for element: Variant in one.get("elements", []):
			found[element] = true
			if not Genes.data().elements.has(element):
				errors.append("rampages.json: %s has an unknown element" % id)
	for element: String in Genes.data().elements:
		if not found.has(element):
			errors.append("rampages.json: no district has %s essence" % element)
	return errors
