extends "res://addons/hatchery/testing/check_module.gd"
## What the book keeps: how a kaiju looked at the turns of its life, and what the
## player wrote.
const Run = preload("res://scripts/rules/run.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Growth = preload("res://scripts/rules/growth.gd")
const Looks = preload("res://scripts/rules/looks.gd")
const Notes = preload("res://scripts/rules/notes.gd")
const Life = preload("res://scripts/rules/life.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")
const JsonIO = preload("res://addons/hatchery/core/json_io.gd")


func _reload(run: RefCounted) -> RefCounted:
	var saved: Dictionary = JsonIO.whole_numbers(JSON.parse_string(JSON.stringify(run.snapshot(), "", true, true)))
	_check("a sound save", Run.problems(saved).is_empty(), str(Run.problems(saved)))
	return Run.from_snapshot(saved)


func _hatched(seed_value: int = 4) -> RefCounted:
	var run: RefCounted = Run.new_game(seed_value)
	run.raid_day = 99999
	for one: RefCounted in run.roster:
		one.growth = 1.0
	_check("an egg", run.breed(run.roster[0], run.roster[1]))
	while run.roster.size() < 3:
		run.next_day()
	return run


## What a life changes in a body.
func _body(one: RefCounted) -> Array:
	return [one.growth, one.raised, one.forms, one.element(), one.parts(), one.realm, one.grown, one.woken, one.legend, one.stature()].duplicate(true)


func check_a_life_is_kept_at_its_turns():
	var run: RefCounted = _hatched()
	var child: RefCounted = run.roster[2]
	var baby: Array = _body(child)
	_check("hatched", child.looks.size() == 1 and child.looks[0].what == "hatched")
	while not child.is_adult():
		run.next_day()
	_check("grown, and nothing between", child.looks.map(func(look: Dictionary) -> String: return look.what) == ["hatched", "grown"], str(child.looks.size()))
	for stat: String in child.raised:
		child.raised[stat] = 1.0
	run.evolve(child, child.next_forms().filter(child.can_evolve)[0])
	child.turned = "steam"
	Growth.add(child, {"slot": "tail", "part": "fluke"})
	run.next_day()
	_check("a night with two changes is one look", child.looks.size() == 3 and child.looks[2].what == "form")
	for at: String in ["alive", "reloaded", "gone"]:
		var now: RefCounted = _reload(run).find(child.id) if at == "reloaded" else child
		if at == "gone":
			Leaving.exile(run, child)
			now = Kaiju.from_snapshot(run.gone[-1].kaiju)
		var first: RefCounted = Looks.body(now, now.looks[0])
		_check("the hatchling as it was", _body(first) == baby and first.genome.slots == child.genome.slots, at)
		var young: RefCounted = Looks.body(now, now.looks[1])
		_check("no part before its time", young.parts().tail != "fluke" and young.forms.is_empty() and young.element() != "steam", at)
		_check("looking changes nothing", now.parts().tail == "fluke" and now.looks.size() == 3, at)
	_reload(run)
	for bad: Variant in [null, [{}], [{"what": "hatched"}]]:
		var data: Dictionary = child.snapshot()
		data.looks = bad
		_check("refused", not Kaiju.problems(data).is_empty())
	return verdict()


func check_looks_stay_small():
	var with: int = 0
	var without: int = 0
	var run: RefCounted = _hatched()
	for i in range(300):
		var one: RefCounted = Kaiju.make(Genome.breed(run.roster[0].genome, run.roster[1].genome, 1.0, 1.0, run.rng), 0.0)
		one.parents.assign([1, 2])
		run._join(one)
		for what: String in ["grown", "form", "form", "realm"]:
			Looks.keep(one, what, i)
		run.roster.erase(one)
		run.gone.append(Life.page(one, "retired", i))
	with = JSON.stringify(run.snapshot()).length()
	for one: Dictionary in run.gone:
		one.kaiju.looks = []
	without = JSON.stringify(run.snapshot()).length()
	print("    300 lives: %d KB, %d KB of it looks" % [with / 1024, (with - without) / 1024])
	_check("looks take less room than the lives", with < without * 2 and with < 2000000, "%d %d" % [with, without])
	return verdict()


func check_notes_are_the_players():
	var run: RefCounted = _hatched()
	var pair: String = Notes.of_pair(1, 2)
	_check("either way round", pair == Notes.of_pair(2, 1) and pair != Notes.of_pair(1, 3))
	var words: String = "Shell over crystals?\nTry \"again\" [b]soon[/b] ☂"
	_check("written", Notes.write(run, pair, words) and Notes.write(run, Notes.of_kaiju(1), "x".repeat(Notes.LIMIT)) and Notes.write(run, Notes.of_house(1), "House"))
	_check("too long is not cut", not Notes.write(run, pair, "x".repeat(Notes.LIMIT + 1)) and Notes.read(run, pair) == words)
	run.rename_kaiju(run.roster[0], "Other")
	Leaving.exile(run, run.roster[1])
	var loaded: RefCounted = _reload(run)
	_check("kept through names, farewells and saves", loaded.notes == run.notes and Notes.read(loaded, pair) == words)
	_check("blank is gone", Notes.write(run, pair, " \n ") and not run.notes.has(pair))
	for bad: Variant in [null, {"kaiju:0": "a"}, {"pair:3:2": "a"}, {"kaiju:1": ""}, {"what:1": "a"}, {"kaiju:1": 3}]:
		var data: Dictionary = run.snapshot()
		data.notes = bad
		_check("refused: %s" % str(bad), not Run.problems(data).is_empty())
	return verdict()


func check_a_theory_changes_nothing():
	var ends: Array = []
	for wrote: bool in [false, true]:
		var run: RefCounted = _hatched(6)
		if wrote:
			Notes.write(run, Notes.of_pair(1, 2), "They will have wings.")
		for i in range(3):
			run.roster[0].fatigue = 0
			run.roster[1].fatigue = 0
			run.breed(run.roster[0], run.roster[1])
			run.next_day()
		var all: Dictionary = run.snapshot()
		all.erase("notes")
		ends.append(all)
	_check("the same children either way", ends[0] == ends[1])
	return verdict()
