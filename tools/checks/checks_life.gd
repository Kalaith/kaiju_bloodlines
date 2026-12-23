extends "res://addons/hatchery/testing/check_module.gd"
## What a kaiju lives through is counted, and everyone who left keeps a page,
## so that a bloodline can be followed back to its first two.
const Run = preload("res://scripts/rules/run.gd")
const Life = preload("res://scripts/rules/life.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")


func _grown_run(seed_value: int, count: int) -> RefCounted:
	var run: RefCounted = Run.new_game(seed_value)
	for i in range(count):
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0))
	return run


func check_days_are_counted():
	var run: RefCounted = _grown_run(4, 4)
	var trainer: RefCounted = run.roster[2]
	var beside: RefCounted = run.roster[3]
	var goer: RefCounted = run.roster[4]
	run.set_job(trainer, "power")
	run.set_job(beside, "power")
	run.join_party(goer)
	var where: String = run.offers()[0].id
	run.next_day()
	_check("a day of training", Life.of(trainer, Life.DAY + "power") == 1 and Life.of(trainer, Life.COMPANY) == 1, str(trainer.life))
	_check("a rampage, and no day at home", Life.of(goer, Life.RAMPAGE + where) == 1 and Life.all_of(goer, Life.DAY) == 0, str(goer.life))
	var ids: Array[int] = [run.roster[5].id]
	var battle: RefCounted = run.fight(ids)
	var fighter: RefCounted = run.roster[5]
	_check("a fight", Life.of(fighter, Life.FIGHTS) == 1 and Life.of(fighter, Life.FIGHTS_WON) == int(battle.won) and Life.of(fighter, Life.DOWNS) == int(not battle.won))
	_check("and its blows", Life.of(fighter, Life.BLOWS) > 0 and Life.of(fighter, Life.MOST_FOES) >= 1, str(fighter.life))
	var again: RefCounted = Run.from_snapshot(JSON.parse_string(JSON.stringify(run.snapshot(), "", true, true)))
	_check("saved", again.roster[5].life == fighter.life, str(again.roster[5].life))
	return verdict()


func check_nobody_is_forgotten():
	var run: RefCounted = _grown_run(5, 3)
	var mother: RefCounted = run.roster[2]
	var father: RefCounted = run.roster[3]
	_check("they breed", run.breed(mother, father))
	for i in range(3):
		run.next_day()
	var child: RefCounted = run.roster[-1]
	_check("born to them", child.parents == ([mother.id, father.id] as Array[int]) and Life.children(run, mother.id) == ([child.id] as Array[int]))
	_check("both genes know their origin", Genes.SLOTS.all(func(slot: String) -> bool: return child.genome.hidden_origins.has(slot) and child.genome.origins.has(slot)))
	child.growth = 1.0
	var genes: Dictionary = mother.genome.snapshot()
	Leaving.exile(run, mother)
	Leaving.exile(run, child)
	var again: RefCounted = Run.from_snapshot(JSON.parse_string(JSON.stringify(run.snapshot(), "", true, true)))
	var all: Dictionary = Life.everyone(again)
	_check("those gone have their page", all.has(mother.id) and all.has(child.id) and all[child.id].parents == [mother.id, father.id], str(again.gone.size()))
	# To 15 digits: reading a number back from text may change its last bit.
	var kept: Dictionary = all[mother.id].genome
	var changed: Array = genes.keys().filter(func(key: String) -> bool: return JSON.stringify(kept[key]) != JSON.stringify(genes[key]))
	_check("with their genes", changed.is_empty(), str(changed.map(func(key: String) -> Array: return [key, genes[key], kept[key]])))
	_check("children are found among the gone", Life.children(again, father.id) == ([child.id] as Array[int]))
	_check("a page is a whole kaiju", Kaiju.problems(all[mother.id]).is_empty() and Kaiju.from_snapshot(all[mother.id]).species() == mother.species())
	return verdict()


## 500 ancestors must neither bloat the save nor stall the end of a day.
func check_a_long_history_stays_light():
	var run: RefCounted = _grown_run(6, 2)
	for i in range(500):
		var one: RefCounted = Kaiju.make(Genome.wild(run.rng), 1.0).imagined("hydra")
		one.id = 1000 + i
		run.gone.append(Life.page(one, "retired", i))
	var began: int = Time.get_ticks_usec()
	var text: String = JSON.stringify(run.snapshot(), "", true, true)
	var wrote: float = (Time.get_ticks_usec() - began) / 1000.0
	began = Time.get_ticks_usec()
	var sound: bool = Run.problems(JSON.parse_string(text)).is_empty()
	print("    500 ancestors: %d KB, written in %.0f ms, checked in %.0f ms" % [text.length() / 1024, wrote, (Time.get_ticks_usec() - began) / 1000.0])
	_check("sound", sound)
	_check("under a megabyte and a half", text.length() < 1536 * 1024)
	return verdict()
