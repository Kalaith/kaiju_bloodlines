extends "res://addons/hatchery/testing/check_module.gd"
## Legends: what each asks for, that no single part is enough, how strong they
## are, and the species their lines breed.
const Run = preload("res://scripts/rules/run.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Battle = preload("res://scripts/rules/battle.gd")
const Legends = preload("res://scripts/rules/legends.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")
const Growth = preload("res://scripts/rules/growth.gd")
const Realm = preload("res://scripts/rules/realm.gd")
const KaijuView = preload("res://scripts/presentation/kaiju/kaiju_view.gd")


func _one(run: RefCounted, element: String, form: String = "overlord", parents: Array[int] = []) -> RefCounted:
	var it: RefCounted = Kaiju.make(Genome.wild(run.rng), 1.0)
	it.genome.element = [element, element]
	it.blend = {element: 1.0}
	for stat in Genes.STATS:
		it.genome.potential[stat] = 60
	it = it.imagined(form)
	for stat in Genes.STATS:
		it.raised[stat] = 0.7
	it.parents.assign(parents)
	run._join(it)
	return it


## A game with someone who meets all three asks of a legend.
func _made_for(id: String) -> Array:
	var run: RefCounted = Run.new_game(5)
	run.raid_day = 9999
	var it: RefCounted
	match id:
		"phoenix":
			var elder: RefCounted = _one(run, "fire")
			var between: RefCounted = _one(run, "ice", "asura", [elder.id, 1])
			it = _one(run, "fire", "overlord", [between.id, 2])
			it.life = {"rampage:foundry": 5, "raid_downs": 1}
			Leaving.fall(run, elder)
		"king":
			var a: RefCounted = _one(run, "water")
			var b: RefCounted = _one(run, "water", "asura", [a.id, 1])
			it = _one(run, "water", "hydra", [2, b.id])
			it.forms.assign(["strider", "wyvern"])
			it.life = {"rampage:harbour": 10}
			it.grown.append({"slot": "limbs", "part": "arms", "stage": 2, "realm": 0})
		"chimera":
			var last: RefCounted = null
			for element: String in Genes.data().elements:
				var above: Array[int] = [1]
				if last != null:
					above = [last.id, 1]
				last = _one(run, element, "asura", above)
			it = last
			it.life = {"rampage:a": 1, "rampage:b": 1, "rampage:c": 1, "rampage:d": 1, "rampage:e": 1}
			for slot: String in ["back", "horns"]:
				it.grown.append({"slot": slot, "part": {"back": "shell", "horns": "nose"}[slot], "stage": 2, "realm": 0})
		"heir":
			var founder: RefCounted = _one(run, "fire")
			var a: RefCounted = _one(run, "ice", "asura", [founder.id, 1])
			var b: RefCounted = _one(run, "ice", "asura", [founder.id, 1])
			it = _one(run, "ice", "overlord", [a.id, 2])
			it.life = {"day:watch": 10, "raids": 2, "raids_won": 2}
			it.age = 40
			for one: RefCounted in [founder, a, b]:
				Leaving.fall(run, one)
		"worldroot":
			var a: RefCounted = _one(run, "nature")
			var b: RefCounted = _one(run, "ice")
			it = _one(run, "nature", "fortress", [a.id, b.id])
			it.genome.generation = 4
			it.age = 60
			it.life = {"company": 20, "fights": 2, "fights_won": 2}
			Leaving.retire(run, a)
			Leaving.retire(run, b, true)
	return [run, it]


func check_each_legend_asks_three_things():
	for id: String in Legends.data().legends:
		var made: Array = _made_for(id)
		var run: RefCounted = made[0]
		var it: RefCounted = made[1]
		_check("%s meets all three" % id, Legends.ready(run, it) == id, str(Legends.ASKS.map(func(ask: String) -> bool: return Legends.one(id)[ask].all(func(row: Dictionary) -> bool: return Legends._holds(run, it, row)))))
		var life: Dictionary = it.life
		it.life = {}
		_check("%s without its life does not" % id, Legends.ready(run, it) == "")
		it.life = life
		var parents: Array[int] = it.parents.duplicate()
		it.parents.clear()
		it.genome.generation = 0
		_check("%s without its ancestry is only near" % id, Legends.ready(run, it) == "" and Legends.near(run, it) == id)
		it.parents = parents
		it.genome.generation = 4
		it.insight = 900.0
		it.raised = {"power": 1.0, "guard": 1.0, "reflex": 1.0, "endurance": 1.0}
		var nights: int = 0
		while it.realm == 0 and nights < 200:
			run._perhaps_ascend(it)
			nights += 1
		_check("%s comes with the breakthrough" % id, it.legend == id and it.realm == 1 and it.species() == "Realm 1 " + Legends.one(id).name, it.species())
		_check("and is a First", "legend:" + id in run.firsts and run.news.any(func(one: Dictionary) -> bool: return one.text == "news_legend_first"))
		for slot: String in Legends.one(id).parts:
			_check("with its %s" % slot, it.parts()[slot] == Legends.one(id).parts[slot])
		var again: RefCounted = Run.from_snapshot(JSON.parse_string(JSON.stringify(run.snapshot())))
		_check("saved", again.find(it.id).legend == id and Run.problems(again.snapshot()).is_empty())
		_check("it stays one", Legends.ready(run, it) == "" and Legends.near(run, it) == "")
		_check("it can retire", Leaving.retire_block(run, it) == "")
	return verdict()


func check_nobody_is_a_legend_by_chance():
	var run: RefCounted = Run.new_game(6)
	for i in range(60):
		var it: RefCounted = _one(run, Genes.data().elements.keys()[i % 7], ["wyvern", "asura", "fortress"][i % 3])
		_check("nobody new to this", Legends.ready(run, it) == "" and Legends.near(run, it) == "")
	return verdict()


## About a realm's worth: against its like without the legend, and for the
## Worldroot and King beside others.
func check_a_legend_is_worth_a_realm():
	var told: Array[String] = []
	for id: String in Legends.data().legends:
		var won: Array[int] = [0, 0]
		for i in range(90):
			var run: RefCounted = Run.new_game(i)
			var plain: RefCounted = _one(run, "ice", ["asura", "behemoth", "wyvern"][i % 3])
			var legend: RefCounted = plain.from_snapshot(plain.snapshot())
			Legends.become(legend, id)
			var friends: Array = [_one(run, "ice", "reaper"), _one(run, "ice", "juggernaut")]
			var foes: Array = friends.map(func(one: RefCounted) -> RefCounted: return one.from_snapshot(one.snapshot()))
			won[0] += int(Battle.between([legend], [plain], i * 3).won)
			won[1] += int(Battle.between([legend] + friends, [plain] + foes, i * 3).won)
		told.append("%s %.2f alone, %.2f in three" % [id, won[0] / 90.0, won[1] / 90.0])
		_check("%s is strong" % id, maxi(won[0], won[1]) >= 54, told[-1])
		_check("%s does not decide everything" % id, won[0] <= 83 and won[1] <= 83, told[-1])
	print("    legends against their like: " + "; ".join(told))
	return verdict()


func check_a_line_breeds_a_species():
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var run: RefCounted = Run.new_game(7)
	var legend: RefCounted = _one(run, "fire")
	Legends.become(legend, "phoenix")
	var carriers: Array[RefCounted] = []
	var many: int = 1200
	var counts: Dictionary = {"carrier": 0, "early": 0, "two": 0, "back": 0, "true": 0}
	for i in range(many):
		var child: RefCounted = Genome.breed(legend.heritage(), Genome.wild(rng), 1.0, 1.0, rng)
		counts.early += int(Legends.species_of(child) != "")
		if "phoenix" in child.slots.species:
			counts.carrier += 1
			carriers.append(child)
	for i in range(many):
		var a: RefCounted = carriers[rng.randi_range(0, carriers.size() - 1)]
		var b: RefCounted = carriers[rng.randi_range(0, carriers.size() - 1)]
		counts.two += int(Legends.species_of(Genome.breed(a, b, 1.0, 1.0, rng)) == "phoenix")
		counts.back += int(Legends.species_of(Genome.breed(legend.heritage(), a, 1.0, 1.0, rng)) == "phoenix")
	var kin: RefCounted = Genome.breed(legend.heritage(), legend.heritage(), 1.0, 1.0, rng)
	kin.slots.species = ["phoenix", "phoenix"]
	for i in range(100):
		counts["true"] += int(Legends.species_of(Genome.breed(kin, kin, 1.0, 1.0, rng)) == "phoenix")
	print("    of %d: carriers %.2f, from two carriers %.2f, legend and carrier %.2f" % [many, float(counts.carrier) / many, float(counts.two) / many, float(counts.back) / many])
	_check("never in the first generation", counts.early == 0)
	_check("seven in ten carry it", absf(float(counts.carrier) / many - 0.7) < 0.05)
	_check("one in four of two carriers", absf(float(counts.two) / many - 0.25) < 0.05)
	_check("one in three with the legend", absf(float(counts.back) / many - 0.35) < 0.05)
	_check("two of a kind breed true", counts["true"] == 100)
	return verdict()


func check_a_species_keeps_its_own():
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for id: String in Legends.data().legends:
		var child: RefCounted = Genome.wild(rng)
		child.slots.species = [id, "none"]
		var kaiju: RefCounted = Kaiju.make(child, 1.0)
		_check("a carrier looks like anyone", Legends.traits(kaiju).is_empty() and not kaiju.species().contains(Legends.one(id).species))
		child.slots.species = [id, id]
		_check("one of the species does not", kaiju.species().ends_with(Legends.one(id).species) and not Legends.traits(kaiju).is_empty(), kaiju.species())
		for form: String in Genes.data().forms:
			var grown: RefCounted = kaiju.imagined(form)
			for slot: String in Legends.one(id).keeps:
				_check("%s %s keeps its %s" % [id, form, slot], grown.parts()[slot] == Legends.one(id).keeps[slot])
		var body: Dictionary = KaijuView.sculpt(kaiju, 0.12)
		_check("it sculpts", body.has("skin") and body.plan.legend == id)
		Legends.become(kaiju, id)
		_check("so does the legend", KaijuView.sculpt(kaiju, 0.12).has("skin"))
	return verdict()


func check_what_legends_do_in_a_fight():
	var rises: int = 0
	var tended: int = 0
	for i in range(30):
		var run: RefCounted = Run.new_game(i)
		var plain: RefCounted = _one(run, "ice", "asura")
		var bird: RefCounted = plain.from_snapshot(plain.snapshot())
		Legends.become(bird, "phoenix")
		var fight: RefCounted = Battle.between([bird], [plain], i)
		var rose: Array = fight.log.filter(func(one: Dictionary) -> bool: return one.kind == "rise")
		_check("at most once a fight", rose.size() <= 1)
		_check("with some health", rose.all(func(one: Dictionary) -> bool: return one.left > 0.0))
		rises += rose.size()
		var tree: RefCounted = plain.from_snapshot(plain.snapshot())
		Legends.become(tree, "worldroot")
		var friend: RefCounted = _one(run, "ice", "reaper")
		friend.genome.slots.organ = ["none", "none"]
		var three: RefCounted = Battle.between([friend, tree], [plain, plain], i)
		tended += int(three.log.any(func(one: Dictionary) -> bool: return one.kind == "heal" and one.to == 0))
	_check("a phoenix does rise", rises > 5, str(rises))
	_check("a worldroot tends its ally", tended > 15, str(tended))
	return verdict()


func check_who_can_see_a_species():
	const Knowledge = preload("res://scripts/rules/knowledge.gd")
	const Machines = preload("res://scripts/rules/machines.gd")
	var run: RefCounted = Run.new_game(8)
	var it: RefCounted = _one(run, "fire")
	it.genome.slots.species = ["phoenix", "none"]
	run.machines.assign(["scanner"])
	_check("not the first scanner", not Knowledge.hidden_gene(run, it, "species"))
	run.machines.assign(["scanner", "scanner2"])
	_check("nor the second", not Knowledge.hidden_gene(run, it, "species"))
	_check("the third is for sale then", "scanner3" in Machines.offered(run))
	run.machines.append("scanner3")
	_check("the third does", Knowledge.hidden_gene(run, it, "species"))
	return verdict()


func check_the_last_of_a_house():
	var made: Array = _made_for("heir")
	var run: RefCounted = made[0]
	var it: RefCounted = made[1]
	var meets := func() -> bool: return Legends._is_last(run, it, 4)
	_check("it is the last", meets.call())
	run.eggs.append({"genome": it.genome.snapshot(), "parents": [it.id, 1], "days": 2})
	_check("not with an egg of its blood", not meets.call())
	run.eggs.clear()
	var other: RefCounted = _one(run, "ice", "asura", [it.parents[0], 1])
	_check("nor with a sibling", not meets.call())
	Leaving.fall(run, other)
	_check("again once that is gone", meets.call())
	_check("no small house counts", not Legends._is_last(run, it, 9))
	return verdict()
