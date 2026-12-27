extends "res://addons/hatchery/testing/check_module.gd"
const Run = preload("res://scripts/rules/run.gd")
const Assistant = preload("res://scripts/rules/assistant.gd")
const Hints = preload("res://scripts/rules/hints.gd")
const Machines = preload("res://scripts/rules/machines.gd")


func check_assistant_priorities():
	var run: RefCounted = Run.new_game(12)
	var one: RefCounted = run.current()
	_check("first day", Assistant.briefing(run).text == "play_training_title")
	run.day = 2
	run.raid_day = 30
	_check("quiet", Assistant.briefing(run).text == "pip_quiet")
	run._tell("news_trained", {}, one.id)
	run._tell("news_grown", {}, one.id)
	run._tell("news_evolved", {}, one.id)
	var before: Dictionary = run.snapshot()
	_check("event order", Assistant.briefing(run).text == "news_grown")
	_check("read only", Assistant.briefing(run).text == "news_grown" and before == run.snapshot())
	run._tell("news_exhausted", {}, one.id)
	_check("care", Assistant.briefing(run).text == "pip_rested")
	run.wilds_report.append({"id": one.id, "end": "closer", "name": one.genome.name})
	_check("return", Assistant.briefing(run).text == "wilds_closer")
	run.raid_day = run.day + 1
	_check("no adult", Assistant.briefing(run).text == "pip_no_guard")
	one.growth = 1.0
	_check("danger first", Assistant.briefing(run).text == "pip_unguarded")
	run.set_job(one, "watch")
	_check("guard posted", Assistant.briefing(run).text == "wilds_closer")
	run.raid_report.fallen = [one.id]
	_check("loss", Assistant.briefing(run).text == "raid_fallen")
	return verdict()


func check_assistant_instruments():
	var run: RefCounted = Run.new_game(12)
	var one: RefCounted = run.current()
	run.funds = 2000
	_check("no measurements", Assistant.training(run, one).rooms.is_empty() and Assistant.readings(run, one).is_empty())
	var genes: Dictionary = one.genome.slots
	genes.arms[-1] = "none"
	genes.organ[-1] = "none"
	_check("unidentified", Assistant.carried(run, one).is_empty())
	genes.arms[-1] = "claws" if genes.arms[0] != "claws" else "fists"
	genes.organ[-1] = "heart" if genes.organ[0] != "heart" else "ember"
	_check("hidden differences ignored", Assistant.carried(run, one).is_empty())
	one.known.append("gene:arms")
	_check("free discovery", Assistant.carried(run, one).trait.id == genes.arms[-1])
	one.known.clear()
	genes.species[-1] = "phoenix"
	for id: String in ["scales", "meter", "scanner", "scanner2", "scanner3"]:
		_check("purchase " + id, Machines.buy(run, id))
		var saved: RefCounted = Run.from_snapshot(run.snapshot())
		for state: RefCounted in [run, saved]:
			var who: RefCounted = state.current()
			var advice: Dictionary = Assistant.training(state, who)
			_check("measured", advice.rooms.size() == 4 and advice.rooms[advice.best] == advice.rooms.values().max())
			_check("blend", Assistant.readings(state, who).is_empty() == ("meter" not in state.machines))
			var traits: Dictionary = Assistant.carried(state, who)
			_check("scanner", traits.has("trait") == ("scanner" in state.machines))
			if "scanner3" in state.machines:
				_check("unnamed species", traits.species.id == "unknown")
				state.firsts.append("species:phoenix")
				_check("known species", Assistant.carried(state, who).species.id == "phoenix")
			else:
				_check("no species hint", not traits.has("species"))
			_check("deep", traits.has("organ") == ("scanner2" in state.machines))
		_check("no saved log", saved.loaded_today and saved.news.is_empty())
	return verdict()


func check_hints_come_when_stuck_and_go_for_good():
	var run: RefCounted = Run.new_game(12)
	var one: RefCounted = run.current()
	run.raid_day = 60
	run.day = Hints.SETTLED
	for kaiju: RefCounted in run.roster:
		kaiju.known.assign(["power", "guard"])
		kaiju.fatigue = 0
	var hints := Hints.new()
	var before: String = str(run.snapshot())
	hints.look(run)
	var brief: Dictionary = Assistant.briefing(run, hints)
	_check("an untried ground", brief.text == "pip_try_ground" and brief.ground == "reflex", str(brief))
	_check("read only", str(run.snapshot()) == before)
	_check("without hints as before", Assistant.briefing(run).text == "pip_quiet")
	one.job = "reflex"
	hints.look(run)
	_check("trying it is enough for good", hints.done.has(Hints.GROUND) and Assistant.briefing(run, hints).text == "pip_quiet")
	one.job = "rest"
	# Drops turned down.
	for i in range(Hints.TRIES - 1):
		hints.turned_down("A", "Power", "ground_full")
	_check("twice is no pattern", hints.refusal().is_empty())
	hints.turned_down("A", "Power", "ground_full")
	_check("three times are", Assistant.briefing(run, hints).text == "pip_drop_full")
	hints.dropped()
	for i in range(5):
		hints.turned_down("A", "Watch", "rampage_young")
	_check("explained once, never again", hints.refusal().is_empty() and hints.done.has(Hints.DROPS))
	# Money.
	run.funds = 100000
	hints.look(run)
	_check("not on the first day of plenty", Assistant.briefing(run, hints).text == "pip_quiet")
	run.day += Hints.IDLE_DAYS
	hints.look(run)
	brief = Assistant.briefing(run, hints)
	_check("then the Lab", brief.text == "pip_try_lab" and brief.lab, str(brief))
	run.day = 40
	_check("danger comes first", Assistant.briefing(run, hints).text == "pip_boss_days")
	run.day = Hints.SETTLED + Hints.IDLE_DAYS
	_check("bought", Machines.buy(run, Hints.cheapest(run)) if Hints.cheapest(run) not in Machines.works() else Machines.improve(run, Hints.cheapest(run)))
	hints.look(run)
	_check("no more of the Lab", Assistant.briefing(run, hints).text == "pip_quiet")
	# The first raid.
	run.raid_day = run.day + 1
	one.growth = 1.0
	hints.look(run)
	_check("a first raid nobody is ready for", Assistant.briefing(run, hints).text == "pip_first_raid")
	run.set_job(one, "watch")
	hints.look(run)
	run.set_job(one, "rest")
	hints.look(run)
	_check("the plain warning stays for ever", Assistant.briefing(run, hints).text == "pip_unguarded")
	return verdict()
