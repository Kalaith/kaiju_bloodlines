extends "res://addons/hatchery/testing/check_module.gd"
## Exposure to essence: what a kaiju turns into, how its blood answers, what
## hurts and hardens it, and how strength in an element grows and is passed on.
const Attune = preload("res://scripts/rules/attune.gd")
const Battle = preload("res://scripts/rules/battle.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Run = preload("res://scripts/rules/run.gd")


func _born(shown: String, hidden: String) -> RefCounted:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var genome: RefCounted = Genome.wild(rng)
	genome.element = [shown, hidden]
	return Kaiju.make(genome, 1.0)


## A game of two grown kaiju with these genes.
func _game(first: Array, second: Array) -> RefCounted:
	var run: RefCounted = Run.new_game(6)
	for i in range(2):
		var one: RefCounted = run.roster[i]
		one.growth = 1.0
		one.genome.element = [first, second][i]
		one.blend = Attune.birth(one.genome)
	return run


func check_everyone_is_born_what_its_genes_show():
	var all: Array = Genes.data().elements.keys() + Genes.data().compounds.keys()
	for shown: String in all:
		for hidden: String in all:
			var it: RefCounted = _born(shown, hidden)
			if Attune.is_changing(it) or Attune.leaning(it) != shown:
				_check("%s over %s" % [shown, hidden], false, str(it.blend))
	return verdict()


## Fire and water in equal parts: steam for mixed blood, but pure fire blood
## often stays fire.
func check_half_and_half():
	var became: Dictionary = {}
	var nights: int = 0
	for hidden: String in ["water", "fire"]:
		became[hidden] = {}
		for i in range(200):
			var it: RefCounted = _born("fire", hidden)
			it.blend = {"fire": 0.5, "water": 0.5}
			var rng := RandomNumberGenerator.new()
			rng.seed = i
			var what: String = ""
			for night in range(60):
				what = Attune.night(it, false, rng)
				nights += 1
				if what != "":
					break
			became[hidden][it.element()] = became[hidden].get(it.element(), 0) + 1
	print("    half fire, half water: mixed blood %s, pure fire blood %s; %.1f nights" % [became.water, became.fire, nights / 400.0])
	_check("mixed blood turns to steam", became.water == {"steam": 200})
	_check("pure blood is as likely to hold", became.fire.steam > 70 and became.fire.fire > 70)
	return verdict()


func check_essence_moves_it():
	var needed: Array[int] = []
	for case: Array in [["fire", "water", "water", "steam"], ["fire", "fire", "electric", "plasma"], ["fire", "fire", "electric", "electric"]]:
		var it: RefCounted = _born(case[0], case[1])
		var count: int = 0
		while Attune.leaning(it) != case[3] and count < 60:
			Attune.expose(it, case[2], 1.0)
			count += 1
		needed.append(count)
		_check("the blend stays whole", absf(it.blend.values().reduce(func(a: float, b: float) -> float: return a + b) - 1.0) < 0.001)
	print("    essence to steam with water blood %d, to plasma %d, all the way to electric %d" % needed)
	_check("no single essence does it", needed[0] >= 2 and needed[1] >= 4)
	_check("blood helps, and further takes longer", needed[0] < needed[1] and needed[1] < needed[2] and needed[2] < 25)
	return verdict()


func check_what_hurts_hardens():
	var run: RefCounted = _game(["nature", "nature"], ["nature", "nature"])
	var it: RefCounted = run.roster[0]
	run.machines.append("treatment")
	run.set_job(it, "treatment")
	run.essence = {"fire": 40, "nature": 5}
	var readiness: float = it.readiness()
	_check("charge treatment", Run.Facilities.infuse(run, "treatment", "fire"))
	Run.Facilities.spend(run, it, {})
	_check("fire hurts nature", it.wound > 5.0 and it.readiness() < readiness and it.health_share() < 1.0, str(it.wound))
	it.wound = 75
	Run.Facilities.spend(run, it, {})
	_check("too hurt, it takes no more", it.wound == 75 and run.news[-1].args.result == "too_hurt")
	_check("but its own never hurts", not Run.Facilities.too_hurt(it, "nature"))
	# Keep nature throughout to isolate repeated exposures from changes overnight.
	for i in range(40):
		it.wound = 0.0
		it.blend = {"nature": 1.0}
		Run.Facilities.spend(run, it, {})
	_check("in the end fire does nothing to it", it.genome.resist.fire == 1.0 and it.wound == 0.0 and Battle.edge("fire", "nature", it.genome.resist) == 0)
	_check("once told", run.news.filter(func(one: Dictionary) -> bool: return one.text == "news_hardened").size() == 1)
	_check("which holds in a fight", _taken(it) < _taken(_born("nature", "nature")) * 0.9)
	it.wound = 50.0
	it.job = "rest"
	run.next_day()
	_check("rest heals", it.wound == 25.0, str(it.wound))
	return verdict()


## Damage per blow that a fire kaiju deals it.
func _taken(kaiju: RefCounted) -> float:
	var total: float = 0.0
	var count: int = 0
	for i in range(20):
		for one: Dictionary in Battle.between([_born("fire", "fire")], [kaiju], i).log:
			if one.kind == "hit" and one.by == 0:
				total += one.amount
				count += 1
	return total / count


func check_compounds_in_a_fight():
	_check("the old wheel is as it was", Battle.match_up("water", "fire") == 1.0 and Battle.match_up("fire", "water") == -1.0 and Battle.match_up("fire", "void") == -1.0)
	_check("steam against nature evens out", Battle.match_up("steam", "nature") == 0.0)
	_check("steam does not fear water", Battle.match_up("water", "steam") == 0.0)
	_check("half as strong through one element", Battle.match_up("steam", "ice") == 0.5)
	return verdict()


func check_company_and_foes_leave_their_mark():
	var run: RefCounted = _game(["fire", "fire"], ["poison", "poison"])
	var a: RefCounted = run.roster[0]
	run.set_job(a, "guard")
	run.set_job(run.roster[1], "guard")
	run.next_day()
	_check("sparring moves both", a.blend.get("poison", 0.0) > 0.01 and run.roster[1].blend.get("fire", 0.0) > 0.01, str(a.blend))
	run = _game(["fire", "fire"], ["fire", "fire"])
	a = run.roster[0]
	run.set_job(a, "guard")
	run.set_job(run.roster[1], "guard")
	run.next_day()
	_check("sparring with its own kind strengthens it", a.genome.attuned == 0.5 and a.elemental() > 1.0)
	# At the gate, against raiders of water.
	for kaiju: RefCounted in run.roster:
		kaiju.fatigue = 0
		for stat in Genes.STATS:
			kaiju.genome.potential[stat] = 60
			kaiju.raised[stat] = 0.25
	run.set_job(a, "watch")
	run.raid_day = run.day
	for one: RefCounted in run.raiders():
		one.genome.element = ["water", "water"]
	run.next_day()
	_check("so does the watch", a.blend.get("water", 0.0) > 0.02 and a.wound > 0.0 and a.genome.resist.get("water", 0.0) > 0.0, str(a.blend))
	_check("and it can all be saved", Run.problems(run.snapshot()).is_empty())
	return verdict()


func check_strength_is_passed_on():
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var a: RefCounted = _born("fire", "fire")
	var b: RefCounted = _born("fire", "fire")
	for i in range(40):
		Attune.expose(a, "fire", 1.0)
		Attune.expose(b, "fire", 1.0)
	b.genome.resist = {"water": 1.0}
	_check("it shows", a.manifest() == "fire" and a.elemental() > 1.1)
	var child: RefCounted = Genome.breed(a.heritage(), b.heritage(), 1.0, 1.0, rng)
	_check("a fire child has some of it", is_equal_approx(child.attuned, 28.0) and is_equal_approx(child.resist.water, 0.25), "%s %s" % [child.attuned, child.resist])
	Attune.turn(a, "steam")
	_check("a compound keeps its strength", a.genome.attuned == 40.0)
	Attune.turn(a, "poison")
	_check("another element does not", a.genome.attuned == 20.0)
	a.turned = "steam"
	var steam: int = 0
	for i in range(200):
		child = Genome.breed(a.heritage(), b.heritage(), 1.0, 1.0, rng)
		steam += int(child.element[0] == "steam")
		if not Genome.problems(child.snapshot()).is_empty():
			_check("a child is sound", false, str(child.element))
	_check("steam is inherited", steam > 40 and steam < 130, str(steam))
	return verdict()


func check_facility_infusions():
	var run: RefCounted = _game(["poison", "poison"], ["water", "poison"])
	var a: RefCounted = run.find(1)
	var b: RefCounted = run.find(2)
	Attune.turn(b, "acid")
	run.essence = {"poison": 2, "fire": 1}
	_check("locked", not run.set_job(a, "spa") and not Run.Facilities.infuse(run, "spa", "poison"))
	run.funds = 45
	_check("buy once", Run.Machines.buy(run, "spa") and run.funds == 0 and not Run.Machines.buy(run, "spa"))
	_check("prepare empty spa", Run.Facilities.infuse(run, "spa", "poison") and run.essence.poison == 1)
	_check("no overwrite", not Run.Facilities.infuse(run, "spa", "fire") and run.essence.fire == 1)
	_check("two places", run.set_job(a, "spa") and run.set_job(b, "spa"))
	run._join(_born("nature", "nature"))
	var c: RefCounted = run.find(3)
	_check("full", not run.set_job(c, "spa") and c.job == "rest")
	var before: float = b.genome.attuned
	var share: float = b.blend.poison
	a.fatigue = 90
	a.wound = 80.0
	_check("waits for the day", a.genome.attuned == 0 and run.infusions.spa.days == 3)
	run.next_day()
	_check("pure and compound", a.genome.attuned > 0 and b.genome.attuned > before and b.blend.poison > share)
	_check("spa recovery", a.fatigue == 0 and a.wound == 30.0 and a.insight > 0.0)
	_check("one tick per facility", run.infusions.spa.days == 2 and run.essence.poison == 1)
	run.set_job(a, "rest")
	run.set_job(c, "spa")
	var save: Dictionary = run.snapshot()
	_check("valid", Run.problems(save).is_empty(), str(Run.problems(save)))
	var loaded: RefCounted = Run.from_snapshot(save)
	before = loaded.find(1).genome.attuned
	loaded.next_day()
	_check("new guest gets poison", loaded.find(3).blend.get("poison", 0.0) > 0 and loaded.find(3).wound == 0)
	_check("former guest unaffected", loaded.find(1).genome.attuned == before and loaded.infusions.spa.days == 1)
	loaded.set_job(loaded.find(2), "rest")
	loaded.set_job(loaded.find(3), "rest")
	loaded.next_day()
	_check("expires while empty", loaded.infusions.is_empty() and loaded.essence.poison == 1)
	_check("new bath", Run.Facilities.infuse(loaded, "spa", "fire") and loaded.essence.fire == 0)
	save.infusions.spa.element = "bogus"
	_check("unknown element refused", not Run.problems(save).is_empty())
	save.infusions.spa.element = "poison"
	save.infusions.spa.days = -1
	_check("invalid timer refused", not Run.problems(save).is_empty())
	save.infusions = {"garden": {"element": "water", "days": 1}}
	_check("missing facility refused", not Run.problems(save).is_empty())
	return verdict()


func check_facility_mentors():
	var run: RefCounted = Run.new_game(12)
	run.machines.assign(["garden", "academy"])
	var mentor: RefCounted = run.find(1)
	var pupil: RefCounted = run.find(2)
	_check("adult needed", not run.set_job(mentor, "academy"))
	mentor.growth = 1.0
	mentor.age = 15
	run.set_job(mentor, "academy")
	run.set_job(pupil, "garden")
	run.next_day()
	_check("meditation without lessons", pupil.insight == 0.5 and mentor.insight == 0.0)
	run.set_job(pupil, "power")
	pupil.fatigue = 100
	run.next_day()
	_check("no lesson while tired", mentor.insight == 0.0)
	var expected: float = pupil.gain("power", 1.25)
	run.next_day()
	_check("mentor and student", mentor.insight == 0.75 and is_equal_approx(pupil.raised.power, expected))
	run.party.append(mentor.id)
	_check("absent mentor", run.company(pupil, "power").worth == 1.0)
	run.party.clear()
	run.funds = 60
	Run.Machines.upgrade(run, "academy", "places")
	var second: RefCounted = _born("water", "fire")
	second.age = 20
	run._join(second)
	_check("second mentor", run.set_job(second, "academy"))
	_check("non-stacking bonus", run.company(pupil, "power").worth == 1.25)
	run.next_day()
	_check("both teach", mentor.insight == 1.5 and second.insight == 0.75)
	return verdict()


func check_facility_mixers():
	var run: RefCounted = _game(["fire", "fire"], ["nature", "nature"])
	run.funds = 105
	run.essence = {"water": 2, "poison": 2, "ice": 1}
	_check("facility first", not Run.Machines.buy(run, "spa_mixer"))
	_check("buy spa", Run.Machines.buy(run, "spa"))
	_check("start with poison", Run.Facilities.infuse(run, "spa", "poison"))
	run.next_day()
	_check("mixer needed", not Run.Facilities.infuse(run, "spa", "water") and run.essence.water == 2)
	_check("permanent purchase", Run.Machines.buy(run, "spa_mixer") and run.funds == 0)
	_check("different ingredients only", not Run.Facilities.infuse(run, "spa", "poison") and run.essence.poison == 1)
	_check("make acid", Run.Facilities.infuse(run, "spa", "water") and run.infusions.spa.element == "acid")
	_check("no refill", run.essence.water == 1 and run.infusions.spa.days == 2)
	_check("two ingredients only", not Run.Facilities.infuse(run, "spa", "ice") and run.essence.ice == 1)
	var save: Dictionary = run.snapshot()
	_check("valid compound", Run.problems(save).is_empty(), str(Run.problems(save)))
	save.machines.erase("spa_mixer")
	_check("cannot load compound without mixer", not Run.problems(save).is_empty())
	run.set_job(run.find(1), "spa")
	run.next_day()
	var guest: RefCounted = run.find(1)
	_check("both ingredients without wounds", guest.blend.get("water", 0.0) > 0 and guest.blend.get("poison", 0.0) > 0 and guest.wound == 0)
	run.next_day()
	_check("normal expiry", run.infusions.is_empty())
	run.machines.append("garden")
	Run.Facilities.infuse(run, "garden", "poison")
	_check("mixer local to spa", not Run.Facilities.infuse(run, "garden", "water"))
	var nature: RefCounted = run.find(2)
	_check("Acid warns about Poison even when Nature beats Water", Run.Facilities.wounds(nature, "acid"))
	nature.wound = 75
	_check("a harmful ingredient pauses treatment", Run.Facilities.too_hurt(nature, "acid"))
	for compound: String in Genes.data().compounds:
		var parts: Array = Genes.makeup(compound)
		for i in range(2):
			run.infusions.spa = {"element": parts[i], "days": 1}
			_check("recipe " + compound, Run.Facilities.mixture(run, "spa", parts[1 - i]) == compound)
	return verdict()


func check_facility_upgrades():
	for place: String in Run.Machines.FACILITIES:
		var run: RefCounted = _game(["nature", "nature"], ["water", "water"])
		run.funds = 500
		_check("build first", not Run.Machines.upgrade(run, place, "days") and run.funds == 500)
		run.machines.assign([place, Run.Machines.mixer(place)])
		run.essence = {"water": 2, "poison": 1}
		run.funds = 1
		_check("no credit", not Run.Machines.upgrade(run, place, "places") and run.funds == 1)
		run.funds = 500
		Run.Facilities.infuse(run, place, "water")
		Run.Facilities.finish_day(run)
		Run.Facilities.infuse(run, place, "poison")
		for kind: String in ["days", "places"]:
			for i in range(2):
				_check("improve " + place + kind, Run.Machines.upgrade(run, place, kind))
			_check("cap", not Run.Machines.upgrade(run, place, kind))
		_check("price", run.funds == 185)
		_check("keeps elapsed day", run.infusions[place].days == 4 and run.infusions[place].element == "acid")
		var other: String = "garden" if place == "spa" else "spa"
		_check("local levels", run.works.size() == 2 and Run.Machines.facility_value(run.works, other, "days") == 3)
		for i in range(3):
			run._join(_born("fire", "water"))
		var capacity: int = int(Run.Machines.one(place).places) + 2
		for i in range(capacity):
			_check("join " + place, run.set_job(run.roster[i], place))
		_check("no overflow", not run.set_job(run.roster[capacity], place))
		var saved: Dictionary = run.snapshot()
		_check("full save", Run.problems(saved).is_empty(), str(Run.problems(saved)))
		saved.works.erase(place + ":places")
		_check("excess occupants refused", not Run.problems(saved).is_empty())
		saved = run.snapshot()
		saved.works.erase(place + ":days")
		_check("excess days refused", not Run.problems(saved).is_empty())
		saved.works[place + ":days"] = 3
		_check("excess levels refused", not Run.problems(saved).is_empty())
		for day in range(4):
			Run.Facilities.finish_day(run)
		_check("next infusion lasts five days", Run.Facilities.infuse(run, place, "water") and run.infusions[place].days == 5)
		run.next_day()
		for guest: RefCounted in Run.Facilities.occupants(run, place):
			_check("all guests treated", guest.blend.get("water", 0.0) > 0)
	return verdict()
