extends "res://addons/hatchery/testing/check_module.gd"
## The bloodline book: ancestry, houses and their end, where mutations began,
## titles, and finding one's way in it.
const SaveGame = preload("res://scripts/core/save_game.gd")
const AtomicFile = preload("res://addons/hatchery/storage/atomic_file.gd")
const Expect = preload("res://addons/hatchery/testing/expect.gd")
const Variations = preload("res://scripts/rules/variations.gd")
const Lab = preload("res://scripts/rules/lab.gd")
const Run = preload("res://scripts/rules/run.gd")
const Book = preload("res://scripts/rules/book.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")


func _child(run: RefCounted, a: RefCounted, b: RefCounted) -> RefCounted:
	var it: RefCounted = Kaiju.make(Genome.breed(a.heritage(), b.heritage(), 1.0, 1.0, run.rng), 1.0)
	it.parents.assign([a.id, b.id])
	run._join(it)
	return it


func _wild(run: RefCounted) -> RefCounted:
	run._join(Kaiju.make(Genome.wild(run.rng), 1.0))
	return run.roster[-1]


func check_houses_live_on_in_their_blood():
	var run: RefCounted = Run.new_game(5)
	var a: RefCounted = run.roster[0]
	var b: RefCounted = run.roster[1]
	var c: RefCounted = _wild(run)
	var child: RefCounted = _child(run, a, b)
	var grandchild: RefCounted = _child(run, child, c)
	var book: RefCounted = Book.of(run)
	_check("blood halves", is_equal_approx(book.blood(grandchild.id)[a.id], 0.25) and is_equal_approx(book.blood(grandchild.id)[c.id], 0.5))
	_check("children are found", book.pages[a.id].children == [child.id] and book.parents(grandchild.id) == [child.id, c.id])
	var houses: Array[Dictionary] = book.houses()
	var total: float = 0.0
	for house in houses:
		total += house.share
	_check("three houses share all blood", houses.size() == 3 and is_equal_approx(total, 1.0), str(houses))
	Leaving.fall(run, c)
	_check("a founder may die", not Book.is_extinct(_house(run, c.id)))
	run.day = 9
	Leaving.exile(run, grandchild)
	_check("a house lives on in the wild", not Book.is_extinct(_house(run, c.id)) and Book.of(run).pages[grandchild.id].how == Book.WILD)
	run.exiles.clear()
	var ended: Dictionary = _house(run, c.id)
	_check("and ends with its last", Book.is_extinct(ended) and ended.last == grandchild.id and ended.day == 9, str(ended))
	run.eggs.append({"genome": child.genome.snapshot(), "parents": [grandchild.id, a.id], "days": 2})
	_check("unless one waits in an egg", not Book.is_extinct(_house(run, c.id)))
	return verdict()


func _house(run: RefCounted, founder: int) -> Dictionary:
	return Book.of(run).houses().filter(func(one: Dictionary) -> bool: return one.founder == founder)[0]


func check_mutations_keep_their_name():
	var run: RefCounted = Run.new_game(6)
	var first: RefCounted = _child(run, run.roster[0], run.roster[1])
	for slot: String in Genes.SLOTS + ["element"]:
		first.genome.origins[slot] = "A"
	first.genome.slots.horns = ["antlers", "none"]
	first.genome.origins.horns = "mutation"
	var line: Array[RefCounted] = []
	for i in range(30):
		line.append(_child(run, first, _wild(run)))
	var book: RefCounted = Book.of(run)
	var followed: int = 0
	for one in line:
		for index in range(2):
			var from: String = (one.genome.origins if index == 0 else one.genome.hidden_origins).horns
			var began: int = book.began_in(one.id, "horns", index)
			if from == "A":
				followed += 1
				_check("followed back", began == first.id and one.genome.slots.horns[index] == "antlers", from)
			elif from != "mutation":
				_check("nothing else is", began == 0, from)
	_check("it was passed on", followed > 10, str(followed))
	var told: Array = book.mutations().filter(func(one: Dictionary) -> bool: return one.first == first.id)
	_check("told once, under its first name", told.size() == 1 and told[0].slot == "horns" and told[0].name == "Antlers", str(told))
	_check("no hidden gene is given away", told[0].carried.is_empty() and told[0].shown.size() > 3, str(told[0]))
	run.machines.append("scanner")
	told = Book.of(run).mutations().filter(func(one: Dictionary) -> bool: return one.first == first.id)
	_check("until it is scanned", told[0].carried.size() > 3)
	return verdict()


