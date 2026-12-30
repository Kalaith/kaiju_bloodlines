extends "res://addons/hatchery/testing/check_module.gd"
## Moods follow from how a kaiju lives, and nothing follows from them.
const Run = preload("res://scripts/rules/run.gd")
const Mood = preload("res://scripts/rules/mood.gd")
const Life = preload("res://scripts/rules/life.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Text = preload("res://scripts/core/text.gd")


func check_moods_follow_from_life():
	var run: RefCounted = Run.new_game(31)
	var parent: RefCounted = run.roster[0]
	var child: RefCounted = run.roster[1]
	parent.growth = 1.0
	child.growth = 0.2
	child.parents.assign([parent.id, 99])
	_check("a rested child plays with a parent who has time", Mood.of(run, child) == {"mood": Mood.PLAY, "with": parent.id, "name": ""}, str(Mood.of(run, child)))
	_check("a rested parent is calm", Mood.of(run, parent).mood == Mood.CALM)
	child.fatigue = 40
	parent.fatigue = 40
	_check("tired, it sleeps against them", Mood.of(run, child) == {"mood": Mood.ASLEEP, "with": parent.id, "name": ""})
	child.job = "power"
	child.fatigue = 100
	_check("worn out at its training, it stays there", Mood.of(run, child) == {"mood": Mood.ASLEEP, "with": 0, "name": ""})
	parent.job = "power"
	parent.fatigue = 100
	_check("beside a parent worn out there too", Mood.of(run, child).with == parent.id)
	child.job = "rest"
	parent.job = "rest"
	child.fatigue = 40
	parent.fatigue = 40
	run.set_job(parent, "watch")
	_check("or alone when they are out", Mood.of(run, child).with == 0 and Mood.of(run, parent).mood == Mood.CALM)
	parent.job = parent.dislikes()
	_check("what nobody knows yet does not show", Mood.of(run, parent).mood == Mood.CALM)
	parent.known.append(parent.dislikes())
	_check("then it sulks", Mood.of(run, parent).mood == Mood.SULK)
	parent.job = parent.loves()
	parent.known.append(parent.loves())
	_check("and is glad of what it loves", Mood.of(run, parent).mood == Mood.GLAD)
	# A guard falls: family misses it for days, everyone else for one.
	var guard: RefCounted = Kaiju.make(Genome.wild(run.rng), 1.0)
	run._join(guard)
	parent.parents.assign([guard.id, 98])
	run.gone.append(Life.page(guard, "fallen", run.day))
	run.roster.erase(guard)
	var other: RefCounted = Kaiju.make(Genome.wild(run.rng), 1.0)
	run._join(other)
	run.day += 1
	_check("everyone misses a guard who fell", Mood.of(run, parent).name == guard.genome.name and Mood.of(run, other).mood == Mood.GRIEF)
	run.day += 2
	_check("family misses it longer", Mood.of(run, parent).mood == Mood.GRIEF and Mood.of(run, other).mood == Mood.CALM)
	run.day += 5
	_check("and then life goes on", Mood.of(run, parent).mood == Mood.GLAD)
	var before: String = str(run.snapshot())
	Mood.all(run)
	_check("nothing depends on it", str(run.snapshot()) == before)
	for key: String in ["asleep", "asleep_with", "play", "play_with", "sulk", "grief", "glad"]:
		_check("mood_%s has words" % key, Text.has("mood_" + key))
	return verdict()


func check_needs_show_only_what_is_known():
	var run: RefCounted = Run.new_game(31)
	var one: RefCounted = run.roster[0]
	var other: RefCounted = run.roster[1]
	for kaiju: RefCounted in [one, other]:
		kaiju.growth = 1.0
		kaiju.job = "rest"
		kaiju.fatigue = 0
	var needs: Dictionary = Mood.needs(run)
	_check("two who could breed have eyes for each other", needs[one.id].fond == other.id and needs[other.id].fond == one.id, str(needs))
	_check("and are neither weary nor hurt", not needs[one.id].weary and needs[one.id].hurt == 0.0)
	other.parents.assign([one.id, 99])
	_check("parent and child do not", Mood.needs(run)[one.id].fond == 0)
	one.parents.assign([98, 97])
	other.parents.assign([97, 98])
	_check("nor do siblings", Mood.needs(run)[one.id].fond == 0)
	one.parents.clear()
	other.parents.clear()
	other.growth = 0.5
	_check("nor a young one", Mood.needs(run)[one.id].fond == 0)
	one.job = "power"
	one.fatigue = Mood.WEARY
	one.wound = 40.0
	needs = Mood.needs(run)
	_check("a weary one at work longs for bed", needs[one.id].weary and is_equal_approx(needs[one.id].hurt, 0.4))
	one.job = "rest"
	_check("in bed it has what it wants", not Mood.needs(run)[one.id].weary)
	_check("untried grounds give nothing away", Mood.over(one, one.loves()) == 0 and Mood.over(one, one.dislikes()) == 0)
	one.known.assign([one.loves(), one.dislikes()])
	_check("known ones do", Mood.over(one, one.loves()) == 1 and Mood.over(one, one.dislikes()) == -1 and Mood.over(one, "rest") == 0)
	var before: String = str(run.snapshot())
	Mood.needs(run)
	_check("nothing depends on it", str(run.snapshot()) == before)
	return verdict()


func check_what_is_about_to_happen_shows():
	var run: RefCounted = Run.new_game(31)
	var one: RefCounted = run.roster[0]
	var other: RefCounted = run.roster[1]
	var egg: Dictionary = {"genome": Genome.wild(run.rng).snapshot(), "parents": [one.id, 99], "days": 3}
	run.eggs.append(egg)
	_check("a fresh egg can wait", not Mood.needs(run)[one.id].nest)
	egg.days = 2
	_check("its parent looks in on it, nobody else", Mood.needs(run)[one.id].nest and not Mood.needs(run)[other.id].nest)
	egg.parents = [98, 99]
	_check("parents who are gone do not", not Mood.needs(run)[one.id].nest)
	_check("a baby is due nothing", not Mood.needs(run)[one.id].due)
	one.growth = 1.0
	for stat: String in Run.Genes.STATS:
		one.raised[stat] = 0.0
	one.raised.power = 0.9
	_check("one that could take a form but was not told so keeps quiet", one.has_peaked() or not Mood.needs(run)[one.id].due)
	while not one.has_peaked():
		for stat: String in Run.Genes.STATS:
			one.raised[stat] = minf(one.raised[stat] + 0.05, 1.0)
	_check("full, as its card says", Mood.needs(run)[one.id].due)
	return verdict()


func check_every_place_has_something_to_do():
	var grounds: GDScript = load("res://scripts/presentation/kaiju/training_grounds.gd")
	var acts: Dictionary = load("res://scripts/presentation/kaiju/routines.gd").ACTS
	var poses: GDScript = load("res://scripts/presentation/kaiju/poses.gd")
	var known: Array = poses.get_script_method_list().map(func(one: Dictionary) -> String: return one.name)
	for place: String in grounds.MADE_OF.keys() + [grounds.MEADOW]:
		# Whoever takes the trail is gone.
		if place != grounds.WILDS:
			_check("something to do at " + place, acts.get(place, "") in poses.ALL, str(acts.get(place, "nothing")))
	for pose: String in poses.ALL:
		_check("a body for " + pose, "_" + pose in known, "no such pose")
	return verdict()
