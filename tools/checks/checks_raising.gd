extends "res://addons/hatchery/testing/check_module.gd"
## Raising over days: a sensible plan reaches every final form in reasonable
## time, a peak is never a dead end, and children lift their parents.
const Run = preload("res://scripts/rules/run.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Machines = preload("res://scripts/rules/machines.gd")
const Battle = preload("res://scripts/rules/battle.gd")
const Rampage = preload("res://scripts/rules/rampage.gd")


## Trains what the wanted form still needs, resting when worn out, and waits
## for it to evolve by itself. Returns the day it got there, or -1.
func _raise(run: RefCounted, kaiju: RefCounted, wanted: String, limit: int = 400) -> int:
	var path: Array[String] = []
	var step: String = wanted
	while step != "":
		path.push_front(step)
		step = Genes.form(step).after
	for i in range(limit):
		if kaiju.form() == wanted:
			return run.day
		if kaiju.forms.size() >= path.size() or kaiju.forms != path.slice(0, kaiju.forms.size()):
			return -1
		var goal: String = path[kaiju.forms.size()]
		var missing: Array[String] = kaiju.missing(goal)
		run.set_job(kaiju, missing[0] if not missing.is_empty() else "rest")
		if kaiju.fatigue > 60:
			run.set_job(kaiju, "rest")
		run.next_day()
	return -1


func check_every_final_form_can_be_raised():
	var days: Array[String] = []
	var total: int = 0
	for id: String in Genes.data().forms:
		if not Genes.forms_after(id).is_empty():
			continue
		for i in range(6):
			# Its own seed every time: luck decides the days.
			var seed_value: int = 40 + days.size()
			var run: RefCounted = Run.new_game(seed_value)
			if Genes.form(id).has("element"):
				# Turned by hand; the essence checks cover how.
				run.roster[0].turned = Genes.form(id).element
				run.roster[0].blend = {Genes.form(id).element: 1.0}
			if Genes.form(id).has("organs"):
				var asked: Array = Genes.form(id).organs
				run.roster[0].genome.slots.organ = [asked[0], asked[-1]]
				run.roster[0].woken = asked.size() > 1
			var day: int = _raise(run, run.roster[0], id)
			_check("%s from seed %d" % [id, seed_value], day > 8, "day %d" % day)
			total += day
			days.append("%s %d" % [id, day])
	print("    days to a final form: %s; %.0f on average" % [", ".join(days), float(total) / days.size()])
	return verdict()


func check_evolving_is_up_to_chance():
	var run: RefCounted = Run.new_game(21)
	var first: RefCounted = run.roster[0]
	first.growth = 1.0
	first.raised.power = float(Genes.form("ravager").needs.power) - 0.05
	for i in range(999):
		run._join(first.from_snapshot(first.snapshot()))
	run.next_day()
	var evolved: Callable = func(kaiju: RefCounted) -> bool: return kaiju.form() == "ravager"
	_check("nobody evolves short of training", not run.roster.any(evolved))
	for kaiju: RefCounted in run.roster:
		if kaiju.is_adult():
			kaiju.raised.power += 0.06
	run.next_day()
	var count: int = run.roster.filter(evolved).size()
	_check("about one in twenty does each night", count > 25 and count < 80, "%d of 1000" % count)
	_check("and it is news", run.news.filter(func(one: Dictionary) -> bool: return one.text == "news_evolved").size() == count)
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
	_check("the young cannot breed", run.breeding_block(a, b) == "breed_young" and run.parent_block(a) == "breed_young")
	for i in range(8):
		run.next_day()
	_check("they grow up", a.is_adult() and b.is_adult())
	_check("either can be chosen first", run.parent_block(a) == "" and run.parent_block(b) == "")
	_check("adults breed", run.breed(a, b) and run.eggs.size() == 1)
	b.fatigue = 100
	_check("nobody breeds with only a tired partner", run.parent_block(a) == "breed_nobody" and run.parent_block(b) == "breed_worn")
	b.fatigue = 0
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


func check_siblings_and_fresh_blood():
	var run: RefCounted = Run.new_game(8)
	run._join(run.roster[0].from_snapshot(run.roster[0].snapshot()))
	var made: Array[RefCounted] = []
	for parents: Array in [[1, 2], [2, 1], [1, 3], []]:
		var one: RefCounted = run.roster[0].from_snapshot(run.roster[0].snapshot())
		one.parents.assign(parents)
		run._join(one)
		made.append(one)
	for kaiju: RefCounted in run.roster:
		kaiju.growth = 1.0
	_check("siblings cannot breed", run.breeding_block(made[0], made[1]) == "breed_siblings" and not run.breed(made[0], made[1]))
	_check("half-siblings can", run.breeding_block(made[0], made[2]) == "")
	_check("the wild are nobody's siblings", run.breeding_block(run.roster[0], run.roster[1]) == "" and run.breeding_block(made[3], run.roster[0]) == "")
	_check("this paddock is not stuck", not run.is_all_kin())
	# Only one parent and its children left: nobody can breed.
	for seed_value in range(20):
		var stuck: RefCounted = Run.new_game(seed_value + 50)
		stuck.roster.remove_at(1)
		for i in range(2):
			var child: RefCounted = stuck.roster[0].from_snapshot(stuck.roster[0].snapshot())
			child.parents.assign([1, 2])
			stuck._join(child)
		stuck.roster[0].growth = 1.0
		_check("a parent and siblings are stuck", stuck.is_all_kin())
		stuck.join_party(stuck.roster[0])
		stuck.next_day()
		_check("demolition brings no stranger", stuck.roster.size() == 3)
		stuck.funds += Run.Balance.integer("store.price")
		_check("the store offers unrelated blood", stuck.buy_baby(0))
		_check("which ends it", not stuck.is_all_kin())
	return verdict()


func check_rampages():
	var run: RefCounted = Run.new_game(9)
	var a: RefCounted = run.roster[0]
	var b: RefCounted = run.roster[1]
	_check("the very young stay home", not run.join_party(a) and run.rampage_block(a) == "rampage_young")
	run.set_job(a, "power")
	run.set_job(b, "power")
	run.next_day()
	for one: RefCounted in [a, b]:
		one.fatigue = 0
	var stats: Array = run.offers().map(func(offer: Dictionary) -> String: return Rampage.district(offer.id).stat)
	_check("three districts, each for another stat", stats.size() == 3 and stats[0] != stats[1] and stats[1] != stats[2] and stats[0] != stats[2], str(stats))
	_check("the same after loading", Run.from_snapshot(run.snapshot()).offers() == run.offers())
	_check("it joins", run.join_party(a) and run.party == ([a.id] as Array[int]))
	_check("and is no company meanwhile", run.company(b, "power").kind == "")
	run.choose_district(1)
	var where: Dictionary = run.offers()[1]
	var before: Dictionary = a.raised.duplicate()
	run.next_day()
	_check("it brings that district's essence", run.essence.keys() == [where.element] and run.essence[where.element] == run.report.amount and run.report.amount > 0, str(run.essence))
	_check("it grew in the district's stat", a.raised[Rampage.district(where.id).stat] > before[Rampage.district(where.id).stat])
	_check("the city pays for it", run.funds == int(Rampage.district(where.id).pay) and run.report.paid == run.funds, str(run.funds))
	_check("and tired", a.fatigue == int(Rampage.district(where.id).fatigue), str(a.fatigue))
	_check("it is back at its place", run.party.is_empty() and a.job == "power" and run.company(b, "power").kind == "spar")
	a.fatigue = 60
	# A back that changes nothing about resting.
	a.genome.slots.back[0] = "spikes"
	_check("the tired stay home", run.rampage_block(a) == "rampage_tired")
	a.fatigue = 0
	run.join_party(a)
	a.fatigue = 90
	run.next_day()
	_check("worn out since, it stays home after all", run.report.is_empty() and a.fatigue == 25, str(a.fatigue))
	var plain: int = Rampage.pay(a, "towers")
	a.genome.potential.power = 100
	a.blood = 50.0
	_check("strength is not paid for", Rampage.pay(a, "towers") == plain)
	a.forms.assign(["ravager", "asura"])
	_check("forms are", Rampage.pay(a, "towers") > plain and Rampage.pay(a, "towers") < plain * 2)
	return verdict()


func check_watching_a_job():
	var run: RefCounted = Run.new_game(9)
	for one: RefCounted in run.roster:
		one.growth = 0.6
		run.join_party(one)
	var before: Array = run.party.map(func(id: int) -> Dictionary: return run.find(id).snapshot())
	run.next_day()
	_check("the crew is kept as it went to work", run.report.crew.map(func(one: RefCounted) -> Dictionary: return one.snapshot()) == before)
	_check("and is not the kaiju themselves", run.report.crew[0] != run.roster[0] and run.report.crew[0].fatigue == 0 and run.roster[0].fatigue > 0)
	var targets: Dictionary = load("res://scripts/presentation/kaiju/demolition/demolition_stage.gd").TARGETS
	_check("every district has its own target", targets.keys() == Rampage.data().districts.keys(), str(targets.keys()))
	for id: String in targets:
		var target: Node3D = targets[id].new()
		target.build()
		var moved: Array = target.pieces.filter(func(piece: Dictionary) -> bool: return not piece.moves.is_empty())
		for blow in range(3):
			_check("%s, blow %d brings something down" % [id, blow], moved.any(func(piece: Dictionary) -> bool: return piece.moves.any(func(move: Dictionary) -> bool: return move.blow == blow)))
			target.hit(blow)
			for i in range(60):
				target._process(0.05)
		_check(id + " lies still on the ground", target.pieces.all(func(piece: Dictionary) -> bool: return piece.at.is_finite() and piece.at.y > -0.2 and (piece.moves.is_empty() or piece.get("still", -1) == piece.moves.size() - 1)))
		target.free()
	return verdict()


func check_demolition_notes() -> String:
	var seen: Dictionary = {}
	for day in range(1, 101):
		var run: RefCounted = Run.new_game(12)
		run.day = day
		run.raid_day = day + 5
		var offers: Array[Dictionary] = run.offers()
		for slot in range(offers.size()):
			var id: String = offers[slot].id
			var district: Dictionary = Rampage.district(id)
			var note: String = district.thanks[day % 2]
			if seen.has(note):
				continue
			var worker: RefCounted = run.roster[0]
			worker.growth = 1.0
			run.join_party(worker)
			run.choose_district(slot)
			var pay: int = Rampage.pay(worker, id)
			var funds: int = run.funds
			run.next_day()
			_check("job and note match " + id, run.report.get("district") == id and run.report.get("thanks") == note)
			_check("reported and deposited pay match " + id, run.report.get("paid") == pay and run.funds == funds + pay)
			seen[note] = id
			break
		if seen.size() == 16:
			break
	_check("two different notes per district", seen.size() == 16 and Rampage.data().districts.size() == 8)
	return verdict()


func check_machines_make_training_lighter():
	var spells: Array[int] = []
	for eased: bool in [false, true]:
		var run: RefCounted = Run.new_game(9)
		run.funds = int(Machines.one("press").price) - 1
		_check("nothing is bought on credit", not Machines.buy(run, "press"))
		if eased:
			run.funds += 1
			_check("it is bought once", Machines.buy(run, "press") and run.funds == 0 and Machines.block(run, "press") == "machine_owned")
		run.set_job(run.roster[0], "power")
		run.set_job(run.roster[1], "guard")
		var spell: int = 0
		while not run.too_tired(run.roster[0], "power"):
			run.next_day()
			spell += 1
		spells.append(spell)
		_check("other grounds are as they were", run.cost_of(run.roster[1], "guard") == 26)
		_check("it is saved", Run.from_snapshot(run.snapshot()).machines == run.machines)
	_check("three days of training in a row become seven", spells == [3, 7], str(spells))
	return verdict()


func check_second_machines_each_do_something_else():
	var run: RefCounted = Run.new_game(6)
	for i in range(2):
		run._join(run.roster[0].from_snapshot(run.roster[0].snapshot()))
	var a: RefCounted = run.roster[0]
	var b: RefCounted = run.roster[1]
	run.funds = 10000
	for id: String in ["press", "cannon", "lasers", "tank"]:
		_check("not before the first", not Machines.buy(run, id + "2"))
		_check("then it is for sale", Machines.buy(run, id) and id + "2" in Machines.offered(run))
	for stat: String in ["power", "guard"]:
		for i in range(2):
			run.set_job(run.roster[i], stat)
		_check("a third does not fit yet", not run.set_job(run.roster[2], stat))
	_check("bought", Machines.buy(run, "press2") and Machines.buy(run, "cannon2") and Machines.buy(run, "lasers2") and Machines.buy(run, "tank2"))
	_check("a third still does not fit on Guard", not run.set_job(run.roster[2], "guard"))
	_check("sparring there is free", run.company(a, "guard").kind == "spar" and run.company(a, "guard").tires == 0)
	for i in range(3):
		_check("three fit on Power", run.set_job(run.roster[i], "power"))
	_check("not four", not run.set_job(run.roster[3], "power"))
	_check("sparring there is not free", run.company(a, "power").tires == 8)
	run.set_job(a, "reflex")
	run.set_job(b, "reflex")
	a.forms.append("bastion")
	_check("learning is worth twice as much", is_equal_approx(run.company(b, "reflex").worth, 1.8))
	run.set_job(a, "endurance")
	a.wound = 60.0
	b.wound = 60.0
	run.next_day()
	_check("wounds heal in the bath", is_equal_approx(a.wound, 35.0) and is_equal_approx(b.wound, 50.0), "%s %s" % [a.wound, b.wound])
	return verdict()


func check_works_have_no_last_level():
	var run: RefCounted = Run.new_game(6)
	_check("not for nothing", not Machines.improve(run, "bed") and run.works.is_empty())
	var kaiju: RefCounted = run.roster[0]
	var before: Array = [run.places(), run.rest_worth(kaiju)]
	run.funds = 1 << 40
	for id: String in Machines.works():
		var worth: float = 0.0
		var price: int = 0
		for i in range(30):
			_check("%s is dearer each time" % id, Machines.work_price(run, id) > price)
			price = Machines.work_price(run, id)
			_check("%s improves" % id, Machines.improve(run, id) and Machines.value(run, id) > worth)
			worth = Machines.value(run, id)
		_check("%s stays sane" % id, not Machines.work(id).has("most") or worth < float(Machines.work(id).most))
	_check("more room", run.places() == before[0] + 30)
	_check("better rest", run.rest_worth(kaiju) > before[1] + 30)
	var again: RefCounted = Run.from_snapshot(JSON.parse_string(JSON.stringify(run.snapshot())))
	_check("saved", again.works == run.works and Run.problems(again.snapshot()).is_empty())
	var won: Array[int] = [0, 0]
	for i in range(60):
		var twin: RefCounted = kaiju.from_snapshot(kaiju.snapshot())
		won[0] += int(Battle.between([kaiju], [twin], i).won)
		won[1] += int(Battle.between([kaiju], [twin], i, run.Raid.held_up(run)).won)
	_check("raiders are weaker", won[1] > won[0] + 10, str(won))
	return verdict()


func check_a_warm_nest_hatches_sooner():
	var days: Array[int] = [0, 0]
	for warm in range(2):
		for i in range(40):
			var run: RefCounted = Run.new_game(i)
			if warm == 1:
				run.works["nest"] = 5
			run.eggs.append({"genome": run.roster[0].genome.snapshot(), "parents": [1, 2], "days": 3})
			while not run.eggs.is_empty():
				run.next_day()
				days[warm] += 1
	_check("always three days in a cold one", days[0] == 120)
	_check("less in a warm one", days[1] < 105 and days[1] >= 80, str(days))
	return verdict()


## A player who sends each kaiju training, then out, then to bed.
func check_the_lab_fills_up_in_time():
	var first: Array[int] = []
	var last: Array[int] = []
	for seed_value in range(12):
		var run: RefCounted = Run.new_game(seed_value + 700)
		var outings: int = 0
		while run.machines.size() < 4 and run.day < 90:
			for i in range(run.roster.size()):
				var kaiju: RefCounted = run.roster[i]
				var step: int = (run.day + i) % 3
				run.set_job(kaiju, "rest" if step == 2 or run.too_tired(kaiju, Genes.STATS[i % 4]) else Genes.STATS[i % 4])
				if step == 1 and run.join_party(kaiju):
					outings += 1
			run.next_day()
			for id: String in Genes.STATS.map(func(stat: String) -> String: return Machines.all(stat)[0]):
				if Machines.buy(run, id) and run.machines.size() == 1:
					first.append(outings)
		last.append(run.day)
	first.sort()
	last.sort()
	print("    first machine after %s outings, all four on days %s" % [first, last])
	_check("the first after three to six outings", first[1] >= 3 and first[-2] <= 6)
	_check("all four by day 18 to 28 or so", last[6] >= 18 and last[6] <= 28)
	return verdict()


## A rampage never costs training, even once there is no room left.
func check_rampages_only_fill_free_room():
	var run: RefCounted = Run.new_game(12)
	var kaiju: RefCounted = run.roster[0]
	kaiju.growth = 1.0
	# A final form, so that evolving never makes new room.
	kaiju.forms.assign(["bastion", "fortress"])
	kaiju.raised.guard = 0.7
	var lowered: bool = false
	for i in range(40):
		var before: Dictionary = kaiju.raised.duplicate()
		kaiju.fatigue = 0
		# Without insight it never breaks through, which would cost training.
		kaiju.insight = 0.0
		run.join_party(kaiju)
		run.next_day()
		lowered = lowered or Genes.STATS.any(func(stat: String) -> bool: return kaiju.raised[stat] < before[stat])
	_check("nothing is ever lost", not lowered)
	_check("it fills up and no further", kaiju.has_peaked() and kaiju.training() <= kaiju.capacity() + 0.001, str(kaiju.raised))
	return verdict()


## Each way is better at something: grounds reach a form sooner, rampages
## give more growth altogether. Both rest whenever they are too tired.
func check_grounds_aim_and_rampages_grow():
	var form_days: Array[float] = [0.0, 0.0]
	var totals: Array[float] = [0.0, 0.0]
	var games: int = 24
	for seed_value in range(games):
		for way in range(2):
			var run: RefCounted = Run.new_game(seed_value + 200)
			var kaiju: RefCounted = run.roster[0]
			var goal: String = Genes.forms_after("")[seed_value % 4]
			var stat: String = Genes.form(goal).needs.keys()[0]
			kaiju.growth = 1.0
			var reached: int = 30
			for i in range(30):
				run.set_job(kaiju, "rest")
				if way == 0 and kaiju.fatigue <= 60:
					run.set_job(kaiju, stat)
				elif way == 1 and run.join_party(kaiju):
					for k in range(3):
						if Rampage.district(run.offers()[k].id).stat == stat:
							run.choose_district(k)
				run.next_day()
				if reached == 30 and kaiju.missing(goal).is_empty():
					reached = i + 1
				if i == 7:
					totals[way] += kaiju.training() / games
			form_days[way] += float(reached) / games
	print("    days to a first form: grounds %.1f, rampages %.1f; growth in 8 days: %.2f, %.2f" % [form_days[0], form_days[1], totals[0], totals[1]])
	_check("grounds reach a form sooner", form_days[0] < form_days[1] - 1.0)
	_check("rampages grow more", totals[1] > totals[0])
	return verdict()


func check_baby_store():
	var run: RefCounted = Run.new_game(4)
	var price: int = Run.Balance.integer("store.price")
	var first: Dictionary = run.store_baby(0).genome.snapshot()
	var before: int = run.rng.state
	var second: Dictionary = run.store_baby(1).genome.snapshot()
	_check("browsing is stable", first == run.store_baby(0).genome.snapshot() and run.rng.state == before)
	_check("no credit", not run.buy_baby(0) and run.funds == 0)
	run.funds = 2 * price
	_check("invalid offers", not run.buy_baby(-1) and not run.buy_baby(Run.Balance.integer("store.count")))
	_check("the chosen baby joins", run.buy_baby(0) and run.current().genome.snapshot() == first and run.current().growth == 0.0)
	_check("a new founder", run.current().parents.is_empty() and run.current().id == 3 and run.day == 1)
	_check("charge once", not run.buy_baby(0) and run.funds == price)
	var data: Dictionary = JSON.parse_string(JSON.stringify(run.snapshot()))
	_check("valid store save", Run.problems(data).is_empty())
	var again: RefCounted = Run.from_snapshot(data)
	_check("same stock after loading", again.store_baby(0) == null and again.store_baby(1).genome.snapshot() == second)
	again.next_day()
	_check("new stock tomorrow", again.store_baby(0).genome.snapshot() != first)
	for bad: Variant in [null, [-1], [0, 0], [1.5], ["x"], [999]]:
		data.sold = bad
		_check("bad stock rejected", not Run.problems(data).is_empty())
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
