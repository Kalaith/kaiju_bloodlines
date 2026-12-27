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


static func is_valid(confidence: Variant) -> bool:
	return (confidence is int or confidence is float) and confidence == int(confidence) and confidence >= 0 and confidence <= int(data().most)


static func problems() -> Array[String]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary:
		return ["city_hall.json is not a JSON object"]
	var errors: Array[String] = []
	for key: String in ["start", "most", "contract", "raid", "boss"]:
		if not parsed.has(key):
			errors.append("city_hall.json: %s is missing" % key)
	for kind: String in ["raid", "boss"]:
		for end: String in ["won", "lost", "open"]:
			if not parsed.get(kind, {}).has(end):
				errors.append("city_hall.json: %s has no %s" % [kind, end])
	return errors
