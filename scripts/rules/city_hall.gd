extends RefCounted
## City Confidence: what City Hall thinks of the lab, 0 to 100. A finished
## demolition contract earns a little and each defence of the city moves it, all
## summed before the limits count. It moves only while a night passes, so
## watching a fight again or loading the morning changes nothing.
## Rules code: no scene tree, no Time and no global randomness.
const PATH: String = "res://data/city_hall.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


## The night's contract and defence, once both are over. The run keeps what
## happened as `hall_report`: {before, after, changes: [{why, by}]}, or empty.
static func night(run: RefCounted) -> void:
	run.hall_report = {}
	var changes: Array[Dictionary] = []
	if not run.report.is_empty():
		changes.append({"why": "contract", "by": int(data().contract)})
	if not run.raid_report.is_empty():
		var kind: String = "boss" if run.raid_report.get("boss", "") != "" else "raid"
		var end: String = "open" if run.raid_report.battle == null else ("won" if run.raid_report.won else "lost")
		changes.append({"why": kind + "_" + end, "by": int(data()[kind][end])})
	if changes.is_empty():
		return
	var before: int = run.confidence
	var by: int = changes.reduce(func(sum: int, one: Dictionary) -> int: return sum + one.by, 0)
	run.confidence = clampi(before + by, 0, int(data().most))
	run.hall_report = {"before": before, "after": run.confidence, "changes": changes}


## At this much City Hall adds a premium contract to the regular three.
static func has_premium(confidence: int) -> bool:
	return confidence >= int(data().premium.from)


## At this much it pays a funding bonus on all demolition work.
static func has_bonus(confidence: int) -> bool:
	return confidence >= int(data().bonus.from)


## What a contract's usual pay is multiplied by.
static func pay_factor(confidence: int, premium: bool) -> float:
	return (float(data().premium.pay) if premium else 1.0) * (float(data().bonus.pay) if has_bonus(confidence) else 1.0)


## The confidence that earns the next reward, or 0 with all of them earned.
static func next_reward(confidence: int) -> int:
	if not has_premium(confidence):
		return int(data().premium.from)
	return 0 if has_bonus(confidence) else int(data().bonus.from)


## How the city lives with this much of it: 0 shuttered, 1 quiet, 2 ordinary,
## 3 building and 4 celebrating.
static func look(confidence: int) -> int:
	return data().looks.filter(func(from: float) -> bool: return confidence >= from).size()


## Whom a grateful city puts on its billboard: the strongest grown one, or null.
static func star(run: RefCounted) -> RefCounted:
	var best: RefCounted = null
	for kaiju: RefCounted in run.roster:
		if kaiju.is_adult() and (best == null or kaiju.strength() > best.strength()):
			best = kaiju
	return best


static func is_valid(confidence: Variant) -> bool:
	return (confidence is int or confidence is float) and confidence == int(confidence) and confidence >= 0 and confidence <= int(data().most)


static func problems() -> Array[String]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary:
		return ["city_hall.json is not a JSON object"]
	var errors: Array[String] = []
	for key: String in ["start", "most", "contract", "looks", "premium", "bonus", "raid", "boss"]:
		if not parsed.has(key):
			errors.append("city_hall.json: %s is missing" % key)
	for kind: String in ["raid", "boss"]:
		for end: String in ["won", "lost", "open"]:
			if not parsed.get(kind, {}).has(end):
				errors.append("city_hall.json: %s has no %s" % [kind, end])
	if errors.is_empty():
		var looks: Array = parsed.looks
		if looks.size() != 4 or range(1, looks.size()).any(func(i: int) -> bool: return looks[i] <= looks[i - 1]) or int(parsed.start) < int(looks[1]) or int(parsed.start) >= int(looks[2]):
			errors.append("city_hall.json: looks are four rising limits, and the start is an ordinary day")
	if errors.is_empty() and (int(parsed.premium.from) >= int(parsed.bonus.from) or float(parsed.premium.pay) <= 1.0 or float(parsed.bonus.pay) <= 1.0):
		errors.append("city_hall.json: the premium contract comes before the bonus, and both pay more")
	return errors
