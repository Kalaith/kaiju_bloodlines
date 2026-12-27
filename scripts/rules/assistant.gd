extends RefCounted
## Pip only reads public facts. No rolls, predictions or changes to the run.
const Run = preload("res://scripts/rules/run.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Boss = preload("res://scripts/rules/boss.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Attune = preload("res://scripts/rules/attune.gd")


static func _line(key: String, args: Dictionary = {}, id: int = 0, mood: String = "calm") -> Dictionary:
	return {"text": key, "args": args, "id": id, "mood": mood}


static func lesson(run: RefCounted) -> Dictionary:
	if run.day == 1:
		return _line("play_training_title")
	if not run.party.is_empty() or run.funds != 0:
		return {}
	var threshold: float = float(Run.Rampage.data().from_growth)
	var growth: float = run.roster.map(func(one: RefCounted) -> float: return one.growth).max()
	if growth >= threshold and growth - Run.Balance.number("growth_per_day") < threshold:
		for one: RefCounted in run.roster:
			if run.rampage_block(one) == "":
				return _line("city_first_job", {"name": one.genome.name}, one.id, "happy")
	return {}


## `hints` (see hints.gd) adds advice for a player who seems stuck, after all danger.
static func briefing(run: RefCounted, hints: RefCounted = null) -> Dictionary:
	if Raid.is_near(run):
		if Raid.guards(run).is_empty():
			for adult: RefCounted in run.roster:
				if adult.is_adult() and adult.id not in run.party and not run.too_tired(adult, Raid.WATCH) and run.ground_block(adult, Raid.WATCH) == "":
					return _line("pip_first_raid" if hints != null and hints.needs_guard(run) else "pip_unguarded", {"name": adult.genome.name}, adult.id, "worried")
			return _line("pip_no_guard", {}, 0, "worried")
		if run.day == run.raid_day:
			var who: String = Boss.on(run, run.day)
			return _line("pip_raid", {}, 0, "worried") if who == "" else _line("pip_boss_night", {"name": Boss.one(who).name}, 0, "worried")
	var fallen: Array = run.raid_report.get("fallen", [])
	if not fallen.is_empty():
		return _line("raid_fallen", {"name": run.name_of(fallen[0])}, 0, "worried")
	for trip: Dictionary in run.wilds_report:
		if trip.end == "lost":
			return _line("wilds_lost", trip, 0, "worried")
	var boss: int = Boss.next_night(run)
	var told: Dictionary = {"name": Boss.one(Boss.on(run, boss)).name, "days": boss - run.day}
	if boss - run.day == int(Boss.data().warning):
		return _line("pip_boss_seen", told, 0, "worried")
	if Boss.offer(run) != 0 and run.day == Boss.offer(run) - int(Boss.data().warning):
		return _line("pip_boss_again", {}, 0, "worried")
	if not run.wilds_report.is_empty():
		var trip: Dictionary = run.wilds_report[0]
		return _line("wilds_" + trip.end, trip, trip.id, "happy")
	var best: Dictionary = {}
	var priority: int = 99
	for item: Dictionary in run.news:
		var rank: int = 4
		match item.text:
			"news_lost", "news_elder_gone", "news_exiled":
				rank = 1
			"news_exhausted", "news_peaked":
				rank = 2
			_:
				if item.text in Run.DAILY:
					rank = 5
		if rank < priority:
			priority = rank
			best = item
	if priority > 2:
		for one: RefCounted in run.roster:
			if one.wound >= 1.0 or (one.job in Genes.STATS and run.too_tired(one, one.job)):
				return _line("pip_wound" if one.wound >= 1.0 else "pip_tired", {"name": one.genome.name}, one.id, "worried")
	var refusal: Dictionary = hints.refusal() if hints != null else {}
	if priority > 2 and not refusal.is_empty():
		return _line(refusal.text, refusal.args)
	if priority > 2:
		var guide: Dictionary = lesson(run)
		if not guide.is_empty():
			return guide
		if run.party.is_empty() and not Raid.is_near(run) and run.room() > 0 and run.is_all_kin():
			return _line("city_kin")
	if best.is_empty() or priority >= 5:
		if not run.raid_report.is_empty() and not run.raid_report.won:
			return _line("pip_raided", {}, 0, "worried")
		if run.raid_report.get("boss", "") != "":
			return _line("pip_boss_won", {"name": Boss.one(run.raid_report.boss).name}, 0, "happy")
		if Boss.is_seen(run):
			return _line("pip_boss_days" if boss - run.day > 1 else "pip_boss_tomorrow", told, 0, "worried")
	if hints != null and (best.is_empty() or priority >= 5):
		var idea: Dictionary = hints.idea(run)
		if not idea.is_empty():
			return _line(idea.text, idea.args).merged({"ground": idea.get("ground", ""), "lab": idea.has("lab")})
	if best.is_empty():
		return _line("pip_quiet")
	var mood: String = "worried" if priority <= 2 else "calm"
	if best.text in ["news_evolved", "news_realm", "news_hatched", "news_grown", "news_won", "news_loves", "news_legend", "news_legend_first"]:
		mood = "happy"
	var key: String = {"news_exhausted": "pip_rested", "news_legend_first": "pip_legend"}.get(best.text, best.text)
	return _line(key, best.args, best.id if run.find(best.id) != null else 0, mood)


## Use only measured headroom. Tastes are separate discoveries.
static func training(run: RefCounted, one: RefCounted) -> Dictionary:
	var result: Dictionary = {"rooms": {}, "best": "", "likes": "", "dislikes": ""}
	var most: int = 0
	for stat: String in Genes.STATS:
		if Knowledge.tried(one, stat) and stat == one.loves():
			result.likes = stat
		if Knowledge.tried(one, stat) and stat == one.dislikes():
			result.dislikes = stat
		if Knowledge.SCALES not in run.machines:
			continue
		var room: int = one.ceiling(stat) - one.stat_value(stat)
		result.rooms[stat] = room
		if room > most and one.id not in run.party and not one.has_peaked() and not run.too_tired(one, stat) and run.ground_block(one, stat) == "":
			most = room
			result.best = stat
	return result


static func readings(run: RefCounted, one: RefCounted) -> Dictionary:
	if Knowledge.METER not in run.machines:
		return {}
	return {"blend": one.blend.duplicate(), "resist": one.genome.resist.duplicate(), "changing": Attune.is_changing(one)}


## Pick a distinct carried trait and separately identify inner and species genes.
## Empty slots and unidentified traits never become claims about a parent.
static func carried(run: RefCounted, one: RefCounted) -> Dictionary:
	var result: Dictionary = {}
	var rows: Dictionary = Knowledge.passes_on(run, one)
	for slot: String in rows:
		var row: Dictionary = rows[slot]
		for id: String in row.hidden:
			if id == "none":
				continue
			if slot == "species" and "species:" + id not in run.firsts:
				id = "unknown"
			var group: String = slot if slot in ["organ", "species"] else "trait"
			if not result.has(group):
				result[group] = {"slot": slot, "id": id}
	return result
