extends RefCounted
## The lab, a sandbox beside the game that is never saved: the kaiju on the stage, the two chosen parents and the
## random generator. Rules code: no scene tree and no global randomness.
const Genome = preload("res://scripts/rules/genome.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")

var current: RefCounted
var parent_a: RefCounted
var parent_b: RefCounted
var rng := RandomNumberGenerator.new()


static func new_game(seed_value: int) -> RefCounted:
	var run: RefCounted = load("res://scripts/rules/lab.gd").new()
	run.rng.seed = seed_value
	run.parent_a = run.discover()
	run.parent_b = run.discover()
	run.current = run.parent_a
	return run


## A new wild adult.
func discover() -> RefCounted:
	return Kaiju.make(Genome.wild(rng))


## A newborn of the two chosen parents, which becomes the current kaiju.
func breed() -> RefCounted:
	var child: RefCounted = Genome.breed(parent_a.heritage(), parent_b.heritage(),
		parent_a.raised_fully(), parent_b.raised_fully(), rng)
	current = Kaiju.make(child, 0.0)
	return current
