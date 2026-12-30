extends "res://addons/hatchery/testing/check_module.gd"
## G4. Follow a hidden back gene through real eggs, including a branch
## that loses it. The deliberately chosen founders and seed live only here.
const Variations = preload("res://scripts/rules/variations.gd")
const Run = preload("res://scripts/rules/run.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Book = preload("res://scripts/rules/book.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")
const Assistant = preload("res://scripts/rules/assistant.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")
const GenesList = preload("res://scripts/presentation/ui/genes_list.gd")
const PairPlan = preload("res://scripts/presentation/ui/pair_plan.gd")
const Growth = preload("res://scripts/rules/growth.gd")


func _founders() -> RefCounted:
	var run: RefCounted = Run.new_game(21)
	run.raid_day = 9999
	run.roster[0].growth = 1.0
	run.roster[1].growth = 1.0
	run.roster[0].genome.slots.back = ["plates", "plates"]
	run.roster[1].genome.slots.back = ["wings", "wings"]
	for back: String in ["plates", "wings"]:
		var one: RefCounted = Kaiju.make(Genome.wild(run.rng), 1.0)
		one.genome.slots.back = [back, back]
		run._join(one)
	# Only the back may vary in this family.
	for one: RefCounted in run.roster:
		one.genome.slots.horns = ["nose", "nose"]
		one.genome.slots.tail = ["blade", "blade"]
	return run


## Use the actual breeding and nightly hatch paths, including knowledge
## gained at birth. Return null if the pair cannot breed or the egg fails.
func _hatch(run: RefCounted, a: RefCounted, b: RefCounted) -> RefCounted:
	var id: int = run.next_id
	if not run.breed(a, b):
		return null
	for i in range(4):
		if run.eggs.is_empty():
			break
		run.next_day()
	return run.find(id)


func _resume(run: RefCounted) -> RefCounted:
	return Run.from_snapshot(JSON.parse_string(JSON.stringify(run.snapshot())))


func _carried_news(run: RefCounted, parent: int, child: int) -> bool:
	for item: Dictionary in run.news:
		if item.text == "news_carried" and item.id == parent and item.args.child_id == child:
			return true
	return false


func _labels(node: Node) -> Array[String]:
	var result: Array[String] = []
	if node is Label:
		result.append((node as Label).text)
	for child: Node in node.get_children():
		result.append_array(_labels(child))
	return result


## The same public card, pair plan, Pip advice and Book projections used by
## the game. A counterfactual hidden gene must not affect these before a scan.
func _surfaces(run: RefCounted, id: int) -> Dictionary:
	var one: RefCounted = run.find(id)
	var card := VBoxContainer.new()
	GenesList.fill(card, one.genome, func(slot: String) -> bool: return not Knowledge.hidden_gene(run, one, slot),
		Knowledge.SCALES in run.machines, Knowledge.organ(run, one), one.parts(), run.seen, run.firsts)
	var plan := VBoxContainer.new()
	PairPlan.fill(plan, run, one, run.roster[0])
	var result: Dictionary = {"card": _labels(card), "plan": _labels(plan),
		"pip": Assistant.carried(run, one), "briefing": Assistant.briefing(run),
		"mutations": Book.of(run).mutations(), "first": Book.first_hatch(run),
		"passes": Knowledge.passes_on(run, one), "back": Variations.visible(one, "back")}
	card.free()
	plan.free()
	return result


func check_g4_hidden_gene_has_no_early_clues():
	var run: RefCounted = _founders()
	var carrier: RefCounted = _hatch(run, run.roster[0], run.roster[1])
	_check("the carrier hatches", carrier != null)
	if carrier == null:
		return verdict()
	var twin: RefCounted = _resume(run)
	var other: RefCounted = twin.find(carrier.id)
	twin.news = run.news.duplicate(true)
	_check("the fixture carries wings", other.genome.slots.back == ["plates", "wings"])
	# Same appearance and history, different unobserved back gene.
	other.genome.slots.back[1] = "plates"
	for tier: Array in [[], [Knowledge.SCALES], [Knowledge.SCALES, Knowledge.METER]]:
		run.machines.assign(tier)
		twin.machines.assign(tier)
		_check("unscanned surfaces agree", _surfaces(run, carrier.id) == _surfaces(twin, carrier.id), str(tier))
	var scanners: Array[String] = []
	for scanner: String in [Knowledge.SCANNER, Knowledge.DEEP_SCANNER, Knowledge.SPECIES_SCANNER]:
		scanners.append(scanner)
		run.machines.assign(scanners)
		twin.machines.assign(scanners)
		var shown: Dictionary = Knowledge.passes_on(run, carrier)["back"]
		var plain: Dictionary = Knowledge.passes_on(twin, other)["back"]
		_check("the scanner reveals the carried gene", not shown.unknown and shown.hidden == ["wings"]
			and not plain.unknown and plain.hidden.is_empty(), scanner)
		_check("inner and species knowledge follow their tiers",
			Knowledge.hidden_gene(run, carrier, "organ") == (Knowledge.DEEP_SCANNER in scanners)
			and Knowledge.hidden_gene(run, carrier, "species") == (Knowledge.SPECIES_SCANNER in scanners), scanner)
		_check("scanning does not invent a hatch", run.first_hatch.is_empty() and twin.first_hatch.is_empty()
			and Variations.visible(carrier, "back").is_empty() and Variations.visible(other, "back").is_empty())
	return verdict()


func check_g4_hidden_wings_return_and_branch():
	var run: RefCounted = _founders()
	var a: RefCounted = run.roster[0]
	var b: RefCounted = run.roster[1]
	var plain: RefCounted = run.roster[2]
	var carrier: RefCounted = _hatch(run, a, b)
	_check("the first egg hatches", carrier != null)
	if carrier == null:
		return verdict()
	_check("plates show and wings stay hidden", carrier.genome.slots.back == ["plates", "wings"]
		and carrier.genome.origins.back == "A hidden" and carrier.genome.hidden_origins.back == "B")
	_check("each gene comes from the recorded founder", carrier.genome.part("back") == a.genome.slots.back[1]
		and carrier.genome.slots.back[1] == b.genome.slots.back[0])
	_check("no plated wings yet", Variations.visible(carrier, "back").is_empty() and run.first_hatch.is_empty())
	carrier.growth = 1.0
	# The lost branch receives the shown plates from each parent.
	var lost: RefCounted = _hatch(run, carrier, plain)
	_check("the second egg hatches", lost != null)
	if lost == null:
		return verdict()
	_check("the branch loses wings", lost.genome.slots.back == ["plates", "plates"]
		and lost.genome.origins.back == "A" and lost.genome.hidden_origins.back == "B")
	_check("neither body shows plated wings", Variations.visible(lost, "back").is_empty() and run.first_hatch.is_empty())
	var carrier_id: int = carrier.id
	var plain_id: int = plain.id
	var lost_id: int = lost.id
	var a_id: int = a.id
	var b_id: int = b.id
	var uninterrupted: RefCounted = run
	_check("the family save is valid", Run.problems(run.snapshot()).is_empty())
	# Save with the hidden gene in the carrier, before the returning hatch.
	var resumed: RefCounted = _resume(run)
	var loaded_carrier: RefCounted = resumed.find(carrier_id)
	var loaded_plain: RefCounted = resumed.find(plain_id)
	_check("the carrier's wings are still unknown before the return", not Knowledge.hidden_gene(resumed, loaded_carrier, "back"))
	_check("the hidden origin survives loading", loaded_carrier.genome.slots.back == carrier.genome.slots.back
		and loaded_carrier.genome.origins == carrier.genome.origins
		and loaded_carrier.genome.hidden_origins == carrier.genome.hidden_origins)
	loaded_carrier.fatigue = 0
	var returned: RefCounted = _hatch(resumed, loaded_carrier, loaded_plain)
	_check("the returning egg hatches", returned != null)
	if returned == null:
		return verdict()
	_check("hidden wings return over shown plates", returned.genome.slots.back == ["wings", "plates"]
		and returned.genome.origins.back == "A hidden" and returned.genome.hidden_origins.back == "B")
	_check("the body records plated wings only at hatch", Variations.visible(returned, "back").get("id") == "plated_wings"
		and resumed.first_hatch.child.id == returned.id)
	_check("the returning child gives the carrier's secret away", Knowledge.hidden_gene(resumed, loaded_carrier, "back")
		and _carried_news(resumed, carrier_id, returned.id))
	# JSON rounds body measurements, so compare the inherited genes and seed.
	uninterrupted.find(carrier_id).fatigue = 0
	var control: RefCounted = _hatch(uninterrupted, uninterrupted.find(carrier_id), uninterrupted.find(plain_id))
	_check("reload keeps the next hatch's genes and seed", control != null
		and control.genome.seed_value == returned.genome.seed_value
		and control.genome.slots == returned.genome.slots
		and control.genome.origins == returned.genome.origins
		and control.genome.hidden_origins == returned.genome.hidden_origins
		and control.genome.potential == returned.genome.potential)
	var book: RefCounted = Book.of(resumed)
	_check("shown wings trace through the carrier", book.parents(returned.id) == [carrier_id, plain_id]
		and book.parents(carrier_id) == [a_id, b_id] and book.began_in(returned.id, "back", 0) == 0
		and returned.genome.part("back") == loaded_carrier.genome.slots.back[1])
	_check("the hidden plates trace to the other parent", returned.genome.hidden_origins.back == "B"
		and loaded_plain.genome.part("back") == "plates")
	var loaded_lost: RefCounted = resumed.find(lost_id)
	loaded_lost.growth = 1.0
	var loaded_a: RefCounted = resumed.find(a_id)
	loaded_a.fatigue = 0
	var later: RefCounted = _hatch(resumed, loaded_lost, loaded_a)
	_check("a branch without wings cannot pass them on", later != null
		and later.genome.slots.back == ["plates", "plates"] and Variations.visible(later, "back").is_empty())
	return verdict()


func check_g4_meadow_parent():
	var run: RefCounted = _founders()
	var parent: RefCounted = run.roster[1].imagined("asura")
	run.roster[1] = parent
	_check("the winged founder retires to the meadow", Leaving.retire(run, parent, true))
	var mate: RefCounted = run.roster[0]
	var child: RefCounted = _hatch(run, mate, parent)
	_check("a meadow parent lays a real egg", child != null)
	if child == null:
		return verdict()
	var heritage: Array = parent.heritage().slots.back
	var origins: Array = [child.genome.origins.back, child.genome.hidden_origins.back]
	for index in range(2):
		var origin: String = origins[index]
		if origin.begins_with("B"):
			var inherited: int = 0 if origin.ends_with("acquired") else (heritage.size() - 1 if origin.ends_with("hidden") else int(heritage.size() > 2))
			_check("the meadow gene matches its origin", child.genome.slots.back[index] == heritage[inherited])
	_check("the book retains the meadow parent", Book.of(run).pages[parent.id].how == Book.MEADOW
		and Book.of(run).parents(child.id) == [mate.id, parent.id])
	return verdict()


func check_g4_plated_wings_recur():
	var run: RefCounted = _founders()
	var carrier: RefCounted = _hatch(run, run.roster[0], run.roster[1])
	if carrier == null:
		_check("the first egg hatches", false)
		return verdict()
	carrier.growth = 1.0
	# Keep the same lost branch before the first expression.
	var lost: RefCounted = _hatch(run, carrier, run.roster[2])
	carrier.fatigue = 0
	var first: RefCounted = _hatch(run, carrier, run.roster[2])
	_check("the first expression hatches", lost != null and first != null and not run.first_hatch.is_empty()
		and Variations.visible(first, "back").get("id") == "plated_wings")
	if first == null or run.first_hatch.is_empty():
		return verdict()
	var record: Dictionary = run.first_hatch.duplicate(true)
	first.growth = 1.0
	run.roster[0].fatigue = 0
	# Fixed breeding seeds select the unexpressed and returning branches.
	run.rng.seed = 3
	var unexpressed: RefCounted = _hatch(run, first, run.roster[0])
	_check("the expressed parent passes wings into hiding", unexpressed != null
		and unexpressed.genome.slots.back == ["plates", "wings"]
		and unexpressed.genome.origins.back == "B" and unexpressed.genome.hidden_origins.back == "A"
		and Variations.visible(unexpressed, "back").is_empty())
	if unexpressed == null:
		return verdict()
	unexpressed.growth = 1.0
	run.roster[2].fatigue = 0
	run.rng.seed = 9
	var again: RefCounted = _hatch(run, unexpressed, run.roster[2])
	_check("plated wings recur through the hidden gene", again != null
		and again.genome.slots.back == ["wings", "plates"] and again.genome.origins.back == "A hidden"
		and Variations.visible(again, "back").get("id") == "plated_wings")
	_check("the first hatch remains the original", run.first_hatch == record and record.child.id == first.id)
	return verdict()


## Find a real egg with the requested claw expression, using fixed seeds.
func _claw_egg(run: RefCounted, a: RefCounted, b: RefCounted, expression: int) -> int:
	for seed_value in range(100):
		run.rng.seed = seed_value
		a.fatigue = 0
		b.fatigue = 0
		if not run.breed(a, b):
			return -1
		var claws: Array = run.eggs[-1].genome.slots.arms
		var matches: bool = (claws[0] == "broad_claws" if expression == 1 else
			"broad_claws" in claws and claws[0] != "broad_claws" if expression == 0 else "broad_claws" not in claws)
		if matches:
			return run.next_id
		run.eggs.pop_back()
	return -1


func _open_egg(run: RefCounted, id: int) -> RefCounted:
	for i in range(4):
		if run.eggs.is_empty():
			break
		run.next_day()
	return run.find(id)


func check_u2_foundry_claws_return():
	var run: RefCounted = _founders()
	var parent: RefCounted = run.roster[0]
	var mate: RefCounted = run.roster[1]
	parent.genome.slots.arms = ["claws", "claws"]
	mate.genome.slots.arms = ["fists", "fists"]
	_check("the early egg is laid", run.breed(parent, mate))
	var early: Dictionary = run.eggs[0].duplicate(true)
	Growth.add(parent, {"slot": "arms", "part": "broad_claws"})
	_check("a laid egg keeps its genes", run.eggs[0] == early and "broad_claws" not in early.genome.slots.arms)
	var resumed: RefCounted = _resume(run)
	_check("the sealed egg survives loading", resumed.eggs[0].genome.slots == early.genome.slots
		and resumed.eggs[0].genome.origins == early.genome.origins and resumed.eggs[0].days == early.days)
	var early_id: int = run.next_id
	var early_child: RefCounted = _open_egg(resumed, early_id)
	_check("the earlier hatch cannot have the new claws", early_child != null and "broad_claws" not in early_child.genome.slots.arms)
	parent = resumed.find(parent.id)
	mate = resumed.find(mate.id)
	var first_id: int = _claw_egg(resumed, parent, mate, 1)
	_check("a child can show acquired claws", first_id >= 0)
	if first_id < 0:
		return verdict()
	var sealed: RefCounted = _resume(resumed)
	var child: RefCounted = _open_egg(resumed, first_id)
	var loaded: RefCounted = _open_egg(sealed, first_id)
	_check("the hatch and its origins survive reload", child != null and loaded != null
		and child.genome.slots.arms == loaded.genome.slots.arms
		and child.genome.origins == loaded.genome.origins and child.genome.hidden_origins == loaded.genome.hidden_origins)
	if child == null:
		return verdict()
	_check("it never visited the Foundry", child.life.is_empty() and child.parts().arms == "broad_claws")
	_check("the shown gene came from the acquired parent", child.genome.origins.arms in ["A acquired", "B acquired"])
	parent.fatigue = 0
	mate.fatigue = 0
	var missed_id: int = _claw_egg(resumed, parent, mate, -1)
	var missed: RefCounted = _open_egg(resumed, missed_id) if missed_id >= 0 else null
	_check("a sibling can miss the claws", missed != null and missed.parts().arms != "broad_claws")
	return verdict()


func check_u2_covered_claws_and_privacy():
	var run: RefCounted = _founders()
	var parent: RefCounted = run.roster[0]
	var mate: RefCounted = run.roster[1]
	parent.genome.slots.arms = ["claws", "scythes"]
	mate.genome.slots.arms = ["fists", "fists"]
	Growth.add(parent, {"slot": "arms", "part": "broad_claws"})
	parent.forms.assign(["ravager"])
	_check("the form's fists show first", parent.parts().arms == "fists"
		and parent.heritage().slots.arms == ["fists", "broad_claws", "claws", "scythes"])
	var control: RefCounted = _resume(run)
	control.find(parent.id).grown.clear()
	_check("covered claws give no clues before a scan", _surfaces(run, parent.id) == _surfaces(control, parent.id))
	var id: int = _claw_egg(run, parent, mate, 0)
	_check("covered claws can pass hidden", id >= 0)
	if id < 0:
		return verdict()
	var child: RefCounted = _open_egg(run, id)
	_check("hidden origin identifies the acquired parent", child != null
		and child.genome.hidden_origins.arms == "A acquired"
		and child.genome.slots.arms[1] == "broad_claws")
	_check("acquired claws do not reveal the unrelated birth gene", not Knowledge.hidden_gene(run, parent, "arms"))
	_check("the Book treats the covered claws as acquired", Book.of(run).began_in(child.id, "arms", 1) == 0)
	var shown_id: int = _claw_egg(run, parent, mate, 1)
	var shown_child: RefCounted = _open_egg(run, shown_id) if shown_id >= 0 else null
	_check("covered claws can show in a hatch", shown_child != null
		and shown_child.genome.slots.arms[0] == "broad_claws" and shown_child.genome.origins.arms == "A acquired")
	_check("a shown acquired gene leaves the birth secret unknown", not Knowledge.hidden_gene(run, parent, "arms"))
	run.machines.append(Knowledge.SCANNER)
	var scanned: Dictionary = Knowledge.passes_on(run, parent).arms
	_check("the scanner reveals the covered claws and birth gene", not scanned.unknown
		and "broad_claws" in scanned.hidden and "scythes" in scanned.hidden)
	return verdict()
