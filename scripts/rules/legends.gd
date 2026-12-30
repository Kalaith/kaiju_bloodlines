extends RefCounted
## Legends and the species they found. A legend asks three things at once of a
## kaiju on the night it breaks through: who came before it, where and with whom
## it lived, and what it went through (data/legends.json). It then enters the
## realm as the legend. Its children carry a species gene, which shows only when
## a child has it twice: then it is of a new species from birth.
## Rules code: no scene tree, no Time and no global randomness.
const Genes = preload("res://scripts/rules/genes.gd")
const Growth = preload("res://scripts/rules/growth.gd")
const Life = preload("res://scripts/rules/life.gd")
const PATH: String = "res://data/legends.json"
## The gene slot species are in.
const SLOT: String = "species"
const NONE: String = "none"
## What one looks like, for a picture of it: element and form come from the data.
const PICTURE_SEED: int = 5
## The three things a legend asks for.
const ASKS: Array[String] = ["ancestry", "environment", "experience"]
const KINDS: Array[String] = ["ancestor", "line", "retired_parents", "generation", "life", "never", "element", "part", "grew", "age", "unbeaten", "elements", "places", "grown", "last_of_house"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


static func one(id: String) -> Dictionary:
	return data().legends[id]


static func exists(id: String) -> bool:
	return data().legends.has(id)


## A legend of its kind for the book.
static func picture(id: String) -> RefCounted:
	var rng := RandomNumberGenerator.new()
	rng.seed = PICTURE_SEED
	var it: RefCounted = load("res://scripts/rules/kaiju.gd").make(load("res://scripts/rules/genome.gd").wild(rng), 1.0)
	it.genome.element = [one(id).picture[0], one(id).picture[0]]
	it = it.imagined(one(id).picture[1])
	it.turned = one(id).picture[0]
	it.realm = 1
	become(it, id)
	return it


## The species two like genes make, or "".
static func species_of(genome: RefCounted) -> String:
	var pair: Array = genome.slots[SLOT]
	return pair[0] if pair[0] == pair[1] and pair[0] != NONE else ""


## What a legend's ability, or its species' smaller share of it, does in a fight.
static func traits(kaiju: RefCounted) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if kaiju.legend != "":
		found.append(one(kaiju.legend).trait)
	elif species_of(kaiju.genome) != "":
		found.append(one(species_of(kaiju.genome)).inherits)
	return found


## How many of the three a kaiju meets for a legend.
static func met(run: RefCounted, kaiju: RefCounted, id: String) -> int:
	return ASKS.filter(func(ask: String) -> bool:
		return one(id)[ask].all(func(row: Dictionary) -> bool: return _holds(run, kaiju, row))).size()


## The legend it would become on breaking through tonight, or "".
static func ready(run: RefCounted, kaiju: RefCounted) -> String:
	return _with(run, kaiju, ASKS.size())


## A legend it meets two of three for, which its card hints at, or "".
static func near(run: RefCounted, kaiju: RefCounted) -> String:
	return "" if not kaiju.is_adult() else _with(run, kaiju, ASKS.size() - 1)


static func _with(run: RefCounted, kaiju: RefCounted, least: int) -> String:
	if kaiju.legend != "":
		return ""
	for id: String in data().legends:
		if met(run, kaiju, id) >= least:
			return id
	return ""


## Its new body and name. The realm's own changes come first, so that the
## legend's parts are what shows, and a later realm may still change them.
static func become(kaiju: RefCounted, id: String) -> void:
	kaiju.legend = id
	for slot: String in one(id).parts:
		Growth.add(kaiju, {"slot": slot, "part": one(id).parts[slot]})


static func _holds(run: RefCounted, kaiju: RefCounted, row: Dictionary) -> bool:
	match row.kind:
		"ancestor":
			var above: Array = [kaiju.id]
			for i in range(int(row.within)):
				var next: Array = []
				for id: int in above:
					next.append_array(_parents(run, id))
				if next.any(func(id: int) -> bool: return _how(run, id) == row.how and row.element in _makeup(run, id)):
					return true
				above = next
			return false
		"line":
			return _line(run, kaiju.id, row.element, int(row.generations))
		"retired_parents":
			return kaiju.parents.size() == 2 and kaiju.parents.all(func(id: int) -> bool: return _how(run, id) in ["retired", "meadow"])
		"generation":
			return kaiju.genome.generation >= int(row.least)
		"life":
			return Growth.answer(kaiju, row) >= 1.0
		"never":
			return Life.all_of(kaiju, row.life.trim_suffix("*")) == 0
		"element":
			return row.element in Genes.makeup(kaiju.element())
		"part":
			return kaiju.parts()[row.slot] == row.part
		"grew":
			return kaiju.grown.any(func(part: Dictionary) -> bool: return part.slot == row.slot)
		"age":
			return kaiju.age >= int(row.least)
		"elements":
			var found: Dictionary = {}
			for id: int in _above(_parentage(run), kaiju.id):
				for element: String in _makeup(run, id):
					found[element] = true
			return found.size() >= int(row.least)
		"places":
			return kaiju.life.keys().filter(func(what: String) -> bool: return what.begins_with(Life.RAMPAGE)).size() >= int(row.least)
		"grown":
			return kaiju.grown.filter(func(part: Dictionary) -> bool: return not Growth.is_adaptation(part)).size() >= int(row.least)
		"last_of_house":
			return _is_last(run, kaiju, int(row.members))
		"unbeaten":
			return Life.of(kaiju, Life.FIGHTS) == Life.of(kaiju, Life.FIGHTS_WON) and Life.of(kaiju, Life.RAIDS) == Life.of(kaiju, Life.RAIDS_WON)
	return false


## id -> parents, of everyone who ever lived here.
static func _parentage(run: RefCounted) -> Dictionary:
	var found: Dictionary = {}
	for page: Dictionary in run.gone:
		found[page.id] = page.kaiju.parents
	for one: RefCounted in run.living():
		found[one.id] = one.parents
	return found


## Someone and all its ancestors.
static func _above(parentage: Dictionary, id: int) -> Array:
	var found: Dictionary = {id: true}
	var open: Array = [id]
	while not open.is_empty():
		for parent: Variant in parentage.get(open.pop_back(), []):
			if not found.has(int(parent)):
				found[int(parent)] = true
				open.append(int(parent))
	return found.keys()


## Whether nobody else alive, hatched or not, goes back to one of its founders,
## whose house once had at least `members`.
static func _is_last(run: RefCounted, kaiju: RefCounted, members: int) -> bool:
	var parentage: Dictionary = _parentage(run)
	var mine: Array = _above(parentage, kaiju.id).filter(func(id: int) -> bool: return id != kaiju.id and parentage.get(id, []).is_empty())
	if mine.is_empty():
		return false
	var ever: Dictionary = {}
	for id: int in parentage:
		for founder: int in _above(parentage, id):
			ever[founder] = ever.get(founder, 0) + 1
	var others: Dictionary = {}
	for one: RefCounted in run.living():
		if one != kaiju:
			for id: int in _above(parentage, one.id):
				others[id] = true
	for egg: Dictionary in run.eggs:
		for parent: int in egg.parents:
			for id: int in _above(parentage, parent):
				others[id] = true
	return mine.any(func(founder: int) -> bool: return not others.has(founder) and ever.get(founder, 0) >= members)


## Whether it and some unbroken line above it are all of an element.
static func _line(run: RefCounted, id: int, element: String, long: int) -> bool:
	if element not in _makeup(run, id):
		return false
	return long <= 1 or _parents(run, id).any(func(parent: int) -> bool: return _line(run, parent, element, long - 1))


static func _page(run: RefCounted, id: int) -> Dictionary:
	for one_gone: Dictionary in run.gone:
		if one_gone.id == id:
			return one_gone
	return {}


static func _parents(run: RefCounted, id: int) -> Array:
	var here: RefCounted = run.anyone(id)
	if here != null:
		return here.parents
	var page: Dictionary = _page(run, id)
	return [] if page.is_empty() else page.kaiju.parents


static func _how(run: RefCounted, id: int) -> String:
	if run.find(id) != null:
		return "here"
	if run.wilds.any(func(trip: Dictionary) -> bool: return trip.kaiju.id == id):
		return "away"
	return "meadow" if run.anyone(id) != null else _page(run, id).get("how", "")


static func _makeup(run: RefCounted, id: int) -> Array:
	var here: RefCounted = run.anyone(id)
	if here != null:
		return Genes.makeup(here.element())
	var page: Dictionary = _page(run, id)
	if page.is_empty():
		return []
	return Genes.makeup(page.kaiju.turned if page.kaiju.turned != "" else page.kaiju.genome.element[0])


static func problems(known: Array) -> Array[String]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary or not parsed.get("legends") is Dictionary or not parsed.has_all(["first", "species_first"]):
		return ["legends.json is damaged"]
	var errors: Array[String] = []
	for id: String in parsed.legends:
		var legend: Dictionary = parsed.legends[id]
		if not legend.has_all(["picture", "name", "species", "text", "verse", "hint", "trait", "inherits", "parts", "keeps", "size", "shape"] + ASKS):
			errors.append("legends.json: %s is not complete" % id)
			continue
		if id not in Genes.parts(SLOT):
			errors.append("legends.json: %s founds no species in genes.json" % id)
		for key: String in legend.trait.keys() + legend.inherits.keys():
			if key not in known:
				errors.append("legends.json: %s has an unknown trait %s" % [id, key])
		for parts: Dictionary in [legend.parts, legend.keeps]:
			for slot: String in parts:
				if parts[slot] not in Genes.parts(slot):
					errors.append("legends.json: %s has an unknown %s" % [id, slot])
		for ask: String in ASKS:
			for row: Dictionary in legend[ask]:
				if row.get("kind", "") not in KINDS:
					errors.append("legends.json: %s asks for something unknown" % id)
	return errors
