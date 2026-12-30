extends RefCounted
## The bloodline book: everyone who ever lived here, who came from whom, the
## houses their blood goes back to, where mutations began, and the titles a
## life can earn. It is worked out from the run when opened and never saved.
## Rules code: no scene tree, no Time and no global randomness.
const Genes = preload("res://scripts/rules/genes.gd")
const Growth = preload("res://scripts/rules/growth.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")
const Powers = preload("res://scripts/rules/powers.gd")
const Variations = preload("res://scripts/rules/variations.gd")
const PATH: String = "res://data/titles.json"
## What became of someone. The first four are alive.
const HERE: String = "here"
const MEADOW: String = "meadow"
const WILD: String = "wild"
## On a journey into the wilds.
const AWAY: String = "away"

static var _data: Dictionary = {}

var run: RefCounted
## id -> {id, name, how, day (it left), kaiju, children (ids)}, oldest first.
var pages: Dictionary = {}
var _blood: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


static func of(from: RefCounted) -> RefCounted:
	var it: RefCounted = load("res://scripts/rules/book.gd").new()
	it.run = from
	it._gather()
	return it


func _gather() -> void:
	var found: Dictionary = {}
	for one: Dictionary in run.gone:
		found[one.id] = {"id": one.id, "name": one.name, "how": one.how, "day": one.day, "kaiju": Kaiju.from_snapshot(one.kaiju)}
	for exile: Dictionary in run.exiles:
		if found.has(exile.kaiju.id):
			found[exile.kaiju.id].how = WILD
	for kaiju: RefCounted in run.living():
		var how: String = HERE if kaiju in run.roster else (MEADOW if kaiju in run.breeders() else AWAY)
		found[kaiju.id] = {"id": kaiju.id, "name": kaiju.genome.name, "how": how, "day": 0, "kaiju": kaiju}
	var ids: Array = found.keys()
	ids.sort()
	for id: int in ids:
		pages[id] = found[id]
		pages[id].children = []
		for parent: int in found[id].kaiju.parents:
			if pages.has(parent):
				pages[parent].children.append(id)


func is_living(id: int) -> bool:
	return pages[id].how in [HERE, MEADOW, WILD, AWAY]


## Its parents that the book knows, or none for one from the wild.
func parents(id: int) -> Array:
	return pages[id].kaiju.parents.filter(func(parent: int) -> bool: return pages.has(parent))


## Hatched in the wilds of someone the book knows and someone it never will.
func is_half_known(id: int) -> bool:
	return pages[id].kaiju.found != "" and parents(id).size() == 1


## The title its life earned, or "": the grandest one only.
static func title(kaiju: RefCounted) -> String:
	for one: Dictionary in data().titles:
		if Growth.answer(kaiju, one) >= 1.0:
			return one.name
	return ""


# --- houses ---

## How much of it goes back to each founder: id -> share, together 1.
func blood(id: int) -> Dictionary:
	if _blood.has(id):
		return _blood[id]
	var mix: Dictionary = {}
	var from: Array = parents(id)
	if from.is_empty():
		mix[id] = 1.0
	elif is_half_known(id):
		# The other half goes back to its own egg.
		mix[id] = 0.5
	for parent: int in from:
		var theirs: Dictionary = blood(parent)
		for founder: int in theirs:
			mix[founder] = mix.get(founder, 0.0) + theirs[founder] / (2 if is_half_known(id) else from.size())
	_blood[id] = mix
	return mix


## Every house, the strongest first and the extinct last: {founder, share (of the
## blood of all living), living (how many carry it), waits (only in an egg),
## last (who was the last of it) and day, for an extinct one}.
func houses() -> Array[Dictionary]:
	var living: Array = pages.keys().filter(is_living)
	var in_eggs: Dictionary = {}
	for egg: Dictionary in run.eggs:
		for parent: Variant in egg.parents:
			if pages.has(int(parent)):
				in_eggs.merge(blood(int(parent)))
	var found: Array[Dictionary] = []
	for id: int in pages:
		if not parents(id).is_empty() and not is_half_known(id):
			continue
		var house: Dictionary = {"founder": id, "share": 0.0, "living": 0, "waits": false, "last": 0, "day": 0}
		for one: int in living:
			if blood(one).has(id):
				house.share += blood(one)[id] / living.size()
				house.living += 1
		if house.living == 0:
			house.waits = in_eggs.has(id)
			for one: int in pages:
				if blood(one).has(id) and pages[one].day >= house.day:
					house.last = one
					house.day = pages[one].day
		found.append(house)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.share > b.share if a.share != b.share else a.founder < b.founder)
	return found


static func is_extinct(house: Dictionary) -> bool:
	return house.living == 0 and not house.waits


# --- mutations ---

