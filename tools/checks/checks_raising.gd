extends "res://addons/hatchery/testing/check_module.gd"
## Raising over days: a sensible plan reaches every final form in reasonable
## time, a peak is never a dead end, and children lift their parents.
const Run = preload("res://scripts/rules/run.gd")
const Genes = preload("res://scripts/rules/genes.gd")


## Trains what the wanted form still needs, resting when worn out. Returns
## the day it got there, or -1.
func _raise(run: RefCounted, kaiju: RefCounted, wanted: String, limit: int = 120) -> int:
	var path: Array[String] = []
	var step: String = wanted
	while step != "":
		path.push_front(step)
		step = Genes.form(step).after
	for i in range(limit):
		for id in path:
			run.evolve(kaiju, id)
		if kaiju.form() == wanted:
			return run.day
		var goal: String = path[kaiju.forms.size()]
		var missing: Array[String] = kaiju.missing(goal)
		run.set_job(kaiju, missing[0] if not missing.is_empty() else "rest")
		if kaiju.fatigue > 60:
			run.set_job(kaiju, "rest")
		run.next_day()
	return -1


func check_every_final_form_can_be_raised():
	var days: Array[String] = []
	for id: String in Genes.data().forms:
		if not Genes.forms_after(id).is_empty():
			continue
		for seed_value in range(3):
			var run: RefCounted = Run.new_game(seed_value + 40)
			var day: int = _raise(run, run.roster[0], id)
			_check("%s from seed %d" % [id, seed_value + 40], day > 8 and day < 60, "day %d" % day)
			days.append("%s %d" % [id, day])
	print("    days to a final form: " + ", ".join(days))
	return verdict()


func check_a_spread_out_peak_can_be_retrained():
	var run: RefCounted = Run.new_game(3)
	var kaiju: RefCounted = run.roster[0]
	for i in range(80):
		run.set_job(kaiju, Genes.STATS[i % 4] if kaiju.fatigue < 60 else "rest")
		run.next_day()
	_check("it peaked", kaiju.has_peaked(), str(kaiju.raised))
	_check("training stays within its form's room", kaiju.training() <= kaiju.capacity() + 0.001)
	_check("it can still become a Strider", _raise(run, kaiju, "strider") > 0, str(kaiju.raised))
	return verdict()


func check_family_life():
	var run: RefCounted = Run.new_game(6)
	var a: RefCounted = run.roster[0]
	var b: RefCounted = run.roster[1]
	_check("the young cannot breed", run.breeding_block(a, b) == "breed_young")
	for i in range(8):
		run.next_day()
	_check("they grow up", a.is_adult() and b.is_adult())
	_check("adults breed", run.breed(a, b) and run.eggs.size() == 1)
	for i in range(3):
		run.next_day()
	var child: RefCounted = run.roster[-1]
	_check("the egg hatches", run.eggs.is_empty() and child.parents == [a.id, b.id], str(child.parents))
	_check("a newborn starts from nothing", child.growth == 0.0 and child.training() == 0.0)
	_check("parent and child cannot breed", run.breeding_block(a, child) == "breed_parent")
	var before: int = a.genome.potential.power
	_check("the child evolves", _raise(run, child, "ravager") > 0)
	_check("which lifts its parent", a.genome.potential.power > before)
	_check("nobody is ever lost", run.find(a.id) == a and run.find(b.id) == b)
	return verdict()


func check_searching_and_feeding():
	var run: RefCounted = Run.new_game(9)
	var kaiju: RefCounted = run.roster[0]
	_check("nothing to feed yet", not run.feed(kaiju, "fire"))
	run.next_day()
	run.set_job(kaiju, "search")
	for i in range(20):
		run.next_day()
	var total: int = 0
	for element: String in run.essence:
		total += run.essence[element]
	_check("searching finds essence", total >= 8, str(run.essence))
	run.essence["fire"] = 4
	kaiju.fed = ""
	_check("three essence change it", run.feed(kaiju, "fire") and kaiju.element() == "fire" and run.essence.fire == 1)
	return verdict()


func check_wild_kaiju_only_come_by_invitation():
	var run: RefCounted = Run.new_game(4)
	for i in range(60):
		run.next_day()
	_check("nobody turns up unasked", run.roster.size() == 2 and run.visitor == null)
	_check("everyone left alone is idle", run.idle().size() == 2)
	run.set_job(run.roster[0], "search")
	var waited: int = 0
	while run.visitor == null and waited < 100:
		run.next_day()
		waited += 1
	_check("a searcher meets one", run.visitor != null, "%d days" % waited)
	_check("which waits outside the roster", run.roster.size() == 2 and run.visitor_days == 3, str(run.visitor_days))
	var data: Dictionary = run.snapshot()
	_check("and is saved", Run.problems(data).is_empty() and Run.from_snapshot(data).visitor.genome.name == run.visitor.genome.name)
	run.set_job(run.roster[0], "rest")
	for i in range(3):
		run.next_day()
	_check("ignored, it leaves", run.visitor == null and run.roster.size() == 2)
	var again: RefCounted = Run.from_snapshot(data)
	again.answer_visitor(true)
	_check("welcomed, it joins", again.roster.size() == 3 and again.current() == again.roster[2] and again.visitor == null)
	data.erase("visitor")
	data.erase("visitor_days")
	_check("a save from before visitors still loads", Run.problems(data).is_empty() and Run.from_snapshot(data).visitor == null)
	return verdict()


func check_sharing_a_training_ground():
	var run: RefCounted = Run.new_game(6)
	run._join(run.roster[0].from_snapshot(run.roster[0].snapshot()))
	var a: RefCounted = run.roster[0]
	var b: RefCounted = run.roster[1]
	_check("two fit on a ground", run.set_job(a, "guard") and run.set_job(b, "guard"))
	_check("a third does not", not run.set_job(run.roster[2], "guard") and run.roster[2].job == "rest" and run.ground_block(run.roster[2], "guard") == "ground_full")
	_check("everyone can rest", run.ground_block(run.roster[2], "rest") == "")
	_check("equals spar", run.company(a, "guard").kind == "spar" and run.company(b, "guard").kind == "spar")
	var alone: float = a.gain("guard")
	run.next_day()
	_check("sparring trains more", is_equal_approx(a.raised.guard, alone * 1.2), str(a.raised.guard))
	_check("and tires more", a.fatigue == 34 and b.fatigue == 34, str(a.fatigue))
	a.forms.append("bastion")
	_check("the evolved teach", run.company(a, "guard").kind == "teach" and run.company(b, "guard").kind == "learn")
	var before: float = b.raised.guard
	alone = b.gain("guard")
	run.next_day()
	_check("learning trains more still", is_equal_approx(b.raised.guard, before + alone * 1.4), str(b.raised.guard))
	_check("without tiring more", b.fatigue == 60, str(b.fatigue))
	b.fatigue = 90
	_check("the worn out are no company", run.company(a, "guard").kind == "" and run.company(b, "guard").kind == "")
	return verdict()