func check_titles_and_firsts():
	var run: RefCounted = Run.new_game(7)
	var kaiju: RefCounted = run.roster[0]
	_check("nobody starts with a title", Book.title(kaiju) == "")
	kaiju.life = {"raids_won": 6, "fights_won": 5}
	_check("the grandest counts", Book.title(kaiju) == "of Six Raids", Book.title(kaiju))
	kaiju.growth = 1.0
	kaiju.raised.power = 0.9
	run.evolve(kaiju, "ravager")
	run.firsts.append_array(["element:steam", "power:breath:fire", "power:breath:ice", "realm:3", "fire:asura:3"])
	var found: Dictionary = Book.of(run).discoveries()
	_check("firsts are sorted", found.forms == {"ravager": 1} and found.compounds == ["steam"] and found.powers == {"breath": ["fire", "ice"]} and found.realm == 3, str(found))
	return verdict()


func check_a_long_line_opens_fast():
	var run: RefCounted = Run.new_game(8)
	for i in range(300):
		_child(run, run.roster[-1], run.roster[-2])
		if run.roster.size() > 8:
			Leaving._go(run, run.roster[0], "retired")
	var began: int = Time.get_ticks_usec()
	var book: RefCounted = Book.of(run)
	var houses: int = book.houses().size()
	book.mutations()
	var took: float = (Time.get_ticks_usec() - began) / 1000.0
	print("    a book of %d opens in %.0f ms" % [book.pages.size(), took])
	_check("two houses after 300 births", houses == 2)
	_check("quickly", took < 1500.0, "%.0f ms" % took)
	return verdict()


func check_rename_keeps_family():
	var run: RefCounted = Run.new_game(20)
	var parent: RefCounted = run.roster[0]
	var child: RefCounted = _child(run, parent, run.roster[1])
	var original: String = parent.genome.name
	for bad: String in ["", "   ", "\u200b", "one\ntwo", "x".repeat(Kaiju.NAME_LIMIT + 1)]:
		_check("invalid name refused", not parent.rename(bad) and parent.genome.name == original)
	run.roster[1].genome.name = original
	run._tell("news_grown", {"name": original}, parent.id)
	run._tell("news_grown", {"name": original}, run.roster[1].id)
	_check("trim spaces and preserve accents", run.rename_kaiju(parent, "  Big Béa  ") and parent.genome.name == "Big Béa")
	_check("namesakes stay separate", run.news[-2].args.name == "Big Béa" and run.news[-1].args.name == original)
	_check("same family", run.kinship(parent, child) != "" and run.name_of(child.parents[0]) == "Big Béa")
	var loaded: RefCounted = Run.from_snapshot(run.snapshot())
	var book: RefCounted = Book.of(loaded)
	_check("name follows the parent into the book", book.pages[parent.id].name == "Big Béa" and child.id in book.pages[parent.id].children)
	return verdict()


func check_bred_wings():
	var run: RefCounted = Run.new_game(12)
	var a: RefCounted = run.roster[0].genome
	var b: RefCounted = run.roster[1].genome
	a.slots.back = ["wings", "wings"]
	b.slots.back = ["plates", "plates"]
	for pair: Array in [[a, b], [b, a], [a, a]]:
		var seen: int = 0
		for seed_number in range(32):
			run.rng.seed = seed_number
			var child: RefCounted = Genome.breed(pair[0], pair[1], 1.0, 1.0, run.rng)
			var before: Dictionary = child.snapshot()
			var expected: bool = child.slots.back == ["wings", "plates"] and child.origins.back != "mutation"
			_check("only inherited wings", expected == (child.variation("back").get("id") == "plated_wings"))
			_check("genes and provenance intact", before == child.snapshot())
			seen += int(expected)
		_check("both orders and ordinary wings", (seen > 0) == (pair[0] != pair[1]))
	a.slots.back = ["wings", "plates"]
	_check("wild or store stock", a.variation("back").is_empty())
	a.origins.back = "mutation"
	a.hidden_origins.back = "B"
	_check("mutation", a.variation("back").is_empty())
	var row: Dictionary = Genes.data().variations[0]
	_check("conflicts", not Variations.problems([row, row]).is_empty())
	_check("unknown gene", not Variations.problems([row.merged({"hidden": "bad"}, true)]).is_empty())
	return verdict()


