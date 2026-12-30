extends "res://addons/hatchery/testing/check_module.gd"
## G5. Every variation only breeding can produce, by the same tests: a positive and a
## near miss, a skipped generation, no early clue, the first hatch, and odds.
const Run = preload("res://scripts/rules/run.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Book = preload("res://scripts/rules/book.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")
const Variations = preload("res://scripts/rules/variations.gd")
const Legends = preload("res://scripts/rules/legends.gd")
const Growth = preload("res://scripts/rules/growth.gd")
const BodyPlan = preload("res://scripts/presentation/kaiju/body_plan.gd")
const Inheritance = preload("res://tools/checks/checks_inheritance.gd")


func _pure(one: RefCounted, slot: String, part: String) -> void:
	one.genome.slots[slot] = [part, part]


## Four grown founders without a variation anywhere: one with the part that shows,
## one with the hidden one, and two more with the hidden one.
func _family(row: Dictionary) -> RefCounted:
	var run: RefCounted = Run.new_game(21)
	run.raid_day = 9999
	for i in range(2):
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0))
	for one: RefCounted in run.roster:
		one.growth = 1.0
		for slot: String in Genes.SLOTS:
			_pure(one, slot, one.genome.part(slot))
		_pure(one, row.slot, row.hidden)
	_pure(run.roster[0], row.slot, row.shown)
	return run


## A real egg with these genes, hatched, by the first seed that gives it.
func _hatch(run: RefCounted, a: RefCounted, b: RefCounted, slot: String, pair: Array) -> RefCounted:
	for seed_value in range(150):
		run.rng.seed = seed_value
		a.fatigue = 0
		b.fatigue = 0
		if not run.breed(a, b):
			return null
		var genome: Dictionary = run.eggs[-1].genome
		if genome.slots[slot] == pair and genome.origins[slot] != "mutation":
			var id: int = run.next_id
			for day in range(4):
				if not run.eggs.is_empty():
					run.next_day()
			return run.find(id)
		run.eggs.pop_back()
	return null


func check_variation_skips_a_generation():
	for row: Dictionary in Genes.data().variations:
		var run: RefCounted = _family(row)
		var carrier: RefCounted = _hatch(run, run.roster[1], run.roster[0], row.slot, [row.hidden, row.shown])
		_check("a carrier hatches", carrier != null, row.id)
		if carrier == null:
			continue
		_check("the reversed pair is a near miss", Variations.visible(carrier, row.slot).is_empty() and run.first_hatch.is_empty(), row.id)
		carrier.growth = 1.0
		run = Run.from_snapshot(JSON.parse_string(JSON.stringify(run.snapshot())))
		var back: RefCounted = _hatch(run, run.find(carrier.id), run.roster[2], row.slot, [row.shown, row.hidden])
		_check("it returns in a grandchild", back != null and Variations.visible(back, row.slot).get("id") == row.id, row.id)
		if back == null:
			continue
		var first: Dictionary = Book.first_hatch(run, row.id)
		_check("its first hatch is kept", first.baby.id == back.id and first.trait == row.name, row.id)
		var saved: Dictionary = JSON.parse_string(JSON.stringify(run.snapshot()))
		_check("and saved", Run.problems(saved).is_empty() and Book.first_hatch(Run.from_snapshot(saved), row.id).baby.id == back.id, row.id)
		saved.first_hatch.id = "nothing"
		_check("a wrong name for it is refused", not Run.problems(saved).is_empty(), row.id)
	return verdict()


func check_variation_gives_no_early_clue():
	var surfaces: RefCounted = Inheritance.new()
	for row: Dictionary in Genes.data().variations:
		var run: RefCounted = _family(row)
		var carrier: RefCounted = _hatch(run, run.roster[1], run.roster[0], row.slot, [row.hidden, row.shown])
		if carrier == null:
			_check("a carrier hatches", false, row.id)
			continue
		var twin: RefCounted = Run.from_snapshot(JSON.parse_string(JSON.stringify(run.snapshot())))
		twin.news = run.news.duplicate(true)
		twin.find(carrier.id).genome.slots[row.slot][1] = row.hidden
		for tier: Array in [[], [Knowledge.SCALES], [Knowledge.SCALES, Knowledge.METER]]:
			run.machines.assign(tier)
			twin.machines.assign(tier)
			_check("unscanned surfaces agree", surfaces._surfaces(run, carrier.id) == surfaces._surfaces(twin, carrier.id), "%s %s" % [row.id, tier])
		run.machines.append(Knowledge.SCANNER)
		_check("the scanner shows the gene and no more", Knowledge.passes_on(run, carrier)[row.slot].hidden == [row.shown]
			and Book.hatch_records(run).is_empty(), row.id)
	return verdict()


func check_variation_odds():
	for row: Dictionary in Genes.data().variations:
		var run: RefCounted = _family(row)
		var shown: RefCounted = run.roster[0].genome
		var hidden: RefCounted = run.roster[1].genome
		var other: RefCounted = Genome.from_snapshot(hidden.snapshot())
		var third: String = Genes.rolled_parts(row.slot).filter(func(part: String) -> bool: return part not in [row.shown, row.hidden])[0]
		other.slots[row.slot] = [third, third]
		var counts: Array[int] = []
		for pair: Array in [[shown, hidden], [hidden, shown], [shown, other], [shown, shown], [hidden, hidden]]:
			var found: int = 0
			for seed_value in range(100):
				var rng := RandomNumberGenerator.new()
				rng.seed = seed_value
				var child: RefCounted = Genome.breed(pair[0], pair[1], 1.0, 1.0, rng)
				found += int(child.variation(row.slot).get("id") == row.id)
			counts.append(found)
		print("    %s per 100: matched %d, reversed %d, unrelated %d, alike %d and %d" % ([row.id] + counts))
		_check("a promising cross is worth repeating and never certain", counts[0] in range(20, 80) and counts[1] in range(20, 80), row.id)
		_check("other crosses do not give it", counts[2] == 0 and counts[3] == 0 and counts[4] == 0, row.id)
	return verdict()


