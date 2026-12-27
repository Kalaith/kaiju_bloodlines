extends RefCounted
## The named bosses: who attacks on which night, how one is made and what the
## campaign makes of the result. One comes every so many days, then the World
## Eater until it is beaten, then stronger ones without end. Who comes follows
## only from the night and from whether the World Eater was beaten, so nothing
## about an announced boss ever changes. Everything else is in data/bosses.json.
## Rules code: no scene tree, no Time and no global randomness.
const Genes = preload("res://scripts/rules/genes.gd")
const Realm = preload("res://scripts/rules/realm.gd")
const Powers = preload("res://scripts/rules/powers.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")
const PATH: String = "res://data/bosses.json"
const TEXTS: Array[String] = ["name", "title", "sighting", "danger", "weakness", "beaten"]

## The city answers its approach this many days before.
const STAGES: Dictionary = {"sign": 10, "patrol": 5, "warn": 2, "night": 0}

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


static func one(id: String) -> Dictionary:
	return data().bosses[id]


static func exists(id: Variant) -> bool:
	return id is String and data().bosses.has(id)


# --- when ---

## The night the World Eater first comes.
static func goal_day() -> int:
	return (data().order.size() + 1) * int(data().every)


## Who attacks on the night of `day`, or "".
static func on(run: RefCounted, day: int) -> String:
	var every: int = int(data().every)
	if day > 0 and day == run.rematch and run.saved_on == 0:
		return data().goal
	if day <= 0 or day % every != 0:
		return ""
	if day < goal_day():
		return data().order[day / every - 1]
	# On the night it was beaten it was still the World Eater.
	if run.saved_on == 0 or day <= run.saved_on:
		return data().goal
	return data().endless[_visit(day) % data().endless.size()]


## How many bosses of the endless kind came before the one on `day`.
static func _visit(day: int) -> int:
	return maxi((day - goal_day()) / int(data().every) - 1, 0)


## The first boss night after `day`.
static func night_after(run: RefCounted, day: int) -> int:
	var every: int = int(data().every)
	var next: int = (day / every + 1) * every
	return run.rematch if run.rematch > day and run.rematch < next and run.saved_on == 0 else next


## The next boss night, tonight included.
static func next_night(run: RefCounted) -> int:
	return night_after(run, run.day - 1)


## The next night the World Eater comes, or 0 once it is beaten.
static func goal_night(run: RefCounted) -> int:
	if run.saved_on != 0:
		return 0
	var next: int = next_night(run)
	return next if on(run, next) == data().goal else goal_day()


## Whether its attack was reported yet.
static func is_seen(run: RefCounted) -> bool:
	return next_night(run) - run.day <= int(data().warning)


## How near the next boss is, for the city to show: {id, days, stage, clear
## (whether one was beaten last night)}. The stages are "", "sign", "patrol",
## "warn" and "night".
static func nearing(run: RefCounted) -> Dictionary:
	var night: int = next_night(run)
	var now: Dictionary = {"id": on(run, night), "days": night - run.day, "stage": "", "clear": false}
	for stage: String in STAGES:
		if now.days <= STAGES[stage]:
			now.stage = stage
	now.clear = not run.boss_log.is_empty() and int(run.boss_log[-1].day) == run.day - 1 and run.boss_log[-1].won
	return now


# --- another try at the World Eater ---

## The night a rematch is offered for now, or 0. It is asked from the day a boss
## would be reported until it is answered or the night has gone by.
static func offer(run: RefCounted) -> int:
	var night: int = (run.day - 1) / int(data().every) * int(data().every) + int(data().rematch_after)
	if run.saved_on != 0 or night < goal_day() or absi(run.rematch) == night:
		return 0
	return night if run.day <= night and night - run.day <= int(data().warning) else 0


## Takes the offer. The night is the World Eater's from now on, so an ordinary raid
## due then or later gives way, and an exile waits.
static func accept(run: RefCounted) -> bool:
	var night: int = offer(run)
	if night == 0:
		return false
	run.rematch = night
	if run.raid_day >= night:
		run.raid_day = night
		run.raid_exile = 0
	return true


static func decline(run: RefCounted) -> bool:
	var night: int = offer(run)
	if night == 0:
		return false
	run.rematch = -night
	return true


## After a night a boss came. The first win over the World Eater ends the campaign.
static func settle(run: RefCounted, id: String, won: bool) -> void:
	run.boss_log.append({"id": id, "day": run.day, "won": won})
	if won and id == data().goal and run.saved_on == 0:
		run.saved_on = run.day
		run.rematch = 0