## Who a gene began in as a mutation, or 0 when it came from the wild or was
## acquired in a life. `index` is 0 for the gene that shows, 1 for the hidden one.
func began_in(id: int, slot: String, index: int) -> int:
	var at: int = id
	while pages.has(at):
		var genome: RefCounted = pages[at].kaiju.genome
		var origin: String = (genome.origins if index == 0 else genome.hidden_origins).get(slot, "")
		if origin == "mutation":
			return at
		# Acquired parts can come from a parent's earlier form as well.
		if origin == "" or origin.ends_with("acquired") or pages[at].kaiju.parents.size() < 2:
			return 0
		at = pages[at].kaiju.parents[0 if origin.begins_with("A") else 1]
		index = 1 if origin.ends_with("hidden") else 0
	return 0


## Every mutation there was, newest first: {first (who had it), slot, gene,
## name, shown (living ids that show it), carried (living ids known to hide it)}.
func mutations() -> Array[Dictionary]:
	var found: Dictionary = {}
	for id: int in pages:
		for slot: String in Genes.SLOTS + ["element"]:
			for index in range(2):
				var first: int = began_in(id, slot, index)
				if first == 0:
					continue
				var key: Array = [first, slot]
				if not found.has(key):
					var genes: RefCounted = pages[first].kaiju.genome
					var gene: String = genes.element[0] if slot == "element" else genes.part(slot)
					found[key] = {"first": first, "slot": slot, "gene": gene, "shown": [], "carried": [],
						"name": Genes.element(gene).name if slot == "element" else Genes.part_name(slot, gene)}
				if pages[id].how not in [HERE, MEADOW]:
					continue
				if index == 0:
					found[key].shown.append(id)
				elif Knowledge.hidden_gene(run, pages[id].kaiju, slot) and id not in found[key].shown:
					found[key].carried.append(id)
	var list: Array[Dictionary] = []
	list.assign(found.values())
	list.reverse()
	return list


# --- firsts ---

## What of the great unknown has been found: {forms (id -> how many elements it
## was seen in), compounds (ids), powers (id -> elements), realm,
## legends and species (ids)}.
func discoveries() -> Dictionary:
	var found: Dictionary = {"forms": {}, "compounds": [], "powers": {}, "realm": 0, "legends": [], "species": []}
	for key: String in run.firsts:
		var words: PackedStringArray = key.split(":")
		if words[0] == "realm":
			found.realm = maxi(found.realm, int(words[1]))
		elif words[0] == "legend":
			found.legends.append(words[1])
		elif words[0] == "species":
			found.species.append(words[1])
		elif words[0] == "element":
			found.compounds.append(words[1])
		elif words[0] == "power":
			found.powers[words[1]] = found.powers.get(words[1], []) + [words[2]]
		elif words.size() == 2 and Genes.data().forms.has(words[1]):
			found.forms[words[1]] = found.forms.get(words[1], 0) + 1
	return found


static func problems() -> Array[String]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary or not parsed.get("titles") is Array:
		return ["titles.json is damaged"]
	var errors: Array[String] = []
	for one: Variant in parsed.titles:
		if not one is Dictionary or not one.has_all(["id", "name", "life"]) or one.life.is_empty():
			errors.append("titles.json: a title is damaged")
	return errors


## The first hatch of a variation, or of the first there ever was: {id, trait, baby,
## name, day, a, b (its parents' names then)}, or {}.
static func first_hatch(run_state: RefCounted, variation: String = "") -> Dictionary:
	var record: Dictionary = run_state.first_hatch
	if not record.is_empty() and variation != "" and record.id != variation:
		record = run_state.other_hatches.get(variation, {})
	if record.is_empty():
		return {}
	var baby: RefCounted = Kaiju.from_snapshot(record.child)
	return {"id": record.id, "baby": baby, "name": baby.genome.name, "trait": Variations.one(record.id).name,
		"day": int(record.day), "a": record.parents[0], "b": record.parents[1]}


static func hatch_records(run_state: RefCounted) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var first: Dictionary = first_hatch(run_state)
	if not first.is_empty():
		found.append(first)
	for id: String in run_state.other_hatches:
		found.append(first_hatch(run_state, id))
	return found


## Close family first, then everyone else with a common founder.
func relatives(id: int) -> Array[int]:
	var result: Array[int] = [id]
	for other: int in parents(id) + pages[id].children:
		if other not in result:
			result.append(other)
	var founders: Dictionary = blood(id)
	for other: int in pages:
		if other not in result and blood(other).keys().any(func(key: int) -> bool: return founders.has(key)):
			result.append(other)
	return result


## Hatched children only. Both parents must have their own pages.
func siblings(id: int) -> Array[int]:
	var pair: Array = parents(id)
	var group: Array[int] = []
	if pair.size() != 2 or pair[0] == pair[1]:
		return group
	for other: int in pages[pair[0]].children:
		var known: Array = parents(other)
		if known.size() == 2 and pair[1] in known:
			group.append(other)
	return group
