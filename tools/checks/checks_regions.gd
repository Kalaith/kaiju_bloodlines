extends "res://addons/hatchery/testing/check_module.gd"
## The two regions of the wilds, who lives there, the eggs brought home, the line an
## exile leaves out there, and that nobody is told before it is shown.
const Run = preload("res://scripts/rules/run.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Wilds = preload("res://scripts/rules/wilds.gd")
const Populations = preload("res://scripts/rules/populations.gd")
const WildEggs = preload("res://scripts/rules/wild_eggs.gd")
const Variations = preload("res://scripts/rules/variations.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")
const Book = preload("res://scripts/rules/book.gd")
const Life = preload("res://scripts/rules/life.gd")
const Favourites = preload("res://scripts/rules/favourites.gd")
const Inheritance = preload("res://tools/checks/checks_inheritance.gd")
const JsonIO = preload("res://addons/hatchery/core/json_io.gd")


func _reload(run: RefCounted) -> RefCounted:
	var saved: Dictionary = JsonIO.whole_numbers(JSON.parse_string(JSON.stringify(run.snapshot(), "", true, true)))
	_check("a sound save", Run.problems(saved).is_empty(), str(Run.problems(saved)))
	return Run.from_snapshot(saved)


func _lab(count: int = 5, seed_value: int = 5) -> RefCounted:
	var run: RefCounted = Run.new_game(seed_value)
	while run.roster.size() < count:
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0))
	for one: RefCounted in run.roster:
		one.growth = 1.0
	run.raid_day = 99999
	return run


## An egg handed over as if one had just come home with it.
func _bring(run: RefCounted, egg: Dictionary, region: String) -> Dictionary:
	egg.merge({"region": region, "by": run.roster[0].id, "day": run.day})
	run.found_eggs.append(egg)
	return egg


func _hatch(run: RefCounted) -> RefCounted:
	while not run.eggs.is_empty():
		run.next_day()
	return run.roster[-1]


## A lab whose exile has laid its clutch, and its first egg hatched and grown.
func _lost_and_found(seed_value: int = 5) -> Array:
	var run: RefCounted = _lab(5, seed_value)
	var exile: RefCounted = run.roster[1]
	Leaving.exile(run, exile)
	run.day += 5
	_bring(run, WildEggs._of_the_branch(run), run.branch.region)
	_check("taken in", WildEggs.take(run, run.found_eggs[0]))
	return [run, exile, _hatch(run)]


func check_a_traveller_in_each_region():
	var run: RefCounted = _lab()
	var pair: Array = [run.roster[0], run.roster[1]]
	_check("nowhere is no place to go", not Wilds.send(run, pair[0], "moon"))
	_check("both set out", Wilds.send(run, pair[0], "coast") and Wilds.send(run, pair[1], "forest"))
	_check("the same risk either way", Wilds.risk(pair[0]) == run.wilds[0].risk and Wilds.risk(pair[1]) == run.wilds[1].risk)
	var loaded: RefCounted = _reload(run)
	_check("each where it went", loaded.wilds.map(func(trip: Dictionary) -> String: return trip.region) == ["coast", "forest"])
	for one: RefCounted in [run, loaded]:
		for i in range(5):
			one.next_day()
	_check("the same homecoming", loaded.wilds_report == run.wilds_report and loaded.found_eggs == run.found_eggs and loaded.rng.state == run.rng.state)
	return verdict()


func check_regions_have_their_own():
	var shares: Dictionary = {}
	for region: String in Populations.regions():
		shares[region] = {}
		for seed_value in range(60):
			for i in range(4):
				var one: RefCounted = Populations.founder(seed_value, region, i)
				_check("always the same", one.snapshot() == Populations.founder(seed_value, region, i).snapshot())
				_check("a sound body", Genome.problems(one.snapshot()).is_empty())
				for slot: String in Genes.SLOTS:
					_check("only what the wild has", one.slots[slot].all(func(part: String) -> bool: return part in Genes.rolled_parts(slot)) and Variations.of(one, slot).is_empty())
				shares[region][one.part("back")] = shares[region].get(one.part("back"), 0) + 1
	print("    backs of 240: %s" % shares)
	_check("each has its look", shares.coast.crystals + shares.coast.sail > 140 and shares.forest.shell + shares.forest.spikes > 140)
	_check("and they overlap", shares.coast.has("shell") and shares.forest.has("crystals"))
	var family: int = 0
	var others: int = 0
	for seed_value in range(60):
		family += Favourites.likeness(Kaiju.make(Populations.founder(seed_value, "coast", 0)), Kaiju.make(Populations.founder(seed_value, "coast", 1))).size()
		others += Favourites.likeness(Kaiju.make(Populations.founder(seed_value, "coast", 0)), Kaiju.make(Populations.founder(seed_value + 1, "coast", 1))).size()
	_check("one family in each game", family > others, "%d %d" % [family, others])
	_check("the store is as it was", _lab().store_baby(0).snapshot() == _lab().store_baby(0).snapshot())
	return verdict()


