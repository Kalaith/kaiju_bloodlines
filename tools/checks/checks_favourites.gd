extends "res://addons/hatchery/testing/check_module.gd"
## The Night Market's favourite: who is chosen, the festival, and the family it
## remembers. Every night here is the game's own.
const Run = preload("res://scripts/rules/run.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Favourites = preload("res://scripts/rules/favourites.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")
const Life = preload("res://scripts/rules/life.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Wilds = preload("res://scripts/rules/wilds.gd")
const JsonIO = preload("res://addons/hatchery/core/json_io.gd")
const MARKET: String = "night_market"


func _lab(count: int = 5, seed_value: int = 5) -> RefCounted:
	var run: RefCounted = Run.new_game(seed_value)
	while run.roster.size() < count:
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0))
	for one: RefCounted in run.roster:
		one.growth = 1.0
	run.raid_day = 99999
	return run


## The next day the market has work, with this crew.
func _visit(run: RefCounted, crew: Array, goes: bool = true) -> void:
	while not run.offers().any(func(one: Dictionary) -> bool: return one.id == MARKET):
		run.day += 1
	run.choose_district(run.offers().find_custom(func(one: Dictionary) -> bool: return one.id == MARKET))
	for one: RefCounted in crew:
		one.fatigue = 0
		_check("it can go", run.join_party(one))
	if goes:
		run.next_day()


## As the save file brings it back.
func _reload(run: RefCounted) -> RefCounted:
	return Run.from_snapshot(JsonIO.whole_numbers(JSON.parse_string(JSON.stringify(run.snapshot(), "", true, true))))


func _differs(a: Variant, b: Variant, at: String = "") -> Array:
	if a is Dictionary and b is Dictionary and a.size() == b.size() and a.has_all(b.keys()):
		var found: Array = []
		for key: Variant in a:
			found.append_array(_differs(a[key], b[key], "%s.%s" % [at, key]))
		return found
	if a is Array and b is Array and a.size() == b.size():
		var found: Array = []
		for i in range(a.size()):
			found.append_array(_differs(a[i], b[i], "%s.%d" % [at, i]))
		return found
	if a is float and b is float and absf(a - b) < 0.000001:
		return []
	return [] if typeof(a) == typeof(b) and a == b else ["%s: %s / %s" % [at, var_to_str(a), var_to_str(b)]]


func _kinds(run: RefCounted) -> Array:
	return run.letters.map(func(one: Dictionary) -> String: return one.kind)


func _hero(run: RefCounted) -> int:
	return Favourites.of(run, MARKET).id


## A lab whose first kaiju is the favourite, its letter read.
func _adopted(count: int = 5) -> RefCounted:
	var run: RefCounted = _lab(count)
	for i in range(3):
		_visit(run, [run.roster[0]])
	run.letters.clear()
	return run


func _invited() -> RefCounted:
	var run: RefCounted = _adopted()
	for i in range(3):
		run.next_day()
	return run


func check_a_regular_is_chosen():
	var run: RefCounted = _lab()
	var weak: RefCounted = run.roster[0]
	var strong: RefCounted = run.roster[1]
	strong.blood = 50.0
	strong.life["rampage:foundry"] = 30
	_visit(run, [weak])
	_visit(run, [weak, strong])
	_check("two visits are a near miss", _hero(run) == 0 and run.letters.is_empty() and run.favourites.is_empty())
	# Asked to go, then sent elsewhere.
	_visit(run, [weak], false)
	run.set_job(weak, "rest")
	run.next_day()
	_check("a cancelled day is no visit", _hero(run) == 0 and Life.of(weak, "rampage:night_market") == 2)
	_check("another district is no visit", run.offers().size() == 3)
	_visit(run, [weak, strong])
	_check("the weak regular, not the strong newcomer", _hero(run) == weak.id and _kinds(run) == ["adopted"], str(run.favourites))
	var gift: String = Favourites.of(run, MARKET).gift
	_check("a gift for a part it has", weak.parts()[gift] != "none")
	for i in range(4):
		_visit(run, [strong])
	_check("it stays the favourite", _hero(run) == weak.id and Favourites.of(run, MARKET).gift == gift and _kinds(run).count("adopted") == 1)
	_check("renamed, it is still the one", run.rename_kaiju(weak, "Noodles") and run.name_of(_hero(run)) == "Noodles")
	var tied: RefCounted = _lab()
	for i in range(3):
		_visit(tied, [tied.roster[3], tied.roster[2]])
	_check("level, the one longest here", _hero(tied) == tied.roster[2].id)
	return verdict()