# --- who ---

## Everyone who comes on the night of `day`, the boss first.
static func team(run: RefCounted, day: int) -> Array[RefCounted]:
	var id: String = on(run, day)
	if id == "":
		return []
	var found: Array[RefCounted] = company(id)
	for kaiju: RefCounted in found:
		kaiju.blood *= pow(float(data().endless_step), _visit(day)) if id in data().endless else 1.0
	return found


## A boss and those it brings, at their first strength.
static func company(id: String) -> Array[RefCounted]:
	var found: Array[RefCounted] = [make(id)]
	for escort: Dictionary in one(id).get("escorts", []):
		found.append(_body(escort, hash([id, escort.name])))
	return found


## The boss itself, at its first strength.
static func make(id: String) -> RefCounted:
	var it: RefCounted = _body(one(id), hash(id))
	it.boss = id
	return it


## Authored, down to its numbers. Its luck is its own, so it is always the same.
static func _body(how: Dictionary, luck: int) -> RefCounted:
	var rng := RandomNumberGenerator.new()
	rng.seed = luck
	var genome: RefCounted = load("res://scripts/rules/genome.gd").wild(rng)
	genome.name = how.name
	genome.element = [how.element, how.element]
	genome.hide = int(how.hide)
	genome.attuned = Balance.number("essence.shows_at")
	var it: RefCounted = load("res://scripts/rules/kaiju.gd").make(genome, 1.0)
	it = it.imagined(how.form)
	for slot: String in how.parts:
		it.grown.append({"slot": slot, "part": how.parts[slot], "stage": it.forms.size(), "realm": 0})
	for stat in Genes.STATS:
		it.raised[stat] = 1.0
		it.genome.potential[stat] = int(how.stats[stat]) - (it.ceiling(stat) - int(it.genome.potential[stat]))
	it.realm = int(how.get("realm", 0))
	# `might` in the data is all of it, whatever realm its body shows.
	it.blood = float(how.might) / Realm.might(it.realm)
	return it


## What only it does in a fight.
static func traits(kaiju: RefCounted) -> Dictionary:
	return {} if kaiju.boss == "" else one(kaiju.boss).trait


# --- the save ---

static func is_sound(log: Variant) -> bool:
	return log is Array and log.all(func(row: Variant) -> bool:
		return row is Dictionary and exists(row.get("id")) and row.get("won") is bool and (row.get("day") is int or row.get("day") is float))


static func problems(traits_known: Array) -> Array[String]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary or not parsed.get("bosses") is Dictionary:
		return ["bosses.json is not a JSON object with bosses"]
	var errors: Array[String] = []
	for key: String in ["every", "warning", "rematch_after", "essence", "goal", "order", "endless", "endless_step"]:
		if not parsed.has(key):
			return ["bosses.json: %s is missing" % key]
	if int(parsed.warning) >= int(parsed.rematch_after) or int(parsed.rematch_after) >= int(parsed.every):
		errors.append("bosses.json: a rematch needs room for its warning, between two bosses")
	for id: Variant in parsed.order + parsed.endless + [parsed.goal]:
		if not parsed.bosses.has(id):
			errors.append("bosses.json: %s is unknown" % id)
	for id: String in parsed.bosses:
		var how: Dictionary = parsed.bosses[id]
		for key: String in TEXTS + ["shape", "size", "trait", "names"]:
			if not how.has(key):
				errors.append("bosses.json: %s has no %s" % [id, key])
				return errors
		for key: String in how.trait:
			if key not in traits_known:
				errors.append("bosses.json: %s has an unknown trait %s" % [id, key])
		for body: Dictionary in [how] + how.get("escorts", []):
			errors.append_array(_body_problems(id, body))
	return errors


static func _body_problems(id: String, how: Dictionary) -> Array[String]:
	for key: String in ["name", "element", "form", "hide", "parts", "stats", "might"]:
		if not how.has(key):
			return ["bosses.json: one of %s has no %s" % [id, key]]
	var errors: Array[String] = []
	if not Genes.has_element(how.element) or not Genes.data().forms.has(how.form) or Genes.is_rare(how.form):
		errors.append("bosses.json: %s has an unknown element or form" % id)
	for stat in Genes.STATS:
		if not how.stats.has(stat):
			errors.append("bosses.json: %s has no %s" % [id, stat])
	for slot: String in how.parts:
		if slot not in Genes.SLOTS + Genes.RARE or how.parts[slot] not in Genes.parts(slot):
			errors.append("bosses.json: %s has no such %s" % [id, slot])
	return errors
