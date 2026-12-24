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
