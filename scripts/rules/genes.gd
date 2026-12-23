extends RefCounted
## The gene catalog, read once from data/genes.json.
const JsonIO = preload("res://addons/hatchery/core/json_io.gd")
const PATH: String = "res://data/genes.json"

## Body measurements that blend between parents.
const SHAPE: Array[String] = ["pitch", "torso", "chest", "hips", "neck", "head", "arm",
	"arm_girth", "leg", "leg_girth", "tail", "tail_girth", "plant"]
const SLOTS: Array[String] = ["head", "horns", "arms", "back", "tail", "pattern"]
const STATS: Array[String] = ["power", "guard", "reflex", "endurance"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


static func parts(slot: String) -> Array:
	return data().slots[slot].parts.keys()


static func part_name(slot: String, id: String) -> String:
	return data().slots[slot].parts[id]


static func slot_name(slot: String) -> String:
	return data().slots[slot].name


static func element(id: String) -> Dictionary:
	return data().elements[id]


static func form(id: String) -> Dictionary:
	return data().forms[id]


## The forms that follow `id`; "" for a kaiju that has not evolved.
static func forms_after(id: String) -> Array[String]:
	var found: Array[String] = []
	for next: String in data().forms:
		if data().forms[next].after == id:
			found.append(next)
	return found


static func breeding(key: String) -> Variant:
	return data().breeding[key]


## Problems in the catalog; empty when every kaiju can be built from it.
static func problems() -> Array[String]:
	var errors: Array[String] = []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary:
		return ["genes.json is not a JSON object"]
	for key: String in ["frames", "slots", "elements", "stats", "forms", "breeding"]:
		if not parsed.get(key) is Dictionary or parsed[key].is_empty():
			errors.append("genes.json: %s is missing" % key)
	if not errors.is_empty():
		return errors
	for id: String in parsed.frames:
		for key: String in SHAPE:
			if not parsed.frames[id].has(key):
				errors.append("genes.json: frame %s has no %s" % [id, key])
	for slot: String in SLOTS:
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
	for id: String in parsed.elements:
		for key: String in ["name", "hide", "belly", "mark", "glow", "horn", "fed"]:
			if not parsed.elements[id].has(key):
				errors.append("genes.json: element %s has no %s" % [id, key])
	return errors
