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
## The three things a legend asks for.
const ASKS: Array[String] = ["ancestry", "environment", "experience"]
const KINDS: Array[String] = ["ancestor", "line", "retired_parents", "generation", "life", "never", "element", "part", "grew", "age", "unbeaten"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


static func one(id: String) -> Dictionary:
	return data().legends[id]


static func exists(id: String) -> bool:
	return data().legends.has(id)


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
		"unbeaten":
			return Life.of(kaiju, Life.FIGHTS) == Life.of(kaiju, Life.FIGHTS_WON) and Life.of(kaiju, Life.RAIDS) == Life.of(kaiju, Life.RAIDS_WON)
	return false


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
		if not legend.has_all(["name", "species", "text", "verse", "hint", "trait", "inherits", "parts", "keeps", "size", "shape"] + ASKS):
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
