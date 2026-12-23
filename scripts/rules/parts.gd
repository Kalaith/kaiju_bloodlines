extends RefCounted
## What each body part does: a small effect in fights, in the same words as the
## abilities of forms (see `Battle.TRAITS`), or in what tires and heals a kaiju.
## A part counts as it is now, whether born with, grown or given by a form.
## Rules code: no scene tree, no Time and no global randomness.
const Genes = preload("res://scripts/rules/genes.gd")
const PATH: String = "res://data/parts.json"
## Effects outside the blows of a fight: how much rampages tire it, how fast it
## rests, how many turns sooner its power comes, how much more essence does to it,
## how many days sooner it feels a raid, and what it finds on rampages.
const OTHERS: Array[String] = ["rampage", "rest", "sooner", "absorb", "warn", "find"]
## These add up; the other OTHERS multiply.
const ADDED: Array[String] = ["sooner", "warn", "find"]
## Where `Kaiju.working` puts an organ that has woken beside the first.
const SECOND: String = "organ2"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


static func one(slot: String, part: String) -> Dictionary:
	return data().get(slot, {}).get(part, {})


## What every part of this body does, one entry a part.
static func traits(parts: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for slot: String in data():
		if parts.has(slot):
			found.append(one(slot, parts[slot]))
	if parts.has(SECOND):
		found.append(one("organ", parts[SECOND]))
	return found


## All its parts' effect of one of the OTHERS: factors, or sums (ADDED).
static func worth(parts: Dictionary, key: String) -> float:
	var total: float = 0.0 if key in ADDED else 1.0
	for effect in traits(parts):
		if effect.has(key):
			total = total + float(effect[key]) if key in ADDED else total * float(effect[key])
	return total


static func problems(known: Array) -> Array[String]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary:
		return ["parts.json is not a JSON object"]
	var errors: Array[String] = []
	for slot: String in parsed:
		for part: String in Genes.parts(slot):
			if not parsed[slot].get(part) is Dictionary or not parsed[slot][part].has("text"):
				errors.append("parts.json: %s %s does nothing" % [slot, part])
				continue
			for key: String in parsed[slot][part]:
				if key != "text" and key not in known and key not in OTHERS:
					errors.append("parts.json: %s %s has an unknown effect %s" % [slot, part, key])
	return errors