func check_an_egg_is_an_offer():
	var run: RefCounted = _lab(9)
	for i in range(2):
		_bring(run, Populations.egg(5, "coast", Populations._luck([i])), "coast")
	var waiting: Array = run.found_eggs.duplicate()
	var loaded: RefCounted = _reload(run)
	_check("a reload keeps the offer", loaded.found_eggs.size() == 2 and loaded.eggs.is_empty())
	_check("the first takes the last place", run.room() == 1 and WildEggs.take(run, waiting[0]) and run.eggs.size() == 1)
	_check("not twice", not WildEggs.take(run, waiting[0]) and run.eggs.size() == 1)
	_check("no room for the second", WildEggs.block(run) == "paddock_full" and not WildEggs.take(run, waiting[1]) and run.found_eggs.size() == 1)
	run.roster.pop_back()
	_check("with a place freed, there is", WildEggs.take(run, waiting[1]) and run.eggs.size() == 2)
	loaded.next_day()
	_check("tomorrow it is too late", loaded.found_eggs.is_empty() and loaded.eggs.is_empty())
	run.roster.pop_back()
	var child: RefCounted = _hatch(_reload(run))
	_check("nobody knows whose it is", child.parents.is_empty() and child.found == "coast" and child.genome.generation == 0)
	_check("ordinary potential", child.genome.potential.values().all(func(much: int) -> bool: return much >= 35 and much <= 60))
	var home: RefCounted = _hatch(run)
	home.growth = 1.0
	run.roster[0].fatigue = 0
	while run.room() == 0:
		run.roster.remove_at(1)
	_check("grown, it breeds", run.breed(run.roster[0], home), run.breeding_block(run.roster[0], home))
	return verdict()


func check_journeys_bring_eggs_now_and_then():
	var found: int = 0
	for seed_value in range(60):
		var ends: Array = []
		for risk: float in [0.0, 1.0]:
			var run: RefCounted = _lab(4, seed_value)
			Wilds.send(run, run.roster[0], "forest")
			run.wilds[0].risk = risk
			for i in range(5):
				run.next_day()
			if risk == 0.0:
				found += run.found_eggs.size()
			else:
				_check("the dead bring nothing", run.found_eggs.is_empty())
			ends.append(run)
	print("    eggs from 60 journeys: %d" % found)
	_check("some, not all", found >= 10 and found <= 32, str(found))
	return verdict()


func check_one_exile_leaves_one_clutch():
	var run: RefCounted = _lab(7)
	var first: RefCounted = run.roster[1]
	var second: RefCounted = run.roster[2]
	var luck: Dictionary = {"state": 0}
	Leaving.exile(run, first)
	luck.state = run.rng.state
	Leaving.exile(run, second)
	_check("a newer one takes over while none was found", run.branch.exile == second.id and run.branch.left == 3)
	_check("both still raid", run.exiles.size() == 2)
	_check("laid before it can return", run.exiles.all(func(one: Dictionary) -> bool: return one.back > run.branch.day))
	run.day += 5
	var eggs: Array = []
	for i in range(3):
		eggs.append(WildEggs._of_the_branch(run))
		run = _reload(run)
	_check("three eggs, no two alike", run.branch.left == 0 and eggs[0].genome != eggs[1].genome and eggs[1].genome != eggs[2].genome and eggs[0].genome != eggs[2].genome)
	_check("nobody living is copied", eggs.all(func(egg: Dictionary) -> bool: return egg.genome.seed != second.genome.seed_value))
	Leaving.exile(run, run.roster[-1])
	_check("a line that was found stays the one", run.branch.exile == second.id)
	# Beaten early, it leaves nothing; beaten late, its clutch is still there.
	for early: bool in [true, false]:
		var other: RefCounted = _lab(6)
		var gone: RefCounted = other.roster[1]
		Leaving.exile(other, gone)
		other.day += 1 if early else 9
		WildEggs.beaten(other, gone.id)
		_check("beaten early or late", other.branch.is_empty() == early)
	return verdict()


