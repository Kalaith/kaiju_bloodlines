extends RefCounted
## Raids on the paddock: when the next one comes, who is in it, and the night
## it is fought by whoever stands watch. The raiders follow from the game's
## seed and how many raids were beaten; an exile that is due leads them.
## Rules code: no scene tree, no Time and no global randomness.
const Genes = preload("res://scripts/rules/genes.gd")
const Parts = preload("res://scripts/rules/parts.gd")
const Realm = preload("res://scripts/rules/realm.gd")
const Boss = preload("res://scripts/rules/boss.gd")
const Battle = preload("res://scripts/rules/battle.gd")
const Machines = preload("res://scripts/rules/machines.gd")
const Rivals = preload("res://scripts/rules/rivals.gd")
const PATH: String = "res://data/raids.json"
## The job of standing watch.
const WATCH: String = "watch"
## Battles tried out to work out a guard's risk.
const TRIALS: int = 16

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


## Settles when the next raid comes and which exile leads it, who has grown
## since it was sent away. A boss night is kept free: a raid that would fall on it
## or after it gives way, and any exile waits. So `raid_day` is always the next night
## anyone attacks, and one battle at most.
static func plan(run: RefCounted) -> void:
	var every: Array = data().every
	run.raid_day = maxi(run.day + run.rng.randi_range(int(every[0]), int(every[1])), int(data().first_day))
	run.raid_exile = 0
	var boss: int = Boss.night_after(run, run.day)
	if run.raid_day >= boss:
		run.raid_day = boss
		return
	for exile: Dictionary in run.exiles:
		if exile.back <= run.raid_day:
			exile.kaiju = _hardened(exile.kaiju, run)
			run.raid_exile = exile.kaiju.id
			return


## The wild makes it grown, evolved one step or realm further and at least a match for
## the raiders it leads.
static func _hardened(kaiju: RefCounted, run: RefCounted) -> RefCounted:
	var next: Array[String] = kaiju.forms_in_reach()
	var it: RefCounted = kaiju.from_snapshot(kaiju.snapshot())
	if not next.is_empty():
		it = it.imagined(next[run.rng.randi_range(0, next.size() - 1)])
	else:
		Rivals.reach(it, it.realm + 1, run.rng)
	if it.next_forms().is_empty():
		Rivals.reach(it, Realm.of_rank(level(run)), run.rng)
	var how: Dictionary = Battle.data().rivals
	var least: int = int(data().exile.potential) + roundi(float(how.potential_per_rank) * level(run))
	for stat in Genes.STATS:
		it.genome.potential[stat] = maxi(it.genome.potential[stat], least)
		it.raised[stat] = maxf(it.raised[stat], Rivals.training(how.other_training, level(run)))
	it.fatigue = 0
	return it


## Which rung of the rivals' ladder the next raiders are on. They climb slower
## than challengers, as nobody chooses when to meet them, but never fall behind
## the calendar. It follows from the night they come and the raids beaten, both
## settled when the last raid ended, so raiders in sight never change.
static func level(run: RefCounted) -> int:
	return maxi(floori(run.raid_rank * float(data().pace)), least_level(run.raid_day))


## The least the calendar asks for on a night, however few raids were beaten.
static func least_level(day: int) -> int:
	var band: Dictionary = threat(day)
	return int(band.level) + maxi(day - int(band.from), 0) / int(band.every)


## The stretch of the calendar a day is in: {from, name, level, every (days until
## the level rises by one)}. The last never ends.
static func threat(day: int) -> Dictionary:
	var found: Dictionary = data().threat[0]
	for band: Dictionary in data().threat:
		if day >= int(band.from):
			found = band
	return found


## Those who attack next: a boss with its company, or raiders with an exile first.
static func raiders(run: RefCounted) -> Array[RefCounted]:
	if Boss.on(run, run.raid_day) != "":
		return Boss.team(run, run.raid_day)
	var team: Array[RefCounted] = Rivals.team(hash([run.seed_value, "raid", run.raid_rank]), level(run))
	for exile: Dictionary in run.exiles:
		if exile.kaiju.id == run.raid_exile:
			team[0] = exile.kaiju
	return team


## Whether the player can see the next attack coming yet: a boss from far off.
static func is_seen(run: RefCounted) -> bool:
	return is_near(run) or (Boss.on(run, run.raid_day) != "" and Boss.is_seen(run))


