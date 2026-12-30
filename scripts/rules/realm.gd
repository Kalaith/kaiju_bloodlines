extends RefCounted
## What lies past a final form: realm after realm, without a last one. Each
## multiplies what a kaiju is worth, gives it a gift and changes its body. How it
## stretches follows from its birth seed and the realm; the part it gains is
## picked by its life (growth.gd), or blindly here.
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


## A gift for a kaiju: any plain one, or one made for its element, form or power,
## which is so many times as likely.
static func random_gift(kaiju: RefCounted, rng: RandomNumberGenerator) -> String:
	var bag: Array[String] = []
	for id: String in data().gifts:
		if fits(id, kaiju):
			for i in range(int(data().fitting) if data().gifts[id].has("for") else 1):
				bag.append(id)
	return bag[rng.randi_range(0, bag.size() - 1)]


static func fits(id: String, kaiju: RefCounted) -> bool:
	var whom: Dictionary = data().gifts[id].get("for", {})
	if whom.has("elements"):
		return Genes.makeup(kaiju.element()).any(func(one: String) -> bool: return one in whom.elements)
	if whom.has("forms"):
		return kaiju.form() in whom.forms
	if whom.has("powers"):
		return kaiju.powers().any(func(one: String) -> bool: return whom.powers.is_empty() or one in whom.powers)
	return true


## What the realms so far did to its proportions (proportion -> factor).
static func stretch(genome: RefCounted, realm: int) -> Dictionary:
	var changed: Dictionary = {}
	for step in range(1, realm + 1):
		var rng: RandomNumberGenerator = _luck(genome, "realm", step)
		for i in range(2):
			var key: String = STRETCHED[rng.randi_range(0, STRETCHED.size() - 1)]
			var much: float = rng.randf_range(float(data().stretch[0]), float(data().stretch[1]))
			changed[key] = minf(changed.get(key, 1.0) * much, float(data().stretch_most))
	return changed


## A new part for one whose life calls for none: {slot, part}.
static func blind_part(genome: RefCounted, realm: int, now: Dictionary) -> Dictionary:
	var rng: RandomNumberGenerator = _luck(genome, "part", realm)
	var slot: String = SLOTS[rng.randi_range(0, SLOTS.size() - 1)]
	var parts: Array = Genes.rolled_parts(slot).filter(func(part: String) -> bool: return part != "none" and part != now[slot])
	return {"slot": slot, "part": parts[rng.randi_range(0, parts.size() - 1)]}


## More limbs, now and then, or "none".
static func blind_limbs(genome: RefCounted, realm: int) -> String:
	var rng: RandomNumberGenerator = _luck(genome, "limbs", realm)
	if rng.randf() >= float(data().limb_chance):
		return "none"
	return ["arms", "heads", "legs"][rng.randi_range(0, 2)]


static func _luck(genome: RefCounted, what: String, realm: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([genome.seed_value, what, realm])
	return rng


static func problems() -> Array[String]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary:
		return ["realms.json is not a JSON object"]
	var errors: Array[String] = []
	for key: String in ["step", "insight", "training_kept", "first_form", "first_realm", "size_most", "limb_chance", "stretch", "stretch_most", "rivals", "fitting", "gifts"]:
		if not parsed.has(key):
			errors.append("realms.json: %s is missing" % key)
	for id: String in parsed.get("gifts", {}):
		var whom: Dictionary = parsed.gifts[id].get("for", {})
		if not (whom.get("elements", []).all(func(one: String) -> bool: return Genes.data().elements.has(one)) and whom.get("forms", []).all(func(one: String) -> bool: return Genes.data().forms.has(one))
				and whom.get("powers", []).all(func(one: String) -> bool: return one in Genes.parts("organ"))):
			errors.append("realms.json: gift %s is for something unknown" % id)
	return errors
