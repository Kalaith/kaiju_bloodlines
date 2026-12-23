extends RefCounted
## What lies past a final form: realm after realm, without a last one. Each
## multiplies what a kaiju is worth, gives it a gift and changes its body. The
## changes follow only from its birth seed and the realm, so they need no saving.
## Rules code: no scene tree, no Time and no global randomness.
const Genes = preload("res://scripts/rules/genes.gd")
const PATH: String = "res://data/realms.json"
## The slots a realm can put something new in.
const SLOTS: Array[String] = ["horns", "back", "tail", "arms"]
## The proportions it can stretch.
const STRETCHED: Array[String] = ["arm", "arm_girth", "tail", "tail_girth", "neck", "chest", "leg", "head"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


## What health and damage are multiplied by.
static func might(realm: int) -> float:
	return pow(float(data().step), realm)


## The insight it takes to leave this realm for the next.
static func needed(realm: int) -> float:
	return float(data().insight[0]) + float(data().insight[1]) * realm


## How much bigger it stands. The one thing with a limit, or nobody would fit.
static func size(realm: int) -> float:
	return 1.0 + float(data().size_most) * (1.0 - pow(0.8, realm))


## The realm rivals of a rank have reached.
static func of_rank(rank: int) -> int:
	var how: Dictionary = data().rivals
	return 0 if rank < int(how.from) else 1 + (rank - int(how.from)) / int(how.each)


static func random_gift(rng: RandomNumberGenerator) -> String:
	var all: Array = data().gifts.keys()
	return all[rng.randi_range(0, all.size() - 1)]


## Everything the realms so far changed: {parts (slot -> part), stretch
## (proportion -> factor), arms2, heads}.
static func body(genome: RefCounted, realm: int) -> Dictionary:
	var changed: Dictionary = {"parts": {}, "stretch": {}, "arms2": false, "heads": false}
	var rng := RandomNumberGenerator.new()
	for step in range(1, realm + 1):
		rng.seed = hash([genome.seed_value, "realm", step])
		var slot: String = SLOTS[rng.randi_range(0, SLOTS.size() - 1)]
		var now: String = changed.parts.get(slot, genome.part(slot))
		var parts: Array = Genes.parts(slot).filter(func(part: String) -> bool: return part != "none" and part != now)
		changed.parts[slot] = parts[rng.randi_range(0, parts.size() - 1)]
		for i in range(2):
			var key: String = STRETCHED[rng.randi_range(0, STRETCHED.size() - 1)]
			var much: float = rng.randf_range(float(data().stretch[0]), float(data().stretch[1]))
			changed.stretch[key] = minf(changed.stretch.get(key, 1.0) * much, float(data().stretch_most))
		if rng.randf() < float(data().limb_chance):
			changed["arms2" if rng.randf() < 0.5 else "heads"] = true
	return changed


static func problems() -> Array[String]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary:
		return ["realms.json is not a JSON object"]
	var errors: Array[String] = []
	for key: String in ["step", "insight", "training_kept", "first_form", "first_realm", "size_most", "limb_chance", "stretch", "stretch_most", "rivals", "gifts"]:
		if not parsed.has(key):
			errors.append("realms.json: %s is missing" % key)
	return errors
