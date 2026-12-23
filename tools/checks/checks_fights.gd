extends "res://addons/hatchery/testing/check_module.gd"
## Battles: who meets whom, winners helping out, numbers and strength both
## counting, every form holding its own, and a ladder a raiser can climb.
const Battle = preload("res://scripts/rules/battle.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Run = preload("res://scripts/rules/run.gd")


## A grown kaiju of one element with 60 potential and these shares trained.
func _kaiju(shares: Array, form: String = "", element: String = "fire") -> RefCounted:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var it: RefCounted = Kaiju.make(Genome.wild(rng), 1.0)
	it.genome.element = [element, element]
	for i in range(4):
		it.genome.potential[Genes.STATS[i]] = 60
		it.raised[Genes.STATS[i]] = shares[i]
	return it if form == "" else it.imagined(form)


## The share of `rounds` battles that `mine` wins.
func _wins(mine: Array, theirs: Array, rounds: int = 60) -> float:
	var won: int = 0
	for i in range(rounds):
		won += int(Battle.between(mine, theirs, i * 77 + 1).won)
	return float(won) / rounds


func check_pairing():
	for one: Array in [[3, 1, [0, 0, 0], [0]], [3, 2, [0, 1, 0], [0, 1]], [3, 3, [0, 1, 2], [0, 1, 2]], [1, 3, [0], [0, 0, 0]], [2, 3, [0, 1], [0, 1, 0]]]:
		_check("%d against %d" % [one[0], one[1]], Battle.lanes(one[0], one[1]) == Array(one[2], TYPE_INT, "", null)
			and Battle.lanes(one[1], one[0]) == Array(one[3], TYPE_INT, "", null))
	return verdict()


func check_winners_help_the_others():
	var weak: RefCounted = _kaiju([0.2, 0.2, 0.2, 0.2])
	var strong: RefCounted = _kaiju([1.0, 1.0, 1.0, 1.0])
	var even: RefCounted = _kaiju([0.4, 0.4, 0.4, 0.4])
	_check("alone, the weak one loses", _wins([weak], [even]) < 0.1)
	var both: float = _wins([strong, weak], [even, even])
	_check("a strong friend turns it", both > 0.9, str(both))
	var battle: RefCounted = Battle.between([strong, weak, weak], [even, even, even], 3)
	var joined: Array = battle.log.filter(func(one: Dictionary) -> bool: return one.kind == "join")
	_check("a winner joins another fight", not joined.is_empty())
	var fallen: Array = []
	var last: float = 0.0
	for one: Dictionary in battle.log:
		_check("told in order", one.t >= last)
		last = one.t
		if one.kind == "down":
			_check("nobody falls twice", one.who not in fallen)
			fallen.append(one.who)
		elif one.kind == "join":
			_check("only the standing join", one.who not in fallen)
		else:
			# Two blows can land in one moment, but the fallen never strike.
			_check("only the standing strike", one.kind == "thorns" or one.by not in fallen)
	return verdict()


func check_numbers_and_strength_both_count():
	var plain: RefCounted = _kaiju([0.4, 0.4, 0.4, 0.4])
	var good: RefCounted = _kaiju([0.75, 0.75, 0.75, 0.75])
	var superb: RefCounted = _kaiju([1.0, 1.0, 1.0, 1.0], "asura")
	print("    3 plain beat 1 good %.2f, 2 plain beat 1 good %.2f, 3 plain beat 1 superb %.2f" % [
		_wins([plain, plain, plain], [good]), _wins([plain, plain], [good]), _wins([plain, plain, plain], [superb])])
	_check("three beat one better", _wins([plain, plain, plain], [good]) > 0.8)
	_check("two far weaker ones are no sure thing", _wins([plain, plain], [good]) < 0.95)
	_check("one better beats one", _wins([good], [plain]) > 0.9)
	_check("being strong against it helps", _wins([_kaiju([0.4, 0.4, 0.4, 0.4], "", "water")], [plain]) > 0.75)
	return verdict()


func check_no_stat_rules():
	var singles: Array[String] = []
	for i in range(4):
		var shares: Array = [0.25, 0.25, 0.25, 0.25]
		shares[i] = 0.9
		var total: float = 0.0
		for j in range(4):
			if i != j:
				var other: Array = [0.25, 0.25, 0.25, 0.25]
				other[j] = 0.9
				total += _wins([_kaiju(shares)], [_kaiju(other)], 40) / 3.0
		singles.append("%s %.2f" % [Genes.STATS[i], total])
		_check("training only %s" % Genes.STATS[i], total > 0.15 and total < 0.85, "%.2f" % total)
	print("    one stat against the others: " + ", ".join(singles))
	return verdict()


## In parts, so that they can run at the same time.
func check_no_form_rules_alone_first():
	return _forms_against_all(1, 0, 3)


func check_no_form_rules_alone_second():
	return _forms_against_all(1, 1, 3)


func check_no_form_rules_alone_third():
	return _forms_against_all(1, 2, 3)


func check_no_form_rules_teams_first():
	return _forms_against_all(3, 0, 4)


func check_no_form_rules_teams_second():
	return _forms_against_all(3, 1, 4)


func check_no_form_rules_teams_third():
	return _forms_against_all(3, 2, 4)


func check_no_form_rules_teams_fourth():
	return _forms_against_all(3, 3, 4)


## Every `parts`th final form from `part` on, against all the others.
func _forms_against_all(size: int, part: int, parts: int) -> String:
	var finals: Array = Genes.data().forms.keys().filter(func(id: String) -> bool: return Genes.forms_after(id).is_empty())
	var told: Array[String] = []
	for i in range(part, finals.size(), parts):
		var id: String = finals[i]
		var total: float = 0.0
		for other: String in finals:
			if other != id:
				# Its form is one of a team whose other two are plain.
				var plain: RefCounted = _kaiju([0.6, 0.6, 0.6, 0.6])
				var mine: Array = [_kaiju([0.4, 0.4, 0.4, 0.4], id), plain, plain].slice(0, size)
				var theirs: Array = [plain, _kaiju([0.4, 0.4, 0.4, 0.4], other), plain] if size == 3 else [_kaiju([0.4, 0.4, 0.4, 0.4], other)]
				total += _wins(mine, theirs, 20) / (finals.size() - 1)
		told.append("%s %.2f" % [id, total])
		_check("%s, %d a side" % [id, size], total > 0.2 and total < 0.8, "%.2f" % total)
	print("    final forms, %d a side: %s" % [size, ", ".join(told)])
	return verdict()


## Three kaiju, each raised for a final form while resting when tired, fight
## whenever all are rested. Early rivals fall soon, and later ones much later.
func check_the_ladder_can_be_climbed():
	for seed_value in range(3):
		var run: RefCounted = Run.new_game(seed_value + 60)
		run._join(Kaiju.make(Genome.wild(run.rng), 0.3))
		var goals: Array[String] = ["asura", "fortress", "hydra"]
		var days: Array[int] = []
		var tries: int = 0
		var longest: float = 0.0
		for i in range(70):
			for k in range(3):
				_train(run, run.roster[k], goals[k])
			if run.suggested_team().size() == 3 and run.day % 2 == 0:
				tries += 1
				var battle: RefCounted = run.fight(run.suggested_team())
				longest = maxf(longest, battle.time)
				if battle.won:
					days.append(run.day)
			run.next_day()
		print("    seed %d: rivals beaten on days %s in %d tries, longest %.0fs" % [seed_value + 60, days, tries, longest])
		_check("the first rival falls early", not days.is_empty() and days[0] < 16)
		_check("there is progress", days.size() >= 5, str(days.size()))
		_check("the ladder outlasts one generation", days.size() < 25, str(days.size()))
	return verdict()


func _train(run: RefCounted, kaiju: RefCounted, wanted: String) -> void:
	var first: String = Genes.form(wanted).after
	var goal: String = first if kaiju.form() == "" else wanted
	var missing: Array[String] = kaiju.missing(goal)
	var job: String = missing[0] if not missing.is_empty() else Genes.STATS[run.day % 4]
	run.set_job(kaiju, "rest" if kaiju.fatigue > 60 else job)


func check_fighting_and_the_save():
	var run: RefCounted = Run.new_game(8)
	var alone: Array[int] = [1]
	var twice: Array[int] = [1, 1]
	var none: Array[int] = []
	_check("the young cannot fight", run.fight(alone) == null and run.fight_block(run.roster[0]) == "fight_young")
	var hero: RefCounted = run.roster[0]
	hero.growth = 1.0
	for stat in Genes.STATS:
		hero.genome.potential[stat] = 90
		hero.raised[stat] = 0.6
	_check("nobody fights twice at once", run.fight(twice) == null)
	_check("an empty team cannot fight", run.fight(none) == null)
	var again: RefCounted = Run.from_snapshot(run.snapshot())
	var rival: String = run.rivals()[0].genome.name
	_check("the same rivals wait after loading", again.rivals()[0].genome.name == rival)
	var prize: String = run.prize_element()
	var battle: RefCounted = run.fight(alone)
	_check("it wins", battle.won and run.rank == 1)
	_check("and is rewarded", run.essence[prize] == 3 and hero.genome.potential.power == 91 and hero.fatigue == 35)
	_check("a loaded game fights the same", again.fight(alone).log == battle.log)
	_check("the rank is saved", Run.from_snapshot(run.snapshot()).rank == 1)
	hero.fatigue = 80
	_check("the tired cannot fight", run.fight(alone) == null)
	var data: Dictionary = run.snapshot()
	data.erase("rank")
	_check("a save from before fights still loads", Run.problems(data).is_empty() and Run.from_snapshot(data).rank == 0)
	return verdict()
