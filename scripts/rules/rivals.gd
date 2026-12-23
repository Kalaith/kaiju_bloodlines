extends RefCounted
## The rival teams, one per rank, each stronger than the last. A team follows
## only from the game's seed and its rank, so it is the same at every attempt
## and never needs saving.
const Genome = preload("res://scripts/rules/genome.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Realm = preload("res://scripts/rules/realm.gd")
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
		it.raised[stat] = training(how.other_training, rank)
	var main: String = Genes.STATS[rng.randi_range(0, 3)]
	it.raised[main] = training(how.main_training, rank)
	var stage: int = 2 if rank >= int(how.final_forms_from) else (1 if rank >= int(how.first_forms_from) else 0)
	var form: String = ""
	var element: String = it.element()
	for i in range(stage):
		var next: Array[String] = Genes.forms_after(form).filter(func(id: String) -> bool: return not Genes.form(id).has("organs") and Genes.form(id).get("element", element) == element)
		form = next[rng.randi_range(0, next.size() - 1)]
	if form != "":
		it = it.imagined(form)
	_mix(it.genome, how, rank)
	reach(it, Realm.of_rank(rank), rng)
	return it


## Later rivals may be of the compound their two genes make.
static func _mix(genome: RefCounted, how: Dictionary, rank: int) -> void:
	if rank < int(how.compounds_from) or genome.element[0] == genome.element[1]:
		return
	if absi(genome.seed_value) % 100 < float(how.compound_share) * 100.0:
		genome.element[0] = Genes.compound(genome.element[0], genome.element[1])


## Takes one up to a realm at least, with a gift for each on the way.
static func reach(kaiju: RefCounted, realm: int, rng: RandomNumberGenerator) -> void:
	while kaiju.realm < realm:
		kaiju.enter_realm(Realm.random_gift(kaiju, rng))


## [at the first rank, more each rank, the most]
static func training(steps: Array, rank: int) -> float:
	return minf(float(steps[0]) + float(steps[1]) * rank, float(steps[2]))
