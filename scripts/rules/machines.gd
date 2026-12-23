extends RefCounted
## What the lab can buy with its funding. A machine on a training ground makes
## work there less tiring, for everyone. Each is bought once and for good.
## Rules code: no scene tree, no Time and no global randomness.
const Genes = preload("res://scripts/rules/genes.gd")
const PATH: String = "res://data/machines.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


static func one(id: String) -> Dictionary:
	return data().machines[id]


## Every machine, or only those for one training ground.
static func all(ground: String = "") -> Array:
	return data().machines.keys().filter(func(id: String) -> bool: return ground in ["", one(id).get("ground", "")])


## What can be seen in the catalog: a better version only once its forerunner is
## here, which then makes way for it.
static func offered(run: RefCounted, ground: String = "") -> Array:
	return all(ground).filter(func(id: String) -> bool: 
		return one(id).get("after", "") in [""] + Array(run.machines) \
				and not run.machines.any(func(owned: String) -> bool: return one(owned).get("after", "") == id))


## Whether a training ground has its machine.
static func eases(run: RefCounted, ground: String) -> bool:
	return run.machines.any(func(id: String) -> bool: return one(id).get("ground", "") == ground)


## "" when it can be bought now, or the label key that says why not.
static func block(run: RefCounted, id: String) -> String:
	if id in run.machines:
		return "machine_owned"
	if id not in offered(run):
		return "machine_unknown"
	return "" if run.funds >= int(one(id).price) else "machine_poor"


static func buy(run: RefCounted, id: String) -> bool:
	if block(run, id) != "":
		return false
	run.funds -= int(one(id).price)
	run.machines.append(id)
	return true


static func problems() -> Array[String]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary or not parsed.get("machines") is Dictionary or not parsed.has("tiring"):
		return ["machines.json is damaged"]
	var errors: Array[String] = []
	for id: String in parsed.machines:
		for key: String in ["name", "text", "price"]:
			if not parsed.machines[id].has(key):
				errors.append("machines.json: %s has no %s" % [id, key])
		if parsed.machines[id].has("ground") and parsed.machines[id].ground not in Genes.STATS:
			errors.append("machines.json: %s is for an unknown ground" % id)
	return errors