func check_the_exiles_line_can_be_found_out_there():
	var from_it: int = 0
	var plain: int = 0
	for seed_value in range(80):
		var run: RefCounted = _lab(5, seed_value)
		Leaving.exile(run, run.roster[1])
		run.exiles[0].back = 99999
		var region: String = run.branch.region
		for i in range(5):
			run.next_day()
		Wilds.send(run, run.roster[0], region if seed_value % 2 == 0 else ("coast" if region == "forest" else "forest"))
		run.wilds[0].risk = 0.0
		for i in range(5):
			run.next_day()
		for egg: Dictionary in run.found_eggs:
			if egg.kin[0] > 0:
				from_it += 1
				_check("only where it went", seed_value % 2 == 0)
			else:
				plain += 1
	print("    from 80 journeys: %d eggs of the exile's line, %d others" % [from_it, plain])
	_check("both are found", from_it >= 3 and plain >= 8, "%d %d" % [from_it, plain])
	return verdict()


func check_nobody_is_told_before_it_shows():
	var all: Array = _lost_and_found()
	var run: RefCounted = all[0]
	var child: RefCounted = all[2]
	child.growth = 0.9
	# The same body, laid by strangers, on the same morning.
	run = _reload(run)
	child = run.find(child.id)
	var twin: RefCounted = _reload(run)
	twin.find(child.id).kin.assign([-1, -2])
	var surfaces: RefCounted = Inheritance.new()
	for tier: Array in [[], ["scales"], ["scales", "meter"]]:
		run.machines.assign(tier)
		twin.machines.assign(tier)
		_check("cards, pairs and Pip say the same", surfaces._surfaces(run, child.id) == surfaces._surfaces(twin, child.id), str(tier))
	var books: Array = [Book.of(run), Book.of(twin)]
	_check("so does the book", books[0].houses() == books[1].houses() and books[0].blood(child.id) == books[1].blood(child.id) and books[0].relatives(child.id) == books[1].relatives(child.id))
	_check("and the city", Favourites.ancestors(run, child.id).is_empty())
	# Its true family is kept apart, without a word why.
	var clutch: Dictionary = WildEggs._of_the_branch(run)
	_bring(run, clutch, run.branch.region)
	WildEggs.take(run, clutch)
	var sister: RefCounted = _hatch(run)
	_check("two of one clutch refuse", run.kinship(child, sister) == "breed_unwilling")
	var plain: Array = [Kaiju.make(Genome.wild(run.rng)), Kaiju.make(Genome.wild(run.rng))]
	for one: RefCounted in plain:
		one.kin.assign([-1, -2])
	_check("so do strangers of one clutch, in the same words", run.kinship(plain[0], plain[1]) == "breed_unwilling")
	plain[1].kin.assign([-1, -3])
	_check("half of one clutch may", run.kinship(plain[0], plain[1]) == "")
	return verdict()


func check_a_line_is_proven_by_what_is_seen():
	var proven: int = 0
	for seed_value in range(12):
		var all: Array = _lost_and_found(seed_value)
		var run: RefCounted = all[0]
		var exile: RefCounted = all[1]
		var child: RefCounted = all[2]
		# It takes after the exile, and hides one more of its genes.
		var theirs: Dictionary = exile.heritage().slots
		child.genome.slots.horns = [theirs.horns[0], "crown"]
		child.genome.slots.back = [theirs.back[0], "sail"]
		child.genome.slots.tail = ["whip" if theirs.tail[0] != "whip" else "club", theirs.tail[0]]
		child.known.clear()
		var stranger: RefCounted = Kaiju.from_snapshot(child.snapshot())
		stranger.kin.assign([-1, -2])
		run._join(stranger)
		child.growth = 0.5
		run.letters.clear()
		run.next_day()
		_check("a likeness proves nothing", child.parents.is_empty() and run.letters.is_empty())
		child.growth = 1.0
		run.next_day()
		_check("nor when grown", child.parents.is_empty())
		for one: RefCounted in [child, stranger]:
			one.known.append("gene:tail")
		run.next_day()
		_check("then its child gave it away", child.parents == [exile.id, child.parents[1]] and child.kin.is_empty() and run.letters.size() == 1 and run.letters[0].kind == "returned", str(run.letters))
		_check("a lookalike stays a stranger", stranger.parents.is_empty())
		run.next_day()
		_check("told once", run.letters.size() == 1)
		proven += 1
		run = _reload(run)
		var book: RefCounted = Book.of(run)
		_check("the book has them together", child.id in book.pages[exile.id].children and book.parents(child.id) == [exile.id])
		var blood: Dictionary = book.blood(child.id)
		_check("half its blood, half its own", is_equal_approx(blood[child.id], 0.5) and is_equal_approx(blood.values().reduce(func(sum: float, much: float) -> float: return sum + much, 0.0), 1.0), str(blood))
		_check("all blood is still in a house", is_equal_approx(book.houses().reduce(func(sum: float, house: Dictionary) -> float: return sum + house.share, 0.0), 1.0))
	_check("each of them", proven == 12)
	return verdict()


