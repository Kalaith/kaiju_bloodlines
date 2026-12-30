extends RefCounted
## Traits only breeding can produce: a shown and a hidden gene that together change
## how the shown part looks (`variations` in data/genes.json). The part does what it
## always did. Here: who shows one, and the first hatch of each, kept for good.
## Nothing in the game says what makes them.
## Rules code: no scene tree, no Time and no global randomness.
const Genes = preload("res://scripts/rules/genes.gd")


## The variation its genes make in a slot, or {}. Only inherited pairs count: wild
## kaiju have no origins, and a mutation is nobody's inheritance.
static func of(genome: RefCounted, slot: String) -> Dictionary:
	if genome.origins.get(slot, "mutation") == "mutation" or not genome.hidden_origins.has(slot):
		return {}
	for row: Dictionary in Genes.data().variations:
		if row.slot == slot and genome.slots[slot] == [row.shown, row.hidden]:
			return row
	return {}


static func one(id: String) -> Dictionary:
	for row: Dictionary in Genes.data().variations:
		if row.id == id:
			return row
	return {}


## What can be seen in the body in front of us: not under a form or a part grown over it.
static func visible(kaiju: RefCounted, slot: String) -> Dictionary:
	if kaiju.parents.size() != 2 or kaiju.parts()[slot] != kaiju.genome.part(slot):
		return {}
	return of(kaiju.genome, slot)


static func all_visible(kaiju: RefCounted) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for slot in Genes.SLOTS:
		var row: Dictionary = visible(kaiju, slot)
		if not row.is_empty():
			found.append(row)
	return found


## Keeps the first hatch of each as it looked that morning. One child can be the
## first of two.
static func remember(run: RefCounted, child: RefCounted) -> void:
	for row: Dictionary in all_visible(child):
		var record: Dictionary = {"id": row.id, "day": run.day, "child": child.snapshot(),
			"parents": [run.name_of(child.parents[0]), run.name_of(child.parents[1])]}
		if run.first_hatch.is_empty():
			run.first_hatch = record
		elif run.first_hatch.id != row.id and not run.other_hatches.has(row.id):
			run.other_hatches[row.id] = record


## Whether a saved record's child, already found sound, shows what it is kept for.
static func is_first_of(kaiju: RefCounted, id: Variant) -> bool:
	return all_visible(kaiju).any(func(row: Dictionary) -> bool: return row.id == id)


static func problems(rows: Variant) -> Array[String]:
	if not rows is Array or rows.is_empty():
		return ["genes.json: missing variations"]
	var ids: Array[String] = []
	var pairs: Array = []
	for row: Variant in rows:
		if not row is Dictionary or not row.get("id") is String or not row.get("name") is String \
				or row.name.strip_edges().is_empty() or not row.get("angle") is float or row.get("slot") not in Genes.SLOTS \
				or row.get("shown") not in Genes.parts(row.slot) or row.get("hidden") not in Genes.parts(row.slot) or row.hidden == row.shown:
			return ["genes.json: a variation is damaged"]
		var pair: Array = [row.slot, row.shown, row.hidden]
		if row.id in ids or pair in pairs:
			return ["genes.json: conflicting variations"]
		ids.append(row.id)
		pairs.append(pair)
	return []
