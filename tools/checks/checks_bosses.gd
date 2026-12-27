extends "res://addons/hatchery/testing/check_module.gd"
## The named bosses: who comes on which night, one battle a night, what a result
## does, another try at the World Eater, and that ordinary teams can beat each.
const Run = preload("res://scripts/rules/run.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Boss = preload("res://scripts/rules/boss.gd")
const Battle = preload("res://scripts/rules/battle.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Life = preload("res://scripts/rules/life.gd")
const Assistant = preload("res://scripts/rules/assistant.gd")
const Book = preload("res://scripts/rules/book.gd")
const Campaign = preload("res://scripts/rules/campaign.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")


func _grown(count: int, seed_value: int = 31) -> RefCounted:
	var run: RefCounted = Run.new_game(seed_value)
	while run.roster.size() < count:
		run._join(run.roster[0].from_snapshot(run.roster[0].snapshot()))
	for kaiju: RefCounted in run.roster:
		kaiju.growth = 1.0
	return run


## A grown kaiju of an ordinary final form and of about this strength.
func _guard(element: String, form: String, strength: int) -> RefCounted:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var genome: RefCounted = Run.Genome.wild(rng)
	genome.element = [element, element]
	for slot: String in {"head": "saurian", "horns": "brow", "arms": "claws", "back": "sail", "tail": "whip"}:
		genome.slots[slot][0] = {"head": "saurian", "horns": "brow", "arms": "claws", "back": "sail", "tail": "whip"}[slot]
	for stat in Genes.STATS:
		genome.potential[stat] = 60
	var it: RefCounted = Run.Kaiju.make(genome, 1.0).imagined(form)
	for stat in Genes.STATS:
		it.raised[stat] = maxf(it.raised[stat], 0.35)
	it.blood = float(strength) / it.strength()
	return it


func _wins(team: Array, foes: Array, tries: int = 24) -> float:
	var won: int = 0
	for i in range(tries):
		won += int(Battle.between(team, foes, i * 7 + 1).won)
	return float(won) / tries


func _told(some: Array) -> Array:
	return some.map(func(one: RefCounted) -> Array: return [one.boss, one.snapshot()])


## Sends the days on until a day, standing watch with someone unbeatable or nobody.
func _live_until(run: RefCounted, day: int, wins: bool) -> Array[Dictionary]:
	var nights: Array[Dictionary] = []
	while run.day <= day:
		for kaiju: RefCounted in run.roster:
			kaiju.fatigue = 0
		run.roster[0].blood = 1e6 if wins else 1.0
		run.set_job(run.roster[0], "watch" if wins else "rest")
		run.next_day()
		if not run.raid_report.is_empty():
			nights.append({"day": run.day - 1, "boss": run.raid_report.boss, "won": run.raid_report.won})
	return nights


func check_who_comes_on_which_night():
	var run: RefCounted = _grown(4)
	_check("the first day knows the last", Boss.goal_day() == 200 and Boss.on(run, 200) == "world_eater")
	_check("one every fifty days", [50, 100, 150, 200].map(func(day: int) -> String: return Boss.on(run, day)) == ["smokestack", "whiteout", "conductor", "world_eater"])
	_check("and on no other", range(1, 400).filter(func(day: int) -> bool: return Boss.on(run, day) != "") == [50, 100, 150, 200, 250, 300, 350])
	_check("the World Eater comes until it is beaten", Boss.on(run, 250) == "world_eater" and Boss.on(run, 300) == "world_eater")
	for saved: int in [200, 225]:
		run.saved_on = saved
		_check("then someone stronger, saved on %d" % saved, Boss.on(run, 250) == "undertow" and Boss.on(run, 300) == "harvest" and Boss.on(run, 350) == "winter")
		_check("the night itself still names it", Boss.on(run, 200) == "world_eater")
	var strengths: Array = range(1, 12).map(func(i: int) -> int: return Boss.team(run, i * 50)[0].strength())
	_check("without end", range(1, 11).all(func(i: int) -> bool: return strengths[i] > strengths[i - 1]), str(strengths))
	run.day = 34
	_check("nothing on day 34", not Boss.is_seen(run))
	run.day = 35
	_check("a sighting on day 35", Boss.is_seen(run) and Boss.next_night(run) == 50)
	run.day = 50
	_check("still tonight on day 50", Boss.next_night(run) == 50)
	run.day = 51
	_check("then the next", Boss.next_night(run) == 100 and not Boss.is_seen(run))
	return verdict()


## 260 days of losing and of winning: a boss on each of its nights, never two
## battles on one, and every raid planned from the night before it.
func check_the_nights_of_a_long_game():
	for wins: bool in [false, true]:
		var run: RefCounted = _grown(5)
		_check("the first raid keeps its day", run.raid_day >= 18)
		var nights: Array[Dictionary] = _live_until(run, 260, wins)
		var days: Array = nights.map(func(one: Dictionary) -> int: return one.day)
		_check("one battle a night", days.all(func(day: int) -> bool: return days.count(day) == 1))
		var bosses: Array = nights.filter(func(one: Dictionary) -> bool: return one.boss != "")
		_check("bosses on their nights", bosses.map(func(one: Dictionary) -> int: return one.day) == [50, 100, 150, 200, 250], str(bosses))
		_check("as told", bosses[-1].boss == ("undertow" if wins else "world_eater"))
		for i in range(1, days.size()):
			var gap: int = days[i] - days[i - 1]
			_check("the next follows from the last", gap <= 9 and (gap >= 6 or nights[i].boss != ""), "%d after %d" % [days[i], days[i - 1]])
		_check("a boss leaves the ladder of raids alone", run.raid_rank == (nights.size() - bosses.size() if wins else 0), str(run.raid_rank))
		_check("the log is kept", run.boss_log.size() == 5 and run.boss_log.all(func(row: Dictionary) -> bool: return row.won == wins) and run.saved_on == (200 if wins else 0))
		_check("and saved", Run.problems(run.snapshot()).is_empty() and Run.from_snapshot(run.snapshot()).boss_log == run.boss_log)
	return verdict()


func check_a_coinciding_raid_gives_way_and_an_exile_waits():
	var run: RefCounted = _grown(6)
	Leaving.exile(run, run.roster[5])
	run.exiles[0].back = 1
	run.day = 45
	for i in range(30):
		Raid.plan(run)
		_check("nothing is planned past the boss", run.raid_day <= 50)
		if run.raid_day == 50:
			_check("the exile waits", run.raid_exile == 0 and run.exiles.size() == 1)
	run.day = 48
	Raid.plan(run)
	_check("the boss takes the night", run.raid_day == 50 and run.raiders()[0].boss == "smokestack")
	var seen: Array = _told(run.raiders())
	var loaded: RefCounted = Run.from_snapshot(run.snapshot())
	_check("the same attackers after a reload", _told(loaded.raiders()) == seen)
	run.roster[0].blood = 50.0
	run._raiders_key = []
	_check("and for a stronger lab", _told(run.raiders()) == seen)
	run.next_day()
	_check("no battle the night before", run.raid_report.is_empty())
	run.next_day()
	run.next_day()
	_check("the exile leads the next raid", run.day == 51 and run.raid_exile == run.exiles[0].kaiju.id and run.raid_day >= 56 and run.raid_day <= 59)
	return verdict()


func check_what_a_boss_night_does():
	for wins: bool in [true, false]:
		var run: RefCounted = _grown(6)
		run.day = 49
		Raid.plan(run)
		run.day = 50
		run.raid_rank = 4
		run.essence = {"fire": 10}
		for i in range(3):
			run.roster[i].blood = 60.0 if wins else 0.3
			run.set_job(run.roster[i], "watch")
		Raid.swap(run, run.roster[0].id, run.roster[2].id)
		var order: Array = Raid.guards(run).map(func(one: RefCounted) -> int: return one.id)
		var risks: Array[float] = Raid.risks(run, Raid.guards(run))
		_check("the risk is of the boss", (risks[0] == 0.0) if wins else (risks[0] > 0.2), str(risks))
		_check("the same asked by name", is_equal_approx(Raid.risk(run, Raid.guards(run)[0], Boss.team(run, 50)), risks[0]))
		run.next_day()
		var report: Dictionary = run.raid_report
		_check("fought in the order set", report.guards.map(func(one: RefCounted) -> int: return one.id) == order and report.boss == "smokestack" and report.won == wins)
		_check("the ladder is left alone", run.raid_rank == 4)
		_check("confidence", run.confidence == (75 if wins else 20), str(run.confidence))
		_check("essence", run.essence.fire == (19 if wins else 5), str(run.essence))
		for kaiju: RefCounted in run.roster.filter(func(one: RefCounted) -> bool: return one.id in order):
			_check("guards tire and remember it", kaiju.fatigue > 0 and Life.of(kaiju, Life.RAIDS) == 1 and Life.of(kaiju, Life.BOSSES_WON) == int(wins))
		_check("a save after it", Run.problems(run.snapshot()).is_empty())
	var open: RefCounted = _grown(4)
	open.day = 49
	Raid.plan(open)
	open.day = 50
	open.next_day()
	_check("nobody there", open.confidence == 20 and open.damaged != "" and open.raid_report.battle == null and not open.boss_log[0].won and open.roster.size() == 4)
	return verdict()


## Lost on day 200: asked on day 210, for a World Eater no stronger than before.
func check_another_try():
	for accepts: bool in [true, false]:
		var run: RefCounted = _grown(5)
		_live_until(run, 209, false)
		_check("asked on day 210", run.day == 210 and Boss.offer(run) == 225)
		var before: RefCounted = Run.from_snapshot(run.snapshot())
		before.day = 209
		_check("not a day sooner", Boss.offer(before) == 0)
		_check("still open after a reload", Boss.offer(Run.from_snapshot(run.snapshot())) == 225)
		var had: Array = [run.confidence, run.funds, run.essence.duplicate(), run.raid_day, run.raid_rank]
		_check("answered once", (Boss.accept(run) if accepts else Boss.decline(run)) and Boss.offer(run) == 0 and not Boss.accept(run) and not Boss.decline(run))
		_check("for nothing", had == [run.confidence, run.funds, run.essence, run.raid_day, run.raid_rank])
		var loaded: RefCounted = Run.from_snapshot(run.snapshot())
		_check("the answer is saved", Boss.offer(loaded) == 0 and Boss.next_night(loaded) == (225 if accepts else 250))
		var same: Array = _told(Boss.team(run, 200)) if accepts else []
		var nights: Array[Dictionary] = _live_until(run, 230, false)
		_check("it comes only if asked", nights.any(func(one: Dictionary) -> bool: return one.day == 225 and one.boss == "world_eater") == accepts)
		if accepts:
			_check("no stronger", _told(Boss.team(run, 250)) == same)
		_live_until(run, 259, false)
		_check("it is back on day 250 and asks for 275", run.boss_log[-1].day == 250 and Boss.offer(run) == 275)
		# Beaten the second time round, everything still to come of it is off.
		Boss.accept(run)
		_live_until(run, 275, true)
		_check("beaten on day 275", run.saved_on == 275 and run.rematch == 0 and Boss.offer(run) == 0)
		_check("the next is another", Boss.on(run, 300) == "harvest")
	var late: RefCounted = _grown(4)
	_live_until(late, 220, false)
	late.raid_day = 226
	late.raid_exile = 77
	_check("taken late, a planned raid gives way", Boss.accept(late) and late.raid_day == 225 and late.raid_exile == 0 and late.raiders()[0].boss == "world_eater")
	return verdict()


func check_damaged_boss_nights_are_refused():
	var good: Dictionary = _grown(3).snapshot()
	_check("sound", Run.problems(good).is_empty())
	for damage: Array in [["boss_log", null], ["boss_log", [{"id": "nobody", "day": 50, "won": true}]], ["boss_log", [{"id": "whiteout", "day": "x", "won": true}]], ["boss_log", [7]], ["rematch", "soon"], ["saved_on", null]]:
		var data: Dictionary = good.duplicate(true)
		data[damage[0]] = damage[1]
		_check("refused: %s" % [damage], not Run.problems(data).is_empty())
	return verdict()


## Teams of ordinary final forms no stronger than a lab that keeps training has by
## then. Two unlike ones beat each boss, and the wrong ones do not.
func check_ordinary_teams_beat_every_boss():
	var cases: Dictionary = {
		"smokestack": [180, [["water", "fortress", "wyvern", "wyvern"], ["void", "reaper", "asura", "behemoth"]], ["nature", "wyvern", "reaper", "asura"]],
		"whiteout": [370, [["nature", "fortress", "behemoth", "juggernaut"], ["fire", "hydra", "overlord", "fortress"]], ["electric", "wyvern", "reaper", "wyvern"]],
		"conductor": [660, [["nature", "fortress", "wyvern", "wyvern"], ["fire", "fortress", "behemoth", "juggernaut"]], ["water", "wyvern", "wyvern", "wyvern"]],
		"world_eater": [1200, [["electric", "fortress", "behemoth", "juggernaut"], ["poison", "hydra", "overlord", "fortress"]], ["fire", "wyvern", "wyvern", "wyvern"]],
	}
	var told: Array[String] = []
	for id: String in cases:
		var team: Callable = func(row: Array) -> Array: return row.slice(1).map(func(form: String) -> RefCounted: return _guard(row[0], form, cases[id][0]))
		_check("only ordinary forms", cases[id][1].all(func(row: Array) -> bool: return row.slice(1).all(func(form: String) -> bool: return not Genes.is_rare(form) and not Genes.is_hidden(form))))
		var rates: Array = cases[id][1].map(func(row: Array) -> float: return _wins(team.call(row), Boss.company(id)))
		var wrong: float = _wins(team.call(cases[id][2]), Boss.company(id))
		told.append("%s %s, wrong team %.2f" % [id, rates, wrong])
		_check("two teams beat " + id, rates.all(func(rate: float) -> bool: return rate >= 0.7), told[-1])
		_check("not every team beats " + id, wrong <= 0.5, told[-1])
	print("    " + "; ".join(told))
	return verdict()


## Each weakness, by itself, does what its text says.
func check_weaknesses_are_real():
	var trio: Callable = func(element: String, forms: Array, strength: int) -> Array: return forms.map(func(form: String) -> RefCounted: return _guard(element, form, strength))
	var wet: float = _wins(trio.call("water", ["wyvern", "asura", "reaper"], 165), Boss.company("smokestack"))
	var dry: float = _wins(trio.call("poison", ["wyvern", "asura", "reaper"], 165), Boss.company("smokestack"))
	_check("Old Smokestack fears water", wet > dry + 0.3, "%.2f, %.2f" % [wet, dry])
	var first: float = _wins(trio.call("poison", ["fortress", "wyvern", "wyvern"], 520), Boss.company("conductor"), 48)
	var last: float = _wins(trio.call("poison", ["wyvern", "wyvern", "fortress"], 520), Boss.company("conductor"), 48)
	_check("the order of the guards decides against the Conductor", first > last + 0.15, "%.2f, %.2f" % [first, last])
	# The same boss without its weakness wins more, and the World Eater without its meal less.
	for case: Array in [["whiteout", "tire", 330, false], ["world_eater", "crack", 1100, false], ["world_eater", "feed", 1000, true]]:
		var team: Array = trio.call("poison", ["fortress", "reaper", "asura"], case[2])
		var usual: float = _wins(team, Boss.company(case[0]), 48)
		var trait_data: Dictionary = Boss.one(case[0]).trait
		var kept: float = trait_data[case[1]]
		trait_data[case[1]] = 0.0
		var without: float = _wins(team, Boss.company(case[0]), 48)
		trait_data[case[1]] = kept
		_check("%s of %s counts" % [case[1], case[0]], without > usual if case[3] else without < usual, "%.2f, without %.2f" % [usual, without])
	return verdict()


## Pip's briefings around a boss, and that ordinary danger still comes first.
func check_pip_tells_of_bosses():
	var run: RefCounted = _grown(4)
	run.raid_day = 50
	var told: Dictionary = {}
	for day: int in [34, 35, 36, 49, 50]:
		run.day = day
		run.news.clear()
		run.raid_exile = 0
		run.set_job(run.roster[0], "watch")
		told[day] = Assistant.briefing(run).text
	_check("from the sighting to the night", told[35] == "pip_boss_seen" and told[36] == "pip_boss_days" and told[49] == "pip_boss_tomorrow" and told[50] == "pip_boss_night" and not told[34].begins_with("pip_boss"), str(told))
	run.day = 40
	run.raid_day = 41
	run.set_job(run.roster[0], "rest")
	_check("a raid nobody guards against is told first", Assistant.briefing(run).text == "pip_unguarded")
	run.day = 210
	run.raid_day = 218
	_check("another try is offered once", Assistant.briefing(run).text == "pip_boss_again")
	Boss.decline(run)
	_check("and not after the answer", Assistant.briefing(run).text != "pip_boss_again")
	run.raid_report = {"boss": "whiteout", "won": true, "fallen": []}
	run.news.clear()
	_check("a win is told", Assistant.briefing(run).text == "pip_boss_won")
	run.raid_report = {"boss": "", "won": false, "fallen": []}
	_check("a bad night is not a quiet one", Assistant.briefing(run).text == "pip_raided")
	_check("the goal stays in sight", Boss.goal_night(run) == 250)
	run.saved_on = 250
	_check("until it is reached", Boss.goal_night(run) == 0)
	return verdict()


## The celebration comes once, with the reports read, and agrees with the book.
func check_the_campaign_ends_once():
	var run: RefCounted = _grown(5)
	_check("not before the win", not Campaign.is_due(run))
	_live_until(run, 200, true)
	run.report = {}
	_check("the report first", run.saved_on == 200 and not Campaign.is_due(run))
	run.raid_report = {}
	_check("then the end", Campaign.is_due(run))
	var loaded: RefCounted = Run.from_snapshot(run.snapshot())
	_check("also after a reload before it was read", Campaign.is_due(loaded))
	Leaving.fall(run, run.roster[4])
	run.roster[1].legend = "phoenix"
	var all: Dictionary = Campaign.summary(run)
	var book: RefCounted = Book.of(run)
	_check("as in the book", all.raised == book.pages.size() and all.founders == book.houses().size() and all.generation == book.pages.values().map(func(one: Dictionary) -> int: return one.kaiju.genome.generation).max())
	_check("the lost and the legends", all.fallen.size() == run.gone.filter(func(one: Dictionary) -> bool: return one.how in Campaign.LOST).size() and all.legends == [run.roster[1].genome.name])
	_check("four bosses", all.bosses == ["Old Smokestack", "Whiteout", "The Conductor", "World Eater"] and all.day == 200)
	run.cheered = true
	_check("once", not Campaign.is_due(run) and not Campaign.is_due(Run.from_snapshot(run.snapshot())))
	_live_until(run, 250, true)
	run.report = {}
	run.raid_report = {}
	_check("nor for a later boss", run.boss_log[-1].won and run.boss_log[-1].id == "undertow" and not Campaign.is_due(run))
	return verdict()


func check_the_city_sees_it_coming():
	var run: RefCounted = Run.new_game(4)
	var night: int = Boss.next_night(run)
	for one: Array in [[11, ""], [10, "sign"], [6, "sign"], [5, "patrol"], [2, "warn"], [1, "warn"], [0, "night"]]:
		run.day = night - one[0]
		var now: Dictionary = Boss.nearing(run)
		_check("%d days before: %s" % [one[0], one[1]], now.stage == one[1] and now.days == one[0] and now.id == Boss.on(run, night), str(now))
	run.day = night - 4
	run.raid_day = night - 3
	_check("a raid before it changes nothing", Boss.nearing(run).stage == "patrol")
	run.day = night
	Boss.settle(run, Boss.on(run, night), false)
	run.day = night + 1
	_check("no all-clear after losing", not Boss.nearing(run).clear and Boss.nearing(run).stage == "")
	run.boss_log[-1].won = true
	_check("one after winning", Boss.nearing(run).clear)
	run.day += 1
	_check("for a day", not Boss.nearing(run).clear)
	return verdict()