func check_a_lost_house_returns():
	var all: Array = _lost_and_found()
	var run: RefCounted = all[0]
	var exile: RefCounted = all[1]
	var child: RefCounted = all[2]
	run.exiles.clear()
	var house: Callable = func() -> Dictionary: return Book.of(run).houses().filter(func(one: Dictionary) -> bool: return one.founder == exile.id)[0]
	_check("lost, as far as anyone knows", Book.is_extinct(house.call()))
	child.growth = 1.0
	child.genome.slots = exile.genome.slots.duplicate(true)
	run.machines.append("scanner")
	run.next_day()
	_check("a scanner shows it too", child.parents.size() == 2)
	_check("and the house lives", not Book.is_extinct(house.call()) and house.call().living == 1)
	# The market knew the exile.
	run.favourites.night_market = Favourites.nobody().merged({"past": [{"id": exile.id, "how": "exiled", "day": 1, "gift": "head", "lantern": false, "child": 0}]}, true)
	while not run.offers().any(func(one: Dictionary) -> bool: return one.id == "night_market"):
		run.day += 1
	run.choose_district(run.offers().find_custom(func(one: Dictionary) -> bool: return one.id == "night_market"))
	child.fatigue = 0
	run.join_party(child)
	run.letters.clear()
	run.next_day()
	_check("and so does the city", run.letters.size() == 1 and run.letters[0].kind == "family" and run.letters[0].other == exile.id, str(run.letters))
	_check("a sound life after", _reload(run).find(child.id).parents == child.parents)
	return verdict()


## The whole way by the game's own days, luck and breeding: nothing is set by hand but
## that travellers come home and nobody raids.
func check_the_whole_loop():
	var lost: int = 0
	var days: Array = []
	for seed_value in range(16):
		var run: RefCounted = _lab(5, seed_value)
		var exile: RefCounted = run.roster[1]
		Leaving.exile(run, exile)
		run.exiles[0].back = 99999
		var region: String = run.branch.region
		var heir: int = 0
		for i in range(150):
			run.raid_day = 99999
			var one: RefCounted = run.roster[i % run.roster.size()]
			if one.is_adult() and one.id != heir and run.wilds.size() < 2 and Wilds.send(run, one, region):
				run.wilds[-1].risk = 0.0
			for egg: Dictionary in run.found_eggs.duplicate():
				WildEggs.take(run, egg)
			for found: RefCounted in run.roster:
				if not found.kin.is_empty() and found.kin[0] > 0:
					heir = found.id
			var ours: RefCounted = run.find(heir)
			if ours != null:
				for mate: RefCounted in run.roster.duplicate():
					if run.breed(ours, mate):
						break
				# Room for the next, from those who are nothing to it.
				for other: RefCounted in run.roster.duplicate():
					if run.room() < 2 and other.id != heir and heir not in other.parents and run.roster.size() > 4:
						run.roster.erase(other)
			run.selected = run.roster[0].id
			run.next_day()
			ours = run.find(heir)
			if ours != null and not ours.parents.is_empty():
				days.append(run.day)
				_check("it is the exile's", ours.parents[0] == exile.id and Book.of(run).blood(heir).has(exile.id))
				_reload(run)
				break
		lost += int(days.is_empty())
	print("    lines proven by breeding alone: %d of 16, on days %s" % [days.size(), days])
	_check("a lost line can be recovered", days.size() >= 5, str(days.size()))
	return verdict()


## Whoever never sends anyone out plays the same game as if there were no clutch.
func check_a_lab_that_stays_home():
	for seed_value in range(6):
		var ends: Array = []
		for clutch: bool in [true, false]:
			var run: RefCounted = _lab(5, seed_value)
			Leaving.exile(run, run.roster[1])
			if not clutch:
				run.branch = {}
			var hatched: int = 0
			for i in range(40):
				for mate: RefCounted in run.roster.duplicate():
					if run.room() > 0 and run.breed(run.roster[0], mate):
						hatched += 1
						break
				run.next_day()
			_check("it still breeds", hatched >= 2, str(hatched))
			_check("and hears nothing of the wild", run.found_eggs.is_empty() and run.letters.all(func(one: Dictionary) -> bool: return one.kind != "returned"))
			var end: Dictionary = run.snapshot()
			end.erase("branch")
			ends.append(JSON.stringify(end, "", true, true))
		_check("the same days", ends[0] == ends[1], str(seed_value))
	return verdict()
