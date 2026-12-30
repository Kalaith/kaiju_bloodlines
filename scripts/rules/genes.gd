extends RefCounted
## The gene catalog, read once from data/genes.json.
const JsonIO = preload("res://addons/hatchery/core/json_io.gd")
const PATH: String = "res://data/genes.json"

## Body measurements that blend between parents.
const SHAPE: Array[String] = ["pitch", "torso", "chest", "hips", "neck", "head", "arm",
	"arm_girth", "leg", "leg_girth", "tail", "tail_girth", "plant"]
const SLOTS: Array[String] = ["head", "horns", "arms", "back", "tail", "pattern"]
## Slots nobody can see from outside, "none" in every wild kaiju. Mutation never
## fills them: what is in them was founded by someone's evolution.
const INNER: Array[String] = ["organ"]
## What wild kaiju never have and mutation never gives: only forms, realms and
## a life that calls for it (see growth.gd). Inherited like the rest.
const RARE: Array[String] = ["organ", "limbs", "senses", "species"]
const STATS: Array[String] = ["power", "guard", "reflex", "endurance"]

static var _data: Dictionary = {}
static var _compounds: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


static func parts(slot: String) -> Array:
	return data().slots[slot].parts.keys()


static func rolled_parts(slot: String) -> Array:
	return parts(slot).filter(func(part: String) -> bool: return part not in data().acquired)


static func part_name(slot: String, id: String) -> String:
	return data().slots[slot].parts[id]


static func slot_name(slot: String) -> String:
	return data().slots[slot].name


## An element or a compound of two. Compounds are written down with one set of
## colours; here they get the same shape as an element.
static func element(id: String) -> Dictionary:
	if data().elements.has(id):
		return data().elements[id]
	if not _compounds.has(id):
		var made: Dictionary = data().compounds[id].duplicate()
		var hide := Color(made.hide)
		made.fed = {"hide": made.hide, "belly": made.belly, "mark": made.mark, "horn": made.horn}
		made.hide = [made.hide, hide.darkened(0.22).to_html(false), hide.lightened(0.16).to_html(false)]
		_compounds[id] = made
	return _compounds[id]


static func has_element(id: Variant) -> bool:
	return data().elements.has(id) or data().compounds.has(id)


## The plain elements it is made of: one, or two for a compound.
static func makeup(id: String) -> Array:
	return [id] if data().elements.has(id) else data().compounds[id].of


## The compound of two different elements.
static func compound(a: String, b: String) -> String:
	for id: String in data().compounds:
		if a in data().compounds[id].of and b in data().compounds[id].of:
			return id
	return ""


static func form(id: String) -> Dictionary:
	return data().forms[id]


## The forms that follow `id`; "" for a kaiju that has not evolved.
static func forms_after(id: String) -> Array[String]:
	var found: Array[String] = []
	for next: String in data().forms:
		if data().forms[next].after == id:
			found.append(next)
	return found


## Whether one that an element shows on can take a form. Half of a compound will
## do for a form of one element; a compound form asks for that very compound.
static func suits(id: String, shown: String) -> bool:
	var asked: String = form(id).get("element", "")
	return asked == "" or asked == shown or (shown != "" and asked in makeup(shown))


## One that asks for a compound and a power, which nothing in the game lists.
static func is_hidden(id: String) -> bool:
	return form(id).has("element") and form(id).has("organs")


## Taken whenever it is open: it asks for an element or for organs as well.
static func is_rare(id: String) -> bool:
	return form(id).has("element") or form(id).has("organs")


static func breeding(key: String) -> Variant:
	return data().breeding[key]


## Problems in the catalog; empty when every kaiju can be built from it.
static func problems() -> Array[String]:
	var errors: Array[String] = []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary:
		return ["genes.json is not a JSON object"]
	for key: String in ["frames", "slots", "elements", "compounds", "stats", "forms", "breeding"]:
		if not parsed.get(key) is Dictionary or parsed[key].is_empty():
			errors.append("genes.json: %s is missing" % key)
	if not errors.is_empty():
		return errors
	if not parsed.get("acquired") is Array or not parsed.acquired.all(func(part: String) -> bool:
		return parsed.slots.values().any(func(slot: Dictionary) -> bool: return slot.parts.has(part))):
		errors.append("genes.json: unknown acquired part")
	errors.append_array(variation_problems(parsed.get("variations")))
	for id: String in parsed.frames:
		for key: String in SHAPE:
			if not parsed.frames[id].has(key):
				errors.append("genes.json: frame %s has no %s" % [id, key])
	for slot: String in SLOTS + RARE:
		if not parsed.slots.has(slot) or parsed.slots[slot].parts.is_empty():
			errors.append("genes.json: slot %s has no parts" % slot)
	for id: String in parsed.forms:
		var form_data: Dictionary = parsed.forms[id]
		for key: String in ["name", "after", "needs", "shape", "parts", "size"]:
			if not form_data.has(key):
				errors.append("genes.json: form %s has no %s" % [id, key])
				return errors
		if form_data.after != "" and not parsed.forms.has(form_data.after):
			errors.append("genes.json: form %s follows an unknown form" % id)
		for slot: String in form_data.parts:
			if not parsed.slots.has(slot) or not parsed.slots[slot].parts.has(form_data.parts[slot]):
				errors.append("genes.json: form %s has an unknown %s" % [id, slot])
		for organ: String in form_data.get("organs", []):
			if not parsed.slots.organ.parts.has(organ):
				errors.append("genes.json: form %s asks for an unknown organ" % id)
	for id: String in parsed.elements:
		for key: String in ["name", "hide", "belly", "mark", "glow", "horn", "fed"]:
			if not parsed.elements[id].has(key):
				errors.append("genes.json: element %s has no %s" % [id, key])
	for id: String in parsed.compounds:
		for key: String in ["name", "of", "hide", "belly", "mark", "glow", "horn"]:
			if not parsed.compounds[id].has(key):
				errors.append("genes.json: compound %s has no %s" % [id, key])
	for a: String in parsed.elements:
		for b: String in parsed.elements:
			var found: int = parsed.compounds.values().filter(func(one: Dictionary) -> bool: return a in one.get("of", []) and b in one.get("of", [])).size()
			if a < b and found != 1:
				errors.append("genes.json: %s and %s make %d compounds" % [a, b, found])
	return errors


static func variation_problems(rows: Variant) -> Array[String]:
	if not rows is Array or rows.is_empty():
		return ["genes.json: missing back variations"]
	var ids: Array[String] = []
	var pairs: Array = []
	for row: Variant in rows:
		if not row is Dictionary or row.get("id") not in ["plated_wings", "crested_sail"] or not row.get("name") is String \
				or row.name.strip_edges().is_empty() or row.get("shown") not in parts("back") \
				or row.get("hidden") not in parts("back") or row.hidden == row.shown:
			return ["genes.json: unknown back variation or part"]
		var pair: Array = [row.shown, row.hidden]
		if row.id in ids or pair in pairs:
			return ["genes.json: conflicting back variations"]
		ids.append(row.id)
		pairs.append(pair)
	return []
