extends "res://addons/hatchery/testing/check_module.gd"
## What the screens make of the rules: which of a night's changes are shown the
## next morning and in what order, and how full a power is.
const Run = preload("res://scripts/rules/run.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Legends = preload("res://scripts/rules/legends.gd")
const ChangeScene = preload("res://scripts/presentation/change_scene.gd")
const FightMeters = preload("res://scripts/presentation/ui/fight_meters.gd")


func check_the_night_is_shown():
	var run: RefCounted = Run.new_game(3)
	for i in range(3):
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0))
	var before: Dictionary = {}
	for one: RefCounted in run.roster:
		before[one.id] = one.snapshot()
	_check("a quiet night shows nothing", ChangeScene.found(before, run).is_empty())
	var ids: Array = run.roster.map(func(one: RefCounted) -> int: return one.id)
	run.roster[0].growth = 0.5
	run.roster[1].forms.append("ravager")
	run.roster[2].realm = 1
	run.roster[3].realm = 1
	Legends.become(run.roster[3], "phoenix")
	run.news.assign([{"text": "news_evolved", "args": {"name": "Ada", "species": "Ravager"}, "id": ids[1]}])
	var child: RefCounted = Kaiju.make(Genome.wild(run.rng), 0.0)
	child.parents.assign([ids[0], ids[1]])
	run._join(child)
	var wild: RefCounted = Kaiju.make(Genome.wild(run.rng), 1.0)
	run._join(wild)
	var found: Array[Dictionary] = ChangeScene.found(before, run)
	_check("the grandest first, and three at most", found.map(func(one: Dictionary) -> String: return one.kind) == ["legend", "realm", "evolved"], str(found.map(func(one: Dictionary) -> String: return one.kind)))
	_check("with last night's body", found[2].before.forms.is_empty() and found[2].id == ids[1])
	_check("and its news", "Ada" in found[2].text, found[2].text)
	for i in range(4):
		before[ids[i]] = run.roster[i].snapshot()
	found = ChangeScene.found(before, run)
	_check("a hatchling, but no newcomer from the wild", found.size() == 1 and found[0].kind == "hatched" and found[0].id == child.id, str(found))
	return verdict()


func check_power_meters_follow_the_log():
	var times: Array = [4.0, 10.0]
	_check("fills up to each use", is_equal_approx(FightMeters.filled(times, 2.0), 0.5) and FightMeters.filled(times, 3.99) > 0.99)
	_check("starts again after it", is_equal_approx(FightMeters.filled(times, 4.0), 0.0) and is_equal_approx(FightMeters.filled(times, 7.0), 0.5))
	_check("never full with none to come", FightMeters.filled(times, 90.0) < 1.0 and FightMeters.filled([], 90.0) < 1.0)
	return verdict()
