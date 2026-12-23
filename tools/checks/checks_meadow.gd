extends "res://addons/hatchery/testing/check_module.gd"
## Retired kaiju in the meadow: what they may do, what their deeds are worth to
## a child, and that they do not stop the generations.
const Run = preload("res://scripts/rules/run.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")
const Meadow = preload("res://scripts/rules/meadow.gd")
const Book = preload("res://scripts/rules/book.gd")


func _run(finals: int) -> RefCounted:
	var run: RefCounted = Run.new_game(5)
	for i in range(finals):
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0).imagined("asura"))
	run.roster[0].growth = 1.0
	run.roster[1].growth = 1.0
	return run


func check_the_retired_can_still_breed():
	var run: RefCounted = _run(4)
	var elder: RefCounted = run.roster[2]
	var other: RefCounted = run.roster[3]
	var mate: RefCounted = run.roster[0]
	var room: int = run.room()
	_check("it goes to the meadow", Leaving.retire(run, elder, true) and elder not in run.roster and run.anyone(elder.id) == elder)
	_check("its place is free", run.room() == room + 1)
	_check("the bloodline gains as ever", run.bloodline > 1.0)
	Leaving.retire(run, other, true)
	_check("two retired do not breed", run.breeding_block(elder, other) == "breed_elders")
	_check("with one from the paddock it does", run.breed(mate, elder))
	_check("then it rests", run.breeding_block(run.roster[1], elder) == "breed_elder_rests" and elder.fatigue == 0)
	var again: RefCounted = Run.from_snapshot(JSON.parse_string(JSON.stringify(run.snapshot())))
	_check("saved", again.meadow.size() == 2 and Meadow.place_of(again, again.anyone(elder.id)).eggs == 4 and Run.problems(again.snapshot()).is_empty())
	_check("the book knows", Book.of(run).pages[elder.id].how == Book.MEADOW)
	Leaving.retire(run, run.roster[2], true)
	_check("three at most", not Leaving.retire(run, run.roster[2], true) and run.meadow.size() == 3)
	return verdict()


func check_five_eggs_and_it_goes():
	var run: RefCounted = _run(3)
	var elder: RefCounted = run.roster[2]
	Leaving.retire(run, elder, true)
	var laid: int = 0
	for i in range(60):
		run.eggs.clear()
		run.roster[0].fatigue = 0
		run.raid_day = 9999
		laid += int(run.anyone(elder.id) != null and run.breed(run.roster[0], elder))
		run.next_day()
	_check("five eggs", laid == 5, str(laid))
	_check("then only its page is left", run.meadow.is_empty() and run.gone.any(func(one: Dictionary) -> bool: return one.id == elder.id))
	_check("its name too", run.name_of(elder.id) == elder.genome.name)
	return verdict()


func check_deeds_are_passed_on():
	var gained: float = 0.0
	for i in range(40):
		var totals: Array[int] = [0, 0]
		for way in range(2):
			var run: RefCounted = _run(2)
			run.rng.seed = i
			var elder: RefCounted = run.roster[2]
			for stat in Genes.STATS:
				elder.genome.potential[stat] = 50
			if way == 1:
				elder.life = {"raids_won": 6, "fights_won": 15}
			Leaving.retire(run, elder, true)
			run.breed(run.roster[0], elder)
			for stat in Genes.STATS:
				totals[way] += run.eggs[0].genome.potential[stat]
		gained += (totals[1] - totals[0]) / 40.0
	_check("three deeds, six in every stat", is_equal_approx(gained, 24.0), str(gained))
	return verdict()


func check_children_still_stir_a_retired_parent():
	var run: RefCounted = _run(2)
	var elder: RefCounted = run.roster[2]
	Leaving.retire(run, elder, true)
	elder.genome.potential.power = 50
	var child: RefCounted = run.roster[0]
	child.parents.assign([elder.id, run.roster[1].id])
	child.raised.power = 0.9
	run.evolve(child, "ravager")
	_check("pride reaches the meadow", elder.genome.potential.power > 50)
	return verdict()
