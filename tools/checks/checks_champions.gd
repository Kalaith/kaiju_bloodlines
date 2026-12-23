extends "res://addons/hatchery/testing/check_module.gd"
## Named rivals: when they come, who comes, and that they are hard but not unfair.
const Run = preload("res://scripts/rules/run.gd")
const Battle = preload("res://scripts/rules/battle.gd")
const Rivals = preload("res://scripts/rules/rivals.gd")
const Champions = preload("res://scripts/rules/champions.gd")


func check_named_rivals_show_what_is_new():
	var run: RefCounted = Run.new_game(21)
	var every: int = Champions.data().champions.size()
	var met: Array[String] = []
	run.seen.append("power:breath")
	while met.size() < every:
		var id: String = Champions.of(run)
		if id == "":
			_check("an ordinary team pays as usual", run.prize_amount() == int(Battle.data().win_essence))
			run.rank += 1
			continue
		met.append(id)
		var leader: RefCounted = run.rivals()[0]
		var power: String = "power:" + Champions.one(id).parts.organ
		_check("%s has its name and power" % id, leader.genome.name == Champions.one(id).name and leader.power() == Champions.one(id).parts.organ)
		_check("%s is as made up as it should be" % id, Champions.one(id).parts.keys().all(func(slot: String) -> bool: return leader.parts()[slot] == Champions.one(id).parts[slot]))
		_check("%s pays more" % id, run.prize_amount() > int(Battle.data().win_essence))
		_check("%s is new to the player while anyone is" % id, power not in run.seen or met.size() == every)
		run.seen.append(power)
		var again: RefCounted = Run.from_snapshot(run.snapshot())
		_check("%s waits after loading, seen or not" % id, Run.problems(run.snapshot()).is_empty() and Champions.of(again) == id and again.rivals()[0].genome.name == leader.genome.name)
		run.rank += 1
	_check("each came once", met.all(func(id: String) -> bool: return met.count(id) == 1), str(met))
	_check("the one already seen came last", met[-1] == "choir", str(met))
	while Champions.of(run) == "":
		run.rank += 1
	_check("then the first is back", Champions.of(run) == met[0] and Champions.is_back(run))
	var broken: Dictionary = run.snapshot()
	broken.champions = ["teapot"]
	_check("nonsense is refused", not Run.problems(broken).is_empty())
	return verdict()


func check_named_rivals_are_fair():
	for rank: int in [3, 7, 15]:
		var usual: int = 0
		var named: int = 0
		var total: int = 0
		for id: String in Champions.data().champions:
			for i in range(24):
				var mine: Array[RefCounted] = Rivals.team(i * 7 + 1, rank)
				var theirs: Array[RefCounted] = Rivals.team(i * 7 + 2, rank)
				usual += int(Battle.between(mine, theirs, i).won)
				theirs[0] = Champions.dress(theirs[0], id)
				named += int(Battle.between(mine, theirs, i).won)
				total += 1
		_check("at rank %d they are harder, not hopeless" % rank, named <= usual + total * 0.05 and named > total * 0.22, "%d and %d of %d" % [usual, named, total])

	return verdict()
