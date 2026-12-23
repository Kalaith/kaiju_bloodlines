extends "res://addons/hatchery/testing/check_module.gd"
## Little is known at first: tastes, abilities and hidden genes are found out by
## living with kaiju, once each, and are remembered in the save.
const Run = preload("res://scripts/rules/run.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")


func check_tastes_are_learned_by_trying():
	var run: RefCounted = Run.new_game(9)
	var kaiju: RefCounted = run.roster[0]
	_check("nothing is known at first", kaiju.known.is_empty() and not Knowledge.can_foretell(kaiju, kaiju.loves()))
	var told: Callable = func(what: String) -> int: return run.news.filter(func(one: Dictionary) -> bool: return one.text == what).size()
	run.set_job(kaiju, kaiju.loves())
	run.next_day()
	_check("it shows what it loves", Knowledge.tried(kaiju, kaiju.loves()) and told.call("news_loves") == 1)
	run.next_day()
	_check("which is news once", told.call("news_loves") == 0)
	kaiju.fatigue = 0
	run.set_job(kaiju, kaiju.dislikes())
	run.next_day()
	_check("and what it dislikes", Knowledge.tried(kaiju, kaiju.dislikes()) and told.call("news_dislikes") == 1)
	_check("it is remembered", Run.problems(run.snapshot()).is_empty() and Run.from_snapshot(run.snapshot()).roster[0].known == kaiju.known)
	var broken: Dictionary = run.snapshot()
	broken.roster[0].known = ["teapot"]
	_check("nonsense is refused", not Run.problems(broken).is_empty())
	return verdict()


func check_children_give_genes_away():
	var given: int = 0
	for seed_value in range(40):
		var run: RefCounted = Run.new_game(seed_value + 300)
		for kaiju: RefCounted in run.roster:
			kaiju.growth = 1.0
		run.breed(run.roster[0], run.roster[1])
		for i in range(3):
			run.next_day()
		var child: RefCounted = run.roster[-1]
		for slot: String in child.genome.origins:
			var origin: String = child.genome.origins[slot]
			var parent: RefCounted = run.roster[0 if origin.begins_with("A") else 1]
			if origin.ends_with("hidden"):
				given += 1
				_check("the parent's hidden %s is known" % slot, Knowledge.hidden_gene(run, parent, slot))
				var hidden: String = parent.genome.element[1] if slot == "element" else parent.genome.slots[slot][1]
				_check("and is what the child shows", hidden == (child.genome.element[0] if slot == "element" else child.genome.part(slot)))
		var known: int = run.roster[0].known.size() + run.roster[1].known.size()
		_check("nothing else is", known == child.genome.origins.values().filter(func(origin: String) -> bool: return origin.ends_with("hidden")).size(), str(known))
		run.machines.append("scanner")
		_check("a scanner knows all", Genes.SLOTS.all(func(slot: String) -> bool: return Knowledge.hidden_gene(run, child, slot)))
	_check("it happens", given > 20, str(given))
	return verdict()


func check_abilities_are_seen_in_fights():
	var run: RefCounted = Run.new_game(5)
	run._join(Kaiju.make(Genome.wild(run.rng), 1.0).imagined("asura"))
	_check("no form has been seen", run.seen.is_empty())
	run.fight([run.roster[2].id] as Array[int])
	_check("fighting shows what its forms do", "asura" in run.seen and "ravager" in run.seen, str(run.seen))
	run.rank = 8
	run.roster[2].fatigue = 0
	var form: String = run.rivals()[0].form()
	run.fight([run.roster[2].id] as Array[int])
	_check("and the rivals'", form in run.seen, str(run.seen))
	_check("each once", run.seen.all(func(one: String) -> bool: return run.seen.count(one) == 1))
	_check("it is remembered", Run.from_snapshot(run.snapshot()).seen == run.seen)
	return verdict()


## Planning a pair says everything that is known and nothing that is not.
func check_planning_tells_only_what_is_known():
	var secrets: int = 0
	for seed_value in range(20):
		var run: RefCounted = Run.new_game(seed_value + 700)
		var kaiju: RefCounted = run.roster[0]
		var before: Dictionary = Knowledge.passes_on(run, kaiju)
		for slot: String in Genes.SLOTS + ["element"]:
			var genes: Array = kaiju.genome.element if slot == "element" else kaiju.genome.slots[slot]
			_check("%s keeps its secret" % slot, before[slot].hidden.is_empty() and before[slot].unknown and before[slot].shown == [genes[0]], str(before[slot]))
			if genes[1] == genes[0]:
				continue
			secrets += 1
			kaiju.known.append(Knowledge.GENE + slot)
			var after: Dictionary = Knowledge.passes_on(run, kaiju)[slot]
			_check("a child gave %s away" % slot, after.hidden == [genes[1]] and not after.unknown, str(after))
	_check("there were secrets", secrets > 10, str(secrets))
	return verdict()
