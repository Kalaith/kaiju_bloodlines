extends RefCounted
## The rival teams, one per rank, each stronger than the last. A team follows
## only from the game's seed and its rank, so it is the same at every attempt
## and never needs saving.
const Genome = preload("res://scripts/rules/genome.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Battle = preload("res://scripts/rules/battle.gd")


static func team(seed_value: int, rank: int) -> Array[RefCounted]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, rank])
	var how: Dictionary = Battle.data().rivals
	var made: Array[RefCounted] = []
	for i in range(int(how.sizes[mini(rank, how.sizes.size() - 1)])):
		made.append(_one(how, rank, rng))
	return made


static func _one(how: Dictionary, rank: int, rng: RandomNumberGenerator) -> RefCounted:
	var it: RefCounted = Kaiju.make(Genome.wild(rng), 1.0)
	for stat in Genes.STATS:
		it.genome.potential[stat] += roundi(float(how.potential_per_rank) * rank)
		it.raised[stat] = _training(how.other_training, rank)
	var main: String = Genes.STATS[rng.randi_range(0, 3)]
	it.raised[main] = _training(how.main_training, rank)
	var stage: int = 2 if rank >= int(how.final_forms_from) else (1 if rank >= int(how.first_forms_from) else 0)
	var form: String = ""
	for i in range(stage):
		var next: Array[String] = Genes.forms_after(form)
		form = next[rng.randi_range(0, next.size() - 1)]
	return it if form == "" else it.imagined(form)


## [at the first rank, more each rank, the most]
static func _training(steps: Array, rank: int) -> float:
	return minf(float(steps[0]) + float(steps[1]) * rank, float(steps[2]))