## Whether it is close enough to set guards for.
static func is_near(run: RefCounted) -> bool:
	return run.raid_day - run.day <= warning(run)


## How many days ahead: more while one with a sense for it stands watch.
static func warning(run: RefCounted) -> int:
	var sooner: float = 0.0
	for kaiju: RefCounted in guards(run):
		sooner = maxf(sooner, Parts.worth(kaiju.working(), "warn"))
	return int(data().warning) + int(sooner)


## Everyone on watch who would fight tonight, in the order they meet the raiders.
static func guards(run: RefCounted) -> Array[RefCounted]:
	return in_order(run, run.roster.filter(func(kaiju: RefCounted) -> bool:
		return kaiju.job == WATCH and kaiju.id not in run.party and not run.too_tired(kaiju, WATCH)))


## Those the player has put in order first, then the rest as they are in the roster.
static func in_order(run: RefCounted, some: Array) -> Array[RefCounted]:
	var found: Array[RefCounted] = []
	found.assign(some)
	var place: Callable = func(kaiju: RefCounted) -> int:
		var at: int = run.guard_order.find(kaiju.id)
		return at if at != -1 else run.guard_order.size() + run.roster.find(kaiju)
	found.sort_custom(func(a: RefCounted, b: RefCounted) -> bool: return place.call(a) < place.call(b))
	return found


## Two guards trade whom they meet.
static func swap(run: RefCounted, a: int, b: int) -> void:
	var ids: Array = guards(run).map(func(kaiju: RefCounted) -> int: return kaiju.id)
	if a not in ids or b not in ids:
		return
	var at: int = ids.find(a)
	ids[ids.find(b)] = a
	ids[at] = b
	run.guard_order.assign(ids)


## The share of their health raiders still have once past the watchtowers.
static func held_up(run: RefCounted) -> float:
	return 1.0 - Machines.value(run, "walls") / 100.0


## How likely `kaiju` is to die in the raid now in sight, 0 to 1, with everyone
## else on watch beside it. `against` is someone else than those who come next.
static func risk(run: RefCounted, kaiju: RefCounted, against: Array[RefCounted] = run.raiders()) -> float:
	var beside: Array[RefCounted] = guards(run)
	if kaiju not in beside:
		beside.append(kaiju)
		beside = in_order(run, beside)
	return risks(run, beside, against)[beside.find(kaiju)]


## The same for each of these, standing watch together in this order.
static func risks(run: RefCounted, beside: Array[RefCounted], against: Array[RefCounted] = run.raiders()) -> Array[float]:
	var found: Array[float] = []
	found.resize(beside.size())
	found.fill(0.0)
	if run.roster.size() <= int(data().never_below):
		return found
	for i in range(TRIALS):
		var battle: RefCounted = Battle.between(beside, against, i * 101 + 7, held_up(run))
		for at in range(beside.size()):
			if battle.fighters[at].health <= 0.0:
				found[at] += float(data().death_won if battle.won else data().death_lost) / TRIALS
	return found


static func problems() -> Array[String]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary:
		return ["raids.json is not a JSON object"]
	var errors: Array[String] = []
	for key: String in ["places", "first_day", "every", "warning", "pace", "threat", "death_won", "death_lost", "never_below", "loot", "win_essence",
			"insight", "grief", "retire", "exile"]:
		if not parsed.has(key):
			errors.append("raids.json: %s is missing" % key)
	if errors.is_empty() and int(parsed.never_below) < 1:
		errors.append("raids.json: never_below must leave someone")
	errors.append_array(_threat_problems(parsed.get("threat")))
	return errors


static func _threat_problems(bands: Variant) -> Array[String]:
	if not bands is Array or bands.is_empty():
		return ["raids.json: threat has no bands"]
	var errors: Array[String] = []
	for i in range(bands.size()):
		for key: String in ["from", "name", "level", "every"]:
			if not bands[i].has(key):
				return ["raids.json: threat band %d has no %s" % [i, key]]
		if int(bands[i].every) < 1:
			return ["raids.json: threat band %d never rises" % i]
		if i > 0:
			var last: Dictionary = bands[i - 1]
			if int(bands[i].from) <= int(last.from) or int(bands[i].level) < int(last.level) + (int(bands[i].from) - 1 - int(last.from)) / int(last.every):
				errors.append("raids.json: threat band %d comes too early or is weaker than the last" % i)
	return errors