func check_it_changes_nothing_else():
	# The same days with and without a market that notices.
	var ends: Array = []
	for notices: bool in [true, false]:
		var run: RefCounted = _lab()
		Favourites.data().districts.night_market.visits = 3 if notices else 9999
		for i in range(4):
			_visit(run, [run.roster[0]])
		for i in range(8):
			run.next_day()
		var all: Dictionary = run.snapshot()
		_check("noticed", all.favourites.is_empty() != notices)
		for key: String in ["favourites", "letters"]:
			all.erase(key)
		ends.append(all)
	Favourites.data().districts.night_market.visits = 3
	_check("money, luck, confidence and bodies are the same", ends[0] == ends[1])
	return verdict()


func check_letters_survive_a_reload():
	var run: RefCounted = _lab()
	for i in range(3):
		_visit(run, [run.roster[0]])
	var loaded: RefCounted = _reload(run)
	_check("unread, it waits", Run.problems(JSON.parse_string(JSON.stringify(run.snapshot()))).is_empty() and loaded.letters == run.letters and loaded.favourites == run.favourites)
	loaded.letters.clear()
	loaded.next_day()
	_check("read, it never comes back", "adopted" not in _kinds(loaded))
	for bad: Array in [["favourites", {"nowhere": {}}], ["favourites", {"night_market": {"id": 1}}], ["letters", [{"kind": "odd"}]], ["letters", null], ["guest", 999]]:
		var data: Dictionary = run.snapshot()
		data[bad[0]] = bad[1]
		_check("refused: %s" % str(bad), not Run.problems(data).is_empty())
	return verdict()


func check_a_festival_is_one_day():
	var run: RefCounted = _invited()
	var hero: RefCounted = run.roster[0]
	_check("asked", _kinds(run) == ["invite"], str(run.letters))
	run.set_job(hero, "power")
	hero.fatigue = 20
	var trained: float = hero.raised.power
	_check("it goes", Favourites.accept(run, run.letters[0]) and run.guest == hero.id)
	_check("out of the yard for today", run.is_out(hero.id) and hero not in run.idle())
	var loaded: RefCounted = _reload(run)
	_check("a reload keeps the plan", loaded.guest == hero.id and Run.problems(run.snapshot()).is_empty())
	run.next_day()
	loaded.next_day()
	_check("and what comes of it", _differs(loaded.snapshot(), run.snapshot()).is_empty(), str(_differs(loaded.snapshot(), run.snapshot())))
	_check("a whole day, and only that", hero.raised.power == trained and hero.fatigue == 20 and hero.job == "power" and run.guest == 0)
	_check("a lantern", Favourites.of(run, MARKET).lantern and _kinds(run) == ["festival"] and Life.of(hero, "festival") == 1)
	run.letters.clear()
	_check("the celebration lasts the day", Favourites.banners(run, MARKET)[0].party)
	for i in range(30):
		run.next_day()
	_check("once", run.letters.is_empty() and Life.of(hero, "festival") == 1 and not Favourites.banners(run, MARKET)[0].party)
	return verdict()


func check_saying_no_is_free():
	var ends: Array = []
	for asked: bool in [true, false]:
		var run: RefCounted = _adopted()
		if not asked:
			run.favourites.night_market.invite = 0
		for i in range(5):
			run.next_day()
		_check("an old invitation is gone", run.letters.is_empty())
		var all: Dictionary = run.snapshot()
		all.erase("favourites")
		ends.append(all)
	_check("turned down, nothing is lost", ends[0] == ends[1])
	var again: RefCounted = _invited()
	var old: Dictionary = again.letters[0]
	for i in range(10):
		again.next_day()
	_check("they ask again", _kinds(again) == ["invite"])
	_check("yesterday's invitation is no use", not Favourites.accept(again, old))
	return verdict()


func check_nobody_is_in_two_places():
	for other: String in ["job", "crew", "wilds", "retire"]:
		var run: RefCounted = _invited()
		var hero: RefCounted = run.roster[0]
		run.join_party(hero)
		Favourites.accept(run, run.letters[0])
		_check("it left the crew", hero.id not in run.party)
		match other:
			"job": run.set_job(hero, "guard")
			"crew": run.join_party(hero)
			"wilds": Wilds.send(run, hero)
			"retire": Leaving.exile(run, hero)
		_check("then it is not the guest", run.guest == 0, other)
		_check("a sound save", Run.problems(run.snapshot()).is_empty(), other)
		run.next_day()
		_check("no lantern for staying away", not Favourites.of(run, MARKET).lantern and "festival" not in _kinds(run), other)
	var guarded: RefCounted = _invited()
	var guard: RefCounted = guarded.roster[0]
	guarded.set_job(guard, "watch")
	guarded.raid_day = guarded.day
	_check("a guard", Raid.guards(guarded) == [guard])
	Favourites.accept(guarded, guarded.letters[0])
	_check("away, the night is unguarded and the game says so", Raid.guards(guarded).is_empty() and preload("res://scripts/presentation/ui/guard_warning.gd").is_needed(guarded))
	return verdict()