func check_variation_leaves_the_rest_alone():
	for row: Dictionary in Genes.data().variations:
		var run: RefCounted = _family(row)
		var baby: RefCounted = _hatch(run, run.roster[0], run.roster[1], row.slot, [row.shown, row.hidden])
		if baby == null:
			_check("it hatches", false, row.id)
			continue
		var plain: RefCounted = Kaiju.from_snapshot(baby.snapshot())
		plain.genome.slots[row.slot][1] = row.shown
		_check("parts, abilities and strength are those of the ordinary part",
			plain.parts() == baby.parts() and plain.working() == baby.working() and plain.strength() == baby.strength(), row.id)
		for form: String in Genes.data().forms:
			var grown: RefCounted = baby.imagined(form)
			_check("a form covers it or shows it", Variations.visible(grown, row.slot).is_empty() == (grown.parts()[row.slot] != row.shown), "%s %s" % [row.id, form])
		for id: String in Legends.data().legends:
			var legend: RefCounted = Legends.picture(id)
			legend.genome = Genome.from_snapshot(baby.genome.snapshot())
			legend.parents.assign(baby.parents)
			_check("a legend too", Variations.visible(legend, row.slot).is_empty() == (legend.parts()[row.slot] != row.shown), "%s %s" % [row.id, id])
			_check("and a body can be planned", not BodyPlan.of(legend).bones.is_empty(), "%s %s" % [row.id, id])
	return verdict()


func check_variation_never_from_chance():
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in range(400):
		var wild: RefCounted = Genome.wild(rng)
		for slot: String in Genes.SLOTS:
			_check("never in a wild one", wild.variation(slot).is_empty(), slot)
	for row: Dictionary in Genes.data().variations:
		var genome: RefCounted = Genome.wild(rng)
		genome.slots[row.slot] = [row.shown, row.hidden]
		genome.origins[row.slot] = "mutation"
		genome.hidden_origins[row.slot] = "B"
		_check("never by mutation", genome.variation(row.slot).is_empty(), row.id)
	return verdict()


func check_two_variations_on_one():
	var run: RefCounted = _family(Variations.one("geode_shell"))
	var a: RefCounted = run.roster[0]
	var b: RefCounted = run.roster[1]
	_pure(a, "tail", "whip")
	_pure(b, "tail", "thagomizer")
	var child: RefCounted = null
	for seed_value in range(300):
		run.rng.seed = seed_value
		a.fatigue = 0
		b.fatigue = 0
		run.breed(a, b)
		if Genome.from_snapshot(run.eggs[-1].genome).variation("back").is_empty() or Genome.from_snapshot(run.eggs[-1].genome).variation("tail").is_empty():
			run.eggs.pop_back()
			continue
		var id: int = run.next_id
		while not run.eggs.is_empty():
			run.next_day()
		child = run.find(id)
		break
	_check("one child can have two", child != null and Variations.all_visible(child).size() == 2)
	if child == null:
		return verdict()
	_check("both are remembered, each once", Book.hatch_records(run).map(func(one: Dictionary) -> String: return one.id) == ["geode_shell", "forked_tail"]
		and Book.hatch_records(run).all(func(one: Dictionary) -> bool: return one.baby.id == child.id))
	_check("and saved", Run.problems(JSON.parse_string(JSON.stringify(run.snapshot()))).is_empty())
	return verdict()


## The one that asks for something a parent grew in its life: digging claws from the
## Foundry, over scythes that were only ever inherited.
func check_variation_from_a_life():
	var run: RefCounted = _family(Variations.one("reaping_claws"))
	var worker: RefCounted = run.roster[0]
	var mate: RefCounted = run.roster[1]
	_pure(worker, "arms", "claws")
	worker.genome.shape.arm_girth = 0.3
	var before: Array = [0, 0]
	var after: Array = [0, 0]
	for counts: Array in [before, after]:
		for seed_value in range(100):
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value
			var child: RefCounted = Genome.breed(worker.heritage(), mate.heritage(), 1.0, 1.0, rng)
			counts[0] += int(child.variation("arms").get("id") == "reaping_claws")
			counts[1] += int(child.slots.arms == ["claws", "scythes"] and child.variation("arms").is_empty())
		if counts == before:
			worker.life["rampage:foundry"] = 6
			_check("its work calls for digging claws", Growth.called_for(worker) == {"slot": "arms", "part": "broad_claws"})
			Growth.add(worker, Growth.called_for(worker))
	print("    reaping claws per 100: before the Foundry %d, after %d" % [before[0], after[0]])
	_check("the same anatomy without the work never gives it", before[0] == 0 and before[1] > 0, str(before))
	_check("with it, some children have it and not all", after[0] in range(20, 80), str(after))
	_check("the worker itself does not", Variations.all_visible(worker).is_empty())
	var child: RefCounted = _hatch(run, worker, mate, "arms", ["broad_claws", "scythes"])
	_check("a hatchling has it at once", child != null and Book.first_hatch(run).id == "reaping_claws")
	return verdict()


func check_variations_are_as_many_as_promised():
	var rows: Array = Genes.data().variations
	_check("eight in all", rows.size() == 8)
	_check("outside the back too", rows.filter(func(row: Dictionary) -> bool: return row.slot != "back").size() >= 3)
	_check("one needs what a life gives", rows.filter(func(row: Dictionary) -> bool: return row.shown in Genes.data().acquired).size() == 1)
	return verdict()
