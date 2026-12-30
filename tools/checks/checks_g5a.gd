extends "res://addons/hatchery/testing/check_module.gd"
## G5a. A second back variation, through real hatches and independent families.
const Variations = preload("res://scripts/rules/variations.gd")
const Run = preload("res://scripts/rules/run.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Book = preload("res://scripts/rules/book.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Legends = preload("res://scripts/rules/legends.gd")
const Parts = preload("res://scripts/rules/parts.gd")
const SaveGame = preload("res://scripts/core/save_game.gd")
const AtomicFile = preload("res://addons/hatchery/storage/atomic_file.gd")
const Expect = preload("res://addons/hatchery/testing/expect.gd")


func _family() -> RefCounted:
	var run: RefCounted = Run.new_game(21)
	run.raid_day = 9999
	run._join(Kaiju.make(Genome.wild(run.rng), 1.0))
	for one: RefCounted in run.roster:
		one.growth = 1.0
		# No other variation may come of this family (see checks_variations.gd).
		for slot: String in Genes.SLOTS:
			one.genome.slots[slot] = [one.genome.part(slot), one.genome.part(slot)]
		one.genome.slots.tail = ["club", "club"]
	one_back(run.roster[0], "sail")
	one_back(run.roster[1], "spikes")
	one_back(run.roster[2], "spikes")
	return run


func one_back(one: RefCounted, part: String) -> void:
	one.genome.slots.back = [part, part]


func _egg(run: RefCounted, a: RefCounted, b: RefCounted, pair: Array) -> RefCounted:
	for seed_value in range(100):
		run.rng.seed = seed_value
		a.fatigue = 0
		b.fatigue = 0
		if not run.breed(a, b):
			return null
		if run.eggs[-1].genome.slots.back == pair:
			var id: int = run.next_id
			for day in range(4):
				if run.eggs.is_empty():
					break
				run.next_day()
			return run.find(id)
		run.eggs.pop_back()
	return null


func check_g5a_return_and_remember():
	var run: RefCounted = _family()
	# Start with an earlier plated-wing discovery.
	one_back(run.roster[0], "wings")
	one_back(run.roster[1], "plates")
	var wings: RefCounted = _egg(run, run.roster[0], run.roster[1], ["wings", "plates"])
	_check("first discovery is plated wings", wings != null and Book.first_hatch(run).id == "plated_wings")
	if wings == null:
		return verdict()
	one_back(run.roster[0], "sail")
	one_back(run.roster[1], "spikes")
	var carrier: RefCounted = _egg(run, run.roster[1], run.roster[0], ["spikes", "sail"])
	_check("sail hides in a spike-backed child", carrier != null and Variations.visible(carrier, "back").is_empty())
	if carrier == null:
		return verdict()
	carrier.growth = 1.0
	var lost: RefCounted = _egg(run, carrier, run.roster[2], ["spikes", "spikes"])
	_check("one branch loses the sail", lost != null and Variations.visible(lost, "back").is_empty())
	_check("no discovery before return", run.other_hatches.is_empty())
	var saved: Dictionary = JSON.parse_string(JSON.stringify(run.snapshot()))
	_check("save before return is valid", Run.problems(saved).is_empty())
	var loaded: RefCounted = Run.from_snapshot(saved)
	var carried: RefCounted = loaded.find(carrier.id)
	_check("hidden sail survives loading", carried.genome.slots.back == ["spikes", "sail"]
		and not Knowledge.hidden_gene(loaded, carried, "back"))
	var returned: RefCounted = _egg(loaded, carried, loaded.find(run.roster[2].id), ["sail", "spikes"])
	_check("crested sail returns", returned != null and Variations.visible(returned, "back").get("id") == "crested_sail")
	if returned == null:
		return verdict()
	_check("parent learns only at hatch", Knowledge.hidden_gene(loaded, carried, "back"))
	_check("both firsts remain", Book.first_hatch(loaded).baby.id == wings.id
		and Book.first_hatch(loaded, "crested_sail").baby.id == returned.id
		and Book.hatch_records(loaded).size() == 2)
	var record: Dictionary = loaded.other_hatches.duplicate(true)
	carried.fatigue = 0
	var repeat: RefCounted = _egg(loaded, carried, loaded.find(run.roster[2].id), ["sail", "spikes"])
	_check("repeat does not replace the first", repeat != null and loaded.other_hatches == record)
	var after: Dictionary = JSON.parse_string(JSON.stringify(loaded.snapshot()))
	_check("discovery survives reload", Run.problems(after).is_empty()
		and Book.first_hatch(Run.from_snapshot(after), "crested_sail").baby.id == returned.id)
	after.other_hatches.plated_wings = after.first_hatch.duplicate(true)
	_check("duplicate variation is rejected", not Run.problems(after).is_empty())
	after.other_hatches.erase("plated_wings")
	after.other_hatches.crested_sail.parents = []
	_check("damaged discovery is rejected", not Run.problems(after).is_empty())
	return verdict()


func check_g5a_privacy_and_old_saves():
	var run: RefCounted = _family()
	var carrier: RefCounted = _egg(run, run.roster[1], run.roster[0], ["spikes", "sail"])
	if carrier == null:
		_check("carrier hatches", false)
		return verdict()
	var twin: RefCounted = Run.from_snapshot(JSON.parse_string(JSON.stringify(run.snapshot())))
	var other: RefCounted = twin.find(carrier.id)
	other.genome.slots.back[1] = "plates"
	for tier: String in ["", Knowledge.SCALES, Knowledge.METER]:
		if tier != "":
			run.machines.append(tier)
			twin.machines.append(tier)
		_check("unseen sail has no public clue", carrier.parts() == other.parts()
			and Knowledge.passes_on(run, carrier) == Knowledge.passes_on(twin, other)
			and Variations.visible(carrier, "back").is_empty() and Book.hatch_records(run).is_empty())
	run.machines.append(Knowledge.SCANNER)
	twin.machines.append(Knowledge.SCANNER)
	_check("scanner reveals only the real hidden gene", Knowledge.passes_on(run, carrier).back.hidden == ["sail"]
		and Knowledge.passes_on(twin, other).back.hidden == ["plates"])
	var path: String = Expect.scratch_path("g5a_old_save.json")
	AtomicFile.remove_all(path)
	SaveGame.use_path(path)
	var old: Dictionary = run.snapshot()
	old[SaveGame.KEY] = SaveGame.VERSION - 1
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	_check("old version is never loaded", SaveGame.load_run() == null)
	SaveGame.drop_unusable()
	_check("old version is dropped", not FileAccess.file_exists(path))
	SaveGame.use_path()
	AtomicFile.remove_all(path)
	return verdict()


func check_g5a_families_and_forms():
	var run: RefCounted = _family()
	var a: RefCounted = run.roster[0].genome
	var b: RefCounted = run.roster[1].genome
	var unrelated: RefCounted = Genome.wild(run.rng)
	unrelated.slots.back = ["plates", "plates"]
	var counts: Array[int] = []
	for pair: Array in [[a, b], [a, unrelated], [b, a]]:
		var found: int = 0
		for seed_value in range(100):
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value
			var child: RefCounted = Genome.breed(pair[0], pair[1], 1.0, 1.0, rng)
			var expected: bool = child.slots.back == ["sail", "spikes"] and child.origins.back != "mutation"
			_check("only matching inherited pair expresses", expected == (child.variation("back").get("id") == "crested_sail"))
			found += int(expected)
		counts.append(found)
	print("    G5a expressions per 100: matched %d, unrelated %d, reversed %d" % counts)
	_check("matched families reward repetition without certainty", counts[0] > counts[1]
		and counts[0] > 0 and counts[0] < 100 and counts[2] > 0 and counts[2] < 100)
	var baby: RefCounted = _egg(run, run.roster[0], run.roster[1], ["sail", "spikes"])
	if baby == null:
		_check("fixture hatches", false)
		return verdict()
	var before: Dictionary = baby.genome.snapshot()
	for form: String in ["ravager", "hydra", "wyvern", "star_drake"]:
		var grown: RefCounted = baby.imagined(form)
		var visible: bool = grown.parts().back == "sail"
		_check("forms cover or preserve the inherited sail", (not Variations.visible(grown, "back").is_empty()) == visible)
	_check("no combat part changes", Parts.one("back", baby.parts().back) == Parts.one("back", "sail")
		and baby.genome.snapshot() == before)
	var legend: RefCounted = Legends.picture("old_worldroot") if Legends.exists("old_worldroot") else Legends.picture(Legends.data().legends.keys()[0])
	legend.genome = Genome.from_snapshot(before)
	legend.parents.assign([1, 2])
	var visible_legend: bool = legend.parts().back == "sail"
	_check("legend keeps its own parts", (not Variations.visible(legend, "back").is_empty()) == visible_legend)
	_check("catalog pairs do not overlap", Variations.problems(Genes.data().variations).is_empty()
		and Genes.data().variations.size() >= 2)
	return verdict()