func check_first_hatch_survives():
	var run: RefCounted = Run.new_game(12)
	var a: RefCounted = run.roster[0].genome
	var b: RefCounted = run.roster[1].genome
	a.slots.back = ["wings", "wings"]
	b.slots.back = ["plates", "plates"]
	var child: RefCounted
	for attempt in range(32):
		child = Genome.breed(a, b, 1.0, 1.0, run.rng)
		if not child.variation("back").is_empty():
			break
	_check("fixed cross", not child.variation("back").is_empty())
	for days: int in [1, 1, 2]:
		run.eggs.append({"genome": child.snapshot(), "parents": [1, 2], "days": days})
	var sandbox: RefCounted = Lab.new_game(12)
	sandbox.parent_a.genome.slots.back = ["wings", "wings"]
	sandbox.parent_b.genome.slots.back = ["plates", "plates"]
	var observed: bool = false
	for i in range(32):
		if not sandbox.breed().genome.variation("back").is_empty():
			observed = true
			break
	_check("sandbox cannot teach a campaign", observed and run.first_hatch.is_empty())
	var first_id: int = run.next_id
	run = Run.from_snapshot(JSON.parse_string(JSON.stringify(run.snapshot())))
	_check("nothing until hatch", Book.first_hatch(run).is_empty())
	run.next_day()
	var record: Dictionary = run.first_hatch.duplicate(true)
	_check("first of two", record.child.id == first_id and record.day == run.day)
	run.find(first_id).growth = 1.0
	run.find(first_id).forms.append("ravager")
	run.next_day()
	_check("later hatch cannot overwrite", run.first_hatch == record)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(run.snapshot()))
	_check("save valid", Run.problems(saved).is_empty(), str(Run.problems(saved)))
	var path: String = Expect.scratch_path("book_first_hatch.json")
	AtomicFile.remove_all(path)
	SaveGame.use_path(path)
	_check("first written", SaveGame.save_run(run), SaveGame.last_error())
	var loaded: RefCounted = SaveGame.load_run()
	SaveGame.use_path()
	AtomicFile.remove_all(path)
	_check("first loaded", loaded != null)
	if loaded == null:
		return verdict()
	var first: Dictionary = Book.first_hatch(loaded)
	_check("original body after continue", loaded.news.is_empty() and first.baby.growth == 0 and first.baby.forms.is_empty() and first.baby.id == first_id)
	_check("first retains birth names", first.name == record.child.genome.name and [first.a, first.b] == record.parents)
	_check("body follows the current form", Variations.visible(loaded.find(first_id), "back").is_empty())
	loaded.find(first_id).forms.append("overlord")
	_check("wing detail returns with wings", Variations.visible(loaded.find(first_id), "back").name == first.trait)
	saved.first_hatch.parents = []
	_check("reject damaged first", not Run.problems(saved).is_empty())
	return verdict()


func check_offspring_by_pair():
	var run: RefCounted = Run.new_game(87)
	var a: RefCounted = run.roster[0]
	var b: RefCounted = run.roster[1]
	var c: RefCounted = _wild(run)
	var baby: RefCounted = _child(run, a, b)
	var twin: RefCounted = _child(run, b, a)
	var half: RefCounted = _child(run, a, c)
	var unknown: RefCounted = _child(run, b, c)
	unknown.parents.assign([a.id, 999])
	Leaving._go(run, twin, "retired")
	run.eggs.append({"genome": baby.genome.snapshot(), "parents": [a.id, b.id], "days": 1})
	var book: RefCounted = Book.of(Run.from_snapshot(JSON.parse_string(JSON.stringify(run.snapshot()))))
	_check("same-day, reversed and archived, no eggs", book.siblings(baby.id) == [baby.id, twin.id])
	_check("half-sibling only in extended family", half.id in book.relatives(baby.id) and book.siblings(half.id) == [half.id])
	_check("no guesses", book.siblings(unknown.id).is_empty() and book.siblings(a.id).is_empty())
	return verdict()
