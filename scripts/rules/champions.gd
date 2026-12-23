extends RefCounted
## Named rivals: every few challenges someone leads the team who has a name, a
## body like no other and, if there is one left, a power the player has not seen
## (data/champions.json). They show what is possible and explain nothing. Whom
## the player met is kept in the save, so the same one waits after a defeat.
## Rules code: no scene tree, no Time and no global randomness.
const Genes = preload("res://scripts/rules/genes.gd")
const Powers = preload("res://scripts/rules/powers.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")
const PATH: String = "res://data/champions.json"
const POWER: String = "power:"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


static func one(id: String) -> Dictionary:
	return data().champions[id]


static func exists(id: Variant) -> bool:
	return id is String and data().champions.has(id)


## Whether a champion leads the challenge of this rank.
static func leads(rank: int) -> bool:
	return rank >= int(data().first) and (rank - int(data().first)) % int(data().every) == 0


## The champion of the run's rank, or "". It is chosen the first time it is
## asked for.
static func of(run: RefCounted) -> String:
	if not leads(run.rank):
		return ""
	var at: int = (run.rank - int(data().first)) / int(data().every)
	while run.champions.size() <= at:
		run.champions.append(_next(run))
	return run.champions[at]


## Someone new with an unseen power, else someone new, else whoever was met
## longest ago.
static func _next(run: RefCounted) -> String:
	var fresh: Array = data().champions.keys().filter(func(id: String) -> bool: return id not in run.champions)
	if fresh.is_empty():
		return run.champions[-data().champions.size()]
	var unseen: Array = fresh.filter(func(id: String) -> bool: return POWER + one(id).parts.organ not in run.seen)
	var from: Array = fresh if unseen.is_empty() else unseen
	return from[absi(hash([run.seed_value, "champion", run.champions.size()])) % from.size()]


## Whether it was beaten before: it is back.
static func is_back(run: RefCounted) -> bool:
	return run.champions.count(of(run)) > 1


## Turns a rival of the usual strength into one. It keeps its training, and is
## as far evolved as its rank.
static func dress(rival: RefCounted, id: String) -> RefCounted:
	var how: Dictionary = one(id)
	var genome: RefCounted = rival.genome
	genome.name = how.name
	genome.element = [how.element, how.element]
	genome.hide = int(how.hide)
	# A power is worth something, so its body is worth a little less.
	for stat: String in genome.potential:
		genome.potential[stat] = roundi(genome.potential[stat] * float(data().potential))
	genome.attuned = maxf(genome.attuned, Balance.number("essence.shows_at"))
	var form: String = how.form if rival.forms.size() > 1 else String(Genes.form(how.form).after)
	var it: RefCounted = rival.make(genome, 1.0)
	it.raised = rival.raised.duplicate()
	it = it.imagined(form)
	it.realm = rival.realm
	it.gifts.assign(rival.gifts)
	for slot: String in how.parts:
		it.grown.append({"slot": slot, "part": how.parts[slot], "stage": it.forms.size(), "realm": 0})
	return it


static func problems() -> Array[String]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary or not parsed.get("champions") is Dictionary or parsed.champions.is_empty():
		return ["champions.json is not a JSON object with champions"]
	var errors: Array[String] = []
	for key: String in ["first", "every", "prize", "potential"]:
		if not parsed.has(key):
			errors.append("champions.json: %s is missing" % key)
	for id: String in parsed.champions:
		var how: Dictionary = parsed.champions[id]
		for key: String in ["name", "line", "beaten", "element", "form", "hide", "parts"]:
			if not how.has(key):
				errors.append("champions.json: %s has no %s" % [id, key])
				return errors
		if not Genes.data().elements.has(how.element):
			errors.append("champions.json: %s is of no element" % id)
		if not Genes.data().forms.has(how.form) or Genes.form(how.form).after == "" or Genes.is_rare(how.form):
			errors.append("champions.json: %s needs a final form anyone can take" % id)
		if not Powers.is_power(how.parts.get("organ", "")):
			errors.append("champions.json: %s has no power" % id)
		for slot: String in how.parts:
			if slot not in Genes.SLOTS + Genes.RARE or how.parts[slot] not in Genes.parts(slot):
				errors.append("champions.json: %s has no such %s" % [id, slot])
	return errors
