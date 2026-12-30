extends RefCounted
## Parts that grow from living. What a kaiju went through (life.gd) calls for a
## part that answers it (data/growth.json), and one night that part grows: once
## before it evolves and once in each form. A new realm picks its part the same
## way, or blindly when its life calls for nothing. Here too: how a sleeping
## second organ wakes.
## Rules code: no scene tree, no Time and no global randomness.
const Genes = preload("res://scripts/rules/genes.gd")
const Life = preload("res://scripts/rules/life.gd")
const Realm = preload("res://scripts/rules/realm.gd")
const PATH: String = "res://data/growth.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


## How far its life goes towards a call: 1 when just enough. A name can be
## several, "downs|raid_downs", or all that start alike, "rampage:*".
static func answer(kaiju: RefCounted, call_data: Dictionary) -> float:
	if call_data.get("suits", "") == "born_claws":
		if kaiju.parts().arms != "claws" or kaiju.genome.part("arms") != "claws" \
				or float(kaiju.genome.shape.arm_girth) < float(data().digging_girth):
			return 0.0
	var least: float = INF
	for names: String in call_data.life:
		var much: int = 0
		for one: String in names.split("|"):
			much += Life.all_of(kaiju, one.trim_suffix("*")) if one.ends_with("*") else Life.of(kaiju, one)
		least = minf(least, much / float(call_data.life[names]))
	return least


## The part its life calls for loudest, as {slot, part}, or {}. Never where its
## form has just put something, and rare parts only where there is nothing.
static func called_for(kaiju: RefCounted) -> Dictionary:
	var now: Dictionary = kaiju.parts()
	var taken: Dictionary = {} if kaiju.form() == "" else Genes.form(kaiju.form()).parts
	var best: Dictionary = {}
	var most: float = 1.0
	for one: Dictionary in data().calls:
		# A form with ordinary claws can still wear them into digging claws.
		var fits_form: bool = one.get("suits", "") == "born_claws" and now[one.slot] == "claws"
		if (taken.has(one.slot) and not fits_form) or now[one.slot] == one.part or (one.slot in Genes.RARE and now[one.slot] != "none"):
			continue
		var much: float = answer(kaiju, one)
		if much > most or (much >= most and best.is_empty()):
			most = much
			best = {"slot": one.slot, "part": one.part}
	return best


## A night in which it may grow something. Returns {slot, part}, or {}.
static func night(kaiju: RefCounted, rng: RandomNumberGenerator) -> Dictionary:
	if not kaiju.is_adult() or kaiju.realm > 0 or kaiju.grown.any(func(one: Dictionary) -> bool: return one.stage == kaiju.forms.size() and not is_adaptation(one)):
		return {}
	var part: Dictionary = called_for(kaiju)
	if part.is_empty() or rng.randf() >= float(data().chance):
		return {}
	add(kaiju, part)
	return part


## An ordinary part that a way of living reshapes. It does what the part did, so
## it takes nobody's growth: once a stage, beside whatever else grows there.
static func is_adaptation(grown: Dictionary) -> bool:
	return data().adaptations.any(func(one: Dictionary) -> bool: return one.part == grown.part and one.slot == grown.slot)


## The adaptation its life has earned, the most lived first, or {}. Only a part it
## was born with and still shows can change, and only once.
static func adaptation_for(kaiju: RefCounted) -> Dictionary:
	var now: Dictionary = kaiju.parts()
	var best: Dictionary = {}
	var most: float = 1.0
	for one: Dictionary in data().adaptations:
		var part: String = now[one.slot]
		if part != kaiju.genome.part(one.slot) or part in Genes.data().acquired or part != one.get("from", part):
			continue
		var much: float = answer(kaiju, one)
		if much > most or (much >= most and best.is_empty()):
			most = much
			best = {"slot": one.slot, "part": one.part}
	return best


## A night in which it may adapt. The luck is its own, so that nothing else rolled
## that night changes. Returns {slot, part}, or {}.
static func adapt(kaiju: RefCounted) -> Dictionary:
	if not kaiju.is_adult() or kaiju.realm > 0 or kaiju.grown.any(func(one: Dictionary) -> bool: return one.stage == kaiju.forms.size() and is_adaptation(one)):
		return {}
	var part: Dictionary = adaptation_for(kaiju)
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([kaiju.genome.seed_value, kaiju.age, "adapt"])
	if part.is_empty() or luck.randf() >= float(data().chance):
		return {}
	add(kaiju, part)
	return part


static func add(kaiju: RefCounted, part: Dictionary) -> void:
	kaiju.grown.append({"slot": part.slot, "part": part.part, "stage": kaiju.forms.size(), "realm": kaiju.realm})


## What the realm it just entered gives it.
static func enter_realm(kaiju: RefCounted) -> void:
	var part: Dictionary = called_for(kaiju)
	add(kaiju, part if not part.is_empty() else Realm.blind_part(kaiju.genome, kaiju.realm, kaiju.parts()))
	if kaiju.parts().limbs == "none":
		var limbs: String = Realm.blind_limbs(kaiju.genome, kaiju.realm)
		if limbs != "none":
			add(kaiju, {"slot": "limbs", "part": limbs})


## Whether its sleeping organ wakes tonight: only after evolving, and only in
## one that has had a hard life. A new realm shakes it harder.
static func wakes(kaiju: RefCounted, new_realm: bool, rng: RandomNumberGenerator) -> bool:
	if kaiju.woken or kaiju.forms.is_empty() or kaiju.sleeping_organ() == "none":
		return false
	var hard: bool = Life.of(kaiju, Life.DOWNS) + Life.of(kaiju, Life.RAID_DOWNS) > 0 \
			or Life.of(kaiju, Life.FIGHTS) + Life.of(kaiju, Life.RAIDS) >= int(data().wake_battles)
	if not new_realm and not hard:
		return false
	if rng.randf() >= float(data().wake_realm if new_realm else data().wake):
		return false
	kaiju.woken = true
	return true


static func is_sound(grown: Variant) -> bool:
	return grown is Array and grown.all(func(one: Variant) -> bool:
		return one is Dictionary and one.has_all(["slot", "part", "stage", "realm"]) and one.slot is String \
				and one.slot in Genes.SLOTS + Genes.RARE and one.part in Genes.parts(one.slot) \
				and (one.stage is int or one.stage is float) and (one.realm is int or one.realm is float))


static func problems() -> Array[String]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary or not parsed.has_all(["chance", "wake", "wake_realm", "wake_battles", "digging_girth", "calls", "adaptations"]):
		return ["growth.json is damaged"]
	var errors: Array[String] = []
	for one: Dictionary in parsed.calls:
		if not one.has_all(["slot", "part", "life"]) or one.life.is_empty() or one.part not in Genes.parts(one.slot):
			errors.append("growth.json: a call for %s is damaged" % one.get("part", "nothing"))
	for one: Dictionary in parsed.adaptations:
		if not one.has_all(["slot", "part", "life"]) or one.life.is_empty() or one.part not in Genes.parts(one.slot) \
				or one.part not in Genes.data().acquired or (one.has("from") and one.from not in Genes.rolled_parts(one.slot)):
			errors.append("growth.json: an adaptation of %s is damaged" % one.get("part", "nothing"))
	return errors
