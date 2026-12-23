extends RefCounted
## The lab's state: the kaiju on the stage, the two chosen parents and the
## random generator. Rules code: no scene tree and no global randomness.
const Det = preload("res://addons/hatchery/core/det.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")

const KEYS: Array[String] = ["current", "parent_a", "parent_b"]

var current: RefCounted
var parent_a: RefCounted
var parent_b: RefCounted
var rng := RandomNumberGenerator.new()


static func new_game(seed_value: int) -> RefCounted:
	var run: RefCounted = load("res://scripts/rules/run.gd").new()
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


func snapshot() -> Dictionary:
	return {"current": current.snapshot(), "parent_a": parent_a.snapshot(),
		"parent_b": parent_b.snapshot(), "rng": Det.save_state(rng)}


static func from_snapshot(data: Dictionary) -> RefCounted:
	var run: RefCounted = load("res://scripts/rules/run.gd").new()
	for key in KEYS:
		run.set(key, Kaiju.from_snapshot(data[key]))
	# A parent on the stage is one kaiju, not two copies that drift apart.
	for key: String in ["parent_a", "parent_b"]:
		if data[key] == data.current:
			run.set(key, run.current)
	Det.load_state(run.rng, data.rng)
	return run


static func problems(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	for key in KEYS:
		errors.append_array(Kaiju.problems(data.get(key)))
	if not data.get("rng") is Dictionary or not Det.load_state(RandomNumberGenerator.new(), data.rng):
		errors.append("save: rng must be a saved generator state")
	return errors