## A child of the first two, hatched the usual way.
func _hatch(run: RefCounted, a: RefCounted, b: RefCounted) -> RefCounted:
	a.fatigue = 0
	b.fatigue = 0
	a.growth = 1.0
	b.growth = 1.0
	_check("they breed", run.breed(a, b), run.breeding_block(a, b))
	while not run.eggs.is_empty():
		run.next_day()
	return run.roster[-1]


func check_it_remembers_the_family():
	for how: String in ["retired", "meadow", "fallen", "exiled", "away"]:
		var run: RefCounted = _adopted(6)
		var hero: RefCounted = run.roster[0]
		run.favourites.night_market.invite = 0
		var child: RefCounted = _hatch(run, hero, run.roster[1])
		_check("a first child is greeted", _kinds(run) == ["child"] and run.letters[0].id == child.id and run.letters[0].other == hero.id, str(run.letters))
		_hatch(run, hero, run.roster[2])
		_check("only the first", _kinds(run) == ["child"])
		run.letters.clear()
		match how:
			"retired", "meadow":
				Leaving.take_out(run, hero)
				if how == "meadow":
					run.Meadow.enter(run, hero)
				else:
					run.gone.append(Life.page(hero, "retired", run.day))
			"fallen": Leaving.fall(run, hero)
			"exiled": Leaving.exile(run, hero)
			"away":
				Wilds.send(run, hero)
				run.wilds[0].risk = 0.0
		run.next_day()
		if how == "away":
			_check("a journey is no farewell", _hero(run) == hero.id and run.letters.is_empty())
			continue
		_check("a farewell", _hero(run) == 0 and _kinds(run) == ["farewell"], how)
		_check("a banner in memory, not of an exile", Favourites.banners(run, MARKET).map(func(one: Dictionary) -> bool: return one.memorial) == ([] if how == "exiled" else [true]), how)
		run.letters.clear()
		# A grandchild comes to work and carries the family's looks.
		child.growth = 1.0
		child.genome.slots = hero.genome.slots.duplicate(true)
		var late: RefCounted = _hatch(run, child, run.roster[2] if run.roster[2] != child else run.roster[1])
		late.growth = 1.0
		late.genome.slots = hero.genome.slots.duplicate(true)
		run.rename_kaiju(late, "Somebody Else")
		run.letters.clear()
		_visit(run, [late])
		_check("a renamed grandchild is known", _kinds(run) == ["family"] and run.letters[0].id == late.id and run.letters[0].other == hero.id, "%s %s" % [how, run.letters])
		_visit(run, [late])
		_check("once", _kinds(run) == ["family"])
		_visit(run, [late])
		_check("a new favourite beside the old banner", _hero(run) == late.id and Favourites.banners(run, MARKET).size() == (1 if how == "exiled" else 2), how)
		var loaded: RefCounted = _reload(run)
		_check("the save remembers", loaded.favourites == run.favourites and Run.problems(run.snapshot()).is_empty(), "%s\n%s\n%s" % [loaded.favourites, run.favourites, Run.problems(run.snapshot())])
	return verdict()


func check_a_likeness_alone_says_nothing():
	var run: RefCounted = _adopted()
	var hero: RefCounted = run.roster[0]
	var stranger: RefCounted = run.roster[3]
	stranger.genome.slots = hero.genome.slots.duplicate(true)
	_visit(run, [stranger])
	_check("a lookalike is a stranger", run.letters.is_empty() or "family" not in _kinds(run))
	# Family that takes after the other side.
	var child: RefCounted = _hatch(run, hero, run.roster[1])
	Favourites.of(run, MARKET).known.clear()
	child.growth = 1.0
	for slot: String in child.genome.slots:
		if slot in Run.Genes.SLOTS:
			var others: Array = Run.Genes.rolled_parts(slot).filter(func(part: String) -> bool: return part != hero.parts()[slot])
			child.genome.slots[slot] = [others[0], hero.parts()[slot]]
	run.letters.clear()
	_visit(run, [child])
	_check("nor is a line nobody can see", "family" not in _kinds(run), str(run.letters))
	# Two labs alike in public, one with a hidden likeness.
	var twin: RefCounted = _reload(run)
	for slot: String in Run.Genes.SLOTS:
		run.find(child.id).genome.slots[slot][1] = run.find(child.id).genome.slots[slot][0]
	for one: RefCounted in [run, twin]:
		one.letters.clear()
		_visit(one, [one.find(child.id)])
	_check("hidden genes give no clue", run.letters == twin.letters and run.favourites == twin.favourites)
	return verdict()
