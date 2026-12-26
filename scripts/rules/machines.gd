extends RefCounted
## What the lab can buy with its funding. A machine on a training ground makes
## work there less tiring, for everyone. Each is bought once and for good.
## Rules code: no scene tree, no Time and no global randomness.
const Genes = preload("res://scripts/rules/genes.gd")
const FACILITIES: Array[String] = ["spa", "treatment", "garden", "academy"]
const PATH: String = "res://data/machines.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


static func one(id: String) -> Dictionary:
	return data().machines[id]


static func mixer(place: String) -> String:
	return place + "_mixer"


## Every machine, or only those for one training ground.
static func all(ground: String = "") -> Array:
	return data().machines.keys().filter(func(id: String) -> bool: return ground in ["", one(id).get("ground", "")])


## What can be seen in the catalog: a better version only once its forerunner is
## here, which then makes way for it.
static func offered(run: RefCounted, ground: String = "") -> Array:
	return all(ground).filter(func(id: String) -> bool: 
		if one(id).has("mixes"):
			return one(id).mixes in run.machines
		return one(id).get("after", "") in [""] + Array(run.machines) \
				and not run.machines.any(func(owned: String) -> bool: return one(owned).get("after", "") == id))


## Whether a training ground has its machine.
static func eases(run: RefCounted, ground: String) -> bool:
	return run.machines.any(func(id: String) -> bool: return one(id).get("ground", "") == ground)


## What the machines of a ground add to something, such as "places".
static func worth(run: RefCounted, what: String, ground: String) -> float:
	var total: float = 0.0
	for id: String in run.machines:
		if one(id).get("ground", "") == ground:
			total += float(one(id).get("does", {}).get(what, 0.0))
	return total


# --- works: made better without end, each step dearer and most worth less ---

static func works() -> Array:
	return data().works.keys()


static func work(id: String) -> Dictionary:
	return data().works[id]


static func level(run: RefCounted, id: String) -> int:
	return run.works.get(id, 0)


## Facility upgrades share the saved improvement levels with paddock works.
static func facility_value(levels: Dictionary, place: String, kind: String) -> int:
	var base: int = int(one(place).places) if kind == "places" else int(data().infusion_days)
	return base + int(levels.get(place + ":" + kind, 0))


static func upgrade_price(run: RefCounted, place: String, kind: String) -> int:
	if place not in FACILITIES or place not in run.machines or kind not in data().facility_upgrades:
		return 0
	var prices: Array = data().facility_upgrades[kind]
	var step: int = level(run, place + ":" + kind)
	return int(prices[step]) if step < prices.size() else 0


static func upgrade(run: RefCounted, place: String, kind: String) -> bool:
	var price: int = upgrade_price(run, place, kind)
	if price <= 0 or run.funds < price:
		return false
	run.funds -= price
	var key: String = place + ":" + kind
	run.works[key] = level(run, key) + 1
	if kind == "days" and place in run.infusions:
		run.infusions[place].days += 1
	return true


## What a work is worth, now or `more` levels on. It nears its most and never
## gets there, or adds the same each time.
static func value(run: RefCounted, id: String, more: int = 0) -> float:
	var steps: int = level(run, id) + more
	if work(id).has("each"):
		return float(work(id).each) * steps
	return float(work(id).most) * (1.0 - pow(float(work(id).left), steps))


static func work_price(run: RefCounted, id: String) -> int:
	return roundi(float(work(id).price) * pow(float(work(id).dearer), level(run, id)))


static func improve(run: RefCounted, id: String) -> bool:
	var price: int = work_price(run, id)
	if run.funds < price:
		return false
	run.funds -= price
	run.works[id] = level(run, id) + 1
	return true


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
	if typeof(parsed.get("infusion_days")) not in [TYPE_FLOAT, TYPE_INT] or parsed.infusion_days < 1 or parsed.infusion_days != int(parsed.infusion_days):
		errors.append("machines.json: invalid infusion duration")
	for kind: String in ["places", "days"]:
		var prices: Variant = parsed.get("facility_upgrades", {}).get(kind)
		if not prices is Array or prices.is_empty() or not prices.all(func(price: Variant) -> bool:
			return typeof(price) in [TYPE_FLOAT, TYPE_INT] and price > 0 and price == int(price)):
			errors.append("machines.json: invalid upgrade prices for " + kind)
	for id: String in FACILITIES:
		if parsed.machines.get(mixer(id), {}).get("mixes", "") != id:
			errors.append("machines.json: missing mixer for " + id)
		var spec: Dictionary = parsed.machines.get(id, {})
		var required: Array = ["places", "dose"]
		if id != "treatment":
			required.append("insight")
		if id == "spa":
			required.append_array(["heal", "recovery"])
		if id == "academy":
			required.append("bonus")
		for key: String in required:
			if typeof(spec.get(key)) not in [TYPE_FLOAT, TYPE_INT] or spec[key] <= 0:
				errors.append("machines.json: %s needs a positive %s" % [id, key])
	for id: String in parsed.machines:
		for key: String in ["name", "text", "price"]:
			if not parsed.machines[id].has(key):
				errors.append("machines.json: %s has no %s" % [id, key])
		if parsed.machines[id].has("ground") and parsed.machines[id].ground not in Genes.STATS:
			errors.append("machines.json: %s is for an unknown ground" % id)
	if not parsed.get("works") is Dictionary:
		return errors + (["machines.json has no works"] as Array[String])
	for id: String in parsed.works:
		if not parsed.works[id].has_all(["name", "text", "price", "dearer"]) or not (parsed.works[id].has("each") or parsed.works[id].has_all(["most", "left"])):
			errors.append("machines.json: %s is not complete" % id)
	return errors
